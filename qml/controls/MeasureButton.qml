// MeasureButton.qml -- Touch-friendly measurement trigger button.
// Minimum 48x48 px touch target. Disabled when system is not IDLE.

import QtQuick
import QtQuick.Controls

Button {
    id: measureButton
    text: "MEASURE"
    font.pixelSize: 16
    font.bold: true

    // Minimum touch target size per spec
    implicitWidth: Math.max(120, contentItem.implicitWidth + 24)
    implicitHeight: Math.max(48, contentItem.implicitHeight + 16)

    background: Rectangle {
        color: measureButton.enabled
               ? (measureButton.pressed ? "#1565C0" : "#1976D2")
               : "#555"
        radius: 4
    }

    contentItem: Text {
        text: measureButton.text
        font: measureButton.font
        color: measureButton.enabled ? "white" : "#888"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
