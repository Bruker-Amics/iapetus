import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// FilterDialog.qml -- Reusable filter dialog for Results, History, and Trends tabs.
// Provides date range filtering, method filtering, pass/fail filtering, and text search.
// Quickly dismissable (click outside or Escape).

Popup {
    id: filterDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: 440
    padding: 24
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    // Filter state (bound two-way by caller)
    property string dateFrom: ""
    property string dateTo: ""
    property string methodFilter: "All Methods"
    property string passFailFilter: "All"
    property string searchText: ""
    property var methodList: ["All Methods", "Alloy_LE-FP", "MiningLE-FP", "Soil-FP"]

    signal filtersApplied()
    signal filtersCleared()

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    contentItem: ColumnLayout {
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true

            Label {
                text: "Filters"
                font.pixelSize: 20
                font.bold: true
                Layout.fillWidth: true
            }

            Button {
                text: "\u2715"
                flat: true
                implicitWidth: 40
                implicitHeight: 40
                font.pixelSize: 18
                onClicked: filterDialog.close()
            }
        }

        // Date range
        Label {
            text: "Date Range"
            font.pixelSize: 14
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "From:"; Layout.preferredWidth: 40 }
            TextField {
                id: fromField
                placeholderText: "YYYY-MM-DD"
                text: filterDialog.dateFrom
                Layout.fillWidth: true
                implicitHeight: 44
                onTextChanged: filterDialog.dateFrom = text
            }

            Label { text: "To:"; Layout.preferredWidth: 24 }
            TextField {
                id: toField
                placeholderText: "YYYY-MM-DD"
                text: filterDialog.dateTo
                Layout.fillWidth: true
                implicitHeight: 44
                onTextChanged: filterDialog.dateTo = text
            }
        }

        // Quick date range buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: [
                    { label: "1h", hoursBack: 1 },
                    { label: "8h", hoursBack: 8 },
                    { label: "24h", hoursBack: 24 },
                    { label: "7d", hoursBack: 168 },
                    { label: "30d", hoursBack: 720 },
                    { label: "All", hoursBack: 0 }
                ]

                Button {
                    text: modelData.label
                    flat: true
                    implicitHeight: 36
                    Layout.fillWidth: true
                    onClicked: {
                        if (modelData.hoursBack === 0) {
                            filterDialog.dateFrom = ""
                            filterDialog.dateTo = ""
                        } else {
                            var now = new Date()
                            filterDialog.dateTo = now.toISOString().substring(0, 10)
                            var from = new Date(now.getTime() - modelData.hoursBack * 3600000)
                            filterDialog.dateFrom = from.toISOString().substring(0, 10)
                        }
                    }
                }
            }
        }

        // Method filter
        Label {
            text: "Method"
            font.pixelSize: 14
            font.bold: true
        }

        ComboBox {
            id: methodCombo
            model: filterDialog.methodList
            Layout.fillWidth: true
            implicitHeight: 44
            currentIndex: Math.max(0, model.indexOf(filterDialog.methodFilter))
            onCurrentTextChanged: filterDialog.methodFilter = currentText
        }

        // Pass/Fail filter
        Label {
            text: "Result"
            font.pixelSize: 14
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: ["All", "Pass", "Fail"]

                Button {
                    text: modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    flat: filterDialog.passFailFilter !== modelData
                    Material.background: {
                        if (filterDialog.passFailFilter !== modelData) return "transparent"
                        if (modelData === "Pass") return "#1B5E20"
                        if (modelData === "Fail") return "#B71C1C"
                        return "#1976D2"
                    }
                    Material.foreground: filterDialog.passFailFilter === modelData ? "#ffffff" : undefined
                    onClicked: filterDialog.passFailFilter = modelData
                }
            }
        }

        // Text search
        Label {
            text: "Search"
            font.pixelSize: 14
            font.bold: true
        }

        TextField {
            id: searchField
            placeholderText: "Grade, trigger, ID..."
            text: filterDialog.searchText
            Layout.fillWidth: true
            implicitHeight: 44
            onTextChanged: filterDialog.searchText = text
        }

        // Action buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                text: "Clear All"
                Layout.fillWidth: true
                implicitHeight: 48
                flat: true
                onClicked: {
                    filterDialog.dateFrom = ""
                    filterDialog.dateTo = ""
                    filterDialog.methodFilter = "All Methods"
                    filterDialog.passFailFilter = "All"
                    filterDialog.searchText = ""
                    filtersCleared()
                }
            }

            Button {
                text: "Apply"
                Layout.fillWidth: true
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    filtersApplied()
                    filterDialog.close()
                }
            }
        }
    }
}
