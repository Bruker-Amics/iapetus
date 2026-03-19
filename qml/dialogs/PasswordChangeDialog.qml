import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// PasswordChangeDialog.qml -- Self-service password change dialog.
// Shows current password, new password with live validation checklist,
// and confirm password. Can be forced (must_change_password) or voluntary.

Popup {
    id: passwordDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: 420
    padding: 0
    closePolicy: forced ? Popup.NoAutoClose : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)

    property bool forced: false  // When true, cannot cancel (must_change_password)

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    // Password validation helpers
    readonly property bool hasMinLength: newPasswordField.text.length >= 8
    readonly property bool hasUppercase: /[A-Z]/.test(newPasswordField.text)
    readonly property bool hasNumber: /[0-9]/.test(newPasswordField.text)
    readonly property bool hasSpecial: /[^A-Za-z0-9]/.test(newPasswordField.text)
    readonly property bool passwordsMatch: newPasswordField.text.length > 0
                                           && newPasswordField.text === confirmPasswordField.text
    readonly property bool allValid: hasMinLength && hasUppercase && hasNumber
                                     && hasSpecial && passwordsMatch

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        Label {
            text: "Change Password"
            font.pixelSize: 24
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            text: forced ? "You must change your password before continuing."
                         : "Enter your current password and choose a new one."
            font.pixelSize: 14
            opacity: 0.6
            Layout.alignment: Qt.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
        }

        TextField {
            id: currentPasswordField
            placeholderText: "Current Password"
            echoMode: TextInput.Password
            Layout.fillWidth: true
            font.pixelSize: 16
            implicitHeight: 48
        }

        TextField {
            id: newPasswordField
            placeholderText: "New Password"
            echoMode: TextInput.Password
            Layout.fillWidth: true
            font.pixelSize: 16
            implicitHeight: 48
        }

        TextField {
            id: confirmPasswordField
            placeholderText: "Confirm Password"
            echoMode: TextInput.Password
            Layout.fillWidth: true
            font.pixelSize: 16
            implicitHeight: 48
            onAccepted: {
                if (allValid)
                    changeButton.clicked()
            }
        }

        // Password requirements checklist
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Label {
                text: "Password requirements:"
                font.pixelSize: 12
                opacity: 0.6
            }

            PasswordRequirement {
                text: "8+ characters"
                met: passwordDialog.hasMinLength
            }
            PasswordRequirement {
                text: "1 uppercase letter"
                met: passwordDialog.hasUppercase
            }
            PasswordRequirement {
                text: "1 number"
                met: passwordDialog.hasNumber
            }
            PasswordRequirement {
                text: "1 special character"
                met: passwordDialog.hasSpecial
            }
            PasswordRequirement {
                text: "Passwords match"
                met: passwordDialog.passwordsMatch
            }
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

        // Buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                text: "Cancel"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                visible: !passwordDialog.forced
                flat: true
                onClicked: passwordDialog.close()
            }

            Button {
                id: changeButton
                text: "Change Password"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                enabled: passwordDialog.allValid
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    errorLabel.text = ""
                    if (typeof backend !== "undefined")
                        backend.changePassword(currentPasswordField.text, newPasswordField.text)
                }
            }
        }
    }

    // Inline component for requirement check items
    component PasswordRequirement: RowLayout {
        property string text: ""
        property bool met: false
        spacing: 8
        Layout.fillWidth: true

        Label {
            text: parent.met ? "\u2713" : "\u2717"
            color: parent.met ? "#4CAF50" : "#f44336"
            font.pixelSize: 14
            Layout.preferredWidth: 20
            horizontalAlignment: Text.AlignHCenter
        }
        Label {
            text: parent.text
            font.pixelSize: 12
            opacity: parent.met ? 0.8 : 0.5
        }
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onPasswordChanged(success, error) {
            if (success) {
                passwordDialog.close()
                currentPasswordField.text = ""
                newPasswordField.text = ""
                confirmPasswordField.text = ""
            } else {
                errorLabel.text = error || "Password change failed"
            }
        }
    }

    onOpened: {
        currentPasswordField.text = ""
        newPasswordField.text = ""
        confirmPasswordField.text = ""
        errorLabel.text = ""
        currentPasswordField.forceActiveFocus()
    }
}
