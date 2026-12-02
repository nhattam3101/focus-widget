import QtQuick

QtObject {
    required property bool dark

    readonly property color background: dark ? "#f5242426" : "#f8f5f5f7"
    readonly property color surface: dark ? "#303033" : "#ffffff"
    readonly property color secondarySurface: dark ? "#38383d" : "#ececf1"
    readonly property color hover: dark ? "#414147" : "#e5e5ed"
    readonly property color ink: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color secondary: dark ? "#b2b2bc" : "#626269"
    readonly property color muted: dark ? "#a1a1aa" : "#6e6e76"
    readonly property color border: dark ? "#48484d" : "#dadae0"
    readonly property color separator: dark ? "#3a3a3f" : "#e6e6ec"
    readonly property color accent: dark ? "#4ba5ff" : "#007aff"
    readonly property color accentFill: dark ? "#0e6ed0" : "#0069dc"
    readonly property color accentInk: "#ffffff"
    readonly property color success: dark ? "#72dc8e" : "#197440"
    readonly property color successFill: dark ? "#237b44" : "#248444"
    readonly property color warning: dark ? "#ffc268" : "#895200"
    readonly property color danger: dark ? "#ff9a94" : "#a92b2a"
    readonly property color todoRing: dark ? "#9999a3" : "#81818b"
    readonly property color ringTrack: dark ? "#51515a" : "#dadae4"
    readonly property color highPill: dark ? "#512e32" : "#fae2e1"
    readonly property color mediumPill: dark ? "#4e3c25" : "#f8ebd4"
    readonly property color lowPill: dark ? "#254337" : "#e3f2e8"
    readonly property color shadow: dark ? "#26000000" : "#0b0d1126"
    readonly property color softShadow: dark ? "#16000000" : "#050d1126"
    readonly property url logo: Qt.resolvedUrl("../images/sticky-note.png")

    readonly property int xs: 4
    readonly property int sm: 8
    readonly property int md: 12
    readonly property int lg: 16
    readonly property int xl: 20
    readonly property int radius: 24
    readonly property int cardRadius: 16
    readonly property int inputRadius: 12
    readonly property int animationMs: 145
    readonly property int titleSize: 19
    readonly property int taskSize: 14
    readonly property int captionSize: 11
}
