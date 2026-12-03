#include "localday.h"

#include <QDateTime>
#include <QFileInfo>
#include <QSocketNotifier>
#include <QTimeZone>

#ifdef Q_OS_LINUX
#include <cerrno>
#include <sys/timerfd.h>
#include <unistd.h>
#endif

namespace {
const QString timezoneFile = QStringLiteral("/etc/localtime");
}

LocalDay::LocalDay(QObject *parent)
    : QObject(parent)
{
    m_fallback.setSingleShot(true);
    m_fallback.setTimerType(Qt::PreciseTimer);
    connect(&m_fallback, &QTimer::timeout, this, &LocalDay::refresh);
#ifdef Q_OS_LINUX
    // CLOCK_REALTIME reports a missed deadline after wake. CANCEL_ON_SET also
    // wakes the notifier after a discontinuous change to the system clock.
    m_clock = timerfd_create(CLOCK_REALTIME, TFD_NONBLOCK | TFD_CLOEXEC);
    if (m_clock >= 0) {
        m_notifier = new QSocketNotifier(m_clock, QSocketNotifier::Read, this);
        connect(m_notifier, &QSocketNotifier::activated, this, [this] {
            quint64 expirations = 0;
            const auto result = read(m_clock, &expirations, sizeof(expirations));
            if (result >= 0 || errno == ECANCELED)
                refresh();
        });
    }

    m_timezoneWatcher.addPath(QStringLiteral("/etc"));
    connect(&m_timezoneWatcher, &QFileSystemWatcher::fileChanged, this, [this] { refresh(); });
    connect(&m_timezoneWatcher, &QFileSystemWatcher::directoryChanged, this, [this] {
        // Reattach when the timezone symlink has been replaced atomically.
        if (m_timezoneLink != QFileInfo(timezoneFile).symLinkTarget()
            || !m_timezoneWatcher.files().contains(timezoneFile))
            refresh();
    });
#endif
    refresh();
}

LocalDay::~LocalDay()
{
#ifdef Q_OS_LINUX
    if (m_clock >= 0) {
        m_notifier->setEnabled(false);
        close(m_clock);
    }
#endif
}

void LocalDay::refresh()
{
    const auto zone = QTimeZone::systemTimeZone();
    const auto now = QDateTime::currentDateTimeUtc().toTimeZone(zone);
    const auto day = now.date().toString(Qt::ISODate);
    if (day != m_day) {
        m_day = day;
        emit dayChanged();
    }
    auto next = now.date().addDays(1).startOfDay(zone);
    if (!next.isValid()) {
        // A zone can skip a civil day when it changes UTC offset.
        next = now.date().addDays(2).startOfDay(zone);
    }
#ifdef Q_OS_LINUX
    m_timezoneLink = QFileInfo(timezoneFile).symLinkTarget();
    if (QFileInfo::exists(timezoneFile) && !m_timezoneWatcher.files().contains(timezoneFile))
        m_timezoneWatcher.addPath(timezoneFile);
    if (m_clock >= 0 && next.isValid()) {
        itimerspec deadline{};
        deadline.it_value.tv_sec = next.toSecsSinceEpoch();
        if (timerfd_settime(m_clock, TFD_TIMER_ABSTIME | TFD_TIMER_CANCEL_ON_SET, &deadline, nullptr) == 0) {
            m_fallback.stop();
            m_notifier->setEnabled(true);
            return;
        }
        m_notifier->setEnabled(false);
    }
#endif
    const auto wait = next.isValid() ? qMax<qint64>(100, now.msecsTo(next)) : 3600000;
    m_fallback.start(int(wait));
}
