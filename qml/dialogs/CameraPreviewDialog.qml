import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "../controls"

// CameraPreviewDialog.qml -- Full-screen camera view with zoom, pan, and export.

Popup {
    id: cameraPreviewDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 1000) - 32, 900)
    height: Math.min((parent ? parent.height : 800) - 32, 700)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property string cameraLabel: "Camera"
    property url imageSource: ""
    property real zoomLevel: 1.0
    property real fovMm: 0
    property bool scaleBarEnabled: false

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
            Layout.margins: 24
            Layout.bottomMargin: 0

            Label {
                text: cameraPreviewDialog.cameraLabel
                font.pixelSize: 24
                font.bold: true
                Layout.fillWidth: true
            }

            Button {
                text: "Return to Main"
                flat: true
                implicitHeight: 40
                onClicked: cameraPreviewDialog.close()
            }
        }

        // Image area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 24
            Layout.topMargin: 12
            Layout.bottomMargin: 0
            color: "#000000"
            clip: true

            Flickable {
                id: flickable
                anchors.fill: parent
                contentWidth: Math.max(width, imageItem.width * cameraPreviewDialog.zoomLevel)
                contentHeight: Math.max(height, imageItem.height * cameraPreviewDialog.zoomLevel)
                boundsBehavior: Flickable.StopAtBounds

                Image {
                    id: imageItem
                    source: cameraPreviewDialog.imageSource
                    width: flickable.width / Math.max(0.01, cameraPreviewDialog.zoomLevel)
                    height: flickable.height / Math.max(0.01, cameraPreviewDialog.zoomLevel)
                    fillMode: Image.PreserveAspectFit
                    scale: cameraPreviewDialog.zoomLevel
                    transformOrigin: Item.TopLeft
                }
            }

            // Placeholder when no image
            Label {
                anchors.centerIn: parent
                text: "No camera feed"
                font.pixelSize: 18
                opacity: 0.4
                visible: !imageItem.source || imageItem.status !== Image.Ready
            }

            // Mouse wheel zoom
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: function(wheel) {
                    var delta = wheel.angleDelta.y / 120
                    cameraPreviewDialog.zoomLevel = Math.max(0.5, Math.min(5.0, cameraPreviewDialog.zoomLevel + delta * 0.25))
                }
            }

            // Scale bar overlay
            ScaleBar {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: 12
                anchors.bottomMargin: 12
                visible: cameraPreviewDialog.scaleBarEnabled && cameraPreviewDialog.fovMm > 0
                fovMm: cameraPreviewDialog.fovMm
                displayWidth: parent.width
                zoomLevel: cameraPreviewDialog.zoomLevel
            }
        }

        // Zoom controls
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Layout.topMargin: 12
            spacing: 12

            Button {
                text: "+"
                implicitHeight: 48
                implicitWidth: 64
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: cameraPreviewDialog.zoomLevel = Math.min(5.0, cameraPreviewDialog.zoomLevel + 0.5)
            }

            Button {
                text: "\u2212"
                implicitHeight: 48
                implicitWidth: 64
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: cameraPreviewDialog.zoomLevel = Math.max(0.5, cameraPreviewDialog.zoomLevel - 0.5)
            }

            Button {
                text: "1:1"
                flat: true
                implicitHeight: 48
                implicitWidth: 64
                onClicked: {
                    cameraPreviewDialog.zoomLevel = 1.0
                    flickable.contentX = 0
                    flickable.contentY = 0
                }
            }

            Item { Layout.fillWidth: true }

            Label {
                text: (cameraPreviewDialog.zoomLevel * 100).toFixed(0) + "%"
                font.pixelSize: 16
            }

            Item { Layout.fillWidth: true }

            Button {
                text: "Export JPEG"
                implicitHeight: 48
                Material.background: "#4CAF50"
                Material.foreground: "#ffffff"
            }
        }
    }
}
