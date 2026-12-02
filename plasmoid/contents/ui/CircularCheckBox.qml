import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.CheckBox {
    id: box
    required property Theme tokens
    property string taskStatus: "To Do"
    property bool markerOnly: false
    readonly property bool underway: taskStatus === "In Progress"
    readonly property int circleSize: markerOnly ? 14 : 20

    checked: taskStatus === "Done"
    hoverEnabled: !markerOnly
    focusPolicy: markerOnly ? Qt.NoFocus : Qt.StrongFocus
    enabled: !markerOnly
    padding: 0
    implicitWidth: markerOnly ? circleSize : 34
    implicitHeight: implicitWidth
    contentItem: Item {}
    background: Item {}

    indicator: Rectangle {
        width: box.circleSize
        height: width
        x: (box.width - width) / 2
        y: (box.height - height) / 2
        radius: width / 2
        color: box.checked ? box.tokens.successFill : "transparent"
        border.width: box.checked ? 0 : box.underway ? 2 : 1.5
        border.color: box.underway ? box.tokens.warning
                    : box.hovered || box.visualFocus ? box.tokens.accent : box.tokens.todoRing
        scale: box.down ? 0.86 : 1
        Behavior on scale { NumberAnimation { duration: box.tokens.animationMs } }
        Behavior on color { ColorAnimation { duration: box.tokens.animationMs } }
        Behavior on border.color { ColorAnimation { duration: box.tokens.animationMs } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            color: "transparent"
            border.color: box.tokens.accent
            radius: width / 2
            visible: box.visualFocus
        }

        Rectangle {
            anchors.centerIn: parent
            width: box.markerOnly ? 4 : 6
            height: width
            radius: width / 2
            color: box.tokens.warning
            visible: box.underway && !box.checked
        }
        Glyph {
            anchors.centerIn: parent
            width: parent.width * 0.75
            height: width
            name: "check"
            tint: box.tokens.accentInk
            opacity: box.checked ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: box.tokens.animationMs } }
        }
    }
}
