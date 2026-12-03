pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls

Controls.Dialog {
    id: editor
    required property Theme tokens
    required property var repository
    property var originalCategory: null
    property string categoryId: ""
    property string validation: ""
    property bool deleting: false
    property bool manage: false
    property string moveTo: ""
    readonly property var category: repository.categories.find(item => item.id === categoryId)
    readonly property var alternatives: repository.categories.filter(item => item.id !== categoryId)
    readonly property int affected: repository.tasks.filter(task => task.categoryId === categoryId).length
    readonly property var iconIds: ["sun", "graduation", "code", "dumbbell", "tag", "book", "heart", "briefcase"]
    readonly property var iconNames: ["Sun", "Graduation cap", "Code brackets", "Dumbbell", "Tag", "Book", "Heart", "Briefcase"]
    readonly property bool validColor: /^#[0-9a-fA-F]{6}$/.test(colorField.text.trim())
    readonly property color previewColor: validColor ? colorField.text.trim() : tokens.accent
    signal categorySaved(string id)

    modal: true
    dim: false
    padding: 12
    width: Math.min(365, parent ? parent.width - 14 : 365)
    height: Math.min(implicitHeight, parent ? parent.height - 12 : implicitHeight)
    palette.text: tokens.ink
    palette.windowText: tokens.ink
    palette.base: tokens.surface
    title: deleting ? "Delete category" : manage ? "Manage Categories" : "Custom Category"
    background: Rectangle {
        radius: 19
        color: editor.tokens.surface
        border.color: editor.tokens.border
    }

    header: Text {
        leftPadding: 12
        topPadding: 12
        bottomPadding: 4
        text: editor.title
        color: editor.tokens.ink
        font.pixelSize: 16
        font.weight: Font.DemiBold
    }

    function load(id) {
        categoryId = id
        originalCategory = category ?? null
        validation = ""
        deleting = false
        nameField.text = category?.name ?? ""
        colorField.text = category?.color ?? "#007AFF"
        iconPicker.currentIndex = Math.max(0, iconIds.indexOf(category?.icon ?? "sun"))
    }
    function begin(id, management) {
        manage = management
        load(id)
        open()
    }
    function save() {
        const id = categoryId || repository.newId()
        const patch = { name: nameField.text.trim(), color: colorField.text.trim(), icon: iconIds[iconPicker.currentIndex] }
        if (originalCategory) {
            for (const field of Object.keys(patch)) {
                if (patch[field] === originalCategory[field])
                    delete patch[field]
            }
        }
        if (!repository.saveCategory(id, patch, categoryId !== "")) {
            validation = repository.error
            return
        }
        categorySaved(id)
        close()
    }

    contentItem: Controls.ScrollView {
        clip: true
        contentWidth: availableWidth
        implicitHeight: form.implicitHeight
        ColumnLayout {
            id: form
            width: editor.contentItem.width
            spacing: 8
            RowLayout {
                visible: editor.manage && !editor.deleting
                Layout.fillWidth: true
                CategorySelector {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    tokens: editor.tokens
                    categories: editor.repository.categories
                    selectedId: editor.categoryId
                    onCategoryChosen: id => editor.load(id)
                    onCreateRequested: editor.load("")
                }
                UiButton {
                    objectName: "newCategory"
                    tokens: editor.tokens; glyph: "plus"; tooltip: "New category"
                    onClicked: editor.load("")
                }
            }
            RowLayout {
                visible: editor.manage && editor.categoryId !== "" && !editor.deleting
                UiButton {
                    tokens: editor.tokens; text: "Move up"
                    onClicked: editor.repository.moveCategory(editor.categoryId, -1)
                }
                UiButton {
                    tokens: editor.tokens; text: "Move down"
                    onClicked: editor.repository.moveCategory(editor.categoryId, 1)
                }
            }
            CategoryField {
                id: nameField
                objectName: "categoryName"
                visible: !editor.deleting
                placeholderText: "Category name"
                maximumLength: 64
            }
            Flow {
                visible: !editor.deleting
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: ["#D99A23", "#9564D9", "#007AFF", "#34A867", "#DB6274", "#2C9EA4", "#657A95"]
                    delegate: UiButton {
                        id: swatch
                        required property string modelData
                        width: 25; height: 25
                        tokens: editor.tokens
                        tooltip: "Use color " + modelData
                        background: Rectangle {
                            radius: 13
                            color: swatch.modelData
                            border.color: swatch.visualFocus || colorField.text.toLowerCase() === swatch.modelData.toLowerCase()
                                ? editor.tokens.ink : "transparent"
                            border.width: 2
                        }
                        onClicked: colorField.text = modelData
                    }
                }
            }
            RowLayout {
                visible: !editor.deleting
                Layout.fillWidth: true
                CategoryField {
                    id: colorField
                    objectName: "categoryColor"
                    placeholderText: "#007AFF"
                    maximumLength: 7
                }
                Controls.ComboBox {
                    id: iconPicker
                    objectName: "categoryIcon"
                    Accessible.name: "Category icon"
                    model: editor.iconNames
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    implicitHeight: 34
                    indicator: Glyph {
                        x: iconPicker.width - 21
                        y: (iconPicker.height - height) / 2
                        name: "chevron"
                        tint: editor.tokens.secondary
                        width: 13; height: 13
                    }
                    background: Rectangle {
                        radius: 9
                        color: editor.tokens.secondarySurface
                        border.color: iconPicker.visualFocus ? editor.tokens.accent : "transparent"
                    }
                }
            }
            UiButton {
                visible: !editor.deleting
                tokens: editor.tokens
                checked: true
                focusPolicy: Qt.NoFocus
                hoverEnabled: false
                Accessible.role: Accessible.StaticText
                text: nameField.text || "Preview"
                decorativeAccent: String(editor.previewColor)
                leadingGlyph: editor.iconIds[iconPicker.currentIndex] ?? "tag"
                Layout.maximumWidth: form.width
            }
            Text {
                visible: editor.deleting
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: editor.affected + (editor.affected === 1 ? " task uses " : " tasks use ") + (editor.category?.name ?? "this category")
                color: editor.tokens.ink
                textFormat: Text.PlainText
            }
            CategorySelector {
                visible: editor.deleting && editor.affected > 0
                Layout.fillWidth: true
                tokens: editor.tokens
                allowCreate: false
                categories: editor.alternatives
                selectedId: editor.moveTo
                onCategoryChosen: id => editor.moveTo = id
            }
            Text {
                visible: editor.validation !== ""
                text: editor.validation
                color: editor.tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
    footer: RowLayout {
        spacing: 5
        implicitHeight: 42
        UiButton {
            Layout.leftMargin: 9
            controlHeight: 32
            tokens: editor.tokens
            objectName: "deleteCategory"
            text: editor.deleting ? "Confirm" : "Delete…"
            variant: "danger"
            visible: editor.categoryId !== ""
            enabled: editor.alternatives.length > 0
            onClicked: {
                if (!editor.deleting) {
                    editor.deleting = true
                    editor.moveTo = editor.alternatives[0]?.id ?? ""
                } else if (editor.repository.deleteCategory(editor.categoryId, editor.moveTo)) {
                    editor.close()
                } else {
                    editor.validation = editor.repository.error
                }
            }
        }
        Item { Layout.fillWidth: true }
        UiButton {
            tokens: editor.tokens; text: "Cancel"; controlHeight: 32
            onClicked: editor.close()
        }
        UiButton {
            objectName: "saveCategory"
            Layout.rightMargin: 9
            tokens: editor.tokens
            text: "Save"
            controlHeight: 32
            visible: !editor.deleting
            enabled: nameField.text.trim() !== "" && editor.validColor
            variant: "primary"
            onClicked: editor.save()
        }
    }
    component CategoryField: Controls.TextField {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: 34
        Accessible.name: placeholderText
        color: editor.tokens.ink
        selectByMouse: true
        background: Rectangle { radius: 10; color: editor.tokens.secondarySurface }
    }
}
