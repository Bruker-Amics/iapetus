cmake_minimum_required(VERSION 3.16)

# ---------------------------------------------------------------------------
# Unit tests for Iapetus
# ---------------------------------------------------------------------------

# Discover Qt test framework (same major version as the parent project)
if(QT_VERSION_MAJOR EQUAL 6)
    find_package(Qt6 COMPONENTS Test REQUIRED)
    set(QT_TEST_LIB Qt6::Test)
else()
    find_package(Qt5 COMPONENTS Test REQUIRED)
    set(QT_TEST_LIB Qt5::Test)
endif()

# ---------------------------------------------------------------------------
# Helper macro: add_qt_test(name sources...)
# ---------------------------------------------------------------------------
macro(add_qt_test TEST_NAME)
    add_executable(${TEST_NAME} ${ARGN})

    target_include_directories(${TEST_NAME} PRIVATE
        "${CMAKE_SOURCE_DIR}/src"
        "${CMAKE_SOURCE_DIR}/src/grpc"
        "${CMAKE_BINARY_DIR}/generated"
    )

    target_link_libraries(${TEST_NAME} PRIVATE
        ${QT_TEST_LIB}
        iapetus_proto
    )

    if(QT_VERSION_MAJOR EQUAL 6)
        target_link_libraries(${TEST_NAME} PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets)
    else()
        target_link_libraries(${TEST_NAME} PRIVATE Qt5::Core Qt5::Gui Qt5::Widgets)
    endif()

    add_test(NAME ${TEST_NAME} COMMAND ${TEST_NAME})
    set_tests_properties(${TEST_NAME} PROPERTIES TIMEOUT 30)
endmacro()

# ---------------------------------------------------------------------------
# Test targets
# ---------------------------------------------------------------------------

add_qt_test(test_spectrum_widget
    test_spectrum_widget.cpp
)

add_qt_test(test_xrf_client_params
    test_xrf_client_params.cpp
)
