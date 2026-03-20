import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "../controls"

// MediaStripDialog.qml -- Enlarged single-panel view opened by long-press on a MediaStrip panel.
// Resizable by dragging the bottom-right corner. Supports zoom and pan via Flickable.

Popup {
    id: mediaStripDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 900) - 32, 800)
    height: Math.min((parent ? parent.height : 700) - 32, 620)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    // Which panel to display (camera config + state)
    property var cameraConfig: null
    property string panelMode: "inactive"   // "inactive", "live", "captured"
    property url capturedImage: ""
    property string panelLabel: "Camera"
    property real panelAspectRatio: 4 / 3
    property real zoomLevel: 1.0
    property real fovMm: 0
    property bool scaleBarEnabled: false

    // Minimum dialog size
    readonly property real minWidth: 400
    readonly property real minHeight: 320

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    onOpened: {
        zoomLevel = 1.0
        flickable.contentX = 0
        flickable.contentY = 0
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.bottomMargin: 0

            Label {
                text: mediaStripDialog.panelLabel
                font.pixelSize: 20
                font.bold: true
                Layout.fillWidth: true
            }

            // Mode badge
            Rectangle {
                width: modeBadgeText.implicitWidth + 12
                height: 22
                radius: 4
                visible: mediaStripDialog.panelMode !== "inactive"
                color: mediaStripDialog.panelMode === "live" ? "#f44336" : "#4CAF50"

                Label {
                    id: modeBadgeText
                    anchors.centerIn: parent
                    text: mediaStripDialog.panelMode === "live" ? "LIVE" : "CAPTURED"
                    font.pixelSize: 9
                    font.bold: true
                    color: "#ffffff"
                }
            }

            Button {
                text: "Return to Main"
                flat: true
                implicitHeight: 36
                onClicked: mediaStripDialog.close()
            }
        }

        // Image / video area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            Layout.topMargin: 8
            Layout.bottomMargin: 0
            color: "#000000"
            clip: true

            // Inactive placeholder
            Label {
                anchors.centerIn: parent
                text: "Camera inactive"
                font.pixelSize: 18
                color: "#ffffff"
                opacity: 0.2
                visible: mediaStripDialog.panelMode === "inactive"
            }

            // Live: show test pattern (real VideoOutput would go here)
            CameraTestPattern {
                anchors.fill: parent
                visible: mediaStripDialog.panelMode === "live"
                label: mediaStripDialog.panelLabel
                live: true
                captured: false
            }

            // Captured: zoomable/pannable image
            Flickable {
                id: flickable
                anchors.fill: parent
                visible: mediaStripDialog.panelMode === "captured"
                contentWidth: Math.max(width, dialogImage.width * mediaStripDialog.zoomLevel)
                contentHeight: Math.max(height, dialogImage.height * mediaStripDialog.zoomLevel)
                boundsBehavior: Flickable.StopAtBounds

                Image {
                    id: dialogImage
                    source: mediaStripDialog.capturedImage
                    width: flickable.width / Math.max(0.01, mediaStripDialog.zoomLevel)
                    height: flickable.height / Math.max(0.01, mediaStripDialog.zoomLevel)
                    fillMode: Image.PreserveAspectFit
                    scale: mediaStripDialog.zoomLevel
                    transformOrigin: Item.TopLeft
                }
            }

            // Mouse wheel zoom (captured mode only)
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                visible: mediaStripDialog.panelMode === "captured"
                onWheel: function(wheel) {
                    var delta = wheel.angleDelta.y / 120
                    mediaStripDialog.zoomLevel = Math.max(0.5, Math.min(5.0, mediaStripDialog.zoomLevel + delta * 0.25))
                }
            }

            // Scale bar overlay
            ScaleBar {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: 12
                anchors.bottomMargin: 12
                visible: mediaStripDialog.scaleBarEnabled && mediaStripDialog.fovMm > 0
                         && mediaStripDialog.panelMode !== "inactive"
                fovMm: mediaStripDialog.fovMm
                displayWidth: parent.width
                zoomLevel: mediaStripDialog.zoomLevel
            }
        }

        // Zoom controls (only for captured mode)
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.topMargin: 8
            spacing: 8
            visible: mediaStripDialog.panelMode === "captured"

            Button {
                text: "+"
                implicitHeight: 44
                implicitWidth: 56
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: mediaStripDialog.zoomLevel = Math.min(5.0, mediaStripDialog.zoomLevel + 0.5)
            }

            Button {
                text: "\u2212"
                implicitHeight: 44
                implicitWidth: 56
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: mediaStripDialog.zoomLevel = Math.max(0.5, mediaStripDialog.zoomLevel - 0.5)
            }

            Button {
                text: "1:1"
                flat: true
                implicitHeight: 44
                implicitWidth: 56
                onClicked: {
                    mediaStripDialog.zoomLevel = 1.0
                    flickable.contentX = 0
                    flickable.contentY = 0
                }
            }

            Item { Layout.fillWidth: true }

            Label {
                text: (mediaStripDialog.zoomLevel * 100).toFixed(0) + "%"
                font.pixelSize: 14
            }

            Item { Layout.fillWidth: true }

            Button {
                text: "Export JPEG"
                implicitHeight: 44
                Material.background: "#4CAF50"
                Material.foreground: "#ffffff"
            }
        }

        // Spacer for live mode (no zoom controls shown)
        Item {
            Layout.preferredHeight: 8
            visible: mediaStripDialog.panelMode !== "captured"
        }
    }

    // Resize handle (bottom-right corner drag)
    MouseArea {
        id: resizeHandle
        width: 24
        height: 24
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        cursorShape: Qt.SizeFDiagCursor

        property real startX: 0
        property real startY: 0
        property real startW: 0
        property real startH: 0

        onPressed: function(mouse) {
            startX = mouse.x
            startY = mouse.y
            startW = mediaStripDialog.width
            startH = mediaStripDialog.height
        }

        onPositionChanged: function(mouse) {
            if (pressed) {
                var newW = Math.max(mediaStripDialog.minWidth, startW + (mouse.x - startX))
                var newH = Math.max(mediaStripDialog.minHeight, startH + (mouse.y - startY))
                mediaStripDialog.width = Math.min(newW, mediaStripDialog.parent.width - 32)
                mediaStripDialog.height = Math.min(newH, mediaStripDialog.parent.height - 32)
            }
        }

        // Visual grip indicator
        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = "#666666"
                ctx.lineWidth = 1
                // Three diagonal grip lines
                for (var i = 0; i < 3; i++) {
                    var offset = 6 + i * 5
                    ctx.beginPath()
                    ctx.moveTo(width, offset)
                    ctx.lineTo(offset, height)
                    ctx.stroke()
                }
            }
            Component.onCompleted: requestPaint()
        }
    }
}
