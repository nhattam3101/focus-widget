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
        case "more":
            ctx.moveTo(12, 5); ctx.lineTo(12, 6)
            ctx.moveTo(12, 11); ctx.lineTo(12, 12)
            ctx.moveTo(12, 17); ctx.lineTo(12, 18)
            break
        case "plus":
            ctx.moveTo(12, 5); ctx.lineTo(12, 19)
            ctx.moveTo(5, 12); ctx.lineTo(19, 12)
            break
        case "pin":
            ctx.moveTo(7, 3); ctx.lineTo(19, 9); ctx.lineTo(16, 11); ctx.lineTo(13, 16)
            ctx.lineTo(6, 12); ctx.lineTo(10, 8); ctx.closePath()
            ctx.moveTo(9, 14); ctx.lineTo(4, 22)
            break
        case "close":
            ctx.moveTo(6, 6); ctx.lineTo(18, 18)
            ctx.moveTo(18, 6); ctx.lineTo(6, 18)
            break
        case "resize":
            ctx.moveTo(9, 19); ctx.lineTo(19, 9)
            ctx.moveTo(14, 19); ctx.lineTo(19, 14)
            break
        case "pencil":
            ctx.moveTo(4, 16); ctx.lineTo(16, 4); ctx.lineTo(20, 8)
            ctx.lineTo(8, 20); ctx.lineTo(3, 21); ctx.closePath()
            break
        case "settings":
            ctx.arc(12, 12, 3, 0, Math.PI * 2)
            ctx.moveTo(12, 3); ctx.lineTo(12, 6); ctx.moveTo(12, 18); ctx.lineTo(12, 21)
            ctx.moveTo(3, 12); ctx.lineTo(6, 12); ctx.moveTo(18, 12); ctx.lineTo(21, 12)
            ctx.moveTo(6, 6); ctx.lineTo(8, 8); ctx.moveTo(16, 16); ctx.lineTo(18, 18)
            ctx.moveTo(6, 18); ctx.lineTo(8, 16); ctx.moveTo(16, 8); ctx.lineTo(18, 6)
            break
        case "sparkle":
            ctx.moveTo(12, 2); ctx.quadraticCurveTo(13, 11, 22, 12)
            ctx.quadraticCurveTo(13, 13, 12, 22); ctx.quadraticCurveTo(11, 13, 2, 12)
            ctx.quadraticCurveTo(11, 11, 12, 2)
            break
        case "calendar":
            ctx.roundedRect(4, 6, 16, 15, 3, 3)
            ctx.moveTo(4, 11); ctx.lineTo(20, 11)
            ctx.moveTo(8, 4); ctx.lineTo(8, 8)
            ctx.moveTo(16, 4); ctx.lineTo(16, 8)
            break
        case "previous":
            ctx.moveTo(14, 6); ctx.lineTo(8, 12); ctx.lineTo(14, 18)
            break
        case "next":
            ctx.moveTo(10, 6); ctx.lineTo(16, 12); ctx.lineTo(10, 18)
            break
        case "graduation":
            ctx.moveTo(2, 9); ctx.lineTo(12, 4); ctx.lineTo(22, 9); ctx.lineTo(12, 14); ctx.closePath()
            ctx.moveTo(6, 11); ctx.lineTo(6, 16); ctx.quadraticCurveTo(12, 21, 18, 16); ctx.lineTo(18, 11)
            ctx.moveTo(21, 10); ctx.lineTo(21, 16)
            break
        case "code":
            ctx.moveTo(8, 7); ctx.lineTo(3, 12); ctx.lineTo(8, 17)
            ctx.moveTo(16, 7); ctx.lineTo(21, 12); ctx.lineTo(16, 17)
            ctx.moveTo(14, 5); ctx.lineTo(10, 19)
            break
        case "dumbbell":
            ctx.moveTo(8, 12); ctx.lineTo(16, 12)
            ctx.rect(4, 6, 4, 12); ctx.rect(16, 6, 4, 12)
            ctx.moveTo(2, 9); ctx.lineTo(2, 15); ctx.moveTo(22, 9); ctx.lineTo(22, 15)
            break
        case "tag":
            ctx.moveTo(3, 5); ctx.lineTo(11, 5); ctx.lineTo(21, 15); ctx.lineTo(15, 21)
            ctx.lineTo(3, 10); ctx.closePath(); ctx.moveTo(7, 7); ctx.lineTo(8, 8)
            break
        case "book":
            ctx.rect(4, 4, 16, 16); ctx.moveTo(12, 4); ctx.lineTo(12, 20)
            break
        case "heart":
            ctx.moveTo(12, 20); ctx.bezierCurveTo(-8, 8, 8, 0, 12, 8)
            ctx.bezierCurveTo(16, 0, 32, 8, 12, 20)
            break
        case "briefcase":
            ctx.rect(3, 7, 18, 13); ctx.rect(9, 4, 6, 3)
            ctx.moveTo(3, 13); ctx.lineTo(21, 13)
            break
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
        case "none":
            ctx.arc(12, 12, 8, 0, 2 * Math.PI)
            ctx.moveTo(6.5, 17.5); ctx.lineTo(17.5, 6.5)
            break
        case "daily":
            ctx.arc(12, 12, 7.5, 0.6, 2 * Math.PI - 0.9)
            ctx.moveTo(15.5, 3.5); ctx.lineTo(19.5, 5.5); ctx.lineTo(16.5, 9)
            break
        case "weekly":
            ctx.roundedRect(4, 6, 16, 15, 3, 3)
            ctx.moveTo(4, 11); ctx.lineTo(20, 11)
            ctx.moveTo(8, 4); ctx.lineTo(8, 8)
            ctx.moveTo(16, 4); ctx.lineTo(16, 8)
            ctx.moveTo(8, 16); ctx.lineTo(16, 16)
            break
        case "weekdays":
            for (const x of [5, 8.5, 12, 15.5, 19]) { ctx.moveTo(x, 7); ctx.lineTo(x, 17) }
            break
        case "monthly":
            ctx.roundedRect(4, 6, 16, 15, 3, 3)
            ctx.moveTo(4, 11); ctx.lineTo(20, 11)
            ctx.moveTo(8, 4); ctx.lineTo(8, 8)
            ctx.moveTo(16, 4); ctx.lineTo(16, 8)
            ctx.moveTo(9, 15); ctx.lineTo(9.1, 15); ctx.moveTo(15, 15); ctx.lineTo(15.1, 15)
            ctx.moveTo(9, 18); ctx.lineTo(9.1, 18); ctx.moveTo(15, 18); ctx.lineTo(15.1, 18)
            break
        case "custom":
            ctx.moveTo(4, 8); ctx.lineTo(20, 8)
            ctx.moveTo(4, 16); ctx.lineTo(20, 16)
            ctx.moveTo(15, 5); ctx.lineTo(15, 11)
            ctx.moveTo(9, 13); ctx.lineTo(9, 19)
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
