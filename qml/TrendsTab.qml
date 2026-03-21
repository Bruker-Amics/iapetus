import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "controls"
import "dialogs"

// TrendsTab.qml -- Element trends, grade match statistics, and summary charts.

Rectangle {
    id: trendsTab
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    // Designer-safe root: resolves to ApplicationWindow at runtime,
    // provides sensible defaults when opened standalone in Qt Design Studio
    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property var elementColorMap: ({})
        property bool demoMode: true
        property bool testPassFail: true
        property bool darkMode: true
    }

    property var selectedElements: {
        // Restore from saved preferences
        var saved = config.selectedElements
        if (saved && saved.length > 0) return saved
        return []
    }

    function getElementColor(symbol) {
        return root.elementColorMap[symbol] || "#ffffff"
    }

    // --- Chart display options ---
    property bool showMinMax: config.trendsShowMinMax
    property bool showPoints: config.trendsShowPoints
    property bool showPassFailBar: config.trendsShowPassFail

    onShowMinMaxChanged: config.trendsShowMinMax = showMinMax
    onShowPointsChanged: config.trendsShowPoints = showPoints
    onShowPassFailBarChanged: config.trendsShowPassFail = showPassFailBar

    // --- Trend data ---
    // { "Fe": [{x, y, sd, passFail, measurementId, methodName, gradeName, gradeMatch, tsLabel}...] }
    property var trendData: ({})
    // Spec limits per element: { "Fe": {min: 65, max: 70}, ... }
    property var specLimits: ({})
    // Flat list of {x, passFail} for bar chart (one per measurement point index)
    property var passFailData: []
    // Time axis labels: [{x, label}]  (x is point index)
    property var timeLabels: []
    // Total number of data points
    property int pointCount: 0

    // --- Tooltip state ---
    property int hoveredIndex: -1

    // --- Drag selection state ---
    property int dragStartIndex: -1
    property int dragEndIndex: -1
    property bool isDragging: false
    property bool showSelectionSummary: false

    // Computed selection range (always low..high)
    readonly property int selectionStart: dragStartIndex <= dragEndIndex ? dragStartIndex : dragEndIndex
    readonly property int selectionEnd: dragStartIndex <= dragEndIndex ? dragEndIndex : dragStartIndex

    // Time range parameters for demo data
    function getTimeRangeParams() {
        var idx = timeRange.currentIndex
        // [numPoints, intervalMs, majorEvery, minorEvery, majorFormat, minorFormat]
        switch (idx) {
        case 0: // Last Hour: 60 points, 1 per minute
            return { numPoints: 60, intervalMs: 60000, majorEvery: 15, minorEvery: 5,
                     sinPeriod: 60, majorFmt: "time", minorFmt: "time" }
        case 1: // Last Shift: 8 hours, 1 per 5 min = 96 points
            return { numPoints: 96, intervalMs: 300000, majorEvery: 12, minorEvery: 3,
                     sinPeriod: 48, majorFmt: "time", minorFmt: "time" }
        case 2: // Last Day: 24 hours, 1 per 10 min = 144 points
            return { numPoints: 144, intervalMs: 600000, majorEvery: 6, minorEvery: 3,
                     sinPeriod: 72, majorFmt: "time", minorFmt: "time" }
        case 3: // Last Week: 168 points, 1 per hour
            return { numPoints: 168, intervalMs: 3600000, majorEvery: 24, minorEvery: 6,
                     sinPeriod: 24, majorFmt: "date", minorFmt: "time" }
        default: // Custom: same as week
            return { numPoints: 168, intervalMs: 3600000, majorEvery: 24, minorEvery: 6,
                     sinPeriod: 24, majorFmt: "date", minorFmt: "time" }
        }
    }

    function generateDemoTrends() {
        var data = {}
        var bases = {"Fe":67,"Cr":17,"Ni":12,"Mo":2.5,"Cu":0.3,"Ti":0.1,"Mn":1.0,"Si":0.5}
        var limits = {"Fe":{min:65,max:70},"Cr":{min:15,max:20},"Ni":{min:10,max:14},
                      "Mo":{min:1.5,max:3.5},"Cu":{min:0.1,max:0.6},"Ti":{min:0.0,max:0.3},
                      "Mn":{min:0.5,max:1.5},"Si":{min:0.2,max:0.8}}

        var now = new Date()
        var params = getTimeRangeParams()
        var numPoints = params.numPoints
        var pfData = []
        var labels = []
        var methods = ["Alloy", "Mining", "Soil"]
        var grades = ["316L", "304", "A36", "C1018"]
        var months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]

        // Pre-compute time labels based on range
        for (var t = 0; t < numPoints; t++) {
            var d = new Date(now.getTime() - (numPoints - t) * params.intervalMs)
            var hh = d.getHours()
            var mm = d.getMinutes()
            var timeStr = (hh < 10 ? "0" : "") + hh + ":" + (mm < 10 ? "0" : "") + mm

            if (t % params.majorEvery === 0) {
                var majorLabel = params.majorFmt === "date"
                    ? months[d.getMonth()] + " " + d.getDate()
                    : timeStr
                labels.push({x: t, label: majorLabel, major: true})
            } else if (t % params.minorEvery === 0) {
                labels.push({x: t, label: timeStr, major: false})
            }
        }

        for (var i = 0; i < selectedElements.length; i++) {
            var sym = selectedElements[i]
            var base = bases[sym] || 1.0
            var lim = limits[sym] || {min: base * 0.9, max: base * 1.1}
            var points = []
            for (var j = 0; j < numPoints; j++) {
                var ts = new Date(now.getTime() - (numPoints - j) * params.intervalMs)
                var conc = base + 2.0 * Math.sin(2 * Math.PI * j / params.sinPeriod) + (Math.random() - 0.5)
                var sd = 0.1 + Math.random() * 0.3
                var pf = conc >= lim.min && conc <= lim.max
                var method = methods[j % methods.length]
                var grade = grades[j % grades.length]
                var hh2 = ts.getHours()
                var mm2 = ts.getMinutes()
                var tsStr = ts.getFullYear() + "-" +
                    ((ts.getMonth()+1) < 10 ? "0" : "") + (ts.getMonth()+1) + "-" +
                    (ts.getDate() < 10 ? "0" : "") + ts.getDate() + " " +
                    (hh2 < 10 ? "0" : "") + hh2 + ":" +
                    (mm2 < 10 ? "0" : "") + mm2
                points.push({
                    x: j,
                    y: conc,
                    sd: sd,
                    passFail: pf,
                    measurementId: j + 1,
                    methodName: method,
                    gradeName: grade,
                    gradeMatch: 80 + Math.random() * 20,
                    tsLabel: tsStr
                })
            }
            data[sym] = points
        }

        // Build unified pass/fail list
        var firstSym = selectedElements[0]
        if (data[firstSym]) {
            for (var k = 0; k < data[firstSym].length; k++) {
                var allPass = true
                for (var ei = 0; ei < selectedElements.length; ei++) {
                    var s = selectedElements[ei]
                    if (data[s] && data[s][k] && !data[s][k].passFail) {
                        allPass = false; break
                    }
                }
                pfData.push({x: k, passFail: allPass})
            }
        }

        specLimits = limits
        passFailData = pfData
        timeLabels = labels
        pointCount = numPoints
        trendData = data
        updateDemoStats()
        // Clear any selection
        dragStartIndex = -1
        dragEndIndex = -1
        isDragging = false
        showSelectionSummary = false
        trendChart.requestPaint()
        if (showPassFailBar) passFailCanvas.requestPaint()
    }

    onSelectedElementsChanged: {
        config.selectedElements = selectedElements
        if (root.demoMode && selectedElements.length > 0) generateDemoTrends()
        else if (!root.demoMode && selectedElements.length > 0) fetchTrendsFromBackend()
        else { trendData = {}; passFailData = []; trendChart.requestPaint() }
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onTrendsReady(points) {
            // Store trend points for the currently fetching element
            // Guard: discard stale responses if element is no longer selected
            var elem = trendsTab._fetchingElement
            if (elem !== "" && trendsTab.selectedElements.indexOf(elem) >= 0) {
                var newData = Object.assign({}, trendsTab.trendData)
                var pts = []
                for (var i = 0; i < points.length; i++) {
                    pts.push({
                        x: i,
                        y: points[i].concentration,
                        sd: points[i].stdDev || 0,
                        passFail: true,
                        measurementId: i,
                        methodName: "",
                        gradeName: "",
                        gradeMatch: 0,
                        tsLabel: points[i].timestamp || ""
                    })
                }
                newData[trendsTab._fetchingElement] = pts
                trendsTab.trendData = newData
                trendsTab.pointCount = pts.length
                trendChart.requestPaint()

                // Fetch next element if queued
                trendsTab._fetchNextElement()
            }
        }
        function onStatisticsReady(stats) {
            trendsTab.demoTotal = stats.totalMeasurements
            trendsTab.demoPass = stats.passCount
            trendsTab.demoFail = stats.failCount
        }
    }

    property string _fetchingElement: ""
    property var _elementQueue: []

    // Debounce rapid fetch requests (e.g., rapid element toggling)
    Timer {
        id: fetchDebounceTimer
        interval: 200
        onTriggered: trendsTab._doFetchTrends()
    }

    function fetchTrendsFromBackend() {
        fetchDebounceTimer.restart()
    }

    function _doFetchTrends() {
        if (typeof backend === "undefined" || selectedElements.length === 0) return
        trendData = {}
        _elementQueue = selectedElements.slice()
        _fetchNextElement()
        // Also fetch statistics
        backend.fetchStatistics({})
    }

    function _fetchNextElement() {
        if (_elementQueue.length === 0) {
            _fetchingElement = ""
            return
        }
        _fetchingElement = _elementQueue.shift()
        backend.fetchElementTrends(_fetchingElement, {})
    }

    // Auto-populate demo data on load
    Component.onCompleted: {
        if (root.demoMode) {
            var demo = ["Fe", "Cr", "Ni", "Mo"]
            var colors = Object.assign({}, root.elementColorMap)
            var pal = ["#4fc3f7", "#ff7043", "#66bb6a", "#ab47bc"]
            for (var i = 0; i < demo.length; i++) {
                if (!colors[demo[i]]) colors[demo[i]] = pal[i]
            }
            root.elementColorMap = colors
            selectedElements = demo
        }
    }

    // Demo statistics (computed from actual trend data)
    property int demoTotal: 0
    property int demoPass: 0
    property int demoFail: 0

    function updateDemoStats() {
        var total = passFailData.length
        var pass = 0
        for (var i = 0; i < passFailData.length; i++)
            if (passFailData[i] && passFailData[i].passFail) pass++
        demoTotal = total
        demoPass = pass
        demoFail = total - pass
    }

    PeriodicTableDialog {
        id: ptDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        selectedElements: trendsTab.selectedElements
        elementColors: root.elementColorMap
        onAccepted: {
            trendsTab.selectedElements = ptDialog.selectedElements
            root.elementColorMap = ptDialog.elementColors
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Controls row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                text: "Select Elements..."
                onClicked: ptDialog.open()
                implicitHeight: 40
                flat: true
            }

            Label {
                text: selectedElements.length > 0
                      ? selectedElements.length + " element" + (selectedElements.length !== 1 ? "s" : "")
                      : "No elements selected"
                opacity: 0.6
            }

            Item { Layout.fillWidth: true }

            // Display options
            Button {
                text: showMinMax ? "Hide Limits" : "Show Limits"
                implicitHeight: 36; flat: true
                onClicked: { showMinMax = !showMinMax; trendChart.requestPaint() }
            }
            Button {
                text: showPoints ? "Lines" : "Points"
                implicitHeight: 36; flat: true
                onClicked: { showPoints = !showPoints; trendChart.requestPaint() }
            }
            Button {
                text: showPassFailBar ? "Hide P/F" : "Show P/F"
                implicitHeight: 36; flat: true
                onClicked: {
                    showPassFailBar = !showPassFailBar
                    trendChart.requestPaint()
                    passFailCanvas.requestPaint()
                }
            }

            Button {
                text: "Filters..."
                implicitHeight: 40; flat: true
                onClicked: trendsFilterDialog.open()
            }

            Label { text: "Time range:" }
            ComboBox {
                id: timeRange
                model: ["Last Hour", "Last Shift", "Last Day", "Last Week", "Custom"]
                Layout.preferredWidth: 150
                implicitHeight: 40
                Component.onCompleted: currentIndex = 3  // Default: Last Week
                onActivated: {
                    if (root.demoMode && trendsTab.selectedElements.length > 0)
                        trendsTab.generateDemoTrends()
                    else if (!root.demoMode && trendsTab.selectedElements.length > 0)
                        trendsTab.fetchTrendsFromBackend()
                }
            }
        }

        // Element legend
        Flow {
            Layout.fillWidth: true
            Layout.preferredHeight: selectedElements.length > 0 ? implicitHeight : 0
            spacing: 6
            visible: selectedElements.length > 0

            Repeater {
                model: trendsTab.selectedElements
                Rectangle {
                    width: lgRow.implicitWidth + 16; height: 28; radius: 14
                    color: Material.dialogColor; border.color: Material.dividerColor
                    RowLayout {
                        id: lgRow; anchors.centerIn: parent; spacing: 6
                        Rectangle { width: 14; height: 14; radius: 7; color: trendsTab.getElementColor(modelData) }
                        Label { text: modelData; font.pixelSize: 13; font.bold: true }
                        Label {
                            text: "\u00d7"; font.pixelSize: 16; opacity: rmArea.containsMouse ? 1.0 : 0.4
                            MouseArea {
                                id: rmArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var arr = trendsTab.selectedElements.slice()
                                    arr.splice(arr.indexOf(modelData), 1)
                                    trendsTab.selectedElements = arr
                                }
                            }
                        }
                    }
                }
            }
        }

        // Trend chart (Canvas-rendered)
        Rectangle {
            id: chartContainer
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 200
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 4
            clip: true

            // Chart layout margins
            readonly property int lm: 55   // left margin for Y labels
            readonly property int rm: 12   // right margin
            readonly property int topM: 12  // top margin
            readonly property int botM: 50  // bottom margin for time axis

            Canvas {
                id: trendChart
                anchors.fill: parent
                anchors.margins: 8

                Component.onCompleted: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    var ctx = getContext("2d")
                    var w = width, h = height
                    if (w <= 0 || h <= 0) return
                    ctx.clearRect(0, 0, w, h)

                    var lm = chartContainer.lm
                    var rm = chartContainer.rm
                    var tm = chartContainer.topM
                    var bm = chartContainer.botM
                    var plotW = w - lm - rm
                    var plotH = h - tm - bm
                    if (plotW <= 0 || plotH <= 0) return

                    var nPts = trendsTab.pointCount

                    if (nPts === 0 || Object.keys(trendsTab.trendData).length === 0) {
                        ctx.fillStyle = Material.theme === Material.Dark ? "#666666" : "#999999"
                        ctx.font = "14px sans-serif"
                        ctx.textAlign = "center"
                        ctx.fillText("Select elements to plot trends", w / 2, h / 2)
                        return
                    }

                    // Helper: index to pixel X
                    function ixToX(ix) {
                        if (nPts <= 1) return lm + plotW / 2
                        return lm + (ix / (nPts - 1)) * plotW
                    }
                    // Helper: value to pixel Y
                    function valToY(v) {
                        return tm + plotH - ((v - yMin) / (yMax - yMin)) * plotH
                    }

                    // Find Y range across all series
                    var yMin = Infinity, yMax = -Infinity
                    var elems = trendsTab.selectedElements
                    for (var e = 0; e < elems.length; e++) {
                        var pts = trendsTab.trendData[elems[e]]
                        if (!pts) continue
                        for (var p = 0; p < pts.length; p++) {
                            var lo = pts[p].y - pts[p].sd
                            var hi = pts[p].y + pts[p].sd
                            if (lo < yMin) yMin = lo
                            if (hi > yMax) yMax = hi
                        }
                        if (trendsTab.showMinMax) {
                            var lims = trendsTab.specLimits[elems[e]]
                            if (lims) {
                                if (lims.min < yMin) yMin = lims.min
                                if (lims.max > yMax) yMax = lims.max
                            }
                        }
                    }
                    var yPad = (yMax - yMin) * 0.1
                    yMin -= yPad; yMax += yPad
                    if (yMin === yMax) { yMin -= 1; yMax += 1 }

                    // Clip to plot area
                    ctx.save()
                    ctx.beginPath()
                    ctx.rect(lm, tm, plotW, plotH)
                    ctx.clip()

                    // Grid lines
                    var numGrid = 5
                    ctx.strokeStyle = Material.theme === Material.Dark ? "#333333" : "#dddddd"
                    ctx.lineWidth = 0.5
                    for (var g = 0; g <= numGrid; g++) {
                        var gy = tm + plotH - (g / numGrid) * plotH
                        ctx.beginPath(); ctx.moveTo(lm, gy); ctx.lineTo(lm + plotW, gy); ctx.stroke()
                    }

                    // Min/Max spec limit lines (dashed)
                    if (trendsTab.showMinMax) {
                        for (var mi = 0; mi < elems.length; mi++) {
                            var mSym = elems[mi]
                            var mLim = trendsTab.specLimits[mSym]
                            if (!mLim) continue
                            var mCol = trendsTab.getElementColor(mSym)

                            ctx.strokeStyle = mCol
                            ctx.lineWidth = 1.5
                            ctx.globalAlpha = 0.5
                            // Dashed line via manual segments
                            var dashLen = 6, gapLen = 4
                            var minPy = valToY(mLim.min)
                            var maxPy = valToY(mLim.max)
                            drawDashedLine(ctx, lm, minPy, lm + plotW, minPy, dashLen, gapLen)
                            drawDashedLine(ctx, lm, maxPy, lm + plotW, maxPy, dashLen, gapLen)
                            ctx.globalAlpha = 1.0

                            // Labels
                            ctx.fillStyle = mCol
                            ctx.font = "9px monospace"
                            ctx.textAlign = "left"
                            ctx.fillText(mSym + " min", lm + 4, minPy - 3)
                            ctx.fillText(mSym + " max", lm + 4, maxPy - 3)
                        }
                    }

                    // Plot each element series
                    for (var ei = 0; ei < elems.length; ei++) {
                        var sym = elems[ei]
                        var data = trendsTab.trendData[sym]
                        if (!data || data.length === 0) continue
                        var col = trendsTab.getElementColor(sym)
                        var colObj = Qt.color(col)

                        // Std dev band
                        ctx.fillStyle = Qt.rgba(colObj.r, colObj.g, colObj.b, 0.1)
                        ctx.beginPath()
                        for (var i = 0; i < data.length; i++) {
                            var bx = ixToX(data[i].x)
                            var by = valToY(data[i].y + data[i].sd)
                            if (i === 0) ctx.moveTo(bx, by); else ctx.lineTo(bx, by)
                        }
                        for (var i2 = data.length - 1; i2 >= 0; i2--) {
                            ctx.lineTo(ixToX(data[i2].x), valToY(data[i2].y - data[i2].sd))
                        }
                        ctx.closePath(); ctx.fill()

                        if (trendsTab.showPoints) {
                            // Points mode
                            ctx.fillStyle = col
                            for (var jp = 0; jp < data.length; jp++) {
                                var px = ixToX(data[jp].x)
                                var py = valToY(data[jp].y)
                                ctx.fillRect(px - 2, py - 2, 4, 4)
                            }
                        } else {
                            // Line mode
                            ctx.strokeStyle = col
                            ctx.lineWidth = 2
                            ctx.beginPath()
                            for (var j = 0; j < data.length; j++) {
                                var lx = ixToX(data[j].x)
                                var ly = valToY(data[j].y)
                                if (j === 0) ctx.moveTo(lx, ly); else ctx.lineTo(lx, ly)
                            }
                            ctx.stroke()
                        }
                    }

                    // Drag selection highlight
                    var selS = trendsTab.selectionStart
                    var selE = trendsTab.selectionEnd
                    if (selS >= 0 && selE >= 0 && selS !== selE
                        && (trendsTab.isDragging || trendsTab.showSelectionSummary)) {
                        var sx1 = ixToX(selS)
                        var sx2 = ixToX(selE)
                        ctx.fillStyle = Qt.rgba(0.81, 0.58, 0.85, 0.15)
                        ctx.fillRect(sx1, tm, sx2 - sx1, plotH)
                        ctx.strokeStyle = "#CE93D8"
                        ctx.lineWidth = 1.5
                        ctx.beginPath(); ctx.moveTo(sx1, tm); ctx.lineTo(sx1, tm + plotH); ctx.stroke()
                        ctx.beginPath(); ctx.moveTo(sx2, tm); ctx.lineTo(sx2, tm + plotH); ctx.stroke()
                    }

                    // Hover crosshair
                    var hIdx = trendsTab.hoveredIndex
                    if (hIdx >= 0 && hIdx < nPts) {
                        var hx = ixToX(hIdx)
                        ctx.strokeStyle = Material.theme === Material.Dark ? "#555555" : "#aaaaaa"
                        ctx.lineWidth = 1
                        drawDashedLine(ctx, hx, tm, hx, tm + plotH, 3, 3)
                    }

                    ctx.restore() // remove clip

                    // Y-axis labels
                    ctx.fillStyle = Material.theme === Material.Dark ? "#888888" : "#666666"
                    ctx.font = "10px monospace"
                    ctx.textAlign = "right"
                    for (var gl = 0; gl <= numGrid; gl++) {
                        var glVal = yMin + (yMax - yMin) * gl / numGrid
                        var gly = tm + plotH - (gl / numGrid) * plotH
                        ctx.fillText(glVal.toFixed(1), lm - 4, gly + 3)
                    }

                    // Time axis
                    ctx.strokeStyle = Material.theme === Material.Dark ? "#555555" : "#bbbbbb"
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(lm, tm + plotH)
                    ctx.lineTo(lm + plotW, tm + plotH)
                    ctx.stroke()

                    var tl = trendsTab.timeLabels
                    ctx.fillStyle = Material.theme === Material.Dark ? "#888888" : "#666666"
                    ctx.textAlign = "center"
                    for (var ti = 0; ti < tl.length; ti++) {
                        var tx = ixToX(tl[ti].x)
                        var tickH = tl[ti].major ? 8 : 4
                        ctx.beginPath()
                        ctx.moveTo(tx, tm + plotH)
                        ctx.lineTo(tx, tm + plotH + tickH)
                        ctx.stroke()

                        if (tl[ti].major) {
                            ctx.font = "10px monospace"
                            ctx.fillText(tl[ti].label, tx, tm + plotH + 20)
                        } else {
                            ctx.font = "9px monospace"
                            ctx.fillText(tl[ti].label, tx, tm + plotH + 16)
                        }
                    }
                }

                function drawDashedLine(ctx, x1, y1, x2, y2, dashLen, gapLen) {
                    var dx = x2 - x1, dy = y2 - y1
                    var dist = Math.sqrt(dx * dx + dy * dy)
                    if (dist <= 0) return
                    var ux = dx / dist, uy = dy / dist
                    var drawn = 0
                    ctx.beginPath()
                    while (drawn < dist) {
                        var segEnd = Math.min(drawn + dashLen, dist)
                        ctx.moveTo(x1 + ux * drawn, y1 + uy * drawn)
                        ctx.lineTo(x1 + ux * segEnd, y1 + uy * segEnd)
                        drawn = segEnd + gapLen
                    }
                    ctx.stroke()
                }

                // Mouse tracking for tooltip + drag selection
                MouseArea {
                    id: chartMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton

                    function mouseToIndex(mouseX) {
                        if (trendsTab.pointCount <= 0) return -1
                        var lm = chartContainer.lm
                        var plotW = trendChart.width - lm - chartContainer.rm
                        if (plotW <= 0) return -1
                        var frac = (mouseX - lm) / plotW
                        var idx = Math.round(frac * (trendsTab.pointCount - 1))
                        if (idx < 0 || idx >= trendsTab.pointCount) return -1
                        return idx
                    }

                    // Throttle repaint during hover to max ~60fps
                    Timer {
                        id: hoverRepaintTimer
                        interval: 16
                        onTriggered: trendChart.requestPaint()
                    }

                    onPositionChanged: function(mouse) {
                        var idx = mouseToIndex(mouse.x)

                        // Update drag selection if dragging
                        if (trendsTab.isDragging && idx >= 0) {
                            trendsTab.dragEndIndex = idx
                            hoverRepaintTimer.restart()
                        }

                        if (idx < 0) {
                            if (trendsTab.hoveredIndex !== -1) {
                                trendsTab.hoveredIndex = -1
                                hoverRepaintTimer.restart()
                            }
                            return
                        }
                        if (trendsTab.hoveredIndex !== idx) {
                            trendsTab.hoveredIndex = idx
                            hoverRepaintTimer.restart()
                        }
                    }

                    onExited: {
                        if (trendsTab.hoveredIndex !== -1) {
                            trendsTab.hoveredIndex = -1
                            trendChart.requestPaint()
                        }
                    }

                    onPressed: function(mouse) {
                        var idx = mouseToIndex(mouse.x)
                        if (idx >= 0) {
                            trendsTab.dragStartIndex = idx
                            trendsTab.dragEndIndex = idx
                            trendsTab.isDragging = true
                            trendsTab.showSelectionSummary = false
                        }
                    }

                    onReleased: function(mouse) {
                        if (trendsTab.isDragging) {
                            trendsTab.isDragging = false
                            // If dragged more than 3 points, show selection summary
                            if (Math.abs(trendsTab.dragEndIndex - trendsTab.dragStartIndex) >= 3) {
                                trendsTab.showSelectionSummary = true
                            } else {
                                // Too small a drag: clear selection
                                trendsTab.dragStartIndex = -1
                                trendsTab.dragEndIndex = -1
                                trendsTab.showSelectionSummary = false
                                trendChart.requestPaint()
                            }
                        }
                    }

                    onDoubleClicked: function(mouse) {
                        // Double-click opens detail
                        if (trendsTab.hoveredIndex < 0) return
                        trendsTab.isDragging = false
                        trendsTab.showSelectionSummary = false
                        openDetailPopup(trendsTab.hoveredIndex)
                    }

                    onPressAndHold: function(mouse) {
                        // Long-press opens detail
                        if (trendsTab.hoveredIndex < 0) return
                        trendsTab.isDragging = false
                        trendsTab.showSelectionSummary = false
                        openDetailPopup(trendsTab.hoveredIndex)
                    }
                }
            }

            // Tooltip info bar (simple text at bottom of chart, inside the chart margins)
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 8
                height: visible ? 24 : 0
                visible: trendsTab.hoveredIndex >= 0
                color: Qt.rgba(0, 0, 0, 0.6)
                radius: 3

                Label {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: "#ffffff"
                    text: trendsTab.buildTooltipText()
                }
            }

            // Repaint when theme changes
            Connections {
                target: root
                function onDarkModeChanged() { trendChart.requestPaint(); passFailCanvas.requestPaint() }
            }
        }

        // Pass/Fail bar chart (optional)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: showPassFailBar ? 36 : 0
            visible: showPassFailBar
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 4
            clip: true

            Canvas {
                id: passFailCanvas
                anchors.fill: parent
                anchors.margins: 4

                Component.onCompleted: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    var ctx = getContext("2d")
                    var w = width, h = height
                    if (w <= 0 || h <= 0) return
                    ctx.clearRect(0, 0, w, h)

                    var pfData = trendsTab.passFailData
                    if (!pfData || pfData.length === 0) return

                    var nPts = trendsTab.pointCount
                    if (nPts <= 1) return

                    // Match chart alignment
                    var lm = chartContainer.lm - 4
                    var rm = chartContainer.rm
                    var plotW = w - lm - rm
                    if (plotW <= 0) return

                    var barW = Math.max(1, Math.floor(plotW / pfData.length) - 1)

                    for (var i = 0; i < pfData.length; i++) {
                        var bx = lm + (pfData[i].x / (nPts - 1)) * plotW - barW / 2
                        ctx.fillStyle = pfData[i].passFail ? "#4CAF50" : "#f44336"
                        ctx.fillRect(bx, 2, barW, h - 4)
                    }

                    // Label
                    ctx.fillStyle = Material.theme === Material.Dark ? "#888888" : "#666666"
                    ctx.font = "9px monospace"
                    ctx.textAlign = "left"
                    ctx.fillText("P/F", 4, h / 2 + 3)
                }
            }
        }

        // Statistics panel
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 100
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 4

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 24

                ColumnLayout {
                    Label { text: "Total"; font.bold: true }
                    Label { text: demoTotal > 0 ? String(demoTotal) : "--"; font.pixelSize: 24 }
                }
                ColumnLayout {
                    Label { text: "Pass Rate"; font.bold: true }
                    Label {
                        text: demoTotal > 0 ? (100 * demoPass / demoTotal).toFixed(1) + "%" : "--%"
                        font.pixelSize: 24; color: "#4CAF50"
                    }
                }
                ColumnLayout {
                    Label { text: "Pass"; font.bold: true }
                    Label { text: demoTotal > 0 ? String(demoPass) : "--"; font.pixelSize: 24; color: "#4CAF50" }
                }
                ColumnLayout {
                    Label { text: "Fail"; font.bold: true }
                    Label { text: demoTotal > 0 ? String(demoFail) : "--"; font.pixelSize: 24; color: "#f44336" }
                }
            }
        }

        // Selection summary overlay (shown after drag selection)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? Math.max(80, selSummaryContent.implicitHeight + 24) : 0
            visible: trendsTab.showSelectionSummary && trendsTab.selectionStart >= 0
            color: Material.dialogColor
            border.color: "#CE93D8"
            border.width: 2
            radius: 4

            RowLayout {
                id: selSummaryContent
                anchors.fill: parent
                anchors.margins: 12
                spacing: 16

                // Stats text
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        spacing: 12
                        Label {
                            text: "Selection Summary"
                            font.pixelSize: 14
                            font.bold: true
                            color: "#CE93D8"
                        }
                        Label {
                            text: {
                                var stats = trendsTab.computeSelectionStats()
                                return stats.count + " measurements"
                            }
                            font.pixelSize: 12
                            opacity: 0.6
                        }
                        Item { Layout.fillWidth: true }
                        Button {
                            text: "\u2715"
                            flat: true
                            implicitWidth: 32; implicitHeight: 32; font.pixelSize: 14
                            onClicked: {
                                trendsTab.showSelectionSummary = false
                                trendsTab.dragStartIndex = -1
                                trendsTab.dragEndIndex = -1
                                trendChart.requestPaint()
                            }
                        }
                    }

                    // Per-element stats
                    Flow {
                        Layout.fillWidth: true
                        spacing: 16

                        Repeater {
                            model: trendsTab.selectedElements
                            ColumnLayout {
                                spacing: 2
                                Label {
                                    text: modelData
                                    font.pixelSize: 13
                                    font.bold: true
                                    color: trendsTab.getElementColor(modelData)
                                }
                                Label {
                                    text: {
                                        var stats = trendsTab.computeSelectionStats()
                                        var es = stats.elements[modelData]
                                        if (!es) return "--"
                                        return "Avg: " + es.avg.toFixed(2)
                                            + "  Min: " + es.min.toFixed(2)
                                            + "  Max: " + es.max.toFixed(2)
                                    }
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }

                // Pass/Fail bar chart
                Rectangle {
                    Layout.preferredWidth: 120
                    Layout.preferredHeight: 60
                    color: "transparent"

                    Canvas {
                        id: selPfCanvas
                        anchors.fill: parent

                        property var stats: trendsTab.showSelectionSummary ? trendsTab.computeSelectionStats() : null

                        onStatsChanged: requestPaint()
                        Component.onCompleted: requestPaint()

                        onPaint: {
                            var ctx = getContext("2d")
                            var w = width, h = height
                            if (w <= 0 || h <= 0) return
                            ctx.clearRect(0, 0, w, h)

                            if (!stats || stats.count === 0) return

                            var passRate = stats.passCount / stats.count
                            var failRate = 1 - passRate
                            var barH = h - 18
                            var barW = 40

                            // Pass bar
                            var passH = barH * passRate
                            ctx.fillStyle = "#4CAF50"
                            ctx.fillRect(15, h - 14 - passH, barW, passH)

                            // Fail bar
                            var failH = barH * failRate
                            ctx.fillStyle = "#f44336"
                            ctx.fillRect(65, h - 14 - failH, barW, failH)

                            // Labels
                            ctx.fillStyle = "#aaaaaa"
                            ctx.font = "10px sans-serif"
                            ctx.textAlign = "center"
                            ctx.fillText("Pass", 35, h - 2)
                            ctx.fillText("Fail", 85, h - 2)

                            // Percentage labels on bars
                            ctx.fillStyle = "#ffffff"
                            ctx.font = "bold 11px sans-serif"
                            if (passH > 14) ctx.fillText(Math.round(passRate * 100) + "%", 35, h - 14 - passH + 12)
                            if (failH > 14) ctx.fillText(Math.round(failRate * 100) + "%", 85, h - 14 - failH + 12)
                        }
                    }
                }
            }
        }

        // Test toggle for pass/fail
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Item { Layout.fillWidth: true }
            Label { text: "FAIL"; font.pixelSize: 12; opacity: 0.6 }
            Switch { checked: root.testPassFail; onCheckedChanged: root.testPassFail = checked }
            Label { text: "PASS"; font.pixelSize: 12; opacity: 0.6 }
        }
    }

    // Build tooltip text from hovered index
    function buildTooltipText() {
        var idx = hoveredIndex
        if (idx < 0) return ""
        var elems = selectedElements
        if (elems.length === 0) return ""
        var firstData = trendData[elems[0]]
        if (!firstData || idx >= firstData.length) return ""
        var pt = firstData[idx]

        var parts = [pt.tsLabel, pt.methodName, pt.gradeName]
        for (var i = 0; i < elems.length; i++) {
            var ed = trendData[elems[i]]
            if (ed && idx < ed.length) {
                parts.push(elems[i] + ": " + ed[idx].y.toFixed(2) + "\u00b1" + ed[idx].sd.toFixed(2))
            }
        }
        parts.push("(double-click for details, drag to select)")
        return parts.join("   ")
    }

    // Compute statistics for the selected range
    function computeSelectionStats() {
        var s = selectionStart
        var e = selectionEnd
        if (s < 0 || e < 0 || s >= e) return { count: 0, passCount: 0, elements: {} }

        var elems = selectedElements
        var count = e - s + 1
        var passCount = 0
        var elemStats = {}

        // Count pass/fail
        for (var k = s; k <= e; k++) {
            if (passFailData[k] && passFailData[k].passFail) passCount++
        }

        // Per-element stats
        for (var i = 0; i < elems.length; i++) {
            var sym = elems[i]
            var pts = trendData[sym]
            if (!pts) continue
            var sum = 0, min = Infinity, max = -Infinity, n = 0
            for (var j = s; j <= e && j < pts.length; j++) {
                var v = pts[j].y
                sum += v
                if (v < min) min = v
                if (v > max) max = v
                n++
            }
            elemStats[sym] = {
                avg: n > 0 ? sum / n : 0,
                min: n > 0 ? min : 0,
                max: n > 0 ? max : 0,
                count: n
            }
        }

        return { count: count, passCount: passCount, elements: elemStats }
    }

    // Open detail popup for a measurement
    function openDetailPopup(idx) {
        var elems = selectedElements
        if (elems.length === 0) return
        var firstData = trendData[elems[0]]
        if (!firstData || idx >= firstData.length) return
        var pt = firstData[idx]

        if (root.demoMode) {
            var elements = []
            for (var i = 0; i < elems.length; i++) {
                var ed = trendData[elems[i]]
                if (ed && idx < ed.length) {
                    var lim = specLimits[elems[i]]
                    elements.push({
                        symbol: elems[i],
                        concentration: ed[idx].y,
                        stdDev: ed[idx].sd,
                        unit: "wt%",
                        specMin: lim ? lim.min : undefined,
                        specMax: lim ? lim.max : undefined
                    })
                }
            }
            trendResultsPopup.result = {
                measurementId: pt.measurementId,
                timestamp: pt.tsLabel,
                methodName: pt.methodName,
                gradeName: pt.gradeName,
                gradeMatch: pt.gradeMatch,
                passFail: pt.passFail,
                triggerSource: "PLC",
                metadata: {
                    "Sample Name": "Trend-" + pt.measurementId,
                    "Sample Number": "SN-" + String(1000 + pt.measurementId).substring(1)
                },
                elements: elements,
                spectra: []
            }
            trendResultsPopup.capturedImages = null
            trendResultsPopup.open()
        } else {
            backend.fetchMeasurement(pt.measurementId)
        }
    }

    FilterDialog {
        id: trendsFilterDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    ResultsPopupDialog {
        id: trendResultsPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
    }
}
