#include "mainwindow.h"
#include "ui_mainwindow.h"

#include <QMessageBox>
#include <QTableWidget>
#include <QHeaderView>

static constexpr int kStatusPollIntervalMs = 2000;

MainWindow::MainWindow(const QString &defaultHost, int defaultPort, QWidget *parent)
    : QMainWindow(parent)
    , m_ui(new Ui::MainWindow)
    , m_client(new XrfClient(this))
    , m_statusPollTimer(new QTimer(this))
{
    m_ui->setupUi(this);
    setupConnections();

    m_statusPollTimer->setInterval(kStatusPollIntervalMs);

    // Pre-populate connection fields from constructor arguments.
    m_ui->hostLineEdit->setText(defaultHost);
    m_ui->portSpinBox->setValue(defaultPort);

    setConnected(false);
}

MainWindow::~MainWindow()
{
    delete m_ui;
}

// ---------------------------------------------------------------------------
// Private helpers
// ---------------------------------------------------------------------------

void MainWindow::setupConnections()
{
    connect(m_ui->connectButton,          &QPushButton::clicked,
            this,                          &MainWindow::onConnectClicked);
    connect(m_ui->startMeasurementButton, &QPushButton::clicked,
            this,                          &MainWindow::onStartMeasurementClicked);
    connect(m_ui->stopMeasurementButton,  &QPushButton::clicked,
            this,                          &MainWindow::onStopMeasurementClicked);

    connect(m_statusPollTimer, &QTimer::timeout,
            this,               &MainWindow::onStatusPollTimeout);

    connect(m_client, &XrfClient::spectrumUpdate,
            this,      &MainWindow::onSpectrumUpdate);
    connect(m_client, &XrfClient::measurementFinished,
            this,      &MainWindow::onMeasurementFinished);
    connect(m_client, &XrfClient::errorOccurred,
            this,      &MainWindow::onClientError);
}

void MainWindow::setConnected(bool connected)
{
    m_connected = connected;
    m_ui->connectButton->setText(connected ? tr("Disconnect") : tr("Connect"));
    m_ui->startMeasurementButton->setEnabled(connected);
    m_ui->stopMeasurementButton->setEnabled(false);

    if (connected) {
        m_statusPollTimer->start();
        updateStatusLabel(tr("Connected – idle"));
    } else {
        m_statusPollTimer->stop();
        updateStatusLabel(tr("Disconnected"));
    }
}

void MainWindow::setMeasuring(bool measuring)
{
    m_ui->startMeasurementButton->setEnabled(!measuring);
    m_ui->stopMeasurementButton->setEnabled(measuring);
}

void MainWindow::updateStatusLabel(const QString &text)
{
    m_ui->statusLabel->setText(text);
}

void MainWindow::displayResults(const QVector<XrfClient::ElementResult> &results)
{
    QTableWidget *table = m_ui->resultsTable;
    table->setRowCount(results.size());
    table->setColumnCount(4);
    table->setHorizontalHeaderLabels({tr("Element"), tr("Concentration"), tr("Uncertainty"), tr("Unit")});
    table->horizontalHeader()->setSectionResizeMode(QHeaderView::Stretch);

    for (int row = 0; row < results.size(); ++row) {
        const auto &r = results[row];
        table->setItem(row, 0, new QTableWidgetItem(r.elementSymbol));
        table->setItem(row, 1, new QTableWidgetItem(QString::number(r.concentration, 'f', 4)));
        table->setItem(row, 2, new QTableWidgetItem(QString::number(r.uncertainty, 'f', 4)));
        table->setItem(row, 3, new QTableWidgetItem(r.unit));
    }
}

// ---------------------------------------------------------------------------
// Slots
// ---------------------------------------------------------------------------

void MainWindow::onConnectClicked()
{
    if (m_connected) {
        m_client->disconnect();
        setConnected(false);
        return;
    }

    const QString host = m_ui->hostLineEdit->text().trimmed();
    const int     port = m_ui->portSpinBox->value();

    if (host.isEmpty()) {
        QMessageBox::warning(this, tr("Connection"), tr("Please enter a host address."));
        return;
    }

    const bool ok = m_client->connectToServer(host, port);
    if (ok) {
        setConnected(true);
    } else {
        QMessageBox::critical(this, tr("Connection failed"),
                              tr("Could not connect to %1:%2.").arg(host).arg(port));
    }
}

void MainWindow::onStartMeasurementClicked()
{
    XrfClient::MeasurementParams params;
    params.tubeVoltageKv    = m_ui->voltageSpinBox->value();
    params.tubeCurrentUa    = m_ui->currentSpinBox->value();
    params.acquisitionTimeS = m_ui->acquisitionTimeSpinBox->value();
    params.filterName       = m_ui->filterComboBox->currentText();
    params.autoFilter       = m_ui->autoFilterCheckBox->isChecked();

    const QString sampleId = m_ui->sampleIdLineEdit->text().trimmed();

    m_currentMeasurementId = m_client->startMeasurement(sampleId, params);
    if (!m_currentMeasurementId.isEmpty()) {
        setMeasuring(true);
        updateStatusLabel(tr("Measuring – sample: %1").arg(sampleId));
        m_ui->spectrumWidget->clear();
    } else {
        QMessageBox::warning(this, tr("Start failed"),
                             tr("Failed to start measurement. Check connection."));
    }
}

void MainWindow::onStopMeasurementClicked()
{
    m_client->stopMeasurement(m_currentMeasurementId);
    setMeasuring(false);
    updateStatusLabel(tr("Stopping measurement…"));
}

void MainWindow::onStatusPollTimeout()
{
    m_client->requestStatus();
}

void MainWindow::onSpectrumUpdate(const QVector<double> &counts, double elapsedSeconds, bool isFinal)
{
    m_ui->spectrumWidget->updateSpectrum(counts);
    updateStatusLabel(tr("Measuring – %.1f s elapsed").arg(elapsedSeconds));

    if (isFinal) {
        setMeasuring(false);
        m_client->requestResults(m_currentMeasurementId);
        updateStatusLabel(tr("Processing results…"));
    }
}

void MainWindow::onMeasurementFinished(const QString &measurementId)
{
    if (measurementId != m_currentMeasurementId)
        return;

    const auto results = m_client->getResults(measurementId);
    displayResults(results);
    updateStatusLabel(tr("Measurement complete – %1 elements detected").arg(results.size()));
    setMeasuring(false);
}

void MainWindow::onClientError(const QString &errorMessage)
{
    updateStatusLabel(tr("Error: %1").arg(errorMessage));
    QMessageBox::critical(this, tr("gRPC error"), errorMessage);
    setConnected(false);
}
