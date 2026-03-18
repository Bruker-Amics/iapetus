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
    Q_INVOKABLE void triggerMeasurement(int methodId, int duration);
    Q_INVOKABLE void resetFault();
    Q_INVOKABLE void fetchHistory(const QVariantMap &params);
    Q_INVOKABLE void fetchMeasurement(int id);
    Q_INVOKABLE void fetchElementTrends(const QString &element, const QVariantMap &params);
    Q_INVOKABLE void fetchStatistics(const QVariantMap &params);
    Q_INVOKABLE void exportCsv(const QVariantMap &params, const QString &savePath);
    Q_INVOKABLE void login(const QString &username, const QString &password);
    Q_INVOKABLE void logout();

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
    void loginResult(bool success, const QString &error);
    void sessionExpired();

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
    MethodListModel m_methodsModel;
    HistoryListModel m_historyModel;
};
