import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "controls"
import "dialogs"

// SpectrumViewerTab.qml -- Results tab: spectrum viewer + element results + results list.
// Uses SpectrumChart control with full zoom/pan/axes/grid/cursor readout.

Rectangle {
    id: spectrumViewerTab
    color: "transparent"
    width: 1024
    height: 768

    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property bool demoMode: true
        property var elementColorMap: ({})
        property color accentPurple: "#CE93D8"
        property bool darkMode: true
    }

    property var markerElements: []
    property var resultsList: []
    property var lastResult: null
    property int selectedResultIndex: -1
    property real splitFraction: 0.65

    // Energy lookup table
    readonly property var lineEnergies: ({
        "Na":{Ka:1.041,Kb:1.071},"Mg":{Ka:1.254,Kb:1.302},"Al":{Ka:1.487,Kb:1.557},
        "Si":{Ka:1.740,Kb:1.836},"P":{Ka:2.014,Kb:2.139},"S":{Ka:2.308,Kb:2.464},
        "Cl":{Ka:2.622,Kb:2.816},"K":{Ka:3.314,Kb:3.590},"Ca":{Ka:3.692,Kb:4.013},
        "Ti":{Ka:4.511,Kb:4.932},"V":{Ka:4.952,Kb:5.427},"Cr":{Ka:5.415,Kb:5.947},
        "Mn":{Ka:5.899,Kb:6.490},"Fe":{Ka:6.404,Kb:7.058},"Co":{Ka:6.930,Kb:7.649},
        "Ni":{Ka:7.472,Kb:8.265},"Cu":{Ka:8.048,Kb:8.905},"Zn":{Ka:8.639,Kb:9.572},
        "Mo":{Ka:17.479,Kb:19.608},"Ag":{Ka:22.163,Kb:24.942},"Sn":{Ka:25.271,Kb:28.486},
        "W":{Ka:59.318,Kb:67.244,La:8.398},"Pb":{Ka:74.969,Kb:84.936,La:10.551}
    })

    // Generate demo spectrum counts array
    function generateDemoSpectrum() {
        var numCh = 2048
        var disp = 0.02  // 40 keV / 2048 channels
        var counts = new Array(numCh)

        // Background continuum
        for (var ch = 0; ch < numCh; ch++) {
            var e = ch * disp
            counts[ch] = 5000 * Math.exp(-0.15 * e) + 20 + Math.random() * 10
        }

        // Add peaks for SS316-like alloy
        var peaks = [
            { e: 6.404, amp: 9000, sig: 0.07 },   // Fe Ka
            { e: 7.058, amp: 1500, sig: 0.07 },   // Fe Kb
            { e: 5.415, amp: 5500, sig: 0.07 },   // Cr Ka
            { e: 5.947, amp: 900, sig: 0.07 },    // Cr Kb
            { e: 7.472, amp: 3500, sig: 0.07 },   // Ni Ka
            { e: 8.265, amp: 600, sig: 0.07 },    // Ni Kb
            { e: 17.479, amp: 1800, sig: 0.10 },  // Mo Ka
            { e: 19.608, amp: 400, sig: 0.10 },   // Mo Kb
            { e: 8.048, amp: 2200, sig: 0.07 },   // Cu Ka
            { e: 4.511, amp: 1200, sig: 0.07 },   // Ti Ka
            { e: 5.899, amp: 1000, sig: 0.07 },   // Mn Ka
            { e: 1.740, amp: 600, sig: 0.05 }     // Si Ka
        ]

        for (var pi = 0; pi < peaks.length; pi++) {
            var pk = peaks[pi]
            var chCenter = Math.round(pk.e / disp)
            var chRange = Math.round(pk.sig * 5 / disp)
            for (var ci = Math.max(0, chCenter - chRange); ci < Math.min(numCh, chCenter + chRange); ci++) {
                var en = ci * disp
                var d = (en - pk.e) / pk.sig
                counts[ci] += pk.amp * Math.exp(-0.5 * d * d)
            }
        }

        // Add Poisson-like noise
        for (var ni = 0; ni < numCh; ni++) {
            counts[ni] = Math.max(0, counts[ni] + (Math.random() - 0.5) * Math.sqrt(Math.max(1, counts[ni])) * 2)
        }

        return { counts: counts, dispersion: disp, zeroOffset: 0, color: "#4fc3f7", name: "Spectrum 1" }
    }

    // Build element markers from selected elements
    function buildElementMarkers() {
        var markers = []
        for (var i = 0; i < markerElements.length; i++) {
            var sym = markerElements[i]
            var data = lineEnergies[sym]
            var col = root.elementColorMap[sym] || "#ffffff"
            if (!data) continue
            if (data.Ka) markers.push({ symbol: sym, energy: data.Ka, line: "Ka", color: col })
            if (data.Kb) markers.push({ symbol: sym, energy: data.Kb, line: "Kb", color: col })
            if (data.La) markers.push({ symbol: sym, energy: data.La, line: "La", color: col })
        }
        return markers
    }

    Component.onCompleted: {
        if (root.demoMode && resultsList.length === 0)
            generateDemoResults()
    }

    function generateDemoResults() {
        var methods = ["Alloy_LE-FP", "MiningLE-FP", "Soil-FP"]
        var grades = ["SS 316", "SS 304", "Brass CuZn37", "Ti-6Al-4V", "Inconel 625"]
        var data = []
        var now = Date.now()
        for (var i = 0; i < 15; i++) {
            var match = 75 + Math.random() * 25
            var pass = match > 85
            var crConc = pass ? 17.0 + (Math.random() - 0.5) : 14.5 + Math.random()
            var moConc = pass ? 2.5 + (Math.random() * 0.4 - 0.2) : 1.5 + Math.random() * 0.5
            var sampleNames = ["Sample-A", "Sample-B", "Control-1", "Batch-Test", "QC-Check"]
            data.push({
                measurementId: 15 - i,
                timestamp: new Date(now - i * 300000).toISOString().substring(0, 19).replace("T", " "),
                methodName: methods[i % 3], gradeName: grades[i % 5],
                gradeMatch: match, passFail: pass,
                triggerSource: i % 2 === 0 ? "MANUAL" : "PLC", durationS: 10,
                metadata: {
                    "Sample Name": sampleNames[i % 5],
                    "Sample Number": "SN-" + String(1000 + i).substring(1)
                },
                capturedImages: (i % 3 === 0)
                    ? [root._demoCam1 || "", root._demoCam2 || "", root._demoCam3 || ""]
                    : (i % 3 === 1)
                      ? [root._demoCam1 || "", root._demoCam2 || "", ""]
                      : [root._demoCam1 || "", "", ""],
                elements: [
                    { symbol: "Fe", concentration: 67 + (Math.random()*2-1), stdDev: 0.26, specMin: 62, specMax: 72 },
                    { symbol: "Cr", concentration: crConc, stdDev: 0.15, specMin: 16, specMax: 18 },
                    { symbol: "Ni", concentration: 12 + (Math.random()*0.6-0.3), stdDev: 0.12, specMin: 10, specMax: 14 },
                    { symbol: "Mo", concentration: moConc, stdDev: 0.08, specMin: 2, specMax: 3 },
                    { symbol: "Mn", concentration: 1 + (Math.random()*0.2-0.1), stdDev: 0.05, specMin: 0, specMax: 2 },
                    { symbol: "Si", concentration: 0.5 + (Math.random()*0.1-0.05), stdDev: 0.03, specMin: 0, specMax: 0.75 }
                ],
                spectra: []
            })
        }
        resultsList = data
        if (data.length > 0) { selectedResultIndex = 0; lastResult = data[0] }

        // Auto-select demo elements
        var demo = ["Fe","Cr","Ni","Mo","Cu","Ti"]
        var colors = Object.assign({}, root.elementColorMap)
        var pal = ["#4fc3f7","#ff7043","#66bb6a","#ab47bc","#ffca28","#26c6da"]
        for (var j = 0; j < demo.length; j++) {
            if (!colors[demo[j]]) colors[demo[j]] = pal[j]
        }
        root.elementColorMap = colors
        markerElements = demo
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onMeasurementComplete(result) {
            var list = spectrumViewerTab.resultsList.slice()
            list.unshift(result)
            spectrumViewerTab.resultsList = list
            spectrumViewerTab.selectedResultIndex = 0
            spectrumViewerTab.lastResult = result
        }
    }

    function openDetailsForItem(item) {
        specResultsPopup.result = item
        specResultsPopup.capturedImages = item.capturedImages || null
        specResultsPopup.open()
    }

    PeriodicTableDialog {
        id: ptDialog; parent: Overlay.overlay; anchors.centerIn: parent
        selectedElements: spectrumViewerTab.markerElements
        elementColors: root.elementColorMap
        onAccepted: {
            spectrumViewerTab.markerElements = ptDialog.selectedElements
            root.elementColorMap = ptDialog.elementColors
        }
    }

    FilterDialog { id: resultsFilterDialog; parent: Overlay.overlay; anchors.centerIn: parent }

    ResultsPopupDialog {
        id: specResultsPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    Row {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 0

        // ============ LEFT: spectrum + table ============
        Item {
            id: leftPane
            width: parent.width - 288
            height: parent.height
            clip: true

            // Toolbar
            Row {
                id: toolbar
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                height: 36; spacing: 6

                ComboBox { model: ["Cond 1"]; width: 90; height: 32; font.pixelSize: 12 }

                Button {
                    id: logYBtn
                    text: "Log Y"
                    checkable: true
                    checked: config.spectrumLogScale
                    height: 32; font.pixelSize: 12; padding: 6
                    onCheckedChanged: { specChart.logScale = checked; config.spectrumLogScale = checked }
                }

                Button {
                    id: overlayBtn
                    text: "Lines"
                    checkable: true
                    checked: config.spectrumShowMarkers
                    height: 32; font.pixelSize: 12; padding: 6
                    Material.background: checked ? "#7B1FA2" : "transparent"
                    Material.foreground: checked ? "#fff" : undefined
                    onCheckedChanged: config.spectrumShowMarkers = checked
                }

                Rectangle { width: 1; height: 24; color: Material.dividerColor; anchors.verticalCenter: parent.verticalCenter }

                Button {
                    text: "Elements..."
                    height: 32; font.pixelSize: 12; padding: 6
                    onClicked: ptDialog.open()
                    Material.background: Material.dialogColor
                }

                Button {
                    text: "Auto"
                    height: 32; font.pixelSize: 12; padding: 6
                    Material.background: "#1976D2"; Material.foreground: "#fff"
                    onClicked: {
                        var demo = ["Fe","Cr","Ni","Mo","Cu","Ti"]
                        var colors = Object.assign({}, root.elementColorMap)
                        var pal = ["#4fc3f7","#ff7043","#66bb6a","#ab47bc","#ffca28","#26c6da"]
                        for (var i = 0; i < demo.length; i++) {
                            if (!colors[demo[i]]) colors[demo[i]] = pal[i]
                        }
                        root.elementColorMap = colors
                        markerElements = demo
                    }
                }

                Button {
                    text: "Clear"
                    flat: true; height: 32; font.pixelSize: 12; padding: 6
                    visible: markerElements.length > 0
                    onClicked: markerElements = []
                }

                Button {
                    text: "Fit"
                    flat: true; height: 32; font.pixelSize: 12; padding: 6
                    onClicked: specChart.fitToData()
                }

                Button {
                    text: "Reset"
                    flat: true; height: 32; font.pixelSize: 12; padding: 6
                    onClicked: specChart.resetView()
                }
            }

            // Spectrum chart (using new SpectrumChart control)
            SpectrumChart {
                id: specChart
                anchors.left: parent.left; anchors.right: parent.right
                anchors.top: toolbar.bottom; anchors.topMargin: 4
                height: (parent.height - toolbar.height - 8) * splitFraction
                darkMode: root.darkMode !== undefined ? root.darkMode : true

                spectra: {
                    if (root.demoMode) return [generateDemoSpectrum()]
                    // Real mode: use spectrum from lastResult
                    if (lastResult && lastResult.spectra && lastResult.spectra.length > 0) {
                        return lastResult.spectra.map(function(s) {
                            return {
                                counts: s.counts || [],
                                dispersion: s.slope ? s.slope / 1000.0 : 0.02,
                                zeroOffset: s.intercept ? s.intercept / 1e6 : 0,
                                color: "#4fc3f7",
                                name: "Spectrum"
                            }
                        })
                    }
                    return []
                }

                elementMarkers: overlayBtn.checked ? buildElementMarkers() : []
            }

            // Draggable splitter
            Rectangle {
                id: splitter
                anchors.left: parent.left; anchors.right: parent.right
                y: specChart.y + specChart.height
                height: 8
                color: splitterMa.containsMouse || splitterMa.pressed ? Material.accentColor : Material.dividerColor
                radius: 4

                Row {
                    anchors.centerIn: parent; spacing: 4
                    Repeater { model: 5; Rectangle { width: 3; height: 3; radius: 1.5; color: splitterMa.containsMouse ? "#fff" : "#888" } }
                }

                MouseArea {
                    id: splitterMa; anchors.fill: parent; anchors.topMargin: -4; anchors.bottomMargin: -4
                    cursorShape: Qt.SplitVCursor; hoverEnabled: true
                    property real startY: 0; property real startFrac: 0
                    onPressed: function(mouse) { startY = mouse.y + splitter.y; startFrac = splitFraction }
                    onPositionChanged: function(mouse) {
                        if (!pressed) return
                        var availH = leftPane.height - toolbar.height - 8
                        var dy = (mouse.y + splitter.y) - startY
                        splitFraction = Math.max(0.25, Math.min(0.85, startFrac + dy / availH))
                    }
                }
            }

            // Element results table
            Rectangle {
                anchors.left: parent.left; anchors.right: parent.right
                anchors.top: splitter.bottom; anchors.bottom: parent.bottom
                color: "transparent"; border.color: Material.dividerColor; radius: 4

                ColumnLayout {
                    anchors.fill: parent; spacing: 0

                    RowLayout {
                        Layout.fillWidth: true; Layout.preferredHeight: 26; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 4
                        Label { text: "Element Results"; font.pixelSize: 12; font.bold: true; opacity: 0.6; Layout.fillWidth: true }
                        Button {
                            text: "CSV"; implicitHeight: 22; implicitWidth: 38; font.pixelSize: 9; padding: 2; flat: true; opacity: 0.6
                            onClicked: {
                                if (typeof backend !== "undefined" && lastResult)
                                    backend.exportCsv({ "measurement_id": lastResult.measurementId }, "")
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        ElementTable {
                            anchors.fill: parent; anchors.margins: 2
                            elements: lastResult ? lastResult.elements : []
                        }
                    }
                }
            }
        }

        Item { width: 8; height: parent.height }

        // ============ RIGHT: results list ============
        Item {
            width: 280; height: parent.height; clip: true

            ColumnLayout {
                anchors.fill: parent; spacing: 4

                RowLayout {
                    Layout.fillWidth: true; spacing: 4
                    TextField { id: searchField; placeholderText: "Search..."; Layout.fillWidth: true; implicitHeight: 36; font.pixelSize: 12 }
                    Button { text: "\u2630 Filter"; implicitHeight: 36; implicitWidth: 72; font.pixelSize: 12; padding: 4; Material.background: Material.dialogColor; onClicked: resultsFilterDialog.open() }
                }

                Label { text: resultsList.length + " result" + (resultsList.length !== 1 ? "s" : ""); font.pixelSize: 11; opacity: 0.5 }

                Rectangle {
                    Layout.fillWidth: true; height: 28; color: Qt.rgba(1,1,1,0.05); radius: 3
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 4
                        Label { text: "#"; font.pixelSize: 10; font.bold: true; opacity: 0.6; Layout.preferredWidth: 28 }
                        Label { text: "Method"; font.pixelSize: 10; font.bold: true; opacity: 0.6; Layout.fillWidth: true }
                        Label { text: "Grade"; font.pixelSize: 10; font.bold: true; opacity: 0.6; Layout.preferredWidth: 70 }
                        Label { text: ""; font.pixelSize: 10; Layout.preferredWidth: 36 }
                    }
                }

                ListView {
                    id: resultsListView; Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    model: spectrumViewerTab.resultsList; currentIndex: spectrumViewerTab.selectedResultIndex
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 14
                        contentItem: Rectangle { implicitWidth: 10; radius: 5; color: parent.pressed ? "#888" : parent.hovered ? "#666" : "#444" }
                    }

                    delegate: Rectangle {
                        width: resultsListView.width - 14; height: 36; radius: 3
                        color: resultsListView.currentIndex === index
                               ? Qt.rgba(root.accentPurple.r, root.accentPurple.g, root.accentPurple.b, 0.25)
                               : (index % 2 === 0 ? "transparent" : Qt.rgba(1,1,1,0.02))

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 4
                            Label { text: modelData.measurementId; font.pixelSize: 11; opacity: 0.5; Layout.preferredWidth: 28 }
                            Label { text: modelData.methodName || ""; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideRight }
                            Label { text: modelData.gradeName || ""; font.pixelSize: 11; Layout.preferredWidth: 70; elide: Text.ElideRight; opacity: 0.7 }
                            Rectangle { Layout.preferredWidth: 36; Layout.preferredHeight: 18; radius: 3; color: modelData.passFail ? "#1B5E20" : "#B71C1C"
                                Label { anchors.centerIn: parent; text: modelData.passFail ? "P" : "F"; font.pixelSize: 9; font.bold: true; color: "#fff" }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                spectrumViewerTab.selectedResultIndex = index
                                spectrumViewerTab.lastResult = modelData
                                resultsListView.currentIndex = index
                            }
                            onDoubleClicked: {
                                spectrumViewerTab.selectedResultIndex = index
                                spectrumViewerTab.lastResult = modelData
                                spectrumViewerTab.openDetailsForItem(modelData)
                            }
                            onPressAndHold: {
                                spectrumViewerTab.selectedResultIndex = index
                                spectrumViewerTab.lastResult = modelData
                                spectrumViewerTab.openDetailsForItem(modelData)
                            }
                        }
                    }

                    Label { anchors.centerIn: parent; text: "No results yet\nCollect measurements"; horizontalAlignment: Text.AlignHCenter; visible: resultsListView.count === 0; opacity: 0.4; font.pixelSize: 12 }
                }
            }
        }
    }
}
