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
    readonly property string previewSeason: Seasons.effectiveTheme(draft, localDay)
    signal appearanceSaved(string mode)

    modal: true
    dim: false
    focus: true
    padding: 12
    width: Math.min(414, parent ? parent.width - 12 : 414)
    height: Math.min(implicitHeight, parent ? parent.height - 12 : implicitHeight)

    function begin() {
        original = Object.assign({}, Seasons.preferences, repository.seasonalPreferences)
        draft = Object.assign({}, original)
        draftAppearance = appearance
        validation = ""
        open()
        scroll.contentItem.contentY = 0
    }

    function change(field, value) {
        const diff = {}
        diff[field] = value
        draft = Object.assign({}, draft, diff)
    }

    function save() {
        const changes = {}
        for (const field of Object.keys(draft)) {
            if (draft[field] !== original[field])
                changes[field] = draft[field]
        }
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

    header: Text {
        text: "Appearance"
        leftPadding: 14
        topPadding: 12
        bottomPadding: 4
        font.pixelSize: 17
        font.weight: Font.DemiBold
        color: dialog.tokens.ink
    }

    contentItem: Controls.ScrollView {
        id: scroll
        objectName: "appearanceScroll"
        clip: true
        contentWidth: availableWidth
        contentHeight: form.implicitHeight
        implicitHeight: form.implicitHeight
        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

        ColumnLayout {
            id: form
            width: scroll.availableWidth
            spacing: 6

            Caption { text: "Appearance mode · this widget" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: ["Light", "Dark", "Follow System"]
                    delegate: UiButton {
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        objectName: "appearanceMode/" + Seasons.appearanceModes[index]
                        tokens: dialog.tokens
                        text: modelData
                        checked: dialog.draftAppearance === Seasons.appearanceModes[index]
                        controlHeight: 28
                        onClicked: dialog.draftAppearance = Seasons.appearanceModes[index]
                    }
                }
            }

            Caption { text: "Seasonal theme · both widgets" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                UiButton {
                    objectName: "seasonAutomatic"
                    Layout.fillWidth: true
                    tokens: dialog.tokens
                    text: "Automatic"
                    checked: dialog.draft.mode === "automatic"
                    controlHeight: 28
                    onClicked: dialog.change("mode", "automatic")
                }
                UiButton {
                    objectName: "seasonManual"
                    Layout.fillWidth: true
                    tokens: dialog.tokens
                    text: "Manual"
                    checked: dialog.draft.mode === "manual"
                    controlHeight: 28
                    onClicked: dialog.change("mode", "manual")
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 4
                rowSpacing: 4
                Repeater {
                    model: Object.keys(Seasons.registry)
                    delegate: UiButton {
                        required property string modelData
                        readonly property var item: Seasons.registry[modelData]
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        objectName: "seasonTheme/" + modelData
                        tokens: dialog.tokens
                        text: item.name
                        checked: dialog.previewSeason === modelData
                        decorativeAccent: item.light?.accent ?? ""
                        tooltip: item.name
                        controlHeight: 27
                        onClicked: {
                            dialog.change("theme", modelData)
                            dialog.change("mode", "manual")
                        }
                    }
                }
            }

            Caption { text: "Decorations" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: ["minimal", "standard", "festive"]
                    delegate: UiButton {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        objectName: "seasonIntensity/" + modelData
                        tokens: dialog.tokens
                        text: modelData[0].toUpperCase() + modelData.slice(1)
                        checked: dialog.draft.intensity === modelData
                        controlHeight: 28
                        onClicked: dialog.change("intensity", modelData)
                    }
                }
            }

            SettingSwitch {
                objectName: "seasonGreeting"
                text: "Show seasonal greeting"
                checked: dialog.draft.greeting
                onToggled: dialog.change("greeting", checked)
            }
            SettingSwitch {
                objectName: "seasonAnimations"
                text: "Enable seasonal animations"
                checked: dialog.draft.animations
                onToggled: dialog.change("animations", checked)
            }

            Rectangle {
                objectName: "appearancePreview"
                Layout.fillWidth: true
                Layout.preferredHeight: 55
                radius: 12
                color: preview.background
                border.color: preview.border
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Caption {
                            text: "Preview · " + preview.seasonal.name
                            color: preview.ink
                        }
                        Text {
                            Layout.fillWidth: true
                            text: preview.seasonal.greeting && dialog.draft.greeting && dialog.draft.intensity !== "minimal"
                                ? Seasons.greetingForTheme(preview.season, dialog.localDay) : (dialog.draft.mode === "automatic" ? "From your local date" : "Manual")
                            color: preview.secondary
                            elide: Text.ElideRight
                            font.pixelSize: 11
                        }
                    }
                    SeasonalDecoration {
                        tokens: preview
                        ornament: dialog.draft.intensity === "minimal"
                        animate: dialog.draft.animations && dialog.visible
                        visible: preview.season !== "default"
                        Layout.preferredWidth: ornament ? 20 : 60
                        Layout.preferredHeight: 30
                    }
                    Rectangle {
                        Layout.preferredWidth: 13
                        Layout.preferredHeight: 13
                        radius: 7
                        color: preview.accentFill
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
                variant: "ghost"
                onClicked: {
                    dialog.draft = Object.assign({}, Seasons.preferences)
                    dialog.draftAppearance = "system"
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
