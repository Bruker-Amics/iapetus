// StatusIndicator.qml -- Green/amber/red connection status indicator.
// Color-coded: green=connected, amber=warning, red=disconnected.

import QtQuick
import QtQuick.Layouts

RowLayout {
    id: statusIndicator
    spacing: 4

    property string label: ""
    property string state: "disconnected"  // "connected", "warning", "disconnected"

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

    Text {
        text: statusIndicator.label
        font.pixelSize: 12
        color: "#ccc"
    }
}
