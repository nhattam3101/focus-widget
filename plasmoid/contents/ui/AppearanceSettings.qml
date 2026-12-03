pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "Seasons.js" as Seasons

Controls.Dialog {
    id: dialog
    objectName: "appearanceSettings"
    required property Theme tokens
    required property var repository
    required property string appearance
    required property color systemColor
    required property string localDay
    property var original: Seasons.preferences
    property var draft: Seasons.preferences
    property string draftAppearance: "system"
    property string validation: ""
    property string previewChoice: ""
    property string category: "All"
    readonly property bool compact: width < 315
    readonly property string selectedTheme: draft.mode === "manual" ? draft.theme : draft.baseTheme
    readonly property string previewSeason: previewChoice || Seasons.effectiveTheme(draft, localDay)
    signal appearanceSaved(string mode)

    modal: true
    dim: false
    focus: true
    padding: compact ? 7 : 12
    width: Math.min(535, parent ? parent.width - 12 : 535)
    height: Math.min(610, parent ? parent.height - 12 : 610)

    function begin() {
        original = Object.assign({}, Seasons.preferences, repository.seasonalPreferences)
        draft = Object.assign({}, original)
        draftAppearance = appearance
        validation = ""
        previewChoice = ""
        category = "All"
        pages.currentIndex = 0
        open()
        gallery.positionViewAtBeginning()
        scroll.contentItem.contentY = 0
    }

    function change(field, value) {
        const diff = {}
        diff[field] = value
        draft = Object.assign({}, draft, diff)
    }

    function selectTheme(id) {
        change(draft.mode === "manual" ? "theme" : "baseTheme", id)
        previewChoice = id
    }

    function save() {
        const changes = {}
        for (const field of Object.keys(draft)) {
            if (field !== "overrides" && draft[field] !== original[field])
                changes[field] = draft[field]
        }
        const overrides = {}
        for (const id of Seasons.automaticThemes) {
            if ((draft.overrides[id] !== false) !== (original.overrides[id] !== false))
                overrides[id] = draft.overrides[id] !== false
        }
        if (Object.keys(overrides).length)
            changes.overrides = overrides
        if (Object.keys(changes).length && !repository.updateSeasonalPreferences(changes)) {
            validation = repository.error
            return
        }
        if (draftAppearance !== appearance)
            appearanceSaved(draftAppearance)
        close()
    }

    Theme {
        id: preview
        dark: Seasons.isDark(dialog.draftAppearance, dialog.systemColor)
        season: dialog.previewSeason
    }

    background: Rectangle {
        color: dialog.tokens.surface
        border.color: dialog.tokens.border
        radius: 20
    }

    header: RowLayout {
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.topMargin: 9
            Layout.bottomMargin: 3
            text: "Appearance Studio"
            font.pixelSize: 17
            font.weight: Font.DemiBold
            color: dialog.tokens.ink
        }
        Text {
            Layout.topMargin: 7
            Layout.rightMargin: 12
            visible: pages.currentIndex === 0
            text: dialog.draft.mode === "automatic" ? "Base theme" : "Manual theme"
            font.pixelSize: 10
            color: dialog.tokens.secondary
        }
    }

    contentItem: ColumnLayout {
        spacing: dialog.compact ? 4 : 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: ["Gallery", "Settings"]
                UiButton {
                    required property string modelData
                    required property int index
                    tokens: dialog.tokens
                    text: modelData
                    checked: pages.currentIndex === index
                    Layout.fillWidth: true
                    controlHeight: 26
                    objectName: "appearancePage/" + modelData
                    onClicked: pages.currentIndex = index
                }
            }
        }

        Rectangle {
            objectName: "appearancePreview"
            Layout.fillWidth: true
            implicitHeight: previewHeader.implicitHeight + 8
            radius: preview.inputRadius
            color: preview.background
            border.color: preview.border

            SeasonalHeader {
                id: previewHeader
                anchors.fill: parent
                anchors.margins: 4
                tokens: preview
                intensity: dialog.draft.intensity
                compact: true
                greeting: styled && dialog.draft.greeting ? Seasons.greetingForTheme(preview.season, dialog.localDay) : ""
                contentItem: RowLayout {
                    spacing: 5
                    Caption {
                        text: preview.seasonal.name
                        color: previewHeader.titleColor
                        Layout.fillWidth: true
                        leftPadding: previewHeader.styled ? 0 : 5
                    }
                    SeasonalDecoration {
                        tokens: preview
                        ornament: true
                        visible: !!preview.seasonal.ornament && !previewHeader.styled
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 22
                    }
                }
            }
        }

        RowLayout {
            visible: pages.currentIndex === 0
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: Seasons.categories
                UiButton {
                    required property string modelData
                    tokens: dialog.tokens
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    horizontalPadding: 3
                    font.pixelSize: dialog.compact ? 10 : 11
                    controlHeight: 23
                    text: modelData
                    checked: dialog.category === modelData
                    objectName: "themeFilter/" + modelData
                    onClicked: {
                        dialog.category = modelData
                        gallery.positionViewAtBeginning()
                    }
                }
            }
        }

        StackLayout {
            id: pages
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            GridView {
                id: gallery
                objectName: "themeGallery"
                clip: true
                cellWidth: Math.floor(width / (width >= 340 ? 3 : 2))
                cellHeight: dialog.compact ? 62 : 82
                cacheBuffer: 0
                boundsBehavior: Flickable.StopAtBounds
                model: dialog.visible ? Object.keys(Seasons.registry).filter(id =>
                    dialog.category === "All" || Seasons.registry[id].category === dialog.category) : []
                Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
                delegate: Controls.ItemDelegate {
                    id: card
                    required property string modelData
                    readonly property var theme: Seasons.registry[modelData]
                    readonly property var colors: theme[preview.dark ? "dark" : "light"] ?? ({})
                    readonly property bool selected: dialog.selectedTheme === modelData
                    width: gallery.cellWidth - 6
                    height: gallery.cellHeight - 5
                    padding: 5
                    hoverEnabled: true
                    objectName: "seasonTheme/" + modelData
                    Accessible.name: theme.name + (selected ? ", selected" : "")
                    onActiveFocusChanged: if (activeFocus) gallery.currentIndex = index
                    required property int index
                    onClicked: dialog.selectTheme(modelData)
                    background: Rectangle {
                        radius: 9
                        color: card.selected ? dialog.tokens.selected : card.hovered ? dialog.tokens.hover : dialog.tokens.secondarySurface
                        border.width: card.selected || card.visualFocus ? 2 : 1
                        border.color: card.selected || card.visualFocus ? dialog.tokens.accent : dialog.tokens.border
                    }
                    contentItem: ColumnLayout {
                        spacing: 2
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 15
                            radius: 5
                            color: card.theme.header ?? (preview.dark ? "#34343b" : "#ececf0")
                            Image {
                                anchors.right: parent.right
                                anchors.rightMargin: 5
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height - 2
                                width: height * 1.5
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(44, 28)
                                source: card.theme.ornament
                                    ? Qt.resolvedUrl("../images/seasons/" + card.modelData + "/" + (card.theme.preview ?? card.theme.ornament))
                                    : ""
                            }
                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
                                Repeater {
                                    model: [card.colors.surface ?? (preview.dark ? "#303033" : "#ffffff"),
                                            card.colors.accent ?? "#007aff",
                                            card.theme.edge ?? (preview.dark ? "#a1a1aa" : "#626269")]
                                    Rectangle {
                                        required property string modelData
                                        width: 7
                                        height: width
                                        radius: width / 2
                                        color: modelData
                                    }
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Caption { text: card.theme.name; font.pixelSize: dialog.compact ? 10 : 11 }
                            Glyph {
                                name: "check"
                                tint: dialog.tokens.accent
                                visible: card.selected
                                Layout.preferredWidth: 12
                                Layout.preferredHeight: 12
                            }
                        }
                    }
                }
            }

            Controls.ScrollView {
                id: scroll
                objectName: "appearanceScroll"
                clip: true
                contentWidth: availableWidth
                contentHeight: form.implicitHeight
                Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

                ColumnLayout {
                    id: form
                    width: scroll.availableWidth
                    spacing: 6

                    Caption { text: "Appearance · this widget" }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: ["Light", "Dark", "Follow System"]
                            UiButton {
                                required property string modelData
                                required property int index
                                tokens: dialog.tokens
                                text: modelData
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                objectName: "appearanceMode/" + Seasons.appearanceModes[index]
                                checked: dialog.draftAppearance === Seasons.appearanceModes[index]
                                controlHeight: 25
                                onClicked: dialog.draftAppearance = Seasons.appearanceModes[index]
                            }
                        }
                    }

                    Caption { text: "Theme mode · both widgets" }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: ["automatic", "manual"]
                            UiButton {
                                required property string modelData
                                tokens: dialog.tokens
                                text: modelData === "automatic" ? "Automatic" : "Manual"
                                Layout.fillWidth: true
                                objectName: modelData === "automatic" ? "seasonAutomatic" : "seasonManual"
                                checked: dialog.draft.mode === modelData
                                controlHeight: 25
                                onClicked: {
                                    dialog.change("mode", modelData)
                                    dialog.previewChoice = ""
                                }
                            }
                        }
                    }
                    Caption {
                        text: (dialog.draft.mode === "automatic" ? "Base theme · " : "Manual theme · ")
                            + (Seasons.registry[dialog.selectedTheme]?.name ?? "Default")
                    }
                    UiButton {
                        text: "Choose in Gallery"
                        variant: "ghost"
                        tokens: dialog.tokens
                        controlHeight: 25
                        onClicked: pages.currentIndex = 0
                    }

                    Caption { text: "Event Card Style" }
                    Controls.ComboBox {
                        id: cardStyle
                        Layout.fillWidth: true
                        readonly property var styles: ["solid", "pastel", "outline", "liquid-glass"]
                        model: ["Solid", "Pastel", "Outline", "Liquid Glass"]
                        currentIndex: Math.max(0, styles.indexOf(dialog.draft.eventCardStyle))
                        Accessible.name: "Event Card Style"
                        onActivated: index => dialog.change("eventCardStyle", styles[index])
                    }
                    EventCardSurface {
                        id: sample
                        Layout.fillWidth: true
                        Layout.preferredHeight: 41
                        tokens: preview
                        category: "#2563eb"
                        style: dialog.draft.eventCardStyle
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.leftMargin: 12
                            text: "Focus block   09:00 \u2013 10:00"
                            color: sample.textColor
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }
                    }
                    Caption { text: "Decoration intensity" }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: ["minimal", "standard", "festive"]
                            UiButton {
                                required property string modelData
                                tokens: dialog.tokens
                                text: modelData[0].toUpperCase() + modelData.slice(1)
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                objectName: "seasonIntensity/" + modelData
                                checked: dialog.draft.intensity === modelData
                                controlHeight: 25
                                onClicked: dialog.change("intensity", modelData)
                            }
                        }
                    }
                    SettingSwitch {
                        objectName: "seasonGreeting"
                        text: "Show greeting"
                        checked: dialog.draft.greeting
                        onToggled: dialog.change("greeting", checked)
                    }
                    SettingSwitch {
                        objectName: "seasonAnimations"
                        text: "Enable animations"
                        checked: dialog.draft.animations
                        onToggled: dialog.change("animations", checked)
                    }

                    Caption {
                        text: "Seasonal overrides"
                        visible: dialog.draft.mode === "automatic"
                    }
                    Repeater {
                        model: dialog.draft.mode === "automatic" ? Seasons.automaticThemes : []
                        SettingSwitch {
                            required property string modelData
                            text: Seasons.registry[modelData].name
                            objectName: "override/" + modelData
                            checked: dialog.draft.overrides[modelData] !== false
                            onToggled: dialog.change("overrides",
                                Object.assign({}, dialog.draft.overrides, { [modelData]: checked }))
                        }
                    }
                }
            }
        }
    }

    footer: ColumnLayout {
        spacing: 2
        Text {
            visible: dialog.validation !== ""
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            wrapMode: Text.WordWrap
            text: dialog.validation
            color: dialog.tokens.danger
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 7
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 4
            UiButton {
                objectName: "resetAppearance"
                tokens: dialog.tokens
                text: "Reset"
                tooltip: "Reset to Default"
                variant: "ghost"
                onClicked: {
                    dialog.draft = Object.assign({}, Seasons.preferences)
                    dialog.draftAppearance = "system"
                    dialog.previewChoice = "default"
                }
            }
            Item { Layout.fillWidth: true }
            UiButton {
                objectName: "cancelAppearance"
                tokens: dialog.tokens
                text: "Cancel"
                onClicked: dialog.reject()
            }
            UiButton {
                objectName: "applyAppearance"
                tokens: dialog.tokens
                text: "Apply"
                variant: "primary"
                onClicked: dialog.save()
            }
        }
    }

    component Caption: Text {
        Layout.fillWidth: true
        color: dialog.tokens.ink
        font.pixelSize: 12
        font.weight: Font.DemiBold
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component SettingSwitch: Controls.Switch {
        id: toggle
        Layout.fillWidth: true
        implicitHeight: 25
        spacing: 7
        font.pixelSize: 12
        palette.windowText: dialog.tokens.ink
        indicator: Rectangle {
            implicitWidth: 32
            implicitHeight: 18
            x: toggle.leftPadding
            y: (toggle.height - height) / 2
            radius: height / 2
            color: toggle.checked ? dialog.tokens.accentFill : dialog.tokens.secondarySurface
            border.color: toggle.visualFocus ? dialog.tokens.accent : dialog.tokens.border
            Rectangle {
                width: 12; height: 12; radius: 6
                x: toggle.checked ? parent.width - width - 3 : 3
                y: 3
                color: toggle.checked ? dialog.tokens.accentInk : dialog.tokens.surface
                Behavior on x { NumberAnimation { duration: 130 } }
            }
        }
    }
}
