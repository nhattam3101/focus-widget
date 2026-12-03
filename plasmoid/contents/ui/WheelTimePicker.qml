pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "CalendarDates.js" as Dates

ColumnLayout {
    id: picker
    required property Theme tokens
    property int minute: 540
    property bool showSlider: false
    property bool initialized: false
    property bool syncing: false
    signal chosen(int value)
    spacing: 5

    function sync() {
        syncing = true
        const nearest = Math.min(1425, Math.round(minute / 15) * 15)
        hours.currentIndex = Math.floor(nearest / 60)
        quarters.currentIndex = (nearest % 60) / 15
        syncing = false
    }
    function commit() {
        if (initialized && !syncing && hours.currentIndex >= 0 && quarters.currentIndex >= 0)
            chosen(hours.currentIndex * 60 + quarters.currentIndex * 15)
    }
    Component.onCompleted: {
        sync()
        initialized = true
    }
    onMinuteChanged: sync()

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Text {
            Layout.fillWidth: true
            text: Dates.timeText(picker.minute)
            color: picker.tokens.ink
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
        Text {
            visible: picker.minute % 15 !== 0
            text: "Saved time"
            color: picker.tokens.secondary
            font.pixelSize: 11
        }
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 84
        radius: 12
        color: picker.tokens.secondarySurface
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 5
            height: 27
            radius: 8
            color: picker.tokens.surface
        }
        RowLayout {
            anchors.fill: parent
            spacing: 2
            Wheel {
                id: hours
                objectName: picker.objectName + "/hours"
                model: 24
                Accessible.name: "Hours"
                multiplier: 1
            }
            Text { text: ":"; color: picker.tokens.secondary; font.pixelSize: 16 }
            Wheel {
                id: quarters
                objectName: picker.objectName + "/minutes"
                model: 4
                Accessible.name: "Minutes"
                multiplier: 15
            }
        }
    }

    Controls.Slider {
        id: slider
        objectName: picker.objectName + "/slider"
        visible: picker.showSlider
        Layout.fillWidth: true
        implicitHeight: 24
        from: 0
        to: 95
        stepSize: 1
        snapMode: Controls.Slider.SnapAlways
        value: Math.round(picker.minute / 15)
        onMoved: picker.chosen(Math.round(value) * 15)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                picker.chosen(event.key === Qt.Key_Home ? 0 : 1425)
                event.accepted = true
            }
        }
        Accessible.name: "Time slider, " + Dates.timeText(picker.minute)
        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - 2
            width: slider.availableWidth
            height: 4
            radius: 2
            color: picker.tokens.border
            Rectangle {
                width: parent.width * slider.visualPosition
                height: parent.height
                radius: 2
                color: picker.tokens.accentFill
            }
        }
        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + (slider.availableHeight - height) / 2
            implicitWidth: 15; implicitHeight: 15
            radius: width / 2
            color: picker.tokens.surface
            border.color: picker.tokens.accent
            border.width: slider.visualFocus || slider.pressed ? 2 : 1
        }
    }

    component Wheel: Controls.Tumbler {
        id: wheel
        required property int multiplier
        Layout.fillWidth: true
        Layout.fillHeight: true
        visibleItemCount: 3
        wrap: true
        focusPolicy: Qt.StrongFocus
        onCurrentIndexChanged: picker.commit()
        function adjust(direction) {
            currentIndex = (currentIndex + direction + count) % count
        }
        Keys.onUpPressed: wheel.adjust(-1)
        Keys.onDownPressed: wheel.adjust(1)
        WheelHandler {
            target: null
            onWheel: event => {
                const delta = event.angleDelta.y || event.pixelDelta.y
                if (delta > 0) wheel.adjust(-1)
                if (delta < 0) wheel.adjust(1)
                event.accepted = delta !== 0
            }
        }
        background: Rectangle {
            radius: 10
            color: "transparent"
            border.color: wheel.visualFocus ? picker.tokens.accent : "transparent"
        }
        delegate: Text {
            id: valueLabel
            required property int index
            text: Dates.pad(index * wheel.multiplier)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: index === wheel.currentIndex ? picker.tokens.ink : picker.tokens.muted
            font.weight: index === wheel.currentIndex ? Font.DemiBold : Font.Normal
            font.pixelSize: index === wheel.currentIndex ? 17 : 13
            TapHandler {
                onTapped: {
                    wheel.forceActiveFocus()
                    if (wheel.currentIndex === valueLabel.index)
                        picker.commit()
                    else
                        wheel.currentIndex = valueLabel.index
                }
            }
        }
    }
}
