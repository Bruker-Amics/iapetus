#pragma once

#include <QMainWindow>
#include <QTimer>

#include "grpc/xrf_client.h"

QT_BEGIN_NAMESPACE
namespace Ui { class MainWindow; }
QT_END_NAMESPACE

/**
 * @brief The MainWindow class provides the primary application window.
 *
 * It owns the XrfClient for gRPC communication and manages the UI state
 * machine (idle → measuring → results).
 */
class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    explicit MainWindow(const QString &defaultHost = QStringLiteral("localhost"),
                        int defaultPort = 50051,
                        QWidget *parent = nullptr);
    ~MainWindow() override;

private slots:
    void onConnectClicked();
    void onStartMeasurementClicked();
    void onStopMeasurementClicked();
    void onStatusPollTimeout();
    void onSpectrumUpdate(const QVector<double> &counts, double elapsedSeconds, bool isFinal);
    void onMeasurementFinished(const QString &measurementId);
    void onClientError(const QString &errorMessage);

private:
    void setupConnections();
    void setConnected(bool connected);
    void setMeasuring(bool measuring);
    void updateStatusLabel(const QString &text);
    void displayResults(const QVector<XrfClient::ElementResult> &results);

    Ui::MainWindow      *m_ui{nullptr};
    XrfClient           *m_client{nullptr};
    QTimer              *m_statusPollTimer{nullptr};
    QString              m_currentMeasurementId;
    bool                 m_connected{false};
};
