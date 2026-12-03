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
    WindowResize { anchors.fill: parent }
}
