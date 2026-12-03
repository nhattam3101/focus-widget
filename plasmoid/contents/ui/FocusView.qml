pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import org.kde.kirigami as Kirigami
import "Tasks.js" as Tasks
import "Seasons.js" as Seasons
import "CalendarDates.js" as Dates

Controls.Pane {
    id: view

    required property QtObject taskConfig
    required property var repository
    property var localClock: null
    property string instanceId: ""
    readonly property string localDay: localClock?.day || Seasons.calendarDay(currentDate)
    readonly property var seasonalSettings: repository.seasonalPreferences ?? Seasons.preferences
    readonly property string activeSeason: Seasons.effectiveTheme(seasonalSettings, localDay)
    readonly property string greeting: seasonalSettings.greeting && seasonalSettings.intensity !== "minimal"
        ? Seasons.greetingForTheme(activeSeason, localDay) : ""

    // Plasma exposes the keys declared in main.xml dynamically.
    // qmllint disable missing-property
    readonly property string themeMode: Seasons.appearance(taskConfig.themeMode,
        repository.legacyLightApplets?.includes(instanceId) ?? false)
    // qmllint enable missing-property
    readonly property bool ready: repository.ready
    // Recurring tasks show today's occurrence state, so completing one never completes the series.
    readonly property var recurringToday: {
        const map = new Map()
        for (const schedule of repository.schedules) {
            if (schedule.recurrence)
                map.set(schedule.taskId, null)
        }
        if (map.size && localDay) {
            for (const occurrence of repository.occurrences(localDay, localDay)) {
                if (occurrence.recurring && (!map.get(occurrence.taskId) || !occurrence.done))
                    map.set(occurrence.taskId, occurrence)
            }
        }
        return map
    }
    readonly property var tasks: repository.tasks.map(task => {
        if (!recurringToday.has(task.id))
            return task
        const today = recurringToday.get(task.id)
        const open = task.status === "Done" ? "To Do" : task.status
        return Object.assign({}, task, { status: today?.done ? "Done" : open })
    })
    function requestStatus(task, status) {
        const today = recurringToday.get(task.id)
        if (recurringToday.has(task.id) && status !== "In Progress") {
            if (today)
                repository.setOccurrenceDone(today.seriesId, today.occurrenceDate, status === "Done")
            return
        }
        repository.editTask(task.id, { status: status })
    }
    readonly property var bulkTasks: repository.tasks.filter(task => !recurringToday.has(task.id))
    readonly property var schedulesByTask: {
        const grouped = new Map()
        const upcoming = repository.occurrences(localDay || Dates.dayKey(new Date()),
                                                Dates.addDays(localDay || Dates.dayKey(new Date()), 60))
        for (const schedule of repository.schedules) {
            if (!grouped.has(schedule.taskId))
                grouped.set(schedule.taskId, [])
            const next = schedule.recurrence ? upcoming.find(item => item.seriesId === schedule.id) : null
            grouped.get(schedule.taskId).push(next ? Object.assign({}, schedule, next, { id: schedule.id }) : schedule)
        }
        return grouped
    }
    readonly property var progress: Tasks.summary(tasks)
    readonly property bool allCompleted: progress.total > 0 && progress.done === progress.total
    readonly property var filteredTasks: Tasks.visibleTasks(tasks, categoryFilter)
    readonly property var rows: Tasks.listRows(filteredTasks, collapsedGroups)
    Kirigami.Theme.colorSet: Kirigami.Theme.View
    readonly property color systemColor: Kirigami.Theme.backgroundColor
    readonly property bool dark: Seasons.isDark(themeMode, systemColor)
    readonly property bool compact: width < 310 || height < 375
    readonly property url logo: Qt.resolvedUrl("../images/sticky-note.png")

    readonly property var categories: repository.categories
    readonly property var activeCategory: categories.find(category => category.id === categoryFilter)
    onCategoriesChanged: if (categoryFilter && !categories.some(category => category.id === categoryFilter)) categoryFilter = ""
    property string categoryFilter: ""
    property var collapsedGroups: ({})
    property var editingTask: null
    property bool startWithDelete: false
    property bool editingExisting: false
    property date currentDate: new Date()
    property string pendingDeletion: ""
    property var confirmedIds: []
    property var bulkUndo: null

    Theme {
        id: theme
        dark: view.dark
        season: view.activeSeason
    }

    function refreshDate() {
        const now = new Date()
        const midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1)
        currentDate = now
        if (!localClock) {
            midnightTimer.interval = Math.max(1000, midnight.getTime() - now.getTime() + 100)
            midnightTimer.restart()
        }
    }

    Component.onCompleted: {
        refreshDate()
        syncRows()
    }
    onRowsChanged: if (presentation) syncRows()

    ListModel { id: presentation }

    function syncRows() {
        // Keep existing delegates when groups expand, tasks move, or a filter changes.
        for (let index = 0; index < rows.length; index++) {
            const entry = rows[index]
            const key = entry.task ? "task/" + entry.task.id : "group/" + entry.status
            const revision = JSON.stringify(entry)
            let current = index
            while (current < presentation.count && presentation.get(current).rowKey !== key)
                current++
            if (current === presentation.count) {
                presentation.insert(index, { rowKey: key, revision: revision, entry: entry })
            } else {
                if (current !== index)
                    presentation.move(current, index, 1)
                if (presentation.get(index).revision !== revision)
                    presentation.set(index, { revision: revision, entry: entry })
            }
        }
        if (presentation.count > rows.length)
            presentation.remove(rows.length, presentation.count - rows.length)
    }

    Timer {
        id: midnightTimer
        onTriggered: view.refreshDate()
    }
    Timer {
        id: bulkUndoTimer
        interval: 10000
        onTriggered: view.bulkUndo = null
    }
    Connections {
        target: view.localClock
        function onDayChanged() { view.refreshDate() }
    }
    Window.onActiveChanged: {
        if (Window.active) {
            localClock?.refresh()
            refreshDate()
        }
    }

    function newTask(title) {
        return Tasks.create(repository.newId(), title, activeCategory?.id ?? Tasks.defaultCategory(categories))
    }

    function saveTask(task, original) {
        if (!ready || !Tasks.validTask(task))
            return false
        const base = original ?? tasks.find(item => item.id === task.id)
        return base ? repository.editTask(task.id, Tasks.changes(base, task)) : repository.createTask(task)
    }

    function removeTask(id) {
        return repository.deleteTask(id)
    }

    function bulkCount(action) {
        switch (action) {
        case "complete": return bulkTasks.filter(task => task.status !== "Done").length
        case "clear": return bulkTasks.filter(task => task.status === "Done").length
        case "remove": return bulkTasks.length
        }
        return 0
    }

    function confirmBulkDeletion(action) {
        if (!ready || bulkCount(action) === 0)
            return
        pendingDeletion = action
        confirmedIds = bulkTasks.filter(task => action === "remove" || task.status === "Done").map(task => task.id)
        bulkConfirmation.open()
    }

    function applyBulkAction(action) {
        if (!ready)
            return false
        const ids = action === "complete" ? bulkTasks.filter(task => task.status !== "Done").map(task => task.id) : confirmedIds
        const token = repository.bulk(action, ids)
        if (token.count === undefined)
            return false
        if (token.count > 0) {
            bulkUndo = { action: action, count: token.count, token: token,
                         expiresAt: Date.now() + bulkUndoTimer.interval }
            bulkUndoTimer.restart()
        }
        return true
    }

    function undoBulkAction() {
        const undo = bulkUndo
        if (undo && Date.now() < undo.expiresAt && repository.undo(undo.token)) {
            bulkUndoTimer.stop()
            bulkUndo = null
        }
    }

    function toggleGroup(status) {
        const next = Object.assign({}, collapsedGroups)
        next[status] = !next[status]
        collapsedGroups = next
    }

    function showTask(task, deleting) {
        startWithDelete = deleting
        editingExisting = tasks.some(item => item.id === task.id)
        editingTask = repository.tasks.find(item => item.id === task.id) ?? task
    }

    function revealStatus(status) {
        if (collapsedGroups[status])
            toggleGroup(status)
    }

    function quickAdd() {
        const task = newTask(quickTitle.text)
        if (!saveTask(task))
            return
        if (categoryFilter !== "" && categoryFilter !== task.categoryId)
            categoryFilter = ""
        revealStatus(task.status)
        quickTitle.clear()
        taskList.positionViewAtBeginning()
        quickTitle.forceActiveFocus()
    }

    function closeEditor() {
        editingTask = null
        addButton.forceActiveFocus()
    }

    Layout.minimumWidth: 260
    Layout.minimumHeight: 280
    Layout.preferredWidth: 340
    Layout.preferredHeight: 440
    implicitWidth: 340
    implicitHeight: 440
    padding: compact ? theme.md + 2 : theme.lg

    palette.window: theme.surface
    palette.base: theme.surface
    palette.button: theme.secondarySurface
    palette.buttonText: theme.ink
    palette.text: theme.ink
    palette.windowText: theme.ink
    palette.placeholderText: theme.muted
    palette.highlight: theme.accentFill
    palette.highlightedText: theme.accentInk
    palette.mid: theme.border
    palette.toolTipBase: theme.surface
    palette.toolTipText: theme.ink

    background: Item {
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 4
            radius: theme.radius + 2
            color: theme.softShadow
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            anchors.topMargin: 4
            radius: theme.radius
            color: theme.shadow
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            anchors.bottomMargin: 6
            radius: theme.radius
            color: theme.background
            border.color: theme.border
            SeasonalMotif { anchors.fill: parent; anchors.margins: 4; tokens: theme; intensity: view.seasonalSettings.intensity }
        }
    }

    Controls.Label {
        parent: view
        textFormat: Text.PlainText
        z: 5
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: view.availableWidth
        visible: view.repository.error !== "" && view.editingTask === null && view.tasks.length > 0
        text: view.repository.error
        color: theme.danger
        elide: Text.ElideRight
        font.pixelSize: theme.captionSize
        background: Rectangle {
            radius: 5
            color: theme.surface
        }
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
        // qmllint disable missing-property
        onAppearanceSaved: mode => view.taskConfig.themeMode = mode
        // qmllint enable missing-property
    }

    ScheduleEditor {
        id: scheduleEditor
        objectName: "focusScheduleEditor"
        parent: view
        anchors.centerIn: parent
        repository: view.repository
        tokens: theme
    }

    component Label: Text {
        color: theme.ink
        textFormat: Text.PlainText
        font.pixelSize: theme.taskSize
    }

    Controls.Dialog {
        id: bulkConfirmation
        objectName: "bulkConfirmation"
        parent: view
        anchors.centerIn: parent
        width: Math.min(300, view.availableWidth)
        padding: theme.md
        modal: true
        dim: false
        focus: true
        closePolicy: Controls.Popup.CloseOnEscape
        onOpened: cancelBulkDelete.forceActiveFocus()

        background: Rectangle {
            radius: theme.cardRadius
            color: theme.surface
            border.color: theme.border
        }

        contentItem: ColumnLayout {
            spacing: theme.sm

            Label {
                Layout.fillWidth: true
                text: view.pendingDeletion === "clear" ? "Clear Completed?" : "Remove All Tasks?"
                font.weight: Font.DemiBold
            }
            Label {
                objectName: "bulkConfirmationMessage"
                Layout.fillWidth: true
                readonly property int count: view.confirmedIds.length
                text: (view.pendingDeletion === "clear"
                       ? "Delete " + count + (count === 1 ? " completed task" : " completed tasks")
                       : "Delete " + count + (count === 1 ? " task" : " tasks"))
                      + " across all categories, regardless of the current filter?"
                      + " Any linked calendar schedules will also be deleted."
                color: theme.secondary
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: theme.sm

                UiButton {
                    id: cancelBulkDelete
                    objectName: "cancelBulkDelete"
                    tokens: theme
                    text: "Cancel"
                    onClicked: bulkConfirmation.reject()
                }
                UiButton {
                    objectName: "confirmBulkDelete"
                    tokens: theme
                    text: "Delete"
                    variant: "danger"
                    enabled: view.ready && view.confirmedIds.length > 0
                    onClicked: {
                        if (view.applyBulkAction(view.pendingDeletion))
                            bulkConfirmation.close()
                    }
                }
            }
        }
    }

    contentItem: ColumnLayout {
        spacing: view.compact ? theme.sm : theme.md

        SeasonalHeader {
            id: seasonalHeader
            Layout.fillWidth: true
            tokens: theme
            intensity: view.seasonalSettings.intensity
            compact: view.compact
            greeting: view.greeting
            animations: view.seasonalSettings.animations
            contentItem: RowLayout {
                id: headerRow
                spacing: view.compact && view.activeSeason !== "default" ? theme.xs : theme.sm
                Item {
                    id: headerLogo
                    Item {
                        objectName: "windowDragRegion"
                        enabled: !(Controls.Overlay.overlay?.visible ?? false)
                        width: themeButton.x - headerLogo.x
                        y: -headerLogo.y
                        height: headerRow.height
                    }
                    Layout.preferredWidth: view.activeSeason !== "default" && !seasonalHeader.styled ? 45 : 32
                    Layout.preferredHeight: 32
                    Image {
                        source: view.logo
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
                        objectName: "focusSeasonEmblem"
                        animate: view.seasonalSettings.animations && seasonalHeader.festive && !seasonalHeader.compact && !seasonalHeader.styled
                    }
                }
                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: "Focus Tasks"
                        color: seasonalHeader.titleColor
                        font.pixelSize: view.compact && view.activeSeason !== "default" ? 17 : theme.titleSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.fillWidth: true
                        text: Qt.formatDate(view.currentDate, "ddd, MMM d")
                        color: seasonalHeader.detailColor
                        Accessible.name: text
                        objectName: "focusSeasonGreeting"
                        font.pixelSize: theme.captionSize
                        elide: Text.ElideRight
                    }
                }
                UiButton {
                    id: themeButton
                    objectName: "themeButton"
                    tokens: theme
                    glyph: view.dark ? "moon" : "sun"
                    Accessible.name: "Appearance"
                    onClicked: themeMenu.open()
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.delay: 600
                    Controls.ToolTip.text: "Appearance"
                    UiMenu {
                        id: themeMenu
                        tokens: theme
                        x: themeButton.width - width
                        y: themeButton.height + tokens.xs
                        implicitWidth: 174
                        UiMenuItem {
                            objectName: "focusAppearanceSettings"
                            tokens: theme
                            text: "Appearance Studio…"
                            onTriggered: appearanceDialog.begin()
                        }
                        Controls.ButtonGroup { id: themeGroup }
                        Instantiator {
                            model: ["Light", "Dark", "Follow System"]
                            onObjectAdded: (index, item) => themeMenu.insertItem(index, item)
                            onObjectRemoved: (index, item) => themeMenu.removeItem(item)
                            delegate: UiMenuItem {
                                required property string modelData
                                required property int index
                                tokens: theme
                                text: modelData
                                objectName: Tasks.themes[index] + "Theme"
                                checkable: true
                                Controls.ButtonGroup.group: themeGroup
                                checked: view.themeMode === Tasks.themes[index]
                                onTriggered: view.taskConfig.themeMode = Tasks.themes[index]
                            }
                        }
                    }
                }
                UiButton {
                    id: bulkButton
                    objectName: "bulkButton"
                    tokens: theme
                    glyph: "more"
                    Accessible.name: "Bulk actions"
                    enabled: view.ready && !view.editingTask
                    onClicked: bulkMenu.open()
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.delay: 600
                    Controls.ToolTip.text: "Bulk actions"

                    UiMenu {
                        id: bulkMenu
                        tokens: theme
                        implicitWidth: 174
                        x: bulkButton.width - width
                        y: bulkButton.height + tokens.xs

                        UiMenuItem {
                            tokens: theme
                            text: "Manage categories…"
                            enabled: view.ready
                            onTriggered: categoriesDialog.begin(view.activeCategory?.id ?? Tasks.defaultCategory(view.categories), true)
                        }
                        UiMenuItem {
                            objectName: "completeAll"
                            tokens: theme
                            text: "Complete All"
                            enabled: view.bulkCount("complete") > 0
                            onTriggered: view.applyBulkAction("complete")
                        }
                        UiMenuItem {
                            objectName: "clearCompleted"
                            tokens: theme
                            text: "Clear Completed"
                            enabled: view.bulkCount("clear") > 0
                            onTriggered: view.confirmBulkDeletion("clear")
                        }
                        UiMenuItem {
                            objectName: "removeAllTasks"
                            tokens: theme
                            text: "Remove All Tasks"
                            destructive: true
                            enabled: view.bulkCount("remove") > 0
                            onTriggered: view.confirmBulkDeletion("remove")
                        }
                    }
                }
                UiButton {
                    id: addButton
                    objectName: "addButton"
                    tokens: theme
                    glyph: "plus"
                    variant: "primary"
                    Accessible.name: "Add task with details"
                    enabled: view.ready && !view.editingTask
                    onClicked: view.showTask(view.newTask(""), false)
                }
            }
        }

        StackLayout {
            currentIndex: view.editingTask ? 1 : 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                spacing: view.compact ? theme.xs + 2 : theme.sm

                Rectangle {
                    Layout.fillWidth: true
                    visible: view.tasks.length > 0 || (!view.compact && view.ready)
                    implicitHeight: view.compact ? 58 : overview.implicitHeight + 20
                    radius: theme.cardRadius
                    color: theme.surface
                    border.color: theme.separator

                    RowLayout {
                        id: overview
                        anchors.fill: parent
                        anchors.leftMargin: theme.md
                        anchors.rightMargin: theme.md
                        spacing: theme.sm
                        Label {
                            visible: view.compact
                            text: view.progress.percent + "%"
                            font.pixelSize: 28
                            font.weight: Font.Bold
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: view.compact ? 3 : 0
                            Label {
                                Layout.fillWidth: true
                                text: view.compact ? "Progress" : "Overall progress"
                                color: theme.secondary
                                font.pixelSize: theme.captionSize
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Label {
                                visible: !view.compact
                                text: view.progress.percent + "%"
                                font.pixelSize: 32
                                font.weight: Font.Bold
                            }
                            Label {
                                Layout.fillWidth: true
                                text: view.compact && view.allCompleted ? "All done"
                                      : view.progress.done + " of " + view.progress.total
                                        + (view.compact ? " done" : " completed")
                                color: theme.secondary
                                font.pixelSize: theme.captionSize
                                elide: Text.ElideRight
                            }
                        }
                        ProgressRing {
                            objectName: "progressRing"
                            tokens: theme
                            Layout.preferredWidth: view.compact ? 48 : 54
                            Layout.preferredHeight: Layout.preferredWidth
                            fraction: view.progress.total ? view.progress.done / view.progress.total : 0
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: view.tasks.length > 0
                    spacing: theme.xs

                    ListView {
                        id: filters
                        objectName: "categoryFilters"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredHeight: 30
                        orientation: ListView.Horizontal
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true
                        spacing: theme.xs
                        model: [{ id: "", name: "All" }].concat(Array.from(view.categories))
                        Controls.ScrollBar.horizontal: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
                        WheelHandler {
                            orientation: Qt.Vertical
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                filters.contentX = Math.max(0, Math.min(filters.contentWidth - filters.width,
                                    filters.contentX - (event.pixelDelta.y || event.angleDelta.y / 2)))
                                event.accepted = true
                            }
                        }
                        delegate: UiButton {
                            id: filterButton
                            required property var modelData
                            required property int index
                            tokens: theme
                            text: modelData.name
                            tooltip: modelData.name
                            leadingGlyph: modelData.icon ?? ""
                            decorativeAccent: modelData.color ?? ""
                            objectName: text + "Filter"
                            controlHeight: 26
                            checked: view.categoryFilter === modelData.id
                            onActiveFocusChanged: {
                                if (activeFocus)
                                    filters.positionViewAtIndex(index, ListView.Contain)
                            }
                            onClicked: {
                                view.categoryFilter = modelData.id
                                taskList.positionViewAtBeginning()
                            }
                        }
                    }
                    UiButton {
                        tokens: theme
                        glyph: "tag"
                        tooltip: "Manage categories"
                        objectName: "manageFocusCategories"
                        controlHeight: 27
                        enabled: view.ready
                        onClicked: categoriesDialog.begin(view.activeCategory?.id ?? Tasks.defaultCategory(view.categories), true)
                    }
                }

                ListView {
                    id: taskList
                    objectName: "taskList"
                    visible: view.filteredTasks.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 36
                    clip: true
                    spacing: 1
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationEnabled: false
                    model: presentation

                    Controls.ScrollBar.vertical: Controls.ScrollBar {
                        id: listBar
                        width: 5
                        padding: 1
                        contentItem: Rectangle {
                            radius: width / 2
                            color: theme.muted
                            opacity: listBar.active ? 0.72 : 0
                            Behavior on opacity { NumberAnimation { duration: theme.animationMs } }
                        }
                    }

                    header: Label {
                        visible: !view.compact && view.allCompleted
                        height: !view.compact && view.allCompleted ? 22 : 0
                        leftPadding: theme.xs
                        text: "All tasks complete"
                        color: theme.success
                        font.pixelSize: theme.captionSize
                        font.weight: Font.DemiBold
                    }

                    delegate: Loader {
                        id: listRow
                        required property var entry
                        width: taskList.width - 6
                        sourceComponent: entry.task ? taskComponent : groupComponent

                        Component {
                            id: taskComponent
                            TaskRow {
                                tokens: theme
                                task: listRow.entry.task
                                category: view.categories.find(item => item.id === task.categoryId)
                                showSeparator: listRow.entry.showSeparator
                                compact: view.compact
                                scheduleAvailable: view.ready
                                scheduleCount: (view.schedulesByTask.get(task.id) ?? []).length
                                scheduleInfo: Dates.scheduleInfo(view.schedulesByTask.get(task.id) ?? [], view.currentDate)
                                onScheduleRequested: scheduleEditor.begin(task.id, null, Dates.dayKey(new Date()), 540)
                                onEditRequested: view.showTask(task, false)
                                onDeleteRequested: view.showTask(task, true)
                                onStatusRequested: status => view.requestStatus(task, status)
                            }
                        }
                        Component {
                            id: groupComponent
                            GroupHeader {
                                tokens: theme
                                status: listRow.entry.status
                                taskCount: listRow.entry.count
                                compact: view.compact
                                collapsed: !!view.collapsedGroups[status]
                                onClicked: view.toggleGroup(status)
                                onClearRequested: view.confirmBulkDeletion("clear")
                            }
                        }
                    }
                }

                Item {
                    visible: view.filteredTasks.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width
                        spacing: theme.xs

                        Image {
                            visible: view.ready && view.tasks.length === 0
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: view.compact ? 38 : 48
                            Layout.preferredHeight: Layout.preferredWidth
                            source: theme.seasonal.empty ? "../images/seasons/" + theme.season + "/" + theme.seasonal.empty : view.logo
                            mipmap: true
                            fillMode: Image.PreserveAspectFit
                        }
                        Label {
                            objectName: "emptyTitle"
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: !view.ready ? (view.repository.error || "Could not read saved tasks")
                                  : view.tasks.length === 0 ? "All clear" : "No " + (view.activeCategory?.name ?? "").toLowerCase() + " tasks"
                            font.weight: Font.DemiBold
                            font.pixelSize: 16
                        }
                        Label {
                            visible: view.ready
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: view.tasks.length === 0 ? "Add a task to get started." : "Choose another category or add a task."
                            color: theme.secondary
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                        UiButton {
                            visible: view.ready && view.tasks.length === 0
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: theme.xs
                            tokens: theme
                            text: "+ Add your first task"
                            onClicked: view.showTask(view.newTask(""), false)
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: view.bulkUndo !== null
                    implicitHeight: 32
                    radius: theme.inputRadius
                    color: theme.surface
                    border.color: theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: theme.sm
                        anchors.rightMargin: theme.xs
                        spacing: theme.xs

                        Label {
                            objectName: "bulkNotice"
                            Layout.fillWidth: true
                            readonly property int count: view.bulkUndo?.count ?? 0
                            text: count + (count === 1 ? " task " : " tasks ")
                                  + (view.bulkUndo?.action === "complete" ? "completed" : "deleted")
                            elide: Text.ElideRight
                            font.pixelSize: 12
                        }
                        UiButton {
                            objectName: "undoBulkAction"
                            tokens: theme
                            text: "Undo"
                            controlHeight: 24
                            onClicked: view.undoBulkAction()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: height / 2
                    border.color: quickTitle.activeFocus || quickSubmit.visualFocus ? theme.accent : theme.border
                    color: quickTitle.activeFocus ? theme.surface
                           : quickHover.hovered ? theme.hover : theme.secondarySurface
                    Behavior on color { ColorAnimation { duration: theme.animationMs } }
                    HoverHandler { id: quickHover }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: theme.md
                        anchors.rightMargin: theme.xs
                        spacing: theme.xs
                        Glyph {
                            name: "plus"
                            tint: theme.secondary
                        }
                        Controls.TextField {
                            id: quickTitle
                            objectName: "quickTitle"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            enabled: view.ready
                            placeholderText: "Quick add task…"
                            Accessible.name: "Quick add task"
                            maximumLength: Tasks.titleLimit
                            selectByMouse: true
                            padding: theme.xs
                            font.pixelSize: 13
                            background: Item {}
                            onAccepted: view.quickAdd()
                        }
                        UiButton {
                            id: quickSubmit
                            tokens: theme
                            glyph: "return"
                            variant: "ghost"
                            controlHeight: 26
                            Accessible.name: "Submit quick task"
                            enabled: quickTitle.enabled && quickTitle.text.trim() !== ""
                            onClicked: view.quickAdd()
                        }
                    }
                }
            }

            Loader {
                active: view.editingTask !== null
                sourceComponent: TaskEditor {
                    id: taskEditor
                    task: view.editingTask
                    repository: view.repository
                    tokens: theme
                    existing: view.editingExisting
                    hasSchedules: view.schedulesByTask.has(task.id)
                    confirmOnOpen: view.startWithDelete
                    onCanceled: view.closeEditor()
                    onSaved: task => {
                        if (view.saveTask(task, view.editingExisting ? view.editingTask : null)) {
                            if (view.categoryFilter && view.categoryFilter !== task.categoryId)
                                view.categoryFilter = ""
                            view.revealStatus(task.status)
                            view.closeEditor()
                        } else {
                            taskEditor.errorText = view.repository.error
                        }
                    }
                    onRemoved: taskId => {
                        if (view.removeTask(taskId))
                            view.closeEditor()
                        else
                            taskEditor.errorText = view.repository.error
                    }
                }
            }
        }
    }
}
