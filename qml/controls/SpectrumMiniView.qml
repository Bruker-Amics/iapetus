import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

// SpectrumMiniView.qml -- Small spectrum preview widget.
// Shows a compact view of the last measurement spectrum.
// Tap to open the full spectrum viewer tab.

Rectangle {
    id: spectrumMiniView
    color: Material.dialogColor
    border.color: Material.dividerColor
    radius: 4

    // Accept spectrum data (a QVariantMap with counts, slope, intercept)
    property var spectrumData: null

    Label {
        anchors.centerIn: parent
        text: "Spectrum Preview"
        opacity: 0.5
        visible: !spectrumData
    }

    // Simple Canvas-based spectrum rendering
    Canvas {
        id: spectrumCanvas
        anchors.fill: parent
        anchors.margins: 4
        visible: spectrumData !== null

        onPaint: {
            if (!spectrumData || !spectrumData.counts) return
            var ctx = getContext("2d")
            var counts = spectrumData.counts
            var w = width
            var h = height

            ctx.clearRect(0, 0, w, h)

            if (counts.length === 0) return

            // Find max counts for Y scaling
            var maxCount = 1
            for (var i = 0; i < counts.length; i++) {
                if (counts[i] > maxCount) maxCount = counts[i]
            }

            // Draw spectrum as a polyline
            ctx.strokeStyle = "#4fc3f7"
            ctx.lineWidth = 1
            ctx.beginPath()

            var step = counts.length / w
            for (var x = 0; x < w; x++) {
                var ch = Math.floor(x * step)
                if (ch >= counts.length) ch = counts.length - 1
                var y = h - (counts[ch] / maxCount) * h * 0.9
                if (x === 0) ctx.moveTo(x, y)
                else ctx.lineTo(x, y)
            }
            ctx.stroke()
        }
    }

    // Repaint when spectrum data changes
    onSpectrumDataChanged: {
        if (spectrumCanvas.available) {
            spectrumCanvas.requestPaint()
        }
    }

    signal tapped()

    MouseArea {
        anchors.fill: parent
        onClicked: spectrumMiniView.tapped()
    }
}
