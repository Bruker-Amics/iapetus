import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// AdminPasswordResetDialog.qml -- Recovery key-based admin password reset.
// Accessible from login screen without authentication.
// Requires the recovery key generated during compliance activation.

Popup {
    id: adminRecoveryDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: 440
    padding: 0

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    // Password validation (same rules as PasswordChangeDialog)
    readonly property bool hasMinLength: newPasswordField.text.length >= 8
    readonly property bool hasUppercase: /[A-Z]/.test(newPasswordField.text)
    readonly property bool hasNumber: /[0-9]/.test(newPasswordField.text)
    readonly property bool hasSpecial: /[^A-Za-z0-9]/.test(newPasswordField.text)
    readonly property bool passwordsMatch: newPasswordField.text.length > 0
                                           && newPasswordField.text === confirmPasswordField.text
    readonly property bool allValid: recoveryKeyField.text.length > 0
                                     && hasMinLength && hasUppercase && hasNumber
                                     && hasSpecial && passwordsMatch

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        Label {
            text: "Administrator Recovery"
            font.pixelSize: 24
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            text: "This requires the recovery key that was generated during compliance system activation."
            font.pixelSize: 14
            opacity: 0.6
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
        }

        TextField {
            id: recoveryKeyField
            placeholderText: "Recovery Key"
            Layout.fillWidth: true
            font.pixelSize: 16
            implicitHeight: 48
        }

        TextField {
            id: newPasswordField
            placeholderText: "New Admin Password"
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

            Repeater {
                model: [
                    { label: "8+ characters", met: adminRecoveryDialog.hasMinLength },
                    { label: "1 uppercase letter", met: adminRecoveryDialog.hasUppercase },
                    { label: "1 number", met: adminRecoveryDialog.hasNumber },
                    { label: "1 special character", met: adminRecoveryDialog.hasSpecial },
                    { label: "Passwords match", met: adminRecoveryDialog.passwordsMatch }
                ]

                RowLayout {
                    spacing: 8
                    Layout.fillWidth: true

                    Label {
                        text: modelData.met ? "\u2713" : "\u2717"
                        color: modelData.met ? "#4CAF50" : "#f44336"
                        font.pixelSize: 14
                        Layout.preferredWidth: 20
                        horizontalAlignment: Text.AlignHCenter
                    }
                    Label {
                        text: modelData.label
                        font.pixelSize: 12
                        opacity: modelData.met ? 0.8 : 0.5
                    }
                }
            }
        }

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

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                text: "Cancel"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                flat: true
                onClicked: adminRecoveryDialog.close()
            }

            Button {
                text: "Reset Password"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                enabled: adminRecoveryDialog.allValid
                Material.background: "#FF9800"
                Material.foreground: "#ffffff"
                onClicked: {
                    errorLabel.text = ""
                    if (typeof backend !== "undefined")
                        backend.adminRecovery(recoveryKeyField.text, newPasswordField.text)
                }
            }
        }
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onAdminRecoveryResult(success, error) {
            if (success) {
                adminRecoveryDialog.close()
            } else {
                errorLabel.text = error || "Recovery failed"
            }
        }
    }

    onOpened: {
        recoveryKeyField.text = ""
        newPasswordField.text = ""
        confirmPasswordField.text = ""
        errorLabel.text = ""
        recoveryKeyField.forceActiveFocus()
    }
}
