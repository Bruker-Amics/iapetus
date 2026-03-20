// Models: QAbstractListModel implementations for QML list views.

#include "Models.h"

// --- MethodListModel ---

MethodListModel::MethodListModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int MethodListModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return static_cast<int>(m_methods.size());
}

QVariant MethodListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_methods.size()) {
        return {};
    }

    const Method &method = m_methods.at(index.row());
    switch (role) {
    case IdRole:
        return method.id;
    case NameRole:
        return method.name;
    default:
        return {};
    }
}

QHash<int, QByteArray> MethodListModel::roleNames() const
{
    return {
        { IdRole, "methodId" },
        { NameRole, "name" }
    };
}

void MethodListModel::setMethods(const QVector<Method> &methods)
{
    beginResetModel();
    m_methods = methods;
    endResetModel();
}

// --- HistoryListModel ---

HistoryListModel::HistoryListModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int HistoryListModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return static_cast<int>(m_summaries.size());
}

QVariant HistoryListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_summaries.size()) {
        return {};
    }

    const MeasurementSummary &summary = m_summaries.at(index.row());
    switch (role) {
    case MeasurementIdRole:
        return summary.measurementId;
    case TimestampRole:
        return summary.timestamp;
    case MethodNameRole:
        return summary.methodName;
    case GradeNameRole:
        return summary.gradeName;
    case GradeMatchRole:
        return summary.gradeMatch;
    case PassFailRole:
        return summary.passFail;
    case TriggerSourceRole:
        return summary.triggerSource;
    default:
        return {};
    }
}

QHash<int, QByteArray> HistoryListModel::roleNames() const
{
    return {
        { MeasurementIdRole, "measurementId" },
        { TimestampRole, "timestamp" },
        { MethodNameRole, "methodName" },
        { GradeNameRole, "gradeName" },
        { GradeMatchRole, "gradeMatch" },
        { PassFailRole, "passFail" },
        { TriggerSourceRole, "triggerSource" }
    };
}

void HistoryListModel::setSummaries(const QVector<MeasurementSummary> &summaries)
{
    beginResetModel();
    m_summaries = summaries;
    endResetModel();
}

void HistoryListModel::appendSummaries(const QVector<MeasurementSummary> &summaries)
{
    if (summaries.isEmpty()) {
        return;
    }
    beginInsertRows(QModelIndex(), m_summaries.size(),
                    m_summaries.size() + summaries.size() - 1);
    m_summaries.append(summaries);
    endInsertRows();
}

// --- AuditListModel ---

AuditListModel::AuditListModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int AuditListModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return static_cast<int>(m_entries.size());
}

QVariant AuditListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_entries.size()) {
        return {};
    }

    const AuditEntry &entry = m_entries.at(index.row());
    switch (role) {
    case SequenceRole:
        return static_cast<qulonglong>(entry.sequence);
    case TimestampRole:
        return entry.timestamp;
    case CategoryRole:
        return entry.category;
    case EventTypeRole:
        return entry.eventType;
    case UsernameRole:
        return entry.username;
    default:
        return {};
    }
}

QHash<int, QByteArray> AuditListModel::roleNames() const
{
    return {
        { SequenceRole, "sequence" },
        { TimestampRole, "timestamp" },
        { CategoryRole, "category" },
        { EventTypeRole, "eventType" },
        { UsernameRole, "username" }
    };
}

void AuditListModel::setEntries(const QVector<AuditEntry> &entries)
{
    beginResetModel();
    m_entries = entries;
    endResetModel();
}

void AuditListModel::appendEntries(const QVector<AuditEntry> &entries)
{
    if (entries.isEmpty()) {
        return;
    }
    beginInsertRows(QModelIndex(), m_entries.size(),
                    m_entries.size() + entries.size() - 1);
    m_entries.append(entries);
    endInsertRows();
}
