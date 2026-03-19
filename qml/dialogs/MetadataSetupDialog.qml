import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// MetadataSetupDialog.qml -- Configure metadata fields for measurement data collection.

Popup {
    id: metadataSetupDialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 800) - 64, 700)
    height: Math.min((parent ? parent.height : 700) - 64, 620)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    property var metadataFields: []
    property int selectedFieldIndex: -1
    readonly property var selectedField: selectedFieldIndex >= 0 && selectedFieldIndex < metadataFields.length
                                         ? metadataFields[selectedFieldIndex] : null

    signal applied()
    signal cancelled()

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12

        // Header
        Label {
            text: "Metadata Fields"
            font.pixelSize: 24
            font.bold: true
            Layout.fillWidth: true
        }

        // Toolbar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                text: "+ Add Field"
                implicitHeight: 44
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    var fields = metadataSetupDialog.metadataFields.slice()
                    fields.push({
                        name: "New Field",
                        dataType: "String",
                        autoCount: false,
                        countFormat: "",
                        prefix: "",
                        suffix: "",
                        showOnCollect: true,
                        showOnLive: false,
                        listItems: []
                    })
                    metadataSetupDialog.metadataFields = fields
                    metadataSetupDialog.selectedFieldIndex = fields.length - 1
                }
            }

            Button {
                text: "Remove Field"
                implicitHeight: 44
                flat: true
                Material.foreground: "#f44336"
                enabled: metadataSetupDialog.selectedField !== null
                onClicked: {
                    var fields = metadataSetupDialog.metadataFields.slice()
                    fields.splice(metadataSetupDialog.selectedFieldIndex, 1)
                    metadataSetupDialog.metadataFields = fields
                    if (metadataSetupDialog.selectedFieldIndex >= fields.length)
                        metadataSetupDialog.selectedFieldIndex = fields.length - 1
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Field list (simple clickable rows, no header bar)
        ListView {
            id: fieldListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: metadataSetupDialog.metadataFields.length

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 16
            }

            delegate: Rectangle {
                width: fieldListView.width
                height: 44
                color: metadataSetupDialog.selectedFieldIndex === index
                       ? Qt.rgba(1, 1, 1, 0.1)
                       : (index % 2 === 0 ? "transparent" : Qt.rgba(1, 1, 1, 0.02))
                radius: 4

                required property int index

                MouseArea {
                    anchors.fill: parent
                    onClicked: metadataSetupDialog.selectedFieldIndex = index
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12

                    Label {
                        text: metadataSetupDialog.metadataFields[index].name || ""
                        font.pixelSize: 14
                        font.bold: true
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    Label {
                        text: metadataSetupDialog.metadataFields[index].dataType || ""
                        font.pixelSize: 12
                        opacity: 0.6
                        Layout.preferredWidth: 60
                    }
                    Label {
                        text: metadataSetupDialog.metadataFields[index].autoCount ? "Auto" : ""
                        font.pixelSize: 12
                        opacity: 0.6
                        Layout.preferredWidth: 40
                    }
                    Label {
                        text: metadataSetupDialog.metadataFields[index].showOnCollect ? "Collect" : ""
                        font.pixelSize: 11
                        opacity: 0.5
                        Layout.preferredWidth: 50
                    }
                    Label {
                        text: metadataSetupDialog.metadataFields[index].showOnLive ? "Live" : ""
                        font.pixelSize: 11
                        opacity: 0.5
                        Layout.preferredWidth: 30
                    }
                }
            }
        }

        // Field editor (visible when a field is selected)
        GroupBox {
            title: "Edit Field"
            Layout.fillWidth: true
            visible: metadataSetupDialog.selectedField !== null

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Label { text: "Field Name"; font.pixelSize: 14 }
                        TextField {
                            id: fieldNameEdit
                            text: metadataSetupDialog.selectedField ? metadataSetupDialog.selectedField.name : ""
                            Layout.fillWidth: true
                            implicitHeight: 44
                            onTextEdited: {
                                if (metadataSetupDialog.selectedField) {
                                    var fields = metadataSetupDialog.metadataFields.slice()
                                    fields[metadataSetupDialog.selectedFieldIndex] =
                                        Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { name: text })
                                    metadataSetupDialog.metadataFields = fields
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 180
                        spacing: 4

                        Label { text: "Data Type"; font.pixelSize: 14 }
                        ComboBox {
                            id: dataTypeCombo
                            model: ["String", "Integer", "Float", "Date", "DateTime", "Boolean", "List"]
                            Layout.fillWidth: true
                            implicitHeight: 44
                            currentIndex: metadataSetupDialog.selectedField
                                          ? model.indexOf(metadataSetupDialog.selectedField.dataType) : 0
                            onActivated: {
                                if (metadataSetupDialog.selectedField) {
                                    var fields = metadataSetupDialog.metadataFields.slice()
                                    fields[metadataSetupDialog.selectedFieldIndex] =
                                        Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { dataType: currentText })
                                    metadataSetupDialog.metadataFields = fields
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Switch {
                        id: autoCountSwitch
                        text: "Auto-Count"
                        checked: metadataSetupDialog.selectedField
                                 ? metadataSetupDialog.selectedField.autoCount : false
                        onToggled: {
                            if (metadataSetupDialog.selectedField) {
                                var fields = metadataSetupDialog.metadataFields.slice()
                                fields[metadataSetupDialog.selectedFieldIndex] =
                                    Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { autoCount: checked })
                                metadataSetupDialog.metadataFields = fields
                            }
                        }
                    }

                    Label {
                        text: "Format:"
                        font.pixelSize: 14
                        visible: autoCountSwitch.checked
                    }

                    TextField {
                        id: countFormatEdit
                        text: metadataSetupDialog.selectedField
                              ? metadataSetupDialog.selectedField.countFormat : ""
                        placeholderText: "%04d"
                        Layout.preferredWidth: 120
                        implicitHeight: 44
                        visible: autoCountSwitch.checked
                        onTextEdited: {
                            if (metadataSetupDialog.selectedField) {
                                var fields = metadataSetupDialog.metadataFields.slice()
                                fields[metadataSetupDialog.selectedFieldIndex] =
                                    Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { countFormat: text })
                                metadataSetupDialog.metadataFields = fields
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Label { text: "Prefix:"; font.pixelSize: 14 }
                    TextField {
                        text: metadataSetupDialog.selectedField
                              ? metadataSetupDialog.selectedField.prefix : ""
                        Layout.preferredWidth: 80
                        implicitHeight: 44
                        onTextEdited: {
                            if (metadataSetupDialog.selectedField) {
                                var fields = metadataSetupDialog.metadataFields.slice()
                                fields[metadataSetupDialog.selectedFieldIndex] =
                                    Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { prefix: text })
                                metadataSetupDialog.metadataFields = fields
                            }
                        }
                    }

                    Label { text: "Suffix:"; font.pixelSize: 14 }
                    TextField {
                        text: metadataSetupDialog.selectedField
                              ? metadataSetupDialog.selectedField.suffix : ""
                        Layout.preferredWidth: 80
                        implicitHeight: 44
                        onTextEdited: {
                            if (metadataSetupDialog.selectedField) {
                                var fields = metadataSetupDialog.metadataFields.slice()
                                fields[metadataSetupDialog.selectedFieldIndex] =
                                    Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { suffix: text })
                                metadataSetupDialog.metadataFields = fields
                            }
                        }
                    }
                }

                // List configuration button (visible when type is List)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: metadataSetupDialog.selectedField
                             && metadataSetupDialog.selectedField.dataType === "List"

                    Label {
                        text: {
                            if (!metadataSetupDialog.selectedField) return "No list items"
                            var items = metadataSetupDialog.selectedField.listItems
                            if (!items || items.length === 0) return "No list items configured"
                            return items.length + " item" + (items.length !== 1 ? "s" : "") + " configured"
                        }
                        font.pixelSize: 13
                        opacity: 0.6
                        Layout.fillWidth: true
                    }

                    Button {
                        text: "Configure List..."
                        implicitHeight: 40
                        Material.background: "#1976D2"
                        Material.foreground: "#fff"
                        onClicked: {
                            if (metadataSetupDialog.selectedField) {
                                listEditorDialog.listItems = metadataSetupDialog.selectedField.listItems
                                    ? JSON.parse(JSON.stringify(metadataSetupDialog.selectedField.listItems))
                                    : []
                                listEditorDialog.open()
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 24

                    Switch {
                        text: "Show on Collect"
                        checked: metadataSetupDialog.selectedField
                                 ? metadataSetupDialog.selectedField.showOnCollect : false
                        onToggled: {
                            if (metadataSetupDialog.selectedField) {
                                var fields = metadataSetupDialog.metadataFields.slice()
                                fields[metadataSetupDialog.selectedFieldIndex] =
                                    Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { showOnCollect: checked })
                                metadataSetupDialog.metadataFields = fields
                            }
                        }
                    }

                    Switch {
                        text: "Show on Live"
                        checked: metadataSetupDialog.selectedField
                                 ? metadataSetupDialog.selectedField.showOnLive : false
                        onToggled: {
                            if (metadataSetupDialog.selectedField) {
                                var fields = metadataSetupDialog.metadataFields.slice()
                                fields[metadataSetupDialog.selectedFieldIndex] =
                                    Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex], { showOnLive: checked })
                                metadataSetupDialog.metadataFields = fields
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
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
                    metadataSetupDialog.close()
                }
            }

            Button {
                text: "Apply"
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    applied()
                    metadataSetupDialog.close()
                }
            }
        }
    }

    // --- List Editor Dialog ---
    Popup {
        id: listEditorDialog
        modal: true
        dim: true
        anchors.centerIn: parent
        width: Math.min(metadataSetupDialog.width - 48, 480)
        height: Math.min(metadataSetupDialog.height - 48, 500)
        padding: 0
        closePolicy: Popup.CloseOnEscape

        property var listItems: []  // [{label, color}]
        property int selectedItemIndex: -1

        readonly property var defaultColors: [
            "#4fc3f7", "#ff7043", "#66bb6a", "#ab47bc", "#ffca28",
            "#26c6da", "#ef5350", "#8d6e63", "#78909c", "#ec407a"
        ]

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 10

            // Header
            Label {
                text: "Configure List Items"
                font.pixelSize: 20
                font.bold: true
            }

            // Toolbar
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Button {
                    text: "+ Add Item"
                    implicitHeight: 36
                    Material.background: "#1976D2"
                    Material.foreground: "#fff"
                    onClicked: {
                        var items = listEditorDialog.listItems.slice()
                        var colorIdx = items.length % listEditorDialog.defaultColors.length
                        items.push({ label: "Item " + (items.length + 1), color: listEditorDialog.defaultColors[colorIdx] })
                        listEditorDialog.listItems = items
                        listEditorDialog.selectedItemIndex = items.length - 1
                    }
                }

                Button {
                    text: "Remove"
                    implicitHeight: 36
                    flat: true
                    Material.foreground: "#f44336"
                    enabled: listEditorDialog.selectedItemIndex >= 0
                    onClicked: {
                        var items = listEditorDialog.listItems.slice()
                        items.splice(listEditorDialog.selectedItemIndex, 1)
                        listEditorDialog.listItems = items
                        if (listEditorDialog.selectedItemIndex >= items.length)
                            listEditorDialog.selectedItemIndex = items.length - 1
                    }
                }

                Item { Layout.fillWidth: true }

                Button {
                    text: "\u2191"
                    implicitHeight: 36
                    implicitWidth: 40
                    flat: true
                    enabled: listEditorDialog.selectedItemIndex > 0
                    onClicked: {
                        var idx = listEditorDialog.selectedItemIndex
                        var items = listEditorDialog.listItems.slice()
                        var tmp = items[idx]
                        items[idx] = items[idx - 1]
                        items[idx - 1] = tmp
                        listEditorDialog.listItems = items
                        listEditorDialog.selectedItemIndex = idx - 1
                    }
                }

                Button {
                    text: "\u2193"
                    implicitHeight: 36
                    implicitWidth: 40
                    flat: true
                    enabled: listEditorDialog.selectedItemIndex >= 0
                             && listEditorDialog.selectedItemIndex < listEditorDialog.listItems.length - 1
                    onClicked: {
                        var idx = listEditorDialog.selectedItemIndex
                        var items = listEditorDialog.listItems.slice()
                        var tmp = items[idx]
                        items[idx] = items[idx + 1]
                        items[idx + 1] = tmp
                        listEditorDialog.listItems = items
                        listEditorDialog.selectedItemIndex = idx + 1
                    }
                }
            }

            // Item list
            ListView {
                id: listItemsView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: listEditorDialog.listItems.length
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 12 }

                delegate: Rectangle {
                    required property int index

                    width: listItemsView.width - 12
                    height: 40
                    radius: 4
                    color: listEditorDialog.selectedItemIndex === index
                           ? Qt.rgba(1, 1, 1, 0.1) : "transparent"

                    MouseArea {
                        anchors.fill: parent
                        onClicked: listEditorDialog.selectedItemIndex = index
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8

                        // Color nib
                        Rectangle {
                            width: 20
                            height: 20
                            radius: 10
                            color: listEditorDialog.listItems[index].color || "#888"
                            border.color: Qt.lighter(listEditorDialog.listItems[index].color || "#888", 1.3)
                            border.width: 1

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    listEditorDialog.selectedItemIndex = index
                                    colorPickerPopup.targetIndex = index
                                    colorPickerPopup.open()
                                }
                            }
                        }

                        // Editable label
                        TextField {
                            Layout.fillWidth: true
                            implicitHeight: 36
                            font.pixelSize: 13
                            text: listEditorDialog.listItems[index].label
                            onTextEdited: {
                                var items = listEditorDialog.listItems.slice()
                                items[index] = Object.assign({}, items[index], { label: text })
                                listEditorDialog.listItems = items
                            }
                        }

                        // Order number
                        Label {
                            text: (index + 1).toString()
                            font.pixelSize: 11
                            opacity: 0.4
                            Layout.preferredWidth: 20
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    text: "No items. Click + Add Item."
                    opacity: 0.3
                    font.pixelSize: 13
                    visible: listItemsView.count === 0
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Item { Layout.fillWidth: true }

                Button {
                    text: "Cancel"
                    flat: true
                    implicitHeight: 44
                    onClicked: listEditorDialog.close()
                }

                Button {
                    text: "Save"
                    implicitHeight: 44
                    Material.background: "#1976D2"
                    Material.foreground: "#fff"
                    onClicked: {
                        // Write list items back to the selected metadata field
                        if (metadataSetupDialog.selectedField) {
                            var fields = metadataSetupDialog.metadataFields.slice()
                            fields[metadataSetupDialog.selectedFieldIndex] =
                                Object.assign({}, fields[metadataSetupDialog.selectedFieldIndex],
                                              { listItems: listEditorDialog.listItems.slice() })
                            metadataSetupDialog.metadataFields = fields
                        }
                        listEditorDialog.close()
                    }
                }
            }
        }

        onOpened: {
            selectedItemIndex = -1
        }

        // Color picker popup
        Popup {
            id: colorPickerPopup
            modal: true
            dim: false
            anchors.centerIn: parent
            width: 240
            padding: 12
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

            property int targetIndex: -1

            background: Rectangle {
                color: Material.dialogColor
                border.color: Material.dividerColor
                radius: 8
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                Label {
                    text: "Pick Color"
                    font.pixelSize: 14
                    font.bold: true
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 5
                    rowSpacing: 6
                    columnSpacing: 6

                    Repeater {
                        model: [
                            "#f44336", "#e91e63", "#9c27b0", "#673ab7", "#3f51b5",
                            "#2196f3", "#03a9f4", "#00bcd4", "#009688", "#4caf50",
                            "#8bc34a", "#cddc39", "#ffeb3b", "#ffc107", "#ff9800",
                            "#ff5722", "#795548", "#9e9e9e", "#607d8b", "#000000"
                        ]

                        Rectangle {
                            width: 36
                            height: 36
                            radius: 18
                            color: modelData
                            border.color: Qt.lighter(modelData, 1.4)
                            border.width: 2

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (colorPickerPopup.targetIndex >= 0) {
                                        var items = listEditorDialog.listItems.slice()
                                        items[colorPickerPopup.targetIndex] =
                                            Object.assign({}, items[colorPickerPopup.targetIndex], { color: modelData })
                                        listEditorDialog.listItems = items
                                    }
                                    colorPickerPopup.close()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    onOpened: {
        selectedFieldIndex = -1
        if (metadataFields.length === 0) {
            metadataFields = [
                { name: "Sample Name", dataType: "String", autoCount: false, countFormat: "",
                  prefix: "", suffix: "", showOnCollect: true, showOnLive: true, listItems: [] },
                { name: "Sample Number", dataType: "Integer", autoCount: true, countFormat: "%04d",
                  prefix: "SN-", suffix: "", showOnCollect: true, showOnLive: true, listItems: [] }
            ]
        }
    }
}
