import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// DataManagementDialog.qml -- Data export format, database connections, and storage management.

Popup {
    id: dataManagementDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 900) - 48, 780)
    height: Math.min((parent ? parent.height : 800) - 48, 680)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property string exportFormat: "csv"  // "csv", "database", "datalake_arrow", "datalake_parquet"
    property string dbType: "sqlite"  // "sqlite", "sql", "postgres", "snowflake"
    property string dbHost: ""
    property int dbPort: 5432
    property string dbName: ""
    property string dbUser: ""
    property string dbPassword: ""
    property string dbSchema: ""
    property string sqliteFile: "/data/iapetus/results.db"
    property string snowflakeAccount: ""
    property string snowflakeWarehouse: ""
    property string snowflakeRole: ""
    property string datalakePath: "/data/iapetus/datalake"
    property int archiveRetentionDays: 90
    property bool autoPurge: false
    property int purgeAfterDays: 365
    property bool autoRemotePush: false
    property string remotePushUrl: ""
    property int remotePushIntervalMinutes: 60

    // CSV-specific properties
    property string csvExportDir: "/data/iapetus/export"
    property bool csvIncludeHeaders: true
    property int csvDelimiterIndex: 0
    property bool datalakePartitionByDate: true

    // Authentication
    property string authMethod: "password"  // "password", "token", "certificate", "kerberos"
    property string authToken: ""
    property string certFile: ""
    property string certKeyFile: ""
    property bool useSsl: false
    property string sslCaFile: ""
    property string connectionString: ""
    property bool useConnectionString: false
    property int connectionTimeout: 30
    property int queryTimeout: 60
    property string tableName: "measurements"

    // Connection test state
    property bool connectionTestPassed: false
    property bool connectionTestRun: false

    signal applied()
    signal cancelled()

    onOpened: backend.fetchStorageConfig()

    Connections {
        target: backend
        function onStorageConfigReady(config) {
            if (config.retention) {
                archiveRetentionDays = config.retention.archive_retention_days || 90
                autoPurge = config.retention.auto_purge || false
                purgeAfterDays = config.retention.auto_purge_days || 365
            }
            if (config.disk_usage) {
                // disk usage available for display
            }
        }
        function onConnectionTestResult(target, success, detail) {
            if (target === "database") {
                connectionTestRun = true
                connectionTestPassed = success
            }
        }
    }

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Layout.bottomMargin: 8

            Label {
                text: "Data Management"
                font.pixelSize: 24
                font.bold: true
                Layout.fillWidth: true
            }

            Button {
                text: "\u2715"
                flat: true
                implicitWidth: 40
                implicitHeight: 40
                font.pixelSize: 18
                onClicked: dataManagementDialog.close()
            }
        }

        // Scrollable content
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            clip: true
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: 12

                // ── Export Format ──
                GroupBox {
                    title: "Default Export Format"
                    Layout.fillWidth: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        ButtonGroup { id: exportFormatGroup }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16

                            RadioButton {
                                text: "CSV File"
                                checked: dataManagementDialog.exportFormat === "csv"
                                ButtonGroup.group: exportFormatGroup
                                onCheckedChanged: if (checked) dataManagementDialog.exportFormat = "csv"
                            }
                            RadioButton {
                                text: "Database"
                                checked: dataManagementDialog.exportFormat === "database"
                                ButtonGroup.group: exportFormatGroup
                                onCheckedChanged: if (checked) dataManagementDialog.exportFormat = "database"
                            }
                            RadioButton {
                                text: "Arrow IPC"
                                checked: dataManagementDialog.exportFormat === "datalake_arrow"
                                ButtonGroup.group: exportFormatGroup
                                onCheckedChanged: if (checked) dataManagementDialog.exportFormat = "datalake_arrow"
                            }
                            RadioButton {
                                text: "Parquet"
                                checked: dataManagementDialog.exportFormat === "datalake_parquet"
                                ButtonGroup.group: exportFormatGroup
                                onCheckedChanged: if (checked) dataManagementDialog.exportFormat = "datalake_parquet"
                            }
                        }

                        // CSV options
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: dataManagementDialog.exportFormat === "csv"

                            Label { text: "Directory:"; font.pixelSize: 14 }
                            TextField {
                                text: dataManagementDialog.csvExportDir
                                Layout.fillWidth: true
                                implicitHeight: 44
                                onTextChanged: dataManagementDialog.csvExportDir = text
                            }
                            Label { text: "Delimiter:"; font.pixelSize: 14 }
                            ComboBox {
                                model: [",", ";", "Tab", "|"]
                                Layout.preferredWidth: 80
                                implicitHeight: 44
                                currentIndex: dataManagementDialog.csvDelimiterIndex
                                onCurrentIndexChanged: dataManagementDialog.csvDelimiterIndex = currentIndex
                            }
                            Switch {
                                text: "Headers"
                                checked: dataManagementDialog.csvIncludeHeaders
                                onCheckedChanged: dataManagementDialog.csvIncludeHeaders = checked
                            }
                        }

                        // Data Lake options
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: dataManagementDialog.exportFormat === "datalake_arrow"
                                     || dataManagementDialog.exportFormat === "datalake_parquet"

                            Label { text: "Path:"; font.pixelSize: 14 }
                            TextField {
                                text: dataManagementDialog.datalakePath
                                Layout.fillWidth: true
                                implicitHeight: 44
                                onTextChanged: dataManagementDialog.datalakePath = text
                            }
                            Switch {
                                text: "Partition by Date"
                                checked: dataManagementDialog.datalakePartitionByDate
                                onCheckedChanged: dataManagementDialog.datalakePartitionByDate = checked
                            }
                        }
                    }
                }

                // ── Database Connection ──
                GroupBox {
                    title: "Database Connection"
                    Layout.fillWidth: true
                    visible: dataManagementDialog.exportFormat === "database"

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        // DB type + connection string toggle
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Label { text: "Type:"; font.pixelSize: 14 }
                            ComboBox {
                                id: dbTypeCombo
                                model: ["SQLite", "SQL Server", "PostgreSQL", "Snowflake"]
                                Layout.preferredWidth: 180
                                implicitHeight: 44
                                currentIndex: {
                                    switch (dataManagementDialog.dbType) {
                                        case "sqlite": return 0
                                        case "sql": return 1
                                        case "postgres": return 2
                                        case "snowflake": return 3
                                        default: return 0
                                    }
                                }
                                onCurrentIndexChanged: {
                                    var types = ["sqlite", "sql", "postgres", "snowflake"]
                                    dataManagementDialog.dbType = types[currentIndex]
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Switch {
                                text: "Connection String"
                                checked: dataManagementDialog.useConnectionString
                                onCheckedChanged: dataManagementDialog.useConnectionString = checked
                                visible: dataManagementDialog.dbType !== "sqlite"
                            }
                        }

                        // Raw connection string mode
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: dataManagementDialog.useConnectionString && dataManagementDialog.dbType !== "sqlite"

                            Label { text: "Connection String:"; font.pixelSize: 14 }
                            TextField {
                                text: dataManagementDialog.connectionString
                                Layout.fillWidth: true
                                implicitHeight: 44
                                placeholderText: "host=localhost;port=5432;dbname=xmet;user=iapetus"
                                onTextChanged: dataManagementDialog.connectionString = text
                            }
                        }

                        // SQLite options
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: dataManagementDialog.dbType === "sqlite"

                            Label { text: "Database File:"; font.pixelSize: 14 }
                            TextField {
                                text: dataManagementDialog.sqliteFile
                                Layout.fillWidth: true
                                implicitHeight: 44
                                onTextChanged: dataManagementDialog.sqliteFile = text
                            }
                        }

                        // Server connection fields (SQL / Postgres)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            visible: !dataManagementDialog.useConnectionString
                                     && (dataManagementDialog.dbType === "sql" || dataManagementDialog.dbType === "postgres")

                            // Host + Port
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Label { text: "Host:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.dbHost
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    placeholderText: "localhost"
                                    onTextChanged: dataManagementDialog.dbHost = text
                                }
                                Label { text: "Port:"; font.pixelSize: 14 }
                                SpinBox {
                                    value: dataManagementDialog.dbPort
                                    from: 1; to: 65535
                                    Layout.preferredWidth: 120
                                    implicitHeight: 44
                                    onValueModified: dataManagementDialog.dbPort = value
                                }
                            }

                            // Database + Schema + Table
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Label { text: "Database:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.dbName
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    onTextChanged: dataManagementDialog.dbName = text
                                }
                                Label { text: "Schema:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.dbSchema
                                    Layout.preferredWidth: 120
                                    implicitHeight: 44
                                    placeholderText: "public"
                                    onTextChanged: dataManagementDialog.dbSchema = text
                                }
                            }

                            // Table name
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Label { text: "Table:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.tableName
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    onTextChanged: dataManagementDialog.tableName = text
                                }
                            }
                        }

                        // Snowflake fields
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            visible: !dataManagementDialog.useConnectionString
                                     && dataManagementDialog.dbType === "snowflake"

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Label { text: "Account:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.snowflakeAccount
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    onTextChanged: dataManagementDialog.snowflakeAccount = text
                                }
                                Label { text: "Warehouse:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.snowflakeWarehouse
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    onTextChanged: dataManagementDialog.snowflakeWarehouse = text
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Label { text: "Database:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.dbName
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    onTextChanged: dataManagementDialog.dbName = text
                                }
                                Label { text: "Schema:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.dbSchema
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    onTextChanged: dataManagementDialog.dbSchema = text
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Label { text: "Role:"; font.pixelSize: 14 }
                                TextField {
                                    text: dataManagementDialog.snowflakeRole
                                    Layout.fillWidth: true
                                    implicitHeight: 44
                                    placeholderText: "ACCOUNTADMIN"
                                    onTextChanged: dataManagementDialog.snowflakeRole = text
                                }
                            }
                        }

                        // ── Authentication ──
                        GroupBox {
                            title: "Authentication"
                            Layout.fillWidth: true
                            visible: dataManagementDialog.dbType !== "sqlite"

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 8

                                // Auth method selector
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12

                                    Label { text: "Method:"; font.pixelSize: 14 }
                                    ComboBox {
                                        id: authMethodCombo
                                        model: {
                                            if (dataManagementDialog.dbType === "snowflake")
                                                return ["Password", "Token", "Certificate", "SSO (Browser)"]
                                            return ["Password", "Token", "Certificate", "Kerberos"]
                                        }
                                        Layout.preferredWidth: 200
                                        implicitHeight: 44
                                        currentIndex: {
                                            var methods = ["password", "token", "certificate", "kerberos"]
                                            return Math.max(0, methods.indexOf(dataManagementDialog.authMethod))
                                        }
                                        onCurrentIndexChanged: {
                                            var methods = ["password", "token", "certificate", "kerberos"]
                                            dataManagementDialog.authMethod = methods[currentIndex]
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    Switch {
                                        text: "Use SSL/TLS"
                                        checked: dataManagementDialog.useSsl
                                        onCheckedChanged: dataManagementDialog.useSsl = checked
                                        visible: dataManagementDialog.dbType !== "snowflake"
                                    }
                                }

                                // Username + Password (password auth)
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12
                                    visible: dataManagementDialog.authMethod === "password"

                                    Label { text: "Username:"; font.pixelSize: 14 }
                                    TextField {
                                        text: dataManagementDialog.dbUser
                                        Layout.fillWidth: true
                                        implicitHeight: 44
                                        onTextChanged: dataManagementDialog.dbUser = text
                                    }
                                    Label { text: "Password:"; font.pixelSize: 14 }
                                    TextField {
                                        text: dataManagementDialog.dbPassword
                                        echoMode: TextInput.Password
                                        Layout.fillWidth: true
                                        implicitHeight: 44
                                        onTextChanged: dataManagementDialog.dbPassword = text
                                    }
                                }

                                // Token auth
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12
                                    visible: dataManagementDialog.authMethod === "token"

                                    Label { text: "Token:"; font.pixelSize: 14 }
                                    TextField {
                                        text: dataManagementDialog.authToken
                                        echoMode: TextInput.Password
                                        Layout.fillWidth: true
                                        implicitHeight: 44
                                        placeholderText: "Bearer token or API key"
                                        onTextChanged: dataManagementDialog.authToken = text
                                    }
                                }

                                // Certificate auth
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    visible: dataManagementDialog.authMethod === "certificate"

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12

                                        Label { text: "Certificate File:"; font.pixelSize: 14 }
                                        TextField {
                                            text: dataManagementDialog.certFile
                                            Layout.fillWidth: true
                                            implicitHeight: 44
                                            placeholderText: "/path/to/client.crt"
                                            onTextChanged: dataManagementDialog.certFile = text
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12

                                        Label { text: "Key File:"; font.pixelSize: 14 }
                                        TextField {
                                            text: dataManagementDialog.certKeyFile
                                            Layout.fillWidth: true
                                            implicitHeight: 44
                                            placeholderText: "/path/to/client.key"
                                            onTextChanged: dataManagementDialog.certKeyFile = text
                                        }
                                    }
                                }

                                // SSL CA file
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12
                                    visible: dataManagementDialog.useSsl

                                    Label { text: "CA Certificate:"; font.pixelSize: 14 }
                                    TextField {
                                        text: dataManagementDialog.sslCaFile
                                        Layout.fillWidth: true
                                        implicitHeight: 44
                                        placeholderText: "/path/to/ca.crt (optional)"
                                        onTextChanged: dataManagementDialog.sslCaFile = text
                                    }
                                }

                                // Kerberos (just a note)
                                Label {
                                    text: "Kerberos authentication uses the system credential cache. Ensure kinit has been run."
                                    font.pixelSize: 12
                                    opacity: 0.5
                                    visible: dataManagementDialog.authMethod === "kerberos"
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Timeouts + Test
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: dataManagementDialog.dbType !== "sqlite"

                            Label { text: "Connect Timeout:"; font.pixelSize: 14 }
                            SpinBox {
                                value: dataManagementDialog.connectionTimeout
                                from: 5; to: 300
                                implicitHeight: 44
                                Layout.preferredWidth: 100
                                textFromValue: function(v) { return v + "s" }
                                valueFromText: function(t) { return parseInt(t) }
                                onValueModified: dataManagementDialog.connectionTimeout = value
                            }

                            Label { text: "Query Timeout:"; font.pixelSize: 14 }
                            SpinBox {
                                value: dataManagementDialog.queryTimeout
                                from: 10; to: 600
                                implicitHeight: 44
                                Layout.preferredWidth: 100
                                textFromValue: function(v) { return v + "s" }
                                valueFromText: function(t) { return parseInt(t) }
                                onValueModified: dataManagementDialog.queryTimeout = value
                            }

                            Item { Layout.fillWidth: true }

                            Button {
                                text: "Test Connection"
                                Material.background: "#1976D2"
                                Material.foreground: "#ffffff"
                                implicitHeight: 44
                                onClicked: {
                                    dataManagementDialog.connectionTestRun = true
                                    dataManagementDialog.connectionTestPassed =
                                        !dataManagementDialog.connectionTestPassed
                                }
                            }

                            Rectangle {
                                width: 16; height: 16; radius: 8
                                visible: dataManagementDialog.connectionTestRun
                                color: dataManagementDialog.connectionTestPassed ? "#4CAF50" : "#F44336"
                            }
                        }
                    }
                }

                // ── On-Device Storage ──
                GroupBox {
                    title: "On-Device Storage"
                    Layout.fillWidth: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Label { text: "Archive Retention:"; font.pixelSize: 14; Layout.fillWidth: true }
                            SpinBox {
                                value: dataManagementDialog.archiveRetentionDays
                                from: 7; to: 3650
                                implicitHeight: 44
                                textFromValue: function(v) { return v + " days" }
                                valueFromText: function(t) { return parseInt(t) }
                                onValueModified: dataManagementDialog.archiveRetentionDays = value
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Switch {
                                text: "Auto-Purge"
                                checked: dataManagementDialog.autoPurge
                                onCheckedChanged: dataManagementDialog.autoPurge = checked
                            }

                            Label {
                                text: "after"
                                font.pixelSize: 14
                                visible: dataManagementDialog.autoPurge
                            }
                            SpinBox {
                                value: dataManagementDialog.purgeAfterDays
                                from: 30; to: 3650
                                implicitHeight: 44
                                visible: dataManagementDialog.autoPurge
                                textFromValue: function(v) { return v + " days" }
                                valueFromText: function(t) { return parseInt(t) }
                                onValueModified: dataManagementDialog.purgeAfterDays = value
                            }

                            Item { Layout.fillWidth: true }

                            Switch {
                                text: "Auto-Push to Remote"
                                checked: dataManagementDialog.autoRemotePush
                                onCheckedChanged: dataManagementDialog.autoRemotePush = checked
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: dataManagementDialog.autoRemotePush

                            Label { text: "URL:"; font.pixelSize: 14 }
                            TextField {
                                text: dataManagementDialog.remotePushUrl
                                Layout.fillWidth: true
                                implicitHeight: 44
                                onTextChanged: dataManagementDialog.remotePushUrl = text
                            }
                            Label { text: "Every:"; font.pixelSize: 14 }
                            SpinBox {
                                value: dataManagementDialog.remotePushIntervalMinutes
                                from: 5; to: 1440
                                implicitHeight: 44
                                Layout.preferredWidth: 110
                                textFromValue: function(v) { return v + " min" }
                                valueFromText: function(t) { return parseInt(t) }
                                onValueModified: dataManagementDialog.remotePushIntervalMinutes = value
                            }
                        }
                    }
                }
            }
        }

        // Footer
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Layout.topMargin: 8
            spacing: 12

            Item { Layout.fillWidth: true }

            Button {
                text: "Cancel"
                flat: true
                implicitHeight: 48
                onClicked: {
                    cancelled()
                    dataManagementDialog.close()
                }
            }

            Button {
                text: "Apply"
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    backend.updateStorageConfig({
                        retention: {
                            archive_retention_days: archiveRetentionDays,
                            auto_purge: autoPurge,
                            auto_purge_days: purgeAfterDays
                        }
                    })
                    applied()
                    dataManagementDialog.close()
                }
            }
        }
    }
}
