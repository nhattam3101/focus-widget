import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.Menu {
    id: menu
    required property Theme tokens
    padding: tokens.xs
    margins: tokens.sm
    implicitWidth: 152
    background: Rectangle {
        radius: menu.tokens.inputRadius
        color: menu.tokens.surface
        border.color: menu.tokens.border
    }
}
