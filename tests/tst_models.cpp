// tst_models.cpp -- Qt Test: JSON deserialization tests for model types.
// Validates that JSON responses from the clymene Backend API are correctly
// parsed into C++ Q_GADGET types (Status, MeasurementResult, Element, etc.).

#include <QtTest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>

#include "Models.h"

class TestModels : public QObject
{
    Q_OBJECT

private slots:
    void testStatusDeserialization()
    {
        // TODO: Parse a sample /api/v1/status JSON response into a Status struct.
        //       Verify all fields are correctly populated.
        //
        // Sample JSON:
        // {
        //   "state": "IDLE",
        //   "xmet_connected": true,
        //   "plc_connected": true,
        //   "proximity_ok": true,
        //   "fault_code": 0,
        //   "fault_message": "",
        //   "xmet_serial": "123456",
        //   "xmet_model": "X-MET8000",
        //   "xmet_firmware": "2.1.0",
        //   "uptime_s": 3600.0
        // }
        QSKIP("Not yet implemented");
    }

    void testMeasurementResultDeserialization()
    {
        // TODO: Parse a sample /api/v1/results/latest JSON response.
        //       Verify elements array and spectra array are deserialized.
        QSKIP("Not yet implemented");
    }

    void testElementDeserialization()
    {
        // TODO: Parse a single element JSON object.
        //       Verify symbol, concentration, stdDev, unit.
        QSKIP("Not yet implemented");
    }

    void testMethodListModelPopulation()
    {
        // TODO: Create a MethodListModel, populate it with Method structs,
        //       verify rowCount and data() return correct values.
        QSKIP("Not yet implemented");
    }

    void testHistoryListModelPopulation()
    {
        // TODO: Create a HistoryListModel, populate with MeasurementSummary items,
        //       verify rowCount, data(), and appendSummaries().
        QSKIP("Not yet implemented");
    }

    void testStatisticsDeserialization()
    {
        // TODO: Parse a sample /api/v1/results/statistics JSON response.
        //       Verify totalMeasurements, passCount, failCount, byMethod, byTrigger.
        QSKIP("Not yet implemented");
    }
};

QTEST_MAIN(TestModels)
#include "tst_models.moc"
