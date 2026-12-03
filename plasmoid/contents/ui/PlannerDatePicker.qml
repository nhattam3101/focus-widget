pragma ComponentBehavior: Bound
import QtQuick
import "CalendarDates.js" as Dates

UiButton {
    id: selector
    required property string day
    property Item popupParent: selector
    property string caption: "Date"
    signal chosen(string day)

    text: day ? Qt.formatDate(Dates.dayDate(day), "d MMM yyyy") : caption
    leadingGlyph: "calendar"
    tooltip: caption + ", " + text
    controlHeight: 34
    onClicked: popup.begin(day)

    PlannerDateDialog {
        id: popup
        parent: selector.popupParent
        tokens: selector.tokens
        confirmSelection: false
        onChosen: day => selector.chosen(day)
    }
}
