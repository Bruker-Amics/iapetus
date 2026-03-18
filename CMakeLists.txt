cmake_minimum_required(VERSION 3.21)
project(iapetus VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core Quick QuickControls2 Charts Network
)

# WebSockets is optional: required for real backend, not needed for demo mode
find_package(Qt6 OPTIONAL_COMPONENTS WebSockets)

qt_policy(SET QTP0001 NEW)

qt_add_executable(iapetus
    src/main.cpp
    src/BackendClient.cpp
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
        qml/LoginDialog.qml
        qml/controls/MeasureButton.qml
        qml/controls/MethodSelector.qml
        qml/controls/DurationSpinner.qml
        qml/controls/StatusIndicator.qml
        qml/controls/ElementTable.qml
        qml/controls/SpectrumMiniView.qml
        qml/themes/DarkTheme.qml
        qml/themes/LightTheme.qml
    RESOURCES
        resources/element_energies.json
        resources/icons/connected.svg
        resources/icons/disconnected.svg
        resources/icons/pass.svg
        resources/icons/fail.svg
)

target_link_libraries(iapetus PRIVATE
    Qt6::Core Qt6::Quick Qt6::QuickControls2
    Qt6::Charts Qt6::Network
)

if(TARGET Qt6::WebSockets)
    target_link_libraries(iapetus PRIVATE Qt6::WebSockets)
    target_compile_definitions(iapetus PRIVATE IAPETUS_HAS_WEBSOCKETS)
else()
    message(STATUS "Qt6WebSockets not found -- WebSocket support disabled (demo mode still works)")
endif()
