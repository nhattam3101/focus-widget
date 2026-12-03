pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "Tasks.js" as Tasks
import "Posters.js" as Posters
import "CalendarDates.js" as Dates

Controls.Dialog {
    id: editor
    required property var repository
    required property Theme tokens
    property string lockedTaskId: ""
    property string selectedTaskId: ""
    property var original: null
    property string defaultDay: ""
    property int defaultMinute: 540
    property int defaultEndMinute: -1
    property string validation: ""
    property bool confirmingRemoval: false
    property string firstDay: ""
    property string lastDay: ""
    property int startMinute: 540
    property int endMinute: 600
    property bool datesOnly: false
    property bool categoryChanged: false
    property bool customDuration: false
    property string repeatFreq: "none"
    property int repeatInterval: 1
    property var repeatDays: []
    property string repeatEnd: "never"
    property string untilDay: ""
    property int repeatCount: 10
    property int scopeIndex: 0
    property var posterDrafts: ({})
    readonly property var posterStore: typeof widgetController === "undefined" ? null : widgetController
    readonly property var series: repository.schedules.find(entry => entry.id === seriesId)
    readonly property bool occurrenceScope: recurringOriginal && scopeIndex === 0
    readonly property var posterDraft: posterDrafts[scopeIndex] ?? ({})
    readonly property string inheritedPoster: (occurrenceScope ? series?.poster : "") || Posters.taskPoster(posterStore, chosenTask)

    function changePoster(fields) {
        const updated = Object.assign({}, posterDrafts)
        updated[scopeIndex] = Object.assign({}, posterDraft, fields)
        posterDrafts = updated
    }
    readonly property var freqIds: ["none", "daily", "weekly", "weekdays", "monthly", "custom"]
    readonly property var scopeIds: ["this", "following", "all"]
    readonly property bool repeating: repeatFreq !== "none" && (!recurringOriginal || scopeIndex !== 0)
    readonly property string recurrenceSummary: {
        if (recurringOriginal && scopeIndex === 0)
            return "Only this event changes."
        if (repeatFreq === "none")
            return ""
        const names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        const n = repeatInterval
        const startDay = firstDay ? (Dates.dayDate(firstDay).getDay() + 6) % 7 : 0
        let text
        if (repeatFreq === "daily")
            text = n === 1 ? "Every day" : "Every " + n + " days"
        else if (repeatFreq === "weekdays")
            text = "Every weekday (Mon–Fri)"
        else if (repeatFreq === "monthly")
            text = (n === 1 ? "Every month" : "Every " + n + " months") + " on day " + (firstDay ? Dates.dayDate(firstDay).getDate() : "")
        else {
            const days = repeatFreq === "custom" && repeatDays.length
                ? repeatDays.slice().sort().map(day => names[day - 1]) : [names[startDay]]
            text = (n === 1 ? "Every week" : "Every " + n + " weeks") + " on " + days.join(", ")
        }
        if (repeatEnd === "until")
            text += ", until " + (untilDay || Dates.addDays(firstDay, 30))
        else if (repeatEnd === "count")
            text += ", " + repeatCount + (repeatCount === 1 ? " time" : " times")
        return text
    }
    readonly property bool recurringOriginal: !!original?.recurrence
    readonly property bool editingOccurrence: !!original?.occurrenceDate && recurringOriginal
    readonly property string seriesId: original?.seriesId ?? original?.id ?? ""
    readonly property string occurrenceDay: original?.occurrenceDate
        ?? (original ? (original.isAllDay ? original.startDateTime : Dates.dayKey(new Date(original.startDateTime))) : "")
    readonly property var chosenTask: repository.tasks.find(task => task.id === selectedTaskId)
    readonly property var previewRange: timeRange()
    readonly property int durationMinutes: previewRange ? Math.round((previewRange.to - previewRange.from) / 60000) : 0
    readonly property bool overlaps: previewRange ? repository.schedules.some(schedule => {
        if (schedule.id === original?.id)
            return false
        const from = Date.parse(schedule.startDateTime + (schedule.isAllDay ? "T00:00:00" : ""))
        const to = Date.parse(schedule.endDateTime + (schedule.isAllDay ? "T00:00:00" : ""))
        return from < previewRange.to && to > previewRange.from
    }) : false
    readonly property var choices: [{ id: "", title: "＋ New task" }].concat(Array.from(repository.tasks))
    readonly property var taskSchedules: lockedTaskId
        ? repository.schedules.filter(schedule => schedule.taskId === lockedTaskId)
        : []

    modal: true
    dim: false
    focus: true
    padding: 12
    closePolicy: Controls.Popup.CloseOnEscape
    width: Math.min(438, parent ? parent.width - 14 : 438)
    height: Math.min(implicitHeight, parent ? parent.height - 12 : implicitHeight)

    function begin(taskId, schedule, day, minute, end) {
        lockedTaskId = taskId
        defaultDay = day
        defaultMinute = minute
        defaultEndMinute = end ?? -1
        schedulePicker.currentIndex = schedule ? taskSchedules.findIndex(item => item.id === schedule.id) + 1 : 0
        load(schedule)
        open()
    }

    function load(schedule) {
        original = schedule ?? null
        posterDrafts = ({})
        validation = ""
        confirmingRemoval = false
        selectedTaskId = original?.taskId ?? lockedTaskId
        newTitle.clear()
        newPriority.currentIndex = 1
        categoryChanged = false
        customDuration = false
        category.selectedId = Qt.binding(() => editor.chosenTask?.categoryId ?? Tasks.defaultCategory(editor.repository.categories))
        datesOnly = original?.isAllDay ?? false
        const rule = original?.recurrence
        repeatFreq = rule?.freq ?? "none"
        repeatInterval = rule?.interval ?? 1
        repeatDays = rule?.days ? Array.from(rule.days) : []
        repeatEnd = rule?.endType ?? "never"
        untilDay = rule?.until ?? ""
        repeatCount = rule?.count ?? 10
        scopeIndex = editingOccurrence ? 0 : 2
        const start = original && !datesOnly ? new Date(original.startDateTime) : Dates.timeOn(defaultDay, defaultMinute)
        const end = original && !datesOnly ? new Date(original.endDateTime) : Dates.timeOn(defaultDay, defaultEndMinute >= 0 ? defaultEndMinute : Math.min(1440, defaultMinute + 60))
        firstDay = datesOnly ? original.startDateTime : start ? Dates.dayKey(start) : defaultDay
        lastDay = datesOnly ? Dates.addDays(original.endDateTime, -1) : end ? Dates.dayKey(end) : defaultDay
        startMinute = start ? Dates.minuteOf(start) : defaultMinute
        endMinute = end ? Dates.minuteOf(end) : (defaultMinute + 60) % 1440
    }

    function instant(day, minute, saved) {
        if (saved && original && !original.isAllDay) {
            const prior = new Date(saved)
            if (Dates.dayKey(prior) === day && Dates.minuteOf(prior) === minute)
                return prior
        }
        return Dates.timeOn(day, minute)
    }

    function timeRange() {
        if (!firstDay || !lastDay)
            return null
        if (datesOnly) {
            if (lastDay < firstDay)
                return null
            const exclusiveEnd = Dates.addDays(lastDay, 1)
            if (!Tasks.validDate(exclusiveEnd))
                return null
            return { start: firstDay, end: exclusiveEnd, from: Date.parse(firstDay + "T00:00:00"),
                     to: Date.parse(exclusiveEnd + "T00:00:00") }
        }
        const from = instant(firstDay, startMinute, original?.startDateTime)
        const to = instant(lastDay, endMinute, original?.endDateTime)
        if (!from || !to || from >= to)
            return null
        return { start: from.toISOString(), end: to.toISOString(), from: from.getTime(), to: to.getTime() }
    }

    function setDuration(minutes) {
        const start = instant(firstDay, startMinute, original?.startDateTime)
        if (!start || minutes <= 0)
            return
        const end = new Date(start.getTime() + minutes * 60000)
        lastDay = Dates.dayKey(end)
        endMinute = Dates.minuteOf(end)
    }

    function changeStart(day, minute) {
        if (firstDay === day && startMinute === minute)
            return
        const duration = durationMinutes || 60
        const span = (Date.parse(lastDay) - Date.parse(firstDay)) / 86400000
        firstDay = day
        startMinute = minute
        if (datesOnly)
            lastDay = Dates.addDays(day, Math.max(0, span))
        else
            setDuration(duration)
    }

    function buildRule() {
        if (repeatFreq === "none")
            return null
        const rule = { freq: repeatFreq, interval: repeatFreq === "weekdays" ? 1 : repeatInterval, endType: repeatEnd }
        if (repeatFreq === "custom")
            rule.days = repeatDays.length ? repeatDays.slice().sort() : [Dates.dayDate(firstDay).getDay() || 7]
        if (repeatEnd === "until")
            rule.until = untilDay || Dates.addDays(firstDay, 30)
        if (repeatEnd === "count")
            rule.count = repeatCount
        return rule
    }

    function submit() {
        validation = ""
        if (!previewRange) {
            validation = datesOnly ? "Last day must be on or after start." : "End must be after start. Check the dates and local times."
            return
        }
        const taskId = original?.taskId || lockedTaskId || selectedTaskId
        const task = taskId ? {} : Object.assign(Tasks.create(repository.newId(), newTitle.text, category.selectedId),
                                                 {priority: newPriority.currentText})
        if (!taskId && !Tasks.validTask(task)) {
            validation = "Enter a task title and choose a category."
            return
        }
        const rule = buildRule()
        if (rule?.until && rule.until < firstDay && (!recurringOriginal || scopeIndex !== 0)) {
            validation = "The repeat end date must not be before the first event."
            return
        }
        if (recurringOriginal) {
            const change = { startDateTime: previewRange.start, endDateTime: previewRange.end, isAllDay: datesOnly }
            for (const key of ["startDateTime", "endDateTime", "isAllDay"]) {
                if (change[key] === original[key])
                    delete change[key]
            }
            const scope = scopeIds[scopeIndex]
            const previousRule = original.recurrence
            if (scope !== "this" && (!rule || Object.keys(rule).length !== Object.keys(previousRule).length
                    || Object.keys(rule).some(key => String(rule[key]) !== String(previousRule[key])))) {
                change.recurrence = rule
            }
            if (categoryChanged)
                change.categoryId = category.selectedId
            if (repository.editOccurrence(seriesId, occurrenceDay, scope, Object.assign(change, posterDraft)))
                close()
            else
                validation = repository.error
            return
        }
        const fields = { id: original?.id ?? repository.newId(), taskId: taskId || task.id,
                         startDateTime: previewRange.start, endDateTime: previewRange.end, isAllDay: datesOnly }
        if (original) {
            for (const key of ["taskId", "startDateTime", "endDateTime", "isAllDay"]) {
                if (fields[key] === original[key])
                    delete fields[key]
            }
        }
        if (rule)
            fields.recurrence = rule
        if (taskId && categoryChanged)
            fields.categoryId = category.selectedId
        if (repository.saveSchedule(Object.assign(fields, posterDraft), original !== null, task))
            close()
        else
            validation = repository.error
    }

    palette.text: tokens.ink
    palette.windowText: tokens.ink
    palette.base: tokens.surface
    palette.button: tokens.secondarySurface
    palette.buttonText: tokens.ink
    palette.highlight: tokens.accentFill
    palette.highlightedText: tokens.accentInk
    palette.placeholderText: tokens.muted

    background: Rectangle {
        radius: editor.tokens.cardRadius
        color: editor.tokens.surface
        border.color: editor.tokens.border
    }

    CategoryEditor {
        id: customCategory
        parent: editor.contentItem
        anchors.centerIn: parent
        repository: editor.repository
        tokens: editor.tokens
        onCategorySaved: id => {
            category.selectedId = id
            editor.categoryChanged = true
        }
    }

    header: Text {
        topPadding: 12
        leftPadding: 12
        bottomPadding: 8
        text: editor.original ? "Edit schedule" : "Schedule task"
        color: editor.tokens.ink
        font.pixelSize: 16
        font.weight: Font.DemiBold
    }

    contentItem: Controls.ScrollView {
        objectName: "scheduleForm"
        clip: true
        contentWidth: availableWidth
        contentHeight: form.implicitHeight
        implicitHeight: form.implicitHeight
        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

        ColumnLayout {
            id: form
            width: editor.contentItem.width
            spacing: 10

            Card {
                title: "Task"
                Picker {
                    id: schedulePicker
                    objectName: "taskSchedules"
                    visible: editor.taskSchedules.length > 0
                    Layout.fillWidth: true
                    Accessible.name: "Manage existing schedules"
                    model: ["＋ Add schedule"].concat(editor.taskSchedules.map(schedule => Dates.summary(schedule)))
                    onActivated: index => editor.load(index > 0 ? editor.taskSchedules[index - 1] : null)
                }
                Text {
                    visible: editor.lockedTaskId !== "" || editor.original !== null
                    Layout.fillWidth: true
                    text: editor.choices.find(task => task.id === (editor.original?.taskId ?? editor.lockedTaskId))?.title ?? "Task unavailable"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: editor.tokens.secondary
                }
                Picker {
                    id: taskPicker
                    objectName: "scheduleTaskPicker"
                    visible: !editor.lockedTaskId && !editor.original
                    Layout.fillWidth: true
                    Accessible.name: "Task to schedule"
                    textRole: "title"
                    valueRole: "id"
                    model: editor.choices
                    currentIndex: editor.choices.findIndex(task => task.id === editor.selectedTaskId)
                    onActivated: {
                        editor.selectedTaskId = currentValue
                        editor.categoryChanged = false
                        category.selectedId = Qt.binding(() => editor.chosenTask?.categoryId ?? Tasks.defaultCategory(editor.repository.categories))
                    }
                }
                Picker {
                    id: newPriority
                    visible: taskPicker.visible && !editor.selectedTaskId
                    Layout.fillWidth: true
                    Accessible.name: "Priority"
                    model: Tasks.priorities
                    currentIndex: 1
                }
                Field {
                    id: newTitle
                    objectName: "scheduleNewTitle"
                    visible: taskPicker.visible && !editor.selectedTaskId
                    placeholderText: "New task title"
                    Accessible.name: placeholderText
                    maximumLength: Tasks.titleLimit
                    Layout.fillWidth: true
                }
                CategorySelector {
                    id: category
                    objectName: "scheduleCategory"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    tokens: editor.tokens
                    categories: editor.repository.categories
                    onCreateRequested: customCategory.begin("", false)
                    onCategoryChosen: editor.categoryChanged = true
                }
            }
            Card {
                title: "Date & Time"
                RowLayout {
                    Layout.fillWidth: true
                    PlannerDatePicker {
                        objectName: "scheduleStartDate"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        tokens: editor.tokens
                        day: editor.firstDay
                        caption: "Start date"
                        popupParent: editor.contentItem
                        onChosen: day => editor.changeStart(day, editor.startMinute)
                    }
                    PlannerDatePicker {
                        objectName: "scheduleEndDate"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        tokens: editor.tokens
                        day: editor.lastDay
                        caption: editor.datesOnly ? "Last day" : "End date"
                        popupParent: editor.contentItem
                        onChosen: day => editor.lastDay = day
                    }
                }
                Divider {}
                Controls.Switch {
                    id: allDay
                    objectName: "scheduleAllDay"
                    text: "All day"
                    checked: editor.datesOnly
                    enabled: !editor.editingOccurrence || editor.scopeIndex !== 0
                    onToggled: editor.datesOnly = checked
                    indicator: Rectangle {
                        x: allDay.leftPadding
                        y: (allDay.height - height) / 2
                        implicitWidth: 35; implicitHeight: 20
                        radius: height / 2
                        color: allDay.checked ? editor.tokens.accentFill : editor.tokens.secondarySurface
                        border.color: allDay.visualFocus ? editor.tokens.accent : editor.tokens.border
                        Rectangle {
                            x: allDay.checked ? parent.width - width - 3 : 3
                            y: 3; width: 14; height: 14; radius: 7
                            color: editor.tokens.accentInk
                            Behavior on x { NumberAnimation { duration: 130 } }
                        }
                    }
                }
                Divider { visible: !editor.datesOnly }
                RowLayout {
                    visible: !editor.datesOnly
                    Layout.fillWidth: true
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Text { text: "Start time"; color: editor.tokens.secondary; font.pixelSize: 11 }
                        WheelTimePicker {
                            Layout.fillWidth: true
                            objectName: "scheduleStartTime"
                            tokens: editor.tokens
                            minute: editor.startMinute
                            showSlider: editor.width >= 340
                            onChosen: value => editor.changeStart(editor.firstDay, value)
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Text { text: "End time"; color: editor.tokens.secondary; font.pixelSize: 11 }
                        WheelTimePicker {
                            Layout.fillWidth: true
                            objectName: "scheduleEndTime"
                            tokens: editor.tokens
                            minute: editor.endMinute
                            showSlider: editor.width >= 340
                            onChosen: value => editor.endMinute = value
                        }
                    }
                }
                Flow {
                    objectName: "durationPresets"
                    visible: !editor.datesOnly
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: [{name:"15m", length:15}, {name:"30m", length:30}, {name:"1h", length:60},
                                {name:"1.5h", length:90}, {name:"2h", length:120}]
                        delegate: UiButton {
                            required property var modelData
                            tokens: editor.tokens
                            objectName: "duration/" + modelData.length
                            text: modelData.name
                            controlHeight: 25
                            checked: editor.durationMinutes === modelData.length && !editor.customDuration
                            onClicked: {
                                editor.customDuration = false
                                editor.setDuration(modelData.length)
                            }
                        }
                    }
                    UiButton {
                        text: "Custom"; controlHeight: 25; tokens: editor.tokens; checked: editor.customDuration
                        onClicked: editor.customDuration = !editor.customDuration
                    }
                }
                RowLayout {
                    visible: editor.customDuration && !editor.datesOnly
                    UiButton {
                        text: "−15m"; tokens: editor.tokens; controlHeight: 25
                        enabled: editor.durationMinutes > 15
                        onClicked: editor.setDuration(editor.durationMinutes - 15)
                    }
                    UiButton {
                        text: "+15m"; tokens: editor.tokens; controlHeight: 25
                        onClicked: editor.setDuration(Math.max(0, editor.durationMinutes) + 15)
                    }
                }
            }
            Card {
                title: "Recurrence"
                Text {
                    visible: editor.editingOccurrence
                    text: "Apply changes to"
                    color: editor.tokens.secondary
                    font.pixelSize: 11
                }
                ColumnLayout {
                    visible: editor.editingOccurrence
                    spacing: 0
                    Repeater {
                        model: ["This event", "This and following events", "All events"]
                        Radio {
                            required property int index
                            required property string modelData
                            objectName: "scope" + index
                            text: modelData
                            checked: editor.scopeIndex === index
                            onClicked: editor.scopeIndex = index
                        }
                    }
                }
                Divider { visible: editor.recurringOriginal && editor.scopeIndex !== 0 }
                Picker {
                    objectName: "scheduleRepeat"
                    visible: !editor.recurringOriginal || editor.scopeIndex !== 0
                    Layout.fillWidth: true
                    Accessible.name: "Repeat"
                    model: ["Does not repeat", "Daily", "Weekly", "Weekdays", "Monthly", "Custom"]
                    icons: editor.freqIds
                    currentIndex: Math.max(0, editor.freqIds.indexOf(editor.repeatFreq))
                    onActivated: index => editor.repeatFreq = editor.freqIds[index]
                }
                RowLayout {
                    visible: editor.repeating && editor.repeatFreq !== "weekdays"
                    spacing: 8
                    Text { text: "Every"; color: editor.tokens.secondary; font.pixelSize: 12 }
                    Stepper {
                        objectName: "scheduleInterval"
                        value: editor.repeatInterval
                        from: 1; to: 99
                        onMoved: v => editor.repeatInterval = v
                    }
                    Text {
                        text: ({ daily: "day(s)", weekly: "week(s)", custom: "week(s)", monthly: "month(s)" })[editor.repeatFreq] ?? ""
                        color: editor.tokens.secondary; font.pixelSize: 12
                    }
                }
                RowLayout {
                    visible: editor.repeating && editor.repeatFreq === "custom"
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                        Controls.AbstractButton {
                            id: dayToggle
                            required property int index
                            required property string modelData
                            objectName: "repeatDay" + (index + 1)
                            Layout.fillWidth: true
                            Layout.maximumWidth: 38
                            Layout.preferredHeight: 30
                            Layout.minimumWidth: 20
                            checkable: false
                            hoverEnabled: true
                            readonly property bool on: editor.repeatDays.includes(index + 1)
                            Accessible.name: modelData
                            Accessible.checked: on
                            onClicked: editor.repeatDays = on
                                ? editor.repeatDays.filter(day => day !== index + 1)
                                : editor.repeatDays.concat([index + 1])
                            contentItem: Text {
                                text: dayToggle.modelData.charAt(0)
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: dayToggle.on ? editor.tokens.accentInk : editor.tokens.ink
                            }
                            background: Rectangle {
                                radius: height / 2
                                color: dayToggle.on ? editor.tokens.accentFill
                                       : dayToggle.hovered ? editor.tokens.hover : editor.tokens.secondarySurface
                                border.color: dayToggle.visualFocus ? editor.tokens.accent : "transparent"
                            }
                        }
                    }
                }
                RowLayout {
                    visible: editor.repeating
                    Layout.fillWidth: true
                    spacing: 8
                    Picker {
                        objectName: "scheduleRepeatEnd"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Accessible.name: "Repeat ends"
                        model: ["Never ends", "Until date", "After N times"]
                        icons: ["none", "calendar", "daily"]
                        currentIndex: ["never", "until", "count"].indexOf(editor.repeatEnd)
                        onActivated: index => {
                            editor.repeatEnd = ["never", "until", "count"][index]
                            if (editor.repeatEnd === "until" && !editor.untilDay)
                                editor.untilDay = Dates.addDays(editor.firstDay, 30)
                        }
                    }
                    PlannerDatePicker {
                        visible: editor.repeatEnd === "until"
                        Layout.preferredWidth: 140
                        Layout.minimumWidth: 0
                        tokens: editor.tokens
                        day: editor.untilDay
                        caption: "Until"
                        popupParent: editor.contentItem
                        onChosen: day => editor.untilDay = day
                    }
                    Stepper {
                        visible: editor.repeatEnd === "count"
                        value: editor.repeatCount
                        from: 1; to: 999
                        onMoved: v => editor.repeatCount = v
                    }
                }
            }
            Card {
                title: "Summary"
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiButton {
                        objectName: "schedulePreview"
                        focusPolicy: Qt.NoFocus
                        hoverEnabled: false
                        Accessible.role: Accessible.StaticText
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        tokens: editor.tokens
                        checked: true
                        decorativeAccent: category.selected?.color ?? ""
                        leadingGlyph: category.selected?.icon ?? "tag"
                        text: (editor.chosenTask?.title || newTitle.text || "Task preview")
                            + (category.selected ? " · " + category.selected.name : "")
                    }
                    Text {
                        Layout.fillWidth: true
                        text: editor.firstDay ? editor.firstDay + (editor.lastDay !== editor.firstDay ? " → " + editor.lastDay : "")
                            + (editor.datesOnly ? " · All day" : " · " + Dates.timeText(editor.startMinute) + "–"
                                + Dates.timeText(editor.endMinute) + (editor.durationMinutes > 0
                                    ? " · " + editor.durationMinutes + " min" : "")) : ""
                        color: editor.tokens.secondary
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: editor.recurrenceSummary !== ""
                        text: "↻ " + editor.recurrenceSummary
                        color: editor.tokens.secondary
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        visible: editor.overlaps
                        text: "Overlaps an existing schedule"
                        color: editor.tokens.warning
                        font.pixelSize: 11
                    }
                }
            }
            PosterEditor {
                Layout.fillWidth: true
                tokens: editor.tokens
                store: editor.posterStore
                poster: editor.posterDraft.poster ?? (editor.occurrenceScope ? editor.original?.occurrencePoster : editor.series?.poster) ?? ""
                inheritedPoster: editor.inheritedPoster
                highlighted: editor.posterDraft.posterHighlight ?? (editor.occurrenceScope ? editor.original?.occurrencePosterHighlight : undefined)
                    ?? editor.series?.posterHighlight ?? editor.chosenTask?.posterHighlight ?? false
                onChanged: value => editor.changePoster({poster: value})
                onHighlightChanged: value => editor.changePoster({posterHighlight: value})
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: editor.confirmingRemoval ? (editor.recurringOriginal
                    ? "Remove " + ["this event", "this and following events", "all events"][editor.scopeIndex] + "? The task will be kept."
                    : "Remove this schedule? The task will be kept.") : editor.validation
                color: editor.tokens.danger
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
            }
        }
    }

    footer: RowLayout {
        spacing: 5
        implicitHeight: 46
        UiButton {
            objectName: "removeFromEditor"
            Layout.leftMargin: 10
            Layout.bottomMargin: 5
            visible: editor.original !== null
            text: editor.confirmingRemoval ? "Confirm" : "Remove"
            variant: "danger"
            tokens: editor.tokens
            onClicked: {
                if (!editor.confirmingRemoval)
                    editor.confirmingRemoval = true
                else if (editor.recurringOriginal
                         ? editor.repository.removeOccurrence(editor.seriesId, editor.occurrenceDay, editor.scopeIds[editor.scopeIndex])
                         : editor.repository.removeSchedule(editor.original.id))
                    editor.close()
                else {
                    editor.confirmingRemoval = false
                    editor.validation = editor.repository.error
                }
            }
        }
        Item { Layout.fillWidth: true }
        UiButton {
            objectName: "cancelSchedule"
            Layout.bottomMargin: 5
            controlHeight: 34
            text: "Cancel"
            tokens: editor.tokens
            onClicked: editor.close()
        }
        UiButton {
            objectName: "saveSchedule"
            Layout.rightMargin: 10
            Layout.bottomMargin: 5
            controlHeight: 34
            text: "Save"
            variant: "primary"
            tokens: editor.tokens
            onClicked: editor.submit()
        }
    }

    component Picker: UiDropdown {
        tokens: editor.tokens
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: editor.tokens.separator
    }

    component Card: Rectangle {
        id: card
        default property alias content: inner.data
        property string title: ""
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 24
        radius: editor.tokens.cardRadius
        color: editor.tokens.background
        border.color: editor.tokens.separator
        ColumnLayout {
            id: inner
            x: 12; y: 12
            width: parent.width - 24
            spacing: 8
            Text {
                visible: card.title !== ""
                text: card.title.toUpperCase()
                color: editor.tokens.secondary
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 0.6
            }
        }
    }

    component Stepper: RowLayout {
        id: stepper
        property int value: 1
        property int from: 1
        property int to: 99
        signal moved(int v)
        spacing: 4
        UiButton {
            text: "−"; tokens: editor.tokens; controlHeight: 26
            Accessible.name: "Decrease"
            enabled: stepper.value > stepper.from
            onClicked: stepper.moved(stepper.value - 1)
        }
        Text {
            text: stepper.value
            Layout.minimumWidth: 26
            horizontalAlignment: Text.AlignHCenter
            color: editor.tokens.ink
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        UiButton {
            text: "+"; tokens: editor.tokens; controlHeight: 26
            Accessible.name: "Increase"
            enabled: stepper.value < stepper.to
            onClicked: stepper.moved(stepper.value + 1)
        }
    }

    component Radio: Controls.RadioButton {
        id: radio
        implicitHeight: 28
        hoverEnabled: true
        spacing: 8
        indicator: Rectangle {
            x: radio.leftPadding
            y: (radio.height - height) / 2
            width: 16; height: 16; radius: 8
            color: "transparent"
            border.width: 1.5
            border.color: radio.checked ? editor.tokens.accent : editor.tokens.todoRing
            Rectangle {
                anchors.centerIn: parent
                width: 8; height: 8; radius: 4
                visible: radio.checked
                color: editor.tokens.accent
            }
        }
        contentItem: Text {
            leftPadding: 24
            text: radio.text
            verticalAlignment: Text.AlignVCenter
            color: editor.tokens.ink
            font.pixelSize: 12
        }
    }

    component Field: Controls.TextField {
        id: field
        property string caption: ""
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Accessible.name: caption || placeholderText
        topPadding: caption ? 16 : 7
        bottomPadding: 5
        font.pixelSize: 12
        selectByMouse: true
        background: Rectangle {
            radius: 8
            color: editor.tokens.secondarySurface
            border.color: field.activeFocus ? editor.tokens.accent : "transparent"
        }
        Text {
            visible: field.caption !== ""
            x: field.leftPadding
            y: 3
            text: field.caption
            color: editor.tokens.secondary
            font.pixelSize: 10
        }
    }
}
