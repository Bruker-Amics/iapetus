import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "controls"
import "dialogs"

// main.qml -- Root ApplicationWindow with TabBar navigation.
// Five tabs: Live Status, Spectrum, History, Trends, Audit.
// Audit tab visible only when compliance mode is active.

ApplicationWindow {
    id: root
    visible: true
    width: 1024
    height: 768
    title: "iapetus - Panthalassa Operator GUI"
    property bool darkMode: config.darkMode

    // Purple accent: light on dark background, dark on light background
    readonly property color accentPurple: darkMode ? "#CE93D8" : "#7B1FA2"
    readonly property color tabBarBg: darkMode ? "#1e1e1e" : "#f0f0f0"
    readonly property color contentBg: darkMode ? "#121212" : "#fafafa"

    Material.theme: darkMode ? Material.Dark : Material.Light
    Material.accent: accentPurple
    Material.primary: "#E4002B"    // Hitachi Red (header only)
    color: contentBg

    // Kiosk mode: remove window chrome
    flags: (typeof config !== "undefined" && config && config.kiosk)
           ? Qt.FramelessWindowHint | Qt.Window : Qt.Window
    visibility: (typeof config !== "undefined" && config && (config.kiosk || config.fullscreen))
                ? Window.FullScreen : Window.Windowed

    // Track current system status and compliance state
    property var currentStatus: null
    property bool testPassFail: true   // Shared test toggle (dev only)
    property bool demoMode: (typeof _startInDemo !== "undefined") ? _startInDemo : true
    property bool complianceMode: false
    property bool mustChangePassword: false

    // Active backend: switches between demo and real based on demoMode.
    // All tabs and dialogs reference this property (not a context property).
    // When demoMode toggles, Connections { target: backend } auto-rebind.
    readonly property var backend: demoMode ? _demoBackend : _backendClient

    // When switching from demo to real mode, connect the BackendClient
    onDemoModeChanged: {
        if (!demoMode) {
            // Reset state for the real backend
            currentStatus = null
            _backendClient.connectToBackend()
        } else {
            // Switching to demo: reset state, demo will provide its own data
            currentStatus = null
        }
    }

    // System state: 4-state paradigm
    // "disconnected" = backend/X-MET not found (black)
    // "disarmed"     = connected but not armed (dark yellow)
    // "armed"        = ready to measure (green)
    // "error"        = fault state (red)
    property string systemState: "disconnected"  // derived from connection + arm + fault
    property bool systemArmed: false
    property bool userFeedbackButtons: config.userFeedbackButtons
    property int measurementDuration: config.defaultDuration
    property int selectedMethodId: config.defaultMethodId
    readonly property bool measuring: currentStatus !== null && currentStatus.state === "MEASURING"
    readonly property bool systemConnected: (typeof backend !== "undefined" && backend && backend.connected)
                                            && currentStatus !== null
                                            && currentStatus.xmetConnected

    // Derive system state from connection, arm, and fault status
    function updateSystemState() {
        if (!systemConnected) {
            systemState = "disconnected"
        } else if (currentStatus && currentStatus.state === "FAULT") {
            systemState = "error"
        } else if (systemArmed) {
            systemState = "armed"
        } else {
            systemState = "disarmed"
        }
    }

    onSystemArmedChanged: updateSystemState()
    onCurrentStatusChanged: updateSystemState()
    onSystemConnectedChanged: updateSystemState()

    // Shared element color assignments (accessible as root.elementColorMap across all tabs)
    property var elementColorMap: config.elementColorMap || ({})
    property string currentUser: ""
    property string currentRole: ""

    // On-screen keyboard setting
    property bool onScreenKeyboardEnabled: config.onScreenKeyboardEnabled

    // Persist user preferences back to config on change
    onDarkModeChanged: config.darkMode = darkMode
    onUserFeedbackButtonsChanged: config.userFeedbackButtons = userFeedbackButtons
    onMeasurementDurationChanged: config.defaultDuration = measurementDuration
    onSelectedMethodIdChanged: config.defaultMethodId = selectedMethodId
    onElementColorMapChanged: config.elementColorMap = elementColorMap
    onOnScreenKeyboardEnabledChanged: config.onScreenKeyboardEnabled = onScreenKeyboardEnabled

    // Camera setup state (shared with LiveStatusTab/CollectTab)
    // Synced from CameraSetupDialog.cameras on Apply; defaults match dialog initial state
    property bool cameraOverviewActive: true
    property bool cameraOverviewPreview: true
    property string cameraOverviewCaptureMode: "automatic"
    property real cameraOverviewAspect: 9.0 / 16.0  // height/width ratio (16:9 default)
    property bool cameraDetailActive: false
    property bool cameraDetailPreview: false
    property string cameraDetailCaptureMode: "automatic"
    property real cameraDetailAspect: 9.0 / 16.0

    // Camera capture state (shared across tabs)
    // When a measurement completes, active cameras produce captured images.
    property bool camerasShowingCaptured: false
    property var lastCapturedImages: ["", "", ""]   // URLs per camera slot

    // Camera configuration array (synced from CameraSetupDialog)
    property var cameras: [
        { active: true, func: "overview", preview: true, captureMode: "automatic", fovMm: 0, scaleBarEnabled: false },
        { active: false, func: "detail", preview: false, captureMode: "automatic", fovMm: 0, scaleBarEnabled: false },
        { active: false, func: "qr", preview: false, captureMode: "automatic", fovMm: 0, scaleBarEnabled: false }
    ]

    // Demo captured image paths (empty in production; test images loaded via config)
    readonly property string _demoCam1: ""
    readonly property string _demoCam2: ""
    readonly property string _demoCam3: ""

    // Metadata fields (shared with LiveStatusTab/CollectTab)
    property var metadataFields: [
        { name: "Sample Name", dataType: "String", autoCount: false, countFormat: "",
          prefix: "", suffix: "", showOnCollect: true, showOnLive: true },
        { name: "Sample Number", dataType: "Integer", autoCount: true, countFormat: "%04d",
          prefix: "SN-", suffix: "", showOnCollect: true, showOnLive: true }
    ]
    property var metadataValues: ({})  // Current values keyed by field name
    property int autoCountValue: 1     // Running counter for auto-count fields

    // Resolution string to aspect ratio (height/width)
    function _resolutionAspect(resIndex) {
        // ["640x480", "1280x720", "1920x1080"]
        var aspects = [3.0/4.0, 9.0/16.0, 9.0/16.0]
        return (resIndex >= 0 && resIndex < aspects.length) ? aspects[resIndex] : 9.0/16.0
    }

    // Sync camera config from CameraSetupDialog on Apply
    function applyCameraConfig() {
        var cams = cameraSetupDialog.cameras
        var ov = false, ovPrev = false, ovMode = "automatic", ovAspect = 9.0/16.0
        var dt = false, dtPrev = false, dtMode = "automatic", dtAspect = 9.0/16.0
        for (var i = 0; i < cams.length; i++) {
            if (cams[i].active && cams[i].func === "overview") {
                ov = true; ovPrev = cams[i].preview; ovMode = cams[i].captureMode
                ovAspect = _resolutionAspect(cams[i].resolutionIndex)
            }
            if (cams[i].active && cams[i].func === "detail") {
                dt = true; dtPrev = cams[i].preview; dtMode = cams[i].captureMode
                dtAspect = _resolutionAspect(cams[i].resolutionIndex)
            }
        }
        cameraOverviewActive = ov
        cameraOverviewPreview = ovPrev
        cameraOverviewCaptureMode = ovMode
        cameraOverviewAspect = ovAspect
        cameraDetailActive = dt
        cameraDetailPreview = dtPrev
        cameraDetailCaptureMode = dtMode
        cameraDetailAspect = dtAspect

        // Sync cameras array for MediaStrip consumption
        var camArr = []
        for (var j = 0; j < cams.length; j++) {
            camArr.push({
                active: cams[j].active,
                func: cams[j].func,
                preview: cams[j].preview,
                captureMode: cams[j].captureMode,
                fovMm: cams[j].fovMm || 0,
                scaleBarEnabled: cams[j].scaleBarEnabled || false
            })
        }
        cameras = camArr
    }

    // Sync metadata config from MetadataSetupDialog on Apply
    function applyMetadataConfig() {
        metadataFields = metadataSetupDialog.metadataFields.slice()
    }

    // Advance auto-count fields after each measurement
    function advanceAutoCountFields() {
        var vals = Object.assign({}, metadataValues)
        for (var i = 0; i < metadataFields.length; i++) {
            var f = metadataFields[i]
            if (f.autoCount) {
                var formatted = f.prefix
                if (f.countFormat) {
                    // Simple %0Nd formatting
                    var s = autoCountValue.toString()
                    var match = f.countFormat.match(/%0?(\d+)d/)
                    if (match) {
                        var width = parseInt(match[1])
                        while (s.length < width) s = "0" + s
                    }
                    formatted += s
                } else {
                    formatted += autoCountValue.toString()
                }
                formatted += f.suffix
                vals[f.name] = formatted
            }
        }
        metadataValues = vals
        autoCountValue++
    }

    // Functions accessible from child components (Loaders can't see ids in main.qml)
    function showLoginDialog() {
        loginDialog.sessionExpired = false
        loginDialog.visible = true
    }
    function showUserManagementDialog() { userManagementDialog.open() }
    function showSystemResetDialog() { systemResetDialog.open() }
    function showSpecificationSetupDialog() { specificationSetupDialog.open() }
    function showLineLibraryDialog() { lineLibraryDialog.open() }
    function showMetadataSetupDialog() { metadataSetupDialog.open() }
    function showScannerSetupDialog() { scannerSetupDialog.open() }
    function showCameraSetupDialog() { cameraSetupDialog.open() }
    function showDataManagementDialog() { dataManagementDialog.open() }

    // Initialize on startup
    Component.onCompleted: {
        advanceAutoCountFields()
        applyCameraConfig()
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onStatusUpdated(status) {
            root.currentStatus = status
            // When a new measurement starts, switch cameras back to live
            if (status && status.state === "MEASURING")
                root.camerasShowingCaptured = false
        }
        function onMeasurementComplete(result) {
            // Advance auto-count metadata fields after each measurement
            root.advanceAutoCountFields()

            // Set captured images for active cameras
            var imgs = ["", "", ""]
            if (result && result.capturedImages) {
                // Real backend provides captured images
                imgs = result.capturedImages
            } else if (root.demoMode) {
                // Demo mode: use demo images for active cameras
                var demoImgs = [root._demoCam1, root._demoCam2, root._demoCam3]
                for (var i = 0; i < root.cameras.length; i++) {
                    if (root.cameras[i].active)
                        imgs[i] = demoImgs[i]
                }
            }
            root.lastCapturedImages = imgs
            root.camerasShowingCaptured = true
        }
        function onLogReceived(entry) {
            logLabel.text = entry.timestamp + " [" + entry.level + "] " + entry.message
        }
        function onSessionExpired() {
            loginDialog.sessionExpired = true
            loginDialog.visible = true
        }
        function onLoginResult(success, error, username, role, displayName, mustChange) {
            if (success) {
                loginDialog.visible = false
                loginDialog.sessionExpired = false
                root.currentUser = displayName || username
                root.currentRole = role
                root.complianceMode = true
                if (mustChange) {
                    root.mustChangePassword = true
                    passwordChangeDialog.forced = true
                    passwordChangeDialog.open()
                }
            }
        }
        function onComplianceResetComplete() {
            root.complianceMode = false
            root.currentUser = ""
            root.currentRole = ""
            root.mustChangePassword = false
        }

        // Phase 3: Metadata schema signal handler
        function onMetadataSchemaReady(fields) {
            root.metadataFields = fields
        }

        // Error reporting from C++ backend
        function onErrorOccurred(context, message) {
            errorToast.show(message)
        }
    }

    // Toast-style error notification bar (bottom-center, auto-dismiss)
    Rectangle {
        id: errorToast
        z: 999
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 80
        width: Math.min(parent.width - 40, errorToastLabel.implicitWidth + 32)
        height: errorToastLabel.implicitHeight + 20
        radius: 6
        color: "#D32F2F"
        opacity: 0
        visible: opacity > 0

        Label {
            id: errorToastLabel
            anchors.centerIn: parent
            width: parent.width - 24
            wrapMode: Text.WordWrap
            color: "#ffffff"
            font.pixelSize: 12
        }

        function show(msg) {
            errorToastLabel.text = msg
            opacity = 1.0
            errorToastTimer.restart()
        }

        Timer {
            id: errorToastTimer
            interval: 6000
            onTriggered: errorToast.opacity = 0
        }

        Behavior on opacity { NumberAnimation { duration: 300 } }
    }

    // Top banner: Hitachi logo, application title, connection indicators
    header: ToolBar {
        implicitHeight: 56

        background: Rectangle { color: root.darkMode ? "#2a2a2a" : "#E4002B" }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 12
            anchors.topMargin: 8
            anchors.bottomMargin: 8

            // Hitachi wordmark logo (white on red in light mode, red on grey in dark mode)
            Image {
                source: root.darkMode
                        ? "qrc:/qt/qml/Iapetus/resources/icons/hitachi-wordmark-red.svg"
                        : "qrc:/qt/qml/Iapetus/resources/icons/hitachi-wordmark-white.svg"
                Layout.preferredHeight: 36
                Layout.preferredWidth: 160
                fillMode: Image.PreserveAspectFit
                sourceSize.height: 36
            }

            Rectangle {
                width: 2
                Layout.fillHeight: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                color: root.darkMode ? "#666" : "#ffffff"
                opacity: 0.4
            }

            Label {
                text: "iapetus"
                font.pixelSize: 20
                font.bold: true
                color: root.darkMode ? "#e0e0e0" : "#ffffff"
            }

            Label {
                text: currentStatus ? currentStatus.xmetSerial : ""
                font.pixelSize: 14
                color: root.darkMode ? "#aaaaaa" : "#ffffff"
                opacity: 0.7
            }

            Item { Layout.fillWidth: true }

            // Connection status indicators: matches tab bar background, 3D depth
            Rectangle {
                Layout.preferredHeight: 40
                Layout.preferredWidth: statusRow.implicitWidth + 32
                color: root.tabBarBg
                radius: 6

                // 3D depth: inner shadow at top, highlight at bottom
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.3) }
                        GradientStop { position: 0.15; color: "transparent" }
                        GradientStop { position: 0.85; color: "transparent" }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.05) }
                    }
                }

                // Subtle border for depth
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.color: Qt.rgba(1, 1, 1, 0.08)
                    border.width: 1
                }

                RowLayout {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 14

                    StatusIndicator {
                        label: "X-MET"
                        state: currentStatus && currentStatus.xmetConnected ? "connected" : "disconnected"
                        textColor: root.darkMode ? "#ffffff" : "#333333"
                    }

                    StatusIndicator {
                        label: "PLC"
                        state: currentStatus && currentStatus.plcConnected ? "connected" : "disconnected"
                        textColor: root.darkMode ? "#ffffff" : "#333333"
                    }

                    StatusIndicator {
                        label: "Backend"
                        state: (typeof backend !== "undefined" && backend && backend.connected)
                               ? "connected" : "disconnected"
                        textColor: root.darkMode ? "#ffffff" : "#333333"
                    }
                }
            }

            // Clickable user badge (opens UserMenuPopup)
            Rectangle {
                visible: root.complianceMode && root.currentUser !== ""
                Layout.preferredHeight: 36
                Layout.preferredWidth: userBadgeRow.implicitWidth + 24
                color: root.darkMode ? "#333333" : "#c62828"
                radius: 18

                RowLayout {
                    id: userBadgeRow
                    anchors.centerIn: parent
                    spacing: 6

                    Label {
                        text: root.currentUser
                        font.pixelSize: 12
                        color: root.darkMode ? "#aaaaaa" : "#ffffff"
                    }

                    Label {
                        text: "\u25BE"  // Down triangle
                        font.pixelSize: 10
                        color: root.darkMode ? "#888888" : "#ffffff"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: userMenuPopup.open()
                }
            }

            // Dark/Light theme toggle with dark grey background
            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: themeRow.implicitWidth + 16
                color: darkMode ? "#333333" : "#e0e0e0"
                radius: 18

                RowLayout {
                    id: themeRow
                    anchors.centerIn: parent
                    spacing: 2

                    Label {
                        text: "\u2600"
                        font.pixelSize: 16
                        color: darkMode ? "#888" : "#FF9800"
                    }
                    Switch {
                        id: themeSwitch
                        checked: root.darkMode
                        onCheckedChanged: root.darkMode = checked
                        Material.accent: "#888888"
                    }
                    Label {
                        text: "\u263E"
                        font.pixelSize: 16
                        color: darkMode ? "#bbdefb" : "#888"
                    }
                }
            }
        }
    }

    // System status bar: 4-state paradigm
    // DISCONNECTED (black) | DISARMED (dark yellow) | ARMED (green) | ERROR (red)
    Rectangle {
        id: armBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 48
        color: {
            switch (root.systemState) {
            case "disconnected": return "#1a1a1a"
            case "disarmed":     return "#5D4037"
            case "armed":        return root.measuring ? "#E65100" : "#1B5E20"
            case "error":        return "#B71C1C"
            default:             return "#1a1a1a"
            }
        }
        border.color: {
            switch (root.systemState) {
            case "disconnected": return "#444444"
            case "disarmed":     return "#FF8F00"
            case "armed":        return root.measuring ? "#FF9800" : "#4CAF50"
            case "error":        return "#f44336"
            default:             return "#444444"
            }
        }
        border.width: 2

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            // State icon
            Label {
                text: {
                    switch (root.systemState) {
                    case "disconnected": return "\u26AC"   // empty circle
                    case "disarmed":     return "\u26A0"   // warning triangle
                    case "armed":        return root.measuring ? "\u2622" : "\u2714"  // radiation / checkmark
                    case "error":        return "\u26D4"   // no entry
                    default:             return "\u26AC"
                    }
                }
                font.pixelSize: 24
                color: {
                    switch (root.systemState) {
                    case "disconnected": return "#666666"
                    case "disarmed":     return "#FFB300"
                    case "armed":        return root.measuring ? "#FFEB3B" : "#ffffff"
                    case "error":        return "#ffffff"
                    default:             return "#666666"
                    }
                }
            }

            // Status text
            Label {
                text: {
                    if (root.measuring) return "X-RAY ON"
                    switch (root.systemState) {
                    case "disconnected": return "SYSTEM DISCONNECTED"
                    case "disarmed":     return "SYSTEM DISARMED"
                    case "armed":        return "SYSTEM ARMED"
                    case "error":        return "SYSTEM ERROR"
                    default:             return "UNKNOWN"
                    }
                }
                font.pixelSize: 18
                font.bold: true
                font.letterSpacing: root.measuring ? 4 : 2
                color: {
                    switch (root.systemState) {
                    case "disconnected": return "#888888"
                    case "disarmed":     return "#FFB300"
                    case "armed":        return root.measuring ? "#FFEB3B" : "#ffffff"
                    case "error":        return "#ffffff"
                    default:             return "#888888"
                    }
                }
            }

            // Sub-status detail
            Label {
                text: {
                    if (root.measuring && root.currentStatus)
                        return ""
                    switch (root.systemState) {
                    case "disconnected":
                        var parts = []
                        if (!(typeof backend !== "undefined" && backend && backend.connected))
                            parts.push("Backend offline")
                        if (root.currentStatus && !root.currentStatus.xmetConnected)
                            parts.push("X-MET not found")
                        if (!root.currentStatus)
                            parts.push("No status")
                        return parts.length > 0 ? parts.join(" | ") : "Waiting for connection..."
                    case "error":
                        return root.currentStatus && root.currentStatus.faultMessage
                               ? root.currentStatus.faultMessage : "Unknown fault"
                    default: return ""
                    }
                }
                font.pixelSize: 12
                opacity: 0.7
                color: root.systemState === "disconnected" ? "#888888" : "#ffffff"
                visible: text.length > 0
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Item { Layout.fillWidth: true }

            // Radiation symbol when measuring (right side)
            Label {
                text: "\u2622"
                font.pixelSize: 24
                color: "#FFEB3B"
                visible: root.measuring

                SequentialAnimation on opacity {
                    running: root.measuring
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 400 }
                    NumberAnimation { to: 1.0; duration: 400 }
                }
            }

            // Action button: ARM / DISARM / RESET
            Rectangle {
                Layout.preferredWidth: 120
                Layout.preferredHeight: 36
                radius: 4
                visible: !root.measuring && root.systemState !== "disconnected"
                color: {
                    switch (root.systemState) {
                    case "disarmed": return "#4CAF50"    // ARM button = green
                    case "armed":    return "#FF8F00"    // DISARM button = amber
                    case "error":    return "#FF9800"    // RESET button = orange
                    default:         return "#555555"
                    }
                }

                Label {
                    anchors.centerIn: parent
                    text: {
                        switch (root.systemState) {
                        case "disarmed": return "ARM"
                        case "armed":    return "DISARM"
                        case "error":    return "RESET"
                        default:         return ""
                        }
                    }
                    font.pixelSize: 14
                    font.bold: true
                    font.letterSpacing: 2
                    color: "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.systemState === "error") {
                            if (typeof backend !== "undefined")
                                backend.resetFault()
                        } else {
                            root.systemArmed = !root.systemArmed
                        }
                    }
                }
            }
        }
    }

    // Tab navigation: light grey text, purple highlight on active tab
    TabBar {
        id: tabBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: armBar.bottom
        Material.accent: root.accentPurple

        background: Rectangle { color: root.tabBarBg }

        TabButton {
            text: "Live Status"
            Material.foreground: tabBar.currentIndex === 0 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 0
        }
        TabButton {
            text: "Collect"
            Material.foreground: tabBar.currentIndex === 1 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 1
            visible: !root.complianceMode
                     || root.currentRole === "analyst"
                     || root.currentRole === "administrator"
        }
        TabButton {
            text: "Results"
            Material.foreground: tabBar.currentIndex === 2 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 2
        }
        TabButton {
            text: "History"
            Material.foreground: tabBar.currentIndex === 3 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 3
        }
        TabButton {
            text: "Trends"
            Material.foreground: tabBar.currentIndex === 4 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 4
        }
        TabButton {
            text: "Config"
            Material.foreground: tabBar.currentIndex === 5 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 5
        }
        TabButton {
            text: "Audit"
            Material.foreground: tabBar.currentIndex === 6 ? root.accentPurple : "#aaaaaa"
            font.bold: tabBar.currentIndex === 6
            visible: root.complianceMode
                     && (root.currentRole === "analyst" || root.currentRole === "administrator")
        }
    }

    // Tab content area using Loader for lazy loading
    StackLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabBar.bottom
        anchors.bottom: parent.bottom
        currentIndex: tabBar.currentIndex

        Loader {
            active: tabBar.currentIndex === 0
            source: "LiveStatusTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 1
            source: "CollectTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 2
            source: "SpectrumViewerTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 3
            source: "HistoryTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 4
            source: "TrendsTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 5
            source: "ConfigTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 6
            source: "AuditTab.qml"
        }
    }

    // Status bar: log stream and timestamp
    footer: ToolBar {
        id: statusBar
        background: Rectangle { color: root.darkMode ? "#1e1e1e" : undefined }
        RowLayout {
            anchors.fill: parent
            anchors.margins: 4

            Label {
                id: logLabel
                text: "Ready"
                font.pixelSize: 12
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                text: Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm:ss")
                font.pixelSize: 12
            }
        }
    }

    // Login dialog overlay (shown when compliance mode requires authentication)
    LoginDialog {
        id: loginDialog
        visible: false
    }

    // User menu popup (header dropdown)
    UserMenuPopup {
        id: userMenuPopup
        currentUser: root.currentUser
        currentRole: root.currentRole
        x: parent.width - width - 16
        y: 56  // Below header toolbar

        onChangePasswordRequested: passwordChangeDialog.open()
        onManageUsersRequested: userManagementDialog.open()
        onSystemResetRequested: systemResetDialog.open()
        onLogoutRequested: {
            if (typeof backend !== "undefined")
                backend.logout()
            root.currentUser = ""
            root.currentRole = ""
            loginDialog.sessionExpired = false
            loginDialog.visible = true
        }
    }

    // Password change dialog
    PasswordChangeDialog {
        id: passwordChangeDialog
    }

    // User management dialog (admin only)
    UserManagementDialog {
        id: userManagementDialog
    }

    // Admin password recovery dialog
    AdminPasswordResetDialog {
        id: adminRecoveryDialog
    }

    // System reset dialog (admin only)
    SystemResetDialog {
        id: systemResetDialog
    }

    // Specification & Averaging setup dialog
    SpecificationSetupDialog {
        id: specificationSetupDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        onOpened: backend.fetchSpecification()
        onApplied: {
            // Push specification to clymene
            backend.updateSpecification({
                grade_thresholds: specificationSetupDialog.currentSpec
                    ? specificationSetupDialog.currentSpec.thresholds || {}
                    : {},
                element_limits: specificationSetupDialog.currentSpec
                    ? specificationSetupDialog.currentSpec.elements || {}
                    : {}
            })
            // Push averaging config to clymene
            backend.updateMeasurementConfig({
                averaging: {
                    enabled: specificationSetupDialog.avgMode === "local"
                             && specificationSetupDialog.numMeasurements > 1,
                    count: specificationSetupDialog.numMeasurements
                },
                persist: true
            })
        }
    }

    // Line Library & Element Order dialog
    LineLibraryDialog {
        id: lineLibraryDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        onOpened: backend.fetchElementLibrary()
        onApplied: {
            // Build display order and line library from dialog state
            var displayOrder = []
            var lineLib = {}
            for (var i = 0; i < lineLibraryDialog.elementLines.length; i++) {
                var el = lineLibraryDialog.elementLines[i]
                if (el.visible) {
                    displayOrder.push(el.symbol)
                }
                var lines = {}
                if (el.Ka > 0) lines["Ka"] = el.Ka
                if (el.Kb > 0) lines["Kb"] = el.Kb
                if (el.La > 0) lines["La"] = el.La
                if (el.Lb > 0) lines["Lb"] = el.Lb
                lineLib[el.symbol] = lines
            }
            backend.updateElementLibrary({
                display_order: displayOrder,
                line_library: lineLib
            })
        }
    }

    // Metadata setup dialog
    MetadataSetupDialog {
        id: metadataSetupDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        onOpened: backend.fetchMetadataSchema()
        onApplied: {
            root.applyMetadataConfig()
            backend.updateMetadataSchema(metadataSetupDialog.metadataFields)
        }
    }

    // Scanner setup dialog
    ScannerSetupDialog {
        id: scannerSetupDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    // Camera setup dialog
    CameraSetupDialog {
        id: cameraSetupDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        onApplied: root.applyCameraConfig()
    }

    // Data management dialog
    DataManagementDialog {
        id: dataManagementDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    // Camera preview dialog (full-screen image viewer)
    CameraPreviewDialog {
        id: cameraPreviewDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    // On-screen keyboard
    OnScreenKeyboard {
        id: onScreenKeyboard
        parent: Overlay.overlay
        anchors.centerIn: parent

        onAccepted: function(text) {
            if (onScreenKeyboard.targetField) {
                onScreenKeyboard.targetField.text = text
                onScreenKeyboard.targetField = null
            }
        }
        onRejected: {
            onScreenKeyboard.targetField = null
        }
    }

    // Global focus interceptor: opens on-screen keyboard when a TextField is tapped
    // and onScreenKeyboardEnabled is true. Uses Connections on the window's activeFocusItem.
    Connections {
        target: root
        function onActiveFocusItemChanged() {
            if (!root.onScreenKeyboardEnabled) return
            if (onScreenKeyboard.visible) return  // Don't re-trigger while keyboard is open

            var item = root.activeFocusItem
            if (!item) return

            // Check if the focused item is a TextField (or TextInput inside one)
            var target = item
            // Walk up to find the TextField if we landed on the internal TextInput
            for (var i = 0; i < 5 && target; i++) {
                if (target instanceof TextField) {
                    // Don't open keyboard for the keyboard's own input field
                    if (target === onScreenKeyboard.contentItem || _isChildOf(target, onScreenKeyboard)) return

                    onScreenKeyboard.targetField = target
                    onScreenKeyboard.promptText = target.placeholderText || "Enter text"
                    onScreenKeyboard.displayText = target.text
                    // Steal focus away so the keyboard gets it
                    target.focus = false
                    onScreenKeyboard.open()
                    return
                }
                target = target.parent
            }
        }
    }

    // Helper: check if an item is a descendant of a given ancestor
    function _isChildOf(item, ancestor) {
        var p = item
        while (p) {
            if (p === ancestor) return true
            p = p.parent
        }
        return false
    }
}
