import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material

// SpectrumChart.qml -- Full-featured spectrum visualization control.
// Modeled after the D2D SpectrumRenderer in deep-source SpectraDisplayLib.
// Renders: background, grid, spectrum fill+line, element markers, axes, cursor readout.
// Supports: pan (drag), zoom (wheel), zoom rectangle (shift+drag), log Y toggle.

Item {
    id: chart
    clip: true

    // --- Data ---
    // Array of spectrum objects: { counts: [], dispersion: 0.02, zeroOffset: 0, color: "#4fc3f7", name: "" }
    property var spectra: []
    // Element markers: array of { symbol, energy, line, color }
    property var elementMarkers: []

    // --- View state ---
    property real viewMinE: 0.0       // Energy range (keV)
    property real viewMaxE: 40.0
    property real viewMinC: 0.0       // Counts range
    property real viewMaxC: 10000.0
    property bool logScale: false
    property bool showGrid: true
    property bool showCursorReadout: true

    // --- Layout ---
    readonly property real marginLeft: 60
    readonly property real marginBottom: 40
    readonly property real marginTop: 10
    readonly property real marginRight: 10
    readonly property real plotX: marginLeft
    readonly property real plotY: marginTop
    readonly property real plotW: width - marginLeft - marginRight
    readonly property real plotH: height - marginTop - marginBottom

    // --- Cursor ---
    property real cursorEnergy: -1
    property real cursorCounts: -1
    property bool cursorActive: false

    // --- Zoom rectangle ---
    property bool zoomDragging: false
    property real zoomStartX: 0
    property real zoomStartY: 0
    property real zoomEndX: 0
    property real zoomEndY: 0

    // --- Theme ---
    property bool darkMode: true
    readonly property color bgColor: darkMode ? "#1e1e1e" : "#ffffff"
    readonly property color plotBgColor: darkMode ? "#141414" : "#fafafa"
    readonly property color axisColor: darkMode ? "#aaaaaa" : "#333333"
    readonly property color gridMajorColor: darkMode ? "#333333" : "#cccccc"
    readonly property color gridMinorColor: darkMode ? "#222222" : "#e8e8e8"
    readonly property color cursorLineColor: darkMode ? "#666666" : "#999999"

    signal energySelected(real energy)

    // --- Fit view to data ---
    function fitToData() {
        if (spectra.length === 0) return
        var minE = Infinity, maxE = 0, maxC = 100
        for (var s = 0; s < spectra.length; s++) {
            var sp = spectra[s]
            if (!sp.counts || sp.counts.length === 0) continue
            var disp = sp.dispersion || 0.02
            var zero = sp.zeroOffset || 0
            var eMax = zero + sp.counts.length * disp
            if (zero < minE) minE = zero
            if (eMax > maxE) maxE = eMax
            for (var i = 0; i < sp.counts.length; i++) {
                if (sp.counts[i] > maxC) maxC = sp.counts[i]
            }
        }
        viewMinE = Math.max(0, minE)
        viewMaxE = maxE > 0 ? maxE : 40
        viewMinC = 0
        viewMaxC = maxC * 1.1
        canvas.requestPaint()
    }

    function resetView() {
        viewMinE = 0; viewMaxE = 40; viewMinC = 0; viewMaxC = 10000
        canvas.requestPaint()
    }

    // --- Coordinate transforms ---
    function energyToX(e) { return plotX + (e - viewMinE) / (viewMaxE - viewMinE) * plotW }
    function countsToY(c) {
        if (logScale) {
            var logMin = Math.log10(Math.max(1, viewMinC))
            var logMax = Math.log10(Math.max(10, viewMaxC))
            var logC = Math.log10(Math.max(1, c))
            return plotY + plotH - (logC - logMin) / (logMax - logMin) * plotH
        }
        return plotY + plotH - (c - viewMinC) / (viewMaxC - viewMinC) * plotH
    }
    function xToEnergy(x) { return viewMinE + (x - plotX) / plotW * (viewMaxE - viewMinE) }
    function yToCounts(y) {
        if (logScale) {
            var logMin = Math.log10(Math.max(1, viewMinC))
            var logMax = Math.log10(Math.max(10, viewMaxC))
            var logC = logMin + (plotY + plotH - y) / plotH * (logMax - logMin)
            return Math.pow(10, logC)
        }
        return viewMinC + (plotY + plotH - y) / plotH * (viewMaxC - viewMinC)
    }

    // --- Format helpers ---
    function formatEnergy(keV) {
        if (keV < 0.1) return (keV * 1000).toFixed(0) + " eV"
        return keV.toFixed(2) + " keV"
    }
    function formatCounts(c) {
        if (c >= 1e6) return (c / 1e6).toFixed(1) + "M"
        if (c >= 1e3) return (c / 1e3).toFixed(1) + "k"
        return Math.round(c).toString()
    }

    // --- Nice tick calculation ---
    function niceStep(range, maxTicks) {
        var rough = range / maxTicks
        var mag = Math.pow(10, Math.floor(Math.log10(rough)))
        var norm = rough / mag
        var nice = norm < 1.5 ? 1 : norm < 3 ? 2 : norm < 7 ? 5 : 10
        return nice * mag
    }

    // --- Canvas ---
    Canvas {
        id: canvas
        anchors.fill: parent

        Component.onCompleted: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            var ctx = getContext("2d")
            var w = width, h = height
            if (w <= 0 || h <= 0) return
            ctx.clearRect(0, 0, w, h)

            // 1. Background
            ctx.fillStyle = chart.bgColor
            ctx.fillRect(0, 0, w, h)
            ctx.fillStyle = chart.plotBgColor
            ctx.fillRect(chart.plotX, chart.plotY, chart.plotW, chart.plotH)

            // 2. Grid
            if (chart.showGrid) {
                drawGrid(ctx)
            }

            // 3. Clip to plot area for spectra and markers
            ctx.save()
            ctx.beginPath()
            ctx.rect(chart.plotX, chart.plotY, chart.plotW, chart.plotH)
            ctx.clip()

            // 4. Spectra (fill + line)
            drawSpectra(ctx)

            // 5. Element markers
            drawElementMarkers(ctx)

            // 6. Cursor crosshair
            if (chart.cursorActive && chart.showCursorReadout) {
                drawCursor(ctx)
            }

            // 7. Zoom rectangle
            if (chart.zoomDragging) {
                drawZoomRect(ctx)
            }

            ctx.restore()

            // 8. Axes (drawn outside clip)
            drawAxes(ctx)

            // 9. Plot border
            ctx.strokeStyle = chart.darkMode ? "#555555" : "#aaaaaa"
            ctx.lineWidth = 1
            ctx.strokeRect(chart.plotX, chart.plotY, chart.plotW, chart.plotH)
        }

        function drawGrid(ctx) {
            var eRange = chart.viewMaxE - chart.viewMinE
            var eStep = chart.niceStep(eRange, 10)
            var eMinorStep = eStep / 5

            // Minor grid
            ctx.strokeStyle = chart.gridMinorColor
            ctx.lineWidth = 0.5
            var e = Math.ceil(chart.viewMinE / eMinorStep) * eMinorStep
            while (e <= chart.viewMaxE) {
                var x = chart.energyToX(e)
                if (x >= chart.plotX && x <= chart.plotX + chart.plotW) {
                    ctx.beginPath(); ctx.moveTo(x, chart.plotY); ctx.lineTo(x, chart.plotY + chart.plotH); ctx.stroke()
                }
                e += eMinorStep
            }

            // Major grid
            ctx.strokeStyle = chart.gridMajorColor
            ctx.lineWidth = 0.5
            e = Math.ceil(chart.viewMinE / eStep) * eStep
            while (e <= chart.viewMaxE) {
                var xm = chart.energyToX(e)
                if (xm >= chart.plotX && xm <= chart.plotX + chart.plotW) {
                    ctx.beginPath(); ctx.moveTo(xm, chart.plotY); ctx.lineTo(xm, chart.plotY + chart.plotH); ctx.stroke()
                }
                e += eStep
            }

            // Y grid
            if (chart.logScale) {
                var logMin = Math.floor(Math.log10(Math.max(1, chart.viewMinC)))
                var logMax = Math.ceil(Math.log10(Math.max(10, chart.viewMaxC)))
                ctx.strokeStyle = chart.gridMajorColor
                for (var p = logMin; p <= logMax; p++) {
                    var yy = chart.countsToY(Math.pow(10, p))
                    if (yy >= chart.plotY && yy <= chart.plotY + chart.plotH) {
                        ctx.beginPath(); ctx.moveTo(chart.plotX, yy); ctx.lineTo(chart.plotX + chart.plotW, yy); ctx.stroke()
                    }
                }
            } else {
                var cRange = chart.viewMaxC - chart.viewMinC
                var cStep = chart.niceStep(cRange, 8)
                ctx.strokeStyle = chart.gridMajorColor
                var c = Math.ceil(chart.viewMinC / cStep) * cStep
                while (c <= chart.viewMaxC) {
                    var yc = chart.countsToY(c)
                    if (yc >= chart.plotY && yc <= chart.plotY + chart.plotH) {
                        ctx.beginPath(); ctx.moveTo(chart.plotX, yc); ctx.lineTo(chart.plotX + chart.plotW, yc); ctx.stroke()
                    }
                    c += cStep
                }
            }
        }

        function drawSpectra(ctx) {
            for (var s = 0; s < chart.spectra.length; s++) {
                var sp = chart.spectra[s]
                if (!sp.counts || sp.counts.length === 0) continue
                var disp = sp.dispersion || 0.02
                var zero = sp.zeroOffset || 0
                var col = sp.color || "#4fc3f7"
                var qc = Qt.color(col)

                // Decimation: compute min/max per pixel column
                var pxW = Math.max(1, Math.floor(chart.plotW))
                var points = []
                for (var px = 0; px < pxW; px++) {
                    var eStart = chart.xToEnergy(chart.plotX + px)
                    var eEnd = chart.xToEnergy(chart.plotX + px + 1)
                    var chStart = Math.max(0, Math.floor((eStart - zero) / disp))
                    var chEnd = Math.min(sp.counts.length - 1, Math.ceil((eEnd - zero) / disp))
                    if (chStart > chEnd || chStart >= sp.counts.length) {
                        points.push({ min: 0, max: 0 })
                        continue
                    }
                    var mn = sp.counts[chStart], mx = sp.counts[chStart]
                    for (var ch = chStart; ch <= chEnd; ch++) {
                        if (sp.counts[ch] < mn) mn = sp.counts[ch]
                        if (sp.counts[ch] > mx) mx = sp.counts[ch]
                    }
                    points.push({ min: mn, max: mx })
                }

                // Fill (using max values)
                ctx.fillStyle = Qt.rgba(qc.r, qc.g, qc.b, 0.12)
                ctx.beginPath()
                var baseY = chart.countsToY(Math.max(0, chart.viewMinC))
                ctx.moveTo(chart.plotX, baseY)
                for (var i = 0; i < points.length; i++) {
                    ctx.lineTo(chart.plotX + i, chart.countsToY(points[i].max))
                }
                ctx.lineTo(chart.plotX + points.length - 1, baseY)
                ctx.closePath()
                ctx.fill()

                // Line (using max values for the outline)
                ctx.strokeStyle = col
                ctx.lineWidth = 1.5
                ctx.beginPath()
                for (var j = 0; j < points.length; j++) {
                    var ly = chart.countsToY(points[j].max)
                    if (j === 0) ctx.moveTo(chart.plotX + j, ly)
                    else ctx.lineTo(chart.plotX + j, ly)
                }
                ctx.stroke()
            }
        }

        function drawElementMarkers(ctx) {
            // Pass 1: Draw all vertical lines
            // Pass 2: Compute label positions with anti-overlap
            // Pass 3: Draw label badges

            var labelHeight = 14
            var labelPad = 4
            var labelSpacing = 2
            ctx.font = "bold 9px sans-serif"

            // Build visible marker info with pixel positions
            var visible = []
            for (var m = 0; m < chart.elementMarkers.length; m++) {
                var marker = chart.elementMarkers[m]
                var eV = marker.energy
                if (eV <= chart.viewMinE || eV >= chart.viewMaxE) continue
                var mx = chart.energyToX(eV)
                var mc = Qt.color(marker.color || "#ffffff")
                var labelText = marker.symbol + " " + marker.line
                var tw = ctx.measureText(labelText).width

                visible.push({
                    x: mx,
                    color: mc,
                    text: labelText,
                    textWidth: tw,
                    isKa: marker.line === "Ka",
                    labelX: mx - tw / 2 - labelPad,
                    labelW: tw + labelPad * 2,
                    labelY: 0  // will be computed
                })
            }

            // Sort by x position for overlap detection
            visible.sort(function(a, b) { return a.x - b.x })

            // Pass 1: Draw vertical lines
            for (var i = 0; i < visible.length; i++) {
                var v = visible[i]
                ctx.strokeStyle = Qt.rgba(v.color.r, v.color.g, v.color.b, 0.7)
                ctx.lineWidth = v.isKa ? 2 : 1
                ctx.setLineDash(v.isKa ? [] : [4, 3])
                ctx.beginPath()
                ctx.moveTo(v.x, chart.plotY)
                ctx.lineTo(v.x, chart.plotY + chart.plotH)
                ctx.stroke()
                ctx.setLineDash([])
            }

            // Pass 2: Compute label Y positions to avoid overlap
            // Strategy: place each label as high as possible, push down if it overlaps a previous one
            var placedLabels = []  // array of { left, right, top, bottom }
            for (var j = 0; j < visible.length; j++) {
                var vj = visible[j]
                var candidateY = chart.plotY + 6  // start near top
                var left = vj.labelX
                var right = vj.labelX + vj.labelW

                // Check against all placed labels, push down if overlapping
                var maxAttempts = 20
                for (var attempt = 0; attempt < maxAttempts; attempt++) {
                    var overlaps = false
                    for (var k = 0; k < placedLabels.length; k++) {
                        var pk = placedLabels[k]
                        // Check horizontal and vertical overlap
                        if (right > pk.left && left < pk.right
                            && candidateY + labelHeight + labelSpacing > pk.top
                            && candidateY < pk.bottom + labelSpacing) {
                            // Push below this label
                            candidateY = pk.bottom + labelSpacing
                            overlaps = true
                        }
                    }
                    if (!overlaps) break
                }

                // Clamp to plot area
                if (candidateY + labelHeight > chart.plotY + chart.plotH - 20)
                    candidateY = chart.plotY + chart.plotH - 20

                vj.labelY = candidateY
                placedLabels.push({
                    left: left,
                    right: right,
                    top: candidateY,
                    bottom: candidateY + labelHeight
                })
            }

            // Pass 3: Draw label badges with leader lines
            for (var p = 0; p < visible.length; p++) {
                var vp = visible[p]

                // Leader line from marker line to label (if label is pushed down)
                if (vp.labelY > chart.plotY + 20) {
                    ctx.strokeStyle = Qt.rgba(vp.color.r, vp.color.g, vp.color.b, 0.3)
                    ctx.lineWidth = 1
                    ctx.setLineDash([2, 2])
                    ctx.beginPath()
                    ctx.moveTo(vp.x, chart.plotY + 4)
                    ctx.lineTo(vp.x, vp.labelY)
                    ctx.stroke()
                    ctx.setLineDash([])
                }

                // Rounded rect badge
                var rx = vp.labelX
                var ry = vp.labelY
                var rw = vp.labelW
                var rh = labelHeight
                var alpha = vp.isKa ? 0.85 : 0.6

                ctx.fillStyle = Qt.rgba(vp.color.r, vp.color.g, vp.color.b, alpha)
                ctx.beginPath()
                ctx.moveTo(rx + 3, ry)
                ctx.lineTo(rx + rw - 3, ry)
                ctx.quadraticCurveTo(rx + rw, ry, rx + rw, ry + 3)
                ctx.lineTo(rx + rw, ry + rh - 3)
                ctx.quadraticCurveTo(rx + rw, ry + rh, rx + rw - 3, ry + rh)
                ctx.lineTo(rx + 3, ry + rh)
                ctx.quadraticCurveTo(rx, ry + rh, rx, ry + rh - 3)
                ctx.lineTo(rx, ry + 3)
                ctx.quadraticCurveTo(rx, ry, rx + 3, ry)
                ctx.closePath()
                ctx.fill()

                // Label text
                ctx.fillStyle = "#ffffff"
                ctx.textAlign = "center"
                ctx.fillText(vp.text, vp.x, ry + 10)
            }
        }

        function drawCursor(ctx) {
            var cx = chart.energyToX(chart.cursorEnergy)
            var cy = chart.countsToY(chart.cursorCounts)

            ctx.strokeStyle = chart.cursorLineColor
            ctx.lineWidth = 0.5
            ctx.setLineDash([4, 4])
            // Vertical
            ctx.beginPath(); ctx.moveTo(cx, chart.plotY); ctx.lineTo(cx, chart.plotY + chart.plotH); ctx.stroke()
            // Horizontal
            ctx.beginPath(); ctx.moveTo(chart.plotX, cy); ctx.lineTo(chart.plotX + chart.plotW, cy); ctx.stroke()
            ctx.setLineDash([])

            // Crosshair dot
            ctx.fillStyle = "#ffffff"
            ctx.beginPath()
            ctx.arc(cx, cy, 3, 0, 2 * Math.PI)
            ctx.fill()
        }

        function drawZoomRect(ctx) {
            var x1 = Math.min(chart.zoomStartX, chart.zoomEndX)
            var y1 = Math.min(chart.zoomStartY, chart.zoomEndY)
            var w = Math.abs(chart.zoomEndX - chart.zoomStartX)
            var h = Math.abs(chart.zoomEndY - chart.zoomStartY)

            ctx.fillStyle = Qt.rgba(0.3, 0.5, 1.0, 0.15)
            ctx.fillRect(x1, y1, w, h)
            ctx.strokeStyle = "#4fc3f7"
            ctx.lineWidth = 1
            ctx.strokeRect(x1, y1, w, h)
        }

        function drawAxes(ctx) {
            ctx.font = "10px monospace"
            ctx.fillStyle = chart.axisColor

            // X-axis (energy)
            var eRange = chart.viewMaxE - chart.viewMinE
            var eStep = chart.niceStep(eRange, 10)
            ctx.textAlign = "center"
            var e = Math.ceil(chart.viewMinE / eStep) * eStep
            while (e <= chart.viewMaxE) {
                var x = chart.energyToX(e)
                if (x >= chart.plotX && x <= chart.plotX + chart.plotW) {
                    // Tick
                    ctx.strokeStyle = chart.axisColor
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(x, chart.plotY + chart.plotH)
                    ctx.lineTo(x, chart.plotY + chart.plotH + 5)
                    ctx.stroke()
                    // Label
                    ctx.fillText(e.toFixed(eStep < 1 ? 1 : 0), x, chart.plotY + chart.plotH + 18)
                }
                e += eStep
            }

            // X-axis title
            ctx.font = "11px sans-serif"
            ctx.fillText("Energy (keV)", chart.plotX + chart.plotW / 2, chart.height - 4)

            // Y-axis (counts)
            ctx.textAlign = "right"
            ctx.font = "10px monospace"

            if (chart.logScale) {
                var logMin = Math.floor(Math.log10(Math.max(1, chart.viewMinC)))
                var logMax = Math.ceil(Math.log10(Math.max(10, chart.viewMaxC)))
                for (var p = logMin; p <= logMax; p++) {
                    var val = Math.pow(10, p)
                    var y = chart.countsToY(val)
                    if (y >= chart.plotY && y <= chart.plotY + chart.plotH) {
                        ctx.strokeStyle = chart.axisColor
                        ctx.lineWidth = 1
                        ctx.beginPath()
                        ctx.moveTo(chart.plotX - 5, y)
                        ctx.lineTo(chart.plotX, y)
                        ctx.stroke()
                        ctx.fillText(chart.formatCounts(val), chart.plotX - 8, y + 4)
                    }
                }
            } else {
                var cRange = chart.viewMaxC - chart.viewMinC
                var cStep = chart.niceStep(cRange, 8)
                var c = Math.ceil(chart.viewMinC / cStep) * cStep
                while (c <= chart.viewMaxC) {
                    var yc = chart.countsToY(c)
                    if (yc >= chart.plotY && yc <= chart.plotY + chart.plotH) {
                        ctx.strokeStyle = chart.axisColor
                        ctx.lineWidth = 1
                        ctx.beginPath()
                        ctx.moveTo(chart.plotX - 5, yc)
                        ctx.lineTo(chart.plotX, yc)
                        ctx.stroke()
                        ctx.fillText(chart.formatCounts(c), chart.plotX - 8, yc + 4)
                    }
                    c += cStep
                }
            }

            // Y-axis title (rotated)
            ctx.save()
            ctx.translate(12, chart.plotY + chart.plotH / 2)
            ctx.rotate(-Math.PI / 2)
            ctx.font = "11px sans-serif"
            ctx.textAlign = "center"
            ctx.fillText("Counts", 0, 0)
            ctx.restore()
        }
    }

    // --- Mouse interaction ---
    // Zones: plot area = pan/zoom, X-axis margin = stretch energy, Y-axis margin = stretch counts
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton

        // Drag state
        property string dragMode: "none"  // "none", "pan", "zoomRect", "stretchX", "stretchY"
        property real dragStartX: 0
        property real dragStartY: 0
        property real startMinE: 0
        property real startMaxE: 0
        property real startMinC: 0
        property real startMaxC: 0

        // Detect which zone the mouse is in
        function getZone(mx, my) {
            var inPlotX = mx >= chart.plotX && mx <= chart.plotX + chart.plotW
            var inPlotY = my >= chart.plotY && my <= chart.plotY + chart.plotH
            var inXAxis = inPlotX && my > chart.plotY + chart.plotH
            var inYAxis = mx < chart.plotX && inPlotY

            if (inPlotX && inPlotY) return "plot"
            if (inXAxis) return "xaxis"
            if (inYAxis) return "yaxis"
            return "outside"
        }

        onPositionChanged: function(mouse) {
            // Cursor readout (always update when in plot area)
            var zone = getZone(mouse.x, mouse.y)
            if (zone === "plot" && dragMode === "none") {
                chart.cursorEnergy = chart.xToEnergy(mouse.x)
                chart.cursorCounts = chart.yToCounts(mouse.y)
                chart.cursorActive = true

                // Snap counts to actual spectrum value
                if (chart.spectra.length > 0) {
                    var sp = chart.spectra[0]
                    if (sp.counts && sp.counts.length > 0) {
                        var disp = sp.dispersion || 0.02
                        var zero = sp.zeroOffset || 0
                        var ch = Math.round((chart.cursorEnergy - zero) / disp)
                        if (ch >= 0 && ch < sp.counts.length)
                            chart.cursorCounts = sp.counts[ch]
                    }
                }
            } else if (dragMode === "none") {
                chart.cursorActive = false
            }

            // Update cursor shape based on zone
            if (dragMode === "none") {
                if (zone === "xaxis") cursorShape = Qt.SizeHorCursor
                else if (zone === "yaxis") cursorShape = Qt.SizeVerCursor
                else cursorShape = Qt.CrossCursor
            }

            var dx = mouse.x - dragStartX
            var dy = mouse.y - dragStartY

            if (dragMode === "pan") {
                var ePerPx = (startMaxE - startMinE) / chart.plotW
                var cPerPx = (startMaxC - startMinC) / chart.plotH
                chart.viewMinE = startMinE - dx * ePerPx
                chart.viewMaxE = startMaxE - dx * ePerPx
                chart.viewMinC = startMinC + dy * cPerPx
                chart.viewMaxC = startMaxC + dy * cPerPx
            }
            else if (dragMode === "zoomRect") {
                chart.zoomEndX = Math.max(chart.plotX, Math.min(chart.plotX + chart.plotW, mouse.x))
                chart.zoomEndY = Math.max(chart.plotY, Math.min(chart.plotY + chart.plotH, mouse.y))
            }
            else if (dragMode === "stretchX") {
                // Anchor viewMinE, scale viewMaxE only.
                // Drag right = compress (zoom in), drag left = expand (zoom out)
                var factor = Math.pow(1.005, -dx)
                var range = (startMaxE - startMinE) * factor
                chart.viewMinE = startMinE
                chart.viewMaxE = Math.min(50, startMinE + Math.max(0.1, range))
            }
            else if (dragMode === "stretchY") {
                // Anchor viewMinC (baseline), scale viewMaxC only.
                // Drag up = compress (zoom in / peaks taller), drag down = expand (zoom out)
                var factorY = Math.pow(1.005, dy)
                var rangeC = (startMaxC - startMinC) * factorY
                chart.viewMinC = startMinC
                chart.viewMaxC = startMinC + Math.max(10, rangeC)
            }

            canvas.requestPaint()
        }

        onPressed: function(mouse) {
            dragStartX = mouse.x
            dragStartY = mouse.y
            startMinE = chart.viewMinE
            startMaxE = chart.viewMaxE
            startMinC = chart.viewMinC
            startMaxC = chart.viewMaxC

            var zone = getZone(mouse.x, mouse.y)

            if (zone === "xaxis") {
                dragMode = "stretchX"
                cursorShape = Qt.SizeHorCursor
            } else if (zone === "yaxis") {
                dragMode = "stretchY"
                cursorShape = Qt.SizeVerCursor
            } else if (zone === "plot" && (mouse.modifiers & Qt.ShiftModifier)) {
                dragMode = "zoomRect"
                chart.zoomDragging = true
                chart.zoomStartX = mouse.x
                chart.zoomStartY = mouse.y
                chart.zoomEndX = mouse.x
                chart.zoomEndY = mouse.y
            } else if (zone === "plot") {
                dragMode = "pan"
                cursorShape = Qt.ClosedHandCursor
            }
        }

        onReleased: function(mouse) {
            if (dragMode === "zoomRect") {
                var x1 = Math.min(chart.zoomStartX, chart.zoomEndX)
                var x2 = Math.max(chart.zoomStartX, chart.zoomEndX)
                var y1 = Math.min(chart.zoomStartY, chart.zoomEndY)
                var y2 = Math.max(chart.zoomStartY, chart.zoomEndY)

                if (x2 - x1 > 10 && y2 - y1 > 10) {
                    chart.viewMinE = chart.xToEnergy(x1)
                    chart.viewMaxE = chart.xToEnergy(x2)
                    chart.viewMinC = Math.max(0, chart.yToCounts(y2))
                    chart.viewMaxC = chart.yToCounts(y1)
                }
                chart.zoomDragging = false
            }

            dragMode = "none"
            cursorShape = Qt.CrossCursor
            canvas.requestPaint()
        }

        onDoubleClicked: function(mouse) {
            chart.fitToData()
            if (chart.spectra.length === 0) chart.resetView()
        }

        onWheel: function(wheel) {
            var zone = getZone(wheel.x, wheel.y)
            var factor = wheel.angleDelta.y > 0 ? 0.8 : 1.25

            if (zone === "xaxis") {
                // Wheel on X-axis: zoom energy only
                var centerE = (chart.viewMinE + chart.viewMaxE) / 2
                var halfE = (chart.viewMaxE - chart.viewMinE) / 2 * factor
                chart.viewMinE = Math.max(-1, centerE - halfE)
                chart.viewMaxE = Math.min(50, centerE + halfE)
            } else if (zone === "yaxis") {
                // Wheel on Y-axis: zoom counts only
                var centerC = (chart.viewMinC + chart.viewMaxC) / 2
                var halfC = (chart.viewMaxC - chart.viewMinC) / 2 * factor
                chart.viewMinC = Math.max(0, centerC - halfC)
                chart.viewMaxC = centerC + halfC
            } else if (zone === "plot") {
                // Wheel in plot: zoom both axes around cursor
                var mouseE = chart.xToEnergy(wheel.x)
                var mouseC = chart.yToCounts(wheel.y)
                chart.viewMinE = Math.max(-1, mouseE - (mouseE - chart.viewMinE) * factor)
                chart.viewMaxE = Math.min(50, mouseE + (chart.viewMaxE - mouseE) * factor)
                chart.viewMinC = Math.max(0, mouseC - (mouseC - chart.viewMinC) * factor)
                chart.viewMaxC = mouseC + (chart.viewMaxC - mouseC) * factor
            }

            canvas.requestPaint()
        }

        onExited: {
            chart.cursorActive = false
            canvas.requestPaint()
        }
    }

    // Pinch-to-zoom gesture support (touchscreen)
    PinchHandler {
        id: pinchHandler
        target: null  // We handle the transform ourselves

        property real startMinE: 0
        property real startMaxE: 0
        property real startMinC: 0
        property real startMaxC: 0

        onActiveChanged: {
            if (active) {
                startMinE = chart.viewMinE
                startMaxE = chart.viewMaxE
                startMinC = chart.viewMinC
                startMaxC = chart.viewMaxC
            }
        }

        onScaleChanged: {
            var factor = 1.0 / pinchHandler.activeScale
            var centerE = (startMinE + startMaxE) / 2
            var centerC = (startMinC + startMaxC) / 2
            var halfRangeE = (startMaxE - startMinE) / 2 * factor
            var halfRangeC = (startMaxC - startMinC) / 2 * factor

            chart.viewMinE = Math.max(-1, centerE - halfRangeE)
            chart.viewMaxE = Math.min(50, centerE + halfRangeE)
            chart.viewMinC = Math.max(0, centerC - halfRangeC)
            chart.viewMaxC = centerC + halfRangeC
            canvas.requestPaint()
        }
    }

    // Two-finger pan gesture
    DragHandler {
        id: touchPanHandler
        target: null
        acceptedButtons: Qt.NoButton  // Touch only, not mouse (mouse handled by MouseArea)
        minimumPointCount: 2
        maximumPointCount: 2

        property real startMinE: 0
        property real startMaxE: 0
        property real startMinC: 0
        property real startMaxC: 0

        onActiveChanged: {
            if (active) {
                startMinE = chart.viewMinE
                startMaxE = chart.viewMaxE
                startMinC = chart.viewMinC
                startMaxC = chart.viewMaxC
            }
        }

        onTranslationChanged: {
            var ePerPx = (startMaxE - startMinE) / chart.plotW
            var cPerPx = (startMaxC - startMinC) / chart.plotH
            chart.viewMinE = startMinE - translation.x * ePerPx
            chart.viewMaxE = startMaxE - translation.x * ePerPx
            chart.viewMinC = startMinC + translation.y * cPerPx
            chart.viewMaxC = startMaxC + translation.y * cPerPx
            canvas.requestPaint()
        }
    }

    // Cursor readout overlay (top-right of plot area)
    Rectangle {
        visible: chart.cursorActive && chart.showCursorReadout
        anchors.top: parent.top
        anchors.topMargin: chart.plotY + 4
        anchors.right: parent.right
        anchors.rightMargin: chart.marginRight + 4
        width: readoutRow.implicitWidth + 12
        height: 20
        radius: 3
        color: Qt.rgba(0, 0, 0, 0.7)

        Row {
            id: readoutRow
            anchors.centerIn: parent
            spacing: 8

            Text {
                text: chart.formatEnergy(chart.cursorEnergy)
                font.pixelSize: 10
                font.family: "monospace"
                color: "#4fc3f7"
            }
            Text {
                text: chart.formatCounts(chart.cursorCounts) + " cts"
                font.pixelSize: 10
                font.family: "monospace"
                color: "#ffca28"
            }
        }
    }

    // Repaint when data changes
    onSpectraChanged: { fitToData(); canvas.requestPaint() }
    onElementMarkersChanged: canvas.requestPaint()
    onLogScaleChanged: canvas.requestPaint()
    onShowGridChanged: canvas.requestPaint()
    onDarkModeChanged: canvas.requestPaint()
}
