import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// MeasureButton.qml -- Touch-friendly measurement trigger button.
// Purple with X-ray icon. Minimum 48x48 px touch target.

Button {
    id: measureButton
    font.pixelSize: 18
    font.bold: true

    Material.background: measureButton.enabled ? "#1976D2" : undefined
    Material.foreground: "white"

    implicitWidth: 180
    implicitHeight: 64

    contentItem: RowLayout {
        spacing: 10
        anchors.centerIn: parent

        Image {
            source: "qrc:/qt/qml/Iapetus/resources/icons/xray.svg"
            Layout.preferredHeight: 28
            Layout.preferredWidth: 28
            fillMode: Image.PreserveAspectFit
            sourceSize.height: 28
            opacity: measureButton.enabled ? 1.0 : 0.4
        }

        Text {
            text: "MEASURE"
            font.pixelSize: 18
            font.bold: true
            font.letterSpacing: 1
            color: measureButton.enabled ? "white" : "#888"
            verticalAlignment: Text.AlignVCenter
        }
    }
}
