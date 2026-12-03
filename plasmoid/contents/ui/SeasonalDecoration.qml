import QtQuick

Image {
    id: art
    required property Theme tokens
    property bool ornament: false
    property bool animate: false
    property string artwork: tokens.seasonal.art
    readonly property string file: ornament ? tokens.seasonal.ornament : artwork
    readonly property bool animating: animate && visible && (Window.window?.visible ?? false)

    visible: file !== "" && width > 0 && height > 0
    source: file === "" ? "" : Qt.resolvedUrl("../images/seasons/" + tokens.season + "/" + file)
    fillMode: Image.PreserveAspectFit
    mipmap: true
    smooth: true
    opacity: 1

    SequentialAnimation on opacity {
        running: art.animating
        loops: Animation.Infinite
        NumberAnimation { from: 1; to: 0.72; duration: 1850; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.72; to: 1; duration: 1850; easing.type: Easing.InOutSine }
        onStopped: art.opacity = 1
    }
}
