import QtQuick
import QtQuick.Controls

// MethodSelector.qml -- Method dropdown for selecting the analysis method.
// Binds to MethodListModel from C++ backend.

ComboBox {
    id: methodSelector

    model: (typeof backend !== "undefined" && backend) ? backend.methodsModel : null
    textRole: "name"

    property int selectedMethodId: {
        if (currentIndex >= 0 && model) {
            return model.data(model.index(currentIndex, 0), 257) // 257 = IdRole
        }
        return 1
    }

    implicitHeight: 48  // Touch-friendly height
    font.pixelSize: 14

    // Placeholder when no methods loaded
    displayText: currentIndex >= 0 ? currentText : "Select Method..."
}
