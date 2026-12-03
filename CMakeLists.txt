cmake_minimum_required(VERSION 3.20)
project(FocusPlanner VERSION 2.4.0
        DESCRIPTION "Focus Planner" LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(WIN32)
    add_subdirectory(windows)
    return()
endif()

find_package(Qt6 REQUIRED COMPONENTS Core Qml)
find_package(KF6Config REQUIRED)

add_library(focusplannerplugin MODULE core/plugin.cpp core/repository.cpp core/repository.h core/localday.cpp core/localday.h core/recurrence.cpp core/recurrence.h)
target_link_libraries(focusplannerplugin PRIVATE Qt6::Core Qt6::Qml KF6::ConfigCore)
install(TARGETS focusplannerplugin LIBRARY DESTINATION FocusPlanner)
install(FILES core/qmldir core/plugins.qmltypes DESTINATION FocusPlanner)

option(FOCUS_PLANNER_PLASMA_TEST "Build the LibPlasma integration and screenshot harness" OFF)
if(FOCUS_PLANNER_PLASMA_TEST)
    find_package(Qt6 REQUIRED COMPONENTS Quick Test)
    find_package(Plasma REQUIRED)
    find_package(PlasmaQuick REQUIRED)
    add_executable(plasma-smoke tests/plasma_smoke.cpp)
    target_link_libraries(plasma-smoke PRIVATE Qt6::Quick Qt6::Test Plasma::Plasma Plasma::PlasmaQuick)
endif()
