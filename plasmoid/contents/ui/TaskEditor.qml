pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "Tasks.js" as Tasks
import "Posters.js" as Posters

ColumnLayout {
    id: editor

    required property var task
    required property var repository
    required property bool existing
    required property bool confirmOnOpen
    required property Theme tokens
    property bool hasSchedules: false
    property bool confirmingDelete: confirmOnOpen
    property string errorText: ""
    readonly property var posterStore: typeof widgetController === "undefined" ? null : widgetController
    property var posterChanges: ({})

    signal saved(var task)
    signal removed(string taskId)
    signal canceled()

    spacing: tokens.sm

    Keys.onEscapePressed: editor.cancel()

    function cancel() {
        if (confirmingDelete && !confirmOnOpen) {
            confirmingDelete = false
            deleteAction.forceActiveFocus()
        } else {
            canceled()
        }
    }

    function keepVisible(field) {
        if (!field.activeFocus)
            return
        const cursor = field === description && field.height > fields.height ? description.cursorRectangle : null
        const top = field.mapToItem(form, 0, cursor ? cursor.y : 0).y
        const bottom = top + (cursor ? cursor.height : field.height)
        if (top < fields.contentY)
            fields.contentY = top
        else if (bottom > fields.contentY + fields.height)
            fields.contentY = Math.max(0, bottom - fields.height)
    }

    function submit() {
        if (confirmingDelete || title.text.trim() === "")
            return

        const dueDate = due.text.trim()
        if (!Tasks.validDate(dueDate)) {
            errorText = "Enter a real date in YYYY-MM-DD format."
            due.forceActiveFocus()
            return
        }
        if (description.length > Tasks.descriptionLimit) {
            errorText = "Description can have up to " + Tasks.descriptionLimit + " characters."
            description.forceActiveFocus()
            return
        }
        const changes = { title: title.text.trim(), status: status.currentText,
                          categoryId: category.selectedId, priority: priority.currentText, dueDate: dueDate }
        if (description.text !== "" || task.description !== undefined)
            changes.description = description.text.trim()
        saved(Object.assign({}, task, changes, posterChanges))
    }

    Component.onCompleted: Qt.callLater(function () {
        if (editor.confirmingDelete) {
            cancelAction.forceActiveFocus()
        } else {
            title.forceActiveFocus()
            title.selectAll()
        }
    })

    Component {
        id: categoryDialogComponent
        CategoryEditor {
            parent: Controls.Overlay.overlay
            anchors.centerIn: parent
            tokens: editor.tokens
            repository: editor.repository
            Component.onCompleted: begin("", false)
            onCategorySaved: id => category.selectedId = id
            onClosed: destroy()
        }
    }

    function createCategory() {
        categoryDialogComponent.createObject(editor)
    }

    component Caption: Text {
        color: editor.tokens.secondary
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    component Field: Controls.TextField {
        id: field
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: 34
        leftPadding: editor.tokens.md
        rightPadding: editor.tokens.md
        topPadding: editor.tokens.xs
        bottomPadding: editor.tokens.xs
        color: editor.tokens.ink
        placeholderTextColor: editor.tokens.muted
        selectionColor: editor.tokens.accentFill
        selectedTextColor: editor.tokens.accentInk
        selectByMouse: true
        hoverEnabled: true
        font.pixelSize: 13
        onActiveFocusChanged: editor.keepVisible(field)
        background: Rectangle {
            radius: editor.tokens.inputRadius
            color: field.hovered && !field.activeFocus ? editor.tokens.secondarySurface : editor.tokens.surface
            border.color: field.activeFocus ? editor.tokens.accent : editor.tokens.border
        }
    }

    component Selector: Controls.ComboBox {
        id: selector
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: 34
        leftPadding: editor.tokens.sm
        rightPadding: 24
        hoverEnabled: true
        font.pixelSize: 12
        onActiveFocusChanged: editor.keepVisible(selector)

        indicator: Glyph {
            x: selector.width - width - editor.tokens.sm
            y: (selector.height - height) / 2
            name: "chevron"
            tint: editor.tokens.secondary
        }
        contentItem: Text {
            text: selector.displayText
            textFormat: Text.PlainText
            font: selector.font
            color: editor.tokens.ink
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: editor.tokens.inputRadius
            color: selector.down || selector.hovered ? editor.tokens.secondarySurface : editor.tokens.surface
            border.color: selector.visualFocus || selector.down ? editor.tokens.accent : editor.tokens.border
        }

        delegate: Controls.ItemDelegate {
            id: choice
            required property string modelData
            required property int index
            width: ListView.view.width
            implicitHeight: 30
            horizontalPadding: editor.tokens.xs
            highlighted: selector.highlightedIndex === index
            hoverEnabled: true
            text: modelData
            contentItem: Text {
                text: choice.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                color: editor.tokens.ink
                font.pixelSize: 12
                font.weight: selector.currentIndex === choice.index ? Font.DemiBold : Font.Normal
            }
            background: Rectangle {
                radius: editor.tokens.sm
                color: choice.highlighted || choice.hovered ? editor.tokens.secondarySurface : "transparent"
            }
        }
        popup: Controls.Popup {
            y: selector.height + editor.tokens.xs
            width: Math.max(selector.width, 112)
            padding: editor.tokens.xs
            margins: editor.tokens.sm
            contentItem: ListView {
                implicitHeight: contentHeight
                clip: true
                model: selector.delegateModel
                currentIndex: selector.highlightedIndex
                highlightMoveDuration: 0
            }
            background: Rectangle {
                radius: editor.tokens.inputRadius
                color: editor.tokens.surface
                border.color: editor.tokens.border
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: editor.confirmingDelete ? "Delete task" : editor.existing ? "Edit task" : "New task"
        color: editor.tokens.ink
        font.pixelSize: 16
        font.weight: Font.DemiBold
    }

    Flickable {
        id: fields
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !editor.confirmingDelete
        clip: true
        contentWidth: width
        contentHeight: form.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {
            id: fieldBar
            width: 5
            padding: 1
            contentItem: Rectangle {
                radius: width / 2
                color: editor.tokens.muted
                opacity: fieldBar.active ? 0.72 : 0
            }
        }

        ColumnLayout {
            id: form
            width: fields.width - editor.tokens.xs
            spacing: editor.tokens.xs

            Caption { text: "Title" }
            Field {
                id: title
                objectName: "editorTitle"
                text: editor.task?.title ?? ""
                Accessible.name: "Title"
                maximumLength: Tasks.titleLimit
                placeholderText: "Task name"
                onAccepted: editor.submit()
            }

            PosterEditor {
                Layout.fillWidth: true
                tokens: editor.tokens
                store: editor.posterStore
                poster: editor.posterChanges.poster ?? Posters.taskPoster(store, editor.task)
                highlighted: editor.posterChanges.posterHighlight ?? editor.task?.posterHighlight ?? false
                onChanged: value => editor.posterChanges = Object.assign({}, editor.posterChanges, {poster: value})
                onHighlightChanged: value => editor.posterChanges = Object.assign({}, editor.posterChanges, {posterHighlight: value})
            }

            Caption { text: "Description" }
            Controls.TextArea {
                id: description
                objectName: "editorDescription"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: Math.max(56, contentHeight + topPadding + bottomPadding)
                text: editor.task?.description ?? ""
                textFormat: TextEdit.PlainText
                Accessible.name: "Description, optional"
                placeholderText: "Add details (optional)"
                placeholderTextColor: editor.tokens.muted
                color: editor.tokens.ink
                selectionColor: editor.tokens.accentFill
                selectedTextColor: editor.tokens.accentInk
                font.pixelSize: 13
                leftPadding: editor.tokens.md
                rightPadding: editor.tokens.md
                topPadding: editor.tokens.sm
                bottomPadding: editor.tokens.sm
                hoverEnabled: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                clip: true
                onActiveFocusChanged: editor.keepVisible(description)
                onCursorRectangleChanged: editor.keepVisible(description)
                background: Rectangle {
                    radius: editor.tokens.inputRadius
                    color: description.hovered && !description.activeFocus ? editor.tokens.secondarySurface
                           : editor.tokens.surface
                    border.color: description.activeFocus ? editor.tokens.accent : editor.tokens.border
                }
            }

            GridLayout {
                columns: 2
                columnSpacing: editor.tokens.sm
                rowSpacing: editor.tokens.xs
                Layout.fillWidth: true

                Caption { text: "Category" }
                Caption { text: "Priority" }
                CategorySelector {
                    id: category
                    objectName: "editorCategory"
                    Accessible.name: "Category"
                    tokens: editor.tokens
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    categories: editor.repository.categories
                    selectedId: editor.task?.categoryId ?? Tasks.defaultCategory(categories)
                    onCreateRequested: editor.createCategory()
                }
                Selector {
                    id: priority
                    objectName: "editorPriority"
                    Accessible.name: "Priority"
                    model: Tasks.priorities
                    currentIndex: Tasks.priorities.indexOf(editor.task?.priority)
                }

                Caption { text: "Deadline" }
                Caption { text: "Status" }
                Field {
                    id: due
                    objectName: "editorDue"
                    text: editor.task?.dueDate ?? ""
                    Accessible.name: "Deadline, optional, year-month-day"
                    placeholderText: "YYYY-MM-DD"
                    onAccepted: editor.submit()
                }
                Selector {
                    id: status
                    objectName: "editorStatus"
                    Accessible.name: "Status"
                    model: Tasks.statuses
                    currentIndex: Tasks.statuses.indexOf(editor.task?.status)
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: editor.confirmingDelete
        text: (editor.task?.title ?? "") + (editor.hasSchedules ? "\nIts calendar schedules will also be deleted." : "")
        textFormat: Text.PlainText
        color: editor.tokens.ink
        font.pixelSize: editor.tokens.taskSize
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }

    Text {
        Layout.fillWidth: true
        visible: editor.errorText !== ""
        text: editor.errorText
        color: editor.tokens.danger
        font.pixelSize: editor.tokens.captionSize
        wrapMode: Text.WordWrap
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: editor.tokens.sm

        UiButton {
            id: deleteAction
            objectName: "deleteTask"
            visible: editor.existing && !editor.confirmingDelete
            tokens: editor.tokens
            variant: "danger"
            text: "Delete…"
            onClicked: {
                editor.confirmingDelete = true
                cancelAction.forceActiveFocus()
            }
        }
        Item { Layout.fillWidth: true }
        UiButton {
            id: cancelAction
            objectName: "cancelEditor"
            tokens: editor.tokens
            text: "Cancel"
            onClicked: editor.cancel()
        }
        UiButton {
            objectName: "saveTask"
            visible: !editor.confirmingDelete
            enabled: title.text.trim() !== ""
            tokens: editor.tokens
            variant: "primary"
            text: "Save"
            onClicked: editor.submit()
        }
        UiButton {
            objectName: "confirmDelete"
            visible: editor.confirmingDelete
            tokens: editor.tokens
            variant: "danger"
            text: "Delete task"
            onClicked: editor.removed(editor.task.id)
        }
    }
}
