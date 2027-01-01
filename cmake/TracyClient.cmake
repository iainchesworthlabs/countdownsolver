# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# With ICL_ENABLE_TRACY on, gives IclTracy.cmake's find_package(Tracy) the
# client, built here from its source (docs/profiling.md). The iOS build uses
# Qt's toolchain and no vcpkg, so vcpkg cannot supply it.
#
# The client is built with:
#   TRACY_ON_DEMAND         nothing is recorded until a profiler connects;
#   TRACY_MANUAL_LIFETIME   the profiler does not exist, and opens no port,
#                           until countdown::profiling::start();
#   TRACY_NO_CRASH_HANDLER  the system reports a crash.
# TRACY_ONLY_LOCALHOST stays off: a computer has to reach the phone.
#
# listen-again.patch adds tracy::ListenAgain(), which opens the port again after
# iOS suspended the app and took it.
# ---------------------------------------------------------------------------
include_guard(GLOBAL)

option(ICL_ENABLE_TRACY "Enable Tracy profiler instrumentation" OFF)
if(NOT ICL_ENABLE_TRACY)
    return()
endif()

foreach(_option IN ITEMS ENABLE ON_DEMAND MANUAL_LIFETIME NO_CRASH_HANDLER)
    set(TRACY_${_option} ON CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)
endforeach()
set(TRACY_ONLY_LOCALHOST OFF CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)
set(TRACY_STATIC ON CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)

find_package(Git REQUIRED)
include(FetchContent)
FetchContent_Declare(Tracy
    URL "https://github.com/wolfpld/tracy/archive/refs/tags/v0.15.1.tar.gz"
    URL_HASH SHA512=ec1991aa6689219e10f6390dddd648f62fcd5b55a28ee398fa0723af2af1169a01fd71fcd2e34f9d74e073c0b7cccc932509ac801062a10e287d0a248f7d71fd
    # The ceiling keeps git from finding this repository, which holds the build directory: inside one,
    # `git apply` skips these files and says nothing.
    PATCH_COMMAND "${CMAKE_COMMAND}" -E env "GIT_CEILING_DIRECTORIES=${CMAKE_BINARY_DIR}/_deps"
        "${GIT_EXECUTABLE}" -c core.autocrlf=false apply --ignore-whitespace
        "${CMAKE_CURRENT_LIST_DIR}/tracy/listen-again.patch"
    EXCLUDE_FROM_ALL
    SYSTEM
    OVERRIDE_FIND_PACKAGE)
