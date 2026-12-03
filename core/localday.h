#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QTimer>

class QSocketNotifier;

class LocalDay : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString day READ day NOTIFY dayChanged)

public:
    explicit LocalDay(QObject *parent = nullptr);
    ~LocalDay() override;
    QString day() const { return m_day; }
    Q_INVOKABLE void refresh();

signals:
    void dayChanged();

private:
    QString m_day;
    QString m_timezoneLink;
    QFileSystemWatcher m_timezoneWatcher;
    QTimer m_fallback;
    QSocketNotifier *m_notifier = nullptr;
    int m_clock = -1;
};
