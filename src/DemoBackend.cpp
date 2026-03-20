// DemoBackend: Built-in mock backend for --demo mode.

#include "DemoBackend.h"

#include <QDateTime>
#include <QtMath>
#include <QRandomGenerator>

namespace {

// Helper: add a Gaussian peak to a spectrum
void addGaussianPeak(QVector<int> &counts, double centerKeV, double amplitude,
                     double sigmaKeV, double slope)
{
    // slope is in eV/channel units (from SpectrumData), energy = channel * slope/1000
    double evPerChannel = slope; // slope field is eV/channel * 1000, but we use slope=20.0 meaning 20 eV/ch
    for (int ch = 0; ch < counts.size(); ++ch) {
        double energyKeV = ch * (evPerChannel / 1000.0);
        double delta = (energyKeV - centerKeV) / sigmaKeV;
        double contribution = amplitude * std::exp(-0.5 * delta * delta);
        counts[ch] += static_cast<int>(contribution);
    }
}

} // anonymous namespace

DemoBackend::DemoBackend(QObject *parent)
    : QObject(parent)
{
    // Populate methods model with 3 hardcoded methods
    QVector<Method> methods = {
        {1, QStringLiteral("Alloy_LE-FP")},
        {2, QStringLiteral("MiningLE-FP")},
        {3, QStringLiteral("Soil-FP")},
    };
    m_methodsModel.setMethods(methods);

    // Measurement progress timer (fires every second during simulated measurement)
    m_measurementTimer.setInterval(1000);
    connect(&m_measurementTimer, &QTimer::timeout,
            this, &DemoBackend::onMeasurementTick);

    // State cycle timer for demo status cycling
    m_stateCycleTimer.setInterval(15000);
    connect(&m_stateCycleTimer, &QTimer::timeout,
            this, &DemoBackend::onStateCycleTimer);

    // Initialize demo config, metadata, spec stores
    initDemoConfig();

    // Initialize demo stores
    initDemoUsers();
    initDemoAuditEntries();
    initDemoPeripherals();

    // Immediately emit connected state on construction
    QTimer::singleShot(100, this, [this]() {
        emit backendConnected(true);

        // Emit initial mock status
        Status status;
        status.state = QStringLiteral("IDLE");
        status.xmetConnected = true;
        status.plcConnected = true;
        status.proximityOk = true;
        status.faultCode = 0;
        status.xmetSerial = QStringLiteral("DEMO-001");
        status.xmetModel = QStringLiteral("X-MET8000 (Demo)");
        status.xmetFirmware = QStringLiteral("2.1.0-demo");
        status.uptimeS = 0.0;
        status.complianceMode = false;
        emit statusUpdated(status);

        // State cycle timer disabled: user controls measurements via UI buttons
        // m_stateCycleTimer.start();
    });
}

DemoBackend::~DemoBackend() = default;

bool DemoBackend::isConnected() const
{
    return true; // Demo backend is always "connected"
}

void DemoBackend::connectToBackend()
{
    // No-op in demo mode; already "connected"
    emit backendConnected(true);
}

void DemoBackend::triggerMeasurement(int methodId, int duration, const QVariantMap &metadata)
{
    Q_UNUSED(methodId)
    m_lastMetadata = metadata;
    // Emit MEASURING state
    Status status;
    status.state = QStringLiteral("MEASURING");
    status.xmetConnected = true;
    status.plcConnected = true;
    status.proximityOk = true;
    status.xmetSerial = QStringLiteral("DEMO-001");
    status.xmetModel = QStringLiteral("X-MET8000 (Demo)");
    status.xmetFirmware = QStringLiteral("2.1.0-demo");
    emit statusUpdated(status);

    // Simulate a measurement with progress events over the requested duration
    m_measurementElapsed = 0;
    m_measurementTotal = (duration > 0) ? duration : 10;
    m_measurementTimer.start();
}

void DemoBackend::resetFault()
{
    // Stop any in-progress measurement
    m_measurementTimer.stop();
    m_measurementElapsed = 0;

    // Simulate fault reset: emit status with IDLE state
    Status status;
    status.state = QStringLiteral("IDLE");
    status.xmetConnected = true;
    status.plcConnected = true;
    status.proximityOk = true;
    status.faultCode = 0;
    status.faultMessage = QString();
    status.xmetSerial = QStringLiteral("DEMO-001");
    status.xmetModel = QStringLiteral("X-MET8000 (Demo)");
    status.xmetFirmware = QStringLiteral("2.1.0-demo");
    emit statusUpdated(status);
}

void DemoBackend::fetchHistory(const QVariantMap &params)
{
    Q_UNUSED(params)
    // Generate 100 mock measurements spanning the last 7 days
    QVariantList history = generateMockHistory();
    m_historyModel.setSummaries({}); // Clear, then repopulate via signal
    emit historyReady(history);
}

void DemoBackend::fetchMeasurement(int id)
{
    Q_UNUSED(id)
    // Return a detailed mock measurement result
    emit measurementComplete(generateMockResult());
}

void DemoBackend::fetchElementTrends(const QString &element, const QVariantMap &params)
{
    Q_UNUSED(params)
    // Return sine-wave concentration trends with realistic noise
    emit trendsReady(generateMockTrends(element));
}

void DemoBackend::fetchStatistics(const QVariantMap &params)
{
    Q_UNUSED(params)
    emit statisticsReady(generateMockStatistics());
}

void DemoBackend::exportCsv(const QVariantMap &params, const QString &savePath)
{
    Q_UNUSED(params)
    Q_UNUSED(savePath)
    // Demo mode: no-op for CSV export
}

// --- Configuration Management (Phase 3 Demo) ---

void DemoBackend::fetchConfig()
{
    emit configReady(m_demoConfig);
}

void DemoBackend::updateXmetConfig(const QVariantMap &settings)
{
    QVariantMap xmet = m_demoConfig[QStringLiteral("xmet")].toMap();
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        if (it.key() != QStringLiteral("persist")) {
            xmet[it.key()] = it.value();
        }
    }
    m_demoConfig[QStringLiteral("xmet")] = xmet;
    emit configUpdateResult(true, QString(), true);
}

void DemoBackend::updatePlcConfig(const QVariantMap &settings)
{
    QVariantMap plc = m_demoConfig[QStringLiteral("plc")].toMap();
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        if (it.key() != QStringLiteral("persist")) {
            plc[it.key()] = it.value();
        }
    }
    m_demoConfig[QStringLiteral("plc")] = plc;
    emit configUpdateResult(true, QString(), true);
}

void DemoBackend::updateMeasurementConfig(const QVariantMap &settings)
{
    QVariantMap meas = m_demoConfig[QStringLiteral("measurement")].toMap();
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        if (it.key() != QStringLiteral("persist")) {
            meas[it.key()] = it.value();
        }
    }
    m_demoConfig[QStringLiteral("measurement")] = meas;
    emit configUpdateResult(true, QString(), false);
}

void DemoBackend::testXmetConnection(const QString &ip, int port)
{
    Q_UNUSED(ip)
    Q_UNUSED(port)
    // Simulate a successful connection test in demo mode
    QVariantMap detail;
    detail[QStringLiteral("success")] = true;
    detail[QStringLiteral("device_type")] = QStringLiteral("X-MET8000 (Demo)");
    detail[QStringLiteral("serial_number")] = QStringLiteral("DEMO-001");
    detail[QStringLiteral("firmware_version")] = QStringLiteral("2.1.0-demo");
    emit connectionTestResult(QStringLiteral("xmet"), true, detail);
}

void DemoBackend::testPlcConnection(const QString &ip, int slot)
{
    Q_UNUSED(ip)
    Q_UNUSED(slot)
    // Simulate a successful PLC connection test in demo mode
    QVariantMap detail;
    detail[QStringLiteral("success")] = true;
    detail[QStringLiteral("plc_name")] = QStringLiteral("CompactLogix Demo");
    detail[QStringLiteral("program")] = QStringLiteral("XMET_Bridge");
    emit connectionTestResult(QStringLiteral("plc"), true, detail);
}

void DemoBackend::fetchMetadataSchema()
{
    emit metadataSchemaReady(m_demoMetadataFields);
}

void DemoBackend::updateMetadataSchema(const QVariantList &fields)
{
    m_demoMetadataFields = fields;
    emit metadataSchemaUpdateResult(true, QString());
}

void DemoBackend::fetchSpecification()
{
    emit specificationReady(m_demoSpecification);
}

void DemoBackend::updateSpecification(const QVariantMap &spec)
{
    m_demoSpecification = spec;
    emit specificationUpdateResult(true, QString());
}

void DemoBackend::fetchElementLibrary()
{
    emit elementLibraryReady(m_demoElementLibrary);
}

void DemoBackend::updateElementLibrary(const QVariantMap &library)
{
    if (library.contains(QStringLiteral("display_order"))) {
        m_demoElementLibrary[QStringLiteral("display_order")] = library[QStringLiteral("display_order")];
    }
    if (library.contains(QStringLiteral("line_library"))) {
        m_demoElementLibrary[QStringLiteral("line_library")] = library[QStringLiteral("line_library")];
    }
    emit elementLibraryUpdateResult(true, QString());
}

void DemoBackend::updateMeasurementMetadata(int id, const QVariantMap &metadata)
{
    Q_UNUSED(id)
    Q_UNUSED(metadata)
    emit metadataUpdateResult(true, QString());
}

void DemoBackend::abortMeasurement(const QString &mode)
{
    // Stop any in-progress measurement
    m_measurementTimer.stop();
    m_measurementElapsed = 0;

    // Return to IDLE
    Status status;
    status.state = QStringLiteral("IDLE");
    status.xmetConnected = true;
    status.plcConnected = true;
    status.proximityOk = true;
    status.faultCode = 0;
    status.xmetSerial = QStringLiteral("DEMO-001");
    status.xmetModel = QStringLiteral("X-MET8000 (Demo)");
    status.xmetFirmware = QStringLiteral("2.1.0-demo");
    emit statusUpdated(status);
    emit abortComplete(mode.isEmpty() ? QStringLiteral("soft") : mode);
}

void DemoBackend::deleteMeasurement(int id)
{
    emit measurementDeleted(true, id);
}

void DemoBackend::initDemoConfig()
{
    QVariantMap xmet;
    xmet[QStringLiteral("ip")] = QStringLiteral("10.0.0.1");
    xmet[QStringLiteral("port")] = 8080;
    xmet[QStringLiteral("usb_mode")] = true;

    QVariantMap plc;
    plc[QStringLiteral("ip")] = QStringLiteral("192.168.1.10");
    plc[QStringLiteral("slot")] = 0;
    plc[QStringLiteral("tag_prefix")] = QStringLiteral("XMET");

    QVariantMap averaging;
    averaging[QStringLiteral("enabled")] = false;
    averaging[QStringLiteral("count")] = 3;

    QVariantMap measurement;
    measurement[QStringLiteral("default_method_id")] = 1;
    measurement[QStringLiteral("default_duration_s")] = 10;
    measurement[QStringLiteral("averaging")] = averaging;

    m_demoConfig[QStringLiteral("xmet")] = xmet;
    m_demoConfig[QStringLiteral("plc")] = plc;
    m_demoConfig[QStringLiteral("measurement")] = measurement;

    // Default metadata fields
    QVariantMap sampleId;
    sampleId[QStringLiteral("name")] = QStringLiteral("sample_id");
    sampleId[QStringLiteral("display_name")] = QStringLiteral("Sample ID");
    sampleId[QStringLiteral("data_type")] = QStringLiteral("text");
    sampleId[QStringLiteral("required")] = false;
    sampleId[QStringLiteral("auto_count")] = false;
    sampleId[QStringLiteral("show_on_collect")] = true;
    sampleId[QStringLiteral("show_on_live")] = true;

    QVariantMap location;
    location[QStringLiteral("name")] = QStringLiteral("location");
    location[QStringLiteral("display_name")] = QStringLiteral("Location");
    location[QStringLiteral("data_type")] = QStringLiteral("text");
    location[QStringLiteral("required")] = false;
    location[QStringLiteral("auto_count")] = false;
    location[QStringLiteral("show_on_collect")] = true;
    location[QStringLiteral("show_on_live")] = true;

    m_demoMetadataFields = { QVariant::fromValue(sampleId), QVariant::fromValue(location) };

    // Default specification
    QVariantMap thresholds;
    thresholds[QStringLiteral("default")] = 0.85;
    thresholds[QStringLiteral("Alloy_LE-FP")] = 0.90;

    QVariantMap feLimits;
    feLimits[QStringLiteral("min")] = 62.0;
    feLimits[QStringLiteral("max")] = 72.0;
    QVariantMap crLimits;
    crLimits[QStringLiteral("min")] = 16.0;
    crLimits[QStringLiteral("max")] = 18.0;
    QVariantMap niLimits;
    niLimits[QStringLiteral("min")] = 10.0;
    niLimits[QStringLiteral("max")] = 14.0;
    QVariantMap moLimits;
    moLimits[QStringLiteral("min")] = 2.0;
    moLimits[QStringLiteral("max")] = 3.0;

    QVariantMap elemLimits;
    elemLimits[QStringLiteral("Fe")] = feLimits;
    elemLimits[QStringLiteral("Cr")] = crLimits;
    elemLimits[QStringLiteral("Ni")] = niLimits;
    elemLimits[QStringLiteral("Mo")] = moLimits;

    m_demoSpecification[QStringLiteral("grade_thresholds")] = thresholds;
    m_demoSpecification[QStringLiteral("element_limits")] = elemLimits;

    // Default element library
    QVariantList displayOrder;
    displayOrder << QStringLiteral("Fe") << QStringLiteral("Cr")
                 << QStringLiteral("Ni") << QStringLiteral("Mo")
                 << QStringLiteral("Mn") << QStringLiteral("Si")
                 << QStringLiteral("Cu") << QStringLiteral("Ti");
    m_demoElementLibrary[QStringLiteral("display_order")] = displayOrder;

    QVariantMap feLines;
    feLines[QStringLiteral("Ka")] = 6.404;
    feLines[QStringLiteral("Kb")] = 7.058;
    QVariantMap crLines;
    crLines[QStringLiteral("Ka")] = 5.415;
    crLines[QStringLiteral("Kb")] = 5.947;
    QVariantMap niLines;
    niLines[QStringLiteral("Ka")] = 7.478;
    niLines[QStringLiteral("Kb")] = 8.265;
    QVariantMap moLines;
    moLines[QStringLiteral("Ka")] = 17.479;
    moLines[QStringLiteral("Kb")] = 19.608;

    QVariantMap lineLib;
    lineLib[QStringLiteral("Fe")] = feLines;
    lineLib[QStringLiteral("Cr")] = crLines;
    lineLib[QStringLiteral("Ni")] = niLines;
    lineLib[QStringLiteral("Mo")] = moLines;
    m_demoElementLibrary[QStringLiteral("line_library")] = lineLib;
}

void DemoBackend::login(const QString &username, const QString &password)
{
    Q_UNUSED(password)

    // In demo mode, accept any credentials and derive role from username
    QString role = QStringLiteral("operator");
    QString displayName = username;

    // Check demo user store for matching user
    for (const auto &u : std::as_const(m_demoUsers)) {
        QVariantMap user = u.toMap();
        if (user.value(QStringLiteral("username")).toString() == username) {
            role = user.value(QStringLiteral("role")).toString();
            displayName = user.value(QStringLiteral("displayName")).toString();
            break;
        }
    }

    // Special role detection for well-known demo usernames
    if (username.contains(QStringLiteral("admin"), Qt::CaseInsensitive)) {
        role = QStringLiteral("administrator");
    } else if (username.contains(QStringLiteral("analyst"), Qt::CaseInsensitive)) {
        role = QStringLiteral("analyst");
    }

    emit loginResult(true, QString(), username, role, displayName, false);
}

void DemoBackend::logout()
{
    // No-op in demo mode
}

void DemoBackend::changePassword(const QString &currentPassword, const QString &newPassword)
{
    Q_UNUSED(currentPassword)

    // Validate password complexity
    bool hasUpper = false, hasDigit = false, hasSpecial = false;
    for (const QChar &ch : newPassword) {
        if (ch.isUpper()) hasUpper = true;
        else if (ch.isDigit()) hasDigit = true;
        else if (!ch.isLetterOrNumber()) hasSpecial = true;
    }

    if (newPassword.length() < 8 || !hasUpper || !hasDigit || !hasSpecial) {
        emit passwordChanged(false, QStringLiteral("Password does not meet complexity requirements"));
        return;
    }

    emit passwordChanged(true, QString());
}

void DemoBackend::fetchUsers()
{
    emit usersReady(m_demoUsers);
}

void DemoBackend::createUser(const QString &username, const QString &displayName,
                             const QString &role, const QString &password)
{
    Q_UNUSED(password)

    // Check for duplicate username
    for (const auto &u : std::as_const(m_demoUsers)) {
        if (u.toMap().value(QStringLiteral("username")).toString() == username) {
            emit userCreated(false, QStringLiteral("Username already exists"));
            return;
        }
    }

    QVariantMap user;
    user[QStringLiteral("username")] = username;
    user[QStringLiteral("displayName")] = displayName;
    user[QStringLiteral("role")] = role;
    user[QStringLiteral("status")] = QStringLiteral("active");
    user[QStringLiteral("lastLogin")] = QString();
    user[QStringLiteral("failedAttempts")] = 0;
    m_demoUsers.append(user);

    emit userCreated(true, QString());
}

void DemoBackend::updateUser(const QString &username, const QVariantMap &changes)
{
    for (int i = 0; i < m_demoUsers.size(); ++i) {
        QVariantMap user = m_demoUsers[i].toMap();
        if (user.value(QStringLiteral("username")).toString() == username) {
            for (auto it = changes.constBegin(); it != changes.constEnd(); ++it) {
                user[it.key()] = it.value();
            }
            m_demoUsers[i] = user;
            emit userUpdated(true, QString());
            return;
        }
    }
    emit userUpdated(false, QStringLiteral("User not found"));
}

void DemoBackend::unlockUser(const QString &username)
{
    for (int i = 0; i < m_demoUsers.size(); ++i) {
        QVariantMap user = m_demoUsers[i].toMap();
        if (user.value(QStringLiteral("username")).toString() == username) {
            user[QStringLiteral("status")] = QStringLiteral("active");
            user[QStringLiteral("failedAttempts")] = 0;
            m_demoUsers[i] = user;
            emit userUnlocked(true, QString());
            return;
        }
    }
    emit userUnlocked(false, QStringLiteral("User not found"));
}

void DemoBackend::adminRecovery(const QString &recoveryKey, const QString &newPassword)
{
    Q_UNUSED(newPassword)

    // In demo mode, accept the recovery key "DEMO-RECOVERY-KEY"
    if (recoveryKey == QStringLiteral("DEMO-RECOVERY-KEY")) {
        emit adminRecoveryResult(true, QString());
    } else {
        emit adminRecoveryResult(false, QStringLiteral("Invalid recovery key"));
    }
}

void DemoBackend::complianceReset(const QString &confirmation, const QString &password)
{
    Q_UNUSED(password)

    if (confirmation != QStringLiteral("RESET")) {
        return; // Should not happen if UI validates
    }

    // Reset demo users to defaults
    initDemoUsers();
    emit complianceResetComplete();
}

void DemoBackend::fetchAuditEntries(const QVariantMap &params)
{
    Q_UNUSED(params)
    // Return demo audit entries (optionally filtered)
    QString category = params.value(QStringLiteral("category")).toString();
    QString username = params.value(QStringLiteral("username")).toString();
    int limit = params.value(QStringLiteral("limit"), 50).toInt();
    int offset = params.value(QStringLiteral("offset"), 0).toInt();

    QVariantList filtered;
    for (const auto &e : std::as_const(m_demoAuditEntries)) {
        QVariantMap entry = e.toMap();
        if (!category.isEmpty() && entry[QStringLiteral("category")] != category)
            continue;
        if (!username.isEmpty() && entry[QStringLiteral("username")] != username)
            continue;
        filtered.append(e);
    }

    int total = filtered.size();
    QVariantList page = filtered.mid(offset, limit);
    emit auditEntriesReady(page, total);
}

void DemoBackend::validateAuditChain(const QVariantMap &params)
{
    Q_UNUSED(params)
    QVariantMap result;
    result[QStringLiteral("chain_intact")] = true;
    result[QStringLiteral("all_hmacs_valid")] = true;
    result[QStringLiteral("entries_checked")] = m_demoAuditEntries.size();
    emit auditValidationResult(result);
}

void DemoBackend::exportAuditLog(const QVariantMap &params, const QString &savePath)
{
    Q_UNUSED(params)
    Q_UNUSED(savePath)
    // Demo mode: no-op for audit export
}

void DemoBackend::fetchCurrentUser()
{
    emit currentUserReady(m_demoCurrentUser, m_demoCurrentRole, m_demoCurrentDisplayName);
}

void DemoBackend::activateCompliance(const QString &adminUser, const QString &adminPass,
                                       const QString &displayName)
{
    Q_UNUSED(adminPass)
    m_demoCurrentUser = adminUser;
    m_demoCurrentRole = QStringLiteral("administrator");
    m_demoCurrentDisplayName = displayName.isEmpty() ? adminUser : displayName;
    emit complianceActivated(true, QStringLiteral("DEMO-RECOVERY-KEY"), QString());
}

// --- Peripherals (Phase 5 Demo) ---

void DemoBackend::fetchCameraConfig()
{
    emit cameraConfigReady(m_demoCameras);
}

void DemoBackend::updateCameraConfig(const QVariantList &cameras)
{
    m_demoCameras = cameras;
    emit cameraConfigUpdateResult(true, QString());
}

void DemoBackend::captureImage(const QString &cameraId, int measurementId)
{
    QString path = QStringLiteral("2026/03/20/%1/%2.jpg").arg(measurementId).arg(cameraId);
    emit imageCaptured(path, cameraId, measurementId);
}

void DemoBackend::fetchScannerConfig()
{
    emit scannerConfigReady(m_demoScannerConfig);
}

void DemoBackend::updateScannerConfig(const QVariantMap &config)
{
    for (auto it = config.constBegin(); it != config.constEnd(); ++it) {
        m_demoScannerConfig[it.key()] = it.value();
    }
    emit scannerConfigUpdateResult(true, QString());
}

void DemoBackend::testScannerConnection(const QVariantMap &params)
{
    Q_UNUSED(params)
    QVariantMap detail;
    detail[QStringLiteral("success")] = true;
    detail[QStringLiteral("device")] = QStringLiteral("/dev/ttyUSB0");
    emit connectionTestResult(QStringLiteral("scanner"), true, detail);
}

void DemoBackend::fetchStorageConfig()
{
    emit storageConfigReady(m_demoStorageConfig);
}

void DemoBackend::updateStorageConfig(const QVariantMap &settings)
{
    for (auto it = settings.constBegin(); it != settings.constEnd(); ++it) {
        m_demoStorageConfig[it.key()] = it.value();
    }
    emit storageConfigUpdateResult(true, QString());
}

void DemoBackend::testDatabaseConnection(const QVariantMap &params)
{
    Q_UNUSED(params)
    QVariantMap detail;
    detail[QStringLiteral("success")] = true;
    detail[QStringLiteral("server_version")] = QStringLiteral("SQLite 3.40.0 (Demo)");
    emit connectionTestResult(QStringLiteral("database"), true, detail);
}

void DemoBackend::fetchPlcTags()
{
    QVariantMap tags;
    tags[QStringLiteral("timestamp")] = QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
    tags[QStringLiteral("connected")] = true;

    QVariantMap inputs;
    inputs[QStringLiteral("trigger")] = false;
    inputs[QStringLiteral("method_id")] = 1;
    inputs[QStringLiteral("duration")] = 10;
    inputs[QStringLiteral("abort")] = false;
    inputs[QStringLiteral("reset")] = false;
    tags[QStringLiteral("input_tags")] = inputs;

    QVariantMap outputs;
    outputs[QStringLiteral("ready")] = true;
    outputs[QStringLiteral("busy")] = false;
    outputs[QStringLiteral("done")] = false;
    outputs[QStringLiteral("fault")] = false;
    outputs[QStringLiteral("fault_code")] = 0;
    outputs[QStringLiteral("connected")] = true;
    outputs[QStringLiteral("prox_ok")] = true;
    tags[QStringLiteral("output_tags")] = outputs;

    emit plcTagsReady(tags);
}

void DemoBackend::fetchProximity()
{
    emit proximityReady(true);
}

void DemoBackend::fetchReportTemplates()
{
    QVariantList templates;
    QVariantMap t1;
    t1[QStringLiteral("id")] = 1;
    t1[QStringLiteral("name")] = QStringLiteral("Standard Report");
    QVariantMap t2;
    t2[QStringLiteral("id")] = 2;
    t2[QStringLiteral("name")] = QStringLiteral("Detailed Report");
    templates << t1 << t2;
    emit reportTemplatesReady(templates);
}

void DemoBackend::exportReportPdf(int templateId, const QVariantList &measurementIds,
                                    const QString &savePath)
{
    Q_UNUSED(templateId)
    Q_UNUSED(measurementIds)
    Q_UNUSED(savePath)
    // Demo: no-op
}

void DemoBackend::fetchPushClientConfig()
{
    QVariantMap config;
    config[QStringLiteral("enabled")] = false;
    config[QStringLiteral("url")] = QString();
    config[QStringLiteral("format")] = QStringLiteral("xml");
    config[QStringLiteral("include_spectra")] = false;
    emit pushClientConfigReady(config);
}

void DemoBackend::updatePushClientConfig(const QVariantMap &config)
{
    Q_UNUSED(config)
    emit pushClientConfigUpdateResult(true, QString());
}

void DemoBackend::initDemoPeripherals()
{
    // Demo cameras
    QVariantMap cam0;
    cam0[QStringLiteral("id")] = QStringLiteral("camera_0");
    cam0[QStringLiteral("device_path")] = QStringLiteral("/dev/video0");
    cam0[QStringLiteral("enabled")] = true;
    cam0[QStringLiteral("capture_mode")] = QStringLiteral("automatic");
    cam0[QStringLiteral("function")] = QStringLiteral("overview");
    cam0[QStringLiteral("resolution")] = QStringLiteral("1280x720");
    QVariantMap cam1;
    cam1[QStringLiteral("id")] = QStringLiteral("camera_1");
    cam1[QStringLiteral("device_path")] = QStringLiteral("/dev/video1");
    cam1[QStringLiteral("enabled")] = false;
    cam1[QStringLiteral("capture_mode")] = QStringLiteral("manual");
    cam1[QStringLiteral("function")] = QStringLiteral("detail");
    cam1[QStringLiteral("resolution")] = QStringLiteral("1920x1080");
    m_demoCameras = { cam0, cam1 };

    // Demo scanner
    m_demoScannerConfig[QStringLiteral("enabled")] = false;
    m_demoScannerConfig[QStringLiteral("connection_type")] = QStringLiteral("usb");
    m_demoScannerConfig[QStringLiteral("device_path")] = QStringLiteral("/dev/ttyUSB0");
    m_demoScannerConfig[QStringLiteral("baud_rate")] = 9600;
    m_demoScannerConfig[QStringLiteral("connected")] = false;

    // Demo storage config
    QVariantMap storage;
    storage[QStringLiteral("base_dir")] = QStringLiteral("/var/lib/clymene/data");
    m_demoStorageConfig[QStringLiteral("storage")] = storage;

    QVariantMap exportCfg;
    exportCfg[QStringLiteral("export_dir")] = QStringLiteral("/var/lib/clymene/export");
    exportCfg[QStringLiteral("csv_delimiter")] = QStringLiteral(",");
    m_demoStorageConfig[QStringLiteral("export")] = exportCfg;

    QVariantMap retention;
    retention[QStringLiteral("archive_retention_days")] = 365;
    retention[QStringLiteral("auto_purge")] = false;
    m_demoStorageConfig[QStringLiteral("retention")] = retention;

    QVariantMap diskUsage;
    diskUsage[QStringLiteral("total_gb")] = 500.0;
    diskUsage[QStringLiteral("used_gb")] = 125.0;
    diskUsage[QStringLiteral("usage_percent")] = 25.0;
    m_demoStorageConfig[QStringLiteral("disk_usage")] = diskUsage;
}

void DemoBackend::initDemoAuditEntries()
{
    m_demoAuditEntries.clear();

    QStringList categories = {
        QStringLiteral("AUTH"), QStringLiteral("MEASURE"),
        QStringLiteral("CONFIG"), QStringLiteral("SYSTEM"),
        QStringLiteral("EXPORT")
    };
    QStringList events = {
        QStringLiteral("LOGIN"), QStringLiteral("MEASUREMENT_TRIGGERED"),
        QStringLiteral("XMET_CONFIG_CHANGED"), QStringLiteral("SERVICE_STARTED"),
        QStringLiteral("CSV_EXPORTED"), QStringLiteral("LOGOUT"),
        QStringLiteral("MEASUREMENT_COMPLETE"), QStringLiteral("SPEC_UPDATED"),
        QStringLiteral("FAULT_CLEARED"), QStringLiteral("REPORT_GENERATED")
    };
    QStringList users = {
        QStringLiteral("operator1"), QStringLiteral("admin"),
        QStringLiteral("analyst1"), QStringLiteral("system")
    };

    QDateTime now = QDateTime::currentDateTimeUtc();
    for (int i = 0; i < 50; ++i) {
        QVariantMap entry;
        entry[QStringLiteral("timestamp")] = now.addSecs(-i * 3600).toString(Qt::ISODate);
        entry[QStringLiteral("sequence")] = i;
        entry[QStringLiteral("category")] = categories.at(i % categories.size());
        entry[QStringLiteral("event")] = events.at(i % events.size());
        entry[QStringLiteral("username")] = users.at(i % users.size());
        entry[QStringLiteral("detail")] = QStringLiteral("Demo audit entry #%1").arg(50 - i);
        m_demoAuditEntries.append(entry);
    }
}

void DemoBackend::initDemoUsers()
{
    m_demoUsers.clear();

    auto makeUser = [](const QString &uname, const QString &dname,
                       const QString &role, const QString &status) {
        QVariantMap u;
        u[QStringLiteral("username")] = uname;
        u[QStringLiteral("displayName")] = dname;
        u[QStringLiteral("role")] = role;
        u[QStringLiteral("status")] = status;
        u[QStringLiteral("lastLogin")] = QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
        u[QStringLiteral("failedAttempts")] = 0;
        return QVariant::fromValue(u);
    };

    m_demoUsers = {
        makeUser(QStringLiteral("admin"), QStringLiteral("Administrator"),
                 QStringLiteral("administrator"), QStringLiteral("active")),
        makeUser(QStringLiteral("operator1"), QStringLiteral("John Operator"),
                 QStringLiteral("operator"), QStringLiteral("active")),
        makeUser(QStringLiteral("analyst1"), QStringLiteral("Jane Analyst"),
                 QStringLiteral("analyst"), QStringLiteral("locked")),
    };
}

void DemoBackend::onMeasurementTick()
{
    m_measurementElapsed++;

    // Emit progress event
    Progress progress;
    progress.elapsedS = m_measurementElapsed;
    progress.totalS = m_measurementTotal;
    progress.method = QStringLiteral("Alloy_LE-FP");
    progress.subMeasurement = 1;
    progress.totalSub = 1;
    emit measurementProgress(progress);

    if (m_measurementElapsed >= m_measurementTotal) {
        m_measurementTimer.stop();

        // Emit completed measurement result
        MeasurementResult result = generateMockResult();
        emit measurementComplete(result);

        // Return to IDLE state
        Status status;
        status.state = QStringLiteral("IDLE");
        status.xmetConnected = true;
        status.plcConnected = true;
        status.proximityOk = true;
        status.faultCode = 0;
        status.xmetSerial = QStringLiteral("DEMO-001");
        status.xmetModel = QStringLiteral("X-MET8000 (Demo)");
        status.xmetFirmware = QStringLiteral("2.1.0-demo");
        emit statusUpdated(status);
    }
}

void DemoBackend::onStateCycleTimer()
{
    // Cycle through states to show the GUI in action during demos
    switch (m_cycleState % 3) {
    case 0:
        // IDLE -> trigger a measurement
        triggerMeasurement(1, 10);
        break;
    case 1:
        // Measurement is in progress (handled by onMeasurementTick)
        break;
    case 2:
        // Stay IDLE for one cycle
        break;
    }
    m_cycleState++;
}

MeasurementResult DemoBackend::generateMockResult()
{
    auto *rng = QRandomGenerator::global();

    MeasurementResult result;
    result.measurementId = m_nextMeasurementId++;
    result.timestamp = QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
    result.methodName = QStringLiteral("Alloy_LE-FP");
    result.durationS = m_measurementTotal;
    result.gradeName = m_nextPassFail ? QStringLiteral("SS 316") : QStringLiteral("Unknown Alloy");
    result.gradeMatch = m_nextPassFail ? (95.0 + rng->bounded(5.0)) : (60.0 + rng->bounded(20.0));
    result.passFail = m_nextPassFail;
    result.triggerSource = QStringLiteral("MANUAL");
    result.resultType = QStringLiteral("concentration");
    result.isAveraged = false;
    result.averageCount = 1;
    result.metadata = m_lastMetadata;
    result.capturedImages = {};
    m_nextPassFail = !m_nextPassFail; // Alternate for next measurement

    // Elements for SS316 stainless steel with specification limits
    auto makeElement = [](const QString &sym, double conc, double sd, const QString &unit,
                          double specMin, double specMax) {
        QVariantMap m;
        m[QStringLiteral("symbol")] = sym;
        m[QStringLiteral("concentration")] = conc;
        m[QStringLiteral("stdDev")] = sd;
        m[QStringLiteral("unit")] = unit;
        m[QStringLiteral("specMin")] = specMin;
        m[QStringLiteral("specMax")] = specMax;
        return QVariant::fromValue(m);
    };

    // SS316 spec limits (ASTM A240): when passFail is false, push some elements out of spec
    double feConc = 67.0 + rng->bounded(2.0) - 1.0;
    double crConc = 17.0 + rng->bounded(1.0) - 0.5;
    double niConc = 12.0 + rng->bounded(0.6) - 0.3;
    double moConc = 2.5 + rng->bounded(0.4) - 0.2;
    double mnConc = 1.0 + rng->bounded(0.2) - 0.1;
    double siConc = 0.5 + rng->bounded(0.1) - 0.05;

    if (!result.passFail) {
        // Push Cr and Mo out of spec for FAIL results
        crConc = 14.5 + rng->bounded(1.0);  // Below 16.0 min
        moConc = 1.5 + rng->bounded(0.5);   // Below 2.0 min
    }

    result.elements = {
        makeElement(QStringLiteral("Fe"), feConc, 0.26, QStringLiteral("%"), 62.0, 72.0),
        makeElement(QStringLiteral("Cr"), crConc, 0.15, QStringLiteral("%"), 16.0, 18.0),
        makeElement(QStringLiteral("Ni"), niConc, 0.12, QStringLiteral("%"), 10.0, 14.0),
        makeElement(QStringLiteral("Mo"), moConc, 0.08, QStringLiteral("%"), 2.0, 3.0),
        makeElement(QStringLiteral("Mn"), mnConc, 0.05, QStringLiteral("%"), 0.0, 2.0),
        makeElement(QStringLiteral("Si"), siConc, 0.03, QStringLiteral("%"), 0.0, 0.75),
    };

    // Spectrum data
    QVector<int> counts = generateSyntheticSpectrum();
    QVariantMap spectrumMap;
    spectrumMap[QStringLiteral("conditionIndex")] = 0;
    spectrumMap[QStringLiteral("voltageKv")] = 40.0;
    spectrumMap[QStringLiteral("currentUa")] = 15.0;
    spectrumMap[QStringLiteral("liveTimeS")] = static_cast<double>(m_measurementTotal);
    spectrumMap[QStringLiteral("slope")] = 20.0;
    spectrumMap[QStringLiteral("intercept")] = 0.0;
    QVariantList countsList;
    countsList.reserve(counts.size());
    for (int c : counts) {
        countsList.append(c);
    }
    spectrumMap[QStringLiteral("counts")] = countsList;
    result.spectra = { QVariant::fromValue(spectrumMap) };

    return result;
}

QVariantList DemoBackend::generateMockHistory() const
{
    auto *rng = QRandomGenerator::global();
    QVariantList history;
    history.reserve(100);

    const QStringList methods = {
        QStringLiteral("Alloy_LE-FP"),
        QStringLiteral("MiningLE-FP"),
        QStringLiteral("Soil-FP"),
    };
    const QStringList grades = {
        QStringLiteral("SS 316"),
        QStringLiteral("SS 304"),
        QStringLiteral("Brass CuZn37"),
        QStringLiteral("Ti-6Al-4V"),
        QStringLiteral("Inconel 625"),
    };
    const QStringList triggers = {
        QStringLiteral("MANUAL"),
        QStringLiteral("PLC"),
    };

    QDateTime now = QDateTime::currentDateTimeUtc();
    for (int i = 0; i < 100; ++i) {
        QVariantMap entry;
        entry[QStringLiteral("measurementId")] = i + 1;
        entry[QStringLiteral("timestamp")] = now.addSecs(-i * 6048).toString(Qt::ISODate);
        entry[QStringLiteral("methodName")] = methods.at(i % methods.size());
        entry[QStringLiteral("gradeName")] = grades.at(i % grades.size());
        double match = 80.0 + rng->bounded(20.0);
        entry[QStringLiteral("gradeMatch")] = match;
        entry[QStringLiteral("passFail")] = (match > 85.0);
        entry[QStringLiteral("triggerSource")] = triggers.at(i % triggers.size());
        QVariantMap meta;
        meta[QStringLiteral("Sample Name")] = QStringLiteral("Sample-%1").arg(i + 1);
        entry[QStringLiteral("metadata")] = meta;
        history.append(entry);
    }
    return history;
}

QVariantList DemoBackend::generateMockTrends(const QString &element) const
{
    auto *rng = QRandomGenerator::global();
    QVariantList points;
    points.reserve(168);

    // Base concentration by element
    double base = 1.0;
    if (element == QStringLiteral("Fe")) base = 67.0;
    else if (element == QStringLiteral("Cr")) base = 17.0;
    else if (element == QStringLiteral("Ni")) base = 12.0;
    else if (element == QStringLiteral("Mo")) base = 2.5;
    else if (element == QStringLiteral("Mn")) base = 1.0;
    else if (element == QStringLiteral("Si")) base = 0.5;

    QDateTime now = QDateTime::currentDateTimeUtc();
    for (int i = 0; i < 168; ++i) {
        QVariantMap point;
        point[QStringLiteral("timestamp")] = now.addSecs(-i * 3600).toString(Qt::ISODate);
        double concentration = base + 2.0 * std::sin(2.0 * M_PI * i / 24.0)
                               + (rng->bounded(1.0) - 0.5);
        point[QStringLiteral("concentration")] = concentration;
        point[QStringLiteral("stdDev")] = 0.1 + rng->bounded(0.3);
        points.append(point);
    }
    return points;
}

Statistics DemoBackend::generateMockStatistics() const
{
    Statistics stats;
    stats.totalMeasurements = 500;
    stats.passCount = 475;
    stats.failCount = 25;
    stats.byMethod = {
        {QStringLiteral("Alloy_LE-FP"), 350},
        {QStringLiteral("MiningLE-FP"), 100},
        {QStringLiteral("Soil-FP"), 50},
    };
    stats.byTrigger = {
        {QStringLiteral("MANUAL"), 200},
        {QStringLiteral("PLC"), 300},
    };
    return stats;
}

QVector<int> DemoBackend::generateSyntheticSpectrum() const
{
    auto *rng = QRandomGenerator::global();
    const int numChannels = 2048;
    const double slopeEvPerCh = 20.0; // 20 eV per channel
    QVector<int> counts(numChannels, 0);

    // Bremsstrahlung continuum
    for (int ch = 0; ch < numChannels; ++ch) {
        double energyKeV = ch * slopeEvPerCh / 1000.0;
        counts[ch] = static_cast<int>(5000.0 * std::exp(-0.15 * energyKeV));
    }

    // Characteristic X-ray peaks (element, energy keV, amplitude)
    addGaussianPeak(counts, 6.404, 8000.0, 0.08, slopeEvPerCh);  // Fe Ka
    addGaussianPeak(counts, 7.058, 1600.0, 0.08, slopeEvPerCh);  // Fe Kb
    addGaussianPeak(counts, 5.415, 5000.0, 0.08, slopeEvPerCh);  // Cr Ka
    addGaussianPeak(counts, 5.947, 1000.0, 0.08, slopeEvPerCh);  // Cr Kb
    addGaussianPeak(counts, 7.472, 3000.0, 0.08, slopeEvPerCh);  // Ni Ka
    addGaussianPeak(counts, 8.265, 600.0, 0.08, slopeEvPerCh);   // Ni Kb
    addGaussianPeak(counts, 17.479, 1500.0, 0.12, slopeEvPerCh); // Mo Ka

    // Poisson noise
    for (int ch = 0; ch < numChannels; ++ch) {
        if (counts[ch] > 0) {
            int noise = static_cast<int>(std::sqrt(static_cast<double>(counts[ch])));
            if (noise > 0) {
                counts[ch] += rng->bounded(-noise, noise + 1);
            }
        }
        if (counts[ch] < 0) counts[ch] = 0;
    }

    return counts;
}
