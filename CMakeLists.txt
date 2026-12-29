cmake_minimum_required(VERSION 3.10)
project(rxcurses C)

set(CMAKE_C_STANDARD 99)

# RXPA is a runtime ABI. Use headers from the same build as rxc and rxvm.
set(CREXX_SOURCE_DIR "" CACHE PATH "cREXX source tree for current RXPA")
set(CREXX_BUILD_DIR "" CACHE PATH "Matching cREXX build with generated headers")
if(CREXX_SOURCE_DIR OR CREXX_BUILD_DIR)
    if(NOT EXISTS "${CREXX_SOURCE_DIR}/rxpa/crexxpa.h" OR
       NOT EXISTS "${CREXX_BUILD_DIR}/generated/crexx_version.h")
        message(FATAL_ERROR "Specify both CREXX_SOURCE_DIR and CREXX_BUILD_DIR")
    endif()
    include_directories(BEFORE "${CREXX_SOURCE_DIR}/rxpa" "${CREXX_BUILD_DIR}/generated")
endif()

# If Windows build the pdcurses library from the pdcurses source directory
if(WIN32)

    set(PDC_BUILD_SHARED OFF)
    set(PDC_UTF8 ON)
    set(PDC_FORCE_UTF8 ON)
    set(PDC_WIDE OFF)
    set(PDCDEBUG OFF)
    set(PDC_CHTYPE_32 OFF)
    set(PDC_DOS_BUILD OFF)
    set(PDC_DOSVGA_BUILD OFF)
    set(PDC_SDL2_BUILD OFF)
    set(PDC_SDL2_DEPS_BUILD OFF)
    set(PDC_GL_BUILD OFF)

    add_subdirectory(pdcurses)

    # set pdcurses Locations
    set(PDCURSES_INCLUDE_DIR "${CMAKE_SOURCE_DIR}/pdcurses" )
    set(PDCURSES_LIBRARY "${CMAKE_BINARY_DIR}/pdcurses/wincon/libpdcursesstatic.a")

    # Include the PDCurses headers
    include_directories("${PDCURSES_INCLUDE_DIR}")
    set(CURSES_LIBRARY ${PDCURSES_LIBRARY})
    set(CURSES_INCLUDE_DIR ${PDCURSES_INCLUDE_DIR})
    set(PDCURSES TRUE)

    # Define PDCURSES_STATIC to ensure static linking
    add_definitions(-DPDCURSES_STATIC)
    add_definitions(-DPDCURSES)

    # Define PDC_UTF8 and PDC_FORCE_UTF8 to enable UTF-8 support
    add_definitions(-DPDC_UTF8)
    add_definitions(-DPDC_FORCE_UTF8)

else()

    # Else use the ncurses library
    # FindCurses can select the system ncurses on macOS, where there
    # need not be a separate libncursesw.
    set(CURSES_NEED_NCURSES TRUE)
    if(NOT APPLE)
        set(CURSES_NEED_WIDE TRUE)
    endif()
    find_package(Curses REQUIRED)
    set(CURSES_LIBRARY ${CURSES_LIBRARIES})
    set(CURSES_INCLUDE_DIR ${CURSES_INCLUDE_DIRS})
endif()

# Include the Curses headers
include_directories(${CURSES_INCLUDE_DIR})

# Including RXPlugin Build System
include(${CMAKE_SOURCE_DIR}/rxpa/RXPluginFunction.cmake)

# Create dynamic plugin module
add_dynamic_plugin_target(curses rxcurses.c)
target_include_directories(curses PRIVATE "${CURSES_INCLUDE_DIR}")
target_link_libraries(curses ${CURSES_LIBRARY})

# Add dependency on the pdcurses library and use static linking
if(PDCURSES)
    target_link_libraries(curses ${CURSES_LIBRARY} winmm)
    add_dependencies(curses wincon_pdcursesstatic)
    target_link_libraries(curses "${CMAKE_CURRENT_BINARY_DIR}/pdcurses/wincon/libpdcursesstatic.a")
    target_compile_definitions(curses PRIVATE PDCURSES_STATIC)

    # vt terminal version
    add_dynamic_plugin_target(cursesvt rxcurses.c)
    target_include_directories(cursesvt PRIVATE "${CURSES_INCLUDE_DIR}")
    add_dependencies(cursesvt vt_pdcursesstatic)
    target_link_libraries(cursesvt "${CMAKE_CURRENT_BINARY_DIR}/pdcurses/vt/libpdcursesstatic.a" winmm)
    target_compile_definitions(cursesvt PRIVATE PDCURSES_STATIC)

    # wingui terminal version
    add_dynamic_plugin_target(curseswingui rxcurses.c)
    target_include_directories(curseswingui PRIVATE "${CURSES_INCLUDE_DIR}")
    add_dependencies(curseswingui wingui_pdcursesstatic)
    target_link_libraries(curseswingui "${CMAKE_CURRENT_BINARY_DIR}/pdcurses/wingui/libpdcursesstatic.a" winmm)
    target_compile_definitions(curseswingui PRIVATE PDCURSES_STATIC)

endif()

# Compile with the exact source and assembly names required by current cREXX.
foreach(program IN ITEMS rxcurses_integration_test demo)
    add_custom_command(
        OUTPUT ${program}.rxbin
        COMMAND rxc -i "${CMAKE_CURRENT_BINARY_DIR}" -o ${program}.rxas "${CMAKE_CURRENT_SOURCE_DIR}/${program}.rexx"
        COMMAND rxas ${program}.rxas
        DEPENDS curses "${CMAKE_CURRENT_SOURCE_DIR}/${program}.rexx"
        VERBATIM
    )
    add_custom_target(${program} ALL DEPENDS ${program}.rxbin)
endforeach()

# Enable testing functionality
enable_testing()

# Dynamic Execution Test
add_test(NAME rxcurses_integration_test
        COMMAND rxvme rxcurses_integration_test rxcurses
        WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR})

set_tests_properties(rxcurses_integration_test PROPERTIES ENVIRONMENT "TERM=xterm-256color")

