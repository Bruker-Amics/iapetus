import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// ElementTable.qml -- Element results table.
// Columns: Element, Wt%, Error, Spec Min, Spec Max, Pass/Fail.
// Glove-friendly scrollbar (wide touch target).

Rectangle {
    id: elementTable
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    property var elements: []

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header row
        Rectangle {
            Layout.fillWidth: true
            height: 36
            color: Material.dialogColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 24  // Space for scrollbar
                spacing: 0

                Label { text: "Element"; font.bold: true; font.pixelSize: 13; Layout.preferredWidth: 70 }
                Label { text: "Wt%"; font.bold: true; font.pixelSize: 13; Layout.fillWidth: true }
                Label { text: "Error"; font.bold: true; font.pixelSize: 13; Layout.preferredWidth: 70 }
                Label { text: "Spec Min"; font.bold: true; font.pixelSize: 13; Layout.preferredWidth: 80 }
                Label { text: "Spec Max"; font.bold: true; font.pixelSize: 13; Layout.preferredWidth: 80 }
                Label { text: "Status"; font.bold: true; font.pixelSize: 13; Layout.preferredWidth: 60; horizontalAlignment: Text.AlignHCenter }
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Material.dividerColor
        }

        // Data rows with glove-friendly scrollbar
        ListView {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: elementTable.elements
            boundsBehavior: Flickable.StopAtBounds

            // Glove-friendly fat scrollbar
            ScrollBar.vertical: ScrollBar {
                id: scrollBar
                policy: ScrollBar.AlwaysOn
                width: 20  // Wide for glove use

                contentItem: Rectangle {
                    implicitWidth: 16
                    radius: 8
                    color: scrollBar.pressed ? "#888" : scrollBar.hovered ? "#666" : "#444"
                    opacity: listView.contentHeight > listView.height ? 1.0 : 0.3
                }

                background: Rectangle {
                    implicitWidth: 20
                    color: Qt.rgba(0, 0, 0, 0.15)
                    radius: 10
                }
            }

            delegate: Rectangle {
                width: listView.width - 20  // Account for scrollbar
                height: 40
                color: index % 2 === 0 ? Qt.darker(Material.backgroundColor, 1.1) : Material.backgroundColor

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 4
                    spacing: 0

                    // Element symbol
                    Label {
                        text: modelData.symbol || "--"
                        font.bold: true
                        font.pixelSize: 14
                        Layout.preferredWidth: 70
                    }

                    // Wt%
                    Label {
                        text: modelData.concentration !== undefined
                              ? modelData.concentration.toFixed(2)
                              : "--"
                        font.pixelSize: 14
                        Layout.fillWidth: true
                    }

                    // Error (std dev)
                    Label {
                        text: modelData.stdDev !== undefined
                              ? modelData.stdDev.toFixed(3)
                              : "--"
                        font.pixelSize: 14
                        opacity: 0.7
                        Layout.preferredWidth: 70
                    }

                    // Spec Min (placeholder for now)
                    Label {
                        text: modelData.specMin !== undefined
                              ? modelData.specMin.toFixed(2)
                              : "--"
                        font.pixelSize: 14
                        opacity: 0.6
                        Layout.preferredWidth: 80
                    }

                    // Spec Max (placeholder for now)
                    Label {
                        text: modelData.specMax !== undefined
                              ? modelData.specMax.toFixed(2)
                              : "--"
                        font.pixelSize: 14
                        opacity: 0.6
                        Layout.preferredWidth: 80
                    }

                    // Per-element Pass/Fail
                    Rectangle {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 24
                        Layout.alignment: Qt.AlignHCenter
                        radius: 4
                        color: {
                            // If spec limits are defined, check concentration
                            if (modelData.specMin !== undefined && modelData.specMax !== undefined
                                && modelData.concentration !== undefined) {
                                return (modelData.concentration >= modelData.specMin
                                        && modelData.concentration <= modelData.specMax)
                                       ? "#1B5E20" : "#B71C1C"
                            }
                            return "transparent"
                        }
                        border.color: {
                            if (modelData.specMin !== undefined && modelData.specMax !== undefined
                                && modelData.concentration !== undefined) {
                                return (modelData.concentration >= modelData.specMin
                                        && modelData.concentration <= modelData.specMax)
                                       ? "#4CAF50" : "#f44336"
                            }
                            return Material.dividerColor
                        }

                        Label {
                            anchors.centerIn: parent
                            text: {
                                if (modelData.specMin !== undefined && modelData.specMax !== undefined
                                    && modelData.concentration !== undefined) {
                                    return (modelData.concentration >= modelData.specMin
                                            && modelData.concentration <= modelData.specMax)
                                           ? "\u2713" : "\u2717"
                                }
                                return "--"
                            }
                            font.pixelSize: 14
                            font.bold: true
                            color: "#ffffff"
                        }
                    }
                }
            }
        }
    }
}
