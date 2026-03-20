#pragma once

// DemoBackend: Built-in mock backend for --demo mode.
// Implements the same signal interface as BackendClient so QML binds identically.
// Provides synthetic data for all screens without requiring a clymene backend.

#include "Models.h"

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QTimer>

class DemoBackend : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool connected READ isConnected NOTIFY backendConnected)
    Q_PROPERTY(MethodListModel* methodsModel READ methodsModel CONSTANT)
    Q_PROPERTY(HistoryListModel* historyModel READ historyModel CONSTANT)

public:
    explicit DemoBackend(QObject *parent = nullptr);
    ~DemoBackend() override;

    bool isConnected() const;

    // Same Q_INVOKABLE interface as BackendClient
    Q_INVOKABLE void connectToBackend();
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

    // Configuration management methods (Phase 3)
    Q_INVOKABLE void fetchConfig();
    Q_INVOKABLE void updateXmetConfig(const QVariantMap &settings);
    Q_INVOKABLE void updatePlcConfig(const QVariantMap &settings);
    Q_INVOKABLE void updateMeasurementConfig(const QVariantMap &settings);
    Q_INVOKABLE void testXmetConnection(const QString &ip, int port);
    Q_INVOKABLE void testPlcConnection(const QString &ip, int slot);
    Q_INVOKABLE void fetchMetadataSchema();
    Q_INVOKABLE void updateMetadataSchema(const QVariantList &fields);
    Q_INVOKABLE void fetchSpecification();
    Q_INVOKABLE void updateSpecification(const QVariantMap &spec);
    Q_INVOKABLE void fetchElementLibrary();
    Q_INVOKABLE void updateElementLibrary(const QVariantMap &library);
    Q_INVOKABLE void updateMeasurementMetadata(int id, const QVariantMap &metadata);
    Q_INVOKABLE void abortMeasurement(const QString &mode = "auto");
    Q_INVOKABLE void deleteMeasurement(int id);

    // Compliance / user management methods
    Q_INVOKABLE void changePassword(const QString &currentPassword, const QString &newPassword);
    Q_INVOKABLE void fetchUsers();
    Q_INVOKABLE void createUser(const QString &username, const QString &displayName,
                                const QString &role, const QString &password);
    Q_INVOKABLE void updateUser(const QString &username, const QVariantMap &changes);
    Q_INVOKABLE void unlockUser(const QString &username);
    Q_INVOKABLE void adminRecovery(const QString &recoveryKey, const QString &newPassword);
    Q_INVOKABLE void complianceReset(const QString &confirmation, const QString &password);

    // Audit trail methods (Phase 4)
    Q_INVOKABLE void fetchAuditEntries(const QVariantMap &params);
    Q_INVOKABLE void validateAuditChain(const QVariantMap &params);
    Q_INVOKABLE void exportAuditLog(const QVariantMap &params, const QString &savePath);
    Q_INVOKABLE void fetchCurrentUser();
    Q_INVOKABLE void activateCompliance(const QString &adminUser, const QString &adminPass,
                                         const QString &displayName);

    // Peripheral methods (Phase 5)
    Q_INVOKABLE void fetchCameraConfig();
    Q_INVOKABLE void updateCameraConfig(const QVariantList &cameras);
    Q_INVOKABLE void captureImage(const QString &cameraId, int measurementId);
    Q_INVOKABLE void fetchScannerConfig();
    Q_INVOKABLE void updateScannerConfig(const QVariantMap &config);
    Q_INVOKABLE void testScannerConnection(const QVariantMap &params);
    Q_INVOKABLE void fetchStorageConfig();
    Q_INVOKABLE void updateStorageConfig(const QVariantMap &settings);
    Q_INVOKABLE void testDatabaseConnection(const QVariantMap &params);
    Q_INVOKABLE void fetchPlcTags();
    Q_INVOKABLE void fetchProximity();
    Q_INVOKABLE void fetchReportTemplates();
    Q_INVOKABLE void exportReportPdf(int templateId, const QVariantList &measurementIds,
                                      const QString &savePath);
    Q_INVOKABLE void fetchPushClientConfig();
    Q_INVOKABLE void updatePushClientConfig(const QVariantMap &config);

signals:
    // Same signals as BackendClient
    void statusUpdated(const Status &status);
    void measurementProgress(const Progress &progress);
    void measurementComplete(const MeasurementResult &result);
    void faultOccurred(const Fault &fault);
    void logReceived(const LogEntry &entry);
    void backendConnected(bool connected);
    void historyReady(const QVariantList &results);
    void trendsReady(const QVariantList &points);
    void statisticsReady(const Statistics &stats);
    void diskWarning(int usagePercent, double totalGb, double usedGb);
    void abortComplete(const QString &mode);
    void proximityChanged(bool sampleDetected);
    void cameraCaptured(const QString &imagePath, const QString &cameraId, int measurementId);
    void scannerDataReceived(const QVariantMap &fields);
    void loginResult(bool success, const QString &error,
                     const QString &username, const QString &role,
                     const QString &displayName, bool mustChangePassword);
    void sessionExpired();

    // Configuration signals (Phase 3)
    void configReady(const QVariantMap &config);
    void configUpdateResult(bool success, const QString &error, bool reconnecting);
    void connectionTestResult(const QString &target, bool success, const QVariantMap &detail);
    void metadataSchemaReady(const QVariantList &fields);
    void metadataSchemaUpdateResult(bool success, const QString &error);
    void specificationReady(const QVariantMap &spec);
    void specificationUpdateResult(bool success, const QString &error);
    void elementLibraryReady(const QVariantMap &library);
    void elementLibraryUpdateResult(bool success, const QString &error);
    void metadataUpdateResult(bool success, const QString &error);
    void measurementDeleted(bool success, int id);

    // User management signals
    void passwordChanged(bool success, const QString &error);
    void usersReady(const QVariantList &users);
    void userCreated(bool success, const QString &error);
    void userUpdated(bool success, const QString &error);
    void userUnlocked(bool success, const QString &error);
    void adminRecoveryResult(bool success, const QString &error);
    void complianceResetComplete();

    // Audit trail signals (Phase 4)
    void auditEntriesReady(const QVariantList &entries, int total);
    void auditValidationResult(const QVariantMap &result);
    void currentUserReady(const QString &username, const QString &role, const QString &displayName);
    void complianceActivated(bool success, const QString &recoveryKey, const QString &error);

    // Peripheral signals (Phase 5)
    void cameraConfigReady(const QVariantList &cameras);
    void cameraConfigUpdateResult(bool success, const QString &error);
    void imageCaptured(const QString &path, const QString &cameraId, int measurementId);
    void scannerConfigReady(const QVariantMap &config);
    void scannerConfigUpdateResult(bool success, const QString &error);
    void storageConfigReady(const QVariantMap &config);
    void storageConfigUpdateResult(bool success, const QString &error);
    void plcTagsReady(const QVariantMap &tags);
    void proximityReady(bool detected);
    void reportTemplatesReady(const QVariantList &templates);
    void pushClientConfigReady(const QVariantMap &config);
    void pushClientConfigUpdateResult(bool success, const QString &error);

public:
    MethodListModel *methodsModel() { return &m_methodsModel; }
    HistoryListModel *historyModel() { return &m_historyModel; }

private slots:
    void onMeasurementTick();
    void onStateCycleTimer();

private:
    // Mock data generators
    MeasurementResult generateMockResult();
    QVariantList generateMockHistory() const;
    QVariantList generateMockTrends(const QString &element) const;
    Statistics generateMockStatistics() const;
    QVector<int> generateSyntheticSpectrum() const;

    QTimer m_measurementTimer;
    QTimer m_stateCycleTimer;
    int m_measurementElapsed = 0;
    int m_measurementTotal = 10;
    int m_nextMeasurementId = 1;
    int m_cycleState = 0;
    bool m_nextPassFail = true; // Alternates each measurement
    MethodListModel m_methodsModel;
    HistoryListModel m_historyModel;

    QVariantMap m_lastMetadata;

    // Demo config/metadata/spec stores (in-memory)
    QVariantMap m_demoConfig;
    QVariantList m_demoMetadataFields;
    QVariantMap m_demoSpecification;
    QVariantMap m_demoElementLibrary;
    void initDemoConfig();

    // Demo user store (in-memory)
    QVariantList m_demoUsers;
    void initDemoUsers();

    // Demo audit log (in-memory)
    QVariantList m_demoAuditEntries;
    void initDemoAuditEntries();

    // Demo compliance state
    QString m_demoCurrentUser;
    QString m_demoCurrentRole;
    QString m_demoCurrentDisplayName;

    // Demo peripheral stores (in-memory)
    QVariantList m_demoCameras;
    QVariantMap m_demoScannerConfig;
    QVariantMap m_demoStorageConfig;
    void initDemoPeripherals();
};
