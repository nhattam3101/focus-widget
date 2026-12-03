import QtQuick

Rectangle {
    id: card
    required property Theme tokens
    required property color category
    property string style: "solid"
    property bool highlighted: false
    readonly property color fill: {
        switch (style) {
        case "outline": return tokens.surface
        case "pastel": return tokens.categorySurface(category)
        case "liquid-glass": return Qt.tint(tokens.surface, Qt.alpha(category, 0.32))
        default: return category
        }
    }
    function linear(channel) {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
    }
    readonly property real luminance: 0.2126 * linear(fill.r) + 0.7152 * linear(fill.g) + 0.0722 * linear(fill.b)
    readonly property color textColor: luminance > 0.179 ? "#000000" : "#ffffff"

    radius: 7
    color: fill
    border.color: highlighted ? textColor : style === "outline" ? category : "transparent"
    border.width: highlighted ? 2 : 1

    Rectangle {
        x: 2; y: 3
        width: Math.max(0, parent.width - 4)
        height: Math.max(0, parent.height * 0.48)
        visible: card.style === "liquid-glass"
        radius: 5
        gradient: Gradient {
            GradientStop { position: 0; color: card.luminance > 0.179 ? "#3dffffff" : "#33000000" }
            GradientStop { position: 1; color: "#00ffffff" }
        }
    }
    Rectangle {
        x: 3; y: 3; width: 2; height: Math.max(0, parent.height - 6); radius: 1
        color: card.style === "solid" ? Qt.alpha(card.textColor, 0.52) : card.category
    }
}
