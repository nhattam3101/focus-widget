pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import org.kde.kirigami as Kirigami
import "Tasks.js" as Tasks

Controls.Pane {
    id: view

    required property QtObject taskConfig
    // Plasma exposes the keys declared in main.xml dynamically.
    // qmllint disable missing-property
    readonly property var decoded: Tasks.read(taskConfig.tasksJson)
    readonly property string themeMode: Tasks.themes.includes(taskConfig.themeMode)
                                        ? taskConfig.themeMode : "light"
    // qmllint enable missing-property
    readonly property var tasks: decoded ?? []
    readonly property var progress: Tasks.summary(tasks)
    readonly property bool allCompleted: progress.total > 0 && progress.done === progress.total
    readonly property var filteredTasks: Tasks.visibleTasks(tasks, categoryFilter)
    readonly property var rows: Tasks.listRows(filteredTasks, collapsedGroups)
    Kirigami.Theme.colorSet: Kirigami.Theme.View
    readonly property color systemColor: Kirigami.Theme.backgroundColor
    readonly property bool dark: themeMode === "dark"
                                 || (themeMode === "system"
                                     && (0.2126 * systemColor.r + 0.7152 * systemColor.g
                                         + 0.0722 * systemColor.b) < 0.5)
    readonly property bool compact: width < 310 || height < 375

    property string categoryFilter: ""
    property var collapsedGroups: ({})
    property var editingTask: null
    property bool startWithDelete: false
    property date currentDate: new Date()

    Theme {
        id: theme
        dark: view.dark
    }

    function refreshDate() {
        const now = new Date()
        const midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1)
        currentDate = now
        midnightTimer.interval = Math.max(1000, midnight.getTime() - now.getTime() + 100)
        midnightTimer.restart()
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
    Window.onActiveChanged: {
        if (Window.active)
            refreshDate()
    }

    function newTask(title) {
        let id
        do {
            id = Date.now().toString(36) + "-" + Math.random().toString(36).slice(2)
        } while (tasks.some(task => task.id === id))
        return Tasks.create(id, title)
    }

    function saveTask(task) {
        if (!decoded || !Tasks.validTask(task))
            return false
        taskConfig.tasksJson = JSON.stringify(Tasks.upsert(tasks, task))
        return true
    }

    function removeTask(id) {
        if (decoded)
            taskConfig.tasksJson = JSON.stringify(tasks.filter(task => task.id !== id))
    }

    function toggleGroup(status) {
        const next = Object.assign({}, collapsedGroups)
        next[status] = !next[status]
        collapsedGroups = next
    }

    function showTask(task, deleting) {
        startWithDelete = deleting
        editingTask = task
    }

    function revealStatus(status) {
        if (collapsedGroups[status])
            toggleGroup(status)
    }

    function quickAdd() {
        const task = newTask(quickTitle.text)
        if (!saveTask(task))
            return
        if (categoryFilter !== "" && categoryFilter !== task.category)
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
        }
    }

    component Label: Text {
        color: theme.ink
        textFormat: Text.PlainText
        font.pixelSize: theme.taskSize
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: view.compact ? theme.sm : theme.md

        RowLayout {
            spacing: theme.sm
            Image {
                source: theme.logo
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
            ColumnLayout {
                spacing: 1
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: "Focus Tasks"
                    font.pixelSize: theme.titleSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    text: Qt.formatDate(view.currentDate, "ddd, MMM d")
                    color: theme.secondary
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
                id: addButton
                objectName: "addButton"
                tokens: theme
                glyph: "plus"
                variant: "primary"
                Accessible.name: "Add task with details"
                enabled: view.decoded !== null && !view.editingTask
                onClicked: view.showTask(view.newTask(""), false)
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
                    visible: view.tasks.length > 0 || (!view.compact && view.decoded !== null)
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
                    Repeater {
                        model: ["", ...Tasks.categories]
                        UiButton {
                            required property string modelData
                            tokens: theme
                            text: modelData || "All"
                            objectName: text + "Filter"
                            Layout.fillWidth: true
                            Layout.minimumWidth: implicitWidth
                            controlHeight: 26
                            checked: view.categoryFilter === modelData
                            onClicked: {
                                view.categoryFilter = modelData
                                taskList.positionViewAtBeginning()
                            }
                        }
                    }
                }

                ListView {
                    id: taskList
                    objectName: "taskList"
                    visible: view.filteredTasks.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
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
                                showSeparator: listRow.entry.showSeparator
                                compact: view.compact
                                onEditRequested: view.showTask(task, false)
                                onDeleteRequested: view.showTask(task, true)
                                onStatusRequested: status => view.saveTask(Object.assign({}, task, { status: status }))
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
                            visible: view.decoded !== null && view.tasks.length === 0
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: view.compact ? 38 : 48
                            Layout.preferredHeight: Layout.preferredWidth
                            source: theme.logo
                            mipmap: true
                            fillMode: Image.PreserveAspectFit
                        }
                        Label {
                            objectName: "emptyTitle"
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: !view.decoded ? "Could not read saved tasks"
                                  : view.tasks.length === 0 ? "All clear" : "No " + view.categoryFilter.toLowerCase() + " tasks"
                            font.weight: Font.DemiBold
                            font.pixelSize: 16
                        }
                        Label {
                            visible: view.decoded !== null
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: view.tasks.length === 0 ? "Add a task to get started." : "Choose another category or add a task."
                            color: theme.secondary
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                        UiButton {
                            visible: view.decoded !== null && view.tasks.length === 0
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
                            enabled: view.decoded !== null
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
                    task: view.editingTask
                    tokens: theme
                    existing: task !== null && view.tasks.some(item => item.id === task.id)
                    confirmOnOpen: view.startWithDelete
                    onCanceled: view.closeEditor()
                    onSaved: task => {
                        if (view.saveTask(task)) {
                            if (view.categoryFilter && view.categoryFilter !== task.category)
                                view.categoryFilter = ""
                            view.revealStatus(task.status)
                            view.closeEditor()
                        }
                    }
                    onRemoved: taskId => {
                        view.removeTask(taskId)
                        view.closeEditor()
                    }
                }
            }
        }
    }
}
