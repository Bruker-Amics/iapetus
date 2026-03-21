cmake_minimum_required(VERSION 3.21)
project(iapetus VERSION 1.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core Quick QuickControls2 Charts Network Multimedia
)

# WebSockets is optional: required for real backend, not needed for demo mode
find_package(Qt6 OPTIONAL_COMPONENTS WebSockets)

qt_policy(SET QTP0001 NEW)
if(QT_KNOWN_POLICY_QTP0004)
    qt_policy(SET QTP0004 NEW)
endif()

qt_add_executable(iapetus WIN32
    src/main.cpp
    src/BackendClient.cpp
    src/BackendProcess.cpp
    src/DemoBackend.cpp
    src/Models.cpp
    src/SpectrumRenderer.cpp
    src/Config.cpp
)

qt_add_qml_module(iapetus
    URI Iapetus
    VERSION 1.0
    QML_FILES
        qml/main.qml

        qml/LiveStatusTab.qml
        qml/SpectrumViewerTab.qml
        qml/HistoryTab.qml
        qml/TrendsTab.qml
        qml/AuditTab.qml
        qml/ConfigTab.qml
        qml/LoginDialog.qml
        qml/CollectTab.qml
        qml/controls/MeasureButton.qml
        qml/controls/MethodSelector.qml
        qml/controls/DurationSpinner.qml
        qml/controls/StatusIndicator.qml
        qml/controls/ElementTable.qml
        qml/controls/SpectrumMiniView.qml
        qml/controls/PassFailIndicator.qml
        qml/controls/PeriodicTable.qml
        qml/controls/PeriodicTableDialog.qml
        qml/controls/ColorPickerDialog.qml
        qml/controls/UserMenuPopup.qml
        qml/controls/OnScreenKeyboard.qml
        qml/controls/CameraTestPattern.qml
        qml/controls/MediaPanel.qml
        qml/controls/MediaStrip.qml
        qml/controls/ScaleBar.qml
        qml/controls/SpectrumChart.qml
        qml/dialogs/PasswordChangeDialog.qml
        qml/dialogs/UserManagementDialog.qml
        qml/dialogs/AdminPasswordResetDialog.qml
        qml/dialogs/SystemResetDialog.qml
        qml/dialogs/ResultsPopupDialog.qml
        qml/dialogs/FilterDialog.qml
        qml/dialogs/SpecificationSetupDialog.qml
        qml/dialogs/ScannerSetupDialog.qml
        qml/dialogs/CameraSetupDialog.qml
        qml/dialogs/MetadataSetupDialog.qml
        qml/dialogs/DataManagementDialog.qml
        qml/dialogs/LineLibraryDialog.qml
        qml/dialogs/CameraPreviewDialog.qml
        qml/dialogs/MediaStripDialog.qml
        qml/themes/DarkTheme.qml
        qml/themes/LightTheme.qml
    RESOURCES
        resources/element_energies.json
        resources/icons/connected.svg
        resources/icons/disconnected.svg
        resources/icons/pass.svg
        resources/icons/fail.svg
        resources/icons/hitachi-logo.svg
        resources/icons/hitachi-wordmark.png
        resources/icons/hitachi-wordmark-white.svg
        resources/icons/hitachi-wordmark-red.svg
        resources/icons/hitachi-symbol-white.svg
        resources/icons/hitachi-symbol.svg
        resources/icons/xray.svg
        resources/demo/cam1_overview.png
        resources/demo/cam2_detail.png
        resources/demo/cam3_qr.png
)

target_link_libraries(iapetus PRIVATE
    Qt6::Core Qt6::Quick Qt6::QuickControls2
    Qt6::Charts Qt6::Network Qt6::Multimedia
)

if(TARGET Qt6::WebSockets)
    target_link_libraries(iapetus PRIVATE Qt6::WebSockets)
    target_compile_definitions(iapetus PRIVATE IAPETUS_HAS_WEBSOCKETS)
else()
    message(STATUS "Qt6WebSockets not found -- WebSocket support disabled (demo mode still works)")
endif()

# Auto-deploy Qt DLLs next to the executable after build (Windows only)
if(WIN32)
    find_program(WINDEPLOYQT_EXECUTABLE windeployqt HINTS "${CMAKE_PREFIX_PATH}/bin")
    if(WINDEPLOYQT_EXECUTABLE)
        add_custom_command(TARGET iapetus POST_BUILD
            COMMAND "${WINDEPLOYQT_EXECUTABLE}"
                --qmldir "${CMAKE_SOURCE_DIR}/qml"
                "$<TARGET_FILE:iapetus>"
            COMMENT "Running windeployqt..."
        )
    endif()
endif()
