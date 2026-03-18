// MethodSelector.qml -- Method dropdown for selecting the analysis method.
// Binds to MethodListModel from C++ backend.

import QtQuick
import QtQuick.Controls

ComboBox {
    id: methodSelector

    model: backend.methodsModel
    textRole: "name"

    property int selectedMethodId: {
        if (currentIndex >= 0 && backend.methodsModel) {
            return backend.methodsModel.data(
                backend.methodsModel.index(currentIndex, 0), 257) // 257 = IdRole
        }
        return 1
    }

    implicitHeight: 48  // Touch-friendly height
    font.pixelSize: 14

    // Placeholder when no methods loaded
    displayText: currentIndex >= 0 ? currentText : "Select Method..."
}
