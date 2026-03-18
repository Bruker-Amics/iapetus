#pragma once

// SpectrumRenderer: Renders X-ray spectra in QML.
// Plots channel counts (Y axis) vs. energy in keV (X axis).
//
// Energy calibration formula:
//   Energy(keV) = channel * (slope / 1e3) + (intercept / 1e6)
//
// Where slope and intercept come from SpectrumData (per-condition calibration).
//
// Features:
//   - Logarithmic and linear Y-axis toggle
//   - Zoom and pan (mouse wheel + drag on desktop; pinch + drag on touchscreen)
//   - Cursor readout: channel number, energy (keV), counts at cursor position
//   - Multiple spectra overlay for multi-condition measurements
//   - Element marker lines at characteristic X-ray energies (Ka, Kb, La, Lb)

#include <QObject>
#include <QVector>
#include <QPointF>
#include <QVariantList>

class SpectrumRenderer : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool logScale READ logScale WRITE setLogScale NOTIFY logScaleChanged)
    Q_PROPERTY(bool showMarkers READ showMarkers WRITE setShowMarkers NOTIFY showMarkersChanged)

public:
    explicit SpectrumRenderer(QObject *parent = nullptr);
    ~SpectrumRenderer() override;

    bool logScale() const;
    void setLogScale(bool enabled);

    bool showMarkers() const;
    void setShowMarkers(bool enabled);

    // Convert channel index to energy in keV using calibration coefficients
    Q_INVOKABLE static double channelToEnergy(int channel, double slope, double intercept);

    // Convert energy in keV back to channel index
    Q_INVOKABLE static int energyToChannel(double energyKeV, double slope, double intercept);

    // Set spectrum data for rendering
    Q_INVOKABLE void setSpectrumData(const QVector<int> &counts, double slope, double intercept);

    // Add an overlay spectrum (for multi-condition or comparison)
    Q_INVOKABLE void addOverlay(const QVector<int> &counts, double slope, double intercept);

    // Clear all overlay spectra
    Q_INVOKABLE void clearOverlays();

    // Get the counts value at a given channel
    Q_INVOKABLE int countsAtChannel(int channel) const;

    // Get cursor readout: returns [channel, energyKeV, counts]
    Q_INVOKABLE QVariantList cursorReadout(double energyKeV) const;

    // Load element marker energies from bundled JSON resource
    Q_INVOKABLE void loadElementEnergies(const QString &jsonPath);

    // Get marker line positions for detected elements
    Q_INVOKABLE QVariantList markerLines(const QStringList &elements) const;

signals:
    void logScaleChanged();
    void showMarkersChanged();
    void spectrumDataChanged();

private:
    bool m_logScale = false;
    bool m_showMarkers = true;
    QVector<int> m_counts;
    double m_slope = 0.0;
    double m_intercept = 0.0;

    struct OverlaySpectrum {
        QVector<int> counts;
        double slope;
        double intercept;
    };
    QVector<OverlaySpectrum> m_overlays;

    // Element marker data loaded from JSON
    QVariantMap m_elementEnergies;
};
