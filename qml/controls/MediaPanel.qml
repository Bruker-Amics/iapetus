import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtMultimedia

// MediaPanel.qml -- Single camera/image panel for the MediaStrip.
// Shows a live video feed (pre-capture) or a captured still image (post-capture).
// Inactive cameras render as a dark empty slot.

Rectangle {
    id: panel
    color: "#000000"
    clip: true

    // Camera configuration (from CameraSetupDialog.cameras[i])
    property var cameraConfig: null

    // State: "inactive", "live", "captured"
    // Derived from cameraConfig.active and whether a capture has occurred.
    property string mode: "inactive"

    // Captured image source (set externally when capture occurs)
    property url capturedImage: ""

    // Label shown in the bottom overlay
    property string label: ""

    // Aspect ratio (width / height), e.g. 4/3, 16/9. Set from camera config.
    property real aspectRatio: 4 / 3

    // Scale bar: field of view in mm and enable toggle (from camera config)
    property real fovMm: 0
    property bool scaleBarEnabled: false

    // Signals
    signal longPressed()
    signal captureRequested()

    // Live video feed
    MediaDevices { id: mediaDevices }

    CaptureSession {
        id: captureSession
        camera: Camera {
            id: camera
            active: panel.mode === "live" && panel.cameraConfig !== null
        }
        videoOutput: videoOutput
    }

    VideoOutput {
        id: videoOutput
        anchors.fill: parent
        visible: panel.mode === "live"
        fillMode: VideoOutput.PreserveAspectFit
    }

    // Test pattern fallback when live but no real camera connected
    CameraTestPattern {
        anchors.fill: parent
        visible: panel.mode === "live" && !camera.active
        label: panel.label
        live: true
        captured: false
    }

    // Captured still image
    Image {
        id: capturedImageView
        anchors.fill: parent
        visible: panel.mode === "captured" && panel.capturedImage != ""
                 && status !== Image.Error
        source: panel.capturedImage
        fillMode: Image.PreserveAspectFit
    }

    // Captured fallback when image unavailable or failed to load
    CameraTestPattern {
        anchors.fill: parent
        visible: panel.mode === "captured"
                 && (panel.capturedImage == "" || capturedImageView.status === Image.Error)
        label: panel.label
        live: false
        captured: true
    }

    // Inactive dark slot
    Rectangle {
        anchors.fill: parent
        color: "#0a0a0a"
        visible: panel.mode === "inactive"

        Label {
            anchors.centerIn: parent
            text: "No Camera"
            font.pixelSize: 12
            color: "#ffffff"
            opacity: 0.15
        }
    }

    // Scale bar overlay (when configured)
    ScaleBar {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 12
        anchors.bottomMargin: 30  // Above the 22px label overlay bar
        visible: panel.scaleBarEnabled && panel.fovMm > 0
                 && (panel.mode === "captured" || panel.mode === "live")
        fovMm: panel.fovMm
        displayWidth: panel.width
    }

    // Bottom label overlay (visible when active)
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 22
        color: Qt.rgba(0, 0, 0, 0.6)
        visible: panel.mode !== "inactive"

        Label {
            anchors.centerIn: parent
            text: panel.label
            font.pixelSize: 10
            font.bold: true
            color: "#ffffff"
        }
    }

    // LIVE indicator (top-left, blinks)
    Row {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 6
        spacing: 4
        visible: panel.mode === "live"

        Rectangle {
            width: 8; height: 8; radius: 4
            color: "#f44336"
            anchors.verticalCenter: parent.verticalCenter

            SequentialAnimation on opacity {
                running: panel.mode === "live"
                loops: Animation.Infinite
                NumberAnimation { to: 0.2; duration: 600 }
                NumberAnimation { to: 1.0; duration: 600 }
            }
        }

        Label {
            text: "LIVE"
            font.pixelSize: 9
            font.bold: true
            color: "#f44336"
        }
    }

    // CAPTURED badge (top-right)
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 6
        width: capturedLabel.implicitWidth + 10
        height: 16
        radius: 4
        color: "#4CAF50"
        visible: panel.mode === "captured"

        Label {
            id: capturedLabel
            anchors.centerIn: parent
            text: "CAPTURED"
            font.pixelSize: 8
            font.bold: true
            color: "#ffffff"
        }
    }

    // Thin border to delineate panels
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: panel.mode === "inactive" ? "#1a1a1a" : "#333333"
        border.width: 1
    }

    // Long-press to expand, tap does nothing (no capture button here)
    MouseArea {
        anchors.fill: parent
        pressAndHoldInterval: 500
        onPressAndHold: panel.longPressed()
    }
}
