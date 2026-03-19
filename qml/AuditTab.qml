import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// AuditTab.qml -- Audit log viewer for compliance mode.

Rectangle {
    id: auditTab
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    // Designer-safe root: resolves to ApplicationWindow at runtime,
    // provides sensible defaults when opened standalone in Qt Design Studio
    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property bool demoMode: true
    }

    property var auditData: []

    Component.onCompleted: {
        if (root.demoMode) generateDemoAudit()
    }

    function generateDemoAudit() {
        var categories = ["AUTH", "MEASURE", "CONFIG", "SYSTEM", "EXPORT"]
        var events = ["Login", "Measurement triggered", "Method changed", "Service started", "CSV exported",
                      "Logout", "Measurement complete", "Spec limits updated", "Fault cleared", "Report generated"]
        var users = ["operator", "admin", "analyst", "system"]
        var data = []
        var now = Date.now()
        for (var i = 0; i < 50; i++) {
            data.push({
                timestamp: new Date(now - i * 3600000).toISOString().substring(0, 19).replace("T", " "),
                category: categories[i % 5],
                event: events[i % 10],
                username: users[i % 4],
                detail: "Audit entry #" + (50 - i)
            })
        }
        auditData = data
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Filter bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "From:" }
            TextField { placeholderText: "YYYY-MM-DD"; Layout.preferredWidth: 120; implicitHeight: 40 }
            Label { text: "To:" }
            TextField { placeholderText: "YYYY-MM-DD"; Layout.preferredWidth: 120; implicitHeight: 40 }

            ComboBox {
                model: ["All Categories", "AUTH", "MEASURE", "CONFIG", "SYSTEM", "EXPORT"]
                Layout.preferredWidth: 160; implicitHeight: 40
            }

            TextField { placeholderText: "Username..."; Layout.preferredWidth: 140; implicitHeight: 40 }

            Button {
                text: "Search"
                implicitHeight: 40
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
            }

            Item { Layout.fillWidth: true }

            Label {
                text: auditTab.auditData.length + " entries"
                font.pixelSize: 12
                opacity: 0.5
            }

            Button {
                text: "Export CSV"
                implicitHeight: 40
                Material.background: "#4CAF50"
                Material.foreground: "#ffffff"
                onClicked: {
                    // Build CSV content from audit data
                    var csv = "Timestamp,Category,Event,User,Detail\n"
                    for (var i = 0; i < auditTab.auditData.length; i++) {
                        var row = auditTab.auditData[i]
                        csv += "\"" + row.timestamp + "\","
                        csv += "\"" + row.category + "\","
                        csv += "\"" + row.event + "\","
                        csv += "\"" + row.username + "\","
                        csv += "\"" + row.detail + "\"\n"
                    }
                    // In production, backend would handle file save
                    // For now, log that export was triggered
                    console.log("Audit export: " + auditTab.auditData.length + " entries")
                    if (typeof backend !== "undefined")
                        backend.exportCsv({ "type": "audit" }, "")
                }
            }

            Button {
                text: "Export PDF"
                implicitHeight: 40
                onClicked: {
                    console.log("Audit PDF export: " + auditTab.auditData.length + " entries")
                }
            }

            Button {
                text: "Validate Chain"
                implicitHeight: 40
            }
        }

        // Column headers
        Rectangle {
            Layout.fillWidth: true; height: 36; color: Material.dialogColor
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 24; spacing: 0
                Label { text: "Timestamp"; font.bold: true; font.pixelSize: 12; Layout.preferredWidth: 160 }
                Label { text: "Category"; font.bold: true; font.pixelSize: 12; Layout.preferredWidth: 90 }
                Label { text: "Event"; font.bold: true; font.pixelSize: 12; Layout.fillWidth: true }
                Label { text: "User"; font.bold: true; font.pixelSize: 12; Layout.preferredWidth: 90 }
                Label { text: "Detail"; font.bold: true; font.pixelSize: 12; Layout.preferredWidth: 150 }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Material.dividerColor }

        // Audit log list
        ListView {
            id: auditList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: auditTab.auditData
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AlwaysOn; width: 20
                contentItem: Rectangle { implicitWidth: 16; radius: 8; color: parent.pressed ? "#888" : "#444" }
                background: Rectangle { implicitWidth: 20; color: Qt.rgba(0,0,0,0.15); radius: 10 }
            }

            delegate: Rectangle {
                width: auditList.width - 20; height: 40
                color: index % 2 === 0 ? Qt.darker(Material.backgroundColor, 1.1) : Material.backgroundColor

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 4; spacing: 0
                    Label { text: modelData.timestamp; font.pixelSize: 12; Layout.preferredWidth: 160 }
                    Rectangle {
                        Layout.preferredWidth: 80; Layout.preferredHeight: 22; radius: 3
                        color: {
                            switch(modelData.category) {
                            case "AUTH": return "#1565C0"
                            case "MEASURE": return "#2E7D32"
                            case "CONFIG": return "#F57F17"
                            case "SYSTEM": return "#6A1B9A"
                            default: return "#455A64"
                            }
                        }
                        Label { anchors.centerIn: parent; text: modelData.category; font.pixelSize: 10; font.bold: true; color: "#ffffff" }
                    }
                    Item { Layout.preferredWidth: 10 }
                    Label { text: modelData.event; font.pixelSize: 12; Layout.fillWidth: true }
                    Label { text: modelData.username; font.pixelSize: 12; Layout.preferredWidth: 90; opacity: 0.7 }
                    Label { text: modelData.detail; font.pixelSize: 12; Layout.preferredWidth: 150; opacity: 0.5 }
                }
            }

            Label {
                anchors.centerIn: parent; text: "No audit entries"; visible: auditList.count === 0; opacity: 0.5
            }
        }
    }
}
