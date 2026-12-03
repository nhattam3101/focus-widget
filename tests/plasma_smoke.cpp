#include <Plasma/Applet>
#include <Plasma/Containment>
#include <Plasma/Corona>
#include <PlasmaQuick/AppletQuickItem>

#include <QDateTime>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
#include <QImage>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <cstdio>
#include <ctime>
#include <sys/resource.h>

namespace {
class Corona final : public Plasma::Corona
{
public:
    QRect screenGeometry(uint) const override { return {0, 0, 1366, 768}; }
};

QQuickItem *view(Plasma::Containment *desktop, QQuickWindow &window, const QString &id,
                 const QRect &geometry)
{
    auto *applet = desktop->createApplet(id);
    if (!applet)
        return nullptr;
    auto *item = PlasmaQuick::AppletQuickItem::itemForApplet(applet);
    if (!item)
        return nullptr;
    item->setParentItem(window.contentItem());
    item->setPosition(geometry.topLeft());
    item->setSize(geometry.size());
    item->setExpanded(true);
    QTest::qWait(100);
    return item->fullRepresentationItem();
}

bool save(QQuickWindow &window, const QString &directory, const QString &name)
{
    if (directory.isEmpty())
        return true;
    QTest::qWait(140);
    const auto image = window.grabWindow();
    return !image.isNull() && image.save(QDir(directory).filePath(name + ".png"));
}

bool click(QQuickWindow &window, QQuickItem *view, const QString &name)
{
    auto *control = view->findChild<QQuickItem *>(name);
    if (!control || !control->isVisible())
        return false;
    const auto point = control->mapToScene(QPointF(control->width() / 2, control->height() / 2));
    QTest::mouseClick(&window, Qt::LeftButton, Qt::NoModifier, point.toPoint());
    QTest::qWait(120);
    return true;
}

bool createTask(QObject *repository, const QVariantMap &task)
{
    bool saved = false;
    QMetaObject::invokeMethod(repository, "createTask", Q_RETURN_ARG(bool, saved), Q_ARG(QVariantMap, task));
    return saved;
}

bool schedule(QObject *repository, const QVariantMap &fields, const QVariantMap &newTask = {})
{
    bool saved = false;
    QMetaObject::invokeMethod(repository, "saveSchedule", Q_RETURN_ARG(bool, saved),
                              Q_ARG(QVariantMap, fields), Q_ARG(bool, false), Q_ARG(QVariantMap, newTask));
    return saved;
}

bool setSeason(QObject *repository, const QString &theme)
{
    bool saved = false;
    const QVariantMap fields{{"mode", "manual"}, {"theme", theme}, {"intensity", "festive"},
                             {"greeting", true}, {"animations", false}};
    QMetaObject::invokeMethod(repository, "updateSeasonalPreferences", Q_RETURN_ARG(bool, saved),
                              Q_ARG(QVariantMap, fields));
    QTest::qWait(120);
    return saved;
}

bool setMode(QQuickItem *representation, const char *name, const QString &mode)
{
    auto *config = representation->property(name).value<QObject *>();
    return config && config->setProperty("themeMode", mode);
}

bool verifyTimezone(QQuickItem *focus, QQuickItem *calendar)
{
    auto *clock = focus->property("localClock").value<QObject *>();
    auto *otherClock = calendar->property("localClock").value<QObject *>();
    if (!clock || !otherClock)
        return false;
    const bool hasTimezone = qEnvironmentVariableIsSet("TZ");
    const auto previous = qgetenv("TZ");
    auto selectZone = [&](const char *zone) {
        qputenv("TZ", zone);
        tzset();
        QMetaObject::invokeMethod(clock, "refresh");
        QMetaObject::invokeMethod(otherClock, "refresh");
        return clock->property("day").toString();
    };
    const auto east = selectZone("Pacific/Kiritimati");
    const auto west = selectZone("Etc/GMT+12");
    const bool consistent = west == otherClock->property("day").toString();
    if (hasTimezone)
        qputenv("TZ", previous);
    else
        qunsetenv("TZ");
    tzset();
    QMetaObject::invokeMethod(clock, "refresh");
    QMetaObject::invokeMethod(otherClock, "refresh");
    return !east.isEmpty() && !west.isEmpty() && east != west && consistent;
}

void reportIdle()
{
    auto consumed = [] {
        rusage usage{};
        getrusage(RUSAGE_SELF, &usage);
        return (usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) * 1000000LL
            + usage.ru_utime.tv_usec + usage.ru_stime.tv_usec;
    };
    QElapsedTimer wall;
    wall.start();
    const auto before = consumed();
    QTest::qWait(2500);
    const auto microseconds = consumed() - before;
    QFile status("/proc/self/status");
    QByteArray resident;
    if (status.open(QIODevice::ReadOnly)) {
        for (const auto &line : status.readAll().split('\n')) {
            if (line.startsWith("VmRSS:")) {
                resident = line.mid(6).trimmed();
                break;
            }
        }
    }
    std::printf("Idle sample: wall=%lld ms CPU=%lld us VmRSS=%s (whole harness)\n",
                static_cast<long long>(wall.elapsed()), static_cast<long long>(microseconds), resident.constData());
}

QVariantMap task(const QString &id, const QString &title, const QString &category, const QString &status)
{
    return {{"id", id}, {"title", title}, {"categoryId", category}, {"status", status},
            {"priority", "Medium"}, {"dueDate", ""}};
}
}

int main(int argc, char **argv)
{
    QGuiApplication application(argc, argv);
    const auto output = application.arguments().value(1);
    if (!output.isEmpty() && !QDir().mkpath(output))
        return 1;

    Corona corona;
    auto *desktop = corona.createContainment(QStringLiteral("null"));
    if (!desktop)
        return 2;
    QQuickWindow window;
    window.resize(1210, 638);
    window.setColor(QColor("#ced8e5"));
    window.show();
    const auto focusId = QStringLiteral("io.github.nhattam3101.focustasks");
    const auto calendarId = QStringLiteral("io.github.nhattam3101.weeklycalendar");
    auto *calendar = view(desktop, window, calendarId, {9, 9, 790, 620});
    auto *focus = view(desktop, window, focusId, {809, 9, 392, 620});
    if (!focus || !calendar) {
        qCritical("Could not load both staged PlasmoidItem full representations.");
        return 3;
    }
    auto *focusRepo = focus->property("repository").value<QObject *>();
    auto *calendarRepo = calendar->property("repository").value<QObject *>();
    if (!focusRepo || !calendarRepo || focusRepo == calendarRepo
        || !focusRepo->property("ready").toBool() || !calendarRepo->property("ready").toBool())
        return 4;
    if (!verifyTimezone(focus, calendar)) {
        std::fprintf(stderr, "Local clock did not refresh across opposite time zones.\n");
        return 21;
    }
    if (!setMode(calendar, "plannerConfig", "light") || !setMode(focus, "taskConfig", "light")
        || !setSeason(focusRepo, "default") || !save(window, output, "planner-empty"))
        return 5;

    if (!createTask(focusRepo, task("draft", "Draft the weekly review", "code", "In Progress"))
        || !click(window, focus, "quickTitle"))
        return 6;
    auto *quickTitle = focus->findChild<QQuickItem *>("quickTitle");
    if (!quickTitle->setProperty("text", QStringLiteral("Sort notes from the reading group")))
        return 6;
    QTest::keyClick(&window, Qt::Key_Return);
    QTest::qWait(100);
    if (calendarRepo->property("tasks").toList().size() != 2)
        return 7;
    const auto localToday = QDate::currentDate();
    const auto monday = localToday.addDays(1 - localToday.dayOfWeek());
    auto timed = [&](const QString &id, const QString &taskId, int day, QTime start, QTime end) -> QVariantMap {
        const auto date = monday.addDays(day);
        return {{"id", id}, {"taskId", taskId}, {"isAllDay", false},
                {"startDateTime", QDateTime(date, start).toUTC().toString(Qt::ISODateWithMs)},
                {"endDateTime", QDateTime(date, end).toUTC().toString(Qt::ISODateWithMs)}};
    };
    if (!schedule(calendarRepo, timed("planning", "draft", 0, {9, 0}, {10, 30}))
        || !schedule(calendarRepo, timed("review", "draft", 3, {10, 0}, {11, 30}))
        || !schedule(calendarRepo, timed("practice", "practice-task", 0, {9, 45}, {11, 15}),
                     task("practice-task", "Data structures practice", "university", "To Do"))
        || !schedule(calendarRepo, timed("walk", "walk-task", 4, {11, 15}, {12, 30}),
                     task("walk-task", "Walk and listen to a podcast", "sport", "Done"))
        || !schedule(calendarRepo, {{"id", "library"}, {"taskId", "library-task"}, {"isAllDay", true},
                                    {"startDateTime", monday.addDays(2).toString(Qt::ISODate)},
                                    {"endDateTime", monday.addDays(3).toString(Qt::ISODate)}},
                     task("library-task", "Return library books", "daily", "To Do")))
        return 8;
    QTest::qWait(120);
    if (focusRepo->property("tasks").toList().size() != 5 || focusRepo->property("schedules").toList().size() != 5)
        return 9;
    auto *focusReload = view(desktop, window, focusId, {0, 650, 340, 440});
    if (!focusReload || focusReload->property("tasks").toList().size() != 5)
        return 10;
    if (!save(window, output, "planner-light"))
        return 11;

    if (!output.isEmpty()) {
        if (!click(window, calendar, "calendarAdd"))
            return 14;
        const auto title = calendar->findChild<QQuickItem *>("scheduleNewTitle");
        if (!title || !title->isVisible() || !title->setProperty("text", "Plan a focused work session")
            || !save(window, output, "schedule-editor-light"))
            return 15;
        QTest::keyClick(&window, Qt::Key_Escape);
        QTest::qWait(100);

        if (!click(window, calendar, "manageCalendarCategories"))
            return 16;
        if (!click(window, calendar, "newCategory"))
            return 17;
        const auto name = calendar->findChild<QQuickItem *>("categoryName");
        if (!name || !name->isVisible() || !name->setProperty("text", "Reading")
            || !save(window, output, "category-editor-light"))
            return 18;
        QTest::keyClick(&window, Qt::Key_Escape);
        QTest::qWait(100);
    }

    for (auto *representation : {calendar, focus}) {
        const char *name = representation == calendar ? "plannerConfig" : "taskConfig";
        auto *config = representation->property(name).value<QObject *>();
        if (!config || !config->setProperty("themeMode", "dark"))
            return 12;
    }
    window.setColor(QColor("#252c39"));
    if (!save(window, output, "planner-dark"))
        return 13;
    if (!output.isEmpty()) {
        if (!click(window, calendar, "calendarAdd"))
            return 19;
        const auto title = calendar->findChild<QQuickItem *>("scheduleNewTitle");
        if (!title || !title->isVisible() || !title->setProperty("text", "Plan a focused work session")
            || !save(window, output, "schedule-editor-dark"))
            return 20;
    }
    if (!output.isEmpty()) {
        QTest::keyClick(&window, Qt::Key_Escape);
        QTest::qWait(80);
        for (const auto &season : {"christmas", "new-year", "tet"}) {
            if (!setSeason(focusRepo, QString::fromLatin1(season))
                || calendar->property("activeSeason").toString() != QString::fromLatin1(season))
                return 22;
            for (const auto &mode : {"light", "dark"}) {
                const auto text = QString::fromLatin1(mode);
                if (!setMode(calendar, "plannerConfig", text) || !setMode(focus, "taskConfig", text))
                    return 23;
                window.setColor(text == "dark" ? QColor("#252c39") : QColor("#ced8e5"));
                if (!save(window, output, QString::fromLatin1(season) + "-" + text))
                    return 24;
            }
        }
        if (!setMode(calendar, "plannerConfig", "light") || !setMode(focus, "taskConfig", "light"))
            return 25;
        window.setColor(QColor("#ced8e5"));
        if (!click(window, calendar, "calendarTheme") || !click(window, calendar, "calendarAppearanceSettings")
            || !save(window, output, "appearance-settings"))
            return 26;
        QTest::keyClick(&window, Qt::Key_Escape);
        QTest::qWait(160);
        reportIdle();
    }
    qInfo("Loaded two real Plasmoids and a second Focus Tasks instance. Bidirectional persistence passed.");
}
