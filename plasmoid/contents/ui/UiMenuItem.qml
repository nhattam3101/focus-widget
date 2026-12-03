import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.MenuItem {
    id: option
    required property Theme tokens
    property bool destructive: false
    hoverEnabled: true
    implicitHeight: 32
    horizontalPadding: tokens.sm

    contentItem: Text {
        text: option.text
        textFormat: Text.PlainText
        font.pixelSize: 13
        color: !option.enabled ? option.tokens.muted
               : option.destructive ? option.tokens.danger : option.tokens.ink
        verticalAlignment: Text.AlignVCenter
        rightPadding: option.checkable ? 20 : 0
        elide: Text.ElideRight
    }

    indicator: Glyph {
        x: option.width - width - option.rightPadding
        y: (option.height - height) / 2
        visible: option.checkable && option.checked
        name: "check"
        tint: option.tokens.accent
    }
    background: Rectangle {
        radius: option.tokens.sm
        color: option.highlighted || option.hovered || option.visualFocus
               ? option.tokens.secondarySurface : "transparent"
    }
}
