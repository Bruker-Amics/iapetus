import QtQuick

// LightTheme.qml -- Light color palette for iapetus.
// Alternative theme for well-lit environments.

QtObject {
    // Background colors
    readonly property color background: "#f5f5f5"
    readonly property color surface: "#ffffff"
    readonly property color surfaceVariant: "#eeeeee"
    readonly property color card: "#ffffff"

    // Text colors
    readonly property color textPrimary: "#212121"
    readonly property color textSecondary: "#757575"
    readonly property color textDisabled: "#bdbdbd"

    // Accent colors
    readonly property color primary: "#1976D2"
    readonly property color primaryVariant: "#1565C0"

    // Status colors
    readonly property color statusGreen: "#388E3C"
    readonly property color statusAmber: "#F57C00"
    readonly property color statusRed: "#D32F2F"

    // Pass/fail colors
    readonly property color pass: "#388E3C"
    readonly property color fail: "#D32F2F"

    // Border and divider
    readonly property color border: "#cccccc"
    readonly property color divider: "#e0e0e0"

    // Chart colors
    readonly property color chartBackground: "#ffffff"
    readonly property color chartGrid: "#e0e0e0"
    readonly property color chartLine: "#1976D2"
    readonly property color chartFill: "#90CAF9"
}
