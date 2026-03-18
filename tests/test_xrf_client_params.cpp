#include <QtTest/QtTest>

// Include only the plain-C++ parts we can test without a gRPC server.
// We validate the MeasurementParams struct defaults and the ElementResult
// value-type semantics.
#include "grpc/xrf_client.h"

/**
 * @brief Tests for XrfClient value types and default parameter values.
 *
 * These tests do not require a running gRPC server.  They validate that the
 * plain-data structures (MeasurementParams, ElementResult) have sensible
 * defaults and can be copied / compared correctly.
 */
class TestXrfClientParams : public QObject
{
    Q_OBJECT

private slots:
    void testMeasurementParamsDefaults()
    {
        XrfClient::MeasurementParams p;
        QCOMPARE(p.tubeVoltageKv,    30.0);
        QCOMPARE(p.tubeCurrentUa,    1000.0);
        QCOMPARE(p.acquisitionTimeS, 30.0);
        QVERIFY(p.filterName.isEmpty());
        QVERIFY(p.autoFilter);
    }

    void testMeasurementParamsAssignment()
    {
        XrfClient::MeasurementParams p;
        p.tubeVoltageKv    = 45.0;
        p.tubeCurrentUa    = 500.0;
        p.acquisitionTimeS = 60.0;
        p.filterName       = QStringLiteral("Cu");
        p.autoFilter       = false;

        QCOMPARE(p.tubeVoltageKv,    45.0);
        QCOMPARE(p.tubeCurrentUa,    500.0);
        QCOMPARE(p.acquisitionTimeS, 60.0);
        QCOMPARE(p.filterName,       QStringLiteral("Cu"));
        QVERIFY(!p.autoFilter);
    }

    void testElementResultDefaults()
    {
        XrfClient::ElementResult r;
        QVERIFY(r.elementSymbol.isEmpty());
        QCOMPARE(r.concentration, 0.0);
        QCOMPARE(r.uncertainty,   0.0);
        QVERIFY(r.unit.isEmpty());
    }

    void testElementResultAssignment()
    {
        XrfClient::ElementResult r;
        r.elementSymbol = QStringLiteral("Fe");
        r.concentration = 0.15;
        r.uncertainty   = 0.001;
        r.unit          = QStringLiteral("wt%");

        QCOMPARE(r.elementSymbol, QStringLiteral("Fe"));
        QCOMPARE(r.concentration, 0.15);
        QCOMPARE(r.uncertainty,   0.001);
        QCOMPARE(r.unit,          QStringLiteral("wt%"));
    }

    void testElementResultCopy()
    {
        XrfClient::ElementResult original;
        original.elementSymbol = QStringLiteral("Cu");
        original.concentration = 0.05;
        original.uncertainty   = 0.002;
        original.unit          = QStringLiteral("wt%");

        // Aggregate struct copy
        const XrfClient::ElementResult copy = original;  // NOLINT
        QCOMPARE(copy.elementSymbol, original.elementSymbol);
        QCOMPARE(copy.concentration, original.concentration);
        QCOMPARE(copy.uncertainty,   original.uncertainty);
        QCOMPARE(copy.unit,          original.unit);
    }
};

QTEST_APPLESS_MAIN(TestXrfClientParams)
#include "test_xrf_client_params.moc"
