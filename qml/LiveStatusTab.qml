// LiveStatusTab.qml -- Live status display (default view).
// Shows: current state, results, mini spectrum, manual controls.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "controls"

Item {
    id: liveStatusTab

    property var currentStatus: null
    property var lastResult: null
    property var currentProgress: null

    Connections {
        target: backend
        function onStatusUpdated(status) {
            liveStatusTab.currentStatus = status
        }
        function onMeasurementComplete(result) {
            liveStatusTab.lastResult = result
        }
        function onMeasurementProgress(progress) {
            liveStatusTab.currentProgress = progress
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // Status section: current state, active method, countdown timer
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 120
            color: "transparent"
            border.color: "#444"
            radius: 4

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12

                Label {
                    text: currentStatus ? currentStatus.state : "IDLE"
                    font.pixelSize: 32
                    font.bold: true
                    color: {
                        if (!currentStatus) return "#4CAF50"
                        switch (currentStatus.state) {
                        case "IDLE": return "#4CAF50"        // Green
                        case "MEASURING": return "#FF9800"   // Amber
                        case "PRE_CHECK": return "#FF9800"   // Amber
                        case "RESULT": return "#4CAF50"      // Green
                        case "FAULT": return "#f44336"       // Red
                        case "DISCONNECTED": return "#f44336" // Red
                        default: return "#4CAF50"
                        }
                    }
                }

                Label {
                    text: "Method: " + (lastResult ? lastResult.methodName : "--")
                    font.pixelSize: 16
                }

                Label {
                    text: currentProgress
                          ? currentProgress.elapsedS + "s / " + currentProgress.totalS + "s"
                          : ""
                    font.pixelSize: 16
                    visible: currentStatus && currentStatus.state === "MEASURING"
                }
            }
        }

        // Results section: grade, match score, pass/fail, element table
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "transparent"
            border.color: "#444"
            radius: 4

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12

                RowLayout {
                    Label {
                        text: "Last Result"
                        font.pixelSize: 18
                        font.bold: true
                    }

                    Label {
                        text: lastResult ? lastResult.gradeName : ""
                        font.pixelSize: 16
                        visible: lastResult !== null
                    }

                    Label {
                        text: lastResult ? (lastResult.gradeMatch).toFixed(1) + "%" : ""
                        font.pixelSize: 16
                        visible: lastResult !== null
                    }

                    Item { Layout.fillWidth: true }

                    // Pass/fail indicator
                    Rectangle {
                        width: 60
                        height: 28
                        radius: 4
                        visible: lastResult !== null
                        color: lastResult && lastResult.passFail ? "#4CAF50" : "#f44336"
                        Label {
                            anchors.centerIn: parent
                            text: lastResult && lastResult.passFail ? "PASS" : "FAIL"
                            font.bold: true
                            color: "white"
                        }
                    }
                }

                // Element table
                ElementTable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    elements: lastResult ? lastResult.elements : []
                }
            }
        }

        // Mini spectrum preview
        SpectrumMiniView {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            spectrumData: lastResult && lastResult.spectra.length > 0
                          ? lastResult.spectra[0] : null
        }

        // Controls: trigger button, method selector, duration spinner, fault reset
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            MethodSelector {
                id: methodSelector
                Layout.preferredWidth: 200
            }

            DurationSpinner {
                id: durationSpinner
                Layout.preferredWidth: 150
            }

            MeasureButton {
                Layout.preferredWidth: 120
                Layout.preferredHeight: 48
                enabled: !currentStatus || currentStatus.state === "IDLE"
                onClicked: {
                    var methodId = methodSelector.selectedMethodId
                    backend.triggerMeasurement(methodId, durationSpinner.value)
                }
            }

            Button {
                text: "Reset Fault"
                Layout.preferredWidth: 120
                Layout.preferredHeight: 48
                visible: currentStatus && currentStatus.state === "FAULT"
                onClicked: backend.resetFault()
            }
        }
    }
}
