import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "../controls"

// ResultsPopupDialog.qml -- Detail view showing spectrum, elements, and metadata.
// Opened by tapping Pass/Fail, View Details, or long-press on history rows.

Popup {
    id: resultsPopup
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 900) - 48, 850)
    height: Math.min((parent ? parent.height : 700) - 48, 650)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property var result: null
    property var capturedImages: null   // Optional: captured camera images for this result

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Header: Pass/Fail + Method + Grade + Export + Close
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                width: 64; height: 28; radius: 4
                color: resultsPopup.result && resultsPopup.result.passFail ? "#1B5E20" : "#B71C1C"
                Label {
                    anchors.centerIn: parent
                    text: resultsPopup.result ? (resultsPopup.result.passFail ? "PASS" : "FAIL") : "--"
                    font.pixelSize: 13; font.bold: true; color: "#fff"
                }
            }

            Label {
                text: resultsPopup.result ? resultsPopup.result.methodName : ""
                font.pixelSize: 18; font.bold: true
            }

            Label {
                text: {
                    if (!resultsPopup.result) return ""
                    return resultsPopup.result.gradeName + "  " + resultsPopup.result.gradeMatch.toFixed(1) + "%"
                }
                font.pixelSize: 14; opacity: 0.7
            }

            Label {
                text: {
                    if (!resultsPopup.result) return ""
                    return resultsPopup.result.timestamp || ""
                }
                font.pixelSize: 11; opacity: 0.4
            }

            Item { Layout.fillWidth: true }

            Button {
                text: "Export"
                implicitHeight: 36
                Material.background: "#4CAF50"
                Material.foreground: "#fff"
                onClicked: {
                    if (typeof backend !== "undefined" && resultsPopup.result)
                        backend.exportCsv({ "measurement_id": resultsPopup.result.measurementId }, "")
                }
            }

            Button {
                text: "\u2715"
                flat: true
                implicitWidth: 40; implicitHeight: 40; font.pixelSize: 18
                onClicked: resultsPopup.close()
            }
        }

        // Main content: spectrum (left) + metadata (right)
        // Fixed height to prevent spectrum from crowding element table
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 200
            Layout.maximumHeight: 220
            Layout.minimumHeight: 150
            spacing: 8

            // Spectrum chart
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Qt.rgba(0, 0, 0, 0.2)
                border.color: Material.dividerColor
                radius: 4
                clip: true

                // Real spectrum via SpectrumMiniView
                SpectrumMiniView {
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: resultsPopup.result
                             && resultsPopup.result.spectra
                             && resultsPopup.result.spectra.length > 0
                    spectrumData: {
                        if (resultsPopup.result && resultsPopup.result.spectra && resultsPopup.result.spectra.length > 0)
                            return resultsPopup.result.spectra[0]
                        return null
                    }
                }

                // Demo spectrum (when no real spectrum data)
                Canvas {
                    id: demoSpecCanvas
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: !resultsPopup.result
                             || !resultsPopup.result.spectra
                             || resultsPopup.result.spectra.length === 0

                    Component.onCompleted: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onVisibleChanged: if (visible) requestPaint()

                    onPaint: {
                        var ctx = getContext("2d")
                        var w = width, h = height
                        if (w <= 0 || h <= 0) return
                        ctx.clearRect(0, 0, w, h)

                        // Generate demo spectrum with peaks matching elements
                        var numCh = 1024, slope = 40.0 / numCh
                        var counts = new Array(numCh)
                        for (var ch = 0; ch < numCh; ch++) {
                            var e = ch * slope
                            counts[ch] = 3000 * Math.exp(-0.12 * e) + 50
                        }

                        // Add peaks for elements in the result
                        var peakEnergies = {
                            "Fe": 6.404, "Cr": 5.415, "Ni": 7.472, "Mo": 17.479,
                            "Cu": 8.048, "Ti": 4.511, "Mn": 5.899, "Si": 1.740,
                            "Zn": 8.639, "Co": 6.930, "Al": 1.487
                        }
                        if (resultsPopup.result && resultsPopup.result.elements) {
                            for (var ei = 0; ei < resultsPopup.result.elements.length; ei++) {
                                var sym = resultsPopup.result.elements[ei].symbol
                                var conc = resultsPopup.result.elements[ei].concentration || 1
                                var peakE = peakEnergies[sym]
                                if (peakE) {
                                    var amp = conc * 120
                                    var sig = 0.08
                                    for (var ci = 0; ci < numCh; ci++) {
                                        var en = ci * slope
                                        var d = (en - peakE) / sig
                                        counts[ci] += amp * Math.exp(-0.5 * d * d)
                                    }
                                }
                            }
                        }

                        var maxC = 1
                        for (var mi = 0; mi < numCh; mi++)
                            if (counts[mi] > maxC) maxC = counts[mi]

                        // Fill
                        ctx.fillStyle = Qt.rgba(0.31, 0.76, 0.97, 0.08)
                        ctx.beginPath()
                        for (var x = 0; x < w; x++) {
                            var idx = Math.floor(x / w * numCh)
                            if (idx >= numCh) idx = numCh - 1
                            var y = h - (counts[idx] / maxC) * h * 0.85
                            if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                        }
                        ctx.lineTo(w, h); ctx.lineTo(0, h); ctx.closePath()
                        ctx.fill()

                        // Line
                        ctx.strokeStyle = "#4fc3f7"
                        ctx.lineWidth = 1
                        ctx.beginPath()
                        for (var x2 = 0; x2 < w; x2++) {
                            var idx2 = Math.floor(x2 / w * numCh)
                            if (idx2 >= numCh) idx2 = numCh - 1
                            var y2 = h - (counts[idx2] / maxC) * h * 0.85
                            if (x2 === 0) ctx.moveTo(x2, y2); else ctx.lineTo(x2, y2)
                        }
                        ctx.stroke()
                    }
                }
            }

            // Metadata panel (right of spectrum)
            Rectangle {
                Layout.preferredWidth: 220
                Layout.fillHeight: true
                color: Qt.rgba(1, 1, 1, 0.03)
                border.color: Material.dividerColor
                radius: 4
                visible: resultsPopup.result !== null

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Label {
                        text: "Measurement Info"
                        font.pixelSize: 11
                        font.bold: true
                        opacity: 0.5
                    }

                    // ID + Trigger
                    RowLayout {
                        Layout.fillWidth: true; spacing: 4
                        Label { text: "ID:"; font.pixelSize: 11; opacity: 0.5; Layout.preferredWidth: 70 }
                        Label {
                            text: resultsPopup.result ? String(resultsPopup.result.measurementId) : "--"
                            font.pixelSize: 11; font.bold: true
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 4
                        Label { text: "Trigger:"; font.pixelSize: 11; opacity: 0.5; Layout.preferredWidth: 70 }
                        Label {
                            text: resultsPopup.result && resultsPopup.result.triggerSource
                                  ? resultsPopup.result.triggerSource : "--"
                            font.pixelSize: 11; font.bold: true
                        }
                    }

                    // Divider
                    Rectangle {
                        Layout.fillWidth: true; height: 1
                        color: Material.dividerColor; opacity: 0.3
                        visible: resultsPopup.result && resultsPopup.result.metadata
                    }

                    Label {
                        text: "Metadata"
                        font.pixelSize: 11
                        font.bold: true
                        opacity: 0.5
                        visible: resultsPopup.result && resultsPopup.result.metadata
                    }

                    // Metadata key-value pairs
                    Repeater {
                        model: {
                            if (!resultsPopup.result || !resultsPopup.result.metadata) return []
                            var keys = Object.keys(resultsPopup.result.metadata)
                            var arr = []
                            for (var i = 0; i < keys.length; i++)
                                arr.push({ key: keys[i], value: resultsPopup.result.metadata[keys[i]] })
                            return arr
                        }

                        RowLayout {
                            Layout.fillWidth: true; spacing: 4
                            Label {
                                text: modelData.key + ":"
                                font.pixelSize: 11; opacity: 0.5
                                Layout.preferredWidth: 70
                            }
                            Label {
                                text: modelData.value || "--"
                                font.pixelSize: 11; font.bold: true
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Camera result thumbnails (between spectrum and element table)
        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? 56 : 0
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            visible: _hasAnyCapturedImage()

            function _hasAnyCapturedImage() {
                var imgs = resultsPopup.capturedImages
                if (!imgs) return false
                for (var i = 0; i < imgs.length; i++) {
                    if (imgs[i] !== "") return true
                }
                return false
            }

            Repeater {
                model: 3

                Rectangle {
                    width: 72
                    height: 48
                    color: "#000"
                    border.color: "#444"
                    radius: 2
                    visible: resultsPopup.capturedImages
                             && resultsPopup.capturedImages[index] !== ""

                    Image {
                        anchors.fill: parent
                        anchors.margins: 1
                        source: resultsPopup.capturedImages
                                ? resultsPopup.capturedImages[index] || "" : ""
                        fillMode: Image.PreserveAspectFit
                    }

                    // Fallback for demo images that fail to load
                    CameraTestPattern {
                        anchors.fill: parent
                        anchors.margins: 1
                        visible: parent.children[0].status === Image.Error
                        label: ""
                        live: false
                        captured: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var funcs = ["Overview", "Detail", "QR"]
                            popupMediaDialog.panelLabel = funcs[index] || ("Camera " + (index + 1))
                            popupMediaDialog.panelMode = "captured"
                            popupMediaDialog.capturedImage =
                                resultsPopup.capturedImages[index] || ""
                            popupMediaDialog.open()
                        }
                    }
                }
            }
        }

        // Element results table
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 120
            color: "transparent"
            border.color: Material.dividerColor
            radius: 4

            ElementTable {
                anchors.fill: parent
                anchors.margins: 4
                elements: resultsPopup.result ? resultsPopup.result.elements : []
            }
        }
    }

    // Repaint demo spectrum when result changes
    onResultChanged: {
        if (demoSpecCanvas.available)
            demoSpecCanvas.requestPaint()
    }

    MediaStripDialog {
        id: popupMediaDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }
}
