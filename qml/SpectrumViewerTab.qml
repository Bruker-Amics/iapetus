// SpectrumViewerTab.qml -- Full interactive spectrum viewer.
// Displays counts (Y) vs. energy keV (X) with zoom, pan, element markers.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: spectrumViewerTab

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Toolbar: condition selector, overlay toggle, element markers, cursor readout
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ComboBox {
                id: conditionSelector
                model: [] // TODO: Populate with condition indices from spectrum data
                Layout.preferredWidth: 160
            }

            Button {
                text: "Overlay"
                checkable: true
                // TODO: Toggle overlay comparison mode
            }

            Button {
                text: "Markers"
                checkable: true
                checked: true
                // TODO: Toggle element marker lines
            }

            Button {
                text: "Log Y"
                checkable: true
                // TODO: Toggle logarithmic Y axis
            }

            Item { Layout.fillWidth: true }

            Label {
                id: cursorReadout
                text: "Ch: -- | Energy: -- keV | Counts: --"
                font.pixelSize: 12
                font.family: "monospace"
            }
        }

        // Chart area: spectrum display
        // TODO: Replace with Qt Charts ChartView or QQuickPaintedItem
        //       for actual spectrum rendering with zoom/pan support
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#1a1a2e"
            border.color: "#444"
            radius: 4

            Label {
                anchors.centerIn: parent
                text: "Spectrum Chart Area\n(Qt Charts ChartView placeholder)"
                horizontalAlignment: Text.AlignHCenter
                color: "#888"
            }

            // TODO: Implement pinch-to-zoom and drag-to-pan gesture handlers
            // TODO: Overlay element marker vertical lines at Ka/Kb energies
            // TODO: Cursor tracking with crosshair and readout
        }
    }
}
