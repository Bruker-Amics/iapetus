import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "controls"
import "dialogs"

// HistoryTab.qml -- Measurement history browser.
// Detail panel shows metadata. Long-press opens View Details dialog.

Rectangle {
    id: historyTab
    color: "transparent"
    width: 1024   // Designer default; overridden by parent layout at runtime
    height: 768

    readonly property var root: ApplicationWindow.window || _dsDefaults
    QtObject {
        id: _dsDefaults
        property bool demoMode: true
        property color accentPurple: "#CE93D8"
        property bool complianceMode: false
        property string currentRole: ""
        property var metadataFields: []
        property string _demoCam1: "file:///C:/Users/knapp/Downloads/Camera 1 view.png"
        property string _demoCam2: "file:///C:/Users/knapp/Downloads/Camera 2 Image.jpg"
        property string _demoCam3: "file:///C:/Users/knapp/Downloads/Camera 3 View.jpg"
    }

    property var historyData: []
    property var filteredData: []

    // Computed width for the grid (fixed columns + dynamic metadata columns)
    readonly property int metaColumnCount: {
        if (!root.metadataFields) return 0
        var cols = root.metadataFields.filter(function(f) { return f.showOnCollect || f.showOnLive })
        return cols.length
    }
    readonly property real gridContentWidth: 50 + 160 + 120 + 100 + metaColumnCount * 100 + 70 + 60 + 80

    // Sorting state
    property string sortColumn: ""      // "" = no sort (original order)
    property bool sortAscending: true

    function sortData() {
        if (sortColumn === "") {
            applyFilters()
            return
        }
        var col = sortColumn
        var asc = sortAscending
        var arr = filteredData.slice()
        arr.sort(function(a, b) {
            var va, vb
            // Check if sorting by a metadata field
            if (col.indexOf("meta:") === 0) {
                var key = col.substring(5)
                va = (a.metadata && a.metadata[key] !== undefined) ? a.metadata[key] : ""
                vb = (b.metadata && b.metadata[key] !== undefined) ? b.metadata[key] : ""
            } else {
                va = a[col]
                vb = b[col]
            }
            // Numeric comparison
            if (typeof va === "number" && typeof vb === "number")
                return asc ? va - vb : vb - va
            // Boolean comparison
            if (typeof va === "boolean" && typeof vb === "boolean") {
                if (va === vb) return 0
                return asc ? (va ? 1 : -1) : (va ? -1 : 1)
            }
            // String comparison
            va = String(va).toLowerCase()
            vb = String(vb).toLowerCase()
            if (va < vb) return asc ? -1 : 1
            if (va > vb) return asc ? 1 : -1
            return 0
        })
        filteredData = arr
    }

    function toggleSort(column) {
        if (sortColumn === column) {
            if (sortAscending) {
                sortAscending = false
            } else {
                // Third click clears sort
                sortColumn = ""
                sortAscending = true
                applyFilters()
                return
            }
        } else {
            sortColumn = column
            sortAscending = true
        }
        sortData()
    }

    function sortIndicator(column) {
        if (sortColumn !== column) return ""
        return sortAscending ? " \u25B2" : " \u25BC"
    }

    Component.onCompleted: {
        if (root.demoMode) generateDemoHistory()
        else refreshFromBackend()
    }

    Connections {
        target: root
        function onDemoModeChanged() {
            if (root.demoMode) generateDemoHistory()
            else refreshFromBackend()
        }
    }

    Connections {
        target: typeof backend !== "undefined" ? backend : null
        function onHistoryReady(results) {
            historyTab.historyData = results
            historyTab.applyFilters()
        }
    }

    // Debounce rapid refresh calls (e.g., filter changes in quick succession)
    Timer {
        id: historyRefreshDebounce
        interval: 200
        onTriggered: historyTab._doRefresh()
    }

    function refreshFromBackend() {
        historyRefreshDebounce.restart()
    }

    function _doRefresh() {
        if (typeof backend === "undefined") return
        var params = {}
        if (filterDialog.dateFrom.length > 0) params["since"] = filterDialog.dateFrom
        if (filterDialog.dateTo.length > 0) params["until"] = filterDialog.dateTo
        if (filterDialog.methodFilter !== "All Methods") params["method"] = filterDialog.methodFilter
        backend.fetchHistory(params)
    }

    function generateDemoHistory() {
        var methods = ["Alloy_LE-FP", "MiningLE-FP", "Soil-FP"]
        var grades = ["SS 316", "SS 304", "Brass CuZn37", "Ti-6Al-4V", "Inconel 625"]
        var triggers = ["MANUAL", "PLC", "REMOTE"]
        var sampleNames = ["Sample-A", "Sample-B", "Control-1", "Batch-Test", "QC-Check"]
        var data = []
        var now = Date.now()
        for (var i = 0; i < 100; i++) {
            var match = 75 + Math.random() * 25
            data.push({
                measurementId: 100 - i,
                timestamp: new Date(now - i * 6048000).toISOString().substring(0, 19).replace("T", " "),
                methodName: methods[i % 3],
                gradeName: grades[i % 5],
                gradeMatch: match,
                passFail: match > 85,
                triggerSource: triggers[i % 3],
                metadata: {
                    "Sample Name": sampleNames[i % 5],
                    "Sample Number": "SN-" + String(1000 + i).substring(1)
                },
                elements: [
                    { symbol: "Fe", concentration: 67 + (Math.random()*2-1), stdDev: 0.26, specMin: 62, specMax: 72 },
                    { symbol: "Cr", concentration: 17 + (Math.random()-0.5), stdDev: 0.15, specMin: 16, specMax: 18 },
                    { symbol: "Ni", concentration: 12 + (Math.random()*0.6-0.3), stdDev: 0.12, specMin: 10, specMax: 14 },
                    { symbol: "Mo", concentration: 2.5 + (Math.random()*0.4-0.2), stdDev: 0.08, specMin: 2, specMax: 3 }
                ],
                capturedImages: (i % 3 === 0)
                    ? [root._demoCam1 || "", root._demoCam2 || "", root._demoCam3 || ""]
                    : (i % 3 === 1)
                      ? [root._demoCam1 || "", root._demoCam2 || "", ""]
                      : [root._demoCam1 || "", "", ""]
            })
        }
        historyData = data
        applyFilters()
    }

    function applyFilters() {
        var result = []
        for (var i = 0; i < historyData.length; i++) {
            var row = historyData[i]
            if (filterDialog.methodFilter !== "All Methods" && row.methodName !== filterDialog.methodFilter) continue
            if (filterDialog.passFailFilter === "Pass" && !row.passFail) continue
            if (filterDialog.passFailFilter === "Fail" && row.passFail) continue
            if (filterDialog.dateFrom.length > 0 && row.timestamp.substring(0, 10) < filterDialog.dateFrom) continue
            if (filterDialog.dateTo.length > 0 && row.timestamp.substring(0, 10) > filterDialog.dateTo) continue
            if (filterDialog.searchText.length > 0) {
                var search = filterDialog.searchText.toLowerCase()
                var haystack = (row.gradeName + " " + row.triggerSource + " " + row.measurementId
                    + " " + (row.metadata ? (row.metadata["Sample Name"] || "") : "")).toLowerCase()
                if (haystack.indexOf(search) < 0) continue
            }
            result.push(row)
        }
        filteredData = result
        if (sortColumn !== "") sortData()
    }

    function openDetailsForItem(item) {
        historyResultsPopup.result = item
        historyResultsPopup.capturedImages = item.capturedImages || null
        if (typeof backend !== "undefined")
            backend.fetchMeasurement(item.measurementId)
        historyResultsPopup.open()
    }

    FilterDialog {
        id: filterDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        onFiltersApplied: historyTab.applyFilters()
        onFiltersCleared: historyTab.applyFilters()
    }

    ResultsPopupDialog {
        id: historyResultsPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    MediaStripDialog {
        id: historyMediaDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
    }

    // Edit metadata popup for history items
    Popup {
        id: editHistMetaPopup
        modal: true
        dim: true
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min((parent ? parent.width : 600) - 48, 500)
        height: Math.min(editHistMetaCol.implicitHeight + 48, (parent ? parent.height : 700) - 48)
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        property var editValues: ({})
        property var targetItem: null

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        onOpened: {
            if (targetItem && targetItem.metadata)
                editValues = Object.assign({}, targetItem.metadata)
            else
                editValues = {}
        }

        ColumnLayout {
            id: editHistMetaCol
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: "Edit Metadata"
                    font.pixelSize: 22
                    font.bold: true
                    Layout.fillWidth: true
                }

                Label {
                    text: {
                        if (!editHistMetaPopup.targetItem) return ""
                        return "#" + editHistMetaPopup.targetItem.measurementId
                    }
                    font.pixelSize: 14
                    opacity: 0.5
                }

                Button {
                    text: "\u2715"
                    flat: true
                    implicitWidth: 40
                    implicitHeight: 40
                    font.pixelSize: 18
                    onClicked: editHistMetaPopup.close()
                }
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: {
                            // Show fields from metadataFields config, or fall back to keys in the data
                            if (root.metadataFields && root.metadataFields.length > 0)
                                return root.metadataFields.filter(function(f) { return f.showOnCollect || f.showOnLive })
                            if (!editHistMetaPopup.editValues) return []
                            var keys = Object.keys(editHistMetaPopup.editValues)
                            var result = []
                            for (var i = 0; i < keys.length; i++)
                                result.push({ name: keys[i], dataType: "String" })
                            return result
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Label {
                                text: modelData.name
                                font.pixelSize: 13
                                font.bold: true
                                opacity: 0.7
                            }

                            TextField {
                                Layout.fillWidth: true
                                implicitHeight: 48
                                font.pixelSize: 14
                                placeholderText: modelData.name
                                text: {
                                    var v = editHistMetaPopup.editValues[modelData.name]
                                    return v !== undefined ? String(v) : ""
                                }
                                onTextEdited: {
                                    var vals = Object.assign({}, editHistMetaPopup.editValues)
                                    vals[modelData.name] = text
                                    editHistMetaPopup.editValues = vals
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Item { Layout.fillWidth: true }

                Button {
                    text: "Cancel"
                    flat: true
                    implicitHeight: 48
                    onClicked: editHistMetaPopup.close()
                }

                Button {
                    text: "Save Changes"
                    implicitHeight: 48
                    Material.background: "#1976D2"
                    Material.foreground: "#ffffff"
                    onClicked: {
                        if (editHistMetaPopup.targetItem) {
                            editHistMetaPopup.targetItem.metadata =
                                Object.assign({}, editHistMetaPopup.editValues)
                            // Force refresh
                            var item = detailPanel.selectedItem
                            detailPanel.selectedItem = null
                            detailPanel.selectedItem = item
                        }
                        editHistMetaPopup.close()
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        // Toolbar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                text: "Filters..."
                implicitHeight: 44
                Material.background: {
                    var active = filterDialog.dateFrom.length > 0
                                 || filterDialog.dateTo.length > 0
                                 || filterDialog.methodFilter !== "All Methods"
                                 || filterDialog.passFailFilter !== "All"
                                 || filterDialog.searchText.length > 0
                    return active ? "#7B1FA2" : Material.dialogColor
                }
                Material.foreground: {
                    var active = filterDialog.dateFrom.length > 0
                                 || filterDialog.dateTo.length > 0
                                 || filterDialog.methodFilter !== "All Methods"
                                 || filterDialog.passFailFilter !== "All"
                                 || filterDialog.searchText.length > 0
                    return active ? "#ffffff" : undefined
                }
                onClicked: filterDialog.open()
            }

            Label {
                text: filteredData.length + " of " + historyData.length + " results"
                opacity: 0.6
            }

            Item { Layout.fillWidth: true }

            Button {
                text: "Refresh"
                implicitHeight: 44
                flat: true
                onClicked: {
                    if (root.demoMode) generateDemoHistory()
                    else refreshFromBackend()
                }
            }
        }

        // Horizontal-scrollable grid (header + rows scroll together)
        Flickable {
            id: gridFlickable
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: Math.max(width, historyTab.gridContentWidth)
            contentHeight: height
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ScrollBar.horizontal: ScrollBar {
                policy: contentWidth > gridFlickable.width ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                height: 14
                contentItem: Rectangle { implicitHeight: 10; radius: 5; color: parent.pressed ? "#888" : parent.hovered ? "#666" : "#444" }
                background: Rectangle { implicitHeight: 14; color: Qt.rgba(0, 0, 0, 0.15); radius: 7 }
            }

            // Reusable sortable header component
            component SortableHeader: Label {
                property string sortKey: ""
                text: ""
                font.bold: true
                font.pixelSize: 12

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: historyTab.toggleSort(parent.sortKey)
                }
            }

            ColumnLayout {
                width: Math.max(gridFlickable.width, historyTab.gridContentWidth)
                height: parent.height
                spacing: 0

                // Column headers (clickable to sort)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    color: Material.dialogColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 24
                        spacing: 0

                        SortableHeader { text: "ID" + sortIndicator("measurementId"); sortKey: "measurementId"; Layout.preferredWidth: 50 }
                        SortableHeader { text: "Timestamp" + sortIndicator("timestamp"); sortKey: "timestamp"; Layout.preferredWidth: 160 }
                        SortableHeader { text: "Method" + sortIndicator("methodName"); sortKey: "methodName"; Layout.preferredWidth: 120 }
                        SortableHeader { text: "Grade" + sortIndicator("gradeName"); sortKey: "gradeName"; Layout.preferredWidth: 100 }

                        // Dynamic metadata columns
                        Repeater {
                            model: root.metadataFields ? root.metadataFields.filter(function(f) { return f.showOnCollect || f.showOnLive }) : []

                            SortableHeader {
                                text: modelData.name + sortIndicator("meta:" + modelData.name)
                                sortKey: "meta:" + modelData.name
                                Layout.preferredWidth: 100
                                elide: Text.ElideRight
                            }
                        }

                        SortableHeader { text: "Match %" + sortIndicator("gradeMatch"); sortKey: "gradeMatch"; Layout.preferredWidth: 70 }
                        SortableHeader { text: "Result" + sortIndicator("passFail"); sortKey: "passFail"; Layout.preferredWidth: 60; horizontalAlignment: Text.AlignHCenter }
                        SortableHeader { text: "Trigger" + sortIndicator("triggerSource"); sortKey: "triggerSource"; Layout.preferredWidth: 80 }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Material.dividerColor }

                // Results list
                ListView {
                    id: historyList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: historyTab.filteredData
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AlwaysOn; width: 20
                        contentItem: Rectangle { implicitWidth: 16; radius: 8; color: parent.pressed ? "#888" : parent.hovered ? "#666" : "#444" }
                        background: Rectangle { implicitWidth: 20; color: Qt.rgba(0, 0, 0, 0.15); radius: 10 }
                    }

                    delegate: Rectangle {
                        id: rowDelegate
                        width: historyList.width - 20
                        height: 44
                        color: {
                            if (historyList.currentIndex === index)
                                return Qt.rgba(root.accentPurple.r, root.accentPurple.g, root.accentPurple.b, 0.2)
                            return index % 2 === 0 ? Qt.darker(Material.backgroundColor, 1.1) : Material.backgroundColor
                        }

                        // Expose row data so nested Repeater delegates can access it
                        property var rowData: modelData

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 4
                            spacing: 0

                            Label { text: rowDelegate.rowData.measurementId; font.pixelSize: 12; Layout.preferredWidth: 50; opacity: 0.6 }
                            Label { text: rowDelegate.rowData.timestamp; font.pixelSize: 12; Layout.preferredWidth: 160 }
                            Label { text: rowDelegate.rowData.methodName; font.pixelSize: 12; Layout.preferredWidth: 120 }
                            Label { text: rowDelegate.rowData.gradeName; font.pixelSize: 12; Layout.preferredWidth: 100 }

                            // Dynamic metadata columns
                            Repeater {
                                model: root.metadataFields ? root.metadataFields.filter(function(f) { return f.showOnCollect || f.showOnLive }) : []

                                Label {
                                    property string fieldName: modelData.name
                                    text: {
                                        var meta = rowDelegate.rowData.metadata
                                        if (!meta || meta[fieldName] === undefined) return "--"
                                        return String(meta[fieldName])
                                    }
                                    font.pixelSize: 12
                                    Layout.preferredWidth: 100
                                    elide: Text.ElideRight
                                }
                            }

                            Label { text: rowDelegate.rowData.gradeMatch.toFixed(1); font.pixelSize: 12; Layout.preferredWidth: 70 }

                            Rectangle {
                                Layout.preferredWidth: 50; Layout.preferredHeight: 22
                                Layout.alignment: Qt.AlignHCenter; radius: 3
                                color: rowDelegate.rowData.passFail ? "#1B5E20" : "#B71C1C"
                                Label { anchors.centerIn: parent; text: rowDelegate.rowData.passFail ? "PASS" : "FAIL"; font.pixelSize: 10; font.bold: true; color: "#fff" }
                            }

                            Label { text: rowDelegate.rowData.triggerSource; font.pixelSize: 12; Layout.preferredWidth: 80; opacity: 0.6 }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                historyList.currentIndex = index
                                detailPanel.visible = true
                                detailPanel.selectedItem = modelData
                            }
                            onDoubleClicked: {
                                historyList.currentIndex = index
                                historyTab.openDetailsForItem(modelData)
                            }
                            onPressAndHold: {
                                historyList.currentIndex = index
                                historyTab.openDetailsForItem(modelData)
                            }
                        }
                    }

                    Label {
                        anchors.centerIn: parent
                        text: "No measurements found"
                        visible: historyList.count === 0
                        opacity: 0.5
                    }
                }
            }
        }

        // Detail panel
        Rectangle {
            id: detailPanel
            Layout.fillWidth: true
            Layout.preferredHeight: detailContent.implicitHeight + 24
            visible: false
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 4

            property var selectedItem: null

            RowLayout {
                id: detailContent
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                // Left: measurement info + metadata
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Label {
                        text: {
                            if (!detailPanel.selectedItem) return "Measurement Detail"
                            return "Measurement #" + detailPanel.selectedItem.measurementId
                        }
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Label {
                        text: {
                            if (!detailPanel.selectedItem) return ""
                            return detailPanel.selectedItem.methodName + " | "
                                + detailPanel.selectedItem.gradeName + " | "
                                + detailPanel.selectedItem.gradeMatch.toFixed(1) + "% match"
                        }
                        opacity: 0.7
                    }

                    Label {
                        text: {
                            if (!detailPanel.selectedItem) return ""
                            return detailPanel.selectedItem.timestamp
                                + " | Trigger: " + detailPanel.selectedItem.triggerSource
                        }
                        opacity: 0.5
                        font.pixelSize: 12
                    }

                    // Metadata divider
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Material.dividerColor
                        opacity: 0.3
                        visible: detailPanel.selectedItem !== null
                                 && detailPanel.selectedItem.metadata !== undefined
                    }

                    // Metadata key-value pairs
                    Flow {
                        Layout.fillWidth: true
                        spacing: 16
                        visible: detailPanel.selectedItem !== null
                                 && detailPanel.selectedItem.metadata !== undefined

                        Repeater {
                            model: {
                                if (!detailPanel.selectedItem || !detailPanel.selectedItem.metadata)
                                    return []
                                var keys = Object.keys(detailPanel.selectedItem.metadata)
                                var result = []
                                for (var i = 0; i < keys.length; i++)
                                    result.push({ key: keys[i], value: detailPanel.selectedItem.metadata[keys[i]] })
                                return result
                            }

                            RowLayout {
                                spacing: 4

                                Label {
                                    text: modelData.key + ":"
                                    font.pixelSize: 12
                                    opacity: 0.5
                                }

                                Label {
                                    text: modelData.value || "--"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                            }
                        }
                    }
                }

                // Camera thumbnails (shown when item has captured images)
                Row {
                    spacing: 4
                    visible: detailPanel.selectedItem !== null
                             && detailPanel.selectedItem.capturedImages !== undefined
                             && _hasAnyImage(detailPanel.selectedItem.capturedImages)

                    function _hasAnyImage(imgs) {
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
                            height: 54
                            color: "#000"
                            border.color: "#333"
                            radius: 2
                            visible: detailPanel.selectedItem
                                     && detailPanel.selectedItem.capturedImages
                                     && detailPanel.selectedItem.capturedImages[index] !== ""

                            Image {
                                anchors.fill: parent
                                anchors.margins: 1
                                source: detailPanel.selectedItem
                                        && detailPanel.selectedItem.capturedImages
                                        ? detailPanel.selectedItem.capturedImages[index] || "" : ""
                                fillMode: Image.PreserveAspectFit
                            }

                            // Fallback for demo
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
                                pressAndHoldInterval: 500
                                onPressAndHold: {
                                    var funcs = ["Overview", "Detail", "QR"]
                                    historyMediaDialog.panelLabel = funcs[index] || ("Camera " + (index + 1))
                                    historyMediaDialog.panelMode = "captured"
                                    historyMediaDialog.capturedImage =
                                        detailPanel.selectedItem.capturedImages[index] || ""
                                    historyMediaDialog.open()
                                }
                            }
                        }
                    }
                }

                // Action buttons (larger, square, stacked)
                ColumnLayout {
                    spacing: 4

                    Button {
                        text: "View\nDetails"
                        implicitWidth: 80
                        implicitHeight: 64
                        font.pixelSize: 11
                        Material.background: "#1976D2"
                        Material.foreground: "#ffffff"
                        onClicked: {
                            if (detailPanel.selectedItem)
                                historyTab.openDetailsForItem(detailPanel.selectedItem)
                        }
                    }

                    Button {
                        text: "Export\nCSV"
                        implicitWidth: 80
                        implicitHeight: 64
                        font.pixelSize: 11
                        Material.background: "#4CAF50"
                        Material.foreground: "#ffffff"
                        onClicked: {
                            if (typeof backend !== "undefined" && detailPanel.selectedItem)
                                backend.exportCsv({ "measurement_id": detailPanel.selectedItem.measurementId }, "")
                        }
                    }

                    Button {
                        text: "Edit\nMetadata"
                        implicitWidth: 80
                        implicitHeight: 64
                        font.pixelSize: 11
                        Material.background: "#FF9800"
                        Material.foreground: "#ffffff"
                        visible: !root.complianceMode
                                 || root.currentRole === "analyst"
                                 || root.currentRole === "administrator"
                        onClicked: {
                            if (detailPanel.selectedItem) {
                                editHistMetaPopup.targetItem = detailPanel.selectedItem
                                editHistMetaPopup.open()
                            }
                        }
                    }
                }

                // Close button
                Button {
                    text: "\u2715"
                    flat: true
                    implicitWidth: 36
                    implicitHeight: 36
                    font.pixelSize: 16
                    Layout.alignment: Qt.AlignTop
                    onClicked: detailPanel.visible = false
                }
            }
        }
    }
}
