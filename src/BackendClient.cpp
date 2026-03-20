// BackendClient: REST + WebSocket client for the clymene Backend API.

#include "BackendClient.h"
#include "Config.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QNetworkReply>
#include <QUrlQuery>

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

void BackendClient::connectToBackend()
{
    // TODO: Fetch /api/v1/health to check backend availability and compliance mode.
    //       Then fetch /api/v1/status and /api/v1/methods.
    //       Open WebSocket to /api/v1/ws.
    //       If compliance mode is active, emit signal to show login dialog.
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

    // Clear auth state -- new backend may have different compliance config
    m_authToken.clear();

    // Connect to backend at the (potentially updated) address
    connectToBackend();
}

void BackendClient::triggerMeasurement(int methodId, int duration)
{
    // TODO: POST /api/v1/measure with JSON body:
    //       { "method_id": methodId, "duration_s": duration, "trigger_source": "MANUAL" }
    Q_UNUSED(methodId)
    Q_UNUSED(duration)
}

void BackendClient::resetFault()
{
    // TODO: POST /api/v1/reset
}

void BackendClient::fetchHistory(const QVariantMap &params)
{
    // TODO: GET /api/v1/results/history with query parameters from params map.
    //       On success, parse JSON array and emit historyReady().
    Q_UNUSED(params)
}

void BackendClient::fetchMeasurement(int id)
{
    // TODO: GET /api/v1/results/{id} with full spectra.
    //       On success, parse JSON and emit measurementComplete().
    Q_UNUSED(id)
}

void BackendClient::fetchElementTrends(const QString &element, const QVariantMap &params)
{
    // TODO: GET /api/v1/results/trends?element=<element> with additional params.
    //       On success, parse JSON array and emit trendsReady().
    Q_UNUSED(element)
    Q_UNUSED(params)
}

void BackendClient::fetchStatistics(const QVariantMap &params)
{
    // TODO: GET /api/v1/results/statistics with query parameters.
    //       On success, parse JSON and emit statisticsReady().
    Q_UNUSED(params)
}

void BackendClient::exportCsv(const QVariantMap &params, const QString &savePath)
{
    // TODO: GET /api/v1/results/export?format=csv with query parameters.
    //       Save response body to savePath.
    Q_UNUSED(params)
    Q_UNUSED(savePath)
}

void BackendClient::login(const QString &username, const QString &password)
{
    // TODO: POST /api/v1/auth/login with JSON body.
    //       On success, store JWT in m_authToken (in-memory only, never written to disk).
    //       Parse response: { token, user: { username, role, display_name, must_change_password } }
    //       Emit loginResult(true, "", username, role, displayName, mustChangePassword).
    //       On failure, emit loginResult(false, errorMessage, "", "", "", false).
    Q_UNUSED(username)
    Q_UNUSED(password)
}

void BackendClient::logout()
{
    // TODO: POST /api/v1/auth/logout.
    //       Clear m_authToken.
    m_authToken.clear();
}

void BackendClient::changePassword(const QString &currentPassword, const QString &newPassword)
{
    // TODO: POST /api/v1/auth/change-password with { current_password, new_password }
    //       On success, emit passwordChanged(true, "").
    //       On failure, emit passwordChanged(false, errorMessage).
    Q_UNUSED(currentPassword)
    Q_UNUSED(newPassword)
}

void BackendClient::fetchUsers()
{
    // TODO: GET /api/v1/users
    //       Parse JSON array of user objects.
    //       Emit usersReady(userList).
}

void BackendClient::createUser(const QString &username, const QString &displayName,
                               const QString &role, const QString &password)
{
    // TODO: POST /api/v1/users with { username, display_name, role, password }
    //       On success, emit userCreated(true, "").
    //       On failure, emit userCreated(false, errorMessage).
    Q_UNUSED(username)
    Q_UNUSED(displayName)
    Q_UNUSED(role)
    Q_UNUSED(password)
}

void BackendClient::updateUser(const QString &username, const QVariantMap &changes)
{
    // TODO: PUT /api/v1/users/{username} with changes map
    //       On success, emit userUpdated(true, "").
    //       On failure, emit userUpdated(false, errorMessage).
    Q_UNUSED(username)
    Q_UNUSED(changes)
}

void BackendClient::unlockUser(const QString &username)
{
    // TODO: POST /api/v1/users/{username}/unlock
    //       On success, emit userUnlocked(true, "").
    //       On failure, emit userUnlocked(false, errorMessage).
    Q_UNUSED(username)
}

void BackendClient::adminRecovery(const QString &recoveryKey, const QString &newPassword)
{
    // TODO: POST /api/v1/auth/admin-recovery with { recovery_key, new_password }
    //       On success, emit adminRecoveryResult(true, "").
    //       On failure, emit adminRecoveryResult(false, errorMessage).
    Q_UNUSED(recoveryKey)
    Q_UNUSED(newPassword)
}

void BackendClient::complianceReset(const QString &confirmation, const QString &password)
{
    // TODO: POST /api/v1/compliance/reset with { confirmation, password }
    //       On success, emit complianceResetComplete().
    Q_UNUSED(confirmation)
    Q_UNUSED(password)
}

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

    // Start automatic reconnection
    m_reconnectTimer.start();
}

void BackendClient::onWebSocketTextMessage(const QString &message)
{
    // Parse WebSocket JSON message and dispatch to appropriate handler
    QJsonDocument doc = QJsonDocument::fromJson(message.toUtf8());
    if (!doc.isObject()) {
        return;
    }

    QJsonObject obj = doc.object();
    QString eventType = obj.value("event").toString();
    QJsonObject data = obj.value("data").toObject();

    handleWebSocketEvent(eventType, data);
}

void BackendClient::onReconnectTimer()
{
    // Attempt to reconnect to the backend
    connectToBackend();
}

void BackendClient::handleWebSocketEvent(const QString &eventType, const QJsonObject &data)
{
    // TODO: Deserialize data into appropriate model types and emit signals.
    //       Event types: state_changed, connection_changed, measurement_progress,
    //       measurement_complete, fault, log, session_expired.
    Q_UNUSED(eventType)
    Q_UNUSED(data)
}

QUrl BackendClient::buildUrl(const QString &path) const
{
    QUrl url;
    url.setScheme("http");
    url.setHost(m_config.backendHost());
    url.setPort(m_config.backendPort());
    url.setPath(path);
    return url;
}
