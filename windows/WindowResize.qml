import QtQuick
import QtQuick.Window

Item {
    id: root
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
            readonly property int edges: (leftEdge ? Qt.LeftEdge : 0) | (rightEdge ? Qt.RightEdge : 0) | (topEdge ? Qt.TopEdge : 0) | (bottomEdge ? Qt.BottomEdge : 0)
            property point origin
            property rect initialGeometry
            onPressed: {
                origin = widgetController.cursorPosition()
                initialGeometry = Qt.rect(root.Window.window.x, root.Window.window.y, root.Window.window.width, root.Window.window.height)
            }
            onPositionChanged: if (pressed)
                widgetController.fallbackGeometry(root.Window.window, initialGeometry, origin, edges)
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
