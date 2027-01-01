# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# With ICL_ENABLE_TRACY on, gives IclTracy.cmake's find_package(Tracy) the
# client, built here from its source (docs/profiling.md). The iOS build uses
# Qt's toolchain and no vcpkg, so vcpkg cannot supply it.
#
# The client is built with:
#   TRACY_ON_DEMAND         nothing is recorded until a profiler connects;
#   TRACY_MANUAL_LIFETIME,  the profiler does not exist, and opens no port,
#   TRACY_DELAYED_INIT      until countdown::profiling::start();
#   TRACY_NO_CRASH_HANDLER  the system reports a crash.
# TRACY_ONLY_LOCALHOST stays off: a computer has to reach the phone.
#
# delayed-init-option.patch exports TRACY_DELAYED_INIT, which Tracy's CMake has
# no option for. listen-again.patch adds tracy::ListenAgain(), which opens the
# port again after iOS suspended the app and took it.
# ---------------------------------------------------------------------------
include_guard(GLOBAL)

option(ICL_ENABLE_TRACY "Enable Tracy profiler instrumentation" OFF)
if(NOT ICL_ENABLE_TRACY)
    return()
endif()

foreach(_option IN ITEMS ENABLE ON_DEMAND MANUAL_LIFETIME DELAYED_INIT NO_CRASH_HANDLER)
    set(TRACY_${_option} ON CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)
endforeach()
set(TRACY_ONLY_LOCALHOST OFF CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)
set(TRACY_STATIC ON CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)
# Without this, a connected profiler can read any file that the app can open and that is older than the app.
set(TRACY_NO_CODE_TRANSFER ON CACHE BOOL "Tracy client option (cmake/TracyClient.cmake)" FORCE)

find_package(Git REQUIRED)
include(FetchContent)
FetchContent_Declare(Tracy
    URL "https://github.com/wolfpld/tracy/archive/refs/tags/v0.14.1.tar.gz"
    URL_HASH SHA512=53912d7563e595812b37bc55fd40508cfd8e5c42d48d957a73b6b7d18bf1287b3f795c10c9a986bf7b906d5b5bebe13b02216e563e794d0a82b2783e8ce5510b
    # The ceiling keeps git from finding this repository, which holds the build directory: inside one,
    # `git apply` skips these files and says nothing.
    PATCH_COMMAND "${CMAKE_COMMAND}" -E env "GIT_CEILING_DIRECTORIES=${CMAKE_BINARY_DIR}/_deps"
        "${GIT_EXECUTABLE}" -c core.autocrlf=false apply --ignore-whitespace
        "${CMAKE_CURRENT_LIST_DIR}/tracy/delayed-init-option.patch"
        "${CMAKE_CURRENT_LIST_DIR}/tracy/listen-again.patch"
    EXCLUDE_FROM_ALL
    SYSTEM
    OVERRIDE_FIND_PACKAGE)
