import QtQuick

Canvas {
    id: glyph
    required property string name
    required property color tint
    implicitWidth: 16
    implicitHeight: 16

    onNameChanged: requestPaint()
    onTintChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onAvailableChanged: if (available) requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        ctx.scale(width / 24, height / 24)
        ctx.strokeStyle = tint
        ctx.fillStyle = tint
        ctx.lineWidth = 1.8
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        ctx.beginPath()

        switch (name) {
        case "plus":
            ctx.moveTo(12, 5); ctx.lineTo(12, 19)
            ctx.moveTo(5, 12); ctx.lineTo(19, 12)
            break
        case "return":
            ctx.moveTo(19, 6); ctx.lineTo(19, 13); ctx.lineTo(6, 13)
            ctx.moveTo(10, 9); ctx.lineTo(6, 13); ctx.lineTo(10, 17)
            break
        case "chevron":
            ctx.moveTo(6, 9); ctx.lineTo(12, 15); ctx.lineTo(18, 9)
            break
        case "check":
            ctx.moveTo(5.5, 12); ctx.lineTo(10, 16.5); ctx.lineTo(18.5, 7.5)
            break
        case "minus":
            ctx.moveTo(7, 12); ctx.lineTo(17, 12)
            break
        case "more":
            for (const x of [5, 12, 19]) {
                ctx.beginPath()
                ctx.arc(x, 12, 1.55, 0, 2 * Math.PI)
                ctx.fill()
            }
            return
        case "sun":
            ctx.arc(12, 12, 4.25, 0, 2 * Math.PI)
            for (let i = 0; i < 8; i++) {
                const angle = i * Math.PI / 4
                ctx.moveTo(12 + 7.5 * Math.cos(angle), 12 + 7.5 * Math.sin(angle))
                ctx.lineTo(12 + 9.5 * Math.cos(angle), 12 + 9.5 * Math.sin(angle))
            }
            break
        case "moon":
            ctx.moveTo(13, 3.4)
            ctx.bezierCurveTo(10, 10, 14.4, 15, 20.6, 13.4)
            ctx.bezierCurveTo(18.3, 21, 8.9, 22, 4.8, 16)
            ctx.bezierCurveTo(1.4, 11, 5.2, 3.7, 13, 3.4)
            break
        }
        ctx.stroke()
    }
}
