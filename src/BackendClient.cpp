// BackendClient: REST + WebSocket client for the clymene Backend API.

#include "BackendClient.h"
#include "Config.h"

#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QNetworkReply>
#include <QUrlQuery>
#include <QThread>

BackendClient::BackendClient(Config &config, QObject *parent)
    : QObject(parent)
    , m_config(config)
{
    setupWebSocket();

    // Reconnect timer for automatic retry when backend is unavailable
    m_reconnectTimer.setInterval(config.reconnectIntervalMs());
    connect(&m_reconnectTimer, &QTimer::timeout,
            this, &BackendClient::onReconnectTimer);
}

BackendClient::~BackendClient() = default;

bool BackendClient::isConnected() const
{
    return m_connected;
}

// --- Private helpers ---

QNetworkReply *BackendClient::makeRequest(const QString &method, const QString &path,
                                           const QByteArray &body)
{
    return makeRequest(method, path, body, QVariantMap());
}

QNetworkReply *BackendClient::makeRequest(const QString &method, const QString &path,
                                           const QByteArray &body,
                                           const QVariantMap &queryParams)
{
    Q_ASSERT(QThread::currentThread() == thread()); // All access must be on the main thread

    QUrl url = buildUrl(path);
    if (!queryParams.isEmpty()) {
        url.setQuery(buildQuery(queryParams));
    }

    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    if (!m_authToken.isEmpty()) {
        request.setRawHeader("Authorization", ("Bearer " + m_authToken).toUtf8());
    }

    if (method == QLatin1String("GET"))    return m_networkManager.get(request);
    if (method == QLatin1String("POST"))   return m_networkManager.post(request, body);
    if (method == QLatin1String("PUT"))    return m_networkManager.put(request, body);
    if (method == QLatin1String("DELETE")) return m_networkManager.deleteResource(request);
    return nullptr;
}

QJsonObject BackendClient::parseJsonReply(QNetworkReply *reply)
{
    QByteArray data = reply->readAll();
    reply->deleteLater();
    QJsonDocument doc = QJsonDocument::fromJson(data);
    return doc.object();
}

QUrlQuery BackendClient::buildQuery(const QVariantMap &params) const
{
    QUrlQuery query;
    for (auto it = params.constBegin(); it != params.constEnd(); ++it) {
        query.addQueryItem(it.key(), it.value().toString());
    }
    return query;
}

MeasurementResult BackendClient::parseMeasurementResult(const QJsonObject &json)
{
    MeasurementResult result;
    result.measurementId = json[QLatin1String("id")].toInt();
    result.timestamp = json[QLatin1String("timestamp")].toString();
    result.methodName = json[QLatin1String("method_name")].toString();
    result.durationS = json[QLatin1String("duration_s")].toInt();
    result.gradeName = json[QLatin1String("grade_name")].toString();
    result.gradeMatch = json[QLatin1String("grade_match")].toDouble();
    result.passFail = json[QLatin1String("pass_fail")].toBool();
    result.triggerSource = json[QLatin1String("trigger_source")].toString();
    result.resultType = json[QLatin1String("result_type")].toString(QStringLiteral("concentration"));
    result.isAveraged = json[QLatin1String("is_averaged")].toBool();
    result.averageCount = json[QLatin1String("average_count")].toInt(1);

    result.metadata = json[QLatin1String("metadata")].toObject().toVariantMap();

    // captured_images
    for (const auto &img : json[QLatin1String("captured_images")].toArray()) {
        result.capturedImages.append(img.toString());
    }

    // GPS
    result.gpsLatitude = json[QLatin1String("gps_latitude")].isNull()
                             ? qQNaN() : json[QLatin1String("gps_latitude")].toDouble();
    result.gpsLongitude = json[QLatin1String("gps_longitude")].isNull()
                              ? qQNaN() : json[QLatin1String("gps_longitude")].toDouble();

    result.xmetAdditionalInfo = json[QLatin1String("xmet_additional_info")].toObject().toVariantMap();

    // elements
    QVariantList elements;
    for (const auto &el : json[QLatin1String("elements")].toArray()) {
        QJsonObject elObj = el.toObject();
        QVariantMap elementMap;
        elementMap[QStringLiteral("symbol")] = elObj[QLatin1String("symbol")].toString();
        elementMap[QStringLiteral("concentration")] = elObj[QLatin1String("concentration")].toDouble();
        elementMap[QStringLiteral("stdDev")] = elObj[QLatin1String("std_dev")].toDouble();
        elementMap[QStringLiteral("unit")] = elObj[QLatin1String("unit")].toString();
        elements.append(elementMap);
    }
    result.elements = elements;

    // spectra
    QVariantList spectra;
    for (const auto &sp : json[QLatin1String("spectra")].toArray()) {
        QJsonObject spObj = sp.toObject();
        QVariantMap specMap;
        specMap[QStringLiteral("conditionIndex")] = spObj[QLatin1String("measurement_id")].toInt();
        specMap[QStringLiteral("voltageKv")] = spObj[QLatin1String("voltage_kv")].toDouble();
        specMap[QStringLiteral("currentUa")] = spObj[QLatin1String("current_ua")].toDouble();
        specMap[QStringLiteral("liveTimeS")] = spObj[QLatin1String("accumulation_time_s")].toDouble();
        specMap[QStringLiteral("slope")] = spObj[QLatin1String("slope")].toDouble();
        specMap[QStringLiteral("intercept")] = spObj[QLatin1String("intercept")].toDouble();
        QVariantList counts;
        for (const auto &c : spObj[QLatin1String("channels")].toArray()) {
            counts.append(c.toInt());
        }
        specMap[QStringLiteral("counts")] = counts;
        spectra.append(specMap);
    }
    result.spectra = spectra;

    return result;
}

// --- Connection lifecycle ---

void BackendClient::connectToBackend()
{
    // Step 1: GET /api/v1/health
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/health"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            emit errorOccurred(QStringLiteral("connect"),
                               QStringLiteral("Backend health check failed: %1").arg(reply->errorString()));
            reply->deleteLater();
            m_connected = false;
            emit backendConnected(false);
            scheduleReconnect();
            return;
        }
        auto healthJson = parseJsonReply(reply);
        bool compliance = healthJson[QLatin1String("compliance_mode")].toBool();

        // Step 2: GET /api/v1/status
        auto *statusReply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/status"));
        if (!statusReply) return;

        connect(statusReply, &QNetworkReply::finished, this, [this, statusReply, compliance]() {
            if (statusReply->error() != QNetworkReply::NoError) {
                emit errorOccurred(QStringLiteral("connect"),
                                   QStringLiteral("Backend status fetch failed: %1").arg(statusReply->errorString()));
                statusReply->deleteLater();
                scheduleReconnect();
                return;
            }
            auto statusJson = parseJsonReply(statusReply);

            Status status;
            status.state = statusJson[QLatin1String("state")].toString();
            status.plcConnected = statusJson[QLatin1String("plc_connected")].toBool();

            // Device info is nested under "device"
            QJsonObject device = statusJson[QLatin1String("device")].toObject();
            status.xmetConnected = device[QLatin1String("is_connected")].toBool();
            status.xmetSerial = device[QLatin1String("serial_number")].toString();
            status.xmetModel = device[QLatin1String("device_type")].toString();
            status.xmetFirmware = device[QLatin1String("software_version")].toString();

            // Fault info is nested under "fault"
            QJsonObject fault = statusJson[QLatin1String("fault")].toObject();
            status.faultCode = fault[QLatin1String("code")].toInt();
            status.faultMessage = fault[QLatin1String("message")].toString();

            // Proximity comes from the state (IDLE with xmet connected = prox OK)
            status.proximityOk = status.xmetConnected;
            status.uptimeS = 0.0;

            status.complianceMode = compliance;
            m_lastStatus = status;
            emit statusUpdated(status);

            // Step 3: GET /api/v1/methods
            auto *methodsReply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/methods"));
            if (!methodsReply) return;

            connect(methodsReply, &QNetworkReply::finished, this, [this, methodsReply]() {
                if (methodsReply->error() != QNetworkReply::NoError) {
                    emit errorOccurred(QStringLiteral("connect"),
                                       QStringLiteral("Method list fetch failed: %1").arg(methodsReply->errorString()));
                    methodsReply->deleteLater();
                    scheduleReconnect();
                    return;
                }
                auto methodsJson = parseJsonReply(methodsReply);
                QVector<Method> methods;
                for (const auto &m : methodsJson[QLatin1String("methods")].toArray()) {
                    Method method;
                    method.id = m.toObject()[QLatin1String("id")].toInt();
                    method.name = m.toObject()[QLatin1String("name")].toString();
                    methods.append(method);
                }
                m_methodsModel.setMethods(methods);

                // Step 4: Open WebSocket
                openWebSocket();

                m_connected = true;
                m_reconnectBackoffMs = 0; // Reset backoff on successful connection
                emit backendConnected(true);
                m_reconnectTimer.stop();
            });
        });
    });
}

void BackendClient::reconnect()
{
    // Disconnect existing WebSocket connection
#ifdef IAPETUS_HAS_WEBSOCKETS
    m_webSocket.close();
#endif

    // Stop any pending reconnect timer
    m_reconnectTimer.stop();

    // Mark as disconnected
    if (m_connected) {
        m_connected = false;
        emit backendConnected(false);
    }

    // Clear auth state
    m_authToken.clear();

    // Connect to backend at the (potentially updated) address
    connectToBackend();
}

// --- Commands ---

void BackendClient::triggerMeasurement(int methodId, int duration, const QVariantMap &metadata)
{
    QJsonObject body;
    body[QLatin1String("method_id")] = methodId;
    body[QLatin1String("duration_s")] = duration;
    body[QLatin1String("trigger_source")] = QStringLiteral("MANUAL");
    if (!metadata.isEmpty()) {
        QJsonObject metaJson;
        for (auto it = metadata.constBegin(); it != metadata.constEnd(); ++it) {
            metaJson[it.key()] = QJsonValue::fromVariant(it.value());
        }
        body[QLatin1String("metadata")] = metaJson;
    }
    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/measure"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (reply) {
        connect(reply, &QNetworkReply::finished, reply, &QNetworkReply::deleteLater);
    }
}

void BackendClient::resetFault()
{
    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/reset"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() == QNetworkReply::NoError) {
            auto json = parseJsonReply(reply);
            m_lastStatus.state = json[QLatin1String("state")].toString(QStringLiteral("IDLE"));
            m_lastStatus.faultCode = 0;
            m_lastStatus.faultMessage.clear();
            emit statusUpdated(m_lastStatus);
        } else {
            reply->deleteLater();
        }
    });
}

// --- Results ---

void BackendClient::fetchHistory(const QVariantMap &params)
{
    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/results/history"),
                              QByteArray(), params);
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            emit errorOccurred(QStringLiteral("history"),
                               QStringLiteral("Failed to fetch history: %1").arg(reply->errorString()));
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        QJsonArray items = json[QLatin1String("results")].toArray();
        QVariantList results;
        QVector<MeasurementSummary> summaries;

        for (const auto &item : items) {
            QJsonObject obj = item.toObject();

            QVariantMap resultMap;
            resultMap[QStringLiteral("measurementId")] = obj[QLatin1String("id")].toInt();
            resultMap[QStringLiteral("timestamp")] = obj[QLatin1String("timestamp")].toString();
            resultMap[QStringLiteral("methodName")] = obj[QLatin1String("method_name")].toString();
            resultMap[QStringLiteral("gradeName")] = obj[QLatin1String("grade_name")].toString();
            resultMap[QStringLiteral("gradeMatch")] = obj[QLatin1String("grade_match")].toDouble();
            resultMap[QStringLiteral("passFail")] = obj[QLatin1String("pass_fail")].toBool();
            resultMap[QStringLiteral("triggerSource")] = obj[QLatin1String("trigger_source")].toString();

            // Include metadata if present
            QVariantMap meta = obj[QLatin1String("metadata")].toObject().toVariantMap();
            if (!meta.isEmpty()) {
                resultMap[QStringLiteral("metadata")] = meta;
            }

            results.append(resultMap);

            MeasurementSummary summary;
            summary.measurementId = obj[QLatin1String("id")].toInt();
            summary.timestamp = obj[QLatin1String("timestamp")].toString();
            summary.methodName = obj[QLatin1String("method_name")].toString();
            summary.gradeName = obj[QLatin1String("grade_name")].toString();
            summary.gradeMatch = obj[QLatin1String("grade_match")].toDouble();
            summary.passFail = obj[QLatin1String("pass_fail")].toBool();
            summary.triggerSource = obj[QLatin1String("trigger_source")].toString();
            summaries.append(summary);
        }

        m_historyModel.setSummaries(summaries);
        emit historyReady(results);
    });
}

void BackendClient::fetchMeasurement(int id)
{
    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/results/%1").arg(id));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply, id]() {
        if (reply->error() != QNetworkReply::NoError) {
            emit errorOccurred(QStringLiteral("measurement"),
                               QStringLiteral("Failed to fetch measurement %1: %2").arg(id).arg(reply->errorString()));
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        MeasurementResult result = parseMeasurementResult(json);
        emit measurementComplete(result);
    });
}

void BackendClient::fetchElementTrends(const QString &element, const QVariantMap &params)
{
    QVariantMap queryParams = params;
    queryParams[QStringLiteral("element")] = element;

    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/results/trends"),
                              QByteArray(), queryParams);
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply, element]() {
        if (reply->error() != QNetworkReply::NoError) {
            emit errorOccurred(QStringLiteral("trends"),
                               QStringLiteral("Failed to fetch trends for %1: %2").arg(element, reply->errorString()));
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        QJsonArray points = json[QLatin1String("points")].toArray();
        QVariantList trendPoints;
        for (const auto &pt : points) {
            QJsonObject ptObj = pt.toObject();
            QVariantMap pointMap;
            pointMap[QStringLiteral("timestamp")] = ptObj[QLatin1String("timestamp")].toString();
            pointMap[QStringLiteral("concentration")] = ptObj[QLatin1String("concentration")].toDouble();
            pointMap[QStringLiteral("stdDev")] = ptObj[QLatin1String("std_dev")].toDouble();
            trendPoints.append(pointMap);
        }
        emit trendsReady(trendPoints);
    });
}

void BackendClient::fetchStatistics(const QVariantMap &params)
{
    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/results/statistics"),
                              QByteArray(), params);
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            emit errorOccurred(QStringLiteral("statistics"),
                               QStringLiteral("Failed to fetch statistics: %1").arg(reply->errorString()));
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        Statistics stats;
        stats.totalMeasurements = json[QLatin1String("total_measurements")].toInt();
        stats.passCount = json[QLatin1String("pass_count")].toInt();
        stats.failCount = json[QLatin1String("fail_count")].toInt();

        QJsonObject byMethod = json[QLatin1String("by_method")].toObject();
        for (auto it = byMethod.begin(); it != byMethod.end(); ++it) {
            stats.byMethod[it.key()] = it.value().toInt();
        }
        QJsonObject byTrigger = json[QLatin1String("by_trigger")].toObject();
        for (auto it = byTrigger.begin(); it != byTrigger.end(); ++it) {
            stats.byTrigger[it.key()] = it.value().toInt();
        }
        emit statisticsReady(stats);
    });
}

void BackendClient::exportCsv(const QVariantMap &params, const QString &savePath)
{
    QVariantMap queryParams = params;
    queryParams[QStringLiteral("format")] = QStringLiteral("csv");

    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/results/export"),
                              QByteArray(), queryParams);
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [reply, savePath]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        QByteArray data = reply->readAll();
        reply->deleteLater();

        if (!savePath.isEmpty()) {
            QFile file(savePath);
            if (file.open(QIODevice::WriteOnly)) {
                file.write(data);
                file.close();
            }
        }
    });
}

// --- Configuration Management (Phase 3) ---

void BackendClient::fetchConfig()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/config"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        emit configReady(json.toVariantMap());
    });
}

void BackendClient::updateXmetConfig(const QVariantMap &settings)
{
    QJsonObject body;
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        body[it.key()] = QJsonValue::fromVariant(it.value());
    }

    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/config/xmet"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        bool reconnecting = json[QLatin1String("reconnecting")].toBool();
        if (success) {
            emit configUpdateResult(true, QString(), reconnecting);
        } else {
            emit configUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update X-MET config")), false);
        }
    });
}

void BackendClient::updatePlcConfig(const QVariantMap &settings)
{
    QJsonObject body;
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        body[it.key()] = QJsonValue::fromVariant(it.value());
    }

    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/config/plc"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        bool reconnecting = json[QLatin1String("reconnecting")].toBool();
        if (success) {
            emit configUpdateResult(true, QString(), reconnecting);
        } else {
            emit configUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update PLC config")), false);
        }
    });
}

void BackendClient::updateMeasurementConfig(const QVariantMap &settings)
{
    QJsonObject body;
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        body[it.key()] = QJsonValue::fromVariant(it.value());
    }

    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/config/measurement"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit configUpdateResult(true, QString(), false);
        } else {
            emit configUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update measurement config")), false);
        }
    });
}

void BackendClient::testXmetConnection(const QString &ip, int port)
{
    QJsonObject body;
    body[QLatin1String("ip")] = ip;
    body[QLatin1String("port")] = port;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/config/test-xmet"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        auto json = parseJsonReply(reply);
        bool success = json[QLatin1String("success")].toBool();
        emit connectionTestResult(QStringLiteral("xmet"), success, json.toVariantMap());
    });
}

void BackendClient::testPlcConnection(const QString &ip, int slot)
{
    QJsonObject body;
    body[QLatin1String("ip")] = ip;
    body[QLatin1String("slot")] = slot;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/config/test-plc"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        auto json = parseJsonReply(reply);
        bool success = json[QLatin1String("success")].toBool();
        emit connectionTestResult(QStringLiteral("plc"), success, json.toVariantMap());
    });
}

void BackendClient::fetchMetadataSchema()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/metadata/schema"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        QJsonArray fieldsArr = json[QLatin1String("fields")].toArray();
        emit metadataSchemaReady(fieldsArr.toVariantList());
    });
}

void BackendClient::updateMetadataSchema(const QVariantList &fields)
{
    QJsonObject body;
    body[QLatin1String("fields")] = QJsonArray::fromVariantList(fields);

    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/metadata/schema"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit metadataSchemaUpdateResult(true, QString());
        } else {
            emit metadataSchemaUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update metadata schema")));
        }
    });
}

void BackendClient::fetchSpecification()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/specification"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        emit specificationReady(json.toVariantMap());
    });
}

void BackendClient::updateSpecification(const QVariantMap &spec)
{
    QJsonObject body = QJsonObject::fromVariantMap(spec);

    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/specification"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit specificationUpdateResult(true, QString());
        } else {
            emit specificationUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update specification")));
        }
    });
}

void BackendClient::fetchElementLibrary()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/element-library"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        emit elementLibraryReady(json.toVariantMap());
    });
}

void BackendClient::updateElementLibrary(const QVariantMap &library)
{
    QJsonObject body = QJsonObject::fromVariantMap(library);

    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/element-library"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit elementLibraryUpdateResult(true, QString());
        } else {
            emit elementLibraryUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update element library")));
        }
    });
}

void BackendClient::updateMeasurementMetadata(int id, const QVariantMap &metadata)
{
    QJsonObject body;
    QJsonObject metaJson;
    for (auto it = metadata.constBegin(); it != metadata.constEnd(); ++it) {
        metaJson[it.key()] = QJsonValue::fromVariant(it.value());
    }
    body[QLatin1String("metadata")] = metaJson;

    auto *reply = makeRequest(QStringLiteral("PUT"),
                              QStringLiteral("/api/v1/results/%1/metadata").arg(id),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit metadataUpdateResult(true, QString());
        } else {
            emit metadataUpdateResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update metadata")));
        }
    });
}

void BackendClient::abortMeasurement(const QString &mode)
{
    QJsonObject body;
    body[QLatin1String("mode")] = mode;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/abort"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        auto json = parseJsonReply(reply);
        QString abortMode = json[QLatin1String("mode")].toString(QStringLiteral("soft"));
        emit abortComplete(abortMode);
    });
}

void BackendClient::deleteMeasurement(int id)
{
    auto *reply = makeRequest(QStringLiteral("DELETE"),
                              QStringLiteral("/api/v1/results/%1").arg(id));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply, id]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        reply->deleteLater();
        emit measurementDeleted(success, id);
    });
}

// --- Authentication ---

void BackendClient::login(const QString &username, const QString &password)
{
    QJsonObject body;
    body[QLatin1String("username")] = username;
    body[QLatin1String("password")] = password;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/auth/login"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);

        if (!success) {
            QString error = json[QLatin1String("detail")].toString(
                QStringLiteral("Authentication failed"));
            emit loginResult(false, error, QString(), QString(), QString(), false);
            return;
        }

        m_authToken = json[QLatin1String("token")].toString();
        QJsonObject user = json[QLatin1String("user")].toObject();
        QString uname = user[QLatin1String("username")].toString();
        QString role = user[QLatin1String("role")].toString();
        QString displayName = user[QLatin1String("display_name")].toString();
        bool mustChange = user[QLatin1String("must_change_password")].toBool();

        emit loginResult(true, QString(), uname, role, displayName, mustChange);
    });
}

void BackendClient::logout()
{
    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/auth/logout"));
    if (reply) {
        connect(reply, &QNetworkReply::finished, reply, &QNetworkReply::deleteLater);
    }
    m_authToken.clear();
}

void BackendClient::changePassword(const QString &currentPassword, const QString &newPassword)
{
    QJsonObject body;
    body[QLatin1String("current_password")] = currentPassword;
    body[QLatin1String("new_password")] = newPassword;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/auth/change-password"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit passwordChanged(true, QString());
        } else {
            emit passwordChanged(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Password change failed")));
        }
    });
}

// --- User management ---

void BackendClient::fetchUsers()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/users"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        QJsonArray usersArr = json[QLatin1String("users")].toArray();
        QVariantList users;
        for (const auto &u : usersArr) {
            QJsonObject uObj = u.toObject();
            QVariantMap userMap;
            userMap[QStringLiteral("username")] = uObj[QLatin1String("username")].toString();
            userMap[QStringLiteral("displayName")] = uObj[QLatin1String("display_name")].toString();
            userMap[QStringLiteral("role")] = uObj[QLatin1String("role")].toString();
            userMap[QStringLiteral("status")] = uObj[QLatin1String("status")].toString();
            userMap[QStringLiteral("lastLogin")] = uObj[QLatin1String("last_login")].toString();
            userMap[QStringLiteral("failedAttempts")] = uObj[QLatin1String("failed_attempts")].toInt();
            users.append(userMap);
        }
        emit usersReady(users);
    });
}

void BackendClient::createUser(const QString &username, const QString &displayName,
                               const QString &role, const QString &password)
{
    QJsonObject body;
    body[QLatin1String("username")] = username;
    body[QLatin1String("display_name")] = displayName;
    body[QLatin1String("role")] = role;
    body[QLatin1String("password")] = password;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/users"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit userCreated(true, QString());
        } else {
            emit userCreated(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to create user")));
        }
    });
}

void BackendClient::updateUser(const QString &username, const QVariantMap &changes)
{
    QJsonObject body;
    for (auto it = changes.constBegin(); it != changes.constEnd(); ++it) {
        body[it.key()] = QJsonValue::fromVariant(it.value());
    }

    auto *reply = makeRequest(QStringLiteral("PUT"),
                              QStringLiteral("/api/v1/users/%1").arg(username),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit userUpdated(true, QString());
        } else {
            emit userUpdated(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to update user")));
        }
    });
}

void BackendClient::unlockUser(const QString &username)
{
    auto *reply = makeRequest(QStringLiteral("POST"),
                              QStringLiteral("/api/v1/users/%1/unlock").arg(username));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit userUnlocked(true, QString());
        } else {
            emit userUnlocked(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Failed to unlock user")));
        }
    });
}

void BackendClient::adminRecovery(const QString &recoveryKey, const QString &newPassword)
{
    QJsonObject body;
    body[QLatin1String("recovery_key")] = recoveryKey;
    body[QLatin1String("new_password")] = newPassword;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/auth/admin-recovery"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            emit adminRecoveryResult(true, QString());
        } else {
            emit adminRecoveryResult(false, json[QLatin1String("detail")].toString(
                QStringLiteral("Recovery failed")));
        }
    });
}

void BackendClient::complianceReset(const QString &confirmation, const QString &password)
{
    QJsonObject body;
    body[QLatin1String("confirmation")] = confirmation;
    body[QLatin1String("password")] = password;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/compliance/reset"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        reply->deleteLater();
        if (success) {
            m_authToken.clear();
            emit complianceResetComplete();
        }
    });
}

// --- Audit Trail (Phase 4) ---

void BackendClient::fetchAuditEntries(const QVariantMap &params)
{
    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/audit"),
                              QByteArray(), params);
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        QJsonArray entriesArr = json[QLatin1String("entries")].toArray();
        int total = json[QLatin1String("total")].toInt();
        QVariantList entries;
        for (const auto &e : entriesArr) {
            QJsonObject eObj = e.toObject();
            QVariantMap entryMap;
            entryMap[QStringLiteral("timestamp")] = eObj[QLatin1String("timestamp")].toString();
            entryMap[QStringLiteral("sequence")] = eObj[QLatin1String("sequence")].toInt();
            entryMap[QStringLiteral("category")] = eObj[QLatin1String("category")].toString();
            entryMap[QStringLiteral("event")] = eObj[QLatin1String("event_type")].toString();
            entryMap[QStringLiteral("username")] = eObj[QLatin1String("username")].toString();
            entryMap[QStringLiteral("entityType")] = eObj[QLatin1String("entity_type")].toString();
            entryMap[QStringLiteral("entityId")] = eObj[QLatin1String("entity_id")].toString();
            entryMap[QStringLiteral("detail")] = QJsonDocument(
                eObj[QLatin1String("detail")].toObject()).toJson(QJsonDocument::Compact);
            entries.append(entryMap);
        }
        emit auditEntriesReady(entries, total);
    });
}

void BackendClient::validateAuditChain(const QVariantMap &params)
{
    QJsonObject body;
    if (params.contains(QStringLiteral("from"))) {
        body[QLatin1String("from_month")] = params[QStringLiteral("from")].toString();
    }
    if (params.contains(QStringLiteral("to"))) {
        body[QLatin1String("to_month")] = params[QStringLiteral("to")].toString();
    }

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/audit/validate"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        auto json = parseJsonReply(reply);
        emit auditValidationResult(json.toVariantMap());
    });
}

void BackendClient::exportAuditLog(const QVariantMap &params, const QString &savePath)
{
    QVariantMap queryParams = params;

    auto *reply = makeRequest(QStringLiteral("GET"),
                              QStringLiteral("/api/v1/audit/export"),
                              QByteArray(), queryParams);
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [reply, savePath]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        QByteArray data = reply->readAll();
        reply->deleteLater();

        if (!savePath.isEmpty()) {
            QFile file(savePath);
            if (file.open(QIODevice::WriteOnly)) {
                file.write(data);
                file.close();
            }
        }
    });
}

void BackendClient::fetchCurrentUser()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/auth/me"));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) {
            reply->deleteLater();
            return;
        }
        auto json = parseJsonReply(reply);
        QString username = json[QLatin1String("username")].toString();
        QString role = json[QLatin1String("role")].toString();
        QString displayName = json[QLatin1String("display_name")].toString();
        emit currentUserReady(username, role, displayName);
    });
}

void BackendClient::activateCompliance(const QString &adminUser, const QString &adminPass,
                                         const QString &displayName)
{
    QJsonObject body;
    body[QLatin1String("admin_user")] = adminUser;
    body[QLatin1String("admin_pass")] = adminPass;
    body[QLatin1String("display_name")] = displayName;

    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/compliance/activate"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool success = (reply->error() == QNetworkReply::NoError);
        auto json = parseJsonReply(reply);
        if (success) {
            QString recoveryKey = json[QLatin1String("recovery_key")].toString();
            emit complianceActivated(true, recoveryKey, QString());
        } else {
            emit complianceActivated(false, QString(),
                json[QLatin1String("detail")].toString(QStringLiteral("Activation failed")));
        }
    });
}

// --- Peripherals (Phase 5) ---

void BackendClient::fetchCameraConfig()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/camera/config"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit cameraConfigReady(json[QLatin1String("cameras")].toArray().toVariantList());
    });
}

void BackendClient::updateCameraConfig(const QVariantList &cameras)
{
    QJsonObject body;
    body[QLatin1String("cameras")] = QJsonArray::fromVariantList(cameras);
    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/camera/config"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool ok = reply->error() == QNetworkReply::NoError;
        auto json = parseJsonReply(reply);
        emit cameraConfigUpdateResult(ok, ok ? QString() : json[QLatin1String("detail")].toString());
    });
}

void BackendClient::captureImage(const QString &cameraId, int measurementId)
{
    QJsonObject body;
    body[QLatin1String("camera_id")] = cameraId;
    body[QLatin1String("measurement_id")] = measurementId;
    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/camera/capture"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit imageCaptured(json[QLatin1String("image_path")].toString(),
                          json[QLatin1String("camera_id")].toString(),
                          json[QLatin1String("measurement_id")].toInt());
    });
}

void BackendClient::fetchScannerConfig()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/scanner/config"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit scannerConfigReady(json.toVariantMap());
    });
}

void BackendClient::updateScannerConfig(const QVariantMap &config)
{
    QJsonObject body = QJsonObject::fromVariantMap(config);
    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/scanner/config"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool ok = reply->error() == QNetworkReply::NoError;
        auto json = parseJsonReply(reply);
        emit scannerConfigUpdateResult(ok, ok ? QString() : json[QLatin1String("detail")].toString());
    });
}

void BackendClient::testScannerConnection(const QVariantMap &params)
{
    QJsonObject body = QJsonObject::fromVariantMap(params);
    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/scanner/test"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        auto json = parseJsonReply(reply);
        bool success = json[QLatin1String("success")].toBool();
        emit connectionTestResult(QStringLiteral("scanner"), success, json.toVariantMap());
    });
}

void BackendClient::fetchStorageConfig()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/config/storage"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit storageConfigReady(json.toVariantMap());
    });
}

void BackendClient::updateStorageConfig(const QVariantMap &settings)
{
    QJsonObject body = QJsonObject::fromVariantMap(settings);
    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/config/storage"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool ok = reply->error() == QNetworkReply::NoError;
        auto json = parseJsonReply(reply);
        emit storageConfigUpdateResult(ok, ok ? QString() : json[QLatin1String("detail")].toString());
    });
}

void BackendClient::testDatabaseConnection(const QVariantMap &params)
{
    QJsonObject body = QJsonObject::fromVariantMap(params);
    auto *reply = makeRequest(QStringLiteral("POST"), QStringLiteral("/api/v1/config/test-database"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        auto json = parseJsonReply(reply);
        bool success = json[QLatin1String("success")].toBool();
        emit connectionTestResult(QStringLiteral("database"), success, json.toVariantMap());
    });
}

void BackendClient::fetchPlcTags()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/plc/tags"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit plcTagsReady(json.toVariantMap());
    });
}

void BackendClient::fetchProximity()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/plc/proximity"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit proximityReady(json[QLatin1String("sample_detected")].toBool());
    });
}

void BackendClient::fetchReportTemplates()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/xapi/report-templates"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit reportTemplatesReady(json[QLatin1String("templates")].toArray().toVariantList());
    });
}

void BackendClient::exportReportPdf(int templateId, const QVariantList &measurementIds,
                                      const QString &savePath)
{
    QStringList idStrings;
    for (const auto &id : measurementIds) {
        idStrings.append(QString::number(id.toInt()));
    }
    QVariantMap params;
    params[QStringLiteral("template_id")] = templateId;
    params[QStringLiteral("measurement_ids")] = idStrings.join(QStringLiteral(","));

    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/xapi/report-pdf"),
                              QByteArray(), params);
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [reply, savePath]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        QByteArray data = reply->readAll();
        reply->deleteLater();
        if (!savePath.isEmpty()) {
            QFile file(savePath);
            if (file.open(QIODevice::WriteOnly)) {
                file.write(data);
                file.close();
            }
        }
    });
}

void BackendClient::fetchPushClientConfig()
{
    auto *reply = makeRequest(QStringLiteral("GET"), QStringLiteral("/api/v1/xapi/push-client"));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() != QNetworkReply::NoError) { reply->deleteLater(); return; }
        auto json = parseJsonReply(reply);
        emit pushClientConfigReady(json.toVariantMap());
    });
}

void BackendClient::updatePushClientConfig(const QVariantMap &config)
{
    QJsonObject body = QJsonObject::fromVariantMap(config);
    auto *reply = makeRequest(QStringLiteral("PUT"), QStringLiteral("/api/v1/xapi/push-client"),
                              QJsonDocument(body).toJson(QJsonDocument::Compact));
    if (!reply) return;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        bool ok = reply->error() == QNetworkReply::NoError;
        auto json = parseJsonReply(reply);
        emit pushClientConfigUpdateResult(ok, ok ? QString() : json[QLatin1String("detail")].toString());
    });
}

// --- WebSocket ---

void BackendClient::setupWebSocket()
{
#ifdef IAPETUS_HAS_WEBSOCKETS
    connect(&m_webSocket, &QWebSocket::connected,
            this, &BackendClient::onWebSocketConnected);
    connect(&m_webSocket, &QWebSocket::disconnected,
            this, &BackendClient::onWebSocketDisconnected);
    connect(&m_webSocket, &QWebSocket::textMessageReceived,
            this, &BackendClient::onWebSocketTextMessage);
#endif
}

void BackendClient::openWebSocket()
{
#ifdef IAPETUS_HAS_WEBSOCKETS
    QUrl wsUrl;
    wsUrl.setScheme(QStringLiteral("ws"));
    wsUrl.setHost(m_config.backendHost());
    wsUrl.setPort(m_config.backendPort());
    wsUrl.setPath(QStringLiteral("/api/v1/ws"));
    if (!m_authToken.isEmpty()) {
        QUrlQuery query;
        query.addQueryItem(QStringLiteral("token"), m_authToken);
        wsUrl.setQuery(query);
    }
    m_webSocket.open(wsUrl);
#endif
}

void BackendClient::onWebSocketConnected()
{
    m_connected = true;
    m_reconnectTimer.stop();
    emit backendConnected(true);
}

void BackendClient::onWebSocketDisconnected()
{
    m_connected = false;
    emit backendConnected(false);

    // Start automatic reconnection with backoff
    scheduleReconnect();
}

void BackendClient::onWebSocketTextMessage(const QString &message)
{
    QJsonDocument doc = QJsonDocument::fromJson(message.toUtf8());
    if (!doc.isObject()) {
        return;
    }

    QJsonObject obj = doc.object();
    QString eventType = obj.value(QLatin1String("event")).toString();
    QJsonObject data = obj.value(QLatin1String("data")).toObject();

    handleWebSocketEvent(eventType, data);
}

void BackendClient::onReconnectTimer()
{
    connectToBackend();
}

void BackendClient::scheduleReconnect()
{
    // Exponential backoff: base -> 2x -> 4x -> ... -> max 60s
    int baseMs = m_config.reconnectIntervalMs();
    if (m_reconnectBackoffMs == 0) {
        m_reconnectBackoffMs = baseMs;
    } else {
        m_reconnectBackoffMs = qMin(m_reconnectBackoffMs * 2, kMaxBackoffMs);
    }
    m_reconnectTimer.setInterval(m_reconnectBackoffMs);
    m_reconnectTimer.start();
}

void BackendClient::handleWebSocketEvent(const QString &eventType, const QJsonObject &data)
{
    if (eventType == QLatin1String("state_changed")) {
        QString newState = data[QLatin1String("state")].toString();
        if (m_lastStatus.state != newState) {
            m_lastStatus.state = newState;
            emit statusUpdated(m_lastStatus);
        }
    }
    else if (eventType == QLatin1String("measurement_progress")) {
        Progress progress;
        progress.elapsedS = data[QLatin1String("elapsed_s")].toInt();
        progress.totalS = data[QLatin1String("total_s")].toInt();
        progress.method = data[QLatin1String("method")].toString();
        progress.subMeasurement = data[QLatin1String("sub_measurement")].toInt();
        progress.totalSub = data[QLatin1String("total_sub")].toInt();
        emit measurementProgress(progress);
    }
    else if (eventType == QLatin1String("measurement_complete")) {
        MeasurementResult result = parseMeasurementResult(data);
        emit measurementComplete(result);
    }
    else if (eventType == QLatin1String("connection_changed")) {
        bool xmet = data[QLatin1String("xmet_connected")].toBool();
        bool plc = data[QLatin1String("plc_connected")].toBool();
        if (m_lastStatus.xmetConnected != xmet || m_lastStatus.plcConnected != plc) {
            m_lastStatus.xmetConnected = xmet;
            m_lastStatus.plcConnected = plc;
            emit statusUpdated(m_lastStatus);
        }
    }
    else if (eventType == QLatin1String("fault")) {
        Fault fault;
        fault.faultCode = data[QLatin1String("fault_code")].toInt();
        fault.message = data[QLatin1String("message")].toString();
        m_lastStatus.faultCode = fault.faultCode;
        m_lastStatus.faultMessage = fault.message;
        emit faultOccurred(fault);
    }
    else if (eventType == QLatin1String("log")) {
        LogEntry entry;
        entry.level = data[QLatin1String("level")].toString();
        entry.message = data[QLatin1String("message")].toString();
        entry.timestamp = data[QLatin1String("timestamp")].toString();
        emit logReceived(entry);
    }
    else if (eventType == QLatin1String("session_expired")) {
        m_authToken.clear();
        emit sessionExpired();
    }
    else if (eventType == QLatin1String("disk_warning")) {
        emit diskWarning(data[QLatin1String("usage_percent")].toInt(),
                         data[QLatin1String("total_gb")].toDouble(),
                         data[QLatin1String("used_gb")].toDouble());
    }
    else if (eventType == QLatin1String("abort_complete")) {
        emit abortComplete(data[QLatin1String("mode")].toString());
    }
    else if (eventType == QLatin1String("proximity_changed")) {
        bool detected = data[QLatin1String("sample_detected")].toBool();
        if (m_lastStatus.proximityOk != detected) {
            m_lastStatus.proximityOk = detected;
            emit proximityChanged(detected);
            emit statusUpdated(m_lastStatus);
        }
    }
    else if (eventType == QLatin1String("camera_captured")) {
        emit cameraCaptured(data[QLatin1String("image_path")].toString(),
                            data[QLatin1String("camera_id")].toString(),
                            data[QLatin1String("measurement_id")].toInt());
    }
    else if (eventType == QLatin1String("scanner_data")) {
        emit scannerDataReceived(
            data[QLatin1String("fields")].toObject().toVariantMap());
    }
}

QUrl BackendClient::buildUrl(const QString &path) const
{
    QUrl url;
    url.setScheme(QStringLiteral("http"));
    url.setHost(m_config.backendHost());
    url.setPort(m_config.backendPort());
    url.setPath(path);
    return url;
}
