import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "controls"
import "dialogs"

// CollectTab.qml -- Manual data collection workflow.
// Left: LAST RESULT (large pass/fail + alloy, compact elements, repeat, export, thumbnails).
// Right: NEXT MEASUREMENT (measure at top, camera preview, setup, sample info scrollable).

Rectangle {
    id: collectTab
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
        property int measurementDuration: 30
        property var metadataFields: []
        property var metadataValues: ({})
        property bool complianceMode: false
        property string currentRole: ""
        property var cameras: [
            { active: false, func: "overview", preview: false },
            { active: false, func: "detail", preview: false },
            { active: false, func: "qr", preview: false }
        ]
        property bool camerasShowingCaptured: false
        property var lastCapturedImages: ["", "", ""]
    }

    property var lastResult: null
    property var currentProgress: null
    property var currentStatus: null

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onMeasurementComplete(result) { collectTab.lastResult = result }
        function onMeasurementProgress(progress) { collectTab.currentProgress = progress }
        function onStatusUpdated(status) { collectTab.currentStatus = status }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 0

        // ===== LEFT: LAST RESULT =====
        Item {
            width: (parent.width - 2) / 2
            height: parent.height
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.rightMargin: 10
                spacing: 4

                // Header
                Rectangle {
                    Layout.fillWidth: true
                    height: 24
                    color: Qt.rgba(1, 1, 1, 0.04)
                    radius: 4

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "LAST RESULT"
                        font.pixelSize: 11
                        font.bold: true
                        font.letterSpacing: 2
                        opacity: 0.5
                    }
                }

                // Large Pass/Fail + Alloy ID banner
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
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

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 14

                        // Big pass/fail badge
                        Rectangle {
                            width: 56
                            height: 56
                            radius: 8
                            color: {
                                if (!lastResult) return "#444"
                                return lastResult.passFail ? "#4CAF50" : "#f44336"
                            }

                            Label {
                                anchors.centerIn: parent
                                text: {
                                    if (!lastResult) return "--"
                                    return lastResult.passFail ? "PASS" : "FAIL"
                                }
                                font.pixelSize: 16
                                font.bold: true
                                color: "#fff"
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                text: lastResult ? lastResult.methodName : "No result yet"
                                font.pixelSize: 18
                                font.bold: true
                                color: "#fff"
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                opacity: lastResult ? 1 : 0.5
                            }

                            Label {
                                text: {
                                    if (!lastResult) return "Collect a measurement"
                                    return lastResult.gradeName + "  " + lastResult.gradeMatch.toFixed(1) + "% match"
                                }
                                font.pixelSize: 13
                                color: "#fff"
                                opacity: 0.7
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: lastResult ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (lastResult) {
                                collectResultsPopup.result = lastResult
                                collectResultsPopup.capturedImages = root.lastCapturedImages || null
                                collectResultsPopup.open()
                            }
                        }
                    }
                }

                // Compact element results table
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "transparent"
                    border.color: Material.dividerColor
                    radius: 4

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0
                        visible: lastResult !== null

                        // Header
                        Rectangle {
                            Layout.fillWidth: true
                            height: 22
                            color: Qt.rgba(1, 1, 1, 0.05)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 2

                                Label { text: "Elem"; font.pixelSize: 9; font.bold: true; opacity: 0.6; Layout.preferredWidth: 40 }
                                Label { text: "Wt%"; font.pixelSize: 9; font.bold: true; opacity: 0.6; Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight }
                                Label { text: "\u00B1"; font.pixelSize: 9; font.bold: true; opacity: 0.6; Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight }
                                Label { text: "Range"; font.pixelSize: 9; font.bold: true; opacity: 0.6; Layout.fillWidth: true; horizontalAlignment: Text.AlignCenter }
                                Label { text: ""; Layout.preferredWidth: 20 }
                            }
                        }

                        ListView {
                            id: elemList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: lastResult ? lastResult.elements : []
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 10 }

                            delegate: Rectangle {
                                width: elemList.width - 10
                                height: 26

                                property bool hasSpec: modelData.specMin !== undefined && modelData.specMax !== undefined
                                property bool inSpec: hasSpec
                                                     && modelData.concentration >= modelData.specMin
                                                     && modelData.concentration <= modelData.specMax

                                color: {
                                    if (!hasSpec) return index % 2 === 0 ? "transparent" : Qt.rgba(1, 1, 1, 0.02)
                                    return inSpec ? Qt.rgba(0.3, 0.69, 0.31, 0.08) : Qt.rgba(0.96, 0.26, 0.21, 0.12)
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 2

                                    RowLayout {
                                        Layout.preferredWidth: 40
                                        spacing: 2

                                        Rectangle {
                                            width: 3; height: 16; radius: 1
                                            color: !hasSpec ? Material.dividerColor : (inSpec ? "#4CAF50" : "#f44336")
                                        }

                                        Label {
                                            text: modelData.symbol || "--"
                                            font.pixelSize: 11
                                            font.bold: true
                                        }
                                    }

                                    Label {
                                        text: modelData.concentration !== undefined ? modelData.concentration.toFixed(2) : "--"
                                        font.pixelSize: 11
                                        Layout.preferredWidth: 52
                                        horizontalAlignment: Text.AlignRight
                                        color: !hasSpec ? Material.foreground : (inSpec ? "#4CAF50" : "#f44336")
                                        font.bold: hasSpec
                                    }

                                    Label {
                                        text: modelData.stdDev !== undefined ? "\u00B1" + modelData.stdDev.toFixed(3) : ""
                                        font.pixelSize: 9
                                        opacity: 0.5
                                        Layout.preferredWidth: 44
                                        horizontalAlignment: Text.AlignRight
                                    }

                                    Label {
                                        text: hasSpec ? modelData.specMin.toFixed(1) + "-" + modelData.specMax.toFixed(1) : ""
                                        font.pixelSize: 9
                                        opacity: 0.4
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignCenter
                                    }

                                    Label {
                                        text: !hasSpec ? "" : (inSpec ? "\u2713" : "\u2717")
                                        font.pixelSize: 12
                                        font.bold: true
                                        Layout.preferredWidth: 20
                                        horizontalAlignment: Text.AlignHCenter
                                        color: inSpec ? "#4CAF50" : "#f44336"
                                    }
                                }
                            }
                        }
                    }

                    Label {
                        anchors.centerIn: parent
                        text: "No results yet\nCollect a measurement"
                        horizontalAlignment: Text.AlignHCenter
                        opacity: 0.3
                        font.pixelSize: 13
                        visible: lastResult === null
                    }
                }

                // Collected metadata display
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: collectedMetaCol.implicitHeight + 12
                    Layout.maximumHeight: 120
                    radius: 4
                    color: Material.dialogColor
                    border.color: Material.dividerColor
                    visible: lastResult !== null && root.metadataFields && root.metadataFields.length > 0

                    ColumnLayout {
                        id: collectedMetaCol
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 2

                        // Header with edit button
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Label {
                                text: "Collected Metadata"
                                font.pixelSize: 10
                                font.bold: true
                                opacity: 0.5
                                Layout.fillWidth: true
                            }

                            Button {
                                text: "Edit Metadata"
                                implicitHeight: 36
                                font.pixelSize: 12
                                padding: 6
                                leftPadding: 12
                                rightPadding: 12
                                Material.background: "#1976D2"
                                Material.foreground: "#ffffff"
                                visible: !root.complianceMode
                                         || root.currentRole === "analyst"
                                         || root.currentRole === "administrator"
                                onClicked: editMetadataPopup.open()
                            }
                        }

                        // Metadata values
                        Repeater {
                            model: root.metadataFields
                                   ? root.metadataFields.filter(function(f) { return f.showOnCollect || f.showOnLive })
                                   : []

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                // Color nib for list fields
                                Rectangle {
                                    width: 8; height: 8; radius: 4
                                    visible: modelData.dataType === "List" && modelData.listItems && modelData.listItems.length > 0
                                    color: {
                                        if (modelData.dataType !== "List" || !modelData.listItems) return "transparent"
                                        var v = root.metadataValues[modelData.name]
                                        for (var i = 0; i < modelData.listItems.length; i++) {
                                            if (modelData.listItems[i].label === v)
                                                return modelData.listItems[i].color || "#888"
                                        }
                                        return "#888"
                                    }
                                }

                                Label {
                                    text: modelData.name + ":"
                                    font.pixelSize: 11
                                    opacity: 0.6
                                    Layout.preferredWidth: 100
                                }

                                Label {
                                    text: {
                                        var v = root.metadataValues[modelData.name]
                                        if (v !== undefined && v !== "") return String(v)
                                        return "--"
                                    }
                                    font.pixelSize: 11
                                    font.bold: true
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                // Camera result thumbnails (only shown when captured images exist)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: collectThumbRow.implicitHeight + 8
                    color: Qt.rgba(1, 1, 1, 0.03)
                    border.color: Material.dividerColor
                    radius: 4
                    visible: lastResult !== null && _hasAnyCapturedImage()

                    function _hasAnyCapturedImage() {
                        if (!root.lastCapturedImages) return false
                        for (var i = 0; i < root.lastCapturedImages.length; i++) {
                            if (root.lastCapturedImages[i] !== "") return true
                        }
                        return false
                    }

                    Row {
                        id: collectThumbRow
                        anchors.centerIn: parent
                        spacing: 4

                        Repeater {
                            model: 3

                            Rectangle {
                                width: 64
                                height: 48
                                color: "#000"
                                border.color: "#333"
                                radius: 2
                                visible: root.lastCapturedImages
                                         && root.lastCapturedImages[index] !== ""

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    source: root.lastCapturedImages
                                            ? root.lastCapturedImages[index] || "" : ""
                                    fillMode: Image.PreserveAspectFit
                                    visible: source != ""
                                }

                                // Fallback test pattern for demo
                                CameraTestPattern {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    visible: {
                                        if (!root.lastCapturedImages) return false
                                        var src = root.lastCapturedImages[index]
                                        return src !== "" && parent.children[0].status === Image.Error
                                    }
                                    label: ""
                                    live: false
                                    captured: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    pressAndHoldInterval: 500
                                    onPressAndHold: {
                                        var funcs = ["Overview", "Detail", "QR"]
                                        collectMediaDialog.panelLabel = funcs[index] || ("Camera " + (index + 1))
                                        collectMediaDialog.panelMode = "captured"
                                        collectMediaDialog.capturedImage =
                                            root.lastCapturedImages[index] || ""
                                        collectMediaDialog.open()
                                    }
                                }
                            }
                        }
                    }
                }

                // REPEAT LAST + Export row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    // REPEAT LAST
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        radius: 6
                        color: root.systemState === "armed" && lastResult ? "#37474F" : "#222"
                        border.color: root.systemState === "armed" && lastResult ? "#607D8B" : "#444"
                        border.width: 2
                        opacity: root.systemState === "armed" && lastResult ? 1.0 : 0.4

                        Label {
                            anchors.centerIn: parent
                            text: "REPEAT LAST"
                            font.pixelSize: 13
                            font.bold: true
                            color: "#fff"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: root.systemState === "armed" && lastResult ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                            enabled: root.systemState === "armed" && lastResult !== null
                            onClicked: {
                                if (typeof backend !== "undefined" && lastResult)
                                    backend.triggerMeasurement(methodSelector.selectedMethodId, durationSpinner.value, root.metadataValues || {})
                            }
                        }
                    }

                    // Export
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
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
                            font.pixelSize: 13
                            font.bold: true
                            color: "#fff"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: lastResult !== null
                            onClicked: {
                                if (typeof backend !== "undefined" && lastResult)
                                    backend.exportCsv({ "measurement_id": lastResult.measurementId }, "")
                            }
                        }
                    }
                }
            }
        }

        // Divider
        Rectangle {
            width: 2
            height: parent.height
            color: Material.dividerColor
            opacity: 0.3
        }

        // ===== RIGHT: NEXT MEASUREMENT =====
        Item {
            width: (parent.width - 2) / 2
            height: parent.height
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                spacing: 4

                // Header
                Rectangle {
                    Layout.fillWidth: true
                    height: 24
                    color: Qt.rgba(1, 1, 1, 0.04)
                    radius: 4

                    Label {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "NEXT MEASUREMENT"
                        font.pixelSize: 11
                        font.bold: true
                        font.letterSpacing: 2
                        opacity: 0.5
                    }
                }

                // MEASURE button at top
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    radius: 8
                    color: {
                        if (root.systemState !== "armed") return "#333"
                        return root.measuring ? "#B71C1C" : "#1976D2"
                    }
                    border.color: {
                        if (root.systemState !== "armed") return "#555"
                        return root.measuring ? "#f44336" : "#42A5F5"
                    }
                    border.width: 2
                    opacity: root.systemState === "armed" ? 1.0 : 0.5

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 1

                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                if (root.systemState === "disconnected") return "OFFLINE"
                                if (root.systemState === "error") return "FAULT"
                                if (root.systemState === "disarmed") return "DISARMED"
                                return root.measuring ? "STOP" : "MEASURE"
                            }
                            font.pixelSize: 24
                            font.bold: true
                            color: "#fff"
                        }

                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            visible: root.measuring && currentProgress
                            text: currentProgress
                                  ? currentProgress.elapsedS + "s / " + currentProgress.totalS + "s"
                                  : ""
                            font.pixelSize: 11
                            color: "#fff"
                            opacity: 0.8
                        }
                    }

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

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: root.systemState === "armed" ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                        enabled: root.systemState === "armed"
                        onClicked: {
                            if (typeof backend === "undefined") return
                            if (root.measuring) backend.resetFault()
                            else backend.triggerMeasurement(methodSelector.selectedMethodId, durationSpinner.value, root.metadataValues || {})
                        }
                    }
                }

                // Fault reset
                Button {
                    text: "Reset Fault"
                    Layout.fillWidth: true
                    implicitHeight: 40
                    visible: root.systemState === "error"
                    Material.background: "#FF9800"
                    Material.foreground: "#fff"
                    onClicked: {
                        if (typeof backend !== "undefined") backend.resetFault()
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
                        collectMediaDialog.cameraConfig = cam
                        collectMediaDialog.panelLabel = labels[panelIndex] || ("Camera " + (panelIndex + 1))
                        collectMediaDialog.panelMode = root.camerasShowingCaptured ? "captured" : "live"
                        collectMediaDialog.capturedImage = root.lastCapturedImages[panelIndex] || ""
                        collectMediaDialog.fovMm = cam.fovMm || 0
                        collectMediaDialog.scaleBarEnabled = cam.scaleBarEnabled || false
                        collectMediaDialog.open()
                    }
                }

                // Scrollable setup + sample info
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: availableWidth

                    ColumnLayout {
                        width: parent.width
                        spacing: 4

                        // Setup
                        GroupBox {
                            title: "Setup"
                            Layout.fillWidth: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Label { text: "Method:"; Layout.preferredWidth: 60; font.pixelSize: 13 }
                                    MethodSelector { id: methodSelector; Layout.fillWidth: true }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Label { text: "Duration:"; Layout.preferredWidth: 60; font.pixelSize: 13 }
                                    DurationSpinner {
                                        id: durationSpinner
                                        Layout.fillWidth: true
                                        value: root.measurementDuration
                                        onValueChanged: root.measurementDuration = value
                                    }
                                }
                            }
                        }

                        // Sample information
                        GroupBox {
                            title: "Sample Information"
                            Layout.fillWidth: true
                            visible: {
                                if (!root.metadataFields) return false
                                for (var i = 0; i < root.metadataFields.length; i++) {
                                    if (root.metadataFields[i].showOnCollect) return true
                                }
                                return false
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 6

                                Repeater {
                                    model: root.metadataFields
                                           ? root.metadataFields.filter(function(f) { return f.showOnCollect })
                                           : []

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Label {
                                            text: modelData.name + ":"
                                            Layout.preferredWidth: 110
                                            font.pixelSize: 13
                                        }

                                        // List type: color nib + ComboBox
                                        Rectangle {
                                            width: 12; height: 12; radius: 6
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: modelData.dataType === "List"
                                            color: {
                                                if (!modelData.listItems) return "transparent"
                                                var v = root.metadataValues[modelData.name]
                                                if (v === undefined) return "#888"
                                                for (var i = 0; i < modelData.listItems.length; i++) {
                                                    if (modelData.listItems[i].label === v)
                                                        return modelData.listItems[i].color || "#888"
                                                }
                                                return "#888"
                                            }
                                        }

                                        ComboBox {
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            font.pixelSize: 13
                                            visible: modelData.dataType === "List"
                                            model: {
                                                if (!modelData.listItems) return []
                                                var labels = []
                                                for (var i = 0; i < modelData.listItems.length; i++)
                                                    labels.push(modelData.listItems[i].label)
                                                return labels
                                            }
                                            currentIndex: {
                                                var v = root.metadataValues[modelData.name]
                                                if (v === undefined || !modelData.listItems) return -1
                                                for (var i = 0; i < modelData.listItems.length; i++) {
                                                    if (modelData.listItems[i].label === v) return i
                                                }
                                                return -1
                                            }
                                            onActivated: {
                                                var vals = Object.assign({}, root.metadataValues)
                                                vals[modelData.name] = currentText
                                                root.metadataValues = vals
                                            }
                                        }

                                        // Non-list types: TextField
                                        TextField {
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            font.pixelSize: 13
                                            visible: modelData.dataType !== "List"
                                            placeholderText: modelData.name
                                            text: {
                                                var v = root.metadataValues[modelData.name]
                                                return v !== undefined ? String(v) : ""
                                            }
                                            onTextChanged: {
                                                var vals = Object.assign({}, root.metadataValues)
                                                vals[modelData.name] = text
                                                root.metadataValues = vals
                                            }
                                            readOnly: modelData.autoCount
                                            opacity: modelData.autoCount ? 0.7 : 1.0
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    ResultsPopupDialog {
        id: collectResultsPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    MediaStripDialog {
        id: collectMediaDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    // Edit Metadata popup - allows editing metadata values for the last result
    // Sizes dynamically based on number of fields, scrolls if needed
    Popup {
        id: editMetadataPopup
        modal: true
        dim: true
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min((parent ? parent.width : 600) - 48, 560)
        height: Math.min(editMetaContent.implicitHeight + 48, (parent ? parent.height : 700) - 48)
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        property var editValues: ({})

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        onOpened: {
            editValues = Object.assign({}, root.metadataValues)
        }

        ColumnLayout {
            id: editMetaContent
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: "Edit Metadata"
                    font.pixelSize: 22
                    font.bold: true
                    Layout.fillWidth: true
                }

                Button {
                    text: "\u2715"
                    flat: true
                    implicitWidth: 40
                    implicitHeight: 40
                    font.pixelSize: 18
                    onClicked: editMetadataPopup.close()
                }
            }

            // Scrollable field list
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: root.metadataFields
                               ? root.metadataFields.filter(function(f) { return f.showOnCollect || f.showOnLive })
                               : []

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Label {
                                text: modelData.name
                                font.pixelSize: 13
                                font.bold: true
                                opacity: 0.7
                            }

                            // List type: ComboBox
                            ComboBox {
                                Layout.fillWidth: true
                                implicitHeight: 48
                                font.pixelSize: 14
                                visible: modelData.dataType === "List"
                                model: {
                                    if (!modelData.listItems) return []
                                    var labels = []
                                    for (var i = 0; i < modelData.listItems.length; i++)
                                        labels.push(modelData.listItems[i].label)
                                    return labels
                                }
                                currentIndex: {
                                    var v = editMetadataPopup.editValues[modelData.name]
                                    if (v === undefined || !modelData.listItems) return -1
                                    for (var i = 0; i < modelData.listItems.length; i++) {
                                        if (modelData.listItems[i].label === v) return i
                                    }
                                    return -1
                                }
                                onActivated: {
                                    var vals = Object.assign({}, editMetadataPopup.editValues)
                                    vals[modelData.name] = currentText
                                    editMetadataPopup.editValues = vals
                                }
                            }

                            // Other types: TextField
                            TextField {
                                Layout.fillWidth: true
                                implicitHeight: 48
                                font.pixelSize: 14
                                visible: modelData.dataType !== "List"
                                placeholderText: modelData.name
                                text: {
                                    var v = editMetadataPopup.editValues[modelData.name]
                                    return v !== undefined ? String(v) : ""
                                }
                                onTextEdited: {
                                    var vals = Object.assign({}, editMetadataPopup.editValues)
                                    vals[modelData.name] = text
                                    editMetadataPopup.editValues = vals
                                }
                                readOnly: modelData.autoCount
                                opacity: modelData.autoCount ? 0.7 : 1.0
                            }
                        }
                    }
                }
            }

            // Footer buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Item { Layout.fillWidth: true }

                Button {
                    text: "Cancel"
                    flat: true
                    implicitHeight: 48
                    onClicked: editMetadataPopup.close()
                }

                Button {
                    text: "Save Changes"
                    implicitHeight: 48
                    Material.background: "#1976D2"
                    Material.foreground: "#ffffff"
                    onClicked: {
                        root.metadataValues = Object.assign({}, editMetadataPopup.editValues)
                        editMetadataPopup.close()
                    }
                }
            }
        }
    }
}
