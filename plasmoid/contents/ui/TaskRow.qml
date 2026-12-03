import QtQuick
import QtQuick.Layouts
import "Posters.js" as Posters
import QtQuick.Controls.Basic as Controls

Item {
    id: row
    required property Theme tokens
    required property var task
    property var category: null
    property bool showSeparator: false
    property bool compact: false
    readonly property bool done: task.status === "Done"
    property bool scheduleAvailable: false
    property int scheduleCount: 0
    property string scheduleInfo: ""
    signal scheduleRequested()
    signal editRequested()
    signal deleteRequested()
    signal statusRequested(string status)

    implicitHeight: rowLayout.implicitHeight + tokens.xs
    objectName: "taskRow"

    Rectangle {
        anchors.fill: parent
        anchors.bottomMargin: row.tokens.xs
        radius: row.tokens.inputRadius
        color: rowMouse.hovered || detail.visualFocus ? row.tokens.secondarySurface : "transparent"
        border.color: detail.visualFocus ? row.tokens.accent : "transparent"
        Behavior on color { ColorAnimation { duration: row.tokens.animationMs } }
    }

    HoverHandler { id: rowMouse }

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.bottomMargin: row.tokens.xs
        spacing: row.tokens.xs

        CircularCheckBox {
            objectName: "toggleDone"
            tokens: row.tokens
            taskStatus: row.task.status
            Accessible.name: (checked ? "Reopen " : "Complete ") + row.task.title
            onClicked: row.statusRequested(checked ? "Done" : "To Do")
        }

        Controls.ItemDelegate {
            id: detail
            objectName: "taskDetail"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: implicitContentHeight + verticalPadding * 2
            verticalPadding: row.tokens.xs
            horizontalPadding: 0
            Accessible.name: "Edit " + row.task.title
            onClicked: row.editRequested()
            Controls.ToolTip.visible: hovered && taskTitle.truncated
            Controls.ToolTip.delay: 650
            Controls.ToolTip.text: row.task.title
            background: Item {}

            contentItem: ColumnLayout {
                spacing: 2
                Text {
                    id: taskTitle
                    Layout.fillWidth: true
                    color: row.done ? row.tokens.secondary : row.tokens.ink
                    font.pixelSize: row.tokens.taskSize
                    font.weight: Font.Medium
                    font.strikeout: row.done
                    text: row.task.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    maximumLineCount: row.compact ? 1 : 2
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Rectangle {
                        Layout.preferredWidth: 5
                        Layout.preferredHeight: 5
                        radius: 3
                        color: row.category?.color ?? row.tokens.muted
                    }
                    Text {
                        Layout.fillWidth: true
                        color: row.tokens.secondary
                        font.pixelSize: row.tokens.captionSize
                        text: (row.category?.name ?? "") + (row.task.dueDate ? " · " + row.task.dueDate : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                    }
                }
                Text {
                    visible: row.scheduleInfo !== ""
                    Layout.fillWidth: true
                    color: row.tokens.secondary
                    font.pixelSize: row.tokens.captionSize
                    text: row.scheduleInfo
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            implicitWidth: priorityLabel.implicitWidth + row.tokens.md
            implicitHeight: 20
            radius: height / 2
            color: row.task.priority === "High" ? row.tokens.highPill
                   : row.task.priority === "Medium" ? row.tokens.mediumPill : row.tokens.lowPill

            Text {
                id: priorityLabel
                anchors.centerIn: parent
                text: row.task.priority
                textFormat: Text.PlainText
                color: text === "High" ? row.tokens.danger
                       : text === "Medium" ? row.tokens.warning : row.tokens.success
                font.pixelSize: row.tokens.captionSize
                font.weight: Font.Medium
            }
        }

        Image {
            Layout.preferredWidth: visible ? 32 : 0
            Layout.preferredHeight: visible ? 32 : 0
            visible: status === Image.Ready
            source: Posters.source(typeof widgetController === "undefined" ? null : widgetController, null, row.task)
            sourceSize.width: 64
            sourceSize.height: 64
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }

        UiButton {
            id: more
            objectName: "taskMenuButton"
            glyph: "more"
            variant: "ghost"
            tokens: row.tokens
            Accessible.name: "Actions for " + row.task.title
            onClicked: taskMenu.open()
            UiMenu {
                id: taskMenu
                tokens: row.tokens
                x: more.width - width
                y: more.height + tokens.xs

                UiMenuItem {
                    objectName: "editFromMenu"
                    tokens: row.tokens
                    text: "Edit task"
                    onTriggered: row.editRequested()
                }
                UiMenuItem {
                    tokens: row.tokens
                    visible: row.task.status !== "In Progress"
                    height: visible ? implicitHeight : 0
                    text: "Mark in progress"
                    onTriggered: row.statusRequested("In Progress")
                }
                UiMenuItem {
                    tokens: row.tokens
                    text: row.done ? "Reopen task" : "Mark done"
                    onTriggered: row.statusRequested(row.done ? "To Do" : "Done")
                }
                UiMenuItem {
                    objectName: "scheduleFromMenu"
                    visible: row.scheduleAvailable
                    height: visible ? implicitHeight : 0
                    tokens: row.tokens
                    text: row.scheduleCount ? "Manage schedules…" : "Schedule…"
                    onTriggered: row.scheduleRequested()
                }
                UiMenuItem {
                    objectName: "deleteFromMenu"
                    tokens: row.tokens
                    destructive: true
                    text: "Delete task…"
                    onTriggered: row.deleteRequested()
                }
            }
        }
    }

    Rectangle {
        visible: row.showSeparator
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: row.tokens.xs
        height: 1
        color: row.tokens.separator
    }
}
