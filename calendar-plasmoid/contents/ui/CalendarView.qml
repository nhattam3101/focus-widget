pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import org.kde.kirigami as Kirigami
import "CalendarDates.js" as Dates
import "Tasks.js" as Tasks
import "Posters.js" as Posters
import "Seasons.js" as Seasons

Controls.Pane {
    id: view

    required property QtObject plannerConfig
    required property var repository
    property var localClock: null
    property string instanceId: ""
    readonly property string localDay: localClock?.day || Seasons.calendarDay(now)
    readonly property var seasonalSettings: repository.seasonalPreferences ?? Seasons.preferences
    readonly property string activeSeason: Seasons.effectiveTheme(seasonalSettings, localDay)
    readonly property string greeting: seasonalSettings.greeting && seasonalSettings.intensity !== "minimal"
        ? Seasons.greetingForTheme(activeSeason, localDay) : ""

    // Plasma exposes the KConfig schema dynamically.
    // qmllint disable missing-property
    readonly property string themeMode: Seasons.appearance(plannerConfig.themeMode,
        repository.legacyLightApplets?.includes(instanceId) ?? false)
    function setTheme(mode: string) { plannerConfig.themeMode = mode }
    // qmllint enable missing-property
    Kirigami.Theme.colorSet: Kirigami.Theme.View
    readonly property color systemColor: Kirigami.Theme.backgroundColor
    readonly property bool dark: Seasons.isDark(themeMode, systemColor)

    property date now: new Date()
    readonly property string today: localDay
    property string selectedDay: today
    property bool preferWeek: true
    readonly property bool weekMode: preferWeek && width >= 600
    property bool showUnscheduled: true
    property var selectedEvent: null
    property string selectedTaskId: ""
    property var taskToEdit: null
    property bool deleteTaskOnOpen: false
    property bool creatingTask: false
    property var dragPreview: null
    property var creationPreview: null
    signal creationAborted()

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: !!view.creationPreview
        onActivated: view.creationAborted()
    }

    function creationMinute(y) {
        return Math.max(0, Math.min(1440, Math.round(y * 60 / hourHeight / Dates.step) * Dates.step))
    }

    function previewCreation(day, column, anchor, minute) {
        const first = Math.min(anchor, minute)
        creationPreview = {day, column, first, last: Math.max(first + Dates.step, Math.max(anchor, minute))}
    }

    readonly property string weekStart: Dates.monday(selectedDay)
    readonly property var days: weekMode ? Array.from({ length: 7 }, (_, i) => Dates.addDays(weekStart, i))
                                         : [selectedDay]
    readonly property var categoryById: new Map(repository.categories.map(category => [category.id, category]))
    readonly property var taskById: new Map(repository.tasks.map(task => [task.id, task]))
    readonly property var unscheduledTasks: {
        const scheduledIds = new Set(repository.schedules.map(schedule => schedule.taskId))
        return repository.tasks.filter(task => !scheduledIds.has(task.id))
    }
    readonly property var visibleOccurrences: {
        repository.schedules // Occurrences and completion are derived from the current snapshot.
        repository.tasks
        return repository.occurrences(Dates.addDays(days[0], -1), Dates.addDays(days[days.length - 1], 1))
    }
    readonly property var dayModels: days.map(key => {
        const schedules = visibleOccurrences.filter(schedule => Dates.onDay(schedule, key))
        return { key: key, allDay: schedules.filter(schedule => schedule.isAllDay),
                 timed: Dates.timedLayout(schedules.filter(schedule => !schedule.isAllDay), key) }
    })
    readonly property bool rangeEmpty: dayModels.every(day => !day.allDay.length && !day.timed.length)
    readonly property real hourHeight: 54
    readonly property real gutter: 46
    readonly property real dayWidth: (Math.max(1, availableWidth - gutter)) / days.length

    Layout.minimumWidth: 300
    Layout.minimumHeight: 320
    Layout.preferredWidth: 720
    Layout.preferredHeight: 480
    implicitWidth: 720
    implicitHeight: 480
    padding: width < 450 ? 10 : 14

    Theme { id: theme; dark: view.dark; season: view.activeSeason }

    palette.window: theme.surface
    palette.base: theme.surface
    palette.button: theme.secondarySurface
    palette.buttonText: theme.ink
    palette.text: theme.ink
    palette.windowText: theme.ink
    palette.highlight: theme.accentFill
    palette.highlightedText: theme.accentInk
    palette.placeholderText: theme.muted

    background: Rectangle {
        anchors.margins: 2
        radius: theme.radius
        color: theme.background
        border.color: theme.border
        SeasonalMotif { anchors.fill: parent; anchors.margins: 4; tokens: theme; intensity: view.seasonalSettings.intensity }
    }

    Timer {
        interval: 60000
        repeat: true
        running: view.visible
        onTriggered: view.now = new Date()
    }
    Window.onActiveChanged: if (Window.active) {
        localClock?.refresh()
        view.now = new Date()
    }

    function moveRange(direction) {
        selectedDay = Dates.addDays(selectedDay, direction * (weekMode ? 7 : 1))
    }
    function jumpToday() {
        selectedDay = today
        timeline.contentY = Math.max(0, Math.min(timeline.contentHeight - timeline.height,
                                                  hourHeight * Math.max(0, now.getHours() - 1)))
    }
    function chooseDay() {
        dateDialog.begin(selectedDay)
    }
    function rangeLabel() {
        if (!weekMode)
            return Qt.formatDate(Dates.dayDate(selectedDay), "ddd, d MMM yyyy")
        const first = Dates.dayDate(weekStart)
        const last = Dates.dayDate(Dates.addDays(weekStart, 6))
        return Qt.formatDate(first, first.getFullYear() === last.getFullYear() ? "d MMM" : "d MMM yyyy")
            + " – " + Qt.formatDate(last, "d MMM yyyy")
    }
    function openSchedule(taskId, schedule, day, minute, end) {
        scheduleEditor.begin(taskId, schedule, day, minute, end)
    }
    function showActions(schedule, taskId) {
        selectedEvent = schedule
        selectedTaskId = schedule?.taskId ?? taskId
        eventMenu.x = Math.max(0, (width - eventMenu.width) / 2)
        eventMenu.y = Math.max(0, (height - eventMenu.implicitHeight) / 2)
        eventMenu.open()
    }
    function editEventTask(deleting, creating = false) {
        const task = creating ? Tasks.create(repository.newId(), "", Tasks.defaultCategory(repository.categories))
                              : taskById.get(selectedTaskId)
        if (!task)
            return
        creatingTask = creating
        deleteTaskOnOpen = deleting
        taskToEdit = task
        taskDialog.open()
    }

    function gridSlot(scene, offset, allowMidnight) {
        const visible = timeline.mapFromItem(null, scene.x, scene.y)
        if (visible.y < 0 || visible.y >= timeline.height || visible.x < gutter || visible.x >= timeline.width)
            return null
        const point = grid.mapFromItem(null, scene.x, scene.y)
        const column = Math.min(days.length - 1, Math.floor((point.x - gutter) / dayWidth))
        const snapped = Math.round((point.y * 60 / hourHeight - offset) / Dates.step) * Dates.step
        return { column: column, key: days[column],
                 minute: Math.max(0, Math.min(allowMidnight ? 1440 : 1425, snapped)) }
    }

    function previewDrop(scene, offset, allowMidnight) {
        dragPreview = gridSlot(scene, offset, allowMidnight)
    }

    function previewAllDay(scene) {
        const p = allDay.mapFromItem(null, scene.x, scene.y)
        if (p.x < gutter || p.x >= allDay.width || p.y < 0 || p.y >= allDay.height) {
            dragPreview = null
            return
        }
        const column = Math.min(days.length - 1, Math.floor((p.x - gutter) / dayWidth))
        dragPreview = { column: column, key: days[column], allDay: true }
    }

    function finishDrag(schedule, taskId, edge, originalDay) {
        const slot = dragPreview
        dragPreview = null
        if (!slot)
            return
        // Committing can replace the delegates that handled this gesture.
        Qt.callLater(() => {
            if (slot.allDay && schedule) {
                const shift = (Date.parse(slot.key) - Date.parse(originalDay)) / 86400000
                if (shift !== 0) {
                    const moved = { startDateTime: Dates.addDays(schedule.startDateTime, shift),
                                    endDateTime: Dates.addDays(schedule.endDateTime, shift) }
                    if (schedule.recurring)
                        repository.editOccurrence(schedule.seriesId, schedule.occurrenceDate, "this", moved)
                    else
                        repository.saveSchedule(Object.assign({ id: schedule.id }, moved), true, {})
                }
                return
            }
            const instant = Dates.timeOn(slot.key, slot.minute)
            if (!instant)
                return
            if (!schedule) {
                openSchedule(taskId, null, slot.key, slot.minute)
                return
            }
            const fields = schedule.recurring ? {} : { id: schedule.id }
            if (edge === "start") {
                fields.startDateTime = instant.toISOString()
            } else if (edge === "end") {
                fields.endDateTime = instant.toISOString()
            } else {
                const duration = Date.parse(schedule.endDateTime) - Date.parse(schedule.startDateTime)
                fields.startDateTime = instant.toISOString()
                fields.endDateTime = new Date(instant.getTime() + duration).toISOString()
            }
            if (schedule.recurring)
                repository.editOccurrence(schedule.seriesId, schedule.occurrenceDate, "this", fields)
            else
                repository.saveSchedule(fields, true, {})
        })
    }

    CategoryEditor {
        id: categoriesDialog
        parent: view
        anchors.centerIn: parent
        tokens: theme
        repository: view.repository
    }

    AppearanceSettings {
        id: appearanceDialog
        parent: view
        anchors.centerIn: parent
        tokens: theme
        repository: view.repository
        appearance: view.themeMode
        systemColor: view.systemColor
        localDay: view.localDay
        onAppearanceSaved: mode => view.setTheme(mode)
    }

    ScheduleEditor {
        id: scheduleEditor
        objectName: "scheduleEditor"
        parent: view
        anchors.centerIn: parent
        repository: view.repository
        tokens: theme
    }

    PlannerDateDialog {
        id: dateDialog
        objectName: "goToDateDialog"
        parent: view
        tokens: theme
        title: "Go to date"
        today: view.today
        onChosen: day => view.selectedDay = day
    }

    UiMenu {
        id: eventMenu
        parent: view
        tokens: theme
        readonly property var task: view.taskById.get(view.selectedTaskId)
        UiMenuItem {
            objectName: "editCalendarTask"
            tokens: theme
            text: "Edit task…"
            enabled: !!eventMenu.task
            onTriggered: view.editEventTask(false)
        }
        UiMenuItem {
            objectName: "editCalendarSchedule"
            tokens: theme
            text: view.selectedEvent ? "Edit schedule…" : "Schedule…"
            enabled: !!eventMenu.task
            onTriggered: view.openSchedule(view.selectedEvent ? "" : view.selectedTaskId,
                                           view.selectedEvent, view.selectedDay, 540)
        }
        UiMenuItem {
            objectName: "toggleCalendarStatus"
            tokens: theme
            text: (view.selectedEvent?.recurring ? view.selectedEvent.done : eventMenu.task?.status === "Done") ? "Reopen task" : "Mark completed"
            enabled: !!eventMenu.task
            onTriggered: view.selectedEvent?.recurring
                ? view.repository.setOccurrenceDone(view.selectedEvent.seriesId, view.selectedEvent.occurrenceDate, !view.selectedEvent.done)
                : view.repository.editTask(eventMenu.task.id,
                    { status: eventMenu.task.status === "Done" ? "To Do" : "Done" })
        }
        UiMenuItem {
            objectName: "removeCalendarSchedule"
            tokens: theme
            text: "Remove schedule…"
            visible: !!view.selectedEvent
            destructive: true
            enabled: !!eventMenu.task
            onTriggered: removeDialog.open()
        }
        UiMenuItem {
            objectName: "deleteCalendarTask"
            tokens: theme
            text: "Delete task…"
            destructive: true
            enabled: !!eventMenu.task
            onTriggered: view.editEventTask(true)
        }
    }

    Controls.Dialog {
        id: removeDialog
        objectName: "removeScheduleDialog"
        parent: view
        anchors.centerIn: parent
        width: Math.min(290, view.availableWidth)
        title: "Remove this schedule?"
        modal: true
        dim: false
        standardButtons: Controls.Dialog.Ok | Controls.Dialog.Cancel
        background: Rectangle {
            radius: theme.cardRadius
            color: theme.surface
            border.color: theme.border
        }
        header: Label {
            text: removeDialog.title
            leftPadding: theme.md
            topPadding: theme.md
            color: theme.ink
            font.weight: Font.DemiBold
            font.pixelSize: theme.taskSize
        }
        footer: Controls.DialogButtonBox {
            background: Item {}
            alignment: Qt.AlignRight
            delegate: UiButton {
                tokens: theme
                variant: Controls.DialogButtonBox.buttonRole === Controls.DialogButtonBox.AcceptRole ? "danger" : "neutral"
            }
        }
        onOpened: removeScope.currentIndex = 0
        onAccepted: view.selectedEvent.recurring
            ? view.repository.removeOccurrence(view.selectedEvent.seriesId, view.selectedEvent.occurrenceDate,
                                               ["this", "following", "all"][removeScope.currentIndex])
            : view.repository.removeSchedule(view.selectedEvent.id)
        contentItem: ColumnLayout {
            Label {
                Layout.fillWidth: true
                text: "The task and its other schedules will be kept."
                wrapMode: Text.WordWrap
            }
            UiDropdown {
                id: removeScope
                tokens: theme
                Layout.fillWidth: true
                visible: !!view.selectedEvent?.recurring
                model: ["This event", "This and following events", "All events"]
            }
        }
    }

    Controls.Dialog {
        id: taskDialog
        parent: view
        anchors.centerIn: parent
        width: Math.min(460, view.availableWidth)
        height: Math.min(420, view.availableHeight)
        modal: true
        dim: false
        background: Rectangle {
            radius: theme.cardRadius
            color: theme.surface
            border.color: theme.border
        }
        onClosed: view.taskToEdit = null
        contentItem: Loader {
            active: view.taskToEdit !== null
            sourceComponent: TaskEditor {
                id: taskEditor
                tokens: theme
                task: view.taskToEdit
                repository: view.repository
                existing: !view.creatingTask
                confirmOnOpen: view.deleteTaskOnOpen
                hasSchedules: view.repository.schedules.some(schedule => schedule.taskId === task.id)
                onCanceled: taskDialog.close()
                onSaved: fields => {
                    const saved = existing ? view.repository.editTask(task.id, Tasks.changes(task, fields))
                                           : view.repository.createTask(fields)
                    if (saved)
                        taskDialog.close()
                    else
                        errorText = view.repository.error
                }
                onRemoved: taskId => {
                    if (view.repository.deleteTask(taskId))
                        taskDialog.close()
                    else
                        errorText = view.repository.error
                }
            }
        }
    }

    contentItem: ColumnLayout {
        spacing: 5

        SeasonalHeader {
            id: seasonalHeader
            Layout.fillWidth: true
            tokens: theme
            intensity: view.seasonalSettings.intensity
            compact: view.height < 400
            greeting: view.greeting
            animations: view.seasonalSettings.animations
            wide: view.weekMode
            contentItem: RowLayout {
                id: headerRow
                spacing: 8
                Item {
                    id: headerLogo
                    Item {
                        objectName: "windowDragRegion"
                        enabled: !(Controls.Overlay.overlay?.visible ?? false)
                        width: firstHeaderButton.x - headerLogo.x
                        y: -headerLogo.y
                        height: headerRow.height
                    }
                    Layout.preferredWidth: view.activeSeason !== "default" && !seasonalHeader.styled ? 45 : 32
                    Layout.preferredHeight: 32
                    Image {
                        source: "../images/calendar.png"
                        width: 32; height: 32
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }
                    SeasonalDecoration {
                        x: 31; y: 1
                        width: 14; height: 14
                        tokens: theme
                        ornament: true
                        visible: view.activeSeason !== "default" && !seasonalHeader.styled
                        objectName: "calendarSeasonEmblem"
                        animate: view.seasonalSettings.animations && seasonalHeader.festive && !seasonalHeader.compact && !seasonalHeader.styled
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label {
                        Layout.fillWidth: true
                        text: "Weekly Planner"
                        color: seasonalHeader.titleColor
                        elide: Text.ElideRight
                        font.pixelSize: theme.titleSize
                        font.weight: Font.DemiBold
                    }
                }
                UiButton {
                    id: firstHeaderButton
                    objectName: "manageCalendarCategories"
                    glyph: "tag"
                    tooltip: "Manage categories"
                    variant: seasonalHeader.styled ? "neutral" : "ghost"
                    tokens: theme
                    enabled: view.repository.ready
                    onClicked: categoriesDialog.begin(Tasks.defaultCategory(view.repository.categories), true)
                }
                UiButton {
                    id: themeButton
                    objectName: "calendarTheme"
                    glyph: view.dark ? "moon" : "sun"
                    Accessible.name: "Appearance"
                    tokens: theme
                    variant: seasonalHeader.styled ? "neutral" : "ghost"
                    onClicked: appearanceMenu.open()
                    UiMenu {
                        id: appearanceMenu
                        tokens: theme
                        x: themeButton.width - width
                        y: themeButton.height
                        AppearanceOption { text: "Light"; mode: "light" }
                        AppearanceOption { text: "Dark"; mode: "dark" }
                        AppearanceOption { text: "Follow System"; mode: "system" }
                        UiMenuItem {
                            tokens: theme
                            objectName: "calendarAppearanceSettings"
                            text: "Appearance Studio…"
                            onTriggered: appearanceDialog.begin()
                        }
                    }
                }
                UiButton {
                    objectName: "calendarAdd"
                    glyph: "plus"
                    variant: "primary"
                    tokens: theme
                    Accessible.name: "Schedule a task"
                    enabled: view.repository.ready
                    onClicked: view.openSchedule("", null, view.selectedDay, 540)
                }
            }
        }

        RowLayout {
            spacing: view.width < 420 ? 3 : 6
            UiButton {
                objectName: "calendarPrevious"
                glyph: "previous"
                controlHeight: 25
                tokens: theme
                Accessible.name: view.weekMode ? "Previous week" : "Previous day"
                onClicked: view.moveRange(-1)
            }
            UiButton {
                objectName: "calendarNext"
                glyph: "next"
                controlHeight: 25
                tokens: theme
                Accessible.name: view.weekMode ? "Next week" : "Next day"
                onClicked: view.moveRange(1)
            }
            UiButton {
                objectName: "calendarToday"
                text: "Today"
                controlHeight: 25
                tokens: theme
                onClicked: view.jumpToday()
            }
            Controls.ToolButton {
                objectName: "calendarDate"
                Layout.fillWidth: true
                Layout.minimumWidth: 42
                text: view.rangeLabel()
                Accessible.name: "Go to date. " + text
                onClicked: view.chooseDay()
                contentItem: Label {
                    text: view.rangeLabel()
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                    font.weight: Font.DemiBold
                }
                background: Rectangle {
                    radius: 8
                    color: parent.hovered || parent.visualFocus ? theme.hover : "transparent"
                }
            }
            UiButton {
                objectName: "calendarWeek"
                visible: view.width >= 600
                text: "Week"
                checkable: false
                checked: view.weekMode
                controlHeight: 25
                tokens: theme
                onClicked: view.preferWeek = true
            }
            UiButton {
                objectName: "calendarDay"
                visible: view.width >= 600
                text: "Day"
                checkable: false
                checked: !view.weekMode
                controlHeight: 25
                tokens: theme
                onClicked: view.preferWeek = false
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: view.rangeEmpty || !!view.repository.error
            Image {
                visible: !!theme.seasonal.empty && !view.repository.error
                Layout.preferredWidth: 38; Layout.preferredHeight: 23
                source: visible ? "../images/seasons/" + theme.season + "/" + theme.seasonal.empty : ""
                fillMode: Image.PreserveAspectFit
            }
            Label {
            objectName: "calendarStatus"
            visible: text !== ""
            Layout.fillWidth: true
            text: view.repository.error || (view.rangeEmpty
                ? (view.repository.schedules.length === 0 ? "No schedules yet"
                   : view.weekMode ? "Nothing scheduled this week" : "Nothing scheduled this day") : "")
            color: view.repository.error ? theme.danger : theme.secondary
            elide: Text.ElideRight
            }
        }

        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 27
            Item { width: view.gutter; height: 1 }
            Repeater {
                model: view.days
                delegate: Controls.Button {
                    id: dayButton
                    required property string modelData
                    width: view.dayWidth
                    height: 27
                    text: Qt.formatDate(Dates.dayDate(modelData), view.weekMode ? "ddd d" : "dddd, d MMMM")
                    Accessible.name: "Select " + Qt.formatDate(Dates.dayDate(modelData), "dddd, d MMMM yyyy")
                    onClicked: view.selectedDay = modelData
                    onDoubleClicked: view.preferWeek = false
                    contentItem: Label {
                        text: dayButton.text
                        color: dayButton.modelData === view.today ? theme.accent : theme.ink
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    background: Rectangle {
                        radius: 9
                        color: dayButton.hovered || dayButton.visualFocus ? theme.hover
                            : dayButton.modelData === view.selectedDay
                                ? Qt.tint(theme.surface, Qt.alpha(theme.accent, 0.11)) : "transparent"
                    }
                }
            }
        }

        Flickable {
            id: allDay
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(view.height < 430 ? 50 : 76, contentHeight)
            contentHeight: 24 * Math.max(1, ...view.dayModels.map(day => day.allDay.length))
            contentWidth: width
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

            Row {
                Label {
                    width: view.gutter
                    height: 24
                    text: "All day"
                    color: theme.secondary
                    verticalAlignment: Text.AlignVCenter
                }
                Repeater {
                    model: view.dayModels
                    delegate: Column {
                        id: allDayColumn
                        required property var modelData
                        width: view.dayWidth
                        height: Math.max(1, implicitHeight)

                        Repeater {
                            model: allDayColumn.modelData.allDay
                            delegate: EventCard {
                                required property var modelData
                                schedule: modelData
                                dayKey: allDayColumn.modelData.key
                                width: view.dayWidth - 3
                                height: 23
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: view.dragPreview?.allDay ?? false
                x: view.gutter + view.dayWidth * (view.dragPreview?.column ?? 0) + 2
                width: view.dayWidth - 4
                height: 3
                radius: 2
                color: theme.accent
                z: 5
            }
        }

        Flickable {
            id: timeline
            objectName: "calendarTimeline"
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.minimumHeight: 40
            clip: true
            contentWidth: width
            contentHeight: 24 * view.hourHeight
            contentY: 8 * view.hourHeight
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

            Item {
                id: grid
                width: timeline.width
                height: timeline.contentHeight

                Repeater {
                    model: 24
                    delegate: Item {
                        required property int index
                        y: index * view.hourHeight
                        width: grid.width
                        height: view.hourHeight
                        Label {
                            width: view.gutter - 7
                            text: Dates.timeText(parent.index * 60)
                            color: theme.secondary
                            horizontalAlignment: Text.AlignRight
                            font.pixelSize: 10
                        }
                        Rectangle {
                            x: view.gutter
                            width: parent.width - x
                            height: 1
                            color: theme.separator
                        }
                    }
                }

                Repeater {
                    model: view.dayModels
                    delegate: Item {
                        id: dayColumn
                        required property var modelData
                        required property int index
                        width: view.dayWidth
                        height: grid.height
                        x: view.gutter + index * width

                        Rectangle {
                            width: 1
                            height: parent.height
                            color: theme.separator
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: Qt.alpha(theme.accent, 0.045)
                            visible: dayColumn.modelData.key === view.today
                        }

                        MouseArea {
                            id: createArea
                            anchors.fill: parent
                            enabled: view.repository.ready
                            preventStealing: true
                            acceptedButtons: Qt.LeftButton
                            property bool armed: false
                            property bool dragging: false
                            property int anchorMinute: 0
                            property point pressPoint
                            property point lastPointer

                            function clearSelection() {
                                armed = false
                                dragging = false
                                view.creationPreview = null
                            }
                            function updateRange() {
                                const local = dayColumn.mapFromItem(timeline, lastPointer.x, lastPointer.y)
                                view.previewCreation(dayColumn.modelData.key, dayColumn.index, anchorMinute,
                                                     view.creationMinute(local.y))
                            }
                            Keys.onEscapePressed: clearSelection()
                            Connections {
                                target: view
                                function onCreationAborted() { createArea.clearSelection() }
                            }
                            onPressed: mouse => {
                                // Event handlers keep ownership across their whole hit box.
                                for (let i = 0; i < timedEvents.count; ++i) {
                                    const card = timedEvents.itemAt(i)
                                    if (card && card.contains(card.mapFromItem(createArea, mouse.x, mouse.y))) {
                                        mouse.accepted = false
                                        return
                                    }
                                }
                                timeline.cancelFlick()
                                forceActiveFocus()
                                anchorMinute = Math.min(1425, view.creationMinute(mouse.y))
                                pressPoint = mapToItem(timeline, mouse.x, mouse.y)
                                lastPointer = pressPoint
                                armed = true
                            }
                            onPositionChanged: mouse => {
                                if (!armed) return
                                lastPointer = mapToItem(timeline, mouse.x, mouse.y)
                                if (Math.abs(lastPointer.y - pressPoint.y) >= 5) dragging = true
                                if (dragging) updateRange()
                            }
                            onReleased: {
                                const range = dragging ? view.creationPreview : null
                                clearSelection()
                                if (range) Qt.callLater(() => view.openSchedule("", null, range.day, range.first, range.last))
                            }
                            onCanceled: clearSelection()
                            onDoubleClicked: mouse => {
                                const start = Math.min(1425, view.creationMinute(mouse.y))
                                clearSelection()
                                view.openSchedule("", null, dayColumn.modelData.key, start, Math.min(1440, start + 60))
                            }
                            Timer {
                                interval: 16; repeat: true
                                running: createArea.armed && createArea.dragging
                                onTriggered: {
                                    const edge = Math.min(32, timeline.height / 3)
                                    const y = createArea.lastPointer.y
                                    const scroll = y < edge ? -Math.min(20, 2 + (edge - y) / 4)
                                        : y > timeline.height - edge ? Math.min(20, 2 + (y - timeline.height + edge) / 4) : 0
                                    const next = Math.max(0, Math.min(timeline.contentHeight - timeline.height, timeline.contentY + scroll))
                                    if (timeline.contentY !== next) {
                                        timeline.contentY = next
                                        createArea.updateRange()
                                    }
                                }
                            }
                        }

                        Repeater {
                            id: timedEvents
                            model: dayColumn.modelData.timed
                            delegate: EventCard {
                                required property var modelData
                                schedule: modelData.schedule
                                block: modelData
                                dayKey: dayColumn.modelData.key
                                width: Math.max(1, (dayColumn.width - 3) / modelData.columns - 2)
                                x: 2 + modelData.column * ((dayColumn.width - 3) / modelData.columns)
                                y: modelData.from * view.hourHeight / 60
                                height: Math.max(12, (modelData.to - modelData.from) * view.hourHeight / 60 - 1)
                            }
                        }

                        Rectangle {
                            visible: dayColumn.modelData.key === view.today
                            y: Dates.minuteOf(view.now) * view.hourHeight / 60
                            width: parent.width
                            height: 1.5
                            color: theme.accent
                            z: 2
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 5; height: 5; radius: 2.5
                                color: theme.accent
                            }
                        }
                    }
                }
                Rectangle {
                    id: selection
                    visible: !!view.creationPreview
                    x: view.gutter + view.dayWidth * (view.creationPreview?.column ?? 0) + 2
                    y: (view.creationPreview?.first ?? 0) * view.hourHeight / 60
                    width: view.dayWidth - 4
                    height: ((view.creationPreview?.last ?? 0) - (view.creationPreview?.first ?? 0)) * view.hourHeight / 60
                    radius: 5
                    color: Qt.alpha(theme.accent, 0.23)
                    border.color: theme.accent
                    z: 4
                    Rectangle {
                        x: selection.x + implicitWidth + 6 > grid.width ? selection.width - implicitWidth : 0
                        y: Math.max(0, timeline.contentY - selection.y)
                        implicitWidth: selectionText.implicitWidth + 12
                        width: implicitWidth; height: 21; radius: 4
                        color: theme.accentFill
                        Text {
                            id: selectionText
                            anchors.centerIn: parent
                            readonly property int first: view.creationPreview?.first ?? 0
                            readonly property int last: view.creationPreview?.last ?? 0
                            text: Dates.timeText(first) + " \u2013 " + (last === 1440 ? "24:00" : Dates.timeText(last))
                                + " \u00b7 " + (last - first) + " min"
                            color: theme.accentInk; font.pixelSize: 11
                        }
                    }
                }
                Rectangle {
                    visible: view.dragPreview !== null && !view.dragPreview.allDay
                    x: view.gutter + view.dayWidth * (view.dragPreview?.column ?? 0) + 2
                    y: (view.dragPreview?.minute ?? 0) * view.hourHeight / 60
                    width: view.dayWidth - 4
                    height: 7
                    radius: 3
                    color: theme.accent
                    z: 5
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            UiButton {
                objectName: "toggleUnscheduled"
                tokens: theme
                variant: "ghost"
                controlHeight: 25
                text: (view.showUnscheduled ? "▾  " : "▸  ") + "Unscheduled   " + view.unscheduledTasks.length
                onClicked: view.showUnscheduled = !view.showUnscheduled
            }
            Item { Layout.fillWidth: true }
            UiButton {
                objectName: "addUnscheduledTask"
                tokens: theme
                glyph: "plus"
                controlHeight: 25
                variant: "ghost"
                tooltip: "Add unscheduled task"
                Accessible.name: tooltip
                enabled: view.repository.ready
                onClicked: view.editEventTask(false, true)
            }
        }

        Label {
            visible: view.showUnscheduled && view.unscheduledTasks.length === 0
            color: theme.secondary
            text: "No unscheduled tasks"
        }

        ListView {
            id: unscheduled
            objectName: "calendarUnscheduled"
            visible: view.showUnscheduled && count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(view.height * 0.19, contentHeight)
            spacing: 3
            clip: true
            model: view.unscheduledTasks
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

            delegate: Controls.ItemDelegate {
                id: unscheduledItem
                required property var modelData
                width: ListView.view.width - 6
                height: 28
                objectName: "unscheduled/" + modelData.id
                text: modelData.title
                Accessible.name: "Schedule " + text
                onClicked: view.openSchedule(modelData.id, null, view.selectedDay, 540)
                DragHandler {
                    id: unscheduledDrag
                    target: null
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onActiveTranslationChanged: {
                        if (active)
                            view.previewDrop(centroid.scenePosition, 0, false)
                    }
                    onActiveChanged: {
                        if (!active)
                            view.finishDrag(null, unscheduledItem.modelData.id, "")
                    }
                    onCanceled: view.dragPreview = null
                }
                background: Rectangle {
                    radius: 8
                    color: unscheduledItem.hovered || unscheduledItem.visualFocus ? theme.hover : theme.secondarySurface
                }
                readonly property var category: view.categoryById.get(modelData.categoryId)
                contentItem: RowLayout {
                    spacing: 6
                    Rectangle {
                        Layout.preferredWidth: 6
                        Layout.preferredHeight: 6
                        radius: 3
                        color: unscheduledItem.category?.color ?? theme.muted
                    }
                    Label {
                        Layout.fillWidth: true
                        text: unscheduledItem.text
                        font.strikeout: unscheduledItem.modelData.status === "Done"
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }
                    Label {
                        text: unscheduledItem.modelData.priority
                        color: theme.secondary
                        font.pixelSize: theme.captionSize
                    }
                    UiButton {
                        objectName: "unscheduledActions/" + unscheduledItem.modelData.id
                        tokens: theme
                        glyph: "more"
                        variant: "ghost"
                        controlHeight: 24
                        Accessible.name: "Actions for " + unscheduledItem.text
                        onClicked: view.showActions(null, unscheduledItem.modelData.id)
                    }
                }
            }
        }
    }

    component AppearanceOption: UiMenuItem {
        required property string mode
        objectName: "calendarTheme/" + mode
        tokens: theme
        checkable: true
        checked: view.themeMode === mode
        onTriggered: view.setTheme(mode)
    }

    component Label: Text {
        color: theme.ink
        textFormat: Text.PlainText
        font.pixelSize: 12
    }

    component EventDrag: DragHandler {
        id: handler
        required property string edge
        required property Item card
        required property var schedule
        property real offset: 0
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        grabPermissions: PointerHandler.CanTakeOverFromAnything | PointerHandler.ApprovesCancellation
        onActiveChanged: {
            if (active) {
                offset = edge === "" ? viewEventOffset() : 0
                view.previewDrop(centroid.scenePosition, offset, edge === "end")
            } else {
                view.finishDrag(schedule, schedule.taskId, edge)
            }
        }
        onActiveTranslationChanged: {
            if (active)
                view.previewDrop(centroid.scenePosition, offset, edge === "end")
        }
        onCanceled: view.dragPreview = null

        function viewEventOffset() {
            const press = card.mapFromItem(null, centroid.scenePressPosition.x, centroid.scenePressPosition.y)
            return press.y * 60 / view.hourHeight
        }
    }

    component EventCard: Controls.Control {
        id: event

        required property var schedule
        property var block: null
        property string dayKey: ""
        readonly property var task: view.taskById.get(schedule.taskId)
        readonly property bool done: schedule.recurring ? schedule.done : task?.status === "Done"
        readonly property real gripHeight: height >= 25 ? 5 : 3
        readonly property var categoryRecord: view.categoryById.get(task?.categoryId)
        readonly property color category: categoryRecord?.color ?? theme.accent
        readonly property string timeRange: {
            if (schedule.isAllDay)
                return "All day"
            const start = new Date(schedule.startDateTime)
            const end = new Date(schedule.endDateTime)
            return Dates.timeText(Dates.minuteOf(start)) + "–" + Dates.timeText(Dates.minuteOf(end))
        }

        objectName: "event/" + schedule.id
        focusPolicy: Qt.TabFocus
        Accessible.role: Accessible.Button
        Accessible.name: (task?.title ?? "") + ", " + timeRange + ", " + (task?.status ?? "")
        Accessible.onPressAction: view.showActions(event.schedule)
        Keys.onReturnPressed: view.showActions(event.schedule)
        Keys.onSpacePressed: view.showActions(event.schedule)
        hoverEnabled: true
        leftPadding: 7
        rightPadding: 3
        topPadding: 0
        bottomPadding: 0
        clip: true

        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            gesturePolicy: TapHandler.WithinBounds
            onTapped: view.showActions(event.schedule)
        }

        Item {
            anchors.fill: parent
            anchors.topMargin: event.block ? event.gripHeight : 0
            anchors.bottomMargin: event.block ? event.gripHeight : 0
            visible: !!event.block && !event.block.clippedStart
            HoverHandler { cursorShape: Qt.OpenHandCursor }
            EventDrag { card: event; schedule: event.schedule; edge: "" }
        }
        Item {
            anchors.top: parent.top
            width: parent.width
            height: event.gripHeight
            visible: !!event.block && !event.block.clippedStart
            HoverHandler { cursorShape: Qt.SizeVerCursor }
            EventDrag { card: event; schedule: event.schedule; edge: "start" }
        }
        Item {
            anchors.bottom: parent.bottom
            width: parent.width
            height: event.gripHeight
            visible: !!event.block && !event.block.clippedEnd
            HoverHandler { cursorShape: Qt.SizeVerCursor }
            EventDrag { card: event; schedule: event.schedule; edge: "end" }
        }



        Item {
            anchors.fill: parent
            visible: event.schedule.isAllDay && view.weekMode
            HoverHandler { cursorShape: Qt.OpenHandCursor }
            DragHandler {
                id: allDayDrag
                target: null
                enabled: event.schedule.isAllDay && view.weekMode
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                grabPermissions: PointerHandler.CanTakeOverFromAnything | PointerHandler.ApprovesCancellation
                onActiveTranslationChanged: {
                    if (active)
                        view.previewAllDay(centroid.scenePosition)
                }
                onActiveChanged: {
                    if (!active)
                        view.finishDrag(event.schedule, event.schedule.taskId, "", event.dayKey)
                }
                onCanceled: view.dragPreview = null
            }
        }

        Controls.ToolTip.visible: hovered
        Controls.ToolTip.delay: 700
        Controls.ToolTip.text: (task?.title ?? "") + " · " + timeRange + " · " + (categoryRecord?.name ?? "")
            + " · " + (task?.status ?? "") + " · " + (task?.priority ?? "")

        background: EventCardSurface {
            id: eventSurface
            tokens: theme
            category: event.category
            style: view.seasonalSettings.eventCardStyle ?? "solid"
            highlighted: event.hovered || event.visualFocus || (eventMenu.visible && view.selectedEvent?.id === event.schedule.id)
        }
        contentItem: Row {
            spacing: 3
            Image {
                id: eventPoster
                visible: status === Image.Ready
                width: visible ? Math.min(event.width / 3, event.height - 4, view.weekMode ? 36 : 76) : 0
                height: width
                anchors.verticalCenter: parent.verticalCenter
                source: event.height >= 42 && event.width >= 80 ? posterIndicator.source : ""
                sourceSize.width: 128
                sourceSize.height: 128
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Column {
                width: parent.width - (eventPoster.visible ? eventPoster.width + parent.spacing : 0)
                Label {
                    id: posterIndicator
                    readonly property string source: Posters.source(typeof widgetController === "undefined" ? null : widgetController, event.schedule, event.task)
                    width: parent.width
                    text: (source && !eventPoster.visible ? "\u25a7 " : "") + (event.done ? "\u2713 " : "")
                        + (event.schedule.recurring ? "\u21bb " : "") + (event.task?.title ?? "")
                    textFormat: Text.PlainText
                    color: eventSurface.textColor
                    elide: Text.ElideRight
                    font.weight: Font.DemiBold
                    font.strikeout: event.done
                    font.pixelSize: 11
                }
                Label {
                    visible: !!event.block && event.height >= 28
                    width: parent.width
                    text: event.timeRange
                    color: eventSurface.textColor
                    elide: Text.ElideRight
                    font.pixelSize: 10
                }
                Row {
                    visible: !!event.block && event.height >= 43
                    width: parent.width
                    spacing: 3
                    Glyph {
                        width: 11; height: 11
                        name: event.categoryRecord?.icon ?? "tag"
                        tint: eventSurface.textColor
                    }
                    Label {
                        width: parent.width - 14
                        text: event.categoryRecord?.name ?? ""
                        textFormat: Text.PlainText
                        color: eventSurface.textColor
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
