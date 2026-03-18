#pragma once

#include <QWidget>
#include <QPainter>
#include <QVector>

/**
 * @brief A simple widget that renders a bar-chart-style XRF spectrum.
 *
 * The widget is intentionally lightweight – it just paints raw channel counts
 * directly with QPainter so that it works without any third-party chart library.
 * Replace or extend this class with a more sophisticated chart widget (e.g.
 * Qt Charts, QCustomPlot) once the project scaffolding is in place.
 */
class SpectrumWidget : public QWidget
{
    Q_OBJECT

public:
    explicit SpectrumWidget(QWidget *parent = nullptr)
        : QWidget(parent)
    {
        setMinimumHeight(180);
        setBackgroundRole(QPalette::Base);
        setAutoFillBackground(true);
    }

    /** Replace the current spectrum data and trigger a repaint. */
    void updateSpectrum(const QVector<double> &counts)
    {
        m_counts = counts;
        m_maxCount = 1.0;
        for (double c : m_counts)
            m_maxCount = qMax(m_maxCount, c);
        update();
    }

    /** Clear the spectrum display. */
    void clear()
    {
        m_counts.clear();
        m_maxCount = 1.0;
        update();
    }

protected:
    void paintEvent(QPaintEvent *) override
    {
        QPainter p(this);
        p.setRenderHint(QPainter::Antialiasing, false);

        const QRect r = rect().adjusted(2, 2, -2, -2);

        if (m_counts.isEmpty()) {
            p.setPen(Qt::gray);
            p.drawText(r, Qt::AlignCenter, tr("No spectrum data"));
            return;
        }

        p.setPen(Qt::NoPen);
        p.setBrush(QColor(0x1e, 0x88, 0xe5));  // Material Blue 600

        const int n      = m_counts.size();
        const double barW = static_cast<double>(r.width()) / n;

        for (int i = 0; i < n; ++i) {
            const double normH = m_counts[i] / m_maxCount;
            const int    barH  = static_cast<int>(normH * r.height());
            const int    x     = r.left() + static_cast<int>(i * barW);
            const int    y     = r.bottom() - barH;
            p.drawRect(x, y, qMax(1, static_cast<int>(barW)), barH);
        }
    }

private:
    QVector<double> m_counts;
    double          m_maxCount{1.0};
};
