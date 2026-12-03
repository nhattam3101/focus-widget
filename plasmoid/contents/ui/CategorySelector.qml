pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.ComboBox {
    id: selector
    required property Theme tokens
    required property var categories
    property string selectedId: ""
    property bool allowCreate: true
    readonly property var selected: categories.find(category => category.id === selectedId)
    signal createRequested()
    signal categoryChosen(string id)

    model: Array.from(categories).concat(allowCreate ? [{ id: "", name: "+ Custom Category" }] : [])
    valueRole: "id"
    textRole: "name"
    currentIndex: categories.findIndex(category => category.id === selectedId)
    implicitHeight: 34
    implicitWidth: 150
    Accessible.name: "Category"
    onActivated: index => {
        const category = selector.model[index]
        if (category.id) {
            selectedId = category.id
            categoryChosen(category.id)
        } else {
            currentIndex = Qt.binding(() => selector.categories.findIndex(item => item.id === selector.selectedId))
            createRequested()
        }
    }
    background: Rectangle {
        radius: 11
        color: selector.selected ? selector.tokens.categorySurface(selector.selected.color) : selector.tokens.secondarySurface
        border.color: selector.activeFocus ? selector.tokens.accent : selector.tokens.border
        opacity: selector.down ? 0.8 : 1
    }
    indicator: Glyph {
        x: selector.width - 21
        y: (selector.height - height) / 2
        name: "chevron"
        tint: selector.tokens.secondary
        width: 13; height: 13
    }
    contentItem: Item {
        Glyph {
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            name: selector.selected?.icon ?? "tag"
            tint: selector.tokens.categoryColor(selector.selected?.color ?? selector.tokens.accent)
            width: 15; height: 15
        }
        Text {
            anchors.fill: parent
            anchors.leftMargin: 32
            anchors.rightMargin: 22
            text: selector.selected?.name ?? "Choose category"
            textFormat: Text.PlainText
            color: selector.tokens.ink
            font.pixelSize: 12
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
    }
    delegate: Controls.ItemDelegate {
        id: option
        required property var modelData
        required property int index
        width: selector.width
        height: 31
        text: modelData.name
        highlighted: selector.highlightedIndex === index
        contentItem: Item {
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                name: option.modelData.icon ?? "plus"
                tint: selector.tokens.categoryColor(option.modelData.color ?? selector.tokens.accent)
                width: 14; height: 14
            }
            Text {
                anchors.fill: parent
                anchors.leftMargin: 22
                text: option.text
                textFormat: Text.PlainText
                color: selector.tokens.ink
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }
        background: Rectangle {
            radius: 7
            border.color: selector.selectedId && option.modelData.id === selector.selectedId ? selector.tokens.accent : "transparent"
            color: option.highlighted || option.hovered ? selector.tokens.hover : selector.tokens.surface
        }
    }
    popup.background: Rectangle {
        radius: 10
        color: selector.tokens.surface
        border.color: selector.tokens.border
    }
}
