import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// SystemResetDialog.qml -- Factory reset of the compliance system.
// Deletes all users, archives audit trail, disables compliance mode.
// Requires typing "RESET" and re-entering admin password (electronic signature).
// Administrator role only. Irreversible.

Popup {
    id: resetDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: 460
    padding: 0

    background: Rectangle {
        color: Material.dialogColor
        border.color: "#f44336"
        border.width: 2
        radius: 8
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        // Warning header
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            color: "#f44336"
            radius: 4

            Label {
                anchors.centerIn: parent
                text: "SYSTEM RESET"
                font.pixelSize: 20
                font.bold: true
                color: "#ffffff"
            }
        }

        // Warning text
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "WARNING: This will:"
                font.pixelSize: 14
                font.bold: true
                color: "#FF9800"
            }

            Repeater {
                model: [
                    "Delete all user accounts",
                    "Archive and seal the audit trail",
                    "Disable compliance mode",
                    "Require system restart"
                ]

                Label {
                    text: "\u2022 " + modelData
                    font.pixelSize: 14
                    Layout.leftMargin: 16
                }
            }

            Label {
                text: "This action is IRREVERSIBLE and will be logged as the final audit entry."
                font.pixelSize: 14
                font.bold: true
                color: "#f44336"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.topMargin: 8
            }
        }

        // Confirmation fields
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "Type \"RESET\" to confirm:"
                font.pixelSize: 14
            }

            TextField {
                id: confirmField
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                placeholderText: "Type RESET"
            }

            Label {
                text: "Administrator Password:"
                font.pixelSize: 14
            }

            TextField {
                id: passwordField
                echoMode: TextInput.Password
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                placeholderText: "Re-enter your password"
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
                flat: true
                onClicked: resetDialog.close()
            }

            Button {
                text: "Reset System"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                enabled: confirmField.text === "RESET" && passwordField.text.length > 0
                Material.background: "#f44336"
                Material.foreground: "#ffffff"
                onClicked: {
                    errorLabel.text = ""
                    if (typeof backend !== "undefined")
                        backend.complianceReset(confirmField.text, passwordField.text)
                }
            }
        }
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onComplianceResetComplete() {
            resetDialog.close()
            // Root properties (complianceMode, currentUser, currentRole) are
            // updated by main.qml's own onComplianceResetComplete handler
        }
    }

    onOpened: {
        confirmField.text = ""
        passwordField.text = ""
        errorLabel.text = ""
        confirmField.forceActiveFocus()
    }
}
