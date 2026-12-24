// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/error.hpp>
#include <countdown/letters/dictionary.hpp>

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

#include <memory>
#include <mutex>
#include <random>
#include <string>
#include <vector>

namespace countdown::app {

// The QML-facing backend. Registered as the context property `solver`
// (see main.cpp); every Q_INVOKABLE returns a QVariantMap so QML reads it as a
// plain JS object. All game logic is delegated to countdown::solver.
//
// Return shapes (consumed verbatim by the QML) are documented per method.
class Solver : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool dictionariesReady READ dictionariesReady NOTIFY dictionariesReadyChanged)

public:
    // Controls when the constructor loads the word lists. kEager (the
    // default, and what every existing call site gets) loads synchronously
    // during construction, same as before this option existed. main.cpp
    // uses kDeferred and calls loadDictionaries() itself once the QML engine
    // has started, so the ~1.2MB bundled word list is parsed after the
    // window is already on screen rather than before it can appear at all.
    enum class DictionaryLoad { kEager, kDeferred };

    explicit Solver(QObject* parent = nullptr, DictionaryLoad load = DictionaryLoad::kEager);

    // Parses and indexes the default (and, if present, the user-supplied
    // full) dictionary using whichever language setLanguageCode() last
    // recorded (English if never called). Safe to call more than once -
    // setLanguageCode() re-calls this itself once dictionaries are already
    // loaded, to reload with the new language's alphabet/word list.
    void loadDictionaries();

    // Records which language's alphabet + bundled word list Solver's game
    // logic should use. If dictionaries have already loaded, reloads them
    // immediately with the new language; otherwise just records the pending
    // choice for the first (deferred) loadDictionaries() call to pick up.
    // Decoupled from LanguageManager on purpose - main.cpp is what connects
    // LanguageManager::currentLanguageChanged to this.
    Q_INVOKABLE void setLanguageCode(const QString& code);

    [[nodiscard]] bool dictionariesReady() const noexcept { return dictionaries_ready_; }

    // { "value": int, "diff": int, "exact": bool, "steps": [QString] }
    Q_INVOKABLE QVariantMap solveNumbers(const QVariantList& numbers, int target) const;

    // Runs solveNumbers() on a worker thread and delivers the result via
    // numbersSolved(), so the potentially-exhaustive search in
    // NumbersGame::search() never blocks the UI thread. QML is expected to
    // show a busy state between the call and the signal and avoid
    // overlapping requests (see NumbersPage.qml).
    Q_INVOKABLE void solveNumbersAsync(const QVariantList& numbers, int target);

    // { "total": int, "shown": int, "maxLen": int, "longest": [QString],
    //   "groups": [ { "len": int, "count": int, "words": [QString] } ] }
    // "count" is the true number of words of that length across every match;
    // "words" may hold fewer if maxResults truncated the rendered list.
    Q_INVOKABLE QVariantMap solveLetters(const QString& rack, int minLen, int maxResults) const;

    // { "found": bool, "answers": [QString] }
    Q_INVOKABLE QVariantMap solveConundrum(const QString& letters) const;

    // A rack of active_dictionary().alphabet().rack_size letters (9 for most
    // languages, 10 for French), drawn from that alphabet's own
    // Scrabble-weighted tile pool respecting its vowel/consonant split where
    // it defines one - independent of the active dictionary's actual words,
    // same as the real show.
    Q_INVOKABLE QString randomRack() const;
    // rackSize() scrambled letters of a real word from the active
    // dictionary; "" if unavailable.
    Q_INVOKABLE QString randomConundrum() const;
    // Letters drawn for a Letters-game rack or Conundrum round in the
    // active language (9 usually, 10 for French) - the single source of
    // truth QML binds against instead of hardcoding 9.
    Q_INVOKABLE int rackSize() const;

    // Version + git provenance, for an About/Settings display.
    Q_INVOKABLE QString versionDetails() const;
    // Bare semantic version ("0.1.0"), for compact display (e.g. the sidebar footer).
    Q_INVOKABLE QString shortVersion() const;
    // True when the working tree had uncommitted changes at build time.
    Q_INVOKABLE bool isDirty() const;
    // Qt runtime version ("6.7.2"), for the third-party licenses display.
    Q_INVOKABLE QString qtVersion() const;
    // The bundled English word list's licence text, for the third-party licences display.
    Q_INVOKABLE QString wordListNotice() const;
    // The text of a licence bundled for the third-party licences display, by its file name in the
    // `:/licences` resource ("GPL-3.0-or-later.txt"). Empty if there is no such file.
    Q_INVOKABLE QString licenceText(const QString& fileName) const;
    // Whether that resource has the file: some licences are only in the versions that need them.
    Q_INVOKABLE bool hasLicenceText(const QString& fileName) const;
    // The licence entries of the bundled non-English word lists, one map each (name, version,
    // summary, copyright, licenseName, licenseUrl, notice), read from the
    // `words_<code>.json` file that tools/build_word_list_<code>.py writes beside each list.
    // A language whose list has no such file is left out.
    Q_INVOKABLE QVariantList wordListLicences() const;
    // One such file's entry, or an empty map if the file is missing or is not a JSON object.
    [[nodiscard]] static QVariantMap readWordListLicence(const QString& path);
    // The words of `length` letters (not tiles) that a Conundrum can be made from, as codepoints.
    [[nodiscard]] static std::vector<std::vector<char32_t>> conundrumCandidates(
        const std::vector<std::string>& words, std::size_t length);

    // True once a full word list has been found at <config-dir>/words.txt.
    Q_INVOKABLE bool fullDictionaryAvailable() const;
    // Human-readable status of the full dictionary, distinguishing "no
    // words.txt found" from "words.txt found but empty/unusable" - for
    // display when fullDictionaryAvailable() is false.
    Q_INVOKABLE QString fullDictionaryStatus() const;
    // True when solves are drawing from the full list rather than the default.
    Q_INVOKABLE bool usingFullDictionary() const;
    // Switches the active word list. Returns false (mode left unchanged) if
    // `full` is requested but no full list was found.
    Q_INVOKABLE bool setUseFullDictionary(bool full);

    // Word count of whichever dictionary is currently active, for display
    // (e.g. the sidebar footer).
    Q_INVOKABLE int dictionaryWordCount() const;

    // The word lists as shared handles, for the game backend and its worker threads. The active
    // list is the custom one when that is switched on; the bundled one is the language's own list
    // whatever the switch says. With a language, it is that language's bundled list: for a Daily
    // set made in another language than the one shown now.
    [[nodiscard]] std::shared_ptr<const letters::Dictionary> dictionaryHandle() const;
    [[nodiscard]] std::shared_ptr<const letters::Dictionary> bundledDictionaryHandle() const;
    [[nodiscard]] std::shared_ptr<const letters::Dictionary> bundledDictionaryHandle(
        const QString& language) const;
    [[nodiscard]] QString languageCode() const;
    // The language of the bundled word list: English where the display language has no list of its
    // own (Japanese and Simplified Chinese).
    [[nodiscard]] QString wordListLanguage() const;

signals:
    // Emitted once, from the main thread, when solveNumbersAsync()'s
    // background computation finishes.
    void numbersSolved(const QVariantMap& result);

    // Emitted once loadDictionaries() finishes populating the word lists.
    void dictionariesReadyChanged();

private:
    [[nodiscard]] QString shuffledWord(std::size_t length) const;
    [[nodiscard]] const letters::Dictionary& active_dictionary() const;

    // Both are placeholder-initialized (an empty dictionary / "not found")
    // at construction and overwritten by loadDictionaries() - see its
    // comment on Solver(). Neither needs to be optional: the placeholder
    // values already mean "no matches"/"not available" while a kDeferred
    // construction is waiting for the real load.
    // Held by shared pointer so that a worker thread dealing a round keeps the list it started
    // with if the language changes underneath it.
    std::shared_ptr<const letters::Dictionary> default_dictionary_;
    std::shared_ptr<const letters::Dictionary> full_dictionary_;
    SolveError full_error_ = SolveError::dictionary_not_found;
    // The bundled English list, loaded on first use when the language is not English (the Daily
    // set is English until another list is large enough).
    mutable std::shared_ptr<const letters::Dictionary> other_dictionary_;
    mutable QString other_language_;
    mutable std::mutex other_mutex_;
    bool using_full_dictionary_ = false;
    bool dictionaries_ready_ = false;
    QString language_code_ = QStringLiteral("en");
    mutable std::mt19937 rng_;
};

}  // namespace countdown::app
