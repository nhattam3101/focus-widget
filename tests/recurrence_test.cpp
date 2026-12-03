#include "../core/repository.h"
#include <QCoreApplication>
#include <QDir>
#include <QDateTime>
#include <QFile>
#include <QTemporaryDir>
#include <QTimeZone>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <cstdio>

static int failures = 0;
#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); ++failures; } } while (0)

int main(int argc, char **argv)
{
    setvbuf(stdout, nullptr, _IONBF, 0);
    QCoreApplication app(argc, argv);
    QCoreApplication::setApplicationName("RecurrenceTest");
    QTemporaryDir profile;
    if (!profile.isValid())
        return 1;
    qputenv("XDG_DATA_HOME", QFile::encodeName(profile.filePath("data")));
    qputenv("XDG_CONFIG_HOME", QFile::encodeName(profile.filePath("config")));
    const auto dir = profile.filePath("data/focus-planner");
    if (!QDir().mkpath(dir))
        return 1;
    // Tuesday 2026-12-01 19:00-21:00 local.
    const auto start = QDateTime(QDate(2026, 12, 1), QTime(19, 0), QTimeZone::LocalTime).toUTC().toString(Qt::ISODateWithMs);
    const auto end = QDateTime(QDate(2026, 12, 1), QTime(21, 0), QTimeZone::LocalTime).toUTC().toString(Qt::ISODateWithMs);
    QJsonObject v2{{"schemaVersion", 2}, {"legacyLightApplets", QJsonArray{}},
        {"categories", QJsonArray{QJsonObject{{"id", "code"}, {"name", "Code"}, {"color", "#007AFF"}, {"icon", "code"}}}},
        {"tasks", QJsonArray{QJsonObject{{"id", "t1"}, {"title", "Code"}, {"categoryId", "code"}, {"priority", "Medium"},
                                         {"status", "To Do"}, {"dueDate", ""}}}},
        {"schedules", QJsonArray{QJsonObject{{"id", "s1"}, {"taskId", "t1"}, {"startDateTime", start},
                                             {"endDateTime", end}, {"isAllDay", false}}}}};
    QFile f(dir + "/planner.json");
    const auto originalBytes = QJsonDocument(v2).toJson();
    if (!f.open(QIODevice::WriteOnly) || f.write(originalBytes) != originalBytes.size())
        return 1;
    f.close();

    Repository repo;
    // Migration
    QFile g(dir + "/planner.json");
    if (!g.open(QIODevice::ReadOnly))
        return 1;
    const auto migrated = QJsonDocument::fromJson(g.readAll()).object(); g.close();
    CHECK(migrated.value("schemaVersion").toInt() == 3);
    CHECK(migrated.value("tasks").toArray().size() == 1);
    CHECK(migrated.value("schedules").toArray().at(0).toObject().value("id").toString() == "s1");
    QFile backup(dir + "/planner.schema2.backup");
    CHECK(backup.open(QIODevice::ReadOnly));
    CHECK(QJsonDocument::fromJson(backup.readAll()).object() == v2);
    CHECK(repo.ready());

    // Weekly recurrence
    QVariantMap rule{{"freq", "weekly"}, {"interval", 1}, {"endType", "never"}};
    CHECK(repo.saveSchedule({{"id", "s1"}, {"recurrence", rule}}, true, {}));
    const auto four = repo.occurrences("2026-12-01", "2026-12-28");
    std::printf("four=%d err=%s\n", (int)four.size(), qPrintable(repo.error()));
    CHECK(four.size() == 4);
    CHECK(four.at(1).toMap().value("id").toString() == "s1@2026-12-08");
    for (const auto &o : four)
        CHECK(QDate::fromString(o.toMap().value("occurrenceDate").toString(), Qt::ISODate).dayOfWeek() == 2);
    CHECK(repo.occurrences("2026-12-02", "2026-12-07").isEmpty());

    // Independent completion
    CHECK(repo.setOccurrenceDone("s1", "2026-12-08", true));
    const auto after = repo.occurrences("2026-12-01", "2026-12-28");
    CHECK(!after.at(0).toMap().value("done").toBool());
    CHECK(after.at(1).toMap().value("done").toBool());
    CHECK(!after.at(2).toMap().value("done").toBool());

    // Edit this event only
    const auto moved = QDateTime(QDate(2026, 12, 15), QTime(10, 0), QTimeZone::LocalTime).toUTC().toString(Qt::ISODateWithMs);
    const auto movedEnd = QDateTime(QDate(2026, 12, 15), QTime(11, 0), QTimeZone::LocalTime).toUTC().toString(Qt::ISODateWithMs);
    CHECK(repo.editOccurrence("s1", "2026-12-15", "this", {{"startDateTime", moved}, {"endDateTime", movedEnd}}));
    CHECK(repo.occurrences("2026-12-15", "2026-12-15").at(0).toMap().value("startDateTime").toString() == moved);
    CHECK(repo.occurrences("2026-12-22", "2026-12-22").at(0).toMap().value("startDateTime").toString() != moved);

    // An override moved across the week boundary keeps its original ID and appears only on the new date.
    const QDateTime nextWeek(QDate(2026, 12, 23), QTime(10, 0), QTimeZone::LocalTime);
    CHECK(repo.editOccurrence("s1", "2026-12-15", "this",
        {{"startDateTime", nextWeek.toUTC().toString(Qt::ISODateWithMs)},
         {"endDateTime", nextWeek.addSecs(3600).toUTC().toString(Qt::ISODateWithMs)}}));
    CHECK(repo.occurrences("2026-12-15", "2026-12-15").isEmpty());
    Repository reopened;
    const auto override = reopened.occurrences("2026-12-23", "2026-12-23");
    CHECK(override.size() == 1 && override.first().toMap().value("id") == "s1@2026-12-15");
    CHECK(!reopened.setOccurrenceDone("s1", "2026-12-16", true));

    // Bulk must not delete the series
    repo.bulk("remove", {"t1"});
    CHECK(repo.tasks().size() == 1 && repo.schedules().size() == 1);

    // Delete this and following
    CHECK(repo.removeOccurrence("s1", "2026-12-22", "following"));
    CHECK(repo.occurrences("2026-12-01", "2027-03-01").size() == 3);
    // Delete a single occurrence
    CHECK(repo.removeOccurrence("s1", "2026-12-08", "this"));
    CHECK(repo.occurrences("2026-12-01", "2027-03-01").size() == 2);
    // Updating the count keeps the skipped occurrence skipped.
    CHECK(repo.saveSchedule({{"id", "s1"}, {"recurrence", QVariantMap{{"freq", "weekly"}, {"interval", 1}, {"endType", "count"}, {"count", 3}}}}, true, {}));
    CHECK(repo.occurrences("2026-12-01", "2027-03-01").size() == 2);

    std::printf(failures ? "%d FAILED\n" : "ALL PASSED\n", failures);
    return failures ? 1 : 0;
}
