#include "recurrence.h"

#include <QDateTime>
#include <QSet>

namespace Recurrence {
namespace {

const QStringList freqs{"daily", "weekdays", "weekly", "monthly", "custom"};
const QStringList endTypes{"never", "until", "count"};
constexpr qint64 maxScanDays = 366 * 100;

QDate parseDay(const QString &text)
{
    const auto value = QDate::fromString(text, Qt::ISODate);
    return value.toString(Qt::ISODate) == text && value.year() > 0 ? value : QDate{};
}

QDateTime parseInstant(const QString &text)
{
    return QDateTime::fromString(text, Qt::ISODateWithMs);
}

QDate mondayOf(const QDate &day)
{
    return day.addDays(1 - day.dayOfWeek());
}

bool matches(const QJsonObject &rule, const QDate &start, const QDate &day)
{
    if (day < start)
        return false;
    const auto freq = rule.value("freq").toString();
    const int interval = qMax(1, rule.value("interval").toInt(1));
    if (freq == "daily")
        return start.daysTo(day) % interval == 0;
    if (freq == "weekdays")
        return day.dayOfWeek() <= 5;
    if (freq == "monthly") {
        const int months = (day.year() - start.year()) * 12 + day.month() - start.month();
        return day.day() == start.day() && months % interval == 0;
    }
    // weekly / custom
    QSet<int> days;
    for (const auto &entry : rule.value("days").toArray())
        days.insert(entry.toInt());
    if (days.isEmpty())
        days.insert(start.dayOfWeek());
    const int weeks = static_cast<int>(mondayOf(start).daysTo(mondayOf(day)) / 7);
    return weeks % interval == 0 && days.contains(day.dayOfWeek());
}

QJsonObject build(const QJsonObject &series, const QDate &day)
{
    const bool allDay = series.value("isAllDay").toBool();
    const auto startText = series.value("startDateTime").toString();
    const auto endText = series.value("endDateTime").toString();
    if (allDay) {
        const auto span = parseDay(startText).daysTo(parseDay(endText));
        return {{"startDateTime", day.toString(Qt::ISODate)}, {"endDateTime", day.addDays(span).toString(Qt::ISODate)}};
    }
    const auto baseStart = parseInstant(startText).toLocalTime();
    const auto duration = parseInstant(startText).msecsTo(parseInstant(endText));
    const QDateTime start(day, baseStart.time(), Qt::LocalTime);
    return {{"startDateTime", start.toUTC().toString(Qt::ISODateWithMs)},
            {"endDateTime", start.addMSecs(duration).toUTC().toString(Qt::ISODateWithMs)}};
}

QDate lastDay(const QJsonObject &rule)
{
    return rule.value("endType").toString() == "until" ? parseDay(rule.value("until").toString()) : QDate{};
}

}

bool validRule(const QJsonObject &rule)
{
    if (!freqs.contains(rule.value("freq").toString()))
        return false;
    const auto interval = rule.value("interval");
    if (interval.isDouble() && (interval.toInt() < 1 || interval.toInt() > 99))
        return false;
    if (rule.contains("days")) {
        if (!rule.value("days").isArray())
            return false;
        for (const auto &entry : rule.value("days").toArray()) {
            if (!entry.isDouble() || entry.toInt() < 1 || entry.toInt() > 7)
                return false;
        }
    }
    const auto end = rule.value("endType").toString("never");
    if (!endTypes.contains(end))
        return false;
    if (end == "until" && !parseDay(rule.value("until").toString()).isValid())
        return false;
    if (end == "count" && (rule.value("count").toInt() < 1 || rule.value("count").toInt() > 999))
        return false;
    return true;
}

bool validExtras(const QJsonObject &schedule)
{
    if (schedule.contains("recurrence") && !validRule(schedule.value("recurrence").toObject()))
        return false;
    if (schedule.contains("recurrence") && !schedule.value("recurrence").isObject())
        return false;
    if (schedule.contains("exceptions")) {
        if (!schedule.value("exceptions").isObject())
            return false;
        const auto exceptions = schedule.value("exceptions").toObject();
        for (auto it = exceptions.begin(); it != exceptions.end(); ++it) {
            if (!parseDay(it.key()).isValid() || !it.value().isObject())
                return false;
        }
    }
    if (schedule.contains("doneDates")) {
        if (!schedule.value("doneDates").isArray())
            return false;
        for (const auto &entry : schedule.value("doneDates").toArray()) {
            if (!parseDay(entry.toString()).isValid())
                return false;
        }
    }
    return true;
}

bool isRecurring(const QJsonObject &schedule)
{
    return schedule.value("recurrence").isObject();
}

QString occurrenceId(const QString &seriesId, const QDate &day)
{
    return seriesId + "@" + day.toString(Qt::ISODate);
}

QDate startDate(const QJsonObject &schedule)
{
    const auto text = schedule.value("startDateTime").toString();
    if (schedule.value("isAllDay").toBool())
        return parseDay(text);
    return parseInstant(text).toLocalTime().date();
}

QJsonObject baseOccurrence(const QJsonObject &schedule, const QDate &day)
{
    return build(schedule, day);
}

int countBefore(const QJsonObject &schedule, const QDate &day)
{
    const auto rule = schedule.value("recurrence").toObject();
    const auto start = startDate(schedule);
    int count = 0;
    for (auto d = start; d < day && start.daysTo(d) < maxScanDays; d = d.addDays(1)) {
        if (matches(rule, start, d))
            ++count;
    }
    return count;
}

QJsonArray occurrences(const QJsonObject &schedule, const QDate &from, const QDate &to)
{
    QJsonArray result;
    if (!isRecurring(schedule) || !from.isValid() || !to.isValid())
        return result;
    const auto rule = schedule.value("recurrence").toObject();
    const auto start = startDate(schedule);
    if (!start.isValid() || start > to)
        return result;
    const auto until = lastDay(rule);
    const bool counted = rule.value("endType").toString() == "count";
    const int limit = rule.value("count").toInt();
    const auto exceptions = schedule.value("exceptions").toObject();
    QSet<QString> done;
    for (const auto &entry : schedule.value("doneDates").toArray())
        done.insert(entry.toString());
    const auto span = build(schedule, start);
    const qint64 spanDays = schedule.value("isAllDay").toBool()
        ? parseDay(span.value("startDateTime").toString()).daysTo(parseDay(span.value("endDateTime").toString()))
        : parseInstant(span.value("startDateTime").toString()).toLocalTime().date().daysTo(
              parseInstant(span.value("endDateTime").toString()).addMSecs(-1).toLocalTime().date());

    int seen = 0;
    for (auto day = start; day <= to && start.daysTo(day) < maxScanDays; day = day.addDays(1)) {
        if (until.isValid() && day > until)
            break;
        if (!matches(rule, start, day))
            continue;
        if (counted && ++seen > limit)
            break;
        if (day.addDays(spanDays) < from)
            continue;
        const auto key = day.toString(Qt::ISODate);
        const auto exception = exceptions.value(key).toObject();
        if (exception.value("skipped").toBool())
            continue;
        auto occurrence = build(schedule, day);
        if (exception.contains("startDateTime"))
            occurrence.insert("startDateTime", exception.value("startDateTime"));
        if (exception.contains("endDateTime"))
            occurrence.insert("endDateTime", exception.value("endDateTime"));
        occurrence.insert("id", occurrenceId(schedule.value("id").toString(), day));
        occurrence.insert("seriesId", schedule.value("id"));
        occurrence.insert("occurrenceDate", key);
        occurrence.insert("taskId", schedule.value("taskId"));
        occurrence.insert("isAllDay", schedule.value("isAllDay"));
        occurrence.insert("recurring", true);
        occurrence.insert("recurrence", schedule.value("recurrence"));
        occurrence.insert("modified", !exception.isEmpty());
        occurrence.insert("done", done.contains(key));
        result.append(occurrence);
    }
    return result;
}

}
