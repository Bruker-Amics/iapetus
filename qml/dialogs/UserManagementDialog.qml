import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// UserManagementDialog.qml -- Admin user CRUD dialog.
// Lists all users, allows create/edit/deactivate/unlock.
// Administrator role only.

Popup {
    id: userMgmtDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 800) - 64, 720)
    height: Math.min((parent ? parent.height : 700) - 64, 600)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property var userList: []
    property int selectedIndex: -1
    readonly property var selectedUser: selectedIndex >= 0 && selectedIndex < userList.length
                                        ? userList[selectedIndex] : null

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Label {
                text: "User Management"
                font.pixelSize: 24
                font.bold: true
                Layout.fillWidth: true
            }

            Button {
                text: "Close"
                flat: true
                font.pixelSize: 14
                onClicked: userMgmtDialog.close()
            }
        }

        // Toolbar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                text: "+ Create User"
                implicitHeight: 44
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: createUserPopup.open()
            }

            Button {
                text: "Refresh"
                implicitHeight: 44
                flat: true
                onClicked: {
                    if (typeof backend !== "undefined")
                        backend.fetchUsers()
                }
            }

            Item { Layout.fillWidth: true }
        }

        // User table header
        Rectangle {
            Layout.fillWidth: true
            height: 36
            color: Qt.rgba(1, 1, 1, 0.05)
            radius: 4

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                Label {
                    text: "Username"
                    font.pixelSize: 12
                    font.bold: true
                    opacity: 0.7
                    Layout.preferredWidth: 120
                }
                Label {
                    text: "Display Name"
                    font.pixelSize: 12
                    font.bold: true
                    opacity: 0.7
                    Layout.fillWidth: true
                }
                Label {
                    text: "Role"
                    font.pixelSize: 12
                    font.bold: true
                    opacity: 0.7
                    Layout.preferredWidth: 100
                }
                Label {
                    text: "Status"
                    font.pixelSize: 12
                    font.bold: true
                    opacity: 0.7
                    Layout.preferredWidth: 100
                }
            }
        }

        // User list
        ListView {
            id: userListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: userMgmtDialog.userList

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 16
            }

            delegate: Rectangle {
                width: userListView.width
                height: 44
                color: userMgmtDialog.selectedIndex === index
                       ? Qt.rgba(1, 1, 1, 0.1)
                       : (index % 2 === 0 ? "transparent" : Qt.rgba(1, 1, 1, 0.02))
                radius: 4

                MouseArea {
                    anchors.fill: parent
                    onClicked: userMgmtDialog.selectedIndex = index
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 8

                    Label {
                        text: modelData.username || ""
                        font.pixelSize: 14
                        Layout.preferredWidth: 120
                        elide: Text.ElideRight
                    }
                    Label {
                        text: modelData.displayName || ""
                        font.pixelSize: 14
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    Label {
                        text: modelData.role || ""
                        font.pixelSize: 14
                        Layout.preferredWidth: 100
                    }
                    RowLayout {
                        Layout.preferredWidth: 100
                        spacing: 4

                        Label {
                            text: modelData.status || ""
                            font.pixelSize: 14
                            color: modelData.status === "active" ? "#4CAF50"
                                   : modelData.status === "locked" ? "#FF9800"
                                   : "#f44336"
                        }
                    }
                }
            }
        }

        // Selected user actions
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            color: Qt.rgba(1, 1, 1, 0.03)
            radius: 4
            visible: userMgmtDialog.selectedUser !== null

            RowLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 8

                Label {
                    text: userMgmtDialog.selectedUser
                          ? "Selected: " + userMgmtDialog.selectedUser.username
                          : ""
                    font.pixelSize: 14
                    opacity: 0.7
                    Layout.fillWidth: true
                }

                Button {
                    text: "Edit Role"
                    implicitHeight: 40
                    flat: true
                    onClicked: editRolePopup.open()
                }

                Button {
                    text: "Reset Password"
                    implicitHeight: 40
                    flat: true
                    onClicked: resetPasswordPopup.open()
                }

                Button {
                    text: userMgmtDialog.selectedUser && userMgmtDialog.selectedUser.status === "locked"
                          ? "Unlock" : "Deactivate"
                    implicitHeight: 40
                    flat: true
                    Material.foreground: userMgmtDialog.selectedUser
                                         && userMgmtDialog.selectedUser.status === "locked"
                                         ? "#FF9800" : "#f44336"
                    onClicked: {
                        if (!userMgmtDialog.selectedUser) return
                        if (userMgmtDialog.selectedUser.status === "locked") {
                            if (typeof backend !== "undefined")
                                backend.unlockUser(userMgmtDialog.selectedUser.username)
                        } else {
                            if (typeof backend !== "undefined")
                                backend.updateUser(userMgmtDialog.selectedUser.username,
                                                   { "status": "inactive" })
                        }
                    }
                }
            }
        }

        // Error display
        Label {
            id: mgmtErrorLabel
            text: ""
            color: "#f44336"
            visible: text.length > 0
            Layout.alignment: Qt.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    // --- Create User Popup ---
    Popup {
        id: createUserPopup
        modal: true
        dim: true
        anchors.centerIn: parent
        width: 380
        padding: 0

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                text: "Create User"
                font.pixelSize: 20
                font.bold: true
            }

            TextField {
                id: newUsername
                placeholderText: "Username"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            TextField {
                id: newDisplayName
                placeholderText: "Display Name"
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            ComboBox {
                id: newRole
                model: ["operator", "analyst", "administrator"]
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            TextField {
                id: newPassword
                placeholderText: "Initial Password"
                echoMode: TextInput.Password
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            TextField {
                id: newPasswordConfirm
                placeholderText: "Confirm Password"
                echoMode: TextInput.Password
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            Label {
                id: createErrorLabel
                text: ""
                color: "#f44336"
                visible: text.length > 0
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Button {
                    text: "Cancel"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    flat: true
                    onClicked: createUserPopup.close()
                }

                Button {
                    text: "Create"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    Material.background: "#1976D2"
                    Material.foreground: "#ffffff"
                    enabled: newUsername.text.length > 0 && newPassword.text.length >= 8
                             && newPassword.text === newPasswordConfirm.text
                    onClicked: {
                        createErrorLabel.text = ""
                        if (typeof backend !== "undefined")
                            backend.createUser(newUsername.text, newDisplayName.text,
                                               newRole.currentText, newPassword.text)
                    }
                }
            }
        }

        onOpened: {
            newUsername.text = ""
            newDisplayName.text = ""
            newRole.currentIndex = 0
            newPassword.text = ""
            newPasswordConfirm.text = ""
            createErrorLabel.text = ""
            newUsername.forceActiveFocus()
        }
    }

    // --- Edit Role Popup ---
    Popup {
        id: editRolePopup
        modal: true
        dim: true
        anchors.centerIn: parent
        width: 340
        padding: 0

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                text: "Edit Role"
                font.pixelSize: 20
                font.bold: true
            }

            Label {
                text: "User: " + (userMgmtDialog.selectedUser
                                  ? userMgmtDialog.selectedUser.username : "")
                font.pixelSize: 14
                opacity: 0.6
            }

            ComboBox {
                id: editRoleCombo
                model: ["operator", "analyst", "administrator"]
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
                Component.onCompleted: {
                    if (userMgmtDialog.selectedUser) {
                        currentIndex = model.indexOf(userMgmtDialog.selectedUser.role)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Button {
                    text: "Cancel"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    flat: true
                    onClicked: editRolePopup.close()
                }

                Button {
                    text: "Save"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    Material.background: "#1976D2"
                    Material.foreground: "#ffffff"
                    onClicked: {
                        if (userMgmtDialog.selectedUser && typeof backend !== "undefined")
                            backend.updateUser(userMgmtDialog.selectedUser.username,
                                               { "role": editRoleCombo.currentText })
                        editRolePopup.close()
                    }
                }
            }
        }

        onOpened: {
            if (userMgmtDialog.selectedUser) {
                var idx = editRoleCombo.model.indexOf(userMgmtDialog.selectedUser.role)
                editRoleCombo.currentIndex = idx >= 0 ? idx : 0
            }
        }
    }

    // --- Reset Password Popup ---
    Popup {
        id: resetPasswordPopup
        modal: true
        dim: true
        anchors.centerIn: parent
        width: 380
        padding: 0

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                text: "Reset Password"
                font.pixelSize: 20
                font.bold: true
            }

            Label {
                text: "Set a temporary password for: "
                      + (userMgmtDialog.selectedUser
                         ? userMgmtDialog.selectedUser.username : "")
                font.pixelSize: 14
                opacity: 0.6
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Label {
                text: "The user will be required to change this password on next login."
                font.pixelSize: 12
                opacity: 0.5
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            TextField {
                id: resetNewPassword
                placeholderText: "New Password"
                echoMode: TextInput.Password
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            TextField {
                id: resetConfirmPassword
                placeholderText: "Confirm Password"
                echoMode: TextInput.Password
                Layout.fillWidth: true
                implicitHeight: 48
                font.pixelSize: 16
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Button {
                    text: "Cancel"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    flat: true
                    onClicked: resetPasswordPopup.close()
                }

                Button {
                    text: "Reset"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    Material.background: "#FF9800"
                    Material.foreground: "#ffffff"
                    enabled: resetNewPassword.text.length >= 8
                             && resetNewPassword.text === resetConfirmPassword.text
                    onClicked: {
                        if (userMgmtDialog.selectedUser && typeof backend !== "undefined")
                            backend.updateUser(userMgmtDialog.selectedUser.username,
                                               { "password": resetNewPassword.text })
                        resetPasswordPopup.close()
                    }
                }
            }
        }

        onOpened: {
            resetNewPassword.text = ""
            resetConfirmPassword.text = ""
            resetNewPassword.forceActiveFocus()
        }
    }

    // Backend signal handling
    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onUsersReady(users) {
            userMgmtDialog.userList = users
            userMgmtDialog.selectedIndex = -1
        }
        function onUserCreated(success, error) {
            if (success) {
                createUserPopup.close()
                if (typeof backend !== "undefined")
                    backend.fetchUsers()
            } else {
                createErrorLabel.text = error || "Failed to create user"
            }
        }
        function onUserUpdated(success, error) {
            if (success) {
                if (typeof backend !== "undefined")
                    backend.fetchUsers()
            } else {
                mgmtErrorLabel.text = error || "Failed to update user"
            }
        }
        function onUserUnlocked(success, error) {
            if (success) {
                if (typeof backend !== "undefined")
                    backend.fetchUsers()
            } else {
                mgmtErrorLabel.text = error || "Failed to unlock user"
            }
        }
    }

    onOpened: {
        selectedIndex = -1
        mgmtErrorLabel.text = ""
        if (typeof backend !== "undefined")
            backend.fetchUsers()
    }
}
