import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "../controls"

// CameraSetupDialog.qml -- Camera configuration for overview, detail, and QR image capture.
// Supports three camera inputs, each assignable to one function.

Popup {
    id: cameraSetupDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 1000) - 32, 920)
    height: Math.min((parent ? parent.height : 800) - 32, 720)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    // Camera settings stored as array of objects for uniformity
    property var cameras: [
        { active: true,  connection: "usb", device: "/dev/video0", func: "overview",
          captureMode: "automatic", retakeEnabled: false, preview: true,
          zoom: 50, brightness: 50, contrast: 50, resolutionIndex: 1, connected: false,
          fovMm: 0, scaleBarEnabled: false },
        { active: false, connection: "usb", device: "/dev/video1", func: "detail",
          captureMode: "automatic", retakeEnabled: false, preview: false,
          zoom: 50, brightness: 50, contrast: 50, resolutionIndex: 1, connected: false,
          fovMm: 0, scaleBarEnabled: false },
        { active: false, connection: "usb", device: "/dev/video2", func: "qr",
          captureMode: "automatic", retakeEnabled: false, preview: false,
          zoom: 50, brightness: 50, contrast: 50, resolutionIndex: 1, connected: false,
          fovMm: 0, scaleBarEnabled: false }
    ]

    // Which camera config tab is shown (0, 1, 2)
    property int selectedCameraTab: 0

    // Preview state
    property bool previewRunning: false

    // Computed convenience properties for external consumers
    readonly property bool anyOverviewActive: _hasFunctionActive("overview")
    readonly property bool anyDetailActive: _hasFunctionActive("detail")

    function _hasFunctionActive(fn) {
        for (var i = 0; i < cameras.length; i++)
            if (cameras[i].active && cameras[i].func === fn) return true
        return false
    }

    function _updateCam(idx, key, val) {
        var cams = cameras.slice()
        var cam = Object.assign({}, cams[idx])
        cam[key] = val
        cams[idx] = cam
        cameras = cams
    }

    function _duplicateFunctionWarning(idx) {
        var fn = cameras[idx].func
        if (fn === "none") return ""
        for (var i = 0; i < cameras.length; i++) {
            if (i !== idx && cameras[i].active && cameras[i].func === fn)
                return "Warning: Camera " + (i + 1) + " is also assigned to this function."
        }
        return ""
    }

    readonly property var functionModel: ["Overview Image", "Detail Image", "QR Reader", "None"]
    readonly property var functionValues: ["overview", "detail", "qr", "none"]
    readonly property var captureModeModel: ["PLC Controlled", "Automatic (on measurement)", "Manual (button)"]
    readonly property var captureModeValues: ["plc", "automatic", "manual"]
    readonly property var connectionModel: ["USB", "Bluetooth"]
    readonly property var connectionValues: ["usb", "bluetooth"]
    readonly property var resolutionModel: ["640x480", "1280x720", "1920x1080"]

    signal applied()
    signal cancelled()

    onOpened: backend.fetchCameraConfig()

    Connections {
        target: backend
        function onCameraConfigReady(cams) {
            for (var i = 0; i < cams.length && i < cameras.length; i++) {
                var c = cameras[i]
                var src = cams[i]
                c.active = src.enabled || false
                c.device = src.device_path || c.device
                c.func = src["function"] || c.func
                c.captureMode = src.capture_mode || c.captureMode
                c.resolutionIndex = src.resolution === "640x480" ? 0
                    : src.resolution === "1920x1080" ? 2 : 1
            }
            camerasChanged()
        }
    }

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Layout.bottomMargin: 8

            Label {
                text: "Camera Setup"
                font.pixelSize: 24
                font.bold: true
                Layout.fillWidth: true
            }

            Button {
                text: "\u2715"
                flat: true
                implicitWidth: 40
                implicitHeight: 40
                font.pixelSize: 18
                onClicked: cameraSetupDialog.close()
            }
        }

        // Main content: left = config, right = preview
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 16

            // Left side: camera config tabs + settings
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                // Camera tab selector
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Repeater {
                        model: 3

                        Button {
                            text: "Camera " + (index + 1)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 40
                            flat: cameraSetupDialog.selectedCameraTab !== index
                            Material.background: cameraSetupDialog.selectedCameraTab === index ? "#1976D2" : "transparent"
                            Material.foreground: cameraSetupDialog.selectedCameraTab === index ? "#ffffff" : undefined
                            onClicked: cameraSetupDialog.selectedCameraTab = index

                            // Active indicator dot
                            Rectangle {
                                width: 8; height: 8; radius: 4
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 6
                                color: cameraSetupDialog.cameras[index].active ? "#4CAF50" : "#666"
                            }
                        }
                    }
                }

                // Scrollable settings for selected camera
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    ColumnLayout {
                        width: parent.width
                        spacing: 8

                        // Active + Connection + Device
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Switch {
                                text: "Active"
                                checked: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].active
                                onToggled: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "active", checked)
                            }

                            ComboBox {
                                model: cameraSetupDialog.connectionModel
                                Layout.preferredWidth: 130
                                implicitHeight: 44
                                currentIndex: Math.max(0, cameraSetupDialog.connectionValues.indexOf(
                                    cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].connection))
                                onActivated: cameraSetupDialog._updateCam(
                                    cameraSetupDialog.selectedCameraTab, "connection",
                                    cameraSetupDialog.connectionValues[currentIndex])
                            }

                            TextField {
                                text: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].device
                                Layout.fillWidth: true
                                implicitHeight: 44
                                onTextEdited: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "device", text)
                            }
                        }

                        // Driver + Test
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                text: "Load Driver"
                                Material.background: "#1976D2"
                                Material.foreground: "#ffffff"
                                implicitHeight: 44
                            }

                            Button {
                                text: "Test Connection"
                                implicitHeight: 44
                                onClicked: cameraSetupDialog._updateCam(
                                    cameraSetupDialog.selectedCameraTab, "connected",
                                    !cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].connected)
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                width: 16; height: 16; radius: 8
                                color: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].connected
                                       ? "#4CAF50" : "#F44336"
                            }
                        }

                        // Function
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Label { text: "Function:"; font.pixelSize: 14 }
                            ComboBox {
                                model: cameraSetupDialog.functionModel
                                Layout.fillWidth: true
                                implicitHeight: 44
                                currentIndex: Math.max(0, cameraSetupDialog.functionValues.indexOf(
                                    cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].func))
                                onActivated: cameraSetupDialog._updateCam(
                                    cameraSetupDialog.selectedCameraTab, "func",
                                    cameraSetupDialog.functionValues[currentIndex])
                            }
                        }

                        // Duplicate warning
                        Label {
                            text: cameraSetupDialog._duplicateFunctionWarning(cameraSetupDialog.selectedCameraTab)
                            color: "#FF9800"
                            font.pixelSize: 12
                            visible: text.length > 0
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }

                        // Capture Mode
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Label { text: "Capture Mode:"; font.pixelSize: 14 }
                            ComboBox {
                                model: cameraSetupDialog.captureModeModel
                                Layout.fillWidth: true
                                implicitHeight: 44
                                currentIndex: Math.max(0, cameraSetupDialog.captureModeValues.indexOf(
                                    cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].captureMode))
                                onActivated: cameraSetupDialog._updateCam(
                                    cameraSetupDialog.selectedCameraTab, "captureMode",
                                    cameraSetupDialog.captureModeValues[currentIndex])
                            }
                        }

                        // Retake (PLC mode)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            visible: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].captureMode === "plc"

                            Label { text: "Enable Retake Button"; font.pixelSize: 14; Layout.fillWidth: true }
                            Switch {
                                checked: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].retakeEnabled
                                onToggled: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "retakeEnabled", checked)
                            }
                        }

                        // Preview toggle
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Label { text: "Show Preview on Live/Collect Tabs"; font.pixelSize: 14; Layout.fillWidth: true }
                            Switch {
                                checked: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].preview
                                onToggled: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "preview", checked)
                            }
                        }

                        // Camera image settings
                        GroupBox {
                            title: "Image Settings"
                            Layout.fillWidth: true
                            visible: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].active

                            GridLayout {
                                anchors.fill: parent
                                columns: 3
                                rowSpacing: 4
                                columnSpacing: 8

                                Label { text: "Zoom"; font.pixelSize: 14 }
                                Slider {
                                    from: 0; to: 100; stepSize: 1
                                    Layout.fillWidth: true
                                    value: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].zoom
                                    onMoved: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "zoom", value)
                                }
                                Label { text: Math.round(cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].zoom).toString(); Layout.preferredWidth: 28 }

                                Label { text: "Brightness"; font.pixelSize: 14 }
                                Slider {
                                    from: 0; to: 100; stepSize: 1
                                    Layout.fillWidth: true
                                    value: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].brightness
                                    onMoved: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "brightness", value)
                                }
                                Label { text: Math.round(cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].brightness).toString(); Layout.preferredWidth: 28 }

                                Label { text: "Contrast"; font.pixelSize: 14 }
                                Slider {
                                    from: 0; to: 100; stepSize: 1
                                    Layout.fillWidth: true
                                    value: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].contrast
                                    onMoved: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "contrast", value)
                                }
                                Label { text: Math.round(cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].contrast).toString(); Layout.preferredWidth: 28 }

                                Label { text: "Resolution"; font.pixelSize: 14 }
                                ComboBox {
                                    model: cameraSetupDialog.resolutionModel
                                    Layout.fillWidth: true
                                    Layout.columnSpan: 2
                                    implicitHeight: 44
                                    currentIndex: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].resolutionIndex
                                    onActivated: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "resolutionIndex", currentIndex)
                                }
                            }
                        }

                        // Scale bar settings
                        GroupBox {
                            title: "Scale Bar"
                            Layout.fillWidth: true
                            visible: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].active
                                     && cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].func !== "qr"

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Label { text: "Show Scale Bar"; font.pixelSize: 14; Layout.fillWidth: true }
                                    Switch {
                                        checked: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].scaleBarEnabled
                                        onToggled: cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "scaleBarEnabled", checked)
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12
                                    visible: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].scaleBarEnabled

                                    Label { text: "Field of View (mm):"; font.pixelSize: 14 }
                                    TextField {
                                        id: fovField
                                        Layout.preferredWidth: 100
                                        implicitHeight: 44
                                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                                        validator: DoubleValidator { bottom: 0.1; top: 10000; decimals: 1 }
                                        text: {
                                            var v = cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].fovMm
                                            return v > 0 ? v.toString() : ""
                                        }
                                        placeholderText: "e.g. 50"
                                        onEditingFinished: {
                                            var val = parseFloat(text)
                                            if (!isNaN(val) && val > 0)
                                                cameraSetupDialog._updateCam(cameraSetupDialog.selectedCameraTab, "fovMm", val)
                                        }
                                    }

                                    Label {
                                        text: "Horizontal FOV of the full camera image"
                                        font.pixelSize: 11
                                        opacity: 0.5
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Right side: camera preview area
            ColumnLayout {
                Layout.preferredWidth: 300
                Layout.minimumWidth: 280
                Layout.fillHeight: true
                spacing: 8

                Label {
                    text: "Camera Preview"
                    font.pixelSize: 16
                    font.bold: true
                }

                // Preview viewport
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "#000000"
                    border.color: Material.dividerColor
                    radius: 4

                    // Inactive placeholder
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        visible: !cameraSetupDialog.previewRunning
                                 && !cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].active

                        Label {
                            text: "Camera " + (cameraSetupDialog.selectedCameraTab + 1)
                            font.pixelSize: 16
                            color: "#ffffff"
                            opacity: 0.4
                            Layout.alignment: Qt.AlignHCenter
                        }

                        Label {
                            text: "Camera is inactive"
                            font.pixelSize: 12
                            color: "#ffffff"
                            opacity: 0.3
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }

                    // "Press Start" placeholder (active but not previewing)
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        visible: !cameraSetupDialog.previewRunning
                                 && cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].active

                        Label {
                            text: "Camera " + (cameraSetupDialog.selectedCameraTab + 1)
                            font.pixelSize: 16
                            color: "#ffffff"
                            opacity: 0.4
                            Layout.alignment: Qt.AlignHCenter
                        }

                        Label {
                            text: "Press Start to begin preview"
                            font.pixelSize: 12
                            color: "#ffffff"
                            opacity: 0.3
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }

                    // Test pattern when preview is running
                    CameraTestPattern {
                        anchors.fill: parent
                        anchors.margins: 2
                        visible: cameraSetupDialog.previewRunning
                        label: {
                            var fi = cameraSetupDialog.functionValues.indexOf(
                                cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].func)
                            return "Cam " + (cameraSetupDialog.selectedCameraTab + 1) + " - "
                                   + cameraSetupDialog.functionModel[fi >= 0 ? fi : 3]
                        }
                        live: true
                        captured: false
                    }
                }

                // Preview controls
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Button {
                        text: cameraSetupDialog.previewRunning ? "Stop" : "Start Preview"
                        Layout.fillWidth: true
                        implicitHeight: 44
                        enabled: cameraSetupDialog.cameras[cameraSetupDialog.selectedCameraTab].active
                        Material.background: cameraSetupDialog.previewRunning ? "#f44336" : "#4CAF50"
                        Material.foreground: "#ffffff"
                        onClicked: cameraSetupDialog.previewRunning = !cameraSetupDialog.previewRunning
                    }

                    Button {
                        text: "Capture"
                        Layout.preferredWidth: 90
                        implicitHeight: 44
                        enabled: cameraSetupDialog.previewRunning
                        Material.background: "#1976D2"
                        Material.foreground: "#ffffff"
                    }
                }

                // Camera status summary
                GroupBox {
                    title: "Status Summary"
                    Layout.fillWidth: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 4

                        Repeater {
                            model: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    width: 10; height: 10; radius: 5
                                    color: cameraSetupDialog.cameras[index].active ? "#4CAF50" : "#666"
                                }

                                Label {
                                    text: "Cam " + (index + 1) + ":"
                                    font.pixelSize: 12
                                    font.bold: true
                                    Layout.preferredWidth: 48
                                }

                                Label {
                                    text: {
                                        if (!cameraSetupDialog.cameras[index].active) return "Inactive"
                                        var fi = cameraSetupDialog.functionValues.indexOf(cameraSetupDialog.cameras[index].func)
                                        return cameraSetupDialog.functionModel[fi >= 0 ? fi : 3]
                                    }
                                    font.pixelSize: 12
                                    Layout.fillWidth: true
                                    opacity: cameraSetupDialog.cameras[index].active ? 1.0 : 0.4
                                }
                            }
                        }
                    }
                }
            }
        }

        // Footer
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Layout.topMargin: 8
            spacing: 12

            Item { Layout.fillWidth: true }

            Button {
                text: "Cancel"
                flat: true
                implicitHeight: 48
                onClicked: {
                    cancelled()
                    cameraSetupDialog.close()
                }
            }

            Button {
                text: "Apply"
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    var resolutions = ["640x480", "1280x720", "1920x1080"]
                    var camsOut = []
                    for (var i = 0; i < cameras.length; i++) {
                        var c = cameras[i]
                        camsOut.push({
                            id: "camera_" + i,
                            device_path: c.device,
                            enabled: c.active,
                            capture_mode: c.captureMode,
                            "function": c.func,
                            resolution: resolutions[c.resolutionIndex] || "1280x720",
                            jpeg_quality: 85
                        })
                    }
                    backend.updateCameraConfig(camsOut)
                    applied()
                    cameraSetupDialog.close()
                }
            }
        }
    }
}
