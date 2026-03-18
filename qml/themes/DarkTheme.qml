// DarkTheme.qml -- Dark color palette for iapetus.
// Default theme. Optimized for industrial touchscreen readability.

import QtQuick

QtObject {
    // Background colors
    readonly property color background: "#121212"
    readonly property color surface: "#1e1e2e"
    readonly property color surfaceVariant: "#2a2a3e"
    readonly property color card: "#252540"

    // Text colors
    readonly property color textPrimary: "#ffffff"
    readonly property color textSecondary: "#b0b0b0"
    readonly property color textDisabled: "#666666"

    // Accent colors
    readonly property color primary: "#1976D2"
    readonly property color primaryVariant: "#1565C0"

    // Status colors
    readonly property color statusGreen: "#4CAF50"
    readonly property color statusAmber: "#FF9800"
    readonly property color statusRed: "#f44336"

    // Pass/fail colors
    readonly property color pass: "#4CAF50"
    readonly property color fail: "#f44336"

    // Border and divider
    readonly property color border: "#444444"
    readonly property color divider: "#333333"

    // Chart colors
    readonly property color chartBackground: "#1a1a2e"
    readonly property color chartGrid: "#333333"
    readonly property color chartLine: "#42A5F5"
    readonly property color chartFill: "#1565C0"
}
