import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls

Controls.ItemDelegate {
    id: heading
    required property Theme tokens
    required property string status
    required property int taskCount
    required property bool collapsed
    property bool compact: false
    signal clearRequested()

    objectName: "group" + status
    Accessible.name: status + ", " + taskCount + (collapsed ? ", collapsed" : ", expanded")
    hoverEnabled: true
    implicitHeight: compact ? 25 : 31
    horizontalPadding: tokens.xs
    verticalPadding: 0

    background: Rectangle {
        radius: heading.tokens.sm
        color: heading.hovered || heading.down ? heading.tokens.secondarySurface : "transparent"
        border.color: heading.visualFocus ? heading.tokens.accent : "transparent"
        Behavior on color { ColorAnimation { duration: heading.tokens.animationMs } }
    }

    contentItem: RowLayout {
        spacing: heading.tokens.sm
        CircularCheckBox {
            tokens: heading.tokens
            taskStatus: heading.status
            markerOnly: true
        }
        Text {
            text: heading.status
            color: heading.tokens.ink
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            text: heading.taskCount
            color: heading.tokens.secondary
            font.pixelSize: heading.tokens.captionSize
        }
        Item { Layout.fillWidth: true }
        UiButton {
            objectName: visible ? "clearDoneGroup" : ""
            visible: heading.status === "Done"
            tokens: heading.tokens
            text: "Clear"
            Accessible.name: "Clear completed tasks across all categories"
            controlHeight: 23
            variant: "ghost"
            onClicked: heading.clearRequested()
        }
        Glyph {
            Layout.rightMargin: heading.tokens.xs
            name: "chevron"
            tint: heading.tokens.secondary
            rotation: heading.collapsed ? -90 : 0
            Behavior on rotation { NumberAnimation { duration: heading.tokens.animationMs } }
        }
    }
}
