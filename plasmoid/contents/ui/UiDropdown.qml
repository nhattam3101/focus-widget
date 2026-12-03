pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls

// Themed dropdown shared by the editors: rounded popup, compact rows, check on the selected row.
// `icons` is an optional list of Glyph names parallel to the model.
Controls.ComboBox {
    id: dropdown
    required property Theme tokens
    property var icons: []
    property int numericOffset: 0
    readonly property string currentIcon: icons.length > currentIndex && currentIndex >= 0 ? icons[currentIndex] : ""

    implicitHeight: 34
    hoverEnabled: true
    leftPadding: tokens.sm + 2
    rightPadding: 28
    font.pixelSize: 12

    function labelOf(entry) {
        if (typeof entry === "number")
            return String(entry + numericOffset)
        return typeof entry === "string" ? entry : (entry?.[textRole] ?? "")
    }

    indicator: Glyph {
        x: dropdown.width - width - 10
        y: (dropdown.height - height) / 2
        name: "chevron"
        tint: dropdown.tokens.secondary
        width: 13; height: 13
    }
    contentItem: RowLayout {
        spacing: 7
        Glyph {
            visible: dropdown.currentIcon !== ""
            name: dropdown.currentIcon
            tint: dropdown.tokens.accent
            Layout.preferredWidth: 15; Layout.preferredHeight: 15
        }
        Text {
            Layout.fillWidth: true
            text: dropdown.displayText
            textFormat: Text.PlainText
            font: dropdown.font
            color: dropdown.tokens.ink
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
    }
    background: Rectangle {
        radius: dropdown.tokens.inputRadius
        color: dropdown.hovered || dropdown.down ? dropdown.tokens.hover : dropdown.tokens.secondarySurface
        border.color: dropdown.visualFocus || dropdown.popup.visible ? dropdown.tokens.accent : "transparent"
    }

    delegate: Controls.ItemDelegate {
        id: row
        required property var modelData
        required property int index
        readonly property bool chosen: dropdown.currentIndex === index
        width: ListView.view ? ListView.view.width : dropdown.width
        implicitHeight: 32
        hoverEnabled: true
        highlighted: dropdown.highlightedIndex === index
        leftPadding: dropdown.tokens.sm
        rightPadding: dropdown.tokens.sm
        contentItem: RowLayout {
            spacing: 8
            Glyph {
                visible: dropdown.icons.length > row.index
                name: dropdown.icons[row.index] ?? "tag"
                tint: row.chosen ? dropdown.tokens.accent : dropdown.tokens.secondary
                Layout.preferredWidth: 15; Layout.preferredHeight: 15
            }
            Text {
                Layout.fillWidth: true
                text: dropdown.labelOf(row.modelData)
                textFormat: Text.PlainText
                font.pixelSize: 12
                font.weight: row.chosen ? Font.DemiBold : Font.Normal
                color: dropdown.tokens.ink
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
            Glyph {
                name: "check"
                visible: row.chosen
                tint: dropdown.tokens.accent
                Layout.preferredWidth: 14; Layout.preferredHeight: 14
            }
        }
        background: Rectangle {
            radius: dropdown.tokens.sm
            color: row.highlighted || row.hovered ? dropdown.tokens.hover : "transparent"
        }
    }

    popup: Controls.Popup {
        y: dropdown.height + 4
        width: dropdown.width
        implicitHeight: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 260)
        padding: 4
        margins: 8
        onOpened: options.positionViewAtIndex(Math.max(0, dropdown.currentIndex), ListView.Center)
        contentItem: ListView {
            id: options
            clip: true
            implicitHeight: contentHeight
            model: dropdown.popup.visible ? dropdown.delegateModel : null
            currentIndex: dropdown.highlightedIndex
            spacing: 1
            Controls.ScrollIndicator.vertical: Controls.ScrollIndicator {}
        }
        background: Rectangle {
            radius: dropdown.tokens.inputRadius + 2
            color: dropdown.tokens.surface
            border.color: dropdown.tokens.border
        }
    }
}
