import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// PeriodicTableDialog.qml -- Modal dialog containing the periodic table.
// Opens from a button, returns selected elements and their colors on close.

Dialog {
    id: ptDialog
    title: "Select Elements"
    modal: true

    width: Math.min((parent ? parent.width : 900) - 40, periodicTable.implicitWidth + 48)
    height: Math.min((parent ? parent.height : 700) - 40, periodicTable.implicitHeight + 200)

    // No standardButtons - we use custom ones for touch-friendly sizing
    standardButtons: Dialog.NoButton

    // Input/output
    property var selectedElements: []
    property var elementColors: ({})

    onAboutToShow: {
        periodicTable.selectedElements = selectedElements.slice()
        periodicTable.elementColors = Object.assign({}, elementColors)
    }

    contentItem: ColumnLayout {
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                text: "Deselect All"
                flat: true
                implicitHeight: 44
                onClicked: {
                    periodicTable.selectedElements = []
                    periodicTable.elementColors = ({})
                }
            }

            Item { Layout.fillWidth: true }

            Label {
                text: periodicTable.selectedElements.length + " element"
                      + (periodicTable.selectedElements.length !== 1 ? "s" : "") + " selected"
                opacity: 0.7
            }

            Label {
                text: "Hold element to change color"
                font.italic: true
                opacity: 0.4
            }
        }

        PeriodicTable {
            id: periodicTable
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // Touch-friendly OK / Cancel buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                text: "Cancel"
                Layout.fillWidth: true
                implicitHeight: 56
                font.pixelSize: 16
                flat: true
                onClicked: ptDialog.reject()
            }

            Button {
                text: "OK  \u2714"
                Layout.fillWidth: true
                implicitHeight: 56
                font.pixelSize: 16
                font.bold: true
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    ptDialog.selectedElements = periodicTable.selectedElements.slice()
                    ptDialog.elementColors = Object.assign({}, periodicTable.elementColors)
                    ptDialog.accept()
                }
            }
        }
    }
}
