// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "language_manager.hpp"

#include "language_codes.hpp"
#include "logging/logging.hpp"

#include <QFileInfo>
#include <QFontDatabase>
#include <QLibraryInfo>
#include <QLocale>
#include <QSettings>
#include <QVariantMap>

namespace countdown::app {
namespace {

constexpr auto kSettingsKey = "language/code";

// The locale the app formats numbers (and anything else locale-aware, e.g.
// QML's Qt.locale() / Number.toLocaleString()) in for UI language `code`.
//
// When `code` is also the operating system's language the system locale is
// used as-is, so a de_CH user keeps Swiss number formatting rather than being
// moved to de_DE's; otherwise it's the language's own default locale. Either
// way it follows the *app's* language, not the OS's.
[[nodiscard]] QLocale locale_for_language(const QString& code) {
    const QLocale system = QLocale::system();
    return QLocale::languageToCode(system.language()) == code ? system : QLocale(code);
}

// Japanese and Chinese share characters that each draws in its own way, so the font of the
// language in use has to come first. Only the web version bundles the two fonts (see main.cpp);
// elsewhere the system chooses.
void order_fallback_fonts(const QString& code) {
    if (!QFileInfo::exists(QStringLiteral(":/fonts/fallback"))) {
        return;
    }
    QStringList families{QStringLiteral("Noto Sans JP"), QStringLiteral("Noto Sans SC")};
    if (code == QLatin1String("zh_CN")) {
        families.move(0, 1);
    }
    for (const QChar::Script script :
         {QChar::Script_Han, QChar::Script_Hiragana, QChar::Script_Katakana}) {
        QFontDatabase::setApplicationFallbackFontFamilies(script, families);
    }
}

}  // namespace

LanguageManager::LanguageManager(QGuiApplication& app, QQmlEngine& engine, QObject* parent)
    : QObject(parent), app_(app), engine_(engine) {}

void LanguageManager::applyInitialLanguage() {
    const QSettings settings;
    const QString saved = settings.value(QLatin1String(kSettingsKey)).toString();
    const QString initial = is_supported(saved) ? saved : language_for_locale(QLocale::system());

    order_fallback_fonts(initial);
    installTranslators(initial);
    app_.setLayoutDirection(QLocale(initial).textDirection());
    QLocale::setDefault(locale_for_language(initial));
    current_language_ = initial;
}

QVariantList LanguageManager::availableLanguages() const {
    QVariantList result;
    const auto languages = supported_languages();
    result.reserve(static_cast<qsizetype>(languages.size()));
    for (const LanguageInfo& info : languages) {
        QVariantMap entry;
        entry["code"] = QString::fromLatin1(info.code);
        entry["name"] = QString::fromUtf8(info.nativeName);
        result << entry;
    }
    return result;
}

bool LanguageManager::setLanguage(const QString& code) {
    if (!is_supported(code)) {
        qCWarning(lcApp) << "setLanguage: unsupported language code" << code;
        return false;
    }
    if (code == current_language_) {
        return true;
    }

    order_fallback_fonts(code);
    installTranslators(code);
    app_.setLayoutDirection(QLocale(code).textDirection());
    // Before retranslate(), for the same reason as current_language_ below:
    // the bindings it re-evaluates format numbers via Qt.locale(), which
    // reads this default.
    QLocale::setDefault(locale_for_language(code));
    // current_language_ must be updated before retranslate(): retranslate()
    // synchronously re-evaluates every live qsTr()-using binding, and any of
    // those that also read currentLanguage() (e.g. SettingsPage.qml's
    // dictionary-status text) must see the new code, not the language being
    // switched away from.
    current_language_ = code;
    engine_.retranslate();

    QSettings settings;
    settings.setValue(QLatin1String(kSettingsKey), code);

    emit currentLanguageChanged();
    return true;
}

void LanguageManager::installTranslators(const QString& code) {
    // Each translator's previous language (if any) is replaced in place via
    // QTranslator::load() rather than swapped for a fresh instance, so a
    // failed load below cleanly leaves the old translator removed instead of
    // half-installed.
    app_.removeTranslator(&qt_translator_);
    app_.removeTranslator(&app_translator_);

    // Qt 6 consolidated its own translation catalogs (formerly qtbase_xx,
    // qtdeclarative_xx, ...) into a single qt_xx.qm per language. Its source
    // strings are already English.
    if (code != QLatin1String("en")) {
        if (qt_translator_.load(QLocale(code), QStringLiteral("qt"), QStringLiteral("_"),
                                QLibraryInfo::path(QLibraryInfo::TranslationsPath))) {
            app_.installTranslator(&qt_translator_);
        } else {
            qCDebug(lcApp) << "installTranslators: no bundled Qt translation for" << code;
        }
    }

    // The English catalogue holds only the singular and plural of each count.
    if (app_translator_.load(QLocale(code), QStringLiteral("countdown"), QStringLiteral("_"),
                             QStringLiteral(":/i18n"))) {
        app_.installTranslator(&app_translator_);
    } else {
        qCWarning(lcApp) << "installTranslators: no countdown_" << code << ".qm resource found";
    }
}

}  // namespace countdown::app
