import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic as Controls

Item {
    id: root
    Loader {
        id: loader
        anchors.fill: parent
        Component.onCompleted: setSource(widgetKind === "tasks" ? "FocusView.qml" : "CalendarView.qml",
            widgetKind === "tasks"
                ? { taskConfig: plannerConfig, repository: plannerRepository, localClock: plannerClock }
                : { plannerConfig: plannerConfig, repository: plannerRepository, localClock: plannerClock })
    }
    function openAppearance() { if (loader.item) loader.item.openAppearance() }
    Controls.Menu {
        id: sizeMenu
        Controls.MenuItem { text: "Compact"; onTriggered: widgetController.setSize(root.Window.window, widgetKind, "compact") }
        Controls.MenuItem { text: "Standard"; onTriggered: widgetController.setSize(root.Window.window, widgetKind, "standard") }
        Controls.MenuItem { text: "Expanded"; onTriggered: widgetController.setSize(root.Window.window, widgetKind, "expanded") }
        Controls.MenuSeparator {}
        Controls.MenuItem { text: "Reset Size"; onTriggered: widgetController.setSize(root.Window.window, widgetKind, "standard") }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: mouse => sizeMenu.popup(mouse.x, mouse.y)
    }
    Repeater {
        model: 8
        delegate: MouseArea {
            id: edge
            required property int index
            readonly property bool leftEdge: index === 0 || index === 4 || index === 6
            readonly property bool rightEdge: index === 1 || index === 5 || index === 7
            readonly property bool topEdge: index === 2 || index === 4 || index === 5
            readonly property bool bottomEdge: index === 3 || index === 6 || index === 7
            readonly property bool corner: index >= 4
            x: leftEdge ? 0 : rightEdge ? root.width - width : 12
            y: topEdge ? 0 : bottomEdge ? root.height - height : 12
            width: corner ? 12 : (leftEdge || rightEdge ? 7 : root.width - 24)
            height: corner ? 12 : (topEdge || bottomEdge ? 7 : root.height - 24)
            hoverEnabled: true
            cursorShape: corner ? (index === 4 || index === 7 ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                                : (leftEdge || rightEdge ? Qt.SizeHorCursor : Qt.SizeVerCursor)
            onPressed: root.Window.window.startSystemResize((leftEdge ? Qt.LeftEdge : 0)
                | (rightEdge ? Qt.RightEdge : 0) | (topEdge ? Qt.TopEdge : 0) | (bottomEdge ? Qt.BottomEdge : 0))
            Rectangle {
                anchors.centerIn: parent
                width: edge.corner ? 6 : (edge.leftEdge || edge.rightEdge ? 3 : 24)
                height: edge.corner ? 6 : (edge.topEdge || edge.bottomEdge ? 3 : 24)
                radius: 3
                color: "#8293a8"
                opacity: edge.containsMouse ? 0.8 : 0
            }
        }
    }
}
