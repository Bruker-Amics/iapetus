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
    width: Math.min(parent ? Math.max(200, parent.width - 32) : 820, 820)
    padding: 12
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
    readonly property real keyHeight: 44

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
        property string keyText: ""
        property string bgColor: "#333333"
        property string pressedColor: "#555555"
        property real fontSize: 16
        signal keyClicked()

        height: keyboard.keyHeight
        radius: 4
        color: keyMouseArea.pressed ? pressedColor : bgColor
        border.color: "#444444"

        Label {
            anchors.centerIn: parent
            text: keyBtn.keyText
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
        spacing: 6

        // Header: prompt + close button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: keyboard.promptText
                font.pixelSize: 13
                opacity: 0.7
                Layout.fillWidth: true
            }

            Button {
                text: "\u2715"
                flat: true
                implicitWidth: 36
                implicitHeight: 36
                font.pixelSize: 16
                onClicked: {
                    keyboard.rejected()
                    keyboard.close()
                }
            }
        }

        // Text field + clear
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

            KeyButton {
                Layout.preferredWidth: 48
                keyText: "\u232B"
                fontSize: 18
                onKeyClicked: {
                    inputField.text = ""
                    inputField.forceActiveFocus()
                }
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Material.dividerColor
        }

        // Keyboard rows -- each Row uses Layout.fillWidth and keys use
        // proportional widths based on the Row's actual width.

        // Row 0: Number row + Backspace
        Row {
            id: row0Row
            spacing: keyboard.keySpacing
            Layout.fillWidth: true

            property real unitW: Math.max(8, (width - 14 * keySpacing) / 15)

            Repeater {
                model: keyboard.row0
                KeyButton {
                    required property var modelData
                    width: row0Row.unitW
                    keyText: keyboard.upperCase ? modelData[1] : modelData[0]
                    onKeyClicked: keyboard._appendChar(keyText)
                }
            }

            KeyButton {
                width: row0Row.unitW * 2 + keyboard.keySpacing
                keyText: "\u232B"
                fontSize: 20
                onKeyClicked: keyboard._backspace()
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onPressAndHold: inputField.text = ""
                }
            }
        }

        // Row 1: Tab + QWERTYUIOP[]\
        Row {
            id: row1Row
            spacing: keyboard.keySpacing
            Layout.fillWidth: true

            property real unitW: Math.max(8, (width - 14 * keySpacing) / 15)

            KeyButton {
                width: row1Row.unitW * 1.5
                keyText: "Tab"
                fontSize: 13
                onKeyClicked: keyboard._appendChar("\t")
            }

            Repeater {
                model: keyboard.row1
                KeyButton {
                    required property var modelData
                    width: row1Row.unitW
                    keyText: keyboard.upperCase ? modelData[1] : modelData[0]
                    onKeyClicked: keyboard._appendChar(keyText)
                }
            }
        }

        // Row 2: Caps + ASDFGHJKL;' + Enter
        Row {
            id: row2Row
            spacing: keyboard.keySpacing
            Layout.fillWidth: true

            property real unitW: Math.max(8, (width - 12 * keySpacing) / 14.7)

            KeyButton {
                width: row2Row.unitW * 1.7
                keyText: "Caps"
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
                    width: row2Row.unitW
                    keyText: keyboard.upperCase ? modelData[1] : modelData[0]
                    onKeyClicked: keyboard._appendChar(keyText)
                }
            }

            KeyButton {
                width: Math.max(8, row2Row.width - row2Row.unitW * 12.7 - 12 * keyboard.keySpacing)
                keyText: "\u21B5"
                fontSize: 20
                bgColor: "#4CAF50"
                pressedColor: "#388E3C"
                onKeyClicked: {
                    keyboard.accepted(inputField.text)
                    keyboard.close()
                }
            }
        }

        // Row 3: Shift + ZXCVBNM,./ + Shift
        Row {
            id: row3Row
            spacing: keyboard.keySpacing
            Layout.fillWidth: true

            property real unitW: Math.max(8, (width - 11 * keySpacing) / 14)

            KeyButton {
                id: leftShift
                width: row3Row.unitW * 2
                keyText: "\u21E7"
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
                    width: row3Row.unitW
                    keyText: keyboard.upperCase ? modelData[1] : modelData[0]
                    onKeyClicked: keyboard._appendChar(keyText)
                }
            }

            KeyButton {
                width: leftShift.width
                keyText: "\u21E7"
                fontSize: 20
                bgColor: leftShift.bgColor
                onKeyClicked: leftShift.keyClicked()
            }
        }

        // Row 4: Space + Cancel + OK
        RowLayout {
            Layout.fillWidth: true
            spacing: keyboard.keySpacing

            KeyButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 100  // weighted fill
                keyText: ""
                onKeyClicked: keyboard._appendChar(" ")

                Label {
                    anchors.centerIn: parent
                    text: "space"
                    font.pixelSize: 13
                    color: "#888888"
                }
            }

            KeyButton {
                Layout.preferredWidth: 80
                keyText: "Cancel"
                fontSize: 13
                onKeyClicked: {
                    keyboard.rejected()
                    keyboard.close()
                }
            }

            KeyButton {
                Layout.preferredWidth: 80
                keyText: "OK"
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
