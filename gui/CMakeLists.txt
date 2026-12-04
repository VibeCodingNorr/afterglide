# SPDX-License-Identifier: GPL-3.0-or-later
cmake_minimum_required(VERSION 3.20)

# One version for app and plugin: read from the plugin's metadata.json.
set(AFTERGLIDE_METADATA "${CMAKE_CURRENT_SOURCE_DIR}/../package/metadata.json")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${AFTERGLIDE_METADATA}")
file(READ "${AFTERGLIDE_METADATA}" _metadata)
string(JSON AFTERGLIDE_VERSION GET "${_metadata}" KPlugin Version)

project(afterglide VERSION ${AFTERGLIDE_VERSION} LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

find_package(Qt6 REQUIRED COMPONENTS Widgets DBus Quick QuickControls2 Svg Multimedia)
find_package(KF6Config REQUIRED)

add_executable(afterglide
    main.cpp
    backend.h backend.cpp
    iconprovider.h
)
qt_add_resources(afterglide "ui"
    PREFIX "/"
    FILES
        qml/qmldir
        qml/Theme.qml
        qml/Main.qml
        qml/Icon.qml
        qml/NavItem.qml
        qml/PillButton.qml
        qml/Tag.qml
        qml/Card.qml
        qml/NoticeCard.qml
        qml/SectionHeader.qml
        qml/PageHeader.qml
        qml/StyledCombo.qml
        qml/Toggle.qml
        qml/StyledSlider.qml
        qml/TargetCard.qml
        qml/VideoCard.qml
        qml/LivePreview.qml
)
file(GLOB ICONS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} icons/*.svg)
qt_add_resources(afterglide "icons" PREFIX "/" FILES ${ICONS})
qt_add_resources(afterglide "appicon" PREFIX "/" BASE icons-app FILES icons-app/afterglide.svg)

target_compile_options(afterglide PRIVATE -Wall -Wextra)
target_link_libraries(afterglide PRIVATE
    Qt6::Widgets Qt6::DBus Qt6::Quick Qt6::QuickControls2 Qt6::Svg Qt6::Multimedia KF6::ConfigCore)

install(TARGETS afterglide DESTINATION bin)

target_compile_definitions(afterglide PRIVATE AFTERGLIDE_VERSION="${PROJECT_VERSION}")
