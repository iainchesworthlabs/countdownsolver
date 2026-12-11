# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
#
#   countdown_add_web_site(<target> WEB_DIR <dir> TITLE <title> FILES <source> <name>...)
#
# Makes the browser build of <target> a folder, <build>/site, that any static host can serve: the
# page, its script and style, Qt's loader, the module (.js and .wasm.gz) and the listed files.
# The WebAssembly is stored compressed and the page unpacks it, because the host does not compress
# a file that large (docs/web.md). Qt's own page is not used: it has no content security policy.
# Only for the Emscripten target; the caller guards it.

function(countdown_add_web_site target)
    cmake_parse_arguments(ARG "" "WEB_DIR;TITLE" "FILES" ${ARGN})

    set_target_properties(${target} PROPERTIES
        NO_WASM_DEFAULT_FILES TRUE
        # The name start.js calls.
        QT_WASM_EXPORT_NAME countdownsolver_entry)

    # Embind builds its call stubs with `new Function` unless told not to, which the page's
    # content security policy forbids.
    target_link_options(${target} PRIVATE "SHELL:-s DYNAMIC_EXECUTION=0")

    set(COUNTDOWN_WEB_TITLE "${ARG_TITLE}")
    set(site_dir "${CMAKE_BINARY_DIR}/site")
    configure_file("${ARG_WEB_DIR}/index.html.in" "${CMAKE_CURRENT_BINARY_DIR}/web/index.html" @ONLY)

    set(qt_loader "${QT6_INSTALL_PREFIX}/plugins/platforms/qtloader.js")
    if(NOT EXISTS "${qt_loader}")
        message(FATAL_ERROR "Qt's loader was not found at ${qt_loader}")
    endif()

    set(copies "")
    while(ARG_FILES)
        list(POP_FRONT ARG_FILES source name)
        list(APPEND copies COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${source}" "${site_dir}/${name}")
    endwhile()

    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND "${CMAKE_COMMAND}" -E make_directory "${site_dir}"
        COMMAND "${CMAKE_COMMAND}"
            "-DGZIP_INPUT=$<TARGET_FILE_DIR:${target}>/${target}.wasm"
            "-DGZIP_OUTPUT=${site_dir}/${target}.wasm.gz"
            -P "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/GzipFile.cmake"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "$<TARGET_FILE_DIR:${target}>/${target}.js"
            "${CMAKE_CURRENT_BINARY_DIR}/web/index.html"
            "${ARG_WEB_DIR}/page.css"
            "${ARG_WEB_DIR}/start.js"
            "${qt_loader}"
            "${site_dir}"
        ${copies}
        COMMENT "Assembling the web site in ${site_dir}"
        VERBATIM)
    set_property(TARGET ${target} APPEND PROPERTY LINK_DEPENDS
        "${ARG_WEB_DIR}/page.css" "${ARG_WEB_DIR}/start.js")
endfunction()
