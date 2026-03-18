// tst_spectrum_math.cpp -- Qt Test: Energy calibration math tests.
// Validates the channel-to-energy and energy-to-channel conversions
// used by SpectrumRenderer.
//
// Energy calibration formula:
//   Energy(keV) = channel * (slope / 1e3) + (intercept / 1e6)

#include <QtTest>

#include "SpectrumRenderer.h"

class TestSpectrumMath : public QObject
{
    Q_OBJECT

private slots:
    void testChannelToEnergy()
    {
        // TODO: Test with known calibration values.
        //       Example: slope=20.0 (eV/ch), intercept=0 ->
        //       Channel 320 should give ~6.4 keV (Fe Ka).
        QSKIP("Not yet implemented");
    }

    void testEnergyToChannel()
    {
        // TODO: Inverse test: given energy in keV, verify correct channel.
        //       Should be the inverse of channelToEnergy.
        QSKIP("Not yet implemented");
    }

    void testRoundTripConversion()
    {
        // TODO: Convert channel -> energy -> channel and verify we get
        //       back to the original channel (within rounding tolerance).
        QSKIP("Not yet implemented");
    }

    void testZeroSlope()
    {
        // TODO: Verify energyToChannel handles zero slope gracefully
        //       (returns 0 rather than dividing by zero).
        int channel = SpectrumRenderer::energyToChannel(6.4, 0.0, 0.0);
        QCOMPARE(channel, 0);
    }

    void testNegativeChannel()
    {
        // TODO: Verify channelToEnergy works for channel 0 and
        //       that energyToChannel returns 0 for negative energy.
        QSKIP("Not yet implemented");
    }
};

QTEST_MAIN(TestSpectrumMath)
#include "tst_spectrum_math.moc"
