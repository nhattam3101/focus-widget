.pragma library

const step = 15

function pad(value) {
    return String(value).padStart(2, "0")
}

function dayKey(date) {
    return String(date.getFullYear()).padStart(4, "0") + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}

function dayDate(key) {
    return new Date(key + "T12:00:00")
}

function addDays(key, days) {
    const date = dayDate(key)
    date.setDate(date.getDate() + days)
    return dayKey(date)
}

function monday(key) {
    return addDays(key, -((dayDate(key).getDay() + 6) % 7))
}

function timeText(minute) {
    return pad(Math.floor(minute / 60)) + ":" + pad(minute % 60)
}

function minuteOf(date) {
    return date.getHours() * 60 + date.getMinutes()
}

function timeOn(key, minute) {
    const next = Math.floor(minute / 1440)
    const day = addDays(key, next)
    const time = timeText(minute - next * 1440)
    return localTime(day, time)
}

function localTime(key, text) {
    if (!/^\d{4}-\d\d-\d\d$/.test(key) || !/^([01]\d|2[0-3]):[0-5]\d$/.test(text))
        return null
    const date = new Date(key + "T" + text + ":00")
    if (isNaN(date.getTime()) || dayKey(date) !== key || timeText(minuteOf(date)) !== text)
        return null
    return date
}

function onDay(schedule, key) {
    if (schedule.isAllDay)
        return schedule.startDateTime <= key && key < schedule.endDateTime
    const start = new Date(schedule.startDateTime)
    const end = new Date(schedule.endDateTime)
    return start < new Date(addDays(key, 1) + "T00:00:00") && end > new Date(key + "T00:00:00")
}

function summary(schedule) {
    const start = new Date(schedule.startDateTime)
    return schedule.isAllDay ? schedule.startDateTime + " · All day"
                             : dayKey(start) + " · " + timeText(minuteOf(start))
}

function scheduleInfo(schedules, now) {
    if (!schedules.length)
        return ""
    const start = schedule => schedule.isAllDay ? new Date(schedule.startDateTime + "T00:00:00").getTime()
                                                : Date.parse(schedule.startDateTime)
    const end = schedule => schedule.isAllDay ? new Date(schedule.endDateTime + "T00:00:00").getTime()
                                              : Date.parse(schedule.endDateTime)
    const ordered = schedules.slice().sort((a, b) => start(a) - start(b))
    const nearest = ordered.find(schedule => end(schedule) > now.getTime()) ?? ordered[ordered.length - 1]
    return (nearest.recurrence ? "↻ " : "") + summary(nearest) + (ordered.length > 1 ? " · " + ordered.length + " schedules" : "")
}

function timedLayout(schedules, key) {
    const blocks = schedules.map(schedule => {
        const start = new Date(schedule.startDateTime)
        const end = new Date(schedule.endDateTime)
        const from = dayKey(start) < key ? 0 : minuteOf(start)
        const to = dayKey(end) > key ? 1440 : minuteOf(end)
        return { schedule: schedule, from: from, to: Math.min(1440, Math.max(to, from + 15)),
                 clippedStart: dayKey(start) < key, clippedEnd: dayKey(end) > key }
    }).sort((a, b) => a.from - b.from || b.to - a.to)
    let group = []
    let columns = []
    let maxEnd = 0
    function finishGroup() {
        for (const item of group)
            item.columns = columns.length
        group = []
        columns = []
        maxEnd = 0
    }
    for (const item of blocks) {
        if (item.from >= maxEnd)
            finishGroup()
        let column = columns.findIndex(end => end <= item.from)
        if (column < 0)
            column = columns.length
        columns[column] = item.to
        item.column = column
        group.push(item)
        maxEnd = Math.max(maxEnd, item.to)
    }
    finishGroup()
    return blocks
}
