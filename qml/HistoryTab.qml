// HistoryTab.qml -- Measurement history browser.
// Filter bar, scrollable results table, detail panel.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: historyTab

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Filter bar: date range, method, grade, pass/fail, search
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "From:" }
            TextField {
                id: dateFrom
                placeholderText: "YYYY-MM-DD"
                Layout.preferredWidth: 120
            }

            Label { text: "To:" }
            TextField {
                id: dateTo
                placeholderText: "YYYY-MM-DD"
                Layout.preferredWidth: 120
            }

            ComboBox {
                id: methodFilter
                model: ["All Methods"]
                Layout.preferredWidth: 150
                // TODO: Populate with available methods
            }

            ComboBox {
                id: passFailFilter
                model: ["All", "Pass", "Fail"]
                Layout.preferredWidth: 100
            }

            TextField {
                id: searchField
                placeholderText: "Search..."
                Layout.fillWidth: true
            }

            Button {
                text: "Search"
                onClicked: {
                    // TODO: Call backend.fetchHistory() with filter parameters
                }
            }
        }

        // Results table
        ListView {
            id: historyList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            // TODO: Bind model to HistoryListModel
            // TODO: Delegate showing timestamp, method, grade, match %, pass/fail, trigger source

            delegate: Rectangle {
                width: historyList.width
                height: 48
                color: index % 2 === 0 ? "#2a2a3e" : "#1a1a2e"

                // TODO: Implement row content with data from model roles
                // TODO: Tap row to show detail panel
            }

            Label {
                anchors.centerIn: parent
                text: "No measurements found"
                visible: historyList.count === 0
                color: "#888"
            }
        }

        // Detail panel (shown when a row is selected)
        Rectangle {
            id: detailPanel
            Layout.fillWidth: true
            Layout.preferredHeight: 200
            visible: false
            color: "#2a2a3e"
            border.color: "#444"
            radius: 4

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12

                Label {
                    text: "Measurement Detail"
                    font.pixelSize: 16
                    font.bold: true
                }

                // TODO: Full element table, spectrum preview, CSV export button

                Button {
                    text: "Export CSV"
                    onClicked: {
                        // TODO: Call backend.exportCsv() with selected measurement
                    }
                }
            }
        }
    }
}
