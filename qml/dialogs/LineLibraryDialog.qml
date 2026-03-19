import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// LineLibraryDialog.qml -- Combined line library editor and element display order configuration.

Popup {
    id: lineLibraryDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 900) - 48, 800)
    height: Math.min((parent ? parent.height : 700) - 48, 650)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property string displayOrder: "z_order"  // "z_order", "custom", "alphabetical"
    property var elementLines: []  // Array of {symbol, z, Ka, Kb, La, Lb, visible, customOrder}
    property int selectedLineIndex: -1
    property bool showLinesOnSpectrum: true

    readonly property var selectedLine: selectedLineIndex >= 0 && selectedLineIndex < elementLines.length
                                        ? elementLines[selectedLineIndex] : null

    signal applied()
    signal cancelled()

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    onOpened: {
        if (elementLines.length === 0) {
            elementLines = [
                { symbol: "Na", z: 11, Ka: 1.041, Kb: 1.071, La: 0, Lb: 0, visible: true, customOrder: 1 },
                { symbol: "Mg", z: 12, Ka: 1.254, Kb: 1.302, La: 0, Lb: 0, visible: true, customOrder: 2 },
                { symbol: "Al", z: 13, Ka: 1.487, Kb: 1.557, La: 0, Lb: 0, visible: true, customOrder: 3 },
                { symbol: "Si", z: 14, Ka: 1.740, Kb: 1.836, La: 0, Lb: 0, visible: true, customOrder: 4 },
                { symbol: "P",  z: 15, Ka: 2.014, Kb: 2.139, La: 0, Lb: 0, visible: true, customOrder: 5 },
                { symbol: "S",  z: 16, Ka: 2.308, Kb: 2.464, La: 0, Lb: 0, visible: true, customOrder: 6 },
                { symbol: "Cr", z: 24, Ka: 5.415, Kb: 5.947, La: 0, Lb: 0, visible: true, customOrder: 7 },
                { symbol: "Mn", z: 25, Ka: 5.899, Kb: 6.490, La: 0, Lb: 0, visible: true, customOrder: 8 },
                { symbol: "Fe", z: 26, Ka: 6.404, Kb: 7.058, La: 0, Lb: 0, visible: true, customOrder: 9 },
                { symbol: "Co", z: 27, Ka: 6.930, Kb: 7.649, La: 0, Lb: 0, visible: true, customOrder: 10 },
                { symbol: "Ni", z: 28, Ka: 7.472, Kb: 8.265, La: 0, Lb: 0, visible: true, customOrder: 11 },
                { symbol: "Cu", z: 29, Ka: 8.048, Kb: 8.905, La: 0, Lb: 0, visible: true, customOrder: 12 },
                { symbol: "Zn", z: 30, Ka: 8.639, Kb: 9.572, La: 0, Lb: 0, visible: true, customOrder: 13 },
                { symbol: "Mo", z: 42, Ka: 17.479, Kb: 19.608, La: 0, Lb: 0, visible: true, customOrder: 14 },
                { symbol: "Ag", z: 47, Ka: 22.163, Kb: 24.942, La: 0, Lb: 0, visible: true, customOrder: 15 },
                { symbol: "Sn", z: 50, Ka: 25.271, Kb: 28.486, La: 0, Lb: 0, visible: true, customOrder: 16 },
                { symbol: "W",  z: 74, Ka: 59.318, Kb: 67.244, La: 8.398, Lb: 9.672, visible: true, customOrder: 17 },
                { symbol: "Pb", z: 82, Ka: 74.969, Kb: 84.936, La: 10.551, Lb: 12.614, visible: true, customOrder: 18 }
            ]
        }
    }

    // Move selected element up in custom order
    function moveUp() {
        if (selectedLineIndex <= 0) return
        var lines = elementLines.slice()
        var tmp = lines[selectedLineIndex]
        lines[selectedLineIndex] = lines[selectedLineIndex - 1]
        lines[selectedLineIndex - 1] = tmp
        // Update customOrder values
        for (var i = 0; i < lines.length; i++)
            lines[i].customOrder = i + 1
        elementLines = lines
        selectedLineIndex = selectedLineIndex - 1
    }

    // Move selected element down in custom order
    function moveDown() {
        if (selectedLineIndex < 0 || selectedLineIndex >= elementLines.length - 1) return
        var lines = elementLines.slice()
        var tmp = lines[selectedLineIndex]
        lines[selectedLineIndex] = lines[selectedLineIndex + 1]
        lines[selectedLineIndex + 1] = tmp
        for (var i = 0; i < lines.length; i++)
            lines[i].customOrder = i + 1
        elementLines = lines
        selectedLineIndex = selectedLineIndex + 1
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true

            Label {
                text: "Line Library & Element Order"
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
                onClicked: lineLibraryDialog.close()
            }
        }

        // Display Order Section
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: "Display Order:"
                font.pixelSize: 14
            }

            RadioButton {
                text: "Z Order"
                checked: lineLibraryDialog.displayOrder === "z_order"
                onClicked: lineLibraryDialog.displayOrder = "z_order"
            }

            RadioButton {
                text: "Custom"
                checked: lineLibraryDialog.displayOrder === "custom"
                onClicked: lineLibraryDialog.displayOrder = "custom"
            }

            RadioButton {
                text: "Alphabetical"
                checked: lineLibraryDialog.displayOrder === "alphabetical"
                onClicked: lineLibraryDialog.displayOrder = "alphabetical"
            }

            Item { Layout.fillWidth: true }

            Button {
                text: "Reset Library"
                flat: true
                implicitHeight: 40
                Material.foreground: "#f44336"
                onClicked: {
                    elementLines = []
                    lineLibraryDialog.opened()
                }
            }
        }

        // Move buttons (custom order only)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: lineLibraryDialog.displayOrder === "custom"

            Button {
                text: "Move Up"
                flat: true
                implicitHeight: 36
                enabled: selectedLineIndex > 0
                onClicked: moveUp()
            }

            Button {
                text: "Move Down"
                flat: true
                implicitHeight: 36
                enabled: selectedLineIndex >= 0 && selectedLineIndex < elementLines.length - 1
                onClicked: moveDown()
            }

            Item { Layout.fillWidth: true }

            Label {
                text: "Drag rows to reorder"
                font.pixelSize: 12
                opacity: 0.5
            }
        }

        // Table header
        Rectangle {
            Layout.fillWidth: true
            height: 36
            color: Material.dividerColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 4

                // Spacer for drag handle column
                Item {
                    Layout.preferredWidth: 28
                    visible: lineLibraryDialog.displayOrder === "custom"
                }

                Label {
                    text: "\u2713"
                    font.bold: true
                    Layout.preferredWidth: 40
                    horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    text: "Symbol"
                    font.bold: true
                    Layout.preferredWidth: 60
                }
                Label {
                    text: "Z"
                    font.bold: true
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    text: "Ka (keV)"
                    font.bold: true
                    Layout.preferredWidth: 80
                    horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    text: "Kb (keV)"
                    font.bold: true
                    Layout.preferredWidth: 80
                    horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    text: "La (keV)"
                    font.bold: true
                    Layout.preferredWidth: 80
                    horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    text: "Lb (keV)"
                    font.bold: true
                    Layout.preferredWidth: 80
                    horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    text: "Order"
                    font.bold: true
                    Layout.preferredWidth: 48
                    horizontalAlignment: Text.AlignHCenter
                    visible: lineLibraryDialog.displayOrder === "custom"
                }
                Item { Layout.fillWidth: true }
            }
        }

        // Element lines list with drag-and-drop reorder support
        ListView {
            id: linesListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: elementLines

            // Track drag state for drop indicator
            property int dragFromIndex: -1
            property int dropTargetIndex: -1

            ScrollBar.vertical: ScrollBar {
                width: 16
                policy: ScrollBar.AsNeeded
            }

            // Drop indicator line shown between rows during drag
            Rectangle {
                id: dropIndicator
                width: linesListView.width - 32
                height: 3
                radius: 1.5
                color: Material.accentColor
                visible: linesListView.dropTargetIndex >= 0
                         && lineLibraryDialog.displayOrder === "custom"
                x: 16
                y: {
                    if (linesListView.dropTargetIndex < 0) return 0
                    return linesListView.dropTargetIndex * 40 - linesListView.contentY - 1
                }
                z: 100
            }

            delegate: Item {
                id: delegateRoot
                width: linesListView.width
                height: 40

                // The visible row content (moves during drag)
                Rectangle {
                    id: rowContent
                    width: parent.width
                    height: 40
                    color: index === lineLibraryDialog.selectedLineIndex
                           ? Qt.rgba(Material.accentColor.r, Material.accentColor.g, Material.accentColor.b, 0.2)
                           : (index % 2 === 0 ? "transparent" : Qt.rgba(0.5, 0.5, 0.5, 0.05))
                    border.color: rowDragArea.drag.active ? Material.accentColor : "transparent"
                    border.width: rowDragArea.drag.active ? 2 : 0
                    radius: rowDragArea.drag.active ? 4 : 0
                    opacity: rowDragArea.drag.active ? 0.85 : 1.0
                    z: rowDragArea.drag.active ? 10 : 0

                    // Ensure the row snaps back if not dropped
                    Behavior on x { enabled: !rowDragArea.drag.active; NumberAnimation { duration: 150 } }
                    Behavior on y { enabled: !rowDragArea.drag.active; NumberAnimation { duration: 150 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 4

                        // Drag handle (visible in custom order mode)
                        Rectangle {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 4
                            color: rowDragArea.pressed ? Qt.rgba(1, 1, 1, 0.15) : "transparent"
                            visible: lineLibraryDialog.displayOrder === "custom"

                            // Three horizontal grip lines
                            Column {
                                anchors.centerIn: parent
                                spacing: 3

                                Repeater {
                                    model: 3
                                    Rectangle {
                                        width: 14; height: 2; radius: 1
                                        color: rowDragArea.pressed ? Material.accentColor : "#888888"
                                    }
                                }
                            }

                            MouseArea {
                                id: rowDragArea
                                anchors.fill: parent
                                cursorShape: lineLibraryDialog.displayOrder === "custom"
                                             ? Qt.DragMoveCursor : Qt.ArrowCursor
                                enabled: lineLibraryDialog.displayOrder === "custom"
                                drag.target: rowContent
                                drag.axis: Drag.YAxis

                                onPressed: {
                                    lineLibraryDialog.selectedLineIndex = index
                                    linesListView.dragFromIndex = index
                                }

                                onPositionChanged: {
                                    if (!drag.active) return
                                    // Calculate which index the row is hovering over
                                    var yInList = rowContent.y + rowContent.height / 2 + linesListView.contentY
                                    var hoverIndex = Math.max(0, Math.min(
                                        lineLibraryDialog.elementLines.length,
                                        Math.round(yInList / 40)
                                    ))
                                    linesListView.dropTargetIndex = hoverIndex
                                }

                                onReleased: {
                                    if (linesListView.dragFromIndex >= 0 && linesListView.dropTargetIndex >= 0
                                        && linesListView.dragFromIndex !== linesListView.dropTargetIndex) {
                                        // Perform the reorder
                                        var fromIdx = linesListView.dragFromIndex
                                        var toIdx = linesListView.dropTargetIndex
                                        var lines = lineLibraryDialog.elementLines.slice()
                                        var moved = lines.splice(fromIdx, 1)[0]
                                        // Adjust target if it was after the source
                                        if (toIdx > fromIdx) toIdx--
                                        lines.splice(toIdx, 0, moved)
                                        // Renumber custom order
                                        for (var i = 0; i < lines.length; i++)
                                            lines[i].customOrder = i + 1
                                        lineLibraryDialog.elementLines = lines
                                        lineLibraryDialog.selectedLineIndex = toIdx
                                    }
                                    // Reset drag state and snap row back
                                    linesListView.dragFromIndex = -1
                                    linesListView.dropTargetIndex = -1
                                    rowContent.x = 0
                                    rowContent.y = 0
                                }
                            }
                        }

                        // Click area for selection (non-drag region)
                        MouseArea {
                            Layout.fillWidth: false
                            Layout.preferredWidth: 0
                            Layout.preferredHeight: 0
                            visible: false
                        }

                        CheckBox {
                            Layout.preferredWidth: 40
                            checked: modelData.visible
                            onCheckedChanged: {
                                var lines = lineLibraryDialog.elementLines.slice()
                                var entry = Object.assign({}, lines[index])
                                entry.visible = checked
                                lines[index] = entry
                                lineLibraryDialog.elementLines = lines
                            }
                        }

                        Label {
                            text: modelData.symbol
                            font.bold: true
                            Layout.preferredWidth: 60
                        }

                        Label {
                            text: modelData.z
                            Layout.preferredWidth: 36
                            horizontalAlignment: Text.AlignHCenter
                        }

                        TextField {
                            text: modelData.Ka.toFixed(3)
                            implicitHeight: 36
                            Layout.preferredWidth: 80
                            horizontalAlignment: Text.AlignHCenter
                            validator: DoubleValidator { bottom: 0; decimals: 3 }
                            onEditingFinished: {
                                var lines = lineLibraryDialog.elementLines.slice()
                                var entry = Object.assign({}, lines[index])
                                entry.Ka = parseFloat(text)
                                lines[index] = entry
                                lineLibraryDialog.elementLines = lines
                            }
                        }

                        TextField {
                            text: modelData.Kb.toFixed(3)
                            implicitHeight: 36
                            Layout.preferredWidth: 80
                            horizontalAlignment: Text.AlignHCenter
                            validator: DoubleValidator { bottom: 0; decimals: 3 }
                            onEditingFinished: {
                                var lines = lineLibraryDialog.elementLines.slice()
                                var entry = Object.assign({}, lines[index])
                                entry.Kb = parseFloat(text)
                                lines[index] = entry
                                lineLibraryDialog.elementLines = lines
                            }
                        }

                        TextField {
                            text: modelData.La.toFixed(3)
                            implicitHeight: 36
                            Layout.preferredWidth: 80
                            horizontalAlignment: Text.AlignHCenter
                            validator: DoubleValidator { bottom: 0; decimals: 3 }
                            onEditingFinished: {
                                var lines = lineLibraryDialog.elementLines.slice()
                                var entry = Object.assign({}, lines[index])
                                entry.La = parseFloat(text)
                                lines[index] = entry
                                lineLibraryDialog.elementLines = lines
                            }
                        }

                        TextField {
                            text: modelData.Lb.toFixed(3)
                            implicitHeight: 36
                            Layout.preferredWidth: 80
                            horizontalAlignment: Text.AlignHCenter
                            validator: DoubleValidator { bottom: 0; decimals: 3 }
                            onEditingFinished: {
                                var lines = lineLibraryDialog.elementLines.slice()
                                var entry = Object.assign({}, lines[index])
                                entry.Lb = parseFloat(text)
                                lines[index] = entry
                                lineLibraryDialog.elementLines = lines
                            }
                        }

                        Label {
                            text: modelData.customOrder
                            Layout.preferredWidth: 48
                            horizontalAlignment: Text.AlignHCenter
                            visible: lineLibraryDialog.displayOrder === "custom"
                        }

                        Item { Layout.fillWidth: true }
                    }
                }

                // Row-level click for selection (behind the drag handle)
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    onClicked: lineLibraryDialog.selectedLineIndex = index
                }
            }
        }

        // Show lines toggle
        Switch {
            text: "Show Lines on Spectrum Viewer"
            checked: lineLibraryDialog.showLinesOnSpectrum
            onCheckedChanged: lineLibraryDialog.showLinesOnSpectrum = checked
        }

        // Footer
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Item { Layout.fillWidth: true }

            Button {
                text: "Cancel"
                flat: true
                implicitHeight: 48
                onClicked: {
                    cancelled()
                    lineLibraryDialog.close()
                }
            }

            Button {
                text: "Apply"
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    applied()
                    lineLibraryDialog.close()
                }
            }
        }
    }
}
