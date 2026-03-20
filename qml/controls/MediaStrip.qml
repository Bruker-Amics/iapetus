import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// MediaStrip.qml -- Fixed 3-slot camera/image strip.
// Always renders exactly 3 panels at a fixed aspect ratio. Inactive cameras
// appear as dark empty slots; the strip size never changes.
// Mode is context-aware: live feed pre-capture, still image post-capture.

Item {
    id: strip

    // Camera configuration array (from CameraSetupDialog.cameras).
    // Must have exactly 3 elements.
    property var cameras: [
        { active: false, func: "overview" },
        { active: false, func: "detail" },
        { active: false, func: "qr" }
    ]

    // Captured images per slot. Set externally when capture occurs.
    // Index matches cameras array. Empty string = no capture yet.
    property var capturedImages: ["", "", ""]

    // Whether each slot is in "captured" state (post-capture).
    // When false and camera is active, shows live feed.
    property var captured: [false, false, false]

    // Aspect ratio for all panels (width / height). Configured in camera setup.
    property real panelAspectRatio: 4 / 3

    // Panel labels (derived from camera function if not overridden)
    property var labels: _defaultLabels()

    // Signal: long-press on a panel requests expanded view
    signal expandRequested(int panelIndex)

    // Signal: capture requested on a panel (for manual capture mode)
    signal captureRequested(int panelIndex)

    function _defaultLabels() {
        var funcNames = { "overview": "Overview", "detail": "Detail", "qr": "QR", "none": "" }
        var result = []
        for (var i = 0; i < 3; i++) {
            var cam = cameras[i]
            if (cam && cam.func && funcNames[cam.func] !== undefined)
                result.push(funcNames[cam.func])
            else
                result.push("Camera " + (i + 1))
        }
        return result
    }

    // The strip height is derived from width and aspect ratio.
    // Each panel gets 1/3 of the width minus spacing.
    implicitHeight: {
        var panelWidth = Math.max(0, width - (panelRow.spacing * 2)) / 3
        return panelWidth / Math.max(0.1, panelAspectRatio)
    }

    Row {
        id: panelRow
        anchors.fill: parent
        spacing: 2

        Repeater {
            model: 3

            MediaPanel {
                width: Math.max(0, panelRow.width - panelRow.spacing * 2) / 3
                height: panelRow.height

                cameraConfig: strip.cameras[index] || null
                aspectRatio: strip.panelAspectRatio
                label: strip.labels[index] || ""

                mode: {
                    var cam = strip.cameras[index]
                    if (!cam || !cam.active) return "inactive"
                    if (strip.captured[index]) return "captured"
                    return "live"
                }

                capturedImage: strip.capturedImages[index] || ""

                fovMm: {
                    var cam = strip.cameras[index]
                    return (cam && cam.fovMm) ? cam.fovMm : 0
                }
                scaleBarEnabled: {
                    var cam = strip.cameras[index]
                    return (cam && cam.scaleBarEnabled) ? cam.scaleBarEnabled : false
                }

                onLongPressed: strip.expandRequested(index)
                onCaptureRequested: strip.captureRequested(index)
            }
        }
    }
}
