// DurationSpinner.qml -- Duration input with +/- buttons.
// Allows operator to set measurement duration in seconds.
// No keyboard required; uses touch-friendly increment/decrement buttons.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: durationSpinner
    spacing: 4

    property int value: 10
    property int minimum: 5
    property int maximum: 120
    property int step: 5

    Button {
        text: "-"
        implicitWidth: 48
        implicitHeight: 48
        font.pixelSize: 20
        onClicked: {
            if (durationSpinner.value > durationSpinner.minimum) {
                durationSpinner.value -= durationSpinner.step
            }
        }
    }

    Label {
        text: durationSpinner.value + "s"
        font.pixelSize: 16
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        Layout.preferredWidth: 60
        Layout.alignment: Qt.AlignVCenter
    }

    Button {
        text: "+"
        implicitWidth: 48
        implicitHeight: 48
        font.pixelSize: 20
        onClicked: {
            if (durationSpinner.value < durationSpinner.maximum) {
                durationSpinner.value += durationSpinner.step
            }
        }
    }
}
