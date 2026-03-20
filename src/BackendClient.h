#pragma once

// BackendClient: REST + WebSocket client for the clymene Backend API.
// Manages all communication with clymene on localhost:8100.
// Emits Qt signals for each WebSocket event type so QML can bind directly.

#include "Models.h"

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QNetworkAccessManager>
#include <QTimer>

#ifdef IAPETUS_HAS_WEBSOCKETS
#include <QWebSocket>
#endif

class Config;

class BackendClient : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool connected READ isConnected NOTIFY backendConnected)
    Q_PROPERTY(MethodListModel* methodsModel READ methodsModel CONSTANT)
    Q_PROPERTY(HistoryListModel* historyModel READ historyModel CONSTANT)

public:
    explicit BackendClient(Config &config, QObject *parent = nullptr);
    ~BackendClient() override;

    bool isConnected() const;

    // REST API methods (called from QML)
    Q_INVOKABLE void connectToBackend();
    Q_INVOKABLE void reconnect();
    Q_INVOKABLE void triggerMeasurement(int methodId, int duration,
                                         const QVariantMap &metadata = QVariantMap());
    Q_INVOKABLE void resetFault();
    Q_INVOKABLE void fetchHistory(const QVariantMap &params);
    Q_INVOKABLE void fetchMeasurement(int id);
    Q_INVOKABLE void fetchElementTrends(const QString &element, const QVariantMap &params);
    Q_INVOKABLE void fetchStatistics(const QVariantMap &params);
    Q_INVOKABLE void exportCsv(const QVariantMap &params, const QString &savePath);
    Q_INVOKABLE void login(const QString &username, const QString &password);
    Q_INVOKABLE void logout();

    // Compliance / user management methods
    Q_INVOKABLE void changePassword(const QString &currentPassword, const QString &newPassword);
    Q_INVOKABLE void fetchUsers();
    Q_INVOKABLE void createUser(const QString &username, const QString &displayName,
                                const QString &role, const QString &password);
    Q_INVOKABLE void updateUser(const QString &username, const QVariantMap &changes);
    Q_INVOKABLE void unlockUser(const QString &username);
    Q_INVOKABLE void adminRecovery(const QString &recoveryKey, const QString &newPassword);
    Q_INVOKABLE void complianceReset(const QString &confirmation, const QString &password);

signals:
    // WebSocket event signals
    void statusUpdated(const Status &status);
    void measurementProgress(const Progress &progress);
    void measurementComplete(const MeasurementResult &result);
    void faultOccurred(const Fault &fault);
    void logReceived(const LogEntry &entry);

    // Connection state
    void backendConnected(bool connected);

    // Async response signals
    void historyReady(const QVariantList &results);
    void trendsReady(const QVariantList &points);
    void statisticsReady(const Statistics &stats);

    // WebSocket push signals
    void diskWarning(int usagePercent, double totalGb, double usedGb);
    void abortComplete(const QString &mode);
    void proximityChanged(bool sampleDetected);
    void cameraCaptured(const QString &imagePath, const QString &cameraId, int measurementId);
    void scannerDataReceived(const QVariantMap &fields);

    // Authentication signals
    void loginResult(bool success, const QString &error,
                     const QString &username, const QString &role,
                     const QString &displayName, bool mustChangePassword);
    void sessionExpired();

    // User management signals
    void passwordChanged(bool success, const QString &error);
    void usersReady(const QVariantList &users);
    void userCreated(bool success, const QString &error);
    void userUpdated(bool success, const QString &error);
    void userUnlocked(bool success, const QString &error);
    void adminRecoveryResult(bool success, const QString &error);
    void complianceResetComplete();

private slots:
    void onWebSocketConnected();
    void onWebSocketDisconnected();
    void onWebSocketTextMessage(const QString &message);
    void onReconnectTimer();

public:
    MethodListModel *methodsModel() { return &m_methodsModel; }
    HistoryListModel *historyModel() { return &m_historyModel; }

private:
    void setupWebSocket();
    void openWebSocket();
    void handleWebSocketEvent(const QString &eventType, const QJsonObject &data);
    QUrl buildUrl(const QString &path) const;
    QNetworkReply *makeRequest(const QString &method, const QString &path,
                               const QByteArray &body = QByteArray());
    QNetworkReply *makeRequest(const QString &method, const QString &path,
                               const QByteArray &body,
                               const QVariantMap &queryParams);
    QJsonObject parseJsonReply(QNetworkReply *reply);
    MeasurementResult parseMeasurementResult(const QJsonObject &json);
    QUrlQuery buildQuery(const QVariantMap &params) const;

    Config &m_config;
    QNetworkAccessManager m_networkManager;
#ifdef IAPETUS_HAS_WEBSOCKETS
    QWebSocket m_webSocket;
#endif
    QTimer m_reconnectTimer;
    bool m_connected = false;
    QString m_authToken; // JWT for compliance mode (in-memory only)
    Status m_lastStatus;
    MethodListModel m_methodsModel;
    HistoryListModel m_historyModel;
};
