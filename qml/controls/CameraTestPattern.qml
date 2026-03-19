import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// CameraTestPattern.qml -- Simulated camera feed with color bars and label overlay.
// Used as a placeholder in camera preview areas when no real feed is available.

Rectangle {
    id: testPattern
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    property string label: "Camera"
    property bool live: false     // Show blinking LIVE indicator
    property bool captured: false // Show green CAPTURED badge

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            var ctx = getContext("2d")
            var w = width, h = height
            ctx.clearRect(0, 0, w, h)

            // SMPTE-style color bars (top 70%)
            var barColors = ["#c0c0c0", "#c0c000", "#00c0c0", "#00c000", "#c000c0", "#c00000", "#0000c0"]
            var barW = w / barColors.length
            var barH = h * 0.7
            for (var i = 0; i < barColors.length; i++) {
                ctx.fillStyle = barColors[i]
                ctx.fillRect(i * barW, 0, barW + 1, barH)
            }

            // Bottom strip: gradient ramp (30%)
            var rampY = barH
            var rampH = h - barH

            // Dark-to-light grey ramp
            for (var x = 0; x < w; x++) {
                var v = Math.floor((x / w) * 255)
                ctx.fillStyle = "rgb(" + v + "," + v + "," + v + ")"
                ctx.fillRect(x, rampY, 1, rampH * 0.5)
            }

            // Thin black/white checkerboard for focus reference
            var checkY = rampY + rampH * 0.5
            var checkH = rampH * 0.5
            var checkSize = Math.max(4, Math.floor(w / 40))
            for (var cx = 0; cx < w; cx += checkSize) {
                for (var cy = checkY; cy < checkY + checkH; cy += checkSize) {
                    var col = Math.floor(cx / checkSize)
                    var row = Math.floor((cy - checkY) / checkSize)
                    ctx.fillStyle = (col + row) % 2 === 0 ? "#ffffff" : "#000000"
                    ctx.fillRect(cx, cy, checkSize, checkSize)
                }
            }
        }

        Component.onCompleted: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    // Semi-transparent label overlay
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 20
        color: Qt.rgba(0, 0, 0, 0.6)

        Label {
            anchors.centerIn: parent
            text: testPattern.label
            font.pixelSize: 10
            font.bold: true
            color: "#ffffff"
        }
    }

    // LIVE indicator (top-left, blinks)
    Row {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 4
        spacing: 3
        visible: testPattern.live

        Rectangle {
            width: 6; height: 6; radius: 3
            color: "#f44336"
            anchors.verticalCenter: parent.verticalCenter

            SequentialAnimation on opacity {
                running: testPattern.live
                loops: Animation.Infinite
                NumberAnimation { to: 0.2; duration: 600 }
                NumberAnimation { to: 1.0; duration: 600 }
            }
        }

        Label {
            text: "LIVE"
            font.pixelSize: 8
            font.bold: true
            color: "#f44336"
        }
    }

    // CAPTURED badge (top-right)
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 4
        width: capLabel.implicitWidth + 8
        height: 14
        radius: 3
        color: "#4CAF50"
        visible: testPattern.captured

        Label {
            id: capLabel
            anchors.centerIn: parent
            text: "CAPTURED"
            font.pixelSize: 7
            font.bold: true
            color: "#ffffff"
        }
    }
}
