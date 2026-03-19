import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

// PeriodicTable.qml -- Interactive periodic table for element selection.
// Based on deep-source CoreUILib PeriodicTableControl layout.
// Supports multi-select with color-coded chemical groups.
// Double-click selected element to change its line color.

// Uses ColorPickerDialog (custom, cross-platform, glove-friendly)

Rectangle {
    id: periodicTable
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    // Selected element symbols (array of strings)
    property var selectedElements: []

    // Per-element custom colors: { "Fe": "#4fc3f7", "Cr": "#ff7043", ... }
    property var elementColors: ({})

    signal elementToggled(string symbol, bool selected)
    signal elementColorChanged(string symbol, color newColor)

    // Default line colors assigned in selection order
    readonly property var defaultLineColors: [
        "#4fc3f7", "#ff7043", "#66bb6a", "#ab47bc", "#ffca28",
        "#26c6da", "#ef5350", "#8d6e63", "#78909c", "#ec407a",
        "#5c6bc0", "#29b6f6", "#9ccc65", "#ffa726", "#7e57c2"
    ]

    // Track selection order for default color assignment
    property int colorIndex: 0

    function getElementColor(symbol) {
        if (elementColors[symbol]) return elementColors[symbol]
        return "#ffffff"
    }

    // Cell sizing
    readonly property int cellSize: 44
    readonly property int cellSpacing: 2
    readonly property int cols: 18

    implicitWidth: cols * (cellSize + cellSpacing) + cellSpacing
    implicitHeight: 10 * (cellSize + cellSpacing) + cellSpacing + 8

    // Group colors (matching deep-source CoreUILib)
    readonly property color colorNonMetals:          "#F7B500"
    readonly property color colorNobleGases:         "#8EB1D0"
    readonly property color colorAlkaliMetals:       "#E9C93A"
    readonly property color colorAlkalineEarthMetals:"#CE3262"
    readonly property color colorMetalloids:         "#FF7E28"
    readonly property color colorHalogens:           "#005DAA"
    readonly property color colorOtherMetals:        "#B9C237"
    readonly property color colorTransitionMetals:   "#EF7283"
    readonly property color colorRareEarth:          "#D3BDA7"

    function getGroupColor(atomicNumber) {
        if ([1,6,7,8,15,16,34].indexOf(atomicNumber) >= 0) return colorNonMetals
        if ([2,10,18,36,54,86].indexOf(atomicNumber) >= 0) return colorNobleGases
        if ([3,11,19,37,55,87].indexOf(atomicNumber) >= 0) return colorAlkaliMetals
        if ([4,12,20,38,56,88].indexOf(atomicNumber) >= 0) return colorAlkalineEarthMetals
        if ([5,14,32,33,51,52].indexOf(atomicNumber) >= 0) return colorMetalloids
        if ([9,17,35,53,85].indexOf(atomicNumber) >= 0) return colorHalogens
        if ([13,31,49,50,81,82,83,84].indexOf(atomicNumber) >= 0) return colorOtherMetals
        if ([21,22,23,24,25,26,27,28,29,30,39,40,41,42,43,44,45,46,47,48,72,73,74,75,76,77,78,79,80].indexOf(atomicNumber) >= 0) return colorTransitionMetals
        if ((atomicNumber >= 57 && atomicNumber <= 71) || (atomicNumber >= 89 && atomicNumber <= 103)) return colorRareEarth
        return "#666666"
    }

    // Element data: [symbol, atomicNumber, column, row]
    readonly property var elements: [
        ["H",1,0,0],["He",2,17,0],
        ["Li",3,0,1],["Be",4,1,1],["B",5,12,1],["C",6,13,1],["N",7,14,1],["O",8,15,1],["F",9,16,1],["Ne",10,17,1],
        ["Na",11,0,2],["Mg",12,1,2],["Al",13,12,2],["Si",14,13,2],["P",15,14,2],["S",16,15,2],["Cl",17,16,2],["Ar",18,17,2],
        ["K",19,0,3],["Ca",20,1,3],["Sc",21,2,3],["Ti",22,3,3],["V",23,4,3],["Cr",24,5,3],["Mn",25,6,3],["Fe",26,7,3],
        ["Co",27,8,3],["Ni",28,9,3],["Cu",29,10,3],["Zn",30,11,3],["Ga",31,12,3],["Ge",32,13,3],["As",33,14,3],["Se",34,15,3],["Br",35,16,3],["Kr",36,17,3],
        ["Rb",37,0,4],["Sr",38,1,4],["Y",39,2,4],["Zr",40,3,4],["Nb",41,4,4],["Mo",42,5,4],["Tc",43,6,4],["Ru",44,7,4],
        ["Rh",45,8,4],["Pd",46,9,4],["Ag",47,10,4],["Cd",48,11,4],["In",49,12,4],["Sn",50,13,4],["Sb",51,14,4],["Te",52,15,4],["I",53,16,4],["Xe",54,17,4],
        ["Cs",55,0,5],["Ba",56,1,5],["Hf",72,3,5],["Ta",73,4,5],["W",74,5,5],["Re",75,6,5],["Os",76,7,5],
        ["Ir",77,8,5],["Pt",78,9,5],["Au",79,10,5],["Hg",80,11,5],["Tl",81,12,5],["Pb",82,13,5],["Bi",83,14,5],["Po",84,15,5],["At",85,16,5],["Rn",86,17,5],
        ["Fr",87,0,6],["Ra",88,1,6],
        ["La",57,3,8],["Ce",58,4,8],["Pr",59,5,8],["Nd",60,6,8],["Pm",61,7,8],
        ["Sm",62,8,8],["Eu",63,9,8],["Gd",64,10,8],["Tb",65,11,8],["Dy",66,12,8],
        ["Ho",67,13,8],["Er",68,14,8],["Tm",69,15,8],["Yb",70,16,8],["Lu",71,17,8],
        ["Ac",89,3,9],["Th",90,4,9],["Pa",91,5,9],["U",92,6,9],["Np",93,7,9],
        ["Pu",94,8,9],["Am",95,9,9],["Cm",96,10,9],["Bk",97,11,9],["Cf",98,12,9],
        ["Es",99,13,9],["Fm",100,14,9],["Md",101,15,9],["No",102,16,9],["Lr",103,17,9]
    ]

    function isSelected(symbol) {
        return selectedElements.indexOf(symbol) >= 0
    }

    function toggleElement(symbol) {
        var arr = selectedElements.slice()
        var idx = arr.indexOf(symbol)
        if (idx >= 0) {
            arr.splice(idx, 1)
            // Remove color assignment
            var colors = Object.assign({}, elementColors)
            delete colors[symbol]
            elementColors = colors
            selectedElements = arr
            elementToggled(symbol, false)
        } else {
            // Assign default color
            var colors2 = Object.assign({}, elementColors)
            colors2[symbol] = defaultLineColors[colorIndex % defaultLineColors.length]
            colorIndex++
            elementColors = colors2
            arr.push(symbol)
            selectedElements = arr
            elementToggled(symbol, true)
        }
    }

    function setElementColor(symbol, newColor) {
        var colors = Object.assign({}, elementColors)
        colors[symbol] = newColor.toString()
        elementColors = colors
        elementColorChanged(symbol, newColor)
    }

    // Custom color picker (cross-platform, glove-friendly)
    ColorPickerDialog {
        id: colorDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        property string _symbol: ""
        onColorConfirmed: function(pickedColor) {
            periodicTable.setElementColor(_symbol, pickedColor)
        }
    }

    // La/Ac placeholder markers
    Rectangle {
        x: 2 * (cellSize + cellSpacing) + cellSpacing
        y: 5 * (cellSize + cellSpacing) + cellSpacing
        width: cellSize; height: cellSize; radius: 3
        color: Qt.darker(colorRareEarth, 1.4); border.color: colorRareEarth
        Label { anchors.centerIn: parent; text: "La\u2013Lu"; font.pixelSize: 10; font.bold: true; color: "#ffffff" }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: { for (var i = 57; i <= 71; i++) for (var j = 0; j < elements.length; j++) if (elements[j][1] === i && !isSelected(elements[j][0])) toggleElement(elements[j][0]) }
        }
    }

    Rectangle {
        x: 2 * (cellSize + cellSpacing) + cellSpacing
        y: 6 * (cellSize + cellSpacing) + cellSpacing
        width: cellSize; height: cellSize; radius: 3
        color: Qt.darker(colorRareEarth, 1.6); border.color: colorRareEarth
        Label { anchors.centerIn: parent; text: "Ac\u2013Lr"; font.pixelSize: 10; font.bold: true; color: "#ffffff" }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: { for (var i = 89; i <= 103; i++) for (var j = 0; j < elements.length; j++) if (elements[j][1] === i && !isSelected(elements[j][0])) toggleElement(elements[j][0]) }
        }
    }

    // Element cells
    Repeater {
        model: periodicTable.elements

        Rectangle {
            id: cell
            required property var modelData
            readonly property string symbol: modelData[0]
            readonly property int atomicNum: modelData[1]
            readonly property int col: modelData[2]
            readonly property int row: modelData[3]
            readonly property bool selected: periodicTable.isSelected(symbol)
            readonly property color groupColor: periodicTable.getGroupColor(atomicNum)
            readonly property color assignedColor: periodicTable.getElementColor(symbol)

            x: col * (periodicTable.cellSize + periodicTable.cellSpacing) + periodicTable.cellSpacing
            y: row * (periodicTable.cellSize + periodicTable.cellSpacing) + periodicTable.cellSpacing
            width: periodicTable.cellSize
            height: periodicTable.cellSize
            radius: 3

            color: selected ? groupColor : Qt.darker(groupColor, 2.5)
            border.color: mouseArea.containsMouse ? "#ffffff" : (selected ? Qt.lighter(groupColor, 1.3) : Qt.darker(groupColor, 1.5))
            border.width: selected ? 2 : 1

            // Color indicator triangle (top-right corner, shows assigned line color)
            Canvas {
                id: triangleCanvas
                anchors.fill: parent
                visible: cell.selected

                // Force repaint when color changes
                property color triColor: cell.assignedColor
                onTriColorChanged: requestPaint()

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.fillStyle = triColor
                    ctx.beginPath()
                    ctx.moveTo(width - 14, 0)
                    ctx.lineTo(width, 0)
                    ctx.lineTo(width, 14)
                    ctx.closePath()
                    ctx.fill()
                    // Tiny border for visibility
                    ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.3)
                    ctx.lineWidth = 0.5
                    ctx.stroke()
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: -2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: cell.atomicNum
                    font.pixelSize: 9
                    color: cell.selected ? "#000000" : "#cccccc"
                    opacity: 0.7
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: cell.symbol
                    font.pixelSize: 16
                    font.bold: true
                    color: cell.selected ? "#000000" : "#ffffff"
                }
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                pressAndHoldInterval: 500

                onClicked: periodicTable.toggleElement(cell.symbol)

                onPressAndHold: {
                    if (cell.selected) {
                        colorDialog._symbol = cell.symbol
                        colorDialog.selectedColor = cell.assignedColor
                        colorDialog.open()
                    }
                }
            }

            ToolTip {
                visible: mouseArea.containsMouse
                text: cell.symbol + " (" + cell.atomicNum + ")"
                      + (cell.selected ? " \u2014 hold to change color" : "")
                delay: 500
            }
        }
    }
}
