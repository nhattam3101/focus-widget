import QtQuick

Item {
    id: ring
    required property Theme tokens
    required property real fraction
    property real displayedFraction: fraction
    implicitWidth: 52
    implicitHeight: implicitWidth

    Behavior on displayedFraction {
        NumberAnimation { duration: ring.tokens.animationMs; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 4
        border.color: ring.tokens.ringTrack
    }

    Canvas {
        id: arc
        anchors.fill: parent
        readonly property color tint: ring.tokens.accent
        readonly property real value: ring.displayedFraction
        onTintChanged: requestPaint()
        onValueChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onAvailableChanged: if (available) requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.clearRect(0, 0, width, height)
            if (value <= 0 || width < 5)
                return
            ctx.lineWidth = 4
            ctx.lineCap = "round"
            ctx.strokeStyle = tint
            ctx.beginPath()
            ctx.arc(width / 2, height / 2, width / 2 - 2, -Math.PI / 2,
                    -Math.PI / 2 + Math.min(1, value) * 2 * Math.PI)
            ctx.stroke()
        }
    }

    Glyph {
        anchors.centerIn: parent
        width: 20
        height: width
        name: "check"
        tint: ring.fraction > 0 ? ring.tokens.accent : ring.tokens.muted
    }
}
