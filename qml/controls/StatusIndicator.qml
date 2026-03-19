import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// StatusIndicator.qml -- Green/amber/red connection status indicator.
// Color-coded: green=connected, amber=warning, red=disconnected.

RowLayout {
    id: statusIndicator
    spacing: 4

    property string label: ""
    property string state: "disconnected"  // "connected", "warning", "disconnected"
    property color textColor: "#ffffff"

    Rectangle {
        width: 12
        height: 12
        radius: 6
        color: {
            switch (statusIndicator.state) {
            case "connected": return "#4CAF50"   // Green
            case "warning":   return "#FF9800"   // Amber
            default:          return "#f44336"    // Red
            }
        }
    }

    Label {
        text: statusIndicator.label
        font.pixelSize: 12
        color: statusIndicator.textColor
    }
}
