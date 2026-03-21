import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// ScannerSetupDialog.qml -- Barcode and QR code scanner configuration with field mapping.

Popup {
    id: scannerSetupDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 900) - 48, 780)
    height: Math.min((parent ? parent.height : 700) - 48, 620)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property bool scannerConnected: false
    property var fieldMappings: [
        { position: 1, mapsTo: "Sample Name", example: "SAMPLE-001" },
        { position: 2, mapsTo: "Batch ID", example: "B2026-03" }
    ]

    signal applied()
    signal cancelled()

    onOpened: backend.fetchScannerConfig()

    Connections {
        target: backend
        function onScannerConfigReady(config) {
            scannerConnected = config.connected || false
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
            Layout.bottomMargin: 0

            Label {
                text: "Scanner Setup"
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
                onClicked: scannerSetupDialog.close()
            }
        }

        // Scrollable content
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 24
            Layout.topMargin: 12
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: 16

                // ── Connection ──
                GroupBox {
                    title: "Connection"
                    Layout.fillWidth: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        Label { text: "Connection Type"; font.pixelSize: 14 }
                        ComboBox {
                            id: connectionTypeCombo
                            model: ["USB", "Bluetooth"]
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        Label { text: "Device Path / Address"; font.pixelSize: 14 }
                        TextField {
                            id: devicePathField
                            placeholderText: connectionTypeCombo.currentText === "USB"
                                ? "/dev/ttyUSB0" : "AA:BB:CC:DD:EE:FF"
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        Label {
                            text: "Baud Rate"
                            font.pixelSize: 14
                            visible: connectionTypeCombo.currentIndex === 0
                        }
                        ComboBox {
                            id: baudRateCombo
                            model: ["9600", "19200", "38400", "57600", "115200"]
                            Layout.fillWidth: true
                            implicitHeight: 44
                            currentIndex: 4
                            visible: connectionTypeCombo.currentIndex === 0
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                text: "Load Driver"
                                Material.background: "#1976D2"
                                Material.foreground: "#ffffff"
                                implicitHeight: 44
                            }

                            Button {
                                text: "Test Connection"
                                implicitHeight: 44
                                onClicked: scannerSetupDialog.scannerConnected = !scannerSetupDialog.scannerConnected
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                width: 16
                                height: 16
                                radius: 8
                                color: scannerSetupDialog.scannerConnected ? "#4CAF50" : "#F44336"
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }
                }

                // ── Scanner Configuration ──
                GroupBox {
                    title: "Scanner Configuration"
                    Layout.fillWidth: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        Label { text: "Scanner Type"; font.pixelSize: 14 }
                        ComboBox {
                            id: scannerTypeCombo
                            model: ["1D Barcode", "2D Barcode", "QR Code", "Auto-Detect"]
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        Label { text: "Scan Mode"; font.pixelSize: 14 }
                        ComboBox {
                            id: scanModeCombo
                            model: ["Trigger (button press)", "Continuous", "Presentation (auto-detect)"]
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        Label { text: "Prefix Characters"; font.pixelSize: 14 }
                        TextField {
                            id: prefixField
                            placeholderText: "e.g., STX"
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        Label { text: "Suffix Characters"; font.pixelSize: 14 }
                        TextField {
                            id: suffixField
                            placeholderText: "e.g., CR LF"
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        Label { text: "Terminator"; font.pixelSize: 14 }
                        TextField {
                            id: terminatorField
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Label {
                                text: "Beep on Scan"
                                font.pixelSize: 14
                                Layout.fillWidth: true
                            }

                            Switch {
                                id: beepSwitch
                                checked: true
                            }
                        }
                    }
                }

                // ── Field Mapping ──
                GroupBox {
                    title: "Field Mapping"
                    Layout.fillWidth: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        Label {
                            text: "Map scanned data fields to measurement metadata. For QR codes with multiple fields, use the delimiter to split."
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                            opacity: 0.7
                        }

                        Label { text: "Field Delimiter"; font.pixelSize: 14 }
                        TextField {
                            id: delimiterField
                            text: ","
                            Layout.fillWidth: true
                            implicitHeight: 44
                        }

                        // Table header
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Label {
                                text: "Position"
                                font.pixelSize: 12
                                font.bold: true
                                Layout.preferredWidth: 80
                            }
                            Label {
                                text: "Maps To"
                                font.pixelSize: 12
                                font.bold: true
                                Layout.fillWidth: true
                            }
                            Label {
                                text: "Example"
                                font.pixelSize: 12
                                font.bold: true
                                Layout.preferredWidth: 120
                            }
                        }

                        // Mapping rows
                        ListView {
                            id: mappingList
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(contentHeight, 60)
                            interactive: false
                            model: scannerSetupDialog.fieldMappings.length

                            delegate: RowLayout {
                                width: mappingList.width
                                spacing: 8

                                required property int index

                                SpinBox {
                                    from: 1
                                    to: 99
                                    value: scannerSetupDialog.fieldMappings[index].position
                                    Layout.preferredWidth: 80
                                    implicitHeight: 40
                                    onValueModified: {
                                        var mappings = scannerSetupDialog.fieldMappings
                                        mappings[index].position = value
                                        scannerSetupDialog.fieldMappings = mappings
                                    }
                                }

                                ComboBox {
                                    model: ["Sample Name", "Sample Number", "Batch ID", "Operator", "Location", "Custom 1", "Custom 2"]
                                    Layout.fillWidth: true
                                    implicitHeight: 40
                                    currentIndex: Math.max(0, model.indexOf(scannerSetupDialog.fieldMappings[index].mapsTo))
                                    onCurrentTextChanged: {
                                        var mappings = scannerSetupDialog.fieldMappings
                                        mappings[index].mapsTo = currentText
                                        scannerSetupDialog.fieldMappings = mappings
                                    }
                                }

                                Label {
                                    text: scannerSetupDialog.fieldMappings[index].example
                                    font.pixelSize: 12
                                    opacity: 0.6
                                    Layout.preferredWidth: 120
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                text: "Add Mapping"
                                flat: true
                                implicitHeight: 36
                                onClicked: {
                                    var mappings = scannerSetupDialog.fieldMappings
                                    var nextPos = mappings.length + 1
                                    mappings.push({ position: nextPos, mapsTo: "Sample Name", example: "" })
                                    scannerSetupDialog.fieldMappings = mappings
                                }
                            }

                            Button {
                                text: "Remove Mapping"
                                flat: true
                                implicitHeight: 36
                                enabled: scannerSetupDialog.fieldMappings.length > 0
                                onClicked: {
                                    var mappings = scannerSetupDialog.fieldMappings
                                    mappings.pop()
                                    scannerSetupDialog.fieldMappings = mappings
                                }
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
            Layout.topMargin: 0
            spacing: 12

            Item { Layout.fillWidth: true }

            Button {
                text: "Cancel"
                flat: true
                implicitHeight: 48
                onClicked: {
                    cancelled()
                    scannerSetupDialog.close()
                }
            }

            Button {
                text: "Apply"
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    var mappings = []
                    for (var i = 0; i < fieldMappings.length; i++) {
                        mappings.push({
                            position: fieldMappings[i].position,
                            metadata_field: fieldMappings[i].mapsTo
                        })
                    }
                    backend.updateScannerConfig({
                        connection_type: connectionTypeCombo.currentText.toLowerCase(),
                        device_path: devicePathField.text,
                        baud_rate: parseInt(baudRateCombo.currentText) || 9600,
                        prefix: prefixField.text,
                        suffix: suffixField.text,
                        terminator: terminatorField.text,
                        field_delimiter: delimiterField.text,
                        field_mappings: mappings
                    })
                    applied()
                    scannerSetupDialog.close()
                }
            }
        }
    }
}
