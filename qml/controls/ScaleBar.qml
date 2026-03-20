import QtQuick

// ScaleBar.qml -- Overlay scale bar for camera images.
// Given a field-of-view width (mm) and the display width (px), renders a bar
// whose length corresponds to a round physical dimension (e.g. 1 mm, 5 mm, 10 mm).
// Positioned in the bottom-left corner of the parent.

Item {
    id: scaleBar

    // Field of view of the camera in mm (horizontal extent of the full image)
    property real fovMm: 0

    // Display width of the image in pixels (the rendered width, accounting for zoom)
    property real displayWidth: parent ? parent.width : 0

    // Zoom level (1.0 = no zoom). Scale bar adjusts so it always shows true physical size.
    property real zoomLevel: 1.0

    // Styling
    property color barColor: "#ffffff"
    property real barHeight: 3
    property real fontSize: 10
    property real margin: 8

    // Visibility: only show when FOV is set and display has size
    visible: fovMm > 0 && displayWidth > 0

    // Compute pixels per mm at current zoom
    readonly property real _effectiveDisplayWidth: displayWidth * zoomLevel
    readonly property real _pxPerMm: (_effectiveDisplayWidth > 0 && fovMm > 0) ? _effectiveDisplayWidth / fovMm : 0

    // Pick a nice round bar length that is between 10% and 30% of the display width
    readonly property real _targetMinPx: displayWidth * 0.08
    readonly property real _targetMaxPx: displayWidth * 0.30

    // Candidate bar lengths in mm (ascending)
    readonly property var _candidates: [0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000]

    // Selected bar length in mm and pixels
    property real _barMm: 0
    property real _barPx: 0
    property string _label: ""

    onFovMmChanged: _recalculate()
    onDisplayWidthChanged: _recalculate()
    onZoomLevelChanged: _recalculate()

    Component.onCompleted: _recalculate()

    function _recalculate() {
        if (_pxPerMm <= 0) {
            _barMm = 0
            _barPx = 0
            _label = ""
            return
        }

        // Find the largest candidate whose pixel width is <= targetMax
        var bestMm = _candidates[0]
        for (var i = 0; i < _candidates.length; i++) {
            var px = _candidates[i] * _pxPerMm
            if (px >= _targetMinPx && px <= _targetMaxPx) {
                bestMm = _candidates[i]
            }
        }

        // If nothing fit in range, pick the closest to targetMin
        var bestPx = bestMm * _pxPerMm
        if (bestPx < _targetMinPx || bestPx > _targetMaxPx) {
            var bestDist = Number.MAX_VALUE
            for (var j = 0; j < _candidates.length; j++) {
                var cpx = _candidates[j] * _pxPerMm
                var dist = Math.abs(cpx - (_targetMinPx + _targetMaxPx) / 2)
                if (dist < bestDist) {
                    bestDist = dist
                    bestMm = _candidates[j]
                }
            }
        }

        _barMm = bestMm
        _barPx = bestMm * _pxPerMm

        // Format label
        if (bestMm >= 1) {
            _label = bestMm.toFixed(0) + " mm"
        } else {
            // Sub-mm: show as um
            _label = (bestMm * 1000).toFixed(0) + " \u00B5m"
        }
    }

    width: _barPx
    height: fontSize + barHeight + 4

    // Background for readability
    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        color: Qt.rgba(0, 0, 0, 0.5)
        radius: 3
    }

    // Scale bar line
    Rectangle {
        id: bar
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: scaleBar._barPx
        height: scaleBar.barHeight
        color: scaleBar.barColor
    }

    // End caps
    Rectangle {
        anchors.left: bar.left
        anchors.bottom: bar.top
        width: 1
        height: 6
        color: scaleBar.barColor
    }

    Rectangle {
        anchors.right: bar.right
        anchors.bottom: bar.top
        width: 1
        height: 6
        color: scaleBar.barColor
    }

    // Label
    Text {
        anchors.bottom: bar.top
        anchors.bottomMargin: 1
        anchors.horizontalCenter: bar.horizontalCenter
        text: scaleBar._label
        font.pixelSize: scaleBar.fontSize
        font.bold: true
        color: scaleBar.barColor
    }
}
