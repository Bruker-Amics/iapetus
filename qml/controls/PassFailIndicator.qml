import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

// PassFailIndicator.qml -- Large pass/fail indicator with color and pattern.
// Color-blind safe: uses color (green/red) plus diagonal stripe pattern
// to distinguish pass from fail without relying on color alone.
// Shows radiation symbol and warning color when actively measuring.

Rectangle {
    id: pfIndicator

    property bool passing: true
    property bool hasResult: false
    property bool measuring: false

    implicitWidth: 200
    implicitHeight: 120
    radius: 8

    color: {
        if (measuring) return "#E65100"  // Deep amber/orange when measuring
        if (!hasResult) return Material.dialogColor
        return passing ? "#1B5E20" : "#B71C1C"
    }
    border.color: {
        if (measuring) return "#FF9800"  // Bright amber border
        if (!hasResult) return Material.dividerColor
        return passing ? "#4CAF50" : "#f44336"
    }
    border.width: measuring ? 3 : 2

    // Pulsing overlay when measuring
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        visible: pfIndicator.measuring
        color: "transparent"
        border.color: "#FFEB3B"
        border.width: 3

        SequentialAnimation on border.width {
            running: pfIndicator.measuring
            loops: Animation.Infinite
            NumberAnimation { from: 2; to: 5; duration: 600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 5; to: 2; duration: 600; easing.type: Easing.InOutSine }
        }
    }

    // Color-blind safe pattern: diagonal stripes for FAIL
    Canvas {
        anchors.fill: parent
        visible: hasResult && !passing && !pfIndicator.measuring
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.12)
            ctx.lineWidth = 2

            var spacing = 16
            for (var i = -height; i < width + height; i += spacing) {
                ctx.beginPath()
                ctx.moveTo(i, 0)
                ctx.lineTo(i + height, height)
                ctx.stroke()
            }
        }
    }

    // Checkmark pattern overlay for PASS
    Canvas {
        anchors.fill: parent
        visible: hasResult && passing && !pfIndicator.measuring
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.08)
            ctx.lineWidth = 1

            var spacing = 12
            ctx.fillStyle = Qt.rgba(1, 1, 1, 0.1)
            for (var x = spacing; x < width; x += spacing) {
                for (var y = spacing; y < height; y += spacing) {
                    ctx.beginPath()
                    ctx.arc(x, y, 1.5, 0, 2 * Math.PI)
                    ctx.fill()
                }
            }
        }
    }

    // Measuring state: radiation symbol + warning
    Column {
        anchors.centerIn: parent
        spacing: 4
        visible: pfIndicator.measuring

        // Radiation trefoil symbol
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "\u2622"  // Unicode radiation symbol
            font.pixelSize: 56
            color: "#FFEB3B"  // Bright yellow
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "X-RAY ON"
            font.pixelSize: 18
            font.bold: true
            font.letterSpacing: 4
            color: "#FFEB3B"
        }
    }

    // Normal state: PASS/FAIL display
    Column {
        anchors.centerIn: parent
        spacing: 4
        visible: !pfIndicator.measuring

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: {
                if (!pfIndicator.hasResult) return "--"
                return pfIndicator.passing ? "PASS" : "FAIL"
            }
            font.pixelSize: 42
            font.bold: true
            font.letterSpacing: 4
            color: "#ffffff"
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: {
                if (!pfIndicator.hasResult) return "No result"
                return pfIndicator.passing ? "\u2713 Within spec" : "\u2717 Out of spec"
            }
            font.pixelSize: 14
            color: "#ffffff"
            opacity: 0.8
        }
    }
}
