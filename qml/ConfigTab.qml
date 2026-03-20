import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// ConfigTab.qml -- Configuration and troubleshooting tab.
// Connection setup for X-MET, PLC, and Gaia. Message traffic viewer.

Rectangle {
    id: configTab
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    // Designer-safe root: resolves to ApplicationWindow at runtime,
    // provides sensible defaults when opened standalone in Qt Design Studio
    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property bool demoMode: true
        property bool userFeedbackButtons: true
        property bool onScreenKeyboardEnabled: false
        property bool complianceMode: false
        property string currentUser: ""
        property string currentRole: ""
        function showLoginDialog() {}
        function showUserManagementDialog() {}
        function showSystemResetDialog() {}
        function showSpecificationSetupDialog() {}
        function showLineLibraryDialog() {}
        function showMetadataSetupDialog() {}
        function showScannerSetupDialog() {}
        function showCameraSetupDialog() {}
        function showDataManagementDialog() {}
    }

    // --- Backend signal handlers ---
    Connections {
        target: backend
        function onComplianceActivated(success, recoveryKey, error) {
            if (success) {
                recoveryKeyText.text = recoveryKey
                recoveryKeyDialog.open()
                root.complianceMode = true
                root.showLoginDialog()
            } else {
                activationErrorLabel.text = error
                activationErrorLabel.visible = true
            }
        }
        function onConfigReady(config) {
            // Populate X-MET fields
            if (config.xmet) {
                xmetIp.text = config.xmet.ip || "10.0.0.1"
                xmetPort.text = String(config.xmet.port || 8080)
                xmetUsb.checked = config.xmet.usb_mode !== false
            }
            // Populate PLC fields
            if (config.plc) {
                plcIp.text = config.plc.ip || "192.168.1.100"
                plcSlot.text = String(config.plc.slot || 0)
                plcTagPrefix.text = config.plc.tag_prefix || "XMET"
            }
        }
        function onConnectionTestResult(target, success, detail) {
            if (target === "xmet") {
                xmetStatus.color = success ? "#4CAF50" : "#f44336"
                xmetTestLabel.text = success
                    ? "OK: " + (detail.device_type || "") + " " + (detail.serial_number || "")
                    : "FAIL: " + (detail.error || "Unknown error")
            } else if (target === "plc") {
                plcStatus.color = success ? "#4CAF50" : "#f44336"
                plcTestLabel.text = success
                    ? "OK: " + (detail.plc_name || "Connected")
                    : "FAIL: " + (detail.error || "Unknown error")
            }
        }
        function onConfigUpdateResult(success, error, reconnecting) {
            if (success) {
                configStatusLabel.text = reconnecting
                    ? "Configuration saved. Reconnecting..."
                    : "Configuration saved."
                configStatusLabel.color = "#4CAF50"
            } else {
                configStatusLabel.text = "Error: " + error
                configStatusLabel.color = "#f44336"
            }
        }
    }

    Component.onCompleted: backend.fetchConfig()

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth

        ColumnLayout {
            width: parent.width
            spacing: 16

            // === Demo Mode Toggle ===
            Rectangle {
                Layout.fillWidth: true
                Layout.margins: 16
                Layout.preferredHeight: 64
                radius: 8
                color: root.demoMode ? "#1B5E20" : Material.dialogColor
                border.color: root.demoMode ? "#4CAF50" : Material.dividerColor

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Label {
                        text: root.demoMode ? "\u26A0 DEMO MODE ACTIVE" : "Demo Mode"
                        font.pixelSize: 16
                        font.bold: root.demoMode
                        color: root.demoMode ? "#ffffff" : Material.foreground
                    }

                    Label {
                        text: "All charts populated with synthetic data"
                        opacity: 0.6
                        visible: root.demoMode
                        color: "#ffffff"
                    }

                    Item { Layout.fillWidth: true }

                    Switch {
                        checked: root.demoMode
                        onCheckedChanged: root.demoMode = checked
                    }
                }
            }

            // === Backend Server ===
            GroupBox {
                title: "Backend Server"
                Layout.fillWidth: true
                Layout.margins: 16

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    RowLayout {
                        spacing: 8
                        Label { text: "Host:"; Layout.preferredWidth: 100 }
                        TextField {
                            id: backendHost
                            text: config.backendHost
                            Layout.preferredWidth: 200
                            implicitHeight: 44
                        }
                        Label { text: "Port:"; Layout.preferredWidth: 40 }
                        TextField {
                            id: backendPort
                            text: config.backendPort
                            Layout.preferredWidth: 80
                            implicitHeight: 44
                            inputMethodHints: Qt.ImhDigitsOnly
                        }
                        Button {
                            text: "Connect"
                            implicitHeight: 44
                            Material.background: "#1976D2"
                            Material.foreground: "#ffffff"
                            onClicked: {
                                config.backendHost = backendHost.text
                                config.backendPort = parseInt(backendPort.text)
                                backend.reconnect()
                            }
                        }
                        Rectangle {
                            width: 16; height: 16; radius: 8
                            color: backend.connected ? "#4CAF50" : "#f44336"
                        }
                    }

                    Label {
                        text: backend.connected
                              ? "Connected to " + config.backendHost + ":" + config.backendPort
                              : "Not connected"
                        opacity: 0.6
                    }
                }
            }

            // === X-MET Connection ===
            GroupBox {
                title: "X-MET8000 Connection"
                Layout.fillWidth: true
                Layout.margins: 16

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    RowLayout {
                        spacing: 8
                        Label { text: "IP Address:"; Layout.preferredWidth: 100 }
                        TextField {
                            id: xmetIp
                            text: "10.0.0.1"
                            Layout.preferredWidth: 200
                            implicitHeight: 44
                        }
                        Label { text: "Port:"; Layout.preferredWidth: 40 }
                        TextField {
                            id: xmetPort
                            text: "8080"
                            Layout.preferredWidth: 80
                            implicitHeight: 44
                        }
                        Button {
                            text: "Test Connection"
                            implicitHeight: 44
                            Material.background: "#1976D2"
                            Material.foreground: "#ffffff"
                            onClicked: {
                                xmetStatus.color = "#FFC107"  // Yellow = testing
                                xmetTestLabel.text = "Testing..."
                                backend.testXmetConnection(xmetIp.text, parseInt(xmetPort.text))
                            }
                        }
                        Rectangle {
                            id: xmetStatus
                            width: 16; height: 16; radius: 8
                            color: "#666"
                        }
                    }

                    RowLayout {
                        spacing: 8
                        Label { text: "USB Mode:"; Layout.preferredWidth: 100 }
                        Switch { id: xmetUsb; checked: true }
                        Label { text: xmetUsb.checked ? "USB (direct)" : "Network"; opacity: 0.6 }
                    }

                    RowLayout {
                        spacing: 8
                        Label {
                            id: xmetTestLabel
                            text: ""
                            opacity: 0.7
                            Layout.fillWidth: true
                        }
                        Item { Layout.fillWidth: true }
                        Button {
                            text: "Apply"
                            implicitHeight: 40
                            Material.background: "#388E3C"
                            Material.foreground: "#ffffff"
                            onClicked: backend.updateXmetConfig({
                                ip: xmetIp.text,
                                port: parseInt(xmetPort.text),
                                persist: true
                            })
                        }
                    }
                }
            }

            // === PLC Connection ===
            GroupBox {
                title: "PLC Connection (EtherNet/IP)"
                Layout.fillWidth: true
                Layout.margins: 16

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    RowLayout {
                        spacing: 8
                        Label { text: "PLC IP:"; Layout.preferredWidth: 100 }
                        TextField {
                            id: plcIp
                            text: "192.168.1.100"
                            Layout.preferredWidth: 200
                            implicitHeight: 44
                        }
                        Label { text: "Slot:"; Layout.preferredWidth: 40 }
                        TextField {
                            id: plcSlot
                            text: "0"
                            Layout.preferredWidth: 60
                            implicitHeight: 44
                        }
                        Button {
                            text: "Test Connection"
                            implicitHeight: 44
                            Material.background: "#1976D2"
                            Material.foreground: "#ffffff"
                            onClicked: {
                                plcStatus.color = "#FFC107"  // Yellow = testing
                                plcTestLabel.text = "Testing..."
                                backend.testPlcConnection(plcIp.text, parseInt(plcSlot.text))
                            }
                        }
                        Rectangle {
                            id: plcStatus
                            width: 16; height: 16; radius: 8
                            color: "#666"
                        }
                    }

                    RowLayout {
                        spacing: 8
                        Label { text: "Tag Prefix:"; Layout.preferredWidth: 100 }
                        TextField {
                            id: plcTagPrefix
                            text: "XMET"
                            Layout.preferredWidth: 200
                            implicitHeight: 44
                        }
                    }

                    RowLayout {
                        spacing: 8
                        Label {
                            id: plcTestLabel
                            text: ""
                            opacity: 0.7
                            Layout.fillWidth: true
                        }
                        Item { Layout.fillWidth: true }
                        Button {
                            text: "Apply"
                            implicitHeight: 40
                            Material.background: "#388E3C"
                            Material.foreground: "#ffffff"
                            onClicked: backend.updatePlcConfig({
                                ip: plcIp.text,
                                slot: parseInt(plcSlot.text),
                                tag_prefix: plcTagPrefix.text,
                                persist: true
                            })
                        }
                    }
                }
            }

            // === Gaia Fleet Controller ===
            GroupBox {
                title: "Gaia Fleet Management"
                Layout.fillWidth: true
                Layout.margins: 16

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    RowLayout {
                        spacing: 8
                        Label { text: "Server URL:"; Layout.preferredWidth: 100 }
                        TextField {
                            id: gaiaUrl
                            text: "http://gaia.local:8200"
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }
                        Button {
                            text: "Test Connection"
                            implicitHeight: 44
                            Material.background: "#1976D2"
                            Material.foreground: "#ffffff"
                            // TODO: Test Gaia connectivity
                        }
                        Rectangle {
                            width: 16; height: 16; radius: 8
                            color: "#666"
                        }
                    }

                    RowLayout {
                        spacing: 8
                        Label { text: "Box ID:"; Layout.preferredWidth: 100 }
                        TextField {
                            text: "PAN-001"
                            Layout.preferredWidth: 200
                            implicitHeight: 44
                        }
                    }
                }
            }

            // === User Feedback Buttons ===
            Rectangle {
                Layout.fillWidth: true
                Layout.margins: 16
                Layout.preferredHeight: 64
                radius: 8
                color: root.userFeedbackButtons ? Material.dialogColor : "#37474F"
                border.color: root.userFeedbackButtons ? Material.dividerColor : "#607D8B"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Label {
                        text: "User Feedback Buttons"
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Label {
                        text: root.userFeedbackButtons
                              ? "Arm/Ready/Repeat buttons visible on Live Status"
                              : "PLC has full control. Buttons hidden."
                        opacity: 0.6
                        Layout.fillWidth: true
                    }

                    Switch {
                        checked: root.userFeedbackButtons
                        onCheckedChanged: root.userFeedbackButtons = checked
                    }
                }
            }

            // === On-Screen Keyboard ===
            Rectangle {
                Layout.fillWidth: true
                Layout.margins: 16
                Layout.preferredHeight: 64
                radius: 8
                color: root.onScreenKeyboardEnabled ? Material.dialogColor : "#37474F"
                border.color: root.onScreenKeyboardEnabled ? Material.dividerColor : "#607D8B"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    Label {
                        text: "On-Screen Keyboard"
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Label {
                        text: root.onScreenKeyboardEnabled
                              ? "Touch keyboard enabled for text entry"
                              : "Using hardware keyboard for text entry"
                        opacity: 0.6
                        Layout.fillWidth: true
                    }

                    Switch {
                        checked: root.onScreenKeyboardEnabled
                        onCheckedChanged: root.onScreenKeyboardEnabled = checked
                    }
                }
            }

            // === Compliance Mode ===
            GroupBox {
                title: "Compliance Mode (CFR 21 Part 11)"
                Layout.fillWidth: true
                Layout.margins: 16

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    // Status row
                    RowLayout {
                        spacing: 12

                        Rectangle {
                            width: 16; height: 16; radius: 8
                            color: root.complianceMode ? "#4CAF50" : "#666"
                        }

                        Label {
                            text: root.complianceMode ? "Compliance mode is ACTIVE"
                                                      : "Compliance mode is INACTIVE"
                            font.pixelSize: 16
                            font.bold: root.complianceMode
                        }

                        Item { Layout.fillWidth: true }

                        Label {
                            text: root.complianceMode
                                  ? "Logged in as: " + root.currentUser + " (" + root.currentRole + ")"
                                  : ""
                            font.pixelSize: 12
                            opacity: 0.6
                            visible: root.complianceMode
                        }
                    }

                    // Compliance actions
                    RowLayout {
                        spacing: 8

                        Button {
                            text: "Activate Compliance"
                            implicitHeight: 48
                            visible: !root.complianceMode
                            Material.background: "#1976D2"
                            Material.foreground: "#ffffff"
                            onClicked: {
                                if (root.demoMode) {
                                    // In demo mode, just enable compliance and show login
                                    root.complianceMode = true
                                    root.showLoginDialog()
                                } else {
                                    activationErrorLabel.visible = false
                                    activateComplianceDialog.open()
                                }
                            }
                        }

                        Button {
                            text: "Manage Users"
                            implicitHeight: 48
                            visible: root.complianceMode
                                     && root.currentRole === "administrator"
                            Material.background: "#1976D2"
                            Material.foreground: "#ffffff"
                            onClicked: root.showUserManagementDialog()
                        }

                        Button {
                            text: "System Reset"
                            implicitHeight: 48
                            visible: root.complianceMode
                                     && root.currentRole === "administrator"
                            Material.background: "#f44336"
                            Material.foreground: "#ffffff"
                            onClicked: root.showSystemResetDialog()
                        }
                    }
                }
            }

            // === Measurement Setup ===
            GroupBox {
                title: "Measurement Setup"
                Layout.fillWidth: true
                Layout.margins: 16

                GridLayout {
                    anchors.fill: parent
                    columns: 3
                    rowSpacing: 8
                    columnSpacing: 8

                    Button {
                        text: "Specification / Averaging"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 48
                        onClicked: root.showSpecificationSetupDialog()
                    }
                    Button {
                        text: "Line Library / Element Order"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 48
                        onClicked: root.showLineLibraryDialog()
                    }
                    Button {
                        text: "Metadata Fields"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 48
                        onClicked: root.showMetadataSetupDialog()
                    }
                    Button {
                        text: "Scanner Setup"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 48
                        onClicked: root.showScannerSetupDialog()
                    }
                    Button {
                        text: "Camera Setup"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 48
                        onClicked: root.showCameraSetupDialog()
                    }
                    Button {
                        text: "Data Management"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 48
                        onClicked: root.showDataManagementDialog()
                    }
                }
            }

            // === Config Status ===
            Label {
                id: configStatusLabel
                text: ""
                Layout.fillWidth: true
                Layout.margins: 16
                font.pixelSize: 14
                visible: text.length > 0
            }

            // === Message Traffic Viewer ===
            GroupBox {
                title: "Message Traffic"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 16
                Layout.minimumHeight: 200

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 4

                    RowLayout {
                        spacing: 8

                        ComboBox {
                            id: trafficFilter
                            model: ["All", "X-MET (XAPI)", "PLC (EtherNet/IP)", "Backend API", "Gaia"]
                            Layout.preferredWidth: 200
                            implicitHeight: 40
                        }

                        Button {
                            text: "Clear"
                            flat: true
                            implicitHeight: 40
                            onClicked: trafficLog.text = ""
                        }

                        Item { Layout.fillWidth: true }

                        Switch {
                            id: autoScroll
                            checked: true
                        }
                        Label { text: "Auto-scroll"; opacity: 0.6 }
                    }

                    // Log viewer
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        TextArea {
                            id: trafficLog
                            readOnly: true
                            font.family: "monospace"
                            font.pixelSize: 12
                            wrapMode: TextEdit.Wrap
                            text: "[2026-03-19 09:00:01] XAPI >> GET /deviceinfo\n" +
                                  "[2026-03-19 09:00:01] XAPI << 200 OK (X-MET8000, SN: DEMO-001)\n" +
                                  "[2026-03-19 09:00:02] PLC  >> Read XMET.Status\n" +
                                  "[2026-03-19 09:00:02] PLC  << XMET.Status = 1 (IDLE)\n" +
                                  "[2026-03-19 09:00:05] API  >> GET /api/v1/status\n" +
                                  "[2026-03-19 09:00:05] API  << 200 {state: IDLE}\n" +
                                  "[2026-03-19 09:00:10] WS   << {event: state_changed, data: {state: IDLE}}\n"
                            color: Material.foreground
                        }
                    }
                }
            }
        }
    }

    // Compliance Activation Dialog
    Popup {
        id: activateComplianceDialog
        anchors.centerIn: parent
        width: 420
        height: 340
        modal: true

        Rectangle {
            anchors.fill: parent
            color: Material.dialogColor
            radius: 8
            border.color: Material.dividerColor

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 12

                Label {
                    text: "Activate Compliance Mode"
                    font.pixelSize: 18
                    font.bold: true
                }

                Label {
                    text: "Create the initial administrator account."
                    opacity: 0.6
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }

                TextField {
                    id: activateUsername
                    placeholderText: "Admin username"
                    Layout.fillWidth: true
                    implicitHeight: 44
                }

                TextField {
                    id: activateDisplayName
                    placeholderText: "Display name"
                    Layout.fillWidth: true
                    implicitHeight: 44
                }

                TextField {
                    id: activatePassword
                    placeholderText: "Password (8+ chars, upper, digit, special)"
                    echoMode: TextInput.Password
                    Layout.fillWidth: true
                    implicitHeight: 44
                }

                Label {
                    id: activationErrorLabel
                    text: ""
                    color: "#f44336"
                    visible: false
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item { Layout.fillWidth: true }

                    Button {
                        text: "Cancel"
                        onClicked: activateComplianceDialog.close()
                    }

                    Button {
                        text: "Activate"
                        Material.background: "#1976D2"
                        Material.foreground: "#ffffff"
                        onClicked: {
                            backend.activateCompliance(
                                activateUsername.text,
                                activatePassword.text,
                                activateDisplayName.text
                            )
                            activateComplianceDialog.close()
                        }
                    }
                }
            }
        }
    }

    // Recovery Key Dialog (shown after successful activation)
    Popup {
        id: recoveryKeyDialog
        anchors.centerIn: parent
        width: 500
        height: 260
        modal: true
        closePolicy: Popup.NoAutoClose

        Rectangle {
            anchors.fill: parent
            color: Material.dialogColor
            radius: 8
            border.color: "#FF9800"
            border.width: 2

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 12

                Label {
                    text: "Save Your Recovery Key"
                    font.pixelSize: 18
                    font.bold: true
                    color: "#FF9800"
                }

                Label {
                    text: "This key can reset the admin password if locked out.\nIt will NOT be shown again. Store it securely."
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    opacity: 0.8
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    color: Qt.darker(Material.backgroundColor, 1.2)
                    radius: 4
                    border.color: Material.dividerColor

                    TextInput {
                        id: recoveryKeyText
                        anchors.fill: parent
                        anchors.margins: 8
                        readOnly: true
                        selectByMouse: true
                        font.family: "monospace"
                        font.pixelSize: 14
                        color: Material.foreground
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item { Layout.fillWidth: true }

                    Button {
                        text: "I Have Saved the Key"
                        Material.background: "#FF9800"
                        Material.foreground: "#ffffff"
                        onClicked: recoveryKeyDialog.close()
                    }
                }
            }
        }
    }
}
