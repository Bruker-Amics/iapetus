// ElementTable.qml -- Element results table.
// Displays element symbol, concentration, standard deviation, and unit.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: elementTable

    // TODO: Accept a QVariantList of element results from the backend
    property var elements: []

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header row
        Rectangle {
            Layout.fillWidth: true
            height: 32
            color: "#333"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 0

                Label { text: "Element"; font.bold: true; Layout.preferredWidth: 80 }
                Label { text: "Concentration"; font.bold: true; Layout.fillWidth: true }
                Label { text: "Std. Dev."; font.bold: true; Layout.preferredWidth: 100 }
                Label { text: "Unit"; font.bold: true; Layout.preferredWidth: 60 }
            }
        }

        // Data rows
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: elementTable.elements

            delegate: Rectangle {
                width: ListView.view.width
                height: 36
                color: index % 2 === 0 ? "#2a2a3e" : "#1a1a2e"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 0

                    Label {
                        text: modelData.symbol || "--"
                        font.bold: true
                        Layout.preferredWidth: 80
                    }
                    Label {
                        text: modelData.concentration !== undefined
                              ? modelData.concentration.toFixed(2) + "%"
                              : "--"
                        Layout.fillWidth: true
                    }
                    Label {
                        text: modelData.stdDev !== undefined
                              ? modelData.stdDev.toFixed(3)
                              : "--"
                        Layout.preferredWidth: 100
                    }
                    Label {
                        text: modelData.unit || "%"
                        Layout.preferredWidth: 60
                    }
                }
            }
        }
    }
}
