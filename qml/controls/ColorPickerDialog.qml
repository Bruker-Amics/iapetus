import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// ColorPickerDialog.qml -- Color wheel picker. Touch/glove-friendly.
// Single hue ring, saturation slider, tap center circle to confirm.
// No OK/Cancel buttons. Pure QML, cross-platform.

Popup {
    id: colorPicker
    modal: true
    dim: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    width: 380
    height: 620
    padding: 16

    property color selectedColor: "#4fc3f7"

    // HSV state
    property real _hue: 0.5
    property real _sat: 1.0
    property real _val: 0.9

    signal colorConfirmed(color pickedColor)

    onAboutToShow: {
        var r = selectedColor.r, g = selectedColor.g, b = selectedColor.b
        var max = Math.max(r, g, b), min = Math.min(r, g, b)
        var d = max - min
        _val = max
        _sat = max === 0 ? 0 : d / max
        if (d === 0) _hue = 0
        else if (max === r) _hue = ((g - b) / d + 6) % 6 / 6
        else if (max === g) _hue = ((b - r) / d + 2) / 6
        else _hue = ((r - g) / d + 4) / 6
    }

    function hsvToColor(h, s, v) {
        var c = v * s, x = c * (1 - Math.abs((h * 6) % 2 - 1)), m = v - c
        var r, g, b, hi = Math.floor(h * 6) % 6
        switch (hi) {
        case 0: r=c;g=x;b=0;break; case 1: r=x;g=c;b=0;break
        case 2: r=0;g=c;b=x;break; case 3: r=0;g=x;b=c;break
        case 4: r=x;g=0;b=c;break; default:r=c;g=0;b=x;break
        }
        return Qt.rgba(r+m,g+m,b+m,1)
    }

    readonly property color currentColor: hsvToColor(_hue, _sat, _val)

    background: Rectangle {
        color: Material.dialogColor
        radius: 12
        border.color: Material.dividerColor
    }

    contentItem: ColumnLayout {
        spacing: 12

        // Color wheel + center preview
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: width
            Layout.maximumHeight: 300
            Layout.maximumWidth: 300
            Layout.alignment: Qt.AlignHCenter

            readonly property real centerX: width / 2
            readonly property real centerY: height / 2
            readonly property real outerRadius: width / 2
            readonly property real innerRadius: width / 2 - 40
            readonly property real ringWidth: 40

            // Hue ring rendered with canvas
            Canvas {
                id: wheelCanvas
                anchors.fill: parent

                onPaint: {
                    var ctx = getContext("2d")
                    var cx = width / 2, cy = height / 2
                    var outer = cx, inner = cx - 40
                    ctx.clearRect(0, 0, width, height)

                    // Draw hue ring as segments
                    var segments = 360
                    for (var i = 0; i < segments; i++) {
                        var angle1 = (i / segments) * 2 * Math.PI - Math.PI / 2
                        var angle2 = ((i + 1.5) / segments) * 2 * Math.PI - Math.PI / 2
                        var hue = i / segments

                        ctx.beginPath()
                        ctx.arc(cx, cy, outer, angle1, angle2, false)
                        ctx.arc(cx, cy, inner, angle2, angle1, true)
                        ctx.closePath()

                        ctx.fillStyle = colorPicker.hsvToColor(hue, 1.0, 1.0).toString()
                        ctx.fill()
                    }
                }

                Component.onCompleted: requestPaint()
            }

            // Hue selector dot on the ring
            Rectangle {
                id: hueDot
                width: 24
                height: 24
                radius: 12
                color: colorPicker.hsvToColor(colorPicker._hue, 1.0, 1.0)
                border.color: "#ffffff"
                border.width: 3

                property real angle: colorPicker._hue * 2 * Math.PI - Math.PI / 2
                property real ringMid: (parent.outerRadius + parent.innerRadius) / 2
                x: parent.centerX + ringMid * Math.cos(angle) - width / 2
                y: parent.centerY + ringMid * Math.sin(angle) - height / 2

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 10
                    color: "transparent"
                    border.color: "#000000"
                    border.width: 1
                }
            }

            // Ring mouse area
            MouseArea {
                anchors.fill: parent
                onPressed: function(mouse) { updateHue(mouse) }
                onPositionChanged: function(mouse) { updateHue(mouse) }

                function updateHue(mouse) {
                    var dx = mouse.x - parent.centerX
                    var dy = mouse.y - parent.centerY
                    var dist = Math.sqrt(dx * dx + dy * dy)

                    // Only respond in the ring area
                    if (dist >= parent.innerRadius - 10 && dist <= parent.outerRadius + 10) {
                        var angle = Math.atan2(dy, dx) + Math.PI / 2
                        if (angle < 0) angle += 2 * Math.PI
                        colorPicker._hue = angle / (2 * Math.PI)
                    }
                }
            }

            // Center circle: shows selected color, tap to confirm
            Rectangle {
                anchors.centerIn: parent
                width: parent.innerRadius * 2 - 20
                height: width
                radius: width / 2
                color: colorPicker.currentColor
                border.color: centerArea.containsMouse ? "#ffffff" : Qt.rgba(1,1,1,0.2)
                border.width: centerArea.containsMouse ? 3 : 1

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "\u2714"
                        font.pixelSize: 32
                        color: colorPicker._val < 0.5 ? "#ffffff" : "#000000"
                        opacity: centerArea.containsMouse ? 1.0 : 0.4
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: colorPicker.currentColor.toString().toUpperCase()
                        font.pixelSize: 11
                        font.family: "monospace"
                        color: colorPicker._val < 0.5 ? "#ffffff" : "#000000"
                        opacity: 0.7
                    }
                }

                MouseArea {
                    id: centerArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        colorPicker.selectedColor = colorPicker.currentColor
                        colorPicker.colorConfirmed(colorPicker.currentColor)
                        colorPicker.close()
                    }
                }
            }
        }

        // Saturation slider
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "Saturation"; font.pixelSize: 12; opacity: 0.6; Layout.preferredWidth: 70 }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                radius: 16

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: colorPicker.hsvToColor(colorPicker._hue, 0.0, colorPicker._val) }
                    GradientStop { position: 1.0; color: colorPicker.hsvToColor(colorPicker._hue, 1.0, colorPicker._val) }
                }

                Rectangle {
                    x: colorPicker._sat * (parent.width - width)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20; height: 32; radius: 10
                    color: colorPicker.currentColor
                    border.color: "#ffffff"; border.width: 2
                    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 8; color: "transparent"; border.color: "#000"; border.width: 1 }
                }

                MouseArea {
                    anchors.fill: parent
                    onPressed: function(mouse) { colorPicker._sat = Math.max(0, Math.min(1, mouse.x / width)) }
                    onPositionChanged: function(mouse) { colorPicker._sat = Math.max(0, Math.min(1, mouse.x / width)) }
                }
            }
        }

        // Brightness slider
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label { text: "Brightness"; font.pixelSize: 12; opacity: 0.6; Layout.preferredWidth: 70 }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                radius: 16

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#000000" }
                    GradientStop { position: 1.0; color: colorPicker.hsvToColor(colorPicker._hue, colorPicker._sat, 1.0) }
                }

                Rectangle {
                    x: colorPicker._val * (parent.width - width)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20; height: 32; radius: 10
                    color: colorPicker.currentColor
                    border.color: "#ffffff"; border.width: 2
                    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 8; color: "transparent"; border.color: "#000"; border.width: 1 }
                }

                MouseArea {
                    anchors.fill: parent
                    onPressed: function(mouse) { colorPicker._val = Math.max(0, Math.min(1, mouse.x / width)) }
                    onPositionChanged: function(mouse) { colorPicker._val = Math.max(0, Math.min(1, mouse.x / width)) }
                }
            }
        }

        // Quick pick swatches
        Label { text: "Quick pick:"; font.pixelSize: 12; opacity: 0.4 }

        Grid {
            Layout.fillWidth: true
            columns: 10
            spacing: 4

            Repeater {
                model: [
                    "#f44336","#e91e63","#9c27b0","#673ab7","#3f51b5",
                    "#2196f3","#03a9f4","#00bcd4","#009688","#4caf50",
                    "#8bc34a","#cddc39","#ffeb3b","#ffc107","#ff9800",
                    "#ff5722","#795548","#9e9e9e","#607d8b","#ffffff"
                ]

                Rectangle {
                    width: (parent.parent.width - 9 * 4) / 10
                    height: 36
                    radius: 4
                    color: modelData
                    border.color: swatchArea.containsMouse ? "#ffffff" : Qt.darker(modelData, 1.3)
                    border.width: swatchArea.containsMouse ? 2 : 1

                    MouseArea {
                        id: swatchArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            colorPicker.selectedColor = Qt.color(modelData)
                            colorPicker.colorConfirmed(Qt.color(modelData))
                            colorPicker.close()
                        }
                    }
                }
            }
        }

        // Cancel button
        Button {
            Layout.fillWidth: true
            text: "Cancel"
            implicitHeight: 44
            flat: true
            onClicked: colorPicker.close()
        }
    }
}
