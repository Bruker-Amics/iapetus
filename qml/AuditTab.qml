// AuditTab.qml -- Audit log viewer for compliance mode.
// Visible only when compliance mode is active and user has analyst/administrator role.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: auditTab

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Filter bar: date range, category, username
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "From:" }
            TextField {
                placeholderText: "YYYY-MM-DD"
                Layout.preferredWidth: 120
            }

            Label { text: "To:" }
            TextField {
                placeholderText: "YYYY-MM-DD"
                Layout.preferredWidth: 120
            }

            ComboBox {
                id: categoryFilter
                model: ["All Categories"]
                Layout.preferredWidth: 160
                // TODO: Populate with audit event categories
            }

            TextField {
                id: usernameFilter
                placeholderText: "Username..."
                Layout.preferredWidth: 140
            }

            Button {
                text: "Search"
                onClicked: {
                    // TODO: Fetch audit log entries with filters
                }
            }

            Item { Layout.fillWidth: true }

            Button {
                text: "Validate Chain"
                // TODO: Visible only for administrator role
                onClicked: {
                    // TODO: Call backend to validate audit chain integrity
                }
            }
        }

        // Audit table: timestamp, category, event type, username, entity, detail
        ListView {
            id: auditList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            // TODO: Bind model to audit log data from backend

            delegate: Rectangle {
                width: auditList.width
                height: 40
                color: index % 2 === 0 ? "#2a2a3e" : "#1a1a2e"

                // TODO: Implement row with audit entry fields
            }

            Label {
                anchors.centerIn: parent
                text: "No audit entries found"
                visible: auditList.count === 0
                color: "#888"
            }
        }
    }
}
