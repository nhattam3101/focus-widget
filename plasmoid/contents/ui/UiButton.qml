import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.Button {
    id: button
    required property Theme tokens
    property string leadingGlyph: ""
    property string tooltip: ""
    property string decorativeAccent: ""
    readonly property color labelAccent: decorativeAccent ? tokens.categoryColor(decorativeAccent) : tokens.ink
    Accessible.name: tooltip || text
    Controls.ToolTip.visible: hovered && tooltip !== ""
    Controls.ToolTip.delay: 650
    Controls.ToolTip.text: tooltip
    property string glyph: ""
    property string variant: "neutral"
    property color labelColor: tokens.ink
    property int controlHeight: 30
    readonly property bool filled: enabled && (variant === "primary" || checked)
    readonly property color foreground: !enabled ? tokens.muted : filled && decorativeAccent ? tokens.ink : filled ? tokens.accentInk
                                        : variant === "danger" ? tokens.danger : labelColor

    hoverEnabled: true
    padding: glyph ? 0 : tokens.sm
    font.pixelSize: 12
    font.weight: Font.DemiBold
    implicitWidth: glyph ? controlHeight : implicitContentWidth + horizontalPadding * 2
    implicitHeight: controlHeight

    contentItem: Item {
        implicitWidth: label.implicitWidth + (button.leadingGlyph ? 19 : 0)
        Glyph {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: button.leadingGlyph !== ""
            name: button.leadingGlyph
            tint: button.labelAccent
            width: 14; height: 14
        }
        Text {
            id: label
            anchors.fill: parent
            anchors.leftMargin: button.leadingGlyph ? 19 : 0
            visible: button.glyph === ""
            color: button.foreground
            font: button.font
            text: button.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        Glyph {
            anchors.centerIn: parent
            visible: button.glyph !== ""
            name: button.glyph
            tint: button.foreground
        }
    }

    background: Rectangle {
        radius: height / 2
        color: button.filled && button.decorativeAccent ? button.tokens.categorySurface(button.decorativeAccent)
             : button.filled ? button.tokens.accentFill
             : button.down ? button.tokens.pressed
             : button.hovered ? button.tokens.hover
             : button.variant === "ghost" ? "transparent" : button.tokens.secondarySurface
        opacity: button.down ? 0.76 : 1
        border.color: button.visualFocus ? button.tokens.accent
            : button.checked && button.decorativeAccent ? button.labelAccent : "transparent"
        Behavior on opacity { NumberAnimation { duration: button.tokens.animationMs } }
        Behavior on color { ColorAnimation { duration: button.tokens.animationMs } }
    }
}
