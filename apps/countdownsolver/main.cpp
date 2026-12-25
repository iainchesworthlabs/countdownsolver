// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "developer/developer_model.hpp"
#include "developer/frame_profiler.hpp"
#include "feedback/feedback_controller.hpp"
#include "game/game.hpp"
#include "game/game_store.hpp"
#include "game/round_clock.hpp"
#include "language_manager.hpp"
#include "platform/share_device.hpp"
#include "preferences.hpp"
#include "share/share_service.hpp"
#include "solver.hpp"

#include "logging/logging.hpp"
#include "platform/feedback_device.hpp"
#include "platform/platform.hpp"

#include <countdown/profiling/zones.hpp>
#include <countdown/version.hpp>

#include <QDir>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlError>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QString>
#include <QTimer>

#include <cstdio>
#include <optional>
#include <string_view>

namespace {

[[nodiscard]] QString version_qstring() {
    return QString::fromUtf8(countdown::version_string.data(),
                             static_cast<qsizetype>(countdown::version_string.size()));
}

}  // namespace

int main(int argc, char* argv[]) {
    // Set before logging::install() below: on Android/iOS, platform::current()
    // resolves the config directory via QStandardPaths::AppConfigLocation,
    // which is built from these names. Both are static setters safely callable
    // before QGuiApplication is constructed.
    QGuiApplication::setApplicationName(QStringLiteral("Countdown Solver"));
    QGuiApplication::setOrganizationName(QStringLiteral("CountdownSolver"));

    // Installed before anything else so every subsequent qCDebug/qCWarning/...
    // call (including ones triggered by Qt/QML internals during startup) is
    // captured, not just those after QGuiApplication is constructed.
    countdown::app::logging::install();

    // Every custom control (FlatButton, PadButton, ...) customizes `background`/
    // `contentItem`; native styles (the default on Windows) silently ignore that
    // customization and fall back to OS-drawn chrome. "Basic" is the only style
    // that honors it everywhere, so Switch/Slider/etc. render as designed too.
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    // Informational flags are handled before Qt starts so they work headlessly.
    for (int i = 1; i < argc; ++i) {
        const std::string_view arg{argv[i]};
        if (arg == "--version" || arg == "-v") {
            countdown::platform::ensure_console_output();
            std::printf("%s\n", countdown::version_details().c_str());
            return 0;
        }
        if (arg == "--help" || arg == "-h") {
            countdown::platform::ensure_console_output();
            std::printf("Usage: countdownsolver [--version] [--help]\n");
            return 0;
        }
    }

    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationVersion(version_qstring());

    // Before anything worth measuring. Does nothing unless a switch on the Developer card is on.
    countdown::app::start_profiler_at_launch(countdown::app::program_profiler());

    // The typefaces Theme.qml names, bundled rather than assumed to be
    // installed (on Android and most other machines they are not). Barlow and
    // Barlow Condensed are static weights that register under their own family
    // names; Medium, SemiBold and ExtraBold join those families through the
    // typographic name.
    //
    // Barlow is Latin only. Cairo covers Arabic and Noto Sans Hebrew covers
    // Hebrew and Yiddish; Theme.qml switches to them by name when one of those
    // languages is active (see LanguageManager). Both are variable fonts with a
    // weight axis. Japanese and Chinese use the system's fonts, except in the web
    // version, which has none and carries its own in the fallback folder.
    for (const char* font :
         {"Barlow-Medium", "Barlow-SemiBold", "Barlow-Bold", "BarlowCondensed-Bold",
          "BarlowCondensed-BoldItalic", "BarlowCondensed-ExtraBold",
          "BarlowCondensed-ExtraBoldItalic", "Cairo", "NotoSansHebrew"}) {
        QFontDatabase::addApplicationFont(
            QStringLiteral(":/fonts/%1.ttf").arg(QLatin1String(font)));
    }
    const QDir fallback_fonts(QStringLiteral(":/fonts/fallback"));
    for (const QString& font : fallback_fonts.entryList(QDir::Files)) {
        QFontDatabase::addApplicationFont(fallback_fonts.filePath(font));
    }

    // Dictionary loading is deferred (see Solver::loadDictionaries below)
    // rather than done here in the constructor, so parsing/indexing the
    // ~1.2MB bundled word list doesn't block the window from appearing.
    countdown::app::Solver solver(nullptr, countdown::app::Solver::DictionaryLoad::kDeferred);

    // Held in an optional (rather than a plain stack object) so it can be
    // destroyed explicitly, before main() returns, rather than via the
    // default stack-unwind order. solver/language_manager are declared
    // below and would otherwise be destroyed *before* engine (C++ destroys
    // locals in reverse declaration order) - but engine's QML tree holds
    // both as context properties, and Qt nulls out a QML reference the
    // moment the underlying QObject is destroyed. Any binding still being
    // evaluated while the engine itself tears down (Theme.qml's singleton,
    // SettingsPage.qml, OnScreenKeyboard.qml all read languageManager) would
    // then see it as null and throw - reproduced on every close of a real
    // build, not just intermittently. Destroying engine first (see below)
    // ensures the whole QML tree is gone before solver/language_manager/
    // preferences are.
    std::optional<QQmlApplicationEngine> engine{std::in_place};

    // Installs translators and sets the initial layout direction before any
    // QML is loaded (loadFromModule() below), so the first frame already
    // renders translated and RTL-mirrored where appropriate.
    countdown::app::LanguageManager language_manager(app, *engine);
    language_manager.applyInitialLanguage();

    // Reads the saved theme/solver options now, for the same reason: Theme.qml
    // and AppState.qml seed themselves from it when they're first created, so
    // the first frame is already the saved theme rather than the default.
    countdown::app::Preferences preferences;

    // The game's saved data (Daily history, statistics, the Host game) and its backend.
    countdown::app::GameStore game_store;
    countdown::app::Game game(solver, COUNTDOWN_DEBUG_BUILD != 0);
    countdown::app::ShareService share_service(countdown::platform::make_share_device());
    qmlRegisterType<countdown::app::RoundClock>("Countdown", 1, 0, "RoundClock");

    countdown::app::DeveloperModel developer(countdown::app::program_profiler());
    QObject::connect(&app, &QGuiApplication::applicationStateChanged, &developer,
                     [&developer](Qt::ApplicationState state) {
                         if (state == Qt::ApplicationActive) {
                             developer.cameBack();
                         }
                     });

    // Plays the sounds and haptics, as far as those preferences allow.
    countdown::app::FeedbackController feedback_player(preferences,
                                                       countdown::platform::make_feedback_device());

    // Cheap - dictionaries haven't loaded yet (see the deferred
    // loadDictionaries() call below), so this only records which alphabet/
    // word list the first load should use; every subsequent language
    // switch reloads immediately via this same connection.
    solver.setLanguageCode(language_manager.currentLanguage());
    QObject::connect(&language_manager, &countdown::app::LanguageManager::currentLanguageChanged,
                     &solver, [&language_manager, &solver]() {
                         solver.setLanguageCode(language_manager.currentLanguage());
                     });

    engine->rootContext()->setContextProperty(QStringLiteral("solver"), &solver);
    engine->rootContext()->setContextProperty(QStringLiteral("game"), &game);
    engine->rootContext()->setContextProperty(QStringLiteral("gameStore"), &game_store);
    engine->rootContext()->setContextProperty(QStringLiteral("shareService"), &share_service);
    engine->rootContext()->setContextProperty(QStringLiteral("languageManager"), &language_manager);
    engine->rootContext()->setContextProperty(QStringLiteral("preferences"), &preferences);
    engine->rootContext()->setContextProperty(QStringLiteral("feedbackPlayer"), &feedback_player);
    engine->rootContext()->setContextProperty(QStringLiteral("developer"), &developer);
    // True in a debug build only (apps/countdownsolver/CMakeLists.txt): Main.qml then offers
    // the component gallery.
    engine->rootContext()->setContextProperty(QStringLiteral("debugBuild"),
                                              COUNTDOWN_DEBUG_BUILD != 0);

    QObject::connect(&*engine, &QQmlApplicationEngine::warnings, &app,
                     [](const QList<QQmlError>& warnings) {
                         for (const QQmlError& warning : warnings) {
                             qCWarning(lcQml) << warning.toString();
                         }
                     });

    QObject::connect(
        &*engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        [](const QUrl& url) {
            qCCritical(lcQml) << "failed to create QML root object from" << url;
            QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection);

    {
        COUNTDOWN_PROFILE_ZONE("app: load qml");
        engine->loadFromModule("Countdown", "Main");
    }

    // QQuickWindow::setIcon() has no QML-facing equivalent (unlike QWindow,
    // QQuickWindow never grew an `icon` property - see QTBUG-31601), so the
    // window/taskbar icon has to be set here in C++ rather than in Main.qml.
    // This is separate from the Windows .rc/.ico (apps/countdownsolver/CMakeLists.txt),
    // which only covers the exe file's own icon in Explorer/Alt-Tab before
    // any window exists; this covers the actual running window on every
    // platform, including the ones without an embeddable exe icon resource.
    if (!engine->rootObjects().isEmpty()) {
        if (auto* window = qobject_cast<QQuickWindow*>(engine->rootObjects().constFirst())) {
            countdown::app::profile_frames(*window);
            window->setIcon(QIcon(QStringLiteral(":/icon/app_256.png")));
        }
    }

    // Runs as soon as the event loop starts processing, i.e. once the window
    // has already been created and its first frame queued, rather than
    // blocking every launch on dictionary I/O before anything is shown.
    QTimer::singleShot(0, &solver, &countdown::app::Solver::loadDictionaries);

    const int exit_code = QGuiApplication::exec();

    // Explicitly torn down here - see the comment on `engine`'s declaration
    // above - while solver/language_manager (destroyed below, via the
    // ordinary end-of-scope unwind) are still alive to be read by any
    // binding evaluated during this teardown.
    engine.reset();

    return exit_code;
}
