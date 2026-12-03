import QtQuick

Item {
    id: motif
    required property Theme tokens
    property string intensity: "standard"
    visible: !!tokens.seasonal.motif

    Image {
        anchors.fill: parent
        visible: motif.intensity !== "minimal"
        source: motif.tokens.seasonal.motif ? "../images/seasons/" + motif.tokens.season + "/" + motif.tokens.seasonal.motif : ""
        fillMode: Image.Tile
        opacity: motif.intensity === "festive" ? 0.12 : 0.064
    }
    Image {
        anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.margins: 6
        width: motif.intensity === "festive" ? 43 : 23; height: width * 0.62
        visible: motif.intensity !== "standard"
        source: motif.tokens.seasonal.motif ? "../images/seasons/" + motif.tokens.season + "/" + motif.tokens.seasonal.corner : ""
        fillMode: Image.PreserveAspectFit
        opacity: motif.tokens.dark ? 0.55 : 0.34
    }
}
