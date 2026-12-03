pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.Control {
    id: header

    required property Theme tokens
    required property string intensity
    property string greeting: ""
    property bool wide: false
    property bool compact: false
    property bool animations: false
    readonly property bool styled: tokens.seasonal.decoration === "banner" && intensity !== "minimal"
    readonly property bool ribbon: tokens.seasonal.decoration === "ribbon" && intensity !== "minimal"
    readonly property bool festive: intensity === "festive"
    readonly property color titleColor: styled ? "#fff9eb" : tokens.ink
    readonly property color detailColor: styled ? "#eadebf" : tokens.secondary
    readonly property int bandHeight: tokens.seasonal.identity ? (compact ? (festive ? 21 : 14) : (festive ? 36 : 27))
        : compact ? (festive ? 36 : 28)
        : (festive ? (wide ? 58 : 49) : (wide ? 45 : 39))

    leftPadding: styled ? 8 : 0
    rightPadding: styled ? 8 : 0
    topPadding: styled ? (tokens.seasonal.identity ? 4 : compact ? 12 : 15) : 0
    bottomPadding: styled ? bandHeight + 3 : ribbon ? 10 : 0
    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding

    background: Item {
        Image {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 9
            visible: header.ribbon
            source: visible ? Qt.resolvedUrl("../images/seasons/" + header.tokens.season + "/" + header.tokens.seasonal.trim) : ""
            sourceSize: Qt.size(108, 14)
            fillMode: Image.TileHorizontally
            opacity: header.tokens.dark ? 0.7 : 0.52
        }
        Image {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: 29
            height: 12
            visible: !header.styled && !!header.tokens.seasonal.corner
            source: visible ? Qt.resolvedUrl("../images/seasons/" + header.tokens.season + "/" + header.tokens.seasonal.corner) : ""
            fillMode: Image.PreserveAspectFit
            opacity: 0.42
        }

        Rectangle {
            visible: header.styled
            anchors.fill: parent
            anchors.topMargin: 3
            radius: 17
            color: header.tokens.shadow
        }
        Rectangle {
            visible: header.styled
            anchors.fill: parent
            anchors.bottomMargin: 3
            radius: 16
            border.color: Qt.alpha(header.tokens.seasonal.edge ?? "#dab96c", header.festive ? 0.82 : 0.52)
            gradient: Gradient {
                orientation: header.wide ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: 0; color: header.tokens.seasonal.header ?? "#18243d" }
                GradientStop {
                    position: 1
                    color: Qt.tint(header.tokens.seasonal.header ?? "#18243d",
                                   Qt.alpha(header.tokens.seasonal.edge ?? "#dab96c", header.festive ? 0.23 : 0.11))
                }
            }
        }

        Item {
            visible: header.styled
            anchors.fill: parent
            anchors.margins: 3
            clip: true

            Image {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                height: 14
                source: header.styled ? Qt.resolvedUrl("../images/seasons/" + header.tokens.season + "/" + header.tokens.seasonal.trim) : ""
                sourceSize.width: 108
                sourceSize.height: 14
                fillMode: Image.TileHorizontally
                opacity: 1
            }

            Image {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                height: 17
                visible: header.styled && header.tokens.dark && !!header.tokens.seasonal.glow
                source: visible ? Qt.resolvedUrl("../images/seasons/" + header.tokens.season + "/" + header.tokens.seasonal.glow) : ""
                sourceSize.width: 108
                sourceSize.height: 17
                fillMode: Image.TileHorizontally
                opacity: header.festive ? 0.9 : 0.65
            }

            Repeater {
                model: header.styled && header.tokens.seasonal.corner ? 2 : 0
                delegate: Image {
                    required property int index
                    x: index === 0 ? 0 : parent.width - width
                    y: parent.height - height
                    width: header.wide ? 52 : 37
                    height: header.festive ? 28 : 21
                    mirror: index === 1
                    fillMode: Image.PreserveAspectFit
                    source: Qt.resolvedUrl("../images/seasons/" + header.tokens.season + "/" + header.tokens.seasonal.corner)
                    opacity: header.festive ? 0.67 : 0.40
                }
            }

            Item {
                id: banner
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 5
                height: header.bandHeight
                readonly property real artWidth: header.greeting === "" ? width
                    : Math.min(width * 0.60, height * (header.wide ? header.tokens.seasonal.wideRatio ?? 4.65 : 2.60))

                Rectangle {
                    visible: header.festive
                    anchors.fill: parent
                    radius: 10
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#1dfff6df" }
                        GradientStop { position: 1; color: "#08fff6df" }
                    }
                }

                SeasonalDecoration {
                    objectName: "seasonalHeaderArtwork"
                    tokens: header.tokens
                    artwork: !header.styled ? "" : (header.wide || header.tokens.seasonal.identity ? header.tokens.seasonal.art : "compact.svg")
                    animate: header.festive && header.animations && !header.compact
                    anchors.right: parent.right
                    anchors.rightMargin: header.greeting === "" ? 0 : 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: banner.artWidth
                    height: parent.height
                    horizontalAlignment: header.greeting === "" ? Image.AlignHCenter : Image.AlignRight
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: header.wide ? 15 : 10
                    anchors.rightMargin: banner.artWidth + 3
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text !== ""
                    text: header.greeting
                    textFormat: Text.PlainText
                    color: "#fff4d8"
                    font.pixelSize: header.festive ? (header.wide ? 21 : 16) : (header.wide ? 15 : 13)
                    minimumPixelSize: 10
                    fontSizeMode: Text.Fit
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }
        }
    }
}
