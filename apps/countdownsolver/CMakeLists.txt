# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# countdownsolver - the Qt6 Quick (QML) GUI. All game logic lives in
# countdown::solver; this target is presentation + platform glue only.
# ---------------------------------------------------------------------------
find_package(Qt6 6.8 REQUIRED COMPONENTS Core Quick Gui QuickControls2 LinguistTools)

# The numbers solve runs on a thread pool, except in the browser, where the
# single-threaded Qt kit has no threads: a host would have to send cross-origin
# isolation headers for the threaded one. CMake picks the file; there is no #if.
if(EMSCRIPTEN)
    set(COUNTDOWN_ASYNC_SOURCE async/single_thread/solve_numbers_async.cpp async/single_thread/run_async.cpp)
    set(COUNTDOWN_ASYNC_LIBRARY "")
else()
    find_package(Qt6 6.8 REQUIRED COMPONENTS Concurrent)
    set(COUNTDOWN_ASYNC_SOURCE async/threaded/solve_numbers_async.cpp async/threaded/run_async.cpp)
    set(COUNTDOWN_ASYNC_LIBRARY Qt6::Concurrent)
endif()

# CI-confirmed Qt 6.8.3-for-iOS-kit packaging gap: ~30 plugin targets (image
# format plugins, platform integration plugins, qmltooling debug/profiler
# plugins, and the Apple-specific permission/TLS/reachability plugins) don't
# export QT_DEFAULT_PLUGIN at all. Qt6/QtPublicPluginHelpers.cmake's plugin
# auto-linkage genex reads that property directly, unwrapped, as one operand
# of a $<AND:...>; an unset property is an empty string, and CMake's Generate
# phase hard-errors ("Parameters to $<AND> must resolve to either '0' or
# '1'") rather than treating empty as falsy - confirmed identical on both
# CMake 4.3.3 and 4.0.3, ruling out a CMake-version-specific cause. No
# matching upstream Qt bug report found for this exact error. The desktop Qt
# 6.8.3 kit exports this property correctly on every one of these plugins
# that exists there too (verified directly against that kit's own
# Targets.cmake files); restore the same values it uses. The genex is
# evaluated lazily at Generate time, so setting the property here - any
# point after find_package(Qt6) creates these IMPORTED targets - is visible
# by the time it's read, regardless of directory/scope. iOS-only: none of
# these targets exist on other platforms, so the if(TARGET ...) guards make
# this an inert no-op everywhere else.
if(IOS)
    # Matches the desktop Qt 6.8.3 kit's own QT_DEFAULT_PLUGIN value for each
    # (image format plugins, qmltooling debug/profiler plugins), plus a
    # reasoned default for the six Apple-only plugins that have no desktop
    # equivalent to compare against: "1" for the platform-integration plugin
    # (QIOSIntegrationPlugin, the iOS analogue of QWindowsIntegrationPlugin/
    # QCocoaIntegrationPlugin - required for the app to run at all), the TLS
    # backend (QSecureTransportBackendPlugin, the Apple analogue of
    # QSchannelBackendPlugin/QTlsBackendOpenSSLPlugin - needed for HTTPS to
    # work out of the box), and network reachability monitoring
    # (QSCNetworkReachabilityNetworkInformationPlugin, base infrastructure,
    # not an opt-in feature).
    foreach(_countdown_ios_plugin IN ITEMS
            QDebugMessageServiceFactoryPlugin
            QGifPlugin
            QICOPlugin
            QIOSIntegrationPlugin
            QJpegPlugin
            QLocalClientConnectionFactoryPlugin
            QQmlDebugServerFactoryPlugin
            QQmlDebuggerServiceFactoryPlugin
            QQmlInspectorServiceFactoryPlugin
            QQmlNativeDebugConnectorFactoryPlugin
            QQmlNativeDebugServiceFactoryPlugin
            QQmlPreviewServiceFactoryPlugin
            QQmlProfilerServiceFactoryPlugin
            QQuickProfilerAdapterFactoryPlugin
            QSCNetworkReachabilityNetworkInformationPlugin
            QSecureTransportBackendPlugin
            QSvgIconPlugin
            QSvgPlugin
            QTcpServerConnectionFactoryPlugin)
        if(TARGET Qt6::${_countdown_ios_plugin})
            set_target_properties(Qt6::${_countdown_ios_plugin} PROPERTIES QT_DEFAULT_PLUGIN "1")
        endif()
    endforeach()

    # "0" (opt-in only, not auto-linked): matches the desktop kit's own value
    # for the platform-integration alternates and TUIO touch plugin; for the
    # six Darwin permission plugins and the optional photo-library picker,
    # this app requests none of the matching Info.plist usage-description
    # keys (NSCameraUsageDescription etc.), so auto-linking them would risk a
    # runtime crash the first time Qt's permission-check code path is hit
    # without one present - "0" here isn't just a safe guess, it matches
    # this app's actual Info.plist.in content.
    foreach(_countdown_ios_plugin IN ITEMS
            QDarwinBluetoothPermissionPlugin
            QDarwinCalendarPermissionPlugin
            QDarwinCameraPermissionPlugin
            QDarwinContactsPermissionPlugin
            QDarwinLocationPermissionPlugin
            QDarwinMicrophonePermissionPlugin
            QIosOptionalPlugin_NSPhotoLibraryPlugin
            QMinimalIntegrationPlugin
            QOffscreenIntegrationPlugin
            QTlsBackendCertOnlyPlugin
            QTuioTouchPlugin)
        if(TARGET Qt6::${_countdown_ios_plugin})
            set_target_properties(Qt6::${_countdown_ios_plugin} PROPERTIES QT_DEFAULT_PLUGIN "0")
        endif()
    endforeach()
endif()

qt_standard_project_setup(REQUIRES 6.5)

# QML files live under qml/components/ and qml/pages/ as well as qml/ itself;
# NEW makes qt_add_qml_module generate a qmldir for each of those extra
# directories so types resolve without hand-written qmldir files.
qt_policy(SET QTP0004 NEW)

# Select the single platform implementation for the target OS. No #ifdefs: CMake
# decides which translation unit is compiled. ANDROID/IOS must be checked
# before WIN32/APPLE/UNIX: CMake sets ANDROID alongside UNIX, and IOS alongside
# APPLE, when cross-compiling for those targets. Emscripten sets UNIX too.
if(EMSCRIPTEN)
    set(COUNTDOWN_PLATFORM_SOURCE platform/wasm/platform_wasm.cpp)
elseif(ANDROID)
    set(COUNTDOWN_PLATFORM_SOURCE platform/android/platform_android.cpp)
elseif(IOS)
    set(COUNTDOWN_PLATFORM_SOURCE platform/ios/platform_ios.cpp)
elseif(WIN32)
    set(COUNTDOWN_PLATFORM_SOURCE platform/windows/platform_windows.cpp)
elseif(APPLE)
    set(COUNTDOWN_PLATFORM_SOURCE platform/macos/platform_macos.cpp)
elseif(UNIX)
    set(COUNTDOWN_PLATFORM_SOURCE platform/linux/platform_linux.cpp)
else()
    message(FATAL_ERROR "Unsupported target platform")
endif()

# Sound and haptics (platform/feedback_device.hpp): one implementation per
# platform, each using what the system already has, so the app needs no Qt
# module beyond the ones it had. macOS and iOS share their sound code.
# Sharing the Daily result: the share sheet where there is one, the clipboard elsewhere.
if(EMSCRIPTEN)
    set(COUNTDOWN_SHARE_SOURCE platform/wasm/share_wasm.cpp)
elseif(ANDROID)
    set(COUNTDOWN_SHARE_SOURCE platform/android/share_android.cpp)
elseif(IOS)
    set(COUNTDOWN_SHARE_SOURCE platform/ios/share_ios.mm)
    set_source_files_properties(platform/ios/share_ios.mm PROPERTIES COMPILE_OPTIONS "-fobjc-arc")
else()
    set(COUNTDOWN_SHARE_SOURCE platform/desktop/share_desktop.cpp)
endif()

# The Developer card's profiler (docs/profiling.md). The device's addresses need Qt Network, which
# only a build with Tracy asks for.
if(ICL_ENABLE_TRACY)
    find_package(Qt6 6.8 REQUIRED COMPONENTS Network)
    set(COUNTDOWN_ADDRESSES_SOURCE developer/tracy/device_addresses.cpp)
    set(COUNTDOWN_ADDRESSES_LIBRARY Qt6::Network)
else()
    set(COUNTDOWN_ADDRESSES_SOURCE developer/none/device_addresses.cpp)
    set(COUNTDOWN_ADDRESSES_LIBRARY "")
endif()

set(COUNTDOWN_FEEDBACK_LIBRARIES "")
if(EMSCRIPTEN)
    set(COUNTDOWN_FEEDBACK_SOURCES platform/wasm/feedback_wasm.cpp)
elseif(ANDROID)
    set(COUNTDOWN_FEEDBACK_SOURCES platform/android/feedback_android.cpp)
elseif(IOS)
    enable_language(OBJCXX)
    set(COUNTDOWN_FEEDBACK_SOURCES platform/ios/feedback_ios.mm platform/apple/system_sounds.cpp)
    set_source_files_properties(platform/ios/feedback_ios.mm PROPERTIES COMPILE_OPTIONS "-fobjc-arc")
    set(COUNTDOWN_FEEDBACK_LIBRARIES "-framework AudioToolbox" "-framework CoreFoundation"
        "-framework UIKit")
elseif(WIN32)
    set(COUNTDOWN_FEEDBACK_SOURCES platform/windows/feedback_windows.cpp)
    set(COUNTDOWN_FEEDBACK_LIBRARIES winmm)
elseif(APPLE)
    set(COUNTDOWN_FEEDBACK_SOURCES platform/macos/feedback_macos.cpp platform/apple/system_sounds.cpp)
    set(COUNTDOWN_FEEDBACK_LIBRARIES "-framework AudioToolbox" "-framework CoreFoundation")
else()
    set(COUNTDOWN_FEEDBACK_SOURCES platform/linux/feedback_linux.cpp)
endif()

# ---------------------------------------------------------------------------
# countdownsolver_core - the Solver QObject facade + platform glue, split out
# as a static library so it can be linked into a Qt Test binary (apps/countdownsolver/tests)
# without pulling in Quick/Gui/QuickControls2. countdownsolver below is then
# just the QML-loading executable shell over this core.
# ---------------------------------------------------------------------------
qt_add_library(countdownsolver_core STATIC
    solver.cpp
    solver.hpp
    preferences.cpp
    preferences.hpp
    share/share_service.cpp
    share/share_service.hpp
    platform/share_device.hpp
    ${COUNTDOWN_SHARE_SOURCE}
    game/game.cpp
    game/game.hpp
    game/game_store.cpp
    game/game_store.hpp
    game/round_clock.cpp
    game/round_clock.hpp
    async/run_async.hpp
    developer/developer_model.cpp
    developer/developer_model.hpp
    developer/device_addresses.hpp
    ${COUNTDOWN_ADDRESSES_SOURCE}
    language_codes.cpp
    language_codes.hpp
    platform/platform.hpp
    platform/feedback_device.hpp
    feedback/feedback_controller.cpp
    feedback/feedback_controller.hpp
    feedback/clip_file.cpp
    feedback/clip_file.hpp
    ${COUNTDOWN_FEEDBACK_SOURCES}
    logging/logging.hpp
    logging/logging.cpp
    ${COUNTDOWN_ASYNC_SOURCE}
    ${COUNTDOWN_PLATFORM_SOURCE})

target_include_directories(countdownsolver_core PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}")

target_link_libraries(countdownsolver_core
    PUBLIC
        countdown::solver
        countdown::profiling
        Qt6::Core
        Qt6::Gui
        ${COUNTDOWN_ASYNC_LIBRARY}
    PRIVATE
        ${COUNTDOWN_FEEDBACK_LIBRARIES}
        ${COUNTDOWN_ADDRESSES_LIBRARY}
        icl::warnings
        $<$<NOT:$<CONFIG:Debug>>:icl::hardening>
        countdown::sanitizers
        icl::coverage)

# std::getenv is flagged "unsafe" by the MSVC CRT; the usage is correct and
# portable, so silence that specific deprecation for this target only. This
# also fires under clang-cl (CXX_COMPILER_ID "Clang"), which uses the same
# MSVC CRT headers/annotations on Windows.
target_compile_definitions(countdownsolver_core PRIVATE
    "$<$<OR:$<CXX_COMPILER_ID:MSVC>,$<AND:$<PLATFORM_ID:Windows>,$<CXX_COMPILER_ID:Clang>>>:_CRT_SECURE_NO_WARNINGS>")

# The version header is generated by the library's build-time stamp target.
add_dependencies(countdownsolver_core countdown_version)

# Bundles the default word list into countdownsolver_core (not just the
# countdownsolver executable) as a Qt resource, so anything that constructs a
# Solver - the real app, but also apps/countdownsolver/tests and apps/countdownsolver/ui-tests's Qt Test binaries,
# which link countdownsolver_core directly and never link countdownsolver itself -
# gets a complete dictionary. Consumers must link this target with
# $<LINK_LIBRARY:WHOLE_ARCHIVE,countdownsolver_core> (see below): like
# countdownsolver_qml, nothing calls into the generated resource-registration
# object file directly, so a plain link would let the archive-member-elision
# linker default drop it and QFile(":/dictionary/words_en.txt") would silently
# open nothing.
#
# A list that tools/build_word_list_<code>.py builds also has a words_<code>.json beside it, which
# holds the licence entry for the third-party licences screen (Solver::wordListLicences).
set(countdown_word_list_files resources/dictionary/words_en.txt)
foreach(code IN ITEMS fr de es ar he yi)
    list(APPEND countdown_word_list_files resources/dictionary/words_${code}.txt)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/resources/dictionary/words_${code}.json")
        list(APPEND countdown_word_list_files resources/dictionary/words_${code}.json)
    endif()
endforeach()
qt_add_resources(countdownsolver_core "dictionary"
    PREFIX "/dictionary"
    BASE "resources/dictionary"
    FILES ${countdown_word_list_files})

# The sound effects, synthesised by tools/build_sounds.py (resources/sounds/README.md).
qt_add_resources(countdownsolver_core "sounds"
    PREFIX "/sounds"
    BASE "resources/sounds"
    FILES
        resources/sounds/pick.wav
        resources/sounds/combine.wav
        resources/sounds/reject.wav
        resources/sounds/time_up.wav
        resources/sounds/exact.wav
        resources/sounds/tick_1.wav
        resources/sounds/tick_2.wav
        resources/sounds/tick_3.wav
        resources/sounds/tick_4.wav
        resources/sounds/tick_5.wav
        resources/sounds/tick_6.wav
        resources/sounds/tick_7.wav
        resources/sounds/tick_8.wav
        resources/sounds/tick_9.wav
        resources/sounds/tick_10.wav
        resources/sounds/step_1.wav
        resources/sounds/step_2.wav
        resources/sounds/step_3.wav
        resources/sounds/step_4.wav
        resources/sounds/step_5.wav
        resources/sounds/step_6.wav)

# The English word list's licences ask for their text to travel with it. The licences
# dialog shows it.
set_source_files_properties("${PROJECT_SOURCE_DIR}/LICENSES/LicenseRef-SCOWL.txt"
    PROPERTIES QT_RESOURCE_ALIAS "word-list.txt")
# The texts of the licences that apply to the app itself, to Qt and to the typefaces are bundled
# the same way, so that the licences dialog can show them (Solver::licenceText).
# Qt's licence text is bundled from resources/licences, where REUSE.toml puts it under the LGPL:
# the copy in LICENSES is only used by that tag, and the REUSE check wants a file under each text.
set_source_files_properties("${PROJECT_SOURCE_DIR}/LICENSES/GPL-3.0-or-later.txt"
    PROPERTIES QT_RESOURCE_ALIAS "GPL-3.0-or-later.txt")
set_source_files_properties("${CMAKE_CURRENT_SOURCE_DIR}/resources/licences/LGPL-3.0-only.txt"
    PROPERTIES QT_RESOURCE_ALIAS "LGPL-3.0-only.txt")
foreach(font IN ITEMS Barlow BarlowCondensed Cairo NotoSansHebrew)
    set_source_files_properties("${CMAKE_CURRENT_SOURCE_DIR}/resources/fonts/${font}-OFL.txt"
        PROPERTIES QT_RESOURCE_ALIAS "${font}-OFL.txt")
endforeach()
qt_add_resources(countdownsolver_core "licences"
    PREFIX "/licences"
    FILES
        "${PROJECT_SOURCE_DIR}/LICENSES/LicenseRef-SCOWL.txt"
        "${PROJECT_SOURCE_DIR}/LICENSES/GPL-3.0-or-later.txt"
        "${CMAKE_CURRENT_SOURCE_DIR}/resources/licences/LGPL-3.0-only.txt"
        "${CMAKE_CURRENT_SOURCE_DIR}/resources/fonts/Barlow-OFL.txt"
        "${CMAKE_CURRENT_SOURCE_DIR}/resources/fonts/BarlowCondensed-OFL.txt"
        "${CMAKE_CURRENT_SOURCE_DIR}/resources/fonts/Cairo-OFL.txt"
        "${CMAKE_CURRENT_SOURCE_DIR}/resources/fonts/NotoSansHebrew-OFL.txt")
# Only a build with the profiler has its licence, and the dialog lists what the build has.
if(ICL_ENABLE_TRACY)
    set_source_files_properties("${CMAKE_CURRENT_SOURCE_DIR}/resources/licences/Tracy.txt"
        PROPERTIES QT_RESOURCE_ALIAS "Tracy.txt")
    qt_add_resources(countdownsolver_core "tracy_licence"
        PREFIX "/licences"
        FILES "${CMAKE_CURRENT_SOURCE_DIR}/resources/licences/Tracy.txt")
endif()

# ---------------------------------------------------------------------------
# countdownsolver_qml - the "Countdown" QML module (Main shell, Theme/AppState
# singletons, components, pages), as its own static backing library rather
# than embedded directly in countdownsolver. This lets apps/countdownsolver/ui-tests link the exact
# same compiled module into a separate Qt Quick Test executable without
# duplicating the QML_FILES list against out-of-tree paths.
#
# Two things this needs that a plain STATIC + target_link_libraries doesn't
# give for free:
#   - A SHARED backing library ends up with no direct symbol references from
#     countdownsolver (all interaction is runtime QML resource lookup, not C++
#     calls), so the default GCC/Clang `--as-needed` linker behavior drops it
#     from DT_NEEDED entirely - the plugin .so never loads, so its Qt
#     resource-registration static initializers never run, and `import
#     Countdown` fails at runtime with "qmldir file not found".
#   - qt_add_qml_module's "no separate plugin" resource-embedding only
#     applies when the backing target IS the final executable; for a
#     STATIC library consumed by a *dynamically*-linked prebuilt Qt (as used
#     here), qt6_import_qml_plugins() - the usual fix for statically-linked
#     QML modules - is designed for fully static Qt builds and doesn't import
#     it either.
# STATIC + forcing the archive to link in full (see the WHOLE_ARCHIVE wraps
# below) sidesteps both: the module's resource-registration object files are
# always retained regardless of symbol usage, with no runtime plugin-file
# discovery/dlopen path to get wrong.
# ---------------------------------------------------------------------------
qt_add_library(countdownsolver_qml STATIC)

# Theme and AppState are QML singletons. This must run before
# qt_add_qml_module below: that call reads QT_QML_SINGLETON_TYPE off each
# QML_FILES entry to decide whether to emit a `singleton` qmldir line, so
# setting it afterwards silently registers both as plain (non-singleton)
# types and every Theme.*/AppState.* binding in the app resolves to
# undefined at runtime.
set_source_files_properties(qml/Theme.qml qml/Motion.qml qml/AppState.qml qml/FormFactor.qml
    qml/Metrics.qml qml/Feedback.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(countdownsolver_qml
    URI Countdown
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/Theme.qml
        qml/Motion.qml
        qml/AppState.qml
        qml/FormFactor.qml
        qml/Metrics.qml
        qml/Feedback.qml
        qml/components/ArcadeSurface.qml
        qml/components/Icon.qml
        qml/components/ArcadeButton.qml
        qml/components/Chip.qml
        qml/components/ScoreBadge.qml
        qml/components/StreakBadge.qml
        qml/components/RoundTimer.qml
        qml/components/ModeCard.qml
        qml/components/ResultBanner.qml
        qml/components/Sheet.qml
        qml/components/SideRail.qml
        qml/components/Card.qml
        qml/components/SectionLabel.qml
        qml/components/Tile.qml
        qml/components/PadButton.qml
        qml/components/FlatButton.qml
        qml/components/NavItem.qml
        qml/components/FocusRing.qml
        qml/components/LinkButton.qml
        qml/components/SegControl.qml
        qml/components/SegChip.qml
        qml/components/AccentChip.qml
        qml/components/OnScreenKeyboard.qml
        qml/components/LicensesDialog.qml
        qml/components/BottomTabButton.qml
        qml/components/BottomTabBar.qml
        qml/components/ViewToggle.qml
        qml/components/PageHeader.qml
        qml/components/LiveRegion.qml
        qml/rounds/RoundPlayer.qml
        qml/rounds/LettersEntry.qml
        qml/rounds/LettersReveal.qml
        qml/rounds/NumbersEntry.qml
        qml/rounds/NumbersReveal.qml
        qml/rounds/ConundrumEntry.qml
        qml/rounds/ConundrumReveal.qml
        qml/components/ShareCard.qml
        qml/components/DeveloperCard.qml
        qml/solve/RatingChip.qml
        qml/solve/AllSolutions.qml
        qml/solve/WordCheck.qml
        qml/rounds/HostScoreboard.qml
        qml/rounds/HostChooser.qml
        qml/pages/HostPage.qml
        qml/pages/DailyPage.qml
        qml/pages/PlayPage.qml
        qml/pages/HomePage.qml
        qml/pages/SolvePage.qml
        qml/pages/NumbersPage.qml
        qml/pages/LettersPage.qml
        qml/pages/ConundrumPage.qml
        qml/pages/SettingsPage.qml
        qml/gallery/ComponentGallery.qml)

# The C++ that Qt generates from the QML ships as well.
target_link_libraries(countdownsolver_qml PRIVATE $<$<NOT:$<CONFIG:Debug>>:icl::hardening>)

# The window icon (taskbar/titlebar chrome at runtime, all platforms) is
# bundled as a Qt resource so main.cpp can load it as ":/icon/app_256.png"
# and hand it to QQuickWindow::setIcon() regardless of where the app is
# installed (QQuickWindow has no QML-facing `icon` property - see the
# comment in main.cpp). This resource is separate from the Windows .rc/.ico
# below, which only covers the exe file's own icon (Explorer, Alt+Tab before
# any window exists).
qt_add_resources(countdownsolver_qml "icon"
    PREFIX "/icon"
    BASE resources/icon
    FILES resources/icon/app_256.png)

# Windows exe icon (window/taskbar chrome + Explorer). qt_add_executable
# happily compiles a .rc source alongside main.cpp; the .ico it references
# is looked up relative to the .rc file's own directory by rc.exe, not the
# build dir, so no extra copy step is needed.
if(WIN32)
    set(COUNTDOWN_SOLVER_ICON_SOURCE resources/icon/app.rc)
endif()

qt_add_executable(countdownsolver
    main.cpp
    developer/frame_profiler.cpp
    developer/frame_profiler.hpp
    language_manager.cpp
    language_manager.hpp
    ${COUNTDOWN_SOLVER_ICON_SOURCE})

# ---------------------------------------------------------------------------
# Translations: French, German, Spanish, Arabic, Hebrew and Yiddish UI text.
# qt_add_translations() drives lupdate (scan for tr()/qsTr() calls, update the
# .ts files) and lrelease (compile them to .qm) at build time, and registers
# the .qm files as Qt resources so they're embedded in the binary. SOURCES is
# listed explicitly - the QML files already belong to countdownsolver_qml's
# sources so lupdate would find them either way, but solver.cpp's tr() calls
# live in the separate countdownsolver_core target and wouldn't be scanned
# without naming it here.
#
# Placed after qt_add_executable() above, WITH IMMEDIATE_CALL - both matter.
# Without IMMEDIATE_CALL, qt_add_translations() defers itself to run at the
# end of PROJECT_SOURCE_DIR's scope (the repo root), rather than running here
# in apps/countdownsolver's scope. That, in turn, made Qt6CoreMacros.cmake's
# _qt_internal_process_resource() (called internally to embed the .qm files
# as a resource on countdownsolver_qml) see CMAKE_CURRENT_SOURCE_DIR as the
# repo root while countdownsolver_qml's own SOURCE_DIR is apps/countdownsolver - a
# mismatch that macro treats as "the resource is being attached from a
# different directory than the target lives in", so it defensively wraps the
# embedding in a brand new target (named countdownsolver_qml_<resourcename>,
# i.e. countdownsolver_qml_countdownsolver_qml_translations) rather than
# attaching the generated file to countdownsolver_qml directly. That wrapper
# target and CountdownSolver_lrelease (the plain custom target
# qt_add_translations() also creates, to actually run lrelease) then both
# independently reference the same countdown_<lang>.qm output with no
# dependency edge between them - which Ninja tolerates (a file may be a
# dependency of more than one target) but Xcode's "new build system" rejects
# outright ("is attached to multiple targets ... not allowed by the Xcode
# 'new build system'"), confirmed against a real Qt 6.8.3/Xcode 16.4 CI run.
# IMMEDIATE_CALL runs this synchronously right here in apps/countdownsolver's own scope,
# matching countdownsolver_qml's SOURCE_DIR exactly, so that mismatch (and
# the wrapper target it produces) never arises in the first place - fixing
# the root cause rather than reactively wiring a dependency onto a target
# that isn't reliably visible to CMake script code by the time it exists
# (the failure mode of every previous attempt here, per git history).
# SOURCE_TARGETS isn't passed explicitly since IMMEDIATE_CALL's own
# auto-collection (qt6_collect_translation_source_targets) already walks
# every BUILDSYSTEM_TARGETS entry under CMAKE_CURRENT_SOURCE_DIR at the
# point it runs - apps/countdownsolver - which is why this must come after
# qt_add_executable() above, so countdownsolver itself (and its main.cpp/
# language_manager.cpp sources) is included in that scan too, not just
# countdownsolver_core and countdownsolver_qml.
#
# Behaviorally a no-op for every other platform here (Windows/Linux/macOS/
# Android): none of them care whether the .qm embedding goes through the
# extra wrapper target or attaches directly, so this isn't scoped to
# if(IOS) - it's just a strictly better outcome everywhere.
# ---------------------------------------------------------------------------
#
# countdown_en.ts holds only the strings with a count: "1 point", "2 points".
qt_add_translations(countdownsolver_qml
    IMMEDIATE_CALL
    PLURALS_TS_FILE
        translations/countdown_en.ts
    TS_FILES
        translations/countdown_fr.ts
        translations/countdown_de.ts
        translations/countdown_es.ts
        translations/countdown_ar.ts
        translations/countdown_he.ts
        translations/countdown_yi.ts
        translations/countdown_ja.ts
        translations/countdown_zh_CN.ts
    SOURCES
        qml/Main.qml
        qml/pages/NumbersPage.qml
        qml/pages/LettersPage.qml
        qml/pages/ConundrumPage.qml
        qml/pages/SettingsPage.qml
        solver.cpp)

# QT_ANDROID_PACKAGE_SOURCE_DIR points Qt's CMake integration at the directory
# holding AndroidManifest.xml (and androiddeployqt's other package inputs);
# MACOSX_BUNDLE_INFO_PLIST is CMake's own bundle-Info.plist mechanism, which
# also drives iOS bundles under the Xcode generator (MACOSX_BUNDLE ON below
# already triggers bundle output there). TARGETED_DEVICE_FAMILY "1,2" targets
# both iPhone and iPad, matching the responsive QML shell (see FormFactor.qml)
# that already covers phone/tablet, portrait/landscape on Android.
if(ANDROID)
    set_target_properties(countdownsolver PROPERTIES
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/platform/android"
        QT_ANDROID_PACKAGE_NAME "${COUNTDOWN_APPLICATION_ID}"
        QT_ANDROID_MIN_SDK_VERSION 28
        QT_ANDROID_TARGET_SDK_VERSION 36)
    # Google Play refuses a bundle whose versionCode it has already seen, and Qt's default
    # is 1. The release workflow passes the number of its run, which only grows.
    if(COUNTDOWN_BUILD_NUMBER)
        set_target_properties(countdownsolver PROPERTIES
            QT_ANDROID_VERSION_CODE "${COUNTDOWN_BUILD_NUMBER}")
    endif()
endif()

# The bundle identifier, the version and the copyright line of the macOS and iOS bundles.
# The identifier is COUNTDOWN_APPLICATION_ID, the same one Android and the Linux desktop
# entry use. CFBundleShortVersionString is the numeric project version; App Store Connect
# refuses a build without it.
if(APPLE)
    set_target_properties(countdownsolver PROPERTIES
        MACOSX_BUNDLE_GUI_IDENTIFIER "${COUNTDOWN_APPLICATION_ID}"
        MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
        MACOSX_BUNDLE_COPYRIGHT "Copyright (C) 2026 Iain Chesworth")
    if(COUNTDOWN_BUILD_NUMBER)
        set_target_properties(countdownsolver PROPERTIES
            MACOSX_BUNDLE_BUNDLE_VERSION "${COUNTDOWN_BUILD_NUMBER}")
    endif()
endif()

if(IOS)
    set_target_properties(countdownsolver PROPERTIES
        MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/Info.plist.in"
        XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY "1,2"
        # Points Xcode's asset catalog compiler at the AppIcon icon set
        # below to fill the CFBundleIconName "AppIcon" slot declared in
        # Info.plist.in - without this, Xcode has nothing to compile that
        # slot from and falls back to a blank placeholder icon on the home
        # screen (confirmed on a real device).
        XCODE_ATTRIBUTE_ASSETCATALOG_COMPILER_APPICON_NAME "AppIcon")

    # CMake (and the Xcode generator it drives) special-cases a source path
    # ending in .xcassets: naming the whole directory as a source, with
    # MACOSX_PACKAGE_LOCATION "Resources", is what tells Xcode to treat it
    # as an asset catalog to compile rather than a plain resource to copy
    # verbatim. AppIcon.appiconset/AppIcon-1024.png is a single 1024x1024
    # "universal" source image (Xcode 14+'s simplified single-size app
    # icon) - Xcode derives every smaller size from it at build time, so no
    # per-resolution PNG set is needed here.
    target_sources(countdownsolver PRIVATE
        "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/Assets.xcassets")
    set_source_files_properties(
        "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/Assets.xcassets"
        PROPERTIES MACOSX_PACKAGE_LOCATION "Resources")

    # Apple's privacy manifest (no tracking, no collected data, and the required-reason
    # APIs Qt's static build uses). On iOS the Resources location is the bundle root, which
    # is where App Store Connect looks for the app's own manifest.
    target_sources(countdownsolver PRIVATE
        "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/PrivacyInfo.xcprivacy")
    set_source_files_properties(
        "${CMAKE_CURRENT_SOURCE_DIR}/platform/ios/PrivacyInfo.xcprivacy"
        PROPERTIES MACOSX_PACKAGE_LOCATION "Resources")

    # Code signing is disabled project-wide by default (see the ios-base
    # CMake preset: CODE_SIGNING_ALLOWED/REQUIRED=NO), so unsigned CI builds
    # (ios-debug/ios-build) need no Apple Developer credentials at all. A
    # real signed release enables signing on THIS target only - not
    # project-wide - because the previous approach (release.yml passing
    # -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED/REQUIRED=YES globally on
    # the command line) makes Xcode try to sign every CMake-generated Xcode
    # target, including static libraries and Qt's internal QML-resource-
    # bundle targets that were never meant to be signed and have no bundle
    # identifier - confirmed on a real CI run ("Bundle identifier is
    # missing" on ~9 auxiliary targets). COUNTDOWN_IOS_SIGNING_TEAM/
    # COUNTDOWN_IOS_SIGNING_PROFILE are empty by default (unsigned build);
    # release.yml's signed-release job passes both via -D at configure time.
    if(COUNTDOWN_IOS_SIGNING_TEAM AND COUNTDOWN_IOS_SIGNING_PROFILE)
        set_target_properties(countdownsolver PROPERTIES
            XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED "YES"
            XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED "YES"
            XCODE_ATTRIBUTE_CODE_SIGN_STYLE "Manual"
            XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY "Apple Distribution"
            XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "${COUNTDOWN_IOS_SIGNING_TEAM}"
            XCODE_ATTRIBUTE_PROVISIONING_PROFILE_SPECIFIER "${COUNTDOWN_IOS_SIGNING_PROFILE}")
    endif()
endif()

# The typefaces Theme.qml names, all under the SIL Open Font License (see the
# accompanying *-OFL.txt files and DESIGN_SPEC.md), bundled so text renders the
# same wherever the app runs: Barlow for body text, Barlow Condensed for
# headings and numbers, Cairo for Arabic, Noto Sans Hebrew for Hebrew and
# Yiddish. Only countdownsolver needs these - no test target renders text that
# depends on them - so unlike the dictionary resource above, this lives directly
# on the final executable with no WHOLE_ARCHIVE dance required.
qt_add_resources(countdownsolver "fonts"
    PREFIX "/fonts"
    BASE "resources/fonts"
    FILES
        resources/fonts/Barlow-Medium.ttf
        resources/fonts/Barlow-SemiBold.ttf
        resources/fonts/Barlow-Bold.ttf
        resources/fonts/BarlowCondensed-Bold.ttf
        resources/fonts/BarlowCondensed-BoldItalic.ttf
        resources/fonts/BarlowCondensed-ExtraBold.ttf
        resources/fonts/BarlowCondensed-ExtraBoldItalic.ttf
        resources/fonts/Cairo.ttf
        resources/fonts/NotoSansHebrew.ttf)

# A browser gives Qt no system fonts, so the web version carries its own for Japanese and Chinese
# (tools/build_cjk_fonts.py). main() loads whatever is in this folder; LanguageManager says which of
# the two comes first. Elsewhere the system's fonts draw both languages.
if(EMSCRIPTEN)
    qt_add_resources(countdownsolver "fallback_fonts"
        PREFIX "/fonts/fallback"
        BASE "resources/fonts"
        FILES
            resources/fonts/NotoSansJP-Subset.ttf
            resources/fonts/NotoSansSC-Subset.ttf)
    qt_add_resources(countdownsolver "fallback_font_licences"
        PREFIX "/licences"
        BASE "resources/fonts"
        FILES
            resources/fonts/NotoSansJP-OFL.txt
            resources/fonts/NotoSansSC-OFL.txt)
endif()

target_link_libraries(countdownsolver
    PRIVATE
        $<LINK_LIBRARY:WHOLE_ARCHIVE,countdownsolver_core>
        $<LINK_LIBRARY:WHOLE_ARCHIVE,countdownsolver_qml>
        icl::warnings
        $<$<NOT:$<CONFIG:Debug>>:icl::hardening>
        countdown::sanitizers
        icl::coverage
        Qt6::Quick
        Qt6::Gui
        Qt6::QuickControls2)

# The version header is generated by the library's build-time stamp target.
add_dependencies(countdownsolver countdown_version)

countdown_deploy_sanitizer_runtime(countdownsolver)

# A debug build offers the component gallery (qml/gallery/); a release does not.
target_compile_definitions(countdownsolver PRIVATE
    "COUNTDOWN_DEBUG_BUILD=$<IF:$<CONFIG:Debug>,1,0>")

set_target_properties(countdownsolver PROPERTIES
    WIN32_EXECUTABLE ON
    MACOSX_BUNDLE ON
    # Read by both platform/ios/Info.plist.in (CFBundleName/CFBundleDisplayName)
    # and CMake's own default bundle plist template on a plain macOS build.
    # Left unset, CMake defaults it to the raw target name "countdownsolver",
    # which is what showed up as the home-screen label under the app icon on
    # a real device.
    MACOSX_BUNDLE_BUNDLE_NAME "Countdown Solver")

# ---------------------------------------------------------------------------
# Deploy Qt's runtime DLLs and QML plugins (Qt6Core/Gui/Qml/Quick, the
# platform plugin, QtQuick.Controls/Layouts, ...) next to the built exe so it
# runs directly from the build tree, matching how it would ship. Without
# this, countdownsolver.exe fails to start: the loader can't find the Qt DLLs
# and QML can't resolve QtQuick.Controls/Layouts imports.
# ---------------------------------------------------------------------------
if(WIN32)
    get_filename_component(COUNTDOWN_QT_BIN_DIR "${Qt6_DIR}/../../../bin" ABSOLUTE)
    find_program(COUNTDOWN_WINDEPLOYQT_EXECUTABLE
        NAMES windeployqt6 windeployqt
        HINTS "${COUNTDOWN_QT_BIN_DIR}")

    if(COUNTDOWN_WINDEPLOYQT_EXECUTABLE)
        # countdownsolver_tests and countdown_qml_tests (apps/countdownsolver/tests/CMakeLists.txt) run
        # their own windeployqt POST_BUILD step against this same
        # CMAKE_RUNTIME_OUTPUT_DIRECTORY and add_dependencies() on this target to
        # serialize behind it - see the comment there for why (concurrent
        # windeployqt processes race on shared destination files).
        add_custom_command(TARGET countdownsolver POST_BUILD
            COMMAND "${COUNTDOWN_WINDEPLOYQT_EXECUTABLE}"
                --qmldir "${CMAKE_CURRENT_SOURCE_DIR}/qml"
                --compiler-runtime
                "$<TARGET_FILE:countdownsolver>"
            COMMENT "Deploying Qt runtime dependencies for countdownsolver")
    else()
        message(WARNING
            "windeployqt not found next to Qt6 (looked in ${COUNTDOWN_QT_BIN_DIR}); "
            "countdownsolver.exe will not run standalone from the build tree.")
    endif()
endif()

# ---------------------------------------------------------------------------
# Install + Qt runtime deployment for packaging. qt_generate_deploy_app_script()
# is Qt's CMake-native replacement for windeployqt/macdeployqt at install
# time: it inspects the built target and emits an install(SCRIPT) that copies
# the Qt libraries/plugins the app actually uses next to it (or into the .app
# bundle on macOS). This is separate from the POST_BUILD windeployqt step
# above, which targets the build tree, not an install/package tree.
#
# Linux deploys Qt into a private directory of its own, with the launcher,
# desktop entry, metadata and icons: apps/countdownsolver/packaging/linux/InstallApp.cmake.
#
# Mobile (ANDROID/IOS) skips this entire block, same rationale as the CPack
# early-return in cmake/Packaging.cmake: real mobile packaging is
# androiddeployqt's generated APK/AAB and Xcode's archive+export, neither of
# which goes through `cmake --install`. Worse, on Android qt_add_executable()
# produces a MODULE (shared library) target rather than a true executable,
# so install(TARGETS ... RUNTIME DESTINATION ...) with no LIBRARY DESTINATION
# is a hard configure-time error there.
# ---------------------------------------------------------------------------
if(EMSCRIPTEN)
    include(WebSite)
    countdown_add_web_site(countdownsolver
        WEB_DIR "${CMAKE_CURRENT_SOURCE_DIR}/web"
        TITLE "Countdown Solver"
        FILES
            "${CMAKE_CURRENT_SOURCE_DIR}/resources/icon/app.svg" icon.svg
            "${PROJECT_SOURCE_DIR}/LICENSE" LICENSE.txt
            "${PROJECT_SOURCE_DIR}/LICENSES/LicenseRef-SCOWL.txt" word-list-licence.txt
            "${CMAKE_CURRENT_SOURCE_DIR}/web/notices.txt" notices.txt)
endif()

if(NOT (ANDROID OR IOS OR EMSCRIPTEN))
    include(GNUInstallDirs)

    if(WIN32 OR APPLE)
        install(TARGETS countdownsolver
            RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
            BUNDLE DESTINATION ".")

        qt_generate_deploy_app_script(
            TARGET countdownsolver
            OUTPUT_SCRIPT COUNTDOWN_SOLVER_DEPLOY_SCRIPT
            NO_UNSUPPORTED_PLATFORM_ERROR)
        install(SCRIPT "${COUNTDOWN_SOLVER_DEPLOY_SCRIPT}")
    else()
        # The release is built with a newer GCC than the oldest system it runs on
        # carries (GCC 16 against Ubuntu 24.04's libstdc++ 14), and <format> alone
        # references a libstdc++ symbol that only exists from GCC 16. The app
        # carries its own copy; Qt's libraries keep using the system's.
        if(COUNTDOWN_STATIC_LIBSTDCXX)
            target_link_options(countdownsolver PRIVATE -static-libstdc++ -static-libgcc)
        endif()
        include("${PROJECT_SOURCE_DIR}/apps/countdownsolver/packaging/linux/InstallApp.cmake")
    endif()
endif()
