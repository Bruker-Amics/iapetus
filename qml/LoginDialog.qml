import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// LoginDialog.qml -- Login overlay dialog for compliance mode.
// Full-screen overlay with dimmed background. Shown when clymene has
// compliance mode enabled and requires JWT authentication.
// Touch-friendly layout; no keyboard required (on-screen virtual keypad support).

// Full-screen overlay that blocks all interaction behind the login form
Rectangle {
    id: loginDialog
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    // Designer-safe root: resolves to ApplicationWindow at runtime,
    // provides sensible defaults when opened standalone in Qt Design Studio
    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property bool darkMode: true
        property bool demoMode: true
        property color accentPurple: "#CE93D8"
    }

    // Session expired vs first login
    property bool sessionExpired: false

    // Lockout state (set from 401 response)
    property string lockoutMessage: ""

    anchors.fill: parent
    z: 1000  // Always on top

    // Dimmed background overlay
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.7)
    }

    // Prevent clicks from passing through
    MouseArea {
        anchors.fill: parent
    }

    // Center login card
    Rectangle {
        id: loginCard
        anchors.centerIn: parent
        width: 420
        height: cardContent.implicitHeight + 48
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 12

        ColumnLayout {
            id: cardContent
            anchors.fill: parent
            anchors.margins: 24
            spacing: 16

            // Hitachi logo
            Image {
                source: root.darkMode
                        ? "qrc:/qt/qml/Iapetus/resources/icons/hitachi-wordmark-red.svg"
                        : "qrc:/qt/qml/Iapetus/resources/icons/hitachi-wordmark-white.svg"
                Layout.preferredHeight: 32
                Layout.preferredWidth: 140
                Layout.alignment: Qt.AlignHCenter
                fillMode: Image.PreserveAspectFit
                sourceSize.height: 32
            }

            Label {
                text: loginDialog.sessionExpired ? "Session Expired"
                                                  : "Login Required"
                font.pixelSize: 24
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: loginDialog.sessionExpired
                      ? "Your session has expired. Please re-authenticate."
                      : "Compliance mode is active. Please authenticate."
                font.pixelSize: 14
                opacity: 0.6
                Layout.alignment: Qt.AlignHCenter
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }

            // Demo mode badge + credentials hint
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                visible: root.demoMode

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: demoBadgeLabel.implicitWidth + 24
                    color: "#1B5E20"
                    radius: 14

                    Label {
                        id: demoBadgeLabel
                        anchors.centerIn: parent
                        text: "(Demo Mode)"
                        font.pixelSize: 12
                        color: "#ffffff"
                    }
                }

                Label {
                    text: "admin \u2192 administrator  |  analyst \u2192 analyst  |  anything \u2192 operator"
                    font.pixelSize: 11
                    font.family: "monospace"
                    opacity: 0.5
                    Layout.alignment: Qt.AlignHCenter
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                }

                Label {
                    text: "Any password accepted"
                    font.pixelSize: 11
                    opacity: 0.4
                    Layout.alignment: Qt.AlignHCenter
                }
            }

            TextField {
                id: usernameField
                placeholderText: "Username"
                Layout.fillWidth: true
                font.pixelSize: 16
                implicitHeight: 48
                enabled: lockoutMessage.length === 0
            }

            TextField {
                id: passwordField
                placeholderText: "Password"
                echoMode: TextInput.Password
                Layout.fillWidth: true
                font.pixelSize: 16
                implicitHeight: 48
                enabled: lockoutMessage.length === 0
                onAccepted: loginButton.clicked()
            }

            // Lockout message
            Label {
                text: loginDialog.lockoutMessage
                color: "#FF9800"
                visible: loginDialog.lockoutMessage.length > 0
                font.pixelSize: 14
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }

            // Error label
            Label {
                id: errorLabel
                text: ""
                color: "#f44336"
                visible: text.length > 0
                Layout.alignment: Qt.AlignHCenter
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }

            Button {
                id: loginButton
                text: "Login"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                enabled: usernameField.text.length > 0 && passwordField.text.length > 0
                         && lockoutMessage.length === 0
                onClicked: {
                    errorLabel.text = ""
                    loginDialog.lockoutMessage = ""
                    if (typeof backend !== "undefined")
                        backend.login(usernameField.text, passwordField.text)
                }
            }

            // Administrator Recovery link
            Label {
                text: "Administrator Recovery"
                font.pixelSize: 12
                color: root.accentPurple
                opacity: 0.8
                Layout.alignment: Qt.AlignHCenter

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: adminRecoveryDialog.open()
                }
            }
        }
    }

    // Handle login result from backend
    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onLoginResult(success, error, username, role, displayName, mustChange) {
            if (success) {
                loginDialog.visible = false
                loginDialog.sessionExpired = false
                loginDialog.lockoutMessage = ""
                usernameField.text = ""
                passwordField.text = ""
                errorLabel.text = ""
            } else {
                // Check for lockout in error message
                if (error.indexOf("locked") >= 0 || error.indexOf("Locked") >= 0) {
                    loginDialog.lockoutMessage = error
                } else {
                    errorLabel.text = error || "Login failed"
                }
            }
        }
        function onSessionExpired() {
            loginDialog.sessionExpired = true
            loginDialog.visible = true
        }
    }
}
