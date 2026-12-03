import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls

ColumnLayout {
    id: panel
    required property Theme tokens
    required property var store
    property string poster: ""
    property string inheritedPoster: ""
    property bool highlighted: false
    signal changed(string poster)
    signal highlightChanged(bool value)

    visible: !!store
    spacing: tokens.xs
    Text { text: "Poster (optional)"; color: panel.tokens.secondary; font.pixelSize: 12 }
    Image {
        Layout.fillWidth: true
        Layout.preferredHeight: visible ? 72 : 0
        visible: status === Image.Ready
        source: panel.store ? panel.store.posterUrl(panel.poster || panel.inheritedPoster) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    RowLayout {
        UiButton {
            tokens: panel.tokens
            text: panel.poster ? "Change poster" : panel.inheritedPoster ? "Override poster" : "Add poster"
            onClicked: {
                const imported = panel.store.choosePoster()
                if (imported)
                    panel.changed(imported)
            }
        }
        UiButton {
            visible: !!panel.poster
            tokens: panel.tokens
            text: "Remove"
            onClicked: panel.changed("")
        }
    }
    Controls.CheckBox {
        text: "Highlight on day"
        palette.windowText: panel.tokens.ink
        palette.text: panel.tokens.ink
        checked: panel.highlighted
        onToggled: panel.highlightChanged(checked)
    }
}
