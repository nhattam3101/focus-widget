#pragma once

#include <QDate>
#include <QJsonArray>
#include <QJsonObject>

// Shared (platform independent) recurrence engine. A recurring schedule is a single stored series:
//   recurrence: {freq: daily|weekdays|weekly|monthly|custom, interval, days:[1..7 Mon..Sun],
//                endType: never|until|count, until: "YYYY-MM-DD", count: N}
//   exceptions: {"YYYY-MM-DD": {skipped:true} | {startDateTime, endDateTime}}  (keyed by original date)
//   doneDates:  ["YYYY-MM-DD", ...]                                            (per-occurrence completion)
// Occurrences are generated on demand for a date window; they are never stored.
namespace Recurrence {

bool validRule(const QJsonObject &rule);
bool validExtras(const QJsonObject &schedule);
bool isRecurring(const QJsonObject &schedule);

QString occurrenceId(const QString &seriesId, const QDate &day);
QDate startDate(const QJsonObject &schedule);
bool hasOccurrence(const QJsonObject &schedule, const QDate &day);
// Occurrences whose span touches [from, to] (inclusive local dates). Skipped ones are omitted.
QJsonArray occurrences(const QJsonObject &schedule, const QDate &from, const QDate &to);
// Number of rule matches strictly before `day` (used to split count-limited series).
int countBefore(const QJsonObject &schedule, const QDate &day);
// Start/end of the generated (non-overridden) occurrence on `day`.
QJsonObject baseOccurrence(const QJsonObject &schedule, const QDate &day);

}
