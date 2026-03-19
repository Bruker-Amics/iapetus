import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// OnScreenKeyboard.qml -- Full QWERTY on-screen keyboard with built-in text entry field.
// Designed for industrial touchscreen use with work gloves. Standard keyboard layout
// with number row, all punctuation via shift, caps lock, and dedicated special keys.

Popup {
    id: keyboard
    modal: true
    dim: true
    anchors.centerIn: parent
    width: Math.min(parent ? parent.width - 32 : 820, 820)
    padding: 0
    closePolicy: Popup.CloseOnEscape

    property Item targetField: null
    property string displayText: ""
    property string promptText: "Enter text"

    signal accepted(string text)
    signal rejected()

    // Keyboard state
    property bool shifted: false
    property bool capsLock: false

    readonly property bool upperCase: shifted || capsLock

    // Key dimensions
    readonly property real keySpacing: 3
    readonly property real keyHeight: 46
    readonly property real keyboardMargin: 8
    readonly property real availableWidth: width - keyboardMargin * 2

    // Standard QWERTY layout: [normal, shifted] pairs
    readonly property var row0: [
        ["`","~"], ["1","!"], ["2","@"], ["3","#"], ["4","$"], ["5","%"],
        ["6","^"], ["7","&"], ["8","*"], ["9","("], ["0",")"], ["-","_"], ["=","+"]
    ]
    readonly property var row1: [
        ["q","Q"], ["w","W"], ["e","E"], ["r","R"], ["t","T"], ["y","Y"],
        ["u","U"], ["i","I"], ["o","O"], ["p","P"], ["[","{"], ["]","}"], ["\\","|"]
    ]
    readonly property var row2: [
        ["a","A"], ["s","S"], ["d","D"], ["f","F"], ["g","G"], ["h","H"],
        ["j","J"], ["k","K"], ["l","L"], [";",":"], ["'","\""]
    ]
    readonly property var row3: [
        ["z","Z"], ["x","X"], ["c","C"], ["v","V"], ["b","B"],
        ["n","N"], ["m","M"], [",","<"], [".",">"], ["/","?"]
    ]

    background: Rectangle {
        color: Material.dialogColor
        border.color: Material.dividerColor
        radius: 8
    }

    onOpened: {
        if (targetField) {
            inputField.text = targetField.text
        } else {
            inputField.text = displayText
        }
        inputField.forceActiveFocus()
        shifted = false
        capsLock = false
    }

    function _appendChar(ch) {
        inputField.insert(inputField.cursorPosition, ch)
        if (shifted && !capsLock) {
            shifted = false
        }
    }

    function _backspace() {
        if (inputField.cursorPosition > 0) {
            var pos = inputField.cursorPosition
            inputField.text = inputField.text.substring(0, pos - 1) + inputField.text.substring(pos)
            inputField.cursorPosition = pos - 1
        }
    }

    // Reusable key component
    component KeyButton: Rectangle {
        id: keyBtn
        property string label: ""
        property real keyWidth: 48
        property string bgColor: "#333333"
        property string pressedColor: "#555555"
        property real fontSize: 16
        signal keyClicked()

        width: keyWidth
        height: keyboard.keyHeight
        radius: 4
        color: keyMouseArea.pressed ? pressedColor : bgColor
        border.color: "#444444"

        Label {
            anchors.centerIn: parent
            text: keyBtn.label
            font.pixelSize: keyBtn.fontSize
            color: "#ffffff"
        }

        MouseArea {
            id: keyMouseArea
            anchors.fill: parent
            onClicked: keyBtn.keyClicked()
        }
    }

    contentItem: ColumnLayout {
        spacing: 0

        // Prompt label + text field
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            Layout.bottomMargin: 8
            spacing: 6

            Label {
                text: keyboard.promptText
                font.pixelSize: 13
                opacity: 0.7
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                TextField {
                    id: inputField
                    Layout.fillWidth: true
                    font.pixelSize: 18
                    implicitHeight: 48
                    placeholderText: keyboard.promptText
                    selectByMouse: true

                    Keys.onReturnPressed: {
                        keyboard.accepted(inputField.text)
                        keyboard.close()
                    }
                    Keys.onEscapePressed: {
                        keyboard.rejected()
                        keyboard.close()
                    }
                }

                // Clear button
                KeyButton {
                    keyWidth: 48
                    label: "\u2715"
                    fontSize: 18
                    onKeyClicked: {
                        inputField.text = ""
                        inputField.forceActiveFocus()
                    }
                }
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Material.dividerColor
        }

        // Keyboard area
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: keyboard.keyboardMargin
            spacing: keyboard.keySpacing

            // Row 0: Number row + Backspace
            Row {
                spacing: keyboard.keySpacing
                Layout.alignment: Qt.AlignHCenter

                Repeater {
                    model: keyboard.row0
                    KeyButton {
                        required property var modelData
                        keyWidth: {
                            var n = keyboard.row0.length + 1 // +1 for backspace (2x wide)
                            return (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        }
                        label: keyboard.upperCase ? modelData[1] : modelData[0]
                        onKeyClicked: keyboard._appendChar(label)
                    }
                }

                KeyButton {
                    keyWidth: {
                        var n = keyboard.row0.length + 1
                        var unit = (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        return unit * 2 + keyboard.keySpacing
                    }
                    label: "\u232B"
                    fontSize: 20
                    onKeyClicked: keyboard._backspace()
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.NoButton
                        onPressAndHold: inputField.text = ""
                    }
                }
            }

            // Row 1: Tab + QWERTYUIOP + brackets + backslash
            Row {
                spacing: keyboard.keySpacing
                Layout.alignment: Qt.AlignHCenter

                KeyButton {
                    keyWidth: {
                        var n = keyboard.row1.length + 1
                        var unit = (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        return unit * 1.5
                    }
                    label: "Tab"
                    fontSize: 13
                    onKeyClicked: keyboard._appendChar("\t")
                }

                Repeater {
                    model: keyboard.row1
                    KeyButton {
                        required property var modelData
                        keyWidth: {
                            var n = keyboard.row1.length + 1
                            return (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        }
                        label: keyboard.upperCase ? modelData[1] : modelData[0]
                        onKeyClicked: keyboard._appendChar(label)
                    }
                }
            }

            // Row 2: Caps Lock + ASDFGHJKL + ;' + Enter
            Row {
                spacing: keyboard.keySpacing
                Layout.alignment: Qt.AlignHCenter

                KeyButton {
                    keyWidth: {
                        var n = keyboard.row2.length + 1
                        var unit = (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        return unit * 1.7
                    }
                    label: "Caps"
                    fontSize: 13
                    bgColor: keyboard.capsLock ? "#4CAF50" : "#333333"
                    onKeyClicked: {
                        keyboard.capsLock = !keyboard.capsLock
                        if (!keyboard.capsLock) keyboard.shifted = false
                    }
                }

                Repeater {
                    model: keyboard.row2
                    KeyButton {
                        required property var modelData
                        keyWidth: {
                            var n = keyboard.row2.length + 1
                            return (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        }
                        label: keyboard.upperCase ? modelData[1] : modelData[0]
                        onKeyClicked: keyboard._appendChar(label)
                    }
                }

                KeyButton {
                    keyWidth: {
                        var n = keyboard.row2.length + 1
                        var unit = (keyboard.availableWidth - (n) * keyboard.keySpacing) / (n + 1)
                        return keyboard.availableWidth - (unit * (n)) - (n) * keyboard.keySpacing
                    }
                    label: "\u21B5"
                    fontSize: 20
                    bgColor: "#4CAF50"
                    pressedColor: "#388E3C"
                    onKeyClicked: {
                        keyboard.accepted(inputField.text)
                        keyboard.close()
                    }
                }
            }

            // Row 3: Shift + ZXCVBNM + punctuation + Shift
            Row {
                spacing: keyboard.keySpacing
                Layout.alignment: Qt.AlignHCenter

                KeyButton {
                    id: leftShift
                    keyWidth: {
                        var n = keyboard.row3.length + 2
                        var unit = (keyboard.availableWidth - (n - 1) * keyboard.keySpacing) / (n + 2)
                        return unit * 2
                    }
                    label: "\u21E7"
                    fontSize: 20
                    bgColor: {
                        if (keyboard.capsLock) return "#4CAF50"
                        if (keyboard.shifted) return "#555555"
                        return "#333333"
                    }
                    onKeyClicked: {
                        if (keyboard.capsLock) {
                            keyboard.capsLock = false
                            keyboard.shifted = false
                        } else {
                            keyboard.shifted = !keyboard.shifted
                        }
                    }
                }

                Repeater {
                    model: keyboard.row3
                    KeyButton {
                        required property var modelData
                        keyWidth: {
                            var n = keyboard.row3.length + 2
                            var unit = (keyboard.availableWidth - (n - 1) * keyboard.keySpacing) / (n + 2)
                            return unit
                        }
                        label: keyboard.upperCase ? modelData[1] : modelData[0]
                        onKeyClicked: keyboard._appendChar(label)
                    }
                }

                KeyButton {
                    keyWidth: leftShift.keyWidth
                    label: "\u21E7"
                    fontSize: 20
                    bgColor: leftShift.bgColor
                    onKeyClicked: leftShift.keyClicked()
                }
            }

            // Row 4: Space bar row
            Row {
                spacing: keyboard.keySpacing
                Layout.alignment: Qt.AlignHCenter

                KeyButton {
                    keyWidth: keyboard.availableWidth * 0.7
                    label: ""
                    onKeyClicked: keyboard._appendChar(" ")

                    Label {
                        anchors.centerIn: parent
                        text: "space"
                        font.pixelSize: 13
                        color: "#888888"
                    }
                }

                KeyButton {
                    keyWidth: (keyboard.availableWidth * 0.3 - keyboard.keySpacing * 2) / 2
                    label: "Cancel"
                    fontSize: 13
                    onKeyClicked: {
                        keyboard.rejected()
                        keyboard.close()
                    }
                }

                KeyButton {
                    keyWidth: (keyboard.availableWidth * 0.3 - keyboard.keySpacing * 2) / 2
                    label: "OK"
                    fontSize: 14
                    bgColor: "#4CAF50"
                    pressedColor: "#388E3C"
                    onKeyClicked: {
                        keyboard.accepted(inputField.text)
                        keyboard.close()
                    }
                }
            }
        }
    }
}
