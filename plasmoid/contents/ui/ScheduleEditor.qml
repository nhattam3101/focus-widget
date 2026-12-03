pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "Tasks.js" as Tasks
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
    property string validation: ""
    property bool confirmingRemoval: false
    property string firstDay: ""
    property string lastDay: ""
    property int startMinute: 540
    property int endMinute: 600
    property bool datesOnly: false
    property bool categoryChanged: false
    property bool customDuration: false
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

    function begin(taskId, schedule, day, minute) {
        lockedTaskId = taskId
        defaultDay = day
        defaultMinute = minute
        schedulePicker.currentIndex = schedule ? taskSchedules.findIndex(item => item.id === schedule.id) + 1 : 0
        load(schedule)
        open()
    }

    function load(schedule) {
        original = schedule ?? null
        validation = ""
        confirmingRemoval = false
        selectedTaskId = original?.taskId ?? lockedTaskId
        newTitle.clear()
        categoryChanged = false
        customDuration = false
        category.selectedId = Qt.binding(() => editor.chosenTask?.categoryId ?? Tasks.defaultCategory(editor.repository.categories))
        datesOnly = original?.isAllDay ?? false
        const start = original && !datesOnly ? new Date(original.startDateTime) : Dates.timeOn(defaultDay, defaultMinute)
        const end = original && !datesOnly ? new Date(original.endDateTime) : Dates.timeOn(defaultDay, defaultMinute + 60)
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

    function submit() {
        validation = ""
        if (!previewRange) {
            validation = datesOnly ? "Last day must be on or after start." : "End must be after start. Check the dates and local times."
            return
        }
        const taskId = original?.taskId || lockedTaskId || selectedTaskId
        const task = taskId ? {} : Tasks.create(repository.newId(), newTitle.text, category.selectedId)
        if (!taskId && !Tasks.validTask(task)) {
            validation = "Enter a task title and choose a category."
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
        if (taskId && categoryChanged)
            fields.categoryId = category.selectedId
        if (repository.saveSchedule(fields, original !== null, task))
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
        radius: 20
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
        bottomPadding: 5
        text: editor.original ? "Edit schedule" : "Schedule task"
        color: editor.tokens.ink
        font.pixelSize: 16
        font.weight: Font.DemiBold
    }

    contentItem: Controls.ScrollView {
        clip: true
        contentWidth: availableWidth
        contentHeight: form.implicitHeight
        implicitHeight: form.implicitHeight
        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

        ColumnLayout {
            id: form
            width: editor.contentItem.width
            spacing: 5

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
            Controls.Switch {
                id: allDay
                objectName: "scheduleAllDay"
                text: "All day"
                checked: editor.datesOnly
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
                    visible: editor.overlaps
                    text: "Overlaps an existing schedule"
                    color: editor.tokens.warning
                    font.pixelSize: 11
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: editor.confirmingRemoval ? "Remove this schedule? The task will be kept." : editor.validation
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
            Layout.leftMargin: 10
            Layout.bottomMargin: 5
            visible: editor.original !== null
            text: editor.confirmingRemoval ? "Confirm" : "Remove"
            variant: "danger"
            tokens: editor.tokens
            onClicked: {
                if (!editor.confirmingRemoval)
                    editor.confirmingRemoval = true
                else if (editor.repository.removeSchedule(editor.original.id))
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

    component Picker: Controls.ComboBox {
        id: dropdown
        implicitHeight: 34
        hoverEnabled: true
        leftPadding: 10
        rightPadding: 26
        font.pixelSize: 12
        indicator: Glyph {
            x: dropdown.width - 21
            y: (dropdown.height - height) / 2
            name: "chevron"
            tint: editor.tokens.secondary
            width: 13; height: 13
        }
        background: Rectangle {
            radius: 10
            color: dropdown.hovered || dropdown.down ? editor.tokens.hover : editor.tokens.secondarySurface
            border.color: dropdown.visualFocus ? editor.tokens.accent : "transparent"
        }
        popup.background: Rectangle { radius: 10; color: editor.tokens.surface; border.color: editor.tokens.border }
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
