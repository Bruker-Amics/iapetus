import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// UserMenuPopup.qml -- Header dropdown menu for user actions.
// Shows logged-in user info with quick access to password change,
// user management (admin), system reset (admin), and logout.

Popup {
    id: userMenu
    modal: true
    dim: false
    padding: 0
    width: 240

    // Properties bound by parent (designer-safe defaults)
    property string currentUser: ""
    property string currentRole: ""

    signal changePasswordRequested()
    signal manageUsersRequested()
    signal systemResetRequested()
    signal logoutRequested()

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8

        // Drop shadow
        layer.enabled: true
        layer.effect: null
    }

    ColumnLayout {
        width: parent.width
        spacing: 0

        // User info header
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            color: "transparent"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 4

                Label {
                    text: userMenu.currentUser || "Unknown"
                    font.pixelSize: 16
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: "Role: " + userMenu.currentRole
                    font.pixelSize: 12
                    opacity: 0.6
                }
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Material.dividerColor
        }

        // Change Password
        ItemDelegate {
            Layout.fillWidth: true
            implicitHeight: 48
            text: "Change Password..."
            font.pixelSize: 14
            onClicked: {
                userMenu.close()
                changePasswordRequested()
            }
        }

        // Manage Users (admin only)
        ItemDelegate {
            Layout.fillWidth: true
            implicitHeight: 48
            text: "Manage Users..."
            font.pixelSize: 14
            visible: userMenu.currentRole === "administrator"
            onClicked: {
                userMenu.close()
                manageUsersRequested()
            }
        }

        // System Reset (admin only)
        ItemDelegate {
            Layout.fillWidth: true
            implicitHeight: 48
            text: "System Reset..."
            font.pixelSize: 14
            visible: userMenu.currentRole === "administrator"
            Material.foreground: "#f44336"
            onClicked: {
                userMenu.close()
                systemResetRequested()
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Material.dividerColor
        }

        // Logout
        ItemDelegate {
            Layout.fillWidth: true
            implicitHeight: 48
            text: "Logout"
            font.pixelSize: 14
            onClicked: {
                userMenu.close()
                logoutRequested()
            }
        }
    }
}
