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
    property int totalResults: 0
    property int currentPage: 0
    property bool chainValid: true
    property string validationResultText: ""

    // --- Backend signal handlers ---
    Connections {
        target: backend
        function onAuditEntriesReady(entries, total) {
            auditTab.auditData = []  // Force binding update
            auditTab.auditData = entries
            auditTab.totalResults = total
        }
        function onAuditValidationResult(result) {
            chainValid = result.chain_intact && result.all_hmacs_valid
            if (result.chain_intact) {
                validationResultText = "Chain valid: " + result.entries_checked + " entries verified"
            } else {
                validationResultText = "CHAIN BROKEN at entry " + (result.first_tampered_entry || "unknown")
            }
            validationPopup.open()
        }
    }

    Component.onCompleted: {
        if (root.demoMode) {
            // In demo mode, fetch from DemoBackend
            backend.fetchAuditEntries({})
        } else {
            backend.fetchAuditEntries({})
        }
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
            TextField {
                id: dateFromField
                placeholderText: "YYYY-MM-DD"
                Layout.preferredWidth: 120
                implicitHeight: 40
            }
            Label { text: "To:" }
            TextField {
                id: dateToField
                placeholderText: "YYYY-MM-DD"
                Layout.preferredWidth: 120
                implicitHeight: 40
            }

            ComboBox {
                id: categoryFilter
                model: ["All Categories", "AUTH", "MEASURE", "CONFIG", "SYSTEM", "EXPORT"]
                Layout.preferredWidth: 160; implicitHeight: 40
            }

            TextField {
                id: usernameFilter
                placeholderText: "Username..."
                Layout.preferredWidth: 140
                implicitHeight: 40
            }

            Button {
                text: "Search"
                implicitHeight: 40
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    currentPage = 0
                    backend.fetchAuditEntries({
                        from_ts: dateFromField.text,
                        to_ts: dateToField.text,
                        category: categoryFilter.currentIndex > 0 ? categoryFilter.currentText : "",
                        username: usernameFilter.text,
                        limit: 50,
                        offset: 0
                    })
                }
            }

            Item { Layout.fillWidth: true }

            Label {
                text: auditTab.totalResults + " entries"
                font.pixelSize: 12
                opacity: 0.5
            }

            Button {
                text: "Export CSV"
                implicitHeight: 40
                Material.background: "#4CAF50"
                Material.foreground: "#ffffff"
                onClicked: {
                    backend.exportAuditLog({
                        from_ts: dateFromField.text,
                        to_ts: dateToField.text,
                        format: "csv"
                    }, "")
                }
            }

            Button {
                text: "Validate Chain"
                implicitHeight: 40
                onClicked: {
                    backend.validateAuditChain({
                        from: dateFromField.text,
                        to: dateToField.text
                    })
                }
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
                    Label {
                        text: modelData.timestamp || ""
                        font.pixelSize: 12
                        Layout.preferredWidth: 160
                    }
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
                        Label { anchors.centerIn: parent; text: modelData.category || ""; font.pixelSize: 10; font.bold: true; color: "#ffffff" }
                    }
                    Item { Layout.preferredWidth: 10 }
                    Label { text: modelData.event || ""; font.pixelSize: 12; Layout.fillWidth: true }
                    Label { text: modelData.username || ""; font.pixelSize: 12; Layout.preferredWidth: 90; opacity: 0.7 }
                    Label { text: modelData.detail || ""; font.pixelSize: 12; Layout.preferredWidth: 150; opacity: 0.5 }
                }
            }

            Label {
                anchors.centerIn: parent; text: "No audit entries"; visible: auditList.count === 0; opacity: 0.5
            }
        }

        // Pagination bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: totalResults > 50

            Item { Layout.fillWidth: true }

            Button {
                text: "Previous"
                enabled: currentPage > 0
                onClicked: {
                    currentPage--
                    backend.fetchAuditEntries({
                        from_ts: dateFromField.text,
                        to_ts: dateToField.text,
                        category: categoryFilter.currentIndex > 0 ? categoryFilter.currentText : "",
                        username: usernameFilter.text,
                        limit: 50,
                        offset: currentPage * 50
                    })
                }
            }

            Label {
                text: "Page " + (currentPage + 1) + " of " + Math.ceil(totalResults / 50)
                font.pixelSize: 14
            }

            Button {
                text: "Next"
                enabled: (currentPage + 1) * 50 < totalResults
                onClicked: {
                    currentPage++
                    backend.fetchAuditEntries({
                        from_ts: dateFromField.text,
                        to_ts: dateToField.text,
                        category: categoryFilter.currentIndex > 0 ? categoryFilter.currentText : "",
                        username: usernameFilter.text,
                        limit: 50,
                        offset: currentPage * 50
                    })
                }
            }

            Item { Layout.fillWidth: true }
        }
    }

    // Chain validation result popup
    Popup {
        id: validationPopup
        anchors.centerIn: parent
        width: 400
        height: 160
        modal: true

        Rectangle {
            anchors.fill: parent
            color: Material.dialogColor
            radius: 8
            border.color: chainValid ? "#4CAF50" : "#f44336"
            border.width: 2

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12

                Label {
                    text: chainValid ? "Chain Validation Passed" : "Chain Validation FAILED"
                    font.pixelSize: 18
                    font.bold: true
                    color: chainValid ? "#4CAF50" : "#f44336"
                }

                Label {
                    text: validationResultText
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Button {
                    text: "Close"
                    Layout.alignment: Qt.AlignRight
                    onClicked: validationPopup.close()
                }
            }
        }
    }
}
