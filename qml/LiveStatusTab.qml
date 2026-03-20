import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "controls"
import "dialogs"

// LiveStatusTab.qml -- PLC monitoring and system control tab.
// Left: status + READY/REPEAT controls. Right: Pass/Fail + Export + Metadata.
// Camera previews shown when active and preview enabled.

Rectangle {
    id: liveStatusTab
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    // Designer-safe root: resolves to ApplicationWindow at runtime,
    // provides sensible defaults when opened standalone in Qt Design Studio
    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property string systemState: "armed"
        property bool measuring: false
        property bool userFeedbackButtons: true
        property var metadataFields: []
        property var metadataValues: ({})
        property int measurementDuration: 30
        property var cameras: [
            { active: false, func: "overview", preview: false },
            { active: false, func: "detail", preview: false },
            { active: false, func: "qr", preview: false }
        ]
        property bool camerasShowingCaptured: false
        property var lastCapturedImages: ["", "", ""]
    }

    property var currentStatus: null
    property var lastResult: null
    property var currentProgress: null
    property bool hasPreviousResult: false
    property var recentResults: []

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onStatusUpdated(status) { liveStatusTab.currentStatus = status }
        function onMeasurementComplete(result) {
            liveStatusTab.lastResult = result
            liveStatusTab.hasPreviousResult = true
            // Prepend to recent results, keep last 5
            var arr = [result].concat(liveStatusTab.recentResults)
            if (arr.length > 5) arr.length = 5
            liveStatusTab.recentResults = arr
        }
        function onMeasurementProgress(progress) { liveStatusTab.currentProgress = progress }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 0

        // ===== LEFT COLUMN =====
        Item {
            width: parent.width - rightCol.width - 12
            height: parent.height
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.rightMargin: 8
                spacing: 6

                // Method | Grade bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    color: Material.dialogColor
                    border.color: Material.dividerColor
                    radius: 4

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        Label {
                            text: lastResult ? lastResult.methodName : "Method"
                            font.pixelSize: 15
                            font.bold: true
                            opacity: lastResult ? 1 : 0.4
                        }
                        Rectangle {
                            width: 1
                            Layout.fillHeight: true
                            Layout.topMargin: 6
                            Layout.bottomMargin: 6
                            color: Material.dividerColor
                        }
                        Label {
                            text: {
                                if (!lastResult) return "Grade / Classification"
                                return lastResult.gradeName + "  " + lastResult.gradeMatch.toFixed(1) + "%"
                            }
                            font.pixelSize: 14
                            Layout.fillWidth: true
                            opacity: lastResult ? 1 : 0.4
                        }
                    }
                }

                // Status area
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    color: "transparent"
                    radius: 4
                    border.width: 2
                    border.color: {
                        if (root.systemState === "disconnected") return "#444"
                        if (root.systemState === "disarmed") return "#FF8F00"
                        if (root.systemState === "armed") return "#4CAF50"
                        return "#f44336"
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 12

                        Label {
                            text: {
                                if (root.systemState === "disconnected") return "OFFLINE"
                                if (root.systemState === "error") return "ERROR"
                                if (root.measuring) return "MEASURING"
                                if (root.systemState === "disarmed") return "DISARMED"
                                return currentStatus ? currentStatus.state : "READY"
                            }
                            font.pixelSize: 24
                            font.bold: true
                            color: {
                                if (root.systemState === "disconnected") return "#666"
                                if (root.systemState === "disarmed") return "#FFB300"
                                if (root.systemState === "error") return "#f44336"
                                if (root.measuring) return "#FF9800"
                                return "#4CAF50"
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                text: {
                                    if (root.systemState === "disconnected") return "Waiting for connection..."
                                    if (root.systemState === "error") {
                                        if (currentStatus && currentStatus.faultMessage)
                                            return "Fault: " + currentStatus.faultMessage
                                        return "Unknown fault"
                                    }
                                    if (root.systemState === "disarmed") return "System connected. Arm to enable measurements."
                                    if (root.measuring && currentProgress)
                                        return "Measuring: " + currentProgress.elapsedS + "s / " + currentProgress.totalS + "s"
                                    return "System ready"
                                }
                                font.pixelSize: 13
                                opacity: 0.8
                            }

                            ProgressBar {
                                Layout.fillWidth: true
                                visible: root.measuring && currentProgress
                                value: currentProgress
                                       ? currentProgress.elapsedS / Math.max(1, currentProgress.totalS) : 0
                                Material.accent: "#FF9800"
                            }
                        }
                    }
                }

                // READY / STOP button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    radius: 8
                    opacity: root.systemState === "armed" ? 1.0 : 0.4
                    visible: root.userFeedbackButtons
                    color: {
                        if (root.systemState !== "armed") return "#333"
                        return root.measuring ? "#B71C1C" : "#1976D2"
                    }
                    border.color: {
                        if (root.systemState !== "armed") return "#555"
                        return root.measuring ? "#f44336" : "#42A5F5"
                    }
                    border.width: 3

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: {
                            if (currentProgress && root.measuring)
                                return parent.width * (currentProgress.elapsedS / Math.max(1, currentProgress.totalS))
                            return 0
                        }
                        color: Qt.rgba(1, 1, 1, 0.1)
                        radius: parent.radius
                        Behavior on width { NumberAnimation { duration: 300 } }
                    }

                    Label {
                        anchors.centerIn: parent
                        text: {
                            if (root.systemState === "disconnected") return "OFFLINE"
                            if (root.systemState === "error") return "FAULT"
                            if (root.systemState === "disarmed") return "NOT READY"
                            return root.measuring ? "STOP" : "READY"
                        }
                        font.pixelSize: 28
                        font.bold: true
                        font.letterSpacing: 4
                        color: "#fff"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.systemState === "armed" ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                        enabled: root.systemState === "armed"
                        onClicked: {
                            if (typeof backend === "undefined") return
                            if (root.measuring) backend.resetFault()
                            else backend.triggerMeasurement(root.selectedMethodId || 1, root.measurementDuration, root.metadataValues || {})
                        }
                    }
                }

                // REPEAT button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    radius: 6
                    visible: root.userFeedbackButtons
                    color: root.systemState === "armed" && hasPreviousResult ? "#37474F" : "#222"
                    border.color: root.systemState === "armed" && hasPreviousResult ? "#607D8B" : "#444"
                    border.width: 2
                    opacity: root.systemState === "armed" && hasPreviousResult ? 1.0 : 0.4

                    Label {
                        anchors.centerIn: parent
                        text: "REPEAT"
                        font.pixelSize: 20
                        font.bold: true
                        font.letterSpacing: 4
                        color: "#fff"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.systemState === "armed" && hasPreviousResult ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                        enabled: root.systemState === "armed" && hasPreviousResult
                        onClicked: {
                            if (typeof backend !== "undefined")
                                backend.triggerMeasurement(root.selectedMethodId || 1, root.measurementDuration, root.metadataValues || {})
                        }
                    }
                }

                // Camera preview strip (visible when any camera has preview enabled)
                MediaStrip {
                    Layout.fillWidth: true
                    visible: {
                        if (!root.cameras) return false
                        for (var i = 0; i < root.cameras.length; i++) {
                            if (root.cameras[i].active && root.cameras[i].preview) return true
                        }
                        return false
                    }
                    cameras: root.cameras || [
                        { active: false, func: "overview" },
                        { active: false, func: "detail" },
                        { active: false, func: "qr" }
                    ]
                    captured: [
                        root.camerasShowingCaptured,
                        root.camerasShowingCaptured,
                        root.camerasShowingCaptured
                    ]
                    capturedImages: root.lastCapturedImages || ["", "", ""]
                    panelAspectRatio: 16 / 9

                    onExpandRequested: function(panelIndex) {
                        var cam = root.cameras[panelIndex] || {}
                        liveMediaDialog.cameraConfig = cam
                        liveMediaDialog.panelLabel = labels[panelIndex] || ("Camera " + (panelIndex + 1))
                        liveMediaDialog.panelMode = root.camerasShowingCaptured ? "captured" : "live"
                        liveMediaDialog.capturedImage = root.lastCapturedImages[panelIndex] || ""
                        liveMediaDialog.fovMm = cam.fovMm || 0
                        liveMediaDialog.scaleBarEnabled = cam.scaleBarEnabled || false
                        liveMediaDialog.open()
                    }
                }

                // Recent results (last 5)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: recentCol.implicitHeight + 12
                    radius: 4
                    color: Material.dialogColor
                    border.color: Material.dividerColor
                    visible: liveStatusTab.recentResults.length > 0

                    ColumnLayout {
                        id: recentCol
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 2

                        Label {
                            text: "Recent"
                            font.pixelSize: 11
                            font.bold: true
                            opacity: 0.5
                        }

                        Repeater {
                            model: liveStatusTab.recentResults

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 30
                                radius: 3
                                color: Qt.rgba(1, 1, 1, hoverArea.containsMouse ? 0.08 : 0.02)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    // Pass/Fail badge
                                    Rectangle {
                                        width: 42; height: 18; radius: 3
                                        color: modelData.passFail ? "#1B5E20" : "#B71C1C"
                                        Label {
                                            anchors.centerIn: parent
                                            text: modelData.passFail ? "PASS" : "FAIL"
                                            font.pixelSize: 10; font.bold: true; color: "#fff"
                                        }
                                    }

                                    // Grade
                                    Label {
                                        text: modelData.gradeName || "--"
                                        font.pixelSize: 11
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    // Time (HH:MM:SS)
                                    Label {
                                        text: {
                                            if (!modelData.timestamp) return ""
                                            var t = modelData.timestamp
                                            var ti = t.indexOf("T")
                                            if (ti >= 0) t = t.substring(ti + 1)
                                            if (t.length > 8) t = t.substring(0, 8)
                                            return t
                                        }
                                        font.pixelSize: 10
                                        opacity: 0.5
                                    }
                                }

                                MouseArea {
                                    id: hoverArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    onDoubleClicked: {
                                        resultsPopup.result = modelData
                                        resultsPopup.capturedImages = modelData.capturedImages || null
                                        resultsPopup.open()
                                    }
                                    onPressAndHold: {
                                        resultsPopup.result = modelData
                                        resultsPopup.capturedImages = modelData.capturedImages || null
                                        resultsPopup.open()
                                    }
                                }
                            }
                        }
                    }
                }

                // PLC mode placeholder
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.userFeedbackButtons

                    Label {
                        anchors.centerIn: parent
                        text: {
                            if (root.systemState === "disconnected") return "DISCONNECTED\nWaiting for system..."
                            return "PLC Control Mode"
                        }
                        horizontalAlignment: Text.AlignHCenter
                        opacity: 0.3
                        font.pixelSize: 16
                    }
                }

                // Fault reset
                Button {
                    text: "Reset Fault"
                    Layout.fillWidth: true
                    implicitHeight: 44
                    visible: root.systemState === "error"
                    Material.background: "#FF9800"
                    Material.foreground: "#fff"
                    onClicked: {
                        if (typeof backend !== "undefined") backend.resetFault()
                    }
                }

                Item { Layout.fillHeight: true; visible: root.userFeedbackButtons }
            }
        }

        // ===== RIGHT COLUMN =====
        Item {
            id: rightCol
            width: 340
            height: parent.height
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 4
                spacing: 8

                // Pass/Fail indicator
                PassFailIndicator {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    passing: lastResult ? lastResult.passFail : true
                    hasResult: lastResult !== null
                    measuring: root.measuring

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            resultsPopup.result = lastResult
                            resultsPopup.capturedImages = root.lastCapturedImages || null
                            resultsPopup.open()
                        }
                    }
                }

                // Export
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    radius: 6
                    color: {
                        if (!lastResult) return Material.dialogColor
                        return lastResult.passFail ? "#1B5E20" : "#B71C1C"
                    }
                    border.color: {
                        if (!lastResult) return Material.dividerColor
                        return lastResult.passFail ? "#4CAF50" : "#f44336"
                    }
                    border.width: 2

                    Label {
                        anchors.centerIn: parent
                        text: "Export"
                        font.pixelSize: 18
                        font.bold: true
                        color: "#fff"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (typeof backend !== "undefined" && lastResult)
                                backend.exportCsv({ "measurement_id": lastResult.measurementId }, "")
                        }
                    }
                }

                // Metadata
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: metaCol.implicitHeight + 16
                    radius: 4
                    color: Material.dialogColor
                    border.color: Material.dividerColor
                    visible: {
                        if (!root.metadataFields) return false
                        for (var i = 0; i < root.metadataFields.length; i++) {
                            if (root.metadataFields[i].showOnLive) return true
                        }
                        return false
                    }

                    ColumnLayout {
                        id: metaCol
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        Label {
                            text: "Metadata"
                            font.pixelSize: 11
                            font.bold: true
                            opacity: 0.6
                        }

                        Repeater {
                            model: root.metadataFields
                                   ? root.metadataFields.filter(function(f) { return f.showOnLive })
                                   : []

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Label {
                                    text: modelData.name + ":"
                                    font.pixelSize: 12
                                    opacity: 0.7
                                    Layout.preferredWidth: 90
                                }

                                Label {
                                    text: {
                                        var v = root.metadataValues[modelData.name]
                                        if (v !== undefined && v !== "") return String(v)
                                        return "--"
                                    }
                                    font.pixelSize: 12
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    ResultsPopupDialog {
        id: resultsPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    MediaStripDialog {
        id: liveMediaDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }
}
