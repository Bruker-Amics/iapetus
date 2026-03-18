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
        emit statusUpdated(status);

        // Start the state cycle timer for automatic demo cycling
        m_stateCycleTimer.start();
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

void DemoBackend::triggerMeasurement(int methodId, int duration)
{
    Q_UNUSED(methodId)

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

void DemoBackend::login(const QString &username, const QString &password)
{
    Q_UNUSED(username)
    Q_UNUSED(password)
    // Accept any credentials in demo mode
    emit loginResult(true, QString());
}

void DemoBackend::logout()
{
    // No-op in demo mode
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
    result.gradeName = QStringLiteral("SS 316");
    result.gradeMatch = 95.0 + rng->bounded(5.0);
    result.passFail = true;
    result.triggerSource = QStringLiteral("MANUAL");

    // Elements for SS316 stainless steel
    auto makeElement = [](const QString &sym, double conc, double sd, const QString &unit) {
        QVariantMap m;
        m[QStringLiteral("symbol")] = sym;
        m[QStringLiteral("concentration")] = conc;
        m[QStringLiteral("stdDev")] = sd;
        m[QStringLiteral("unit")] = unit;
        return QVariant::fromValue(m);
    };

    result.elements = {
        makeElement(QStringLiteral("Fe"), 67.0 + rng->bounded(2.0) - 1.0, 0.26, QStringLiteral("%")),
        makeElement(QStringLiteral("Cr"), 17.0 + rng->bounded(1.0) - 0.5, 0.15, QStringLiteral("%")),
        makeElement(QStringLiteral("Ni"), 12.0 + rng->bounded(0.6) - 0.3, 0.12, QStringLiteral("%")),
        makeElement(QStringLiteral("Mo"), 2.5 + rng->bounded(0.4) - 0.2, 0.08, QStringLiteral("%")),
        makeElement(QStringLiteral("Mn"), 1.0 + rng->bounded(0.2) - 0.1, 0.05, QStringLiteral("%")),
        makeElement(QStringLiteral("Si"), 0.5 + rng->bounded(0.1) - 0.05, 0.03, QStringLiteral("%")),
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
