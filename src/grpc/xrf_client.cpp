#include "xrf_client.h"

#include <QThread>

#include <grpcpp/create_channel.h>
#include <grpcpp/security/credentials.h>

// ---------------------------------------------------------------------------
// Construction / destruction
// ---------------------------------------------------------------------------

XrfClient::XrfClient(QObject *parent)
    : QObject(parent)
{}

XrfClient::~XrfClient() = default;

// ---------------------------------------------------------------------------
// Connection management
// ---------------------------------------------------------------------------

bool XrfClient::connectToServer(const QString &host, int port)
{
    const std::string target = (host + ":" + QString::number(port)).toStdString();

    m_channel = grpc::CreateChannel(target, grpc::InsecureChannelCredentials());
    m_stub    = xrf::XrfService::NewStub(m_channel);

    // Perform a quick status call to verify the channel is reachable.
    grpc::ClientContext ctx;
    ctx.set_deadline(std::chrono::system_clock::now() + std::chrono::seconds(3));

    xrf::GetStatusRequest  req;
    xrf::GetStatusResponse resp;
    const grpc::Status     status = m_stub->GetStatus(&ctx, req, &resp);

    if (!status.ok()) {
        emit errorOccurred(QString::fromStdString(status.error_message()));
        m_stub.reset();
        m_channel.reset();
        return false;
    }

    return true;
}

void XrfClient::disconnect()
{
    m_stub.reset();
    m_channel.reset();
}

bool XrfClient::isConnected() const
{
    return m_stub != nullptr;
}

// ---------------------------------------------------------------------------
// Measurement control
// ---------------------------------------------------------------------------

QString XrfClient::startMeasurement(const QString &sampleId, const MeasurementParams &params)
{
    if (!m_stub)
        return {};

    xrf::StartMeasurementRequest req;
    req.set_sample_id(sampleId.toStdString());

    auto *p = req.mutable_params();
    p->set_tube_voltage_kv(params.tubeVoltageKv);
    p->set_tube_current_ua(params.tubeCurrentUa);
    p->set_acquisition_time_s(params.acquisitionTimeS);
    p->set_filter_name(params.filterName.toStdString());
    p->set_auto_filter(params.autoFilter);

    grpc::ClientContext        ctx;
    xrf::StartMeasurementResponse resp;
    const grpc::Status         status = m_stub->StartMeasurement(&ctx, req, &resp);

    if (!status.ok() || !resp.success()) {
        const QString msg = status.ok()
            ? QString::fromStdString(resp.error_message())
            : QString::fromStdString(status.error_message());
        emit errorOccurred(msg);
        return {};
    }

    // Launch a background thread to stream the live spectrum.
    QThread *thread = QThread::create([this, resp]() mutable {
        xrf::StartMeasurementRequest streamReq;
        // Re-use the same measurement by streaming after start.
        grpc::ClientContext streamCtx;
        xrf::SpectrumUpdate update;

        auto reader = m_stub->StreamSpectrum(&streamCtx, streamReq);
        while (reader->Read(&update)) {
            QVector<double> counts;
            counts.reserve(update.counts_size());
            for (double c : update.counts())
                counts.append(c);

            emit spectrumUpdate(counts,
                                update.elapsed_time_s(),
                                update.is_final());
        }

        const grpc::Status streamStatus = reader->Finish();
        if (!streamStatus.ok() && streamStatus.error_code() != grpc::StatusCode::CANCELLED)
            emit errorOccurred(QString::fromStdString(streamStatus.error_message()));
    });

    connect(thread, &QThread::finished, thread, &QObject::deleteLater);
    thread->start();

    return QString::fromStdString(resp.measurement_id());
}

void XrfClient::stopMeasurement(const QString &measurementId)
{
    if (!m_stub)
        return;

    xrf::StopMeasurementRequest req;
    req.set_measurement_id(measurementId.toStdString());

    grpc::ClientContext         ctx;
    xrf::StopMeasurementResponse resp;
    const grpc::Status           status = m_stub->StopMeasurement(&ctx, req, &resp);

    if (!status.ok())
        emit errorOccurred(QString::fromStdString(status.error_message()));
}

// ---------------------------------------------------------------------------
// Results / status
// ---------------------------------------------------------------------------

QVector<XrfClient::ElementResult> XrfClient::getResults(const QString &measurementId)
{
    if (!m_stub)
        return {};

    xrf::GetResultsRequest  req;
    req.set_measurement_id(measurementId.toStdString());

    grpc::ClientContext     ctx;
    xrf::GetResultsResponse resp;
    const grpc::Status      status = m_stub->GetResults(&ctx, req, &resp);

    if (!status.ok()) {
        emit errorOccurred(QString::fromStdString(status.error_message()));
        return {};
    }

    QVector<ElementResult> results;
    results.reserve(resp.results_size());
    for (const auto &r : resp.results()) {
        results.append({
            QString::fromStdString(r.element_symbol()),
            r.concentration(),
            r.uncertainty(),
            QString::fromStdString(r.unit())
        });
    }
    return results;
}

void XrfClient::requestStatus()
{
    if (!m_stub)
        return;

    grpc::ClientContext    ctx;
    xrf::GetStatusRequest  req;
    xrf::GetStatusResponse resp;
    const grpc::Status     status = m_stub->GetStatus(&ctx, req, &resp);

    if (status.ok())
        emit statusUpdated(QString::fromStdString(resp.message()));
    else
        emit errorOccurred(QString::fromStdString(status.error_message()));
}

void XrfClient::requestResults(const QString &measurementId)
{
    if (!m_stub)
        return;

    // Run in a worker thread to avoid blocking the GUI.
    QThread *thread = QThread::create([this, measurementId]() {
        xrf::GetResultsRequest  req;
        req.set_measurement_id(measurementId.toStdString());

        grpc::ClientContext     ctx;
        xrf::GetResultsResponse resp;
        const grpc::Status      status = m_stub->GetResults(&ctx, req, &resp);

        if (status.ok() && resp.is_complete())
            emit measurementFinished(measurementId);
        else if (!status.ok())
            emit errorOccurred(QString::fromStdString(status.error_message()));
    });

    connect(thread, &QThread::finished, thread, &QObject::deleteLater);
    thread->start();
}
