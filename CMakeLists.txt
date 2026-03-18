cmake_minimum_required(VERSION 3.16)

project(
    iapetus
    VERSION 0.1.0
    DESCRIPTION "Open-source XRF instrument control UI (Qt front-end + Python gRPC back-end)"
    LANGUAGES CXX
)

# ---------------------------------------------------------------------------
# C++ standard
# ---------------------------------------------------------------------------
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ---------------------------------------------------------------------------
# Build type defaults
# ---------------------------------------------------------------------------
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Build type" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
        "Debug" "Release" "RelWithDebInfo" "MinSizeRel")
endif()

# ---------------------------------------------------------------------------
# Output directories
# ---------------------------------------------------------------------------
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")

# ---------------------------------------------------------------------------
# Find Qt (try Qt6 first, fall back to Qt5)
# ---------------------------------------------------------------------------
find_package(Qt6 COMPONENTS Core Gui Widgets QUIET)
if(Qt6_FOUND)
    set(QT_VERSION_MAJOR 6)
    message(STATUS "Using Qt ${Qt6_VERSION}")
else()
    find_package(Qt5 5.15 REQUIRED COMPONENTS Core Gui Widgets)
    set(QT_VERSION_MAJOR 5)
    message(STATUS "Using Qt ${Qt5_VERSION}")
endif()

# Enable automatic Qt tooling
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

# Tell AUTOUIC where to find .ui files
set(CMAKE_AUTOUIC_SEARCH_PATHS "${CMAKE_CURRENT_SOURCE_DIR}/src")

# ---------------------------------------------------------------------------
# Find gRPC and Protobuf
# ---------------------------------------------------------------------------
find_package(Protobuf REQUIRED)
find_package(gRPC     REQUIRED)

# Helper: resolve gRPC plugin executables
if(TARGET gRPC::grpc_cpp_plugin)
    get_target_property(_GRPC_CPP_PLUGIN gRPC::grpc_cpp_plugin LOCATION)
else()
    find_program(_GRPC_CPP_PLUGIN grpc_cpp_plugin REQUIRED)
endif()

message(STATUS "protoc          : ${Protobuf_PROTOC_EXECUTABLE}")
message(STATUS "grpc_cpp_plugin : ${_GRPC_CPP_PLUGIN}")

# ---------------------------------------------------------------------------
# Generate gRPC / Protobuf C++ sources from .proto files
# ---------------------------------------------------------------------------
set(PROTO_SRCS_DIR "${CMAKE_BINARY_DIR}/generated")
file(MAKE_DIRECTORY "${PROTO_SRCS_DIR}")

set(PROTO_FILE "${CMAKE_CURRENT_SOURCE_DIR}/proto/xrf_service.proto")
set(PROTO_INCLUDE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/proto")

# File names derived from the proto file
get_filename_component(PROTO_NAME "${PROTO_FILE}" NAME_WE)

set(PROTO_SRCS  "${PROTO_SRCS_DIR}/${PROTO_NAME}.pb.cc")
set(PROTO_HDRS  "${PROTO_SRCS_DIR}/${PROTO_NAME}.pb.h")
set(GRPC_SRCS   "${PROTO_SRCS_DIR}/${PROTO_NAME}.grpc.pb.cc")
set(GRPC_HDRS   "${PROTO_SRCS_DIR}/${PROTO_NAME}.grpc.pb.h")

add_custom_command(
    OUTPUT  "${PROTO_SRCS}" "${PROTO_HDRS}" "${GRPC_SRCS}" "${GRPC_HDRS}"
    COMMAND "${Protobuf_PROTOC_EXECUTABLE}"
    ARGS
        --grpc_out "${PROTO_SRCS_DIR}"
        --cpp_out  "${PROTO_SRCS_DIR}"
        -I "${PROTO_INCLUDE_DIR}"
        --plugin=protoc-gen-grpc="${_GRPC_CPP_PLUGIN}"
        "${PROTO_FILE}"
    DEPENDS "${PROTO_FILE}"
    COMMENT "Generating gRPC/Protobuf C++ from ${PROTO_FILE}"
    VERBATIM
)

# Create an interface library so other targets can depend on generated files
add_library(iapetus_proto STATIC
    "${PROTO_SRCS}"
    "${GRPC_SRCS}"
)

target_include_directories(iapetus_proto PUBLIC "${PROTO_SRCS_DIR}")

target_link_libraries(iapetus_proto PUBLIC
    gRPC::grpc++
    gRPC::grpc
    protobuf::libprotobuf
)

# Silence warnings in generated code
if(MSVC)
    target_compile_options(iapetus_proto PRIVATE /W0)
else()
    target_compile_options(iapetus_proto PRIVATE -w)
endif()

# ---------------------------------------------------------------------------
# Application sources
# ---------------------------------------------------------------------------
set(APP_SOURCES
    src/main.cpp
    src/mainwindow.cpp
    src/mainwindow.h
    src/mainwindow.ui
    src/spectrumwidget.h
    src/grpc/xrf_client.cpp
    src/grpc/xrf_client.h
)

if(QT_VERSION_MAJOR EQUAL 6)
    qt_add_executable(iapetus MANUAL_FINALIZATION ${APP_SOURCES})
else()
    add_executable(iapetus ${APP_SOURCES})
endif()

target_include_directories(iapetus PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/grpc"
    "${PROTO_SRCS_DIR}"
)

if(QT_VERSION_MAJOR EQUAL 6)
    target_link_libraries(iapetus PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Widgets
        iapetus_proto
    )
else()
    target_link_libraries(iapetus PRIVATE
        Qt5::Core
        Qt5::Gui
        Qt5::Widgets
        iapetus_proto
    )
endif()

# ---------------------------------------------------------------------------
# Platform-specific settings
# ---------------------------------------------------------------------------
if(APPLE)
    set_target_properties(iapetus PROPERTIES
        MACOSX_BUNDLE TRUE
        MACOSX_BUNDLE_GUI_IDENTIFIER "com.bruker.amics.iapetus"
        MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}"
        MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}"
    )
endif()

if(WIN32)
    set_target_properties(iapetus PROPERTIES WIN32_EXECUTABLE TRUE)
endif()

if(QT_VERSION_MAJOR EQUAL 6)
    qt_finalize_executable(iapetus)
endif()

# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------
option(BUILD_TESTS "Build unit tests" ON)
if(BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

# ---------------------------------------------------------------------------
# Install rules
# ---------------------------------------------------------------------------
install(TARGETS iapetus
    BUNDLE  DESTINATION .
    RUNTIME DESTINATION bin
)
