// main.qml -- Root ApplicationWindow with TabBar navigation.
// Five tabs: Live Status, Spectrum, History, Trends, Audit.
// Audit tab visible only when compliance mode is active.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "controls"

ApplicationWindow {
    id: root
    visible: true
    width: 1024
    height: 768
    title: "iapetus - Panthalassa Operator GUI"

    // Kiosk mode: remove window chrome
    flags: config.kiosk ? Qt.FramelessWindowHint | Qt.Window : Qt.Window
    visibility: (config.kiosk || config.fullscreen)
                ? Window.FullScreen : Window.Windowed

    // Track current system status and compliance state
    property var currentStatus: null
    property bool complianceMode: false
    property string currentUser: ""
    property string currentRole: ""

    Connections {
        target: backend
        function onStatusUpdated(status) {
            root.currentStatus = status
        }
        function onLogReceived(entry) {
            logLabel.text = entry.timestamp + " [" + entry.level + "] " + entry.message
        }
        function onSessionExpired() {
            loginDialog.visible = true
        }
        function onLoginResult(success, error) {
            if (success) {
                loginDialog.visible = false
            }
        }
    }

    // Top banner: application title, serial number, connection indicators
    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            anchors.margins: 8

            Label {
                text: "iapetus"
                font.pixelSize: 20
                font.bold: true
            }

            Label {
                text: currentStatus ? currentStatus.xmetSerial : ""
                font.pixelSize: 14
                color: "#aaa"
            }

            Item { Layout.fillWidth: true }

            // Connection status indicators
            StatusIndicator {
                label: "X-MET"
                state: currentStatus && currentStatus.xmetConnected ? "connected" : "disconnected"
            }

            StatusIndicator {
                label: "PLC"
                state: currentStatus && currentStatus.plcConnected ? "connected" : "disconnected"
            }

            StatusIndicator {
                label: "Backend"
                state: backend.connected ? "connected" : "disconnected"
            }

            Label {
                text: root.currentUser
                visible: root.complianceMode && root.currentUser !== ""
                font.pixelSize: 12
                color: "#aaa"
            }
        }
    }

    // Tab navigation
    TabBar {
        id: tabBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        TabButton { text: "Live Status" }
        TabButton { text: "Spectrum" }
        TabButton { text: "History" }
        TabButton { text: "Trends" }
        TabButton {
            text: "Audit"
            visible: root.complianceMode
                     && (root.currentRole === "analyst" || root.currentRole === "administrator")
        }
    }

    // Tab content area using Loader for lazy loading
    StackLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabBar.bottom
        anchors.bottom: statusBar.top
        currentIndex: tabBar.currentIndex

        Loader {
            active: tabBar.currentIndex === 0
            source: "LiveStatusTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 1
            source: "SpectrumViewerTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 2
            source: "HistoryTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 3
            source: "TrendsTab.qml"
        }
        Loader {
            active: tabBar.currentIndex === 4
            source: "AuditTab.qml"
        }
    }

    // Status bar: log stream and timestamp
    footer: ToolBar {
        id: statusBar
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
        anchors.centerIn: parent
    }
}
