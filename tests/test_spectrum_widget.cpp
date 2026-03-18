#include <QtTest/QtTest>
#include <QApplication>

#include "spectrumwidget.h"

/**
 * @brief Unit tests for SpectrumWidget.
 *
 * These tests exercise the SpectrumWidget without requiring a running gRPC
 * server; they focus on the pure-Qt rendering logic.
 */
class TestSpectrumWidget : public QObject
{
    Q_OBJECT

private slots:
    void initTestCase()
    {
        // SpectrumWidget requires a QApplication to exist (needed for QPainter).
    }

    void testInitialState()
    {
        SpectrumWidget w;
        // Should start with an empty spectrum and sensible minimum size.
        QVERIFY(w.minimumHeight() > 0);
    }

    void testUpdateSpectrum()
    {
        SpectrumWidget w;
        w.resize(400, 200);

        QVector<double> counts = {10.0, 50.0, 100.0, 75.0, 25.0};
        w.updateSpectrum(counts);

        // Just verify no crash occurs during update.
    }

    void testUpdateSpectrumEmpty()
    {
        SpectrumWidget w;
        w.resize(400, 200);
        w.updateSpectrum({});
        // Clearing an already-empty widget should not crash.
        w.clear();
    }

    void testClearAfterUpdate()
    {
        SpectrumWidget w;
        w.resize(400, 200);

        w.updateSpectrum({1.0, 2.0, 3.0});
        w.clear();
        // Should be able to update again after a clear.
        w.updateSpectrum({4.0, 5.0, 6.0});
    }

    void testPaintDoesNotCrash()
    {
        SpectrumWidget w;
        w.resize(400, 200);
        w.show();

        w.updateSpectrum({10.0, 20.0, 5.0, 80.0});

        // Force a repaint synchronously.
        w.repaint();
        QApplication::processEvents();
    }

    void testLargeSpectrum()
    {
        SpectrumWidget w;
        w.resize(800, 300);

        QVector<double> counts(4096, 0.0);
        for (int i = 0; i < 4096; ++i)
            counts[i] = static_cast<double>(i % 256);

        w.updateSpectrum(counts);
        w.repaint();
        QApplication::processEvents();
    }
};

QTEST_MAIN(TestSpectrumWidget)
#include "test_spectrum_widget.moc"
