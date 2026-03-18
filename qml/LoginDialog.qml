// LoginDialog.qml -- Login overlay dialog for compliance mode.
// Shown when clymene has compliance mode enabled and requires JWT authentication.
// Touch-friendly layout; no keyboard required (on-screen virtual keypad support).

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: loginDialog
    width: 400
    height: 300
    color: "#2a2a3e"
    border.color: "#666"
    radius: 8

    // Semi-transparent background overlay
    // TODO: Parent this in a full-screen overlay that dims the background

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        Label {
            text: "Login Required"
            font.pixelSize: 24
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            text: "Compliance mode is active. Please authenticate."
            font.pixelSize: 14
            color: "#aaa"
            Layout.alignment: Qt.AlignHCenter
            wrapMode: Text.WordWrap
        }

        TextField {
            id: usernameField
            placeholderText: "Username"
            Layout.fillWidth: true
            font.pixelSize: 16
            // Touch-friendly: minimum 48px height
            implicitHeight: 48
        }

        TextField {
            id: passwordField
            placeholderText: "Password"
            echoMode: TextInput.Password
            Layout.fillWidth: true
            font.pixelSize: 16
            implicitHeight: 48
            onAccepted: loginButton.clicked()
        }

        Label {
            id: errorLabel
            text: ""
            color: "#f44336"
            visible: text.length > 0
            Layout.alignment: Qt.AlignHCenter
        }

        Button {
            id: loginButton
            text: "Login"
            Layout.fillWidth: true
            implicitHeight: 48
            font.pixelSize: 16
            onClicked: {
                errorLabel.text = ""
                backend.login(usernameField.text, passwordField.text)
            }
        }
    }

    // Handle login result from backend
    Connections {
        target: backend
        function onLoginResult(success, error) {
            if (success) {
                loginDialog.visible = false
                usernameField.text = ""
                passwordField.text = ""
            } else {
                errorLabel.text = error || "Login failed"
            }
        }
        function onSessionExpired() {
            loginDialog.visible = true
        }
    }
}
