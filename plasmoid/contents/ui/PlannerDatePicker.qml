pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "CalendarDates.js" as Dates

UiButton {
    id: selector
    required property string day
    property var popupParent: selector
    property string caption: "Date"
    signal chosen(string day)
    text: day ? Qt.formatDate(Dates.dayDate(day), "d MMM yyyy") : caption
    leadingGlyph: "calendar"
    tooltip: caption + ", " + text
    controlHeight: 34

    onClicked: {
        popup.month = (selector.day || Dates.dayKey(new Date())).slice(0, 7) + "-01"
        popup.open()
    }
    Controls.Popup {
        id: popup
        property string month: ""
        parent: selector.popupParent
        anchors.centerIn: parent
        width: Math.min(280, parent ? parent.width - 8 : 280)
        padding: 7
        modal: true
        dim: false
        focus: true
        readonly property string start: month ? Dates.monday(month) : Dates.monday(Dates.dayKey(new Date()))

        function moveMonth(offset) {
            const date = Dates.dayDate(month)
            date.setMonth(date.getMonth() + offset)
            month = Dates.dayKey(date)
        }
        background: Rectangle {
            radius: 15
            color: selector.tokens.surface
            border.color: selector.tokens.border
        }
        contentItem: ColumnLayout {
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                UiButton {
                    tokens: selector.tokens; glyph: "previous"; tooltip: "Previous month"; controlHeight: 25
                    onClicked: popup.moveMonth(-1)
                }
                Text {
                    Layout.fillWidth: true
                    text: popup.month ? Qt.formatDate(Dates.dayDate(popup.month), "MMM yyyy") : ""
                    horizontalAlignment: Text.AlignHCenter
                    font.weight: Font.DemiBold
                    color: selector.tokens.ink
                }
                UiButton {
                    tokens: selector.tokens; glyph: "next"; tooltip: "Next month"; controlHeight: 25
                    onClicked: popup.moveMonth(1)
                }
            }
            GridLayout {
                objectName: "plannerDateGrid"
                columns: 7
                Layout.fillWidth: true
                columnSpacing: 0
                rowSpacing: 1
                Repeater {
                    model: 7
                    Text {
                        required property int index
                        Layout.fillWidth: true
                        text: Qt.formatDate(Dates.dayDate(Dates.addDays(popup.start, index)), "ddd").slice(0, 2)
                        color: selector.tokens.secondary
                        font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
                Repeater {
                    model: 42
                    UiButton {
                        required property int index
                        readonly property string key: Dates.addDays(popup.start, index)
                        objectName: "calendarDate/" + key
                        tokens: selector.tokens
                        Layout.fillWidth: true
                        Layout.minimumWidth: 20
                        text: String(Number(key.slice(-2)))
                        variant: "ghost"
                        controlHeight: 24
                        checked: key === selector.day
                        opacity: key.slice(0, 7) === popup.month.slice(0, 7) ? 1 : 0.56
                        tooltip: Qt.formatDate(Dates.dayDate(key), "dddd d MMM yyyy")
                        onClicked: {
                            selector.chosen(key)
                            popup.close()
                        }
                    }
                }
            }
            UiButton {
                tokens: selector.tokens
                objectName: "pickerToday"
                text: "Today"
                Layout.alignment: Qt.AlignHCenter
                controlHeight: 25
                onClicked: {
                    selector.chosen(Dates.dayKey(new Date()))
                    popup.close()
                }
            }
        }
    }
}
