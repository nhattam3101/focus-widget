#pragma once

#include <QFileSystemWatcher>
#include <QJsonObject>
#include <QObject>
#include <QTimer>
#include <QVariant>

#include <functional>

class Repository : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap seasonalPreferences READ seasonalPreferences NOTIFY seasonalPreferencesChanged)
    Q_PROPERTY(QStringList legacyLightApplets READ legacyLightApplets NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList tasks READ tasks NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList categories READ categories NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList schedules READ schedules NOTIFY snapshotChanged)
    Q_PROPERTY(bool ready READ ready NOTIFY snapshotChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)

public:
    explicit Repository(QObject *parent = nullptr);
    QVariantMap seasonalPreferences() const;
    QStringList legacyLightApplets() const;
    QVariantList tasks() const;
    QVariantList categories() const;
    QVariantList schedules() const;
    bool ready() const { return m_ready; }
    QString error() const { return m_error; }

    Q_INVOKABLE bool updateSeasonalPreferences(const QVariantMap &changes);
    Q_INVOKABLE bool saveCategory(const QString &id, const QVariantMap &fields, bool editing);
    Q_INVOKABLE bool moveCategory(const QString &id, int direction);
    Q_INVOKABLE bool deleteCategory(const QString &id, const QString &replacement);
    Q_INVOKABLE QString newId() const;
    Q_INVOKABLE bool createTask(const QVariantMap &fields);
    Q_INVOKABLE bool editTask(const QString &id, const QVariantMap &changes);
    Q_INVOKABLE bool deleteTask(const QString &id);
    Q_INVOKABLE bool saveSchedule(const QVariantMap &fields, bool editing, const QVariantMap &newTask);
    Q_INVOKABLE bool removeSchedule(const QString &id);
    Q_INVOKABLE QVariantList occurrences(const QString &from, const QString &to) const;
    Q_INVOKABLE bool setOccurrenceDone(const QString &seriesId, const QString &day, bool done);
    Q_INVOKABLE bool editOccurrence(const QString &seriesId, const QString &day, const QString &scope, const QVariantMap &fields);
    Q_INVOKABLE bool removeOccurrence(const QString &seriesId, const QString &day, const QString &scope);
    Q_INVOKABLE QVariantMap bulk(const QString &action, const QStringList &selected);
    Q_INVOKABLE bool undo(const QVariantMap &token);

signals:
    void snapshotChanged();
    void seasonalPreferencesChanged();
    void errorChanged();

private:
    bool transact(const std::function<QString(QJsonObject &)> &operation);
    bool initialize();
    void reload();
    void publish(const QJsonObject &snapshot, bool ready);
    void setError(const QString &message);

    QString m_directory;
    QString m_file;
    QJsonObject m_snapshot;
    bool m_ready = false;
    bool m_seenStore = false;
    bool m_watchAvailable = false;
    QString m_error;
    QFileSystemWatcher m_watcher;
    QTimer m_reloadTimer;
};
