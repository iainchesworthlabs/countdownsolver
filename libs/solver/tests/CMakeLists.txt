# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# The library's tests. Catch2 provides both the framework and CTest integration.
# ---------------------------------------------------------------------------
find_package(Catch2 3 REQUIRED)
include(Catch)

# --- Unit tests: fast, isolated, one behaviour each -----------------------
add_executable(countdown_unit_tests
    unit/operation_test.cpp
    unit/numbers_test.cpp
    unit/letters_test.cpp
    unit/conundrum_test.cpp
    unit/version_test.cpp
    unit/alphabet_test.cpp
    unit/dictionary_i18n_test.cpp
    unit/random_test.cpp
    unit/word_check_test.cpp
    unit/numbers_check_test.cpp
    unit/scoring_test.cpp
    unit/statistics_test.cpp
    unit/numbers_search_test.cpp
    unit/difficulty_test.cpp
    unit/draw_test.cpp
    unit/rounds_test.cpp
    unit/utf8_test_support.hpp)

target_link_libraries(countdown_unit_tests
    PRIVATE
        countdown::solver
        icl::warnings
        countdown::sanitizers
        icl::coverage
        Catch2::Catch2WithMain)

countdown_deploy_sanitizer_runtime(countdown_unit_tests)

# DISCOVERY_MODE PRE_TEST: default POST_BUILD discovery runs the freshly
# linked (ASan-instrumented) binary immediately after build to list its
# tests. That collides with CodeQL's manual build-mode analysis, which
# preloads its own trace library (LD_PRELOAD) into every subprocess of
# `cmake --build` - ASan then aborts because it isn't the first-loaded
# library. PRE_TEST defers discovery to `ctest` invocation instead, which
# CodeQL's job never runs, while ci.yml's `ctest --preset ...` step (which
# does) is unaffected either way.
catch_discover_tests(countdown_unit_tests
    DISCOVERY_MODE PRE_TEST
    PROPERTIES LABELS unit)

# --- Integration tests: exercise several components together --------------
add_executable(countdown_integration_tests
    integration/solver_integration_test.cpp
    integration/english_rounds_test.cpp
    integration/daily_test.cpp)

target_compile_definitions(countdown_integration_tests PRIVATE
    "COUNTDOWN_TEST_DATA_DIR=\"${CMAKE_CURRENT_SOURCE_DIR}/data\""
    "COUNTDOWN_DICTIONARY_PATH=\"${CMAKE_SOURCE_DIR}/apps/countdownsolver/resources/dictionary/words_en.txt\"")

target_link_libraries(countdown_integration_tests
    PRIVATE
        countdown::solver
        icl::warnings
        countdown::sanitizers
        icl::coverage
        Catch2::Catch2WithMain)

countdown_deploy_sanitizer_runtime(countdown_integration_tests)

# See the DISCOVERY_MODE comment above countdown_unit_tests's
# catch_discover_tests call.
catch_discover_tests(countdown_integration_tests
    DISCOVERY_MODE PRE_TEST
    PROPERTIES LABELS integration)

# ---------------------------------------------------------------------------
# Benchmarks: Catch2's own BENCHMARK() macros, timing the library's hot
# paths against the real bundled dictionary (140k words) - the same data
# every Solver loads, not the small libs/solver/tests/data/ fixture. Deliberately NOT
# registered with catch_discover_tests/add_test: statistical timing isn't a
# pass/fail CTest gate, and running it under Debug+ASan (as every CI preset
# does for the suites above) would make its numbers meaningless - build and
# run `countdown_benchmark_tests` directly, ideally from a Release configure,
# when checking for a regression like the one that made a single
# countdownsolver_tests slot rebuild this same dictionary 15 times over (see
# app_tests_main.cpp's shared Solver instance, in apps/countdownsolver/tests/).
# ---------------------------------------------------------------------------
find_package(Threads REQUIRED)

add_executable(countdown_benchmark_tests
    ../bench/dictionary_benchmark.cpp
    ../bench/engine_benchmark.cpp)

target_compile_definitions(countdown_benchmark_tests PRIVATE
    "COUNTDOWN_DICTIONARY_PATH=\"${CMAKE_SOURCE_DIR}/apps/countdownsolver/resources/dictionary/words_en.txt\"")

target_link_libraries(countdown_benchmark_tests
    PRIVATE
        countdown::solver
        icl::warnings
        Threads::Threads
        Catch2::Catch2WithMain)
