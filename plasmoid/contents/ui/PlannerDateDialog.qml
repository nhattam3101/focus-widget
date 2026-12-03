pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "CalendarDates.js" as Dates
import "Tasks.js" as Tasks

Controls.Popup {
    id: picker

    required property Theme tokens
    property string title: "Choose date"
    property bool confirmSelection: true
    property string today: Dates.dayKey(new Date())
    property string selectedDay: today
    property string month: today.slice(0, 7) + "-01"
    readonly property string firstCell: Dates.monday(month)
    readonly property int monthIndex: Number(month.slice(5, 7)) - 1
    readonly property int year: Number(month.slice(0, 4))
    readonly property bool compact: height < 320 || width < 275
    signal chosen(string day)

    anchors.centerIn: parent
    modal: true
    dim: false
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape
    padding: compact ? 7 : 11
    width: Math.min(340, parent ? parent.width - 10 : 340)
    height: Math.min(confirmSelection ? 349 : 267, parent ? parent.height - 8 : 349)
    onOpened: monthGrid.forceActiveFocus()

    function begin(day) {
        select(day || today)
        open()
    }

    function select(day) {
        if (!day || !Tasks.validDate(day))
            return
        selectedDay = day
        month = day.slice(0, 7) + "-01"
    }

    function go() {
        chosen(selectedDay)
        close()
    }

    function shiftMonth(key, offset) {
        const date = Dates.dayDate(key)
        const day = date.getDate()
        date.setDate(1)
        date.setMonth(date.getMonth() + offset + 1, 0)
        date.setDate(Math.min(day, date.getDate()))
        return Dates.dayKey(date)
    }

    function browseMonth(offset) {
        const next = shiftMonth(selectedDay, offset)
        if (Tasks.validDate(next))
            select(next)
    }

    function chooseMonth(yearValue, monthValue) {
        select(shiftMonth(selectedDay, (yearValue - year) * 12 + monthValue - monthIndex))
        monthGrid.forceActiveFocus()
    }

    background: Rectangle {
        color: picker.tokens.surface
        border.color: picker.tokens.border
        radius: picker.tokens.cardRadius + 3
    }

    contentItem: ColumnLayout {
        spacing: picker.compact ? 2 : 5

        RowLayout {
            visible: picker.confirmSelection
            Layout.fillWidth: true
            Layout.leftMargin: 3
            spacing: 7
            Glyph {
                name: "calendar"
                tint: picker.tokens.accent
                Layout.preferredWidth: 17
                Layout.preferredHeight: 17
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: picker.title
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: picker.tokens.ink
                }
                Text {
                    objectName: "pickerSelectedDate"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: Qt.formatDate(Dates.dayDate(picker.selectedDay), "dddd, d MMMM yyyy")
                    font.pixelSize: 11
                    color: picker.tokens.secondary
                    wrapMode: Text.WordWrap
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            UiButton {
                objectName: "pickerPreviousMonth"
                tokens: picker.tokens
                glyph: "previous"
                tooltip: "Previous month"
                controlHeight: 24
                onClicked: picker.browseMonth(-1)
            }
            UiDropdown {
                objectName: "pickerMonth"
                tokens: picker.tokens
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: 25
                Accessible.name: "Month"
                model: Array.from({length: 12}, (_, i) => Qt.locale().standaloneMonthName(i, Locale.ShortFormat))
                currentIndex: picker.monthIndex
                onActivated: index => picker.chooseMonth(picker.year, index)
            }
            UiDropdown {
                objectName: "pickerYear"
                tokens: picker.tokens
                Layout.preferredWidth: 66
                Layout.preferredHeight: 25
                Accessible.name: "Year"
                model: 9999
                numericOffset: 1
                currentIndex: picker.year - 1
                displayText: String(picker.year)
                onActivated: index => picker.chooseMonth(index + 1, picker.monthIndex)
            }
            UiButton {
                objectName: "pickerNextMonth"
                tokens: picker.tokens
                glyph: "next"
                tooltip: "Next month"
                controlHeight: 24
                onClicked: picker.browseMonth(1)
            }
        }

        Controls.ScrollView {
            id: gridScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: monthGrid.implicitHeight
            Layout.minimumHeight: 0
            contentWidth: availableWidth
            contentHeight: monthGrid.implicitHeight
            clip: true
            Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

            GridLayout {
                id: monthGrid
                objectName: "plannerDateGrid"
                width: gridScroll.availableWidth
                columns: 7
                columnSpacing: 1
                rowSpacing: 1
                Keys.onLeftPressed: picker.select(Dates.addDays(picker.selectedDay, -1))
                Keys.onRightPressed: picker.select(Dates.addDays(picker.selectedDay, 1))
                Keys.onUpPressed: picker.select(Dates.addDays(picker.selectedDay, -7))
                Keys.onDownPressed: picker.select(Dates.addDays(picker.selectedDay, 7))
                Keys.onReturnPressed: picker.go()
                Keys.onEnterPressed: picker.go()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
                        picker.select(picker.shiftMonth(picker.selectedDay, event.key === Qt.Key_PageUp ? -1 : 1))
                        event.accepted = true
                    }
                }

                Repeater {
                    model: 7
                    Text {
                        required property int index
                        Layout.fillWidth: true
                        text: Qt.formatDate(Dates.dayDate(Dates.addDays(picker.firstCell, index)), "ddd").slice(0, 2)
                        color: picker.tokens.secondary
                        font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
                Repeater {
                    model: 42
                    UiButton {
                        required property int index
                        readonly property string key: Dates.addDays(picker.firstCell, index)
                        visible: key.length === 10 && key > "0000-12-31"
                        objectName: "calendarDate/" + key
                        tokens: picker.tokens
                        Layout.fillWidth: true
                        Layout.preferredWidth: 25
                        Layout.minimumWidth: 18
                        horizontalPadding: 2
                        text: String(Number(key.slice(-2)))
                        variant: key === picker.today ? "neutral" : "ghost"
                        controlHeight: picker.compact ? 20 : 24
                        checked: key === picker.selectedDay
                        labelColor: key === picker.today ? picker.tokens.accent
                            : key.slice(0, 7) === picker.month.slice(0, 7) ? picker.tokens.ink : picker.tokens.muted
                        font.weight: key === picker.today ? Font.Bold : Font.DemiBold
                        tooltip: Qt.formatDate(Dates.dayDate(key), "dddd d MMMM yyyy")
                        onClicked: {
                            picker.select(key)
                            if (picker.confirmSelection)
                                monthGrid.forceActiveFocus()
                            else
                                picker.go()
                        }
                    }
                }
            }
        }

        RowLayout {
            objectName: "dateShortcuts"
            Layout.fillWidth: true
            spacing: 2
            Repeater {
                model: picker.confirmSelection ? ["Today", "Tomorrow", "Next week", "Next month"] : ["Today"]
                UiButton {
                    required property string modelData
                    required property int index
                    tokens: picker.tokens
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    horizontalPadding: 2
                    controlHeight: 23
                    font.pixelSize: picker.compact ? 10 : 11
                    variant: "ghost"
                    text: modelData
                    objectName: index === 0 ? "pickerToday" : "dateShortcut/" + index
                    onClicked: {
                        picker.select(index === 3 ? picker.shiftMonth(picker.today, 1)
                                                 : Dates.addDays(picker.today, [0, 1, 7][index]))
                        if (picker.confirmSelection)
                            monthGrid.forceActiveFocus()
                        else
                            picker.go()
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: picker.confirmSelection
            Item { Layout.fillWidth: true }
            UiButton {
                objectName: "cancelGoToDate"
                tokens: picker.tokens
                text: "Cancel"
                controlHeight: 25
                onClicked: picker.close()
            }
            UiButton {
                objectName: "confirmGoToDate"
                tokens: picker.tokens
                text: "Go to date"
                controlHeight: 25
                variant: "primary"
                onClicked: picker.go()
            }
        }
    }
}
