import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// DurationSpinner.qml -- Duration input with +/- buttons.
// Allows operator to set measurement duration in seconds.
// No keyboard required; uses touch-friendly increment/decrement buttons.

RowLayout {
    id: durationSpinner
    spacing: 4

    property int value: 10
    property int minimum: 1
    property int maximum: 120
    property int step: 5

    Button {
        implicitWidth: 48
        implicitHeight: 48
        flat: true
        onClicked: {
            if (durationSpinner.value > durationSpinner.minimum) {
                durationSpinner.value -= durationSpinner.step
            }
        }

        background: Rectangle {
            radius: 4
            color: Material.theme === Material.Dark ? "#333333" : "#dddddd"
            border.color: Material.dividerColor
        }

        contentItem: Label {
            text: "\u2212"
            font.pixelSize: 28
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    TextField {
        id: durationField
        text: durationSpinner.value + "s"
        font.pixelSize: 16
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        Layout.preferredWidth: 70
        Layout.alignment: Qt.AlignVCenter
        implicitHeight: 48
        validator: IntValidator { bottom: durationSpinner.minimum; top: durationSpinner.maximum }
        inputMethodHints: Qt.ImhDigitsOnly
        selectByMouse: true

        // When user clicks in, select all and show raw number
        onActiveFocusChanged: {
            if (activeFocus) {
                text = durationSpinner.value.toString()
                selectAll()
            } else {
                // On focus lost, parse and apply
                var parsed = parseInt(text)
                if (!isNaN(parsed)) {
                    durationSpinner.value = Math.max(durationSpinner.minimum,
                                                     Math.min(durationSpinner.maximum, parsed))
                }
                text = durationSpinner.value + "s"
            }
        }

        Keys.onReturnPressed: {
            var parsed = parseInt(text)
            if (!isNaN(parsed)) {
                durationSpinner.value = Math.max(durationSpinner.minimum,
                                                 Math.min(durationSpinner.maximum, parsed))
            }
            text = durationSpinner.value + "s"
            focus = false
        }
    }

    Button {
        implicitWidth: 48
        implicitHeight: 48
        flat: true
        onClicked: {
            if (durationSpinner.value < durationSpinner.maximum) {
                durationSpinner.value += durationSpinner.step
            }
        }

        background: Rectangle {
            radius: 4
            color: Material.theme === Material.Dark ? "#333333" : "#dddddd"
            border.color: Material.dividerColor
        }

        contentItem: Label {
            text: "+"
            font.pixelSize: 28
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
