// TrendsTab.qml -- Element trends, grade match statistics, and summary charts.
// Line chart for element concentration over time; scatter plot for grade match.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: trendsTab

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Controls: element selector, time range
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "Element:" }
            ComboBox {
                id: elementSelector
                model: ["Fe", "Cr", "Ni", "Mo", "Cu", "Zn", "Ti", "Mn"]
                Layout.preferredWidth: 120
                onCurrentTextChanged: {
                    // TODO: Call backend.fetchElementTrends() with selected element
                }
            }

            Item { Layout.fillWidth: true }

            Label { text: "Time range:" }
            ComboBox {
                id: timeRange
                model: ["Last Hour", "Last Shift", "Last Day", "Last Week", "Custom"]
                Layout.preferredWidth: 150
            }
        }

        // Element trend chart: concentration over time with std. dev. band
        // TODO: Replace with Qt Charts ChartView
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 200
            color: "#1a1a2e"
            border.color: "#444"
            radius: 4

            Label {
                anchors.centerIn: parent
                text: "Element Trend Chart\n(Concentration vs. Time with Std. Dev. Band)"
                horizontalAlignment: Text.AlignHCenter
                color: "#888"
            }
        }

        // Grade match chart: scatter plot with pass/fail threshold line
        // TODO: Replace with Qt Charts ChartView
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 200
            color: "#1a1a2e"
            border.color: "#444"
            radius: 4

            Label {
                anchors.centerIn: parent
                text: "Grade Match Chart\n(Score vs. Time with Pass/Fail Threshold)"
                horizontalAlignment: Text.AlignHCenter
                color: "#888"
            }
        }

        // Statistics panel: total measurements, pass rate, by method, by trigger
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 100
            color: "#2a2a3e"
            border.color: "#444"
            radius: 4

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 24

                ColumnLayout {
                    Label { text: "Total"; font.bold: true }
                    Label { text: "--"; font.pixelSize: 24 }
                    // TODO: Bind to statistics.totalMeasurements
                }
                ColumnLayout {
                    Label { text: "Pass Rate"; font.bold: true }
                    Label { text: "--%"; font.pixelSize: 24; color: "#4CAF50" }
                    // TODO: Bind to computed pass rate
                }
                ColumnLayout {
                    Label { text: "By Method"; font.bold: true }
                    Label { text: "--" }
                    // TODO: Show method distribution (pie chart or text)
                }
                ColumnLayout {
                    Label { text: "By Trigger"; font.bold: true }
                    Label { text: "--" }
                    // TODO: Show trigger source distribution
                }
            }
        }
    }
}
