import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import "Tasks.js" as Tasks
import "CalendarDates.js" as Dates
import "Posters.js" as Posters
import "Seasons.js" as Seasons
import "BoardStickers.js" as Stickers

Rectangle {
    id: root
    radius: 14
    color: frame === "walnut" ? "#513628" : frame === "neutral" ? (dark ? "#3a3937" : "#ab9c88")
                                                           : (dark ? "#664833" : "#b68354")
    property string material: widgetController.boardMaterial()
    property string frame: widgetController.boardFrame()
    property var decorations: widgetController.boardDecorations()
    readonly property color trim: dark ? "#493831" : "#fff3e0"
    readonly property color ink: dark ? "#ffeedd" : "#50382c"
    readonly property color muted: dark ? "#dcc3ae" : "#755744"
    readonly property var seasonalSettings: plannerRepository.seasonalPreferences ?? Seasons.preferences
    Theme { id: boardTheme; dark: root.dark; season: Seasons.effectiveTheme(root.seasonalSettings, root.day) }

    readonly property bool dark: plannerConfig.themeMode === "dark"
        || (plannerConfig.themeMode === "system" && Qt.styleHints.colorScheme === Qt.Dark)
    property bool cozy: widgetController.boardCozy()
    property bool grouped: widgetController.boardGrouped()
    property int refresh: 0
    property double now: Date.now()
    Timer { interval: 60000; repeat: true; running: root.Window.window?.visible ?? false; onTriggered: root.now = Date.now() }
    property double highestZ: Date.now()
    readonly property string day: plannerClock.day
    readonly property var paper: ["#fff0ba", "#f9dddf", "#e0ebcf", "#deebf5", "#eadcf1"]
    readonly property var categories: plannerRepository.categories
    readonly property var todayEvents: {
        plannerRepository.schedules
        return plannerRepository.occurrences(day, day).filter(event => {
            const start = event.isAllDay ? event.startDateTime : Dates.dayKey(new Date(event.startDateTime))
            const end = event.isAllDay ? event.endDateTime : Dates.dayKey(new Date(Date.parse(event.endDateTime) - 1))
            return start <= day && (event.isAllDay ? end > day : end >= day)
        })
    }
    readonly property var recurring: {
        const map = new Map()
        for (const series of plannerRepository.schedules)
            if (series.recurrence) map.set(series.taskId, null)
        for (const event of todayEvents)
            if (event.recurring && (!map.get(event.taskId) || !event.done)) map.set(event.taskId, event)
        return map
    }
    readonly property var highlight: {
        refresh
        let upcoming = null
        let earlier = null
        const events = todayEvents.slice().sort((a, b) => eventTime(a) - eventTime(b))
        for (const event of events) {
            const task = plannerRepository.tasks.find(t => t.id === event.taskId)
            const url = Posters.source(widgetController, event, task)
            if (!task || !url) continue
            const candidate = {task, event, url}
            if (event.posterHighlight ?? task.posterHighlight ?? false) return candidate
            if (event.isAllDay || Date.parse(event.endDateTime) > root.now) {
                if (!upcoming) upcoming = candidate
            } else if (!earlier) {
                earlier = candidate
            }
        }
        return upcoming ?? earlier
    }
    readonly property var notes: {
        const pinned = plannerRepository.tasks.filter(task => info(task.id).pinned)
        let rows = []
        if (grouped) {
            for (const category of categories) {
                const tasks = pinned.filter(task => task.categoryId === category.id)
                if (!tasks.length) continue
                const y = rows.length ? rows[rows.length - 1].bottom + 26 : 14
                const column = categoryNotes(tasks, y + 34)
                rows.push({category, y, bottom: column.bottom, notes: column.notes})
            }
            return rows
        }
        const free = categoryNotes(pinned, 18)
        return [{y: 0, bottom: free.bottom, notes: free.notes.map(entry => {
            const meta = info(entry.task.id)
            const x = meta.x ?? entry.x
            const y = meta.y ?? entry.y
            return Object.assign({}, entry, {x, y})
        })}]
    }
    readonly property var cards: [].concat(...notes.map(group => group.notes))
    readonly property real canvasWidth: Math.max(scroll.availableWidth, grouped ? 0 : 240,
        cards.reduce((extent, card) => Math.max(extent, card.x + card.w + 18), 0),
        decorations.reduce((extent, item) => Math.max(extent, item.x + 86), 0))
    readonly property real canvasHeight: Math.max(scroll.availableHeight,
        cards.reduce((extent, card) => Math.max(extent, card.y + card.h + 20), 0),
        decorations.reduce((extent, item) => Math.max(extent, item.y + 86), 0))

    function categoryNotes(tasks, startY) {
        let x = 18, y = startY, bottom = startY
        const available = Math.max(220, scroll.availableWidth)
        const notes = []
        for (const task of tasks) {
            const meta = info(task.id)
            const w = meta.width ?? 188
            const h = meta.height ?? 174
            if (x > 18 && x + w + 18 > available) { x = 18; y = bottom + 21 }
            notes.push({task, x, y, w, h})
            x += w + 18
            bottom = Math.max(bottom, y + h)
        }
        return {notes, bottom}
    }
    function eventTime(event) {
        return Date.parse(event.startDateTime + (event.isAllDay ? "T00:00:00" : ""))
    }
    function eventLabel(event) {
        return event.isAllDay ? "All day" : Dates.timeText(Dates.minuteOf(new Date(event.startDateTime)))
    }
    function info(id) { refresh; return widgetController.boardNote(id) }
    function save(id, fields) {
        widgetController.saveBoardNote(id, Object.assign({}, info(id), fields))
        refresh++
    }
    function status(task, checked) {
        if (recurring.has(task.id)) {
            const event = recurring.get(task.id)
            if (event) plannerRepository.setOccurrenceDone(event.seriesId, event.occurrenceDate, checked)
        } else {
            plannerRepository.editTask(task.id, {status: checked ? "Done" : "To Do"})
        }
    }
    function addTask() {
        const title = quick.text.trim()
        if (!title) return
        const id = plannerRepository.newId()
        if (plannerRepository.createTask(Tasks.create(id, title, Tasks.defaultCategory(categories)))) {
            save(id, {pinned: true})
            quick.clear()
        }
    }
    function arrange() {
        const layout = categoryNotes(cards.map(card => card.task), 18)
        for (const entry of layout.notes)
            widgetController.saveBoardNote(entry.task.id, Object.assign({}, info(entry.task.id), {x: entry.x, y: entry.y}))
        refresh++
    }
    function stickerUrl(id) { return Stickers.url(id) }
    function updateDecoration(id, fields) {
        const items = Array.from(decorations)
        const index = items.findIndex(item => item.id === id)
        if (index < 0) return
        if (fields) items[index] = Object.assign({}, items[index], fields)
        else items.splice(index, 1)
        decorations = items
        widgetController.saveBoardDecorations(decorations)
    }
    function placeSticker(sticker) {
        const x = scroll.contentItem.contentX + 24 + (decorations.length % 5) * 32
        const y = scroll.contentItem.contentY + 22 + (decorations.length % 5) * 27
        decorations = decorations.concat([{id: plannerRepository.newId(), sticker, x, y}])
        widgetController.saveBoardDecorations(decorations)
    }
    function preview(url, title) {
        posterPreview.title = title
        previewImage.source = url
        posterPreview.open()
    }

    Rectangle {
        anchors.fill: parent; anchors.margins: 2; radius: 13
        border.color: Qt.lighter(root.color, 1.32)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(root.color, 1.27) }
            GradientStop { position: 0.55; color: root.color }
            GradientStop { position: 1; color: Qt.darker(root.color, 1.16) }
        }
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 9; spacing: 5
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 41; radius: 9
            color: root.trim
            Item {
                objectName: "windowDragRegion"
                enabled: !(Controls.Overlay.overlay?.visible ?? false)
                width: header.x + pinButton.x
                height: parent.height
            }
            RowLayout {
                id: header
                anchors.fill: parent; anchors.margins: 6; spacing: 5
                Image {
                    Layout.preferredWidth: 25; Layout.preferredHeight: 25
                    readonly property bool seasonalLogo: !!boardTheme.seasonal.empty && root.seasonalSettings.intensity !== "minimal"
                    source: seasonalLogo ? "../images/seasons/" + boardTheme.season + "/" + boardTheme.seasonal.empty : root.stickerUrl("pin-red")
                    fillMode: Image.PreserveAspectFit
                }
                Text { text: "Focus Board"; color: root.ink; font.family: "Segoe Print"; font.bold: true; font.pixelSize: 18 }
                Text { Layout.fillWidth: true; text: Qt.formatDate(Dates.dayDate(root.day), "ddd, MMM d"); color: root.muted; visible: root.width > 620; elide: Text.ElideRight }
                Item { Layout.fillWidth: true }
                Image {
                    Layout.preferredWidth: 100; Layout.preferredHeight: 27
                    visible: root.width > 680 && !!boardTheme.seasonal.identity && root.seasonalSettings.intensity !== "minimal"
                    source: visible ? "../images/seasons/" + boardTheme.season + "/" + boardTheme.seasonal.art : ""
                    fillMode: Image.PreserveAspectFit
                }
                BoardButton {
                    id: pinButton
                    glyph: "pin"
                    primary: true
                    text: root.width < 550 ? "" : "Pin note"
                    Accessible.name: "Pin note"
                    onClicked: pinMenu.open()
                    Controls.Menu {
                        id: pinMenu
                        Instantiator {
                            model: plannerRepository.tasks
                            delegate: Controls.MenuItem {
                                required property var modelData
                                text: modelData.title
                                checkable: true
                                checked: !!root.info(modelData.id).pinned
                                onTriggered: root.save(modelData.id, {pinned: checked})
                            }
                            onObjectAdded: (index, object) => pinMenu.insertItem(index, object)
                            onObjectRemoved: (index, object) => pinMenu.removeItem(object)
                        }
                    }
                }
                Rectangle {
                    Layout.preferredWidth: layoutToggle.implicitWidth + 4
                    Layout.preferredHeight: 32
                    radius: 16
                    color: root.dark ? "#59483d" : "#efdfc8"
                    RowLayout {
                        id: layoutToggle
                        anchors.centerIn: parent; spacing: 1
                        BoardButton { text: "Free"; selected: !root.grouped; Accessible.name: "Free Board"; onClicked: { root.grouped = false; widgetController.setBoardGrouped(false) } }
                        BoardButton { text: "Grouped"; selected: root.grouped; Accessible.name: "Grouped Board"; onClicked: { root.grouped = true; widgetController.setBoardGrouped(true) } }
                    }
                }
                BoardButton {
                    glyph: "sparkle"
                    text: root.cozy ? "Cozy" : "Clean"
                    selected: root.cozy
                    onClicked: { root.cozy = !root.cozy; widgetController.setBoardCozy(root.cozy) }
                }
                BoardButton {
                    glyph: "settings"
                    Accessible.name: "Board appearance"
                    onClicked: appearanceMenu.open()
                    Controls.Menu {
                        id: appearanceMenu
                        Controls.Menu {
                            id: materialMenu
                            title: "Board material"
                            Instantiator {
                                model: ["Cork", "Paper", "Neutral"]
                                delegate: Controls.MenuItem {
                                    required property string modelData
                                    text: modelData; checkable: true; checked: root.material === modelData.toLowerCase()
                                    onTriggered: { root.material = modelData.toLowerCase(); widgetController.setBoardMaterial(root.material) }
                                }
                                onObjectAdded: (i, item) => materialMenu.insertItem(i, item)
                                onObjectRemoved: (i, item) => materialMenu.removeItem(item)
                            }
                        }
                        Controls.Menu {
                            id: frameMenu
                            title: "Frame"
                            Instantiator {
                                model: ["Light oak", "Walnut", "Neutral"]
                                delegate: Controls.MenuItem {
                                    required property int index
                                    required property string modelData
                                    readonly property string frameId: ["oak", "walnut", "neutral"][index]
                                    text: modelData; checkable: true; checked: root.frame === frameId
                                    onTriggered: { root.frame = frameId; widgetController.setBoardFrame(frameId) }
                                }
                                onObjectAdded: (i, item) => frameMenu.insertItem(i, item)
                                onObjectRemoved: (i, item) => frameMenu.removeItem(item)
                            }
                        }
                        Controls.MenuItem { text: "Place decoration"; onTriggered: stickerPicker.begin("") }
                        Controls.MenuItem { text: "Appearance Studio"; onTriggered: widgetController.showAppearance() }
                    }
                }
                BoardButton { glyph: "close"; Accessible.name: "Hide Focus Board"; onClicked: root.Window.window.hide() }
            }
        }

        Rectangle {
            Layout.fillWidth: true; Layout.fillHeight: true; radius: 6
            color: !root.cozy || root.material === "neutral" ? (root.dark ? "#3b3834" : "#eae3d6")
                : root.material === "paper" ? (root.dark ? "#4d4036" : "#f4e6ce") : (root.dark ? "#634b39" : "#d8b58b")
            Image {
                anchors.fill: parent; anchors.margins: 2
                visible: root.cozy && root.material === "cork"
                source: "../images/corkboard/cork-soft.png"; fillMode: Image.Tile
                opacity: root.dark ? 0.26 : 0.53
            }
            SeasonalMotif { anchors.fill: parent; tokens: boardTheme; intensity: root.seasonalSettings.intensity; visible: root.cozy && !!boardTheme.seasonal.motif }
            Image {
                anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 5
                width: 65; height: 65; rotation: -12; opacity: 0.58
                visible: root.cozy; source: root.stickerUrl("leaves"); fillMode: Image.PreserveAspectFit
            }
            Image {
                anchors.bottom: parent.bottom; anchors.right: parent.right; anchors.margins: 7
                width: 68; height: 64; opacity: 0.72
                visible: root.cozy && root.seasonalSettings.intensity === "festive"
                source: root.stickerUrl(boardTheme.seasonal.sticker ?? "cat-plant"); fillMode: Image.PreserveAspectFit
            }
            Column {
                anchors.centerIn: parent; spacing: 8
                visible: !root.cards.length && !root.decorations.length
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 89; height: 78; visible: root.cozy
                    source: root.stickerUrl(boardTheme.seasonal.sticker ?? "cat-nap")
                    fillMode: Image.PreserveAspectFit
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Pin a note to start"; color: root.dark ? "#ffecd9" : "#533529"; font.weight: Font.DemiBold }
            }
            Controls.ScrollView {
                id: scroll
                anchors.fill: parent; anchors.margins: 2; clip: true
                contentWidth: root.canvasWidth
                contentHeight: root.canvasHeight
                Item {
                    id: canvas
                    width: root.canvasWidth
                    height: root.canvasHeight
                    Repeater {
                        model: root.grouped ? root.notes : []
                        delegate: Text {
                            required property var modelData
                            x: 19; y: modelData.y
                            text: modelData.category.name
                            textFormat: Text.PlainText
                            color: "#fff5e8"
                            style: Text.Outline; styleColor: "#75503a"
                            font.pixelSize: 17; font.weight: Font.DemiBold
                        }
                    }
                    Repeater {
                        model: root.decorations
                        delegate: Item {
                            id: decoration
                            required property var modelData
                            property point offset: Qt.point(0, 0)
                            x: modelData.x + offset.x; y: modelData.y + offset.y
                            width: 68; height: 68
                            Image { anchors.fill: parent; source: root.stickerUrl(decoration.modelData.sticker); fillMode: Image.PreserveAspectFit }
                            HoverHandler { cursorShape: Qt.OpenHandCursor }
                            DragHandler {
                                id: decorationDrag; target: null
                                onActiveTranslationChanged: if (active) decoration.offset = Qt.point(
                                    Math.max(-decoration.modelData.x, activeTranslation.x),
                                    Math.max(-decoration.modelData.y, activeTranslation.y))
                                onActiveChanged: if (!active && (decoration.offset.x || decoration.offset.y)) {
                                    const position = {x: decoration.x, y: decoration.y}
                                    decoration.offset = Qt.point(0, 0)
                                    root.updateDecoration(decoration.modelData.id, position)
                                }
                                onCanceled: decoration.offset = Qt.point(0, 0)
                            }
                            TapHandler { acceptedButtons: Qt.RightButton; onTapped: decorationMenu.open() }
                            Controls.Menu {
                                id: decorationMenu
                                Controls.MenuItem { text: "Change decoration"; onTriggered: stickerPicker.begin("", decoration.modelData.id) }
                                Controls.MenuItem { text: "Remove decoration"; onTriggered: root.updateDecoration(decoration.modelData.id, null) }
                            }
                        }
                    }
                    Repeater {
                        id: noteRepeater
                        model: root.cards
                        delegate: Rectangle {
                            id: note
                            required property var modelData
                            readonly property var task: modelData.task
                            readonly property var meta: root.info(task.id)
                            readonly property var occurrence: root.recurring.get(task.id)
                            readonly property var category: root.categories.find(c => c.id === task.categoryId)
                            readonly property string sticker: meta.sticker ?? ({code: "code-laptop", university: "university", sport: "sport", daily: "star"})[task.categoryId] ?? ""
                            readonly property bool fastening: sticker.startsWith("pin-") || sticker === "washi-pink"
                            readonly property var posterEvent: occurrence ?? root.todayEvents.find(event => event.taskId === task.id && !!event.poster)
                            readonly property string poster: Posters.source(widgetController, posterEvent, task)
                            property point offset: Qt.point(0, 0)
                            property size growth: Qt.size(0, 0)
                            x: modelData.x + offset.x
                            y: modelData.y + offset.y
                            width: modelData.w + growth.width
                            height: modelData.h + growth.height
                            z: move.active || grip.active ? root.highestZ + 1 : meta.z ?? 0
                            radius: 5
                            color: meta.color || root.paper[({daily: 0, university: 1, sport: 2, code: 4})[task.categoryId]
                                ?? Math.max(0, root.categories.findIndex(item => item.id === task.categoryId)) % root.paper.length]
                            border.color: Qt.darker(color, 1.12)

                            Rectangle {
                                x: 3; y: 5; z: -1; width: parent.width; height: parent.height
                                radius: 6; color: "#5445291e"
                            }
                            Item {
                                width: parent.width; height: 25
                                HoverHandler { cursorShape: root.grouped ? Qt.ArrowCursor : Qt.OpenHandCursor }
                                DragHandler {
                                    id: move; target: null; enabled: !root.grouped
                                    onActiveTranslationChanged: if (active)
                                        note.offset = Qt.point(Math.max(-note.modelData.x + 2, activeTranslation.x),
                                                               Math.max(-note.modelData.y + 8, activeTranslation.y))
                                    onActiveChanged: if (!active && (note.offset.x || note.offset.y)) {
                                        const position = {x: note.x, y: note.y, z: ++root.highestZ}
                                        note.offset = Qt.point(0, 0)
                                        root.save(note.task.id, position)
                                    }
                                    onCanceled: note.offset = Qt.point(0, 0)
                                }
                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter; y: -11
                                    width: note.sticker === "washi-pink" ? 65 : 29; height: 31
                                    visible: root.cozy
                                    source: root.stickerUrl(note.fastening ? note.sticker : "pin-red")
                                    fillMode: Image.PreserveAspectFit
                                }
                            }
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 9; anchors.topMargin: 24; anchors.bottomMargin: 16
                                spacing: 3
                                RowLayout {
                                    Layout.fillWidth: true
                                    Controls.CheckBox {
                                        id: check
                                        implicitWidth: 26; implicitHeight: 28
                                        padding: 2
                                        indicator: Rectangle {
                                            x: check.leftPadding; anchors.verticalCenter: parent.verticalCenter
                                            width: 18; height: 18; radius: 4
                                            color: check.checked ? "#7a53a3" : "#fff9ed"
                                            opacity: check.enabled ? 1 : 0.55
                                            border.color: check.visualFocus ? "#61388c" : "#a68b83"
                                            Text {
                                                anchors.centerIn: parent
                                                visible: check.checked; text: "✓"; color: "white"; font.bold: true
                                            }
                                        }
                                        checked: root.recurring.has(note.task.id) ? !!note.occurrence?.done : note.task.status === "Done"
                                        enabled: !root.recurring.has(note.task.id) || !!note.occurrence
                                        Accessible.name: (checked ? "Reopen " : "Complete ") + note.task.title
                                        onClicked: root.status(note.task, checked)
                                    }
                                    Text {
                                        Layout.fillWidth: true; text: note.task.title; textFormat: Text.PlainText
                                        color: "#402e28"; font.bold: true; font.pixelSize: 13; font.strikeout: check.checked
                                        elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap
                                    }
                                    BoardButton { glyph: "more"; Accessible.name: "Note options"; onClicked: noteMenu.open() }
                                }
                                Text {
                                    Layout.fillWidth: true; textFormat: Text.PlainText
                                    text: (note.category?.name ?? "") + (note.occurrence ? " · " + root.eventLabel(note.occurrence) + " ↻"
                                        : note.task.dueDate ? " · " + note.task.dueDate : "")
                                    color: "#6c4a3c"; font.pixelSize: 11; elide: Text.ElideRight
                                }
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    Text {
                                        Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                                        text: note.task.description || ""; textFormat: Text.PlainText; color: "#604939"
                                        font.pixelSize: 12; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 3
                                    }
                                    Polaroid {
                                        visible: !!note.poster
                                        Layout.preferredWidth: 57; Layout.preferredHeight: 59
                                        url: note.poster; caption: note.task.title
                                    }
                                }
                            }
                            Image {
                                anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4
                                width: 30; height: 25; fillMode: Image.PreserveAspectFit
                                visible: root.cozy && !!note.sticker && !note.fastening
                                source: visible ? root.stickerUrl(note.sticker) : ""
                            }
                            Item {
                                anchors.right: parent.right; anchors.bottom: parent.bottom
                                width: 20; height: 20
                                Glyph { anchors.centerIn: parent; width: 12; height: 12; name: "resize"; tint: "#936e58"; visible: resizeHover.hovered || grip.active }
                                HoverHandler { id: resizeHover; cursorShape: Qt.SizeFDiagCursor }
                                DragHandler {
                                    id: grip; target: null
                                    onActiveTranslationChanged: if (active)
                                        note.growth = Qt.size(Math.max(154 - note.modelData.w, activeTranslation.x),
                                                              Math.max(144 - note.modelData.h, activeTranslation.y))
                                    onActiveChanged: if (!active && (note.growth.width || note.growth.height)) {
                                        const size = {width: note.width, height: note.height, z: ++root.highestZ}
                                        note.growth = Qt.size(0, 0)
                                        root.save(note.task.id, size)
                                    }
                                    onCanceled: note.growth = Qt.size(0, 0)
                                }
                            }
                            Controls.Menu {
                                id: noteMenu
                                Controls.MenuItem { text: "Unpin"; onTriggered: root.save(note.task.id, {pinned: false}) }
                                Controls.MenuItem {
                                    text: "Choose sticker…"
                                    onTriggered: stickerPicker.begin(note.task.id)
                                }
                                Controls.Menu {
                                    id: paperMenu
                                    title: "Paper color"
                                    Instantiator {
                                        model: ["Butter", "Rose", "Sage", "Sky", "Lavender"]
                                        delegate: Controls.MenuItem {
                                            required property int index
                                            required property string modelData
                                            text: modelData
                                            onTriggered: root.save(note.task.id, {color: root.paper[index]})
                                        }
                                        onObjectAdded: (index, object) => paperMenu.insertItem(index, object)
                                        onObjectRemoved: (index, object) => paperMenu.removeItem(object)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Polaroid {
                visible: !!root.highlight
                Layout.preferredWidth: 53; Layout.preferredHeight: 48
                url: root.highlight?.url ?? ""; caption: root.highlight?.task.title ?? ""
            }
            ColumnLayout {
                visible: !!root.highlight
                Layout.preferredWidth: 128; Layout.minimumWidth: 65
                spacing: 1
                Text { text: "Today · " + (root.highlight ? root.eventLabel(root.highlight.event) : ""); color: root.dark ? "#fff1d8" : "#43291d"; font.pixelSize: 11 }
                Text { Layout.fillWidth: true; text: root.highlight?.task.title ?? ""; textFormat: Text.PlainText; color: root.dark ? "#fff7e9" : "#392319"; font.bold: true; elide: Text.ElideRight }
            }
            Controls.TextField {
                id: quick
                placeholderText: "Quick add a note\u2026"
                Layout.fillWidth: true; Layout.minimumWidth: 100
                implicitHeight: 32; leftPadding: 34
                color: root.ink; placeholderTextColor: root.muted
                maximumLength: Tasks.titleLimit; onAccepted: root.addTask()
                background: Rectangle {
                    radius: 16; color: root.trim
                    border.color: quick.activeFocus ? "#879451" : Qt.lighter(root.color, 1.5)
                    Glyph { x: 11; anchors.verticalCenter: parent.verticalCenter; width: 15; height: 15; name: "pencil"; tint: root.muted }
                }
            }
            BoardButton { glyph: "plus"; text: "Add"; selected: true; enabled: !!quick.text.trim(); onClicked: root.addTask() }
            BoardButton { text: "Arrange"; visible: !root.grouped && root.cards.length > 1; onClicked: root.arrange() }
        }
    }

    component BoardButton: Controls.Button {
        id: button
        property string glyph: ""
        property bool primary: false
        property bool selected: false
        readonly property color ink: primary || selected ? "#ffffff" : root.ink
        implicitWidth: contentItem.implicitWidth + (text ? 18 : 14)
        implicitHeight: 28
        horizontalPadding: text ? 9 : 7
        contentItem: Row {
            spacing: 4
            Glyph {
                width: 13; height: 13; anchors.verticalCenter: parent.verticalCenter
                visible: !!button.glyph; name: button.glyph; tint: button.ink
            }
            Text {
                visible: !!button.text; anchors.verticalCenter: parent.verticalCenter
                text: button.text; color: button.ink; font.pixelSize: 11; font.weight: Font.DemiBold
            }
        }
        background: Rectangle {
            radius: height / 2
            opacity: button.enabled ? 1 : 0.52
            color: button.primary ? (button.down || button.hovered ? "#9b462d" : "#af5337")
                : button.selected ? (button.down || button.hovered ? "#556137" : "#657241")
                : root.dark ? (button.down || button.hovered ? "#725142" : "#5b4439")
                : (button.down || button.hovered ? "#ead3b6" : "#f8ead6")
            border.color: button.visualFocus ? "#9571be" : "transparent"
        }
    }

    component Polaroid: Controls.AbstractButton {
        id: photo
        required property string url
        required property string caption
        Accessible.name: "Preview poster for " + caption
        onClicked: root.preview(url, caption)
        background: Rectangle { radius: 2; color: "#fff8eb"; border.color: "#d8c1ab" }
        contentItem: Image {
            source: photo.url; asynchronous: true; fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(128, 128)
        }
        leftPadding: 4; rightPadding: 4; topPadding: 4; bottomPadding: 8
        Image {
            anchors.horizontalCenter: parent.horizontalCenter; y: -8
            width: 21; height: 18; visible: root.cozy
            source: root.stickerUrl("pin-gold"); fillMode: Image.PreserveAspectFit
        }
    }
    Controls.Dialog {
        id: posterPreview
        parent: Controls.Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(root.width - 30, 550); height: Math.min(root.height - 30, 560)
        standardButtons: Controls.Dialog.Close
        contentItem: Image { id: previewImage; fillMode: Image.PreserveAspectFit; asynchronous: true }
    }
    Controls.Dialog {
        id: stickerPicker
        property string noteId
        property string decorationId
        function begin(id, decoration) {
            noteId = id
            decorationId = decoration ?? ""
            stickerFilter.currentIndex = 0
            stickerGrid.contentY = 0
            open()
        }
        parent: Controls.Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(root.width - 22, 405)
        height: Math.min(root.height - 22, 395)
        title: noteId ? "Note sticker" : decorationId ? "Change decoration" : "Place decoration"
        contentItem: ColumnLayout {
            Controls.ComboBox {
                id: stickerFilter
                Layout.fillWidth: true
                model: ["All", "Cats", "Stationery", "Study", "Productivity", "Nature", "Cozy"]
                Accessible.name: "Sticker category"
                onActivated: stickerGrid.contentY = 0
            }
            GridView {
                id: stickerGrid
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                cellWidth: 54; cellHeight: 53
                model: Stickers.entries(stickerFilter.currentText)
                Controls.ScrollBar.vertical: Controls.ScrollBar {}
                delegate: Controls.ToolButton {
                    id: choice
                    required property string modelData
                    width: 52; height: 51; padding: 5
                    checked: !!stickerPicker.noteId && root.info(stickerPicker.noteId).sticker === modelData
                    Accessible.name: modelData.replace(/-/g, " ")
                    Controls.ToolTip.visible: hovered; Controls.ToolTip.text: Accessible.name
                    contentItem: Image { source: root.stickerUrl(choice.modelData); fillMode: Image.PreserveAspectFit }
                    onClicked: {
                        if (stickerPicker.noteId) root.save(stickerPicker.noteId, {sticker: modelData})
                        else if (stickerPicker.decorationId) root.updateDecoration(stickerPicker.decorationId, {sticker: modelData})
                        else root.placeSticker(modelData)
                        stickerPicker.close()
                    }
                }
            }
            RowLayout {
                visible: !!stickerPicker.noteId
                BoardButton { text: "Remove"; onClicked: { root.save(stickerPicker.noteId, {sticker: ""}); stickerPicker.close() } }
                BoardButton {
                    text: "Reset"
                    onClicked: {
                        const note = root.info(stickerPicker.noteId)
                        delete note.sticker
                        widgetController.saveBoardNote(stickerPicker.noteId, note)
                        root.refresh++
                        stickerPicker.close()
                    }
                }
            }
        }
    }
    WindowResize { anchors.fill: parent }
}
