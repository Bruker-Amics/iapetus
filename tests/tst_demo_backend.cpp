// tst_demo_backend.cpp -- Qt Test: Mock data generation tests for DemoBackend.
// Validates that DemoBackend produces valid mock data for all endpoints.

#include <QtTest>
#include <QSignalSpy>

#include "DemoBackend.h"

class TestDemoBackend : public QObject
{
    Q_OBJECT

private slots:
    void testAlwaysConnected()
    {
        // TODO: Verify DemoBackend reports connected=true immediately.
        DemoBackend demo;
        QVERIFY(demo.isConnected());
    }

    void testConnectEmitsSignal()
    {
        // TODO: Verify connectToBackend() emits backendConnected(true).
        QSKIP("Not yet implemented");
    }

    void testTriggerMeasurementEmitsProgress()
    {
        // TODO: Trigger a measurement and verify measurementProgress signals
        //       are emitted at 1-second intervals, followed by measurementComplete.
        QSKIP("Not yet implemented");
    }

    void testFetchHistoryEmitsResults()
    {
        // TODO: Call fetchHistory() and verify historyReady signal is emitted
        //       with a non-empty QVariantList.
        QSKIP("Not yet implemented");
    }

    void testFetchStatisticsEmitsResults()
    {
        // TODO: Call fetchStatistics() and verify statisticsReady signal is emitted
        //       with valid Statistics data.
        QSKIP("Not yet implemented");
    }

    void testLoginAcceptsAnyCredentials()
    {
        // TODO: Call login() with arbitrary credentials and verify
        //       loginResult(true, "") is emitted.
        QSKIP("Not yet implemented");
    }

    void testMockMethodsAvailable()
    {
        // TODO: Verify that DemoBackend provides 3 hardcoded methods:
        //       Alloy_LE-FP, MiningLE-FP, Soil-FP
        QSKIP("Not yet implemented");
    }

    void testMockSpectrumHasCorrectSize()
    {
        // TODO: Verify generated synthetic spectrum has 2048 channels.
        QSKIP("Not yet implemented");
    }
};

QTEST_MAIN(TestDemoBackend)
#include "tst_demo_backend.moc"
