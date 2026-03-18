#pragma once

#include <QObject>
#include <QString>
#include <QVector>

#include <grpcpp/grpcpp.h>

#include "generated/xrf_service.grpc.pb.h"

/**
 * @brief Qt-friendly wrapper around the gRPC XrfService stub.
 *
 * All blocking gRPC calls are dispatched on a background thread
 * and results are emitted back to the GUI thread via Qt signals.
 */
class XrfClient : public QObject
{
    Q_OBJECT

public:
    // -----------------------------------------------------------------------
    // Value types mirroring proto messages, but without proto dependency
    // in the rest of the UI code.
    // -----------------------------------------------------------------------

    struct ElementResult {
        QString elementSymbol;
        double  concentration{0.0};
        double  uncertainty{0.0};
        QString unit;
    };

    struct MeasurementParams {
        double  tubeVoltageKv{30.0};
        double  tubeCurrentUa{1000.0};
        double  acquisitionTimeS{30.0};
        QString filterName;
        bool    autoFilter{true};
    };

    explicit XrfClient(QObject *parent = nullptr);
    ~XrfClient() override;

    /**
     * @brief Establish a gRPC channel to the Python back-end.
     * @return true on success (channel is ready or connecting), false on error.
     */
    bool connectToServer(const QString &host, int port);

    /** Tear down the channel. */
    void disconnect();

    /** @return true if the channel is currently connected. */
    bool isConnected() const;

    /**
     * @brief Asynchronously start a new measurement.
     * @return The measurement ID assigned by the server, or an empty string on failure.
     */
    QString startMeasurement(const QString &sampleId, const MeasurementParams &params);

    /**
     * @brief Request the server to abort the given measurement.
     */
    void stopMeasurement(const QString &measurementId);

    /**
     * @brief Fetch the latest results for @p measurementId.
     */
    QVector<ElementResult> getResults(const QString &measurementId);

    /** @brief Poll the instrument status (result is emitted via statusUpdated). */
    void requestStatus();

    /** @brief Request results (result is emitted via measurementFinished). */
    void requestResults(const QString &measurementId);

signals:
    /** Emitted periodically during an active measurement with new spectrum data. */
    void spectrumUpdate(const QVector<double> &counts, double elapsedSeconds, bool isFinal);

    /** Emitted when a measurement is fully complete and results are available. */
    void measurementFinished(const QString &measurementId);

    /** Emitted when an unrecoverable gRPC error occurs. */
    void errorOccurred(const QString &errorMessage);

    /** Emitted after a successful requestStatus() call. */
    void statusUpdated(const QString &statusMessage);

private:
    std::shared_ptr<grpc::Channel>          m_channel;
    std::unique_ptr<xrf::XrfService::Stub>  m_stub;
};
