#pragma once

// Models: C++ value types (Q_GADGET) and list models (QAbstractListModel)
// for QML data binding. All types correspond to clymene Backend API JSON structures.

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>
#include <QAbstractListModel>

// --- Q_GADGET value types ---

struct Status
{
    Q_GADGET

    Q_PROPERTY(QString state MEMBER state)
    Q_PROPERTY(bool xmetConnected MEMBER xmetConnected)
    Q_PROPERTY(bool plcConnected MEMBER plcConnected)
    Q_PROPERTY(bool proximityOk MEMBER proximityOk)
    Q_PROPERTY(int faultCode MEMBER faultCode)
    Q_PROPERTY(QString faultMessage MEMBER faultMessage)
    Q_PROPERTY(QString xmetSerial MEMBER xmetSerial)
    Q_PROPERTY(QString xmetModel MEMBER xmetModel)
    Q_PROPERTY(QString xmetFirmware MEMBER xmetFirmware)
    Q_PROPERTY(double uptimeS MEMBER uptimeS)

public:
    QString state;
    bool xmetConnected = false;
    bool plcConnected = false;
    bool proximityOk = false;
    int faultCode = 0;
    QString faultMessage;
    QString xmetSerial;
    QString xmetModel;
    QString xmetFirmware;
    double uptimeS = 0.0;
};

struct Method
{
    Q_GADGET

    Q_PROPERTY(int id MEMBER id)
    Q_PROPERTY(QString name MEMBER name)

public:
    int id = 0;
    QString name;
};

struct Element
{
    Q_GADGET

    Q_PROPERTY(QString symbol MEMBER symbol)
    Q_PROPERTY(double concentration MEMBER concentration)
    Q_PROPERTY(double stdDev MEMBER stdDev)
    Q_PROPERTY(QString unit MEMBER unit)

public:
    QString symbol;
    double concentration = 0.0;
    double stdDev = 0.0;
    QString unit;
};

struct SpectrumData
{
    Q_GADGET

    Q_PROPERTY(int conditionIndex MEMBER conditionIndex)
    Q_PROPERTY(double voltageKv MEMBER voltageKv)
    Q_PROPERTY(double currentUa MEMBER currentUa)
    Q_PROPERTY(double liveTimeS MEMBER liveTimeS)
    Q_PROPERTY(double slope MEMBER slope)
    Q_PROPERTY(double intercept MEMBER intercept)

public:
    int conditionIndex = 0;
    double voltageKv = 0.0;
    double currentUa = 0.0;
    double liveTimeS = 0.0;
    double slope = 0.0;
    double intercept = 0.0;
    QVector<int> counts;
};

struct MeasurementResult
{
    Q_GADGET

    Q_PROPERTY(int measurementId MEMBER measurementId)
    Q_PROPERTY(QString timestamp MEMBER timestamp)
    Q_PROPERTY(QString methodName MEMBER methodName)
    Q_PROPERTY(int durationS MEMBER durationS)
    Q_PROPERTY(QString gradeName MEMBER gradeName)
    Q_PROPERTY(double gradeMatch MEMBER gradeMatch)
    Q_PROPERTY(bool passFail MEMBER passFail)
    Q_PROPERTY(QString triggerSource MEMBER triggerSource)
    Q_PROPERTY(QVariantList elements MEMBER elements)
    Q_PROPERTY(QVariantList spectra MEMBER spectra)

public:
    int measurementId = 0;
    QString timestamp;
    QString methodName;
    int durationS = 0;
    QString gradeName;
    double gradeMatch = 0.0;
    bool passFail = false;
    QString triggerSource;
    QVariantList elements;
    QVariantList spectra;
};

struct MeasurementSummary
{
    Q_GADGET

    Q_PROPERTY(int measurementId MEMBER measurementId)
    Q_PROPERTY(QString timestamp MEMBER timestamp)
    Q_PROPERTY(QString methodName MEMBER methodName)
    Q_PROPERTY(QString gradeName MEMBER gradeName)
    Q_PROPERTY(double gradeMatch MEMBER gradeMatch)
    Q_PROPERTY(bool passFail MEMBER passFail)
    Q_PROPERTY(QString triggerSource MEMBER triggerSource)

public:
    int measurementId = 0;
    QString timestamp;
    QString methodName;
    QString gradeName;
    double gradeMatch = 0.0;
    bool passFail = false;
    QString triggerSource;
};

struct ElementTrendPoint
{
    Q_GADGET

    Q_PROPERTY(QString timestamp MEMBER timestamp)
    Q_PROPERTY(double concentration MEMBER concentration)
    Q_PROPERTY(double stdDev MEMBER stdDev)

public:
    QString timestamp;
    double concentration = 0.0;
    double stdDev = 0.0;
};

struct Statistics
{
    Q_GADGET

    Q_PROPERTY(int totalMeasurements MEMBER totalMeasurements)
    Q_PROPERTY(int passCount MEMBER passCount)
    Q_PROPERTY(int failCount MEMBER failCount)
    Q_PROPERTY(QVariantMap byMethod MEMBER byMethod)
    Q_PROPERTY(QVariantMap byTrigger MEMBER byTrigger)

public:
    int totalMeasurements = 0;
    int passCount = 0;
    int failCount = 0;
    QVariantMap byMethod;
    QVariantMap byTrigger;
};

struct Progress
{
    Q_GADGET

    Q_PROPERTY(int elapsedS MEMBER elapsedS)
    Q_PROPERTY(int totalS MEMBER totalS)
    Q_PROPERTY(QString method MEMBER method)
    Q_PROPERTY(int subMeasurement MEMBER subMeasurement)
    Q_PROPERTY(int totalSub MEMBER totalSub)

public:
    int elapsedS = 0;
    int totalS = 0;
    QString method;
    int subMeasurement = 0;
    int totalSub = 0;
};

struct Fault
{
    Q_GADGET

    Q_PROPERTY(int faultCode MEMBER faultCode)
    Q_PROPERTY(QString message MEMBER message)

public:
    int faultCode = 0;
    QString message;
};

struct LogEntry
{
    Q_GADGET

    Q_PROPERTY(QString level MEMBER level)
    Q_PROPERTY(QString message MEMBER message)
    Q_PROPERTY(QString timestamp MEMBER timestamp)

public:
    QString level;
    QString message;
    QString timestamp;
};

struct UserInfo
{
    Q_GADGET

    Q_PROPERTY(QString username MEMBER username)
    Q_PROPERTY(QString displayName MEMBER displayName)
    Q_PROPERTY(QString role MEMBER role)
    Q_PROPERTY(QString status MEMBER status)
    Q_PROPERTY(QString lastLogin MEMBER lastLogin)
    Q_PROPERTY(int failedAttempts MEMBER failedAttempts)

public:
    QString username;
    QString displayName;
    QString role;
    QString status;
    QString lastLogin;
    int failedAttempts = 0;
};

// Register metatypes so Q_GADGET types can be used in signals/slots
Q_DECLARE_METATYPE(Status)
Q_DECLARE_METATYPE(Method)
Q_DECLARE_METATYPE(Element)
Q_DECLARE_METATYPE(SpectrumData)
Q_DECLARE_METATYPE(MeasurementResult)
Q_DECLARE_METATYPE(MeasurementSummary)
Q_DECLARE_METATYPE(ElementTrendPoint)
Q_DECLARE_METATYPE(Statistics)
Q_DECLARE_METATYPE(Progress)
Q_DECLARE_METATYPE(Fault)
Q_DECLARE_METATYPE(LogEntry)
Q_DECLARE_METATYPE(UserInfo)

// --- QAbstractListModel subclasses ---

class MethodListModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        NameRole
    };

    explicit MethodListModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setMethods(const QVector<Method> &methods);

private:
    QVector<Method> m_methods;
};

class HistoryListModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum Roles {
        MeasurementIdRole = Qt::UserRole + 1,
        TimestampRole,
        MethodNameRole,
        GradeNameRole,
        GradeMatchRole,
        PassFailRole,
        TriggerSourceRole
    };

    explicit HistoryListModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setSummaries(const QVector<MeasurementSummary> &summaries);
    void appendSummaries(const QVector<MeasurementSummary> &summaries);

private:
    QVector<MeasurementSummary> m_summaries;
};
