import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// SpecificationSetupDialog.qml -- Specification source selection, local spec editor, and averaging setup.

Popup {
    id: dialog
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min((parent ? parent.width : 800) - 64, 720)
    height: Math.min((parent ? parent.height : 900) - 64, 800)
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    // --- Specification properties ---
    property string specSource: "xmet"  // "xmet", "gaia", "local"
    property var specificationLibrary: []
    property int selectedSpecIndex: -1
    property var currentSpec: selectedSpecIndex >= 0 && selectedSpecIndex < specificationLibrary.length
                              ? specificationLibrary[selectedSpecIndex] : null

    // --- Averaging properties ---
    property string avgMode: "instrument"  // "instrument", "local"
    property int numMeasurements: 3
    property string avgMethod: "Mean"
    property bool discardOutliers: false
    property real outlierThreshold: 2.0
    property bool autoRepeat: false
    property int maxRepeats: 3
    property int multiCollectCount: 1

    // --- Tab state ---
    property int activeTab: 0  // 0 = Specification, 1 = Averaging

    // --- Element table selection ---
    property int selectedElementIndex: -1

    signal applied()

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
            text: "Specification / Averaging"
            font.pixelSize: 24
            font.bold: true
            Layout.fillWidth: true
        }

        // Tab selector (toggle button style, equal width)
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Button {
                text: "Specification"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 44
                flat: dialog.activeTab !== 0
                Material.background: dialog.activeTab === 0 ? "#1976D2" : "transparent"
                Material.foreground: dialog.activeTab === 0 ? "#ffffff" : undefined
                onClicked: dialog.activeTab = 0
            }

            Button {
                text: "Averaging"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 44
                flat: dialog.activeTab !== 1
                Material.background: dialog.activeTab === 1 ? "#1976D2" : "transparent"
                Material.foreground: dialog.activeTab === 1 ? "#ffffff" : undefined
                onClicked: dialog.activeTab = 1
            }
        }

        // --- Section 1: Specification Setup ---
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: dialog.activeTab === 0
            contentWidth: availableWidth
            clip: true

        ColumnLayout {
            width: parent.width
            spacing: 12

            // Source selection
            Label {
                text: "Specification Source"
                font.pixelSize: 14
                font.bold: true
            }

            RadioButton {
                text: "Use X-MET Specification"
                checked: dialog.specSource === "xmet"
                onClicked: dialog.specSource = "xmet"
            }

            RadioButton {
                text: "Use Gaia Specification"
                checked: dialog.specSource === "gaia"
                onClicked: dialog.specSource = "gaia"
            }

            RadioButton {
                text: "Use Local Specification"
                checked: dialog.specSource === "local"
                onClicked: dialog.specSource = "local"
            }

            Label {
                text: "Local specifications support elemental ranges only (no grade match)."
                font.pixelSize: 12
                opacity: 0.5
                visible: dialog.specSource === "local"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // Specification library (enabled only for local)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                enabled: dialog.specSource === "local"
                opacity: dialog.specSource === "local" ? 1.0 : 0.4

                // Library selector row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ComboBox {
                        id: specCombo
                        Layout.fillWidth: true
                        implicitHeight: 44
                        model: {
                            var names = []
                            for (var i = 0; i < dialog.specificationLibrary.length; i++)
                                names.push(dialog.specificationLibrary[i].name)
                            return names
                        }
                        currentIndex: dialog.selectedSpecIndex
                        onCurrentIndexChanged: dialog.selectedSpecIndex = currentIndex
                    }

                    Button {
                        text: "Add New"
                        implicitHeight: 44
                        flat: true
                        onClicked: addSpecPopup.open()
                    }

                    Button {
                        text: "Duplicate"
                        implicitHeight: 44
                        flat: true
                        enabled: dialog.currentSpec !== null
                        onClicked: {
                            if (!dialog.currentSpec) return
                            var copy = JSON.parse(JSON.stringify(dialog.currentSpec))
                            copy.name = copy.name + " (Copy)"
                            var lib = dialog.specificationLibrary.slice()
                            lib.push(copy)
                            dialog.specificationLibrary = lib
                            dialog.selectedSpecIndex = lib.length - 1
                        }
                    }

                    Button {
                        text: "Remove"
                        implicitHeight: 44
                        flat: true
                        Material.foreground: "#f44336"
                        enabled: dialog.currentSpec !== null
                        onClicked: {
                            var lib = dialog.specificationLibrary.slice()
                            lib.splice(dialog.selectedSpecIndex, 1)
                            dialog.specificationLibrary = lib
                            dialog.selectedSpecIndex = lib.length > 0 ? 0 : -1
                        }
                    }
                }

                // Element table header
                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    color: Qt.rgba(1, 1, 1, 0.05)
                    radius: 4
                    visible: dialog.currentSpec !== null

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Label {
                            text: "Element"
                            font.pixelSize: 12
                            font.bold: true
                            opacity: 0.7
                            Layout.preferredWidth: 80
                        }
                        Label {
                            text: "Min (Wt%)"
                            font.pixelSize: 12
                            font.bold: true
                            opacity: 0.7
                            Layout.fillWidth: true
                        }
                        Label {
                            text: "Max (Wt%)"
                            font.pixelSize: 12
                            font.bold: true
                            opacity: 0.7
                            Layout.fillWidth: true
                        }
                    }
                }

                // Element rows
                ListView {
                    id: elementListView
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(200, Math.min(contentHeight, 400))
                    clip: true
                    visible: dialog.currentSpec !== null
                    model: dialog.currentSpec ? dialog.currentSpec.elements : []

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 16
                    }

                    delegate: Rectangle {
                        width: elementListView.width
                        height: 44
                        color: dialog.selectedElementIndex === index
                               ? Qt.rgba(1, 1, 1, 0.1)
                               : (index % 2 === 0 ? "transparent" : Qt.rgba(1, 1, 1, 0.02))
                        radius: 4

                        MouseArea {
                            anchors.fill: parent
                            onClicked: dialog.selectedElementIndex = index
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            Label {
                                text: modelData.symbol
                                font.pixelSize: 14
                                font.bold: true
                                Layout.preferredWidth: 80
                            }

                            TextField {
                                text: modelData.min.toFixed(2)
                                Layout.fillWidth: true
                                implicitHeight: 44
                                horizontalAlignment: TextInput.AlignRight
                                validator: DoubleValidator { bottom: 0.0; top: 100.0; decimals: 3 }
                                onEditingFinished: {
                                    var lib = dialog.specificationLibrary.slice()
                                    var spec = JSON.parse(JSON.stringify(lib[dialog.selectedSpecIndex]))
                                    spec.elements[index].min = parseFloat(text)
                                    lib[dialog.selectedSpecIndex] = spec
                                    dialog.specificationLibrary = lib
                                }
                            }

                            TextField {
                                text: modelData.max.toFixed(2)
                                Layout.fillWidth: true
                                implicitHeight: 44
                                horizontalAlignment: TextInput.AlignRight
                                validator: DoubleValidator { bottom: 0.0; top: 100.0; decimals: 3 }
                                onEditingFinished: {
                                    var lib = dialog.specificationLibrary.slice()
                                    var spec = JSON.parse(JSON.stringify(lib[dialog.selectedSpecIndex]))
                                    spec.elements[index].max = parseFloat(text)
                                    lib[dialog.selectedSpecIndex] = spec
                                    dialog.specificationLibrary = lib
                                }
                            }
                        }
                    }
                }

                // Element action buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: dialog.currentSpec !== null

                    Button {
                        text: "Add Element"
                        implicitHeight: 44
                        flat: true
                        onClicked: addElementPopup.open()
                    }

                    Button {
                        text: "Remove Element"
                        implicitHeight: 44
                        flat: true
                        Material.foreground: "#f44336"
                        enabled: dialog.selectedElementIndex >= 0
                                 && dialog.currentSpec !== null
                                 && dialog.selectedElementIndex < dialog.currentSpec.elements.length
                        onClicked: {
                            var lib = dialog.specificationLibrary.slice()
                            var spec = JSON.parse(JSON.stringify(lib[dialog.selectedSpecIndex]))
                            spec.elements.splice(dialog.selectedElementIndex, 1)
                            lib[dialog.selectedSpecIndex] = spec
                            dialog.specificationLibrary = lib
                            dialog.selectedElementIndex = -1
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // Placeholder when no spec selected
                Label {
                    text: "Select or create a specification to edit element ranges."
                    font.pixelSize: 14
                    opacity: 0.5
                    visible: dialog.currentSpec === null
                    Layout.fillWidth: true
                    Layout.preferredHeight: 60
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                }
            }
        }
        }  // ScrollView (Specification)

        // --- Section 2: Averaging Setup ---
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: dialog.activeTab === 1
            contentWidth: availableWidth
            clip: true

        ColumnLayout {
            width: parent.width
            spacing: 12

            Label {
                text: "Averaging Mode"
                font.pixelSize: 14
                font.bold: true
            }

            RadioButton {
                text: "Instrument Averaging"
                checked: dialog.avgMode === "instrument"
                onClicked: dialog.avgMode = "instrument"
            }

            RadioButton {
                text: "Local Averaging"
                checked: dialog.avgMode === "local"
                onClicked: dialog.avgMode = "local"
            }

            // Instrument averaging controls
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12
                visible: dialog.avgMode === "instrument"

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Label {
                        text: "Multi-Collect Count"
                        font.pixelSize: 14
                        Layout.fillWidth: true
                    }

                    SpinBox {
                        id: multiCollectSpin
                        from: 1
                        to: 10
                        value: dialog.multiCollectCount
                        implicitHeight: 44
                        onValueChanged: dialog.multiCollectCount = value
                    }
                }

                Label {
                    text: "Averaging is performed by the X-MET8000 firmware."
                    font.pixelSize: 12
                    opacity: 0.5
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            // Local averaging controls
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12
                visible: dialog.avgMode === "local"

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Label {
                        text: "Number of Measurements"
                        font.pixelSize: 14
                        Layout.fillWidth: true
                    }

                    SpinBox {
                        id: numMeasSpin
                        from: 2
                        to: 20
                        value: dialog.numMeasurements
                        implicitHeight: 44
                        onValueChanged: dialog.numMeasurements = value
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Label {
                        text: "Averaging Method"
                        font.pixelSize: 14
                        Layout.fillWidth: true
                    }

                    ComboBox {
                        id: avgMethodCombo
                        model: ["Mean", "Weighted Mean", "Median"]
                        implicitHeight: 44
                        implicitWidth: 180
                        currentIndex: model.indexOf(dialog.avgMethod)
                        onCurrentTextChanged: dialog.avgMethod = currentText
                    }
                }

                // Discard outliers
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Switch {
                        id: outlierSwitch
                        text: "Discard Outliers"
                        checked: dialog.discardOutliers
                        onCheckedChanged: dialog.discardOutliers = checked
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        text: "Threshold (\u03C3)"
                        font.pixelSize: 14
                        visible: outlierSwitch.checked
                    }

                    SpinBox {
                        id: outlierSpin
                        from: 10   // represents 1.0
                        to: 50     // represents 5.0
                        stepSize: 5 // represents 0.5
                        value: dialog.outlierThreshold * 10
                        implicitHeight: 44
                        visible: outlierSwitch.checked
                        onValueChanged: dialog.outlierThreshold = value / 10.0

                        property int decimals: 1

                        textFromValue: function(value, locale) {
                            return (value / 10.0).toFixed(decimals)
                        }

                        valueFromText: function(text, locale) {
                            return Math.round(parseFloat(text) * 10)
                        }
                    }
                }

                // Auto-repeat on fail
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Switch {
                        id: autoRepeatSwitch
                        text: "Auto-repeat on Fail"
                        checked: dialog.autoRepeat
                        onCheckedChanged: dialog.autoRepeat = checked
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        text: "Max Repeats"
                        font.pixelSize: 14
                        visible: autoRepeatSwitch.checked
                    }

                    SpinBox {
                        id: maxRepeatsSpin
                        from: 1
                        to: 10
                        value: dialog.maxRepeats
                        implicitHeight: 44
                        visible: autoRepeatSwitch.checked
                        enabled: autoRepeatSwitch.checked
                        onValueChanged: dialog.maxRepeats = value
                    }
                }
            }

        }
        }  // ScrollView (Averaging)

        // Footer
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Button {
                text: "Cancel"
                Layout.fillWidth: true
                implicitHeight: 48
                flat: true
                onClicked: dialog.close()
            }

            Button {
                text: "Apply"
                Layout.fillWidth: true
                implicitHeight: 48
                Material.background: "#1976D2"
                Material.foreground: "#ffffff"
                onClicked: {
                    applied()
                    dialog.close()
                }
            }
        }
    }

    // --- Add Specification Popup ---
    Popup {
        id: addSpecPopup
        modal: true
        dim: true
        anchors.centerIn: parent
        width: 340
        padding: 0

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                text: "New Specification"
                font.pixelSize: 20
                font.bold: true
            }

            TextField {
                id: newSpecName
                placeholderText: "Specification name"
                Layout.fillWidth: true
                implicitHeight: 44
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Button {
                    text: "Cancel"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    flat: true
                    onClicked: addSpecPopup.close()
                }

                Button {
                    text: "Create"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    Material.background: "#1976D2"
                    Material.foreground: "#ffffff"
                    enabled: newSpecName.text.length > 0
                    onClicked: {
                        var lib = dialog.specificationLibrary.slice()
                        lib.push({ name: newSpecName.text, elements: [] })
                        dialog.specificationLibrary = lib
                        dialog.selectedSpecIndex = lib.length - 1
                        addSpecPopup.close()
                    }
                }
            }
        }

        onOpened: {
            newSpecName.text = ""
            newSpecName.forceActiveFocus()
        }
    }

    // --- Add Element Popup ---
    Popup {
        id: addElementPopup
        modal: true
        dim: true
        anchors.centerIn: parent
        width: 340
        padding: 0

        background: Rectangle {
            color: Material.dialogColor
            border.color: Material.dividerColor
            radius: 8
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            Label {
                text: "Add Element"
                font.pixelSize: 20
                font.bold: true
            }

            TextField {
                id: newElementSymbol
                placeholderText: "Element symbol (e.g. Fe, Cr, Ni)"
                Layout.fillWidth: true
                implicitHeight: 44
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Button {
                    text: "Cancel"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    flat: true
                    onClicked: addElementPopup.close()
                }

                Button {
                    text: "Add"
                    Layout.fillWidth: true
                    implicitHeight: 48
                    Material.background: "#1976D2"
                    Material.foreground: "#ffffff"
                    enabled: newElementSymbol.text.length > 0
                    onClicked: {
                        var lib = dialog.specificationLibrary.slice()
                        var spec = JSON.parse(JSON.stringify(lib[dialog.selectedSpecIndex]))
                        spec.elements.push({ symbol: newElementSymbol.text, min: 0.0, max: 0.0 })
                        lib[dialog.selectedSpecIndex] = spec
                        dialog.specificationLibrary = lib
                        addElementPopup.close()
                    }
                }
            }
        }

        onOpened: {
            newElementSymbol.text = ""
            newElementSymbol.forceActiveFocus()
        }
    }

    onOpened: {
        activeTab = 0
        selectedElementIndex = -1
        if (specificationLibrary.length === 0) {
            specificationLibrary = [
                { name: "SS 316 Limits", elements: [
                    { symbol: "Cr", min: 16.0, max: 18.0 },
                    { symbol: "Ni", min: 10.0, max: 14.0 },
                    { symbol: "Mo", min: 2.0, max: 3.0 },
                    { symbol: "Mn", min: 0.0, max: 2.0 },
                    { symbol: "Si", min: 0.0, max: 0.75 }
                ]},
                { name: "Brass Limits", elements: [
                    { symbol: "Cu", min: 60.0, max: 65.0 },
                    { symbol: "Zn", min: 35.0, max: 40.0 },
                    { symbol: "Pb", min: 0.0, max: 0.5 }
                ]}
            ]
        }
    }
}
