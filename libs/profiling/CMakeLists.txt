# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# countdown::profiling - Tracy's zones and the switch that starts the profiler
# (docs/profiling.md). The choice is a directory and a source file, not a macro:
# tracy/ or none/ for countdown/profiling/zones.hpp, and control_tracy.cpp or
# control_none.cpp.
# ---------------------------------------------------------------------------
if(ICL_ENABLE_TRACY)
    set(profiling_variant tracy)
else()
    set(profiling_variant none)
endif()

add_library(countdown_profiling STATIC "src/control_${profiling_variant}.cpp")
add_library(countdown::profiling ALIAS countdown_profiling)
target_include_directories(countdown_profiling
    PUBLIC
        "${CMAKE_CURRENT_SOURCE_DIR}/include"
        "${CMAKE_CURRENT_SOURCE_DIR}/${profiling_variant}")
target_compile_features(countdown_profiling PUBLIC cxx_std_23)
# icl::tracy is PUBLIC: the zones of a target that links this one are Tracy's macros.
target_link_libraries(countdown_profiling
    PUBLIC icl::tracy
    PRIVATE
        icl::warnings
        $<$<NOT:$<CONFIG:Debug>>:icl::hardening>
        countdown::sanitizers
        icl::coverage)
