#include "recurrence.h"

#include <QDateTime>
#include <QSet>
#include <QTimeZone>

#include <algorithm>

namespace Recurrence {
namespace {

const QStringList freqs{"daily", "weekdays", "weekly", "monthly", "custom"};
const QStringList endTypes{"never", "until", "count"};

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
    const QDateTime start(day, baseStart.time(), QTimeZone::LocalTime);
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
    const int limit = rule.value("count").toInt();
    for (auto d = start; d.isValid() && d < day; d = d.addDays(1)) {
        if (matches(rule, start, d))
            ++count;
        if (limit > 0 && count >= limit)
            break;
    }
    return count;
}

bool hasOccurrence(const QJsonObject &schedule, const QDate &day)
{
    const auto start = startDate(schedule);
    const auto rule = schedule.value("recurrence").toObject();
    if (rule.isEmpty() || !day.isValid() || !start.isValid() || !matches(rule, start, day))
        return false;
    const auto until = lastDay(rule);
    const auto override = schedule.value("exceptions").toObject().value(day.toString(Qt::ISODate)).toObject();
    return (!until.isValid() || day <= until) && !override.value("skipped").toBool()
        && (rule.value("endType").toString() != "count" || countBefore(schedule, day) < rule.value("count").toInt());
}

QJsonArray occurrences(const QJsonObject &schedule, const QDate &from, const QDate &to)
{
    QJsonArray result;
    if (!isRecurring(schedule) || !from.isValid() || !to.isValid())
        return result;
    const auto rule = schedule.value("recurrence").toObject();
    const auto start = startDate(schedule);
    if (!start.isValid())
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
        ? parseDay(span.value("startDateTime").toString()).daysTo(parseDay(span.value("endDateTime").toString()).addDays(-1))
        : parseInstant(span.value("startDateTime").toString()).toLocalTime().date().daysTo(
              parseInstant(span.value("endDateTime").toString()).addMSecs(-1).toLocalTime().date());

    const bool allDay = schedule.value("isAllDay").toBool();
    QList<QJsonObject> visible;
    const auto append = [&](const QDate &day, const QJsonObject &exception) {
        const auto key = day.toString(Qt::ISODate);
        if (exception.value("skipped").toBool())
            return;
        auto occurrence = build(schedule, day);
        if (exception.contains("startDateTime"))
            occurrence.insert("startDateTime", exception.value("startDateTime"));
        if (exception.contains("endDateTime"))
            occurrence.insert("endDateTime", exception.value("endDateTime"));
        const auto startText = occurrence.value("startDateTime").toString();
        const auto endText = occurrence.value("endDateTime").toString();
        const auto first = allDay ? parseDay(startText) : parseInstant(startText).toLocalTime().date();
        const auto last = allDay ? parseDay(endText).addDays(-1)
                                 : parseInstant(endText).addMSecs(-1).toLocalTime().date();
        if (!first.isValid() || !last.isValid() || first > to || last < from)
            return;
        occurrence.insert("id", occurrenceId(schedule.value("id").toString(), day));
        occurrence.insert("seriesId", schedule.value("id"));
        occurrence.insert("occurrenceDate", key);
        occurrence.insert("taskId", schedule.value("taskId"));
        occurrence.insert("isAllDay", schedule.value("isAllDay"));
        occurrence.insert("recurring", true);
        occurrence.insert("recurrence", schedule.value("recurrence"));
        for (const auto &field : {"poster", "posterHighlight"}) {
            if (schedule.contains(field))
                occurrence.insert(field, schedule.value(field));
        }
        if (exception.contains("poster")) {
            occurrence.insert("poster", exception.value("poster"));
            occurrence.insert("occurrencePoster", exception.value("poster"));
        }
        if (exception.contains("posterHighlight")) {
            occurrence.insert("posterHighlight", exception.value("posterHighlight"));
            occurrence.insert("occurrencePosterHighlight", exception.value("posterHighlight"));
        }
        occurrence.insert("modified", !exception.isEmpty());
        occurrence.insert("done", done.contains(key));
        visible.append(occurrence);
    };
    // Timed blocks may touch one extra local day at a daylight saving transition.
    const auto earliest = qMax(start, from.addDays(-qMax<qint64>(0, spanDays) - !allDay));
    int seen = counted ? countBefore(schedule, earliest) : 0;
    for (auto day = earliest; day.isValid() && day <= to; day = day.addDays(1)) {
        if (until.isValid() && day > until)
            break;
        if (!matches(rule, start, day))
            continue;
        if (counted && ++seen > limit)
            break;
        if (!exceptions.contains(day.toString(Qt::ISODate)))
            append(day, {});
    }
    // Evaluate overrides on their effective dates, even when the original date is outside the view.
    for (auto it = exceptions.begin(); it != exceptions.end(); ++it) {
        const auto day = parseDay(it.key());
        if (day.isValid() && (!until.isValid() || day <= until) && matches(rule, start, day)
            && (!counted || countBefore(schedule, day) < limit))
            append(day, it.value().toObject());
    }
    std::sort(visible.begin(), visible.end(), [](const QJsonObject &left, const QJsonObject &right) {
        return left.value("startDateTime").toString() < right.value("startDateTime").toString();
    });
    for (const auto &occurrence : visible)
        result.append(occurrence);
    return result;
}

}
