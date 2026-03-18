// SpectrumRenderer: Spectrum chart rendering for QML.

#include "SpectrumRenderer.h"

#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QtMath>

SpectrumRenderer::SpectrumRenderer(QObject *parent)
    : QObject(parent)
{
}

SpectrumRenderer::~SpectrumRenderer() = default;

bool SpectrumRenderer::logScale() const
{
    return m_logScale;
}

void SpectrumRenderer::setLogScale(bool enabled)
{
    if (m_logScale != enabled) {
        m_logScale = enabled;
        emit logScaleChanged();
    }
}

bool SpectrumRenderer::showMarkers() const
{
    return m_showMarkers;
}

void SpectrumRenderer::setShowMarkers(bool enabled)
{
    if (m_showMarkers != enabled) {
        m_showMarkers = enabled;
        emit showMarkersChanged();
    }
}

double SpectrumRenderer::channelToEnergy(int channel, double slope, double intercept)
{
    // Energy(keV) = channel * (slope / 1e3) + (intercept / 1e6)
    return channel * (slope / 1000.0) + (intercept / 1000000.0);
}

int SpectrumRenderer::energyToChannel(double energyKeV, double slope, double intercept)
{
    // Inverse of channelToEnergy
    if (qFuzzyIsNull(slope)) {
        return 0;
    }
    double channel = (energyKeV - (intercept / 1000000.0)) / (slope / 1000.0);
    return qRound(channel);
}

void SpectrumRenderer::setSpectrumData(const QVector<int> &counts, double slope, double intercept)
{
    m_counts = counts;
    m_slope = slope;
    m_intercept = intercept;
    emit spectrumDataChanged();
}

void SpectrumRenderer::addOverlay(const QVector<int> &counts, double slope, double intercept)
{
    m_overlays.append({ counts, slope, intercept });
    emit spectrumDataChanged();
}

void SpectrumRenderer::clearOverlays()
{
    m_overlays.clear();
    emit spectrumDataChanged();
}

int SpectrumRenderer::countsAtChannel(int channel) const
{
    if (channel < 0 || channel >= m_counts.size()) {
        return 0;
    }
    return m_counts.at(channel);
}

QVariantList SpectrumRenderer::cursorReadout(double energyKeV) const
{
    int channel = energyToChannel(energyKeV, m_slope, m_intercept);
    int counts = countsAtChannel(channel);
    return { channel, energyKeV, counts };
}

void SpectrumRenderer::loadElementEnergies(const QString &jsonPath)
{
    QFile file(jsonPath);
    if (!file.open(QIODevice::ReadOnly)) {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (doc.isObject()) {
        m_elementEnergies = doc.object().toVariantMap();
    }
}

QVariantList SpectrumRenderer::markerLines(const QStringList &elements) const
{
    // TODO: For each requested element, look up Ka/Kb/La/Lb energies
    //       from m_elementEnergies and return a list of marker positions:
    //       [ { "element": "Fe", "line": "Ka", "energy": 6.404 }, ... ]
    QVariantList markers;
    for (const QString &symbol : elements) {
        QVariant elementData = m_elementEnergies.value(symbol);
        if (elementData.isValid() && elementData.canConvert<QVariantMap>()) {
            QVariantMap energies = elementData.toMap();
            for (auto it = energies.constBegin(); it != energies.constEnd(); ++it) {
                QVariantMap marker;
                marker["element"] = symbol;
                marker["line"] = it.key();
                marker["energy"] = it.value().toDouble();
                markers.append(marker);
            }
        }
    }
    return markers;
}
