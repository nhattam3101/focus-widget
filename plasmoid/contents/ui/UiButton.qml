import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.Button {
    id: button
    required property Theme tokens
    property string glyph: ""
    property string variant: "neutral"
    property int controlHeight: 30
    readonly property bool filled: enabled && (variant === "primary" || checked)
    readonly property color foreground: !enabled ? tokens.muted : filled ? tokens.accentInk
                                        : variant === "danger" ? tokens.danger : tokens.ink

    hoverEnabled: true
    padding: glyph ? 0 : tokens.sm
    font.pixelSize: 12
    font.weight: Font.DemiBold
    implicitWidth: glyph ? controlHeight : implicitContentWidth + horizontalPadding * 2
    implicitHeight: controlHeight

    contentItem: Item {
        implicitWidth: label.implicitWidth
        Text {
            id: label
            anchors.fill: parent
            visible: button.glyph === ""
            color: button.foreground
            font: button.font
            text: button.text
            textFormat: Text.PlainText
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
        color: button.filled ? button.tokens.accentFill
             : button.hovered || button.down ? button.tokens.hover
             : button.variant === "ghost" ? "transparent" : button.tokens.secondarySurface
        opacity: button.down ? 0.76 : 1
        border.color: button.visualFocus ? button.tokens.accent : "transparent"
        Behavior on opacity { NumberAnimation { duration: button.tokens.animationMs } }
        Behavior on color { ColorAnimation { duration: button.tokens.animationMs } }
    }
}
