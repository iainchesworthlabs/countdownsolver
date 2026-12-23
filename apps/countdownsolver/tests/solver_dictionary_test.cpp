// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "solver_dictionary_test.hpp"

#include "solver.hpp"

#include <QFile>
#include <QIODevice>
#include <QRegularExpression>
#include <QSet>
#include <QTemporaryDir>
#include <QTest>

#ifdef Q_OS_LINUX
#include <QDir>
#endif

using countdown::app::Solver;

void DictionaryTest::dictionaryWordCount_matchesActiveDictionary() {
    Solver solver;

    const int defaultCount = solver.dictionaryWordCount();
    QVERIFY(defaultCount > 0);

    if (solver.fullDictionaryAvailable()) {
        QVERIFY(solver.setUseFullDictionary(true));
        QVERIFY(solver.dictionaryWordCount() > 0);
    }
}

// Every line of a bundled list is a word the language's tiles can spell, so the loader keeps all
// of them. A word it rejects is a word the list's tool should have filtered out. This is the
// English list; LanguageRoundTest::everyWordOfTheListLoads does the others on the Solvers it has
// loaded already, since loading a list of hundreds of thousands of words is slow. (Whether a list
// is the one its tool builds is checked by tools/ci/test_word_lists.py.)
void DictionaryTest::englishList_loadsEveryWord() {
    Solver solver;
    QFile file(QStringLiteral(":/dictionary/words_en.txt"));
    QVERIFY(file.open(QIODevice::ReadOnly));
    QSet<QByteArray> lines;
    for (const QByteArray& line : file.readAll().split('\n')) {
        if (!line.trimmed().isEmpty()) {
            lines.insert(line.trimmed());
        }
    }
    QVERIFY(!lines.isEmpty());
    QCOMPARE(solver.dictionaryWordCount(), static_cast<int>(lines.size()));
}

void DictionaryTest::wordListLicence_readsAnEntryAndRejectsBadFiles() {
    QTemporaryDir dir;
    QVERIFY(dir.isValid());
    const auto write = [&dir](const QString& name, const QByteArray& content) {
        QFile file(dir.filePath(name));
        const bool opened = file.open(QIODevice::WriteOnly);
        Q_ASSERT(opened);  // the read below fails if this did not work
        Q_UNUSED(opened)
        file.write(content);
        return file.fileName();
    };

    const QVariantMap entry = Solver::readWordListLicence(
        write(QStringLiteral("good.json"), R"({"name": "A list", "notice": "Its notice"})"));
    QCOMPARE(entry.value(QStringLiteral("name")).toString(), QStringLiteral("A list"));
    QCOMPARE(entry.value(QStringLiteral("notice")).toString(), QStringLiteral("Its notice"));

    QVERIFY(Solver::readWordListLicence(write(QStringLiteral("bad.json"), "[1, 2")).isEmpty());
    QVERIFY(Solver::readWordListLicence(write(QStringLiteral("array.json"), "[1, 2]")).isEmpty());
    QVERIFY(Solver::readWordListLicence(dir.filePath(QStringLiteral("none.json"))).isEmpty());

    // Whichever lists have an entry, each one is whole.
    Solver solver;
    for (const QVariant& each : solver.wordListLicences()) {
        const QVariantMap licence = each.toMap();
        for (const char* key :
             {"name", "version", "summary", "copyright", "licenseName", "licenseUrl", "notice"}) {
            QVERIFY2(!licence.value(QLatin1String(key)).toString().isEmpty(), key);
        }
    }
}

void DictionaryTest::licenceText_readsABundledLicenceAndNothingElse() {
    Solver solver;

    // Each text the licences dialog shows is in the resource, and is the licence it names.
    QVERIFY(solver.licenceText(QStringLiteral("GPL-3.0-or-later.txt"))
                .contains(QStringLiteral("GNU GENERAL PUBLIC LICENSE")));
    QVERIFY(solver.licenceText(QStringLiteral("LGPL-3.0-only.txt"))
                .contains(QStringLiteral("GNU LESSER GENERAL PUBLIC LICENSE")));
    for (const char* font : {"Barlow", "BarlowCondensed", "Cairo", "NotoSansHebrew"}) {
        const QString text =
            solver.licenceText(QStringLiteral("%1-OFL.txt").arg(QLatin1String(font)));
        QVERIFY2(text.contains(QStringLiteral("SIL OPEN FONT LICENSE Version 1.1")), font);
    }

    // The dialog asks first about a licence that only some versions carry.
    QVERIFY(solver.hasLicenceText(QStringLiteral("Barlow-OFL.txt")));
    QVERIFY(!solver.hasLicenceText(QStringLiteral("no-such-licence.txt")));
    QVERIFY(!solver.hasLicenceText(QString()));
    QVERIFY(!solver.hasLicenceText(QStringLiteral("../licences/Barlow-OFL.txt")));

    // A name that is not in the resource, or that is a path, gives nothing.
    QTest::ignoreMessage(QtCriticalMsg, QRegularExpression(QStringLiteral("failed to open")));
    QVERIFY(solver.licenceText(QStringLiteral("no-such-licence.txt")).isEmpty());
    QVERIFY(solver.licenceText(QString()).isEmpty());
    QVERIFY(solver.licenceText(QStringLiteral("../words_en.txt")).isEmpty());
    QVERIFY(solver.licenceText(QStringLiteral("..\\words_en.txt")).isEmpty());
}

void DictionaryTest::fullDictionary_defaultInvariant() {
    Solver solver;

    QVERIFY(!solver.usingFullDictionary());
    QCOMPARE(solver.setUseFullDictionary(false), true);
    QVERIFY(!solver.usingFullDictionary());

    // setUseFullDictionary(true) succeeds iff a full dictionary was found;
    // this holds regardless of whether the test environment happens to have
    // one on disk.
    const bool available = solver.fullDictionaryAvailable();
    QCOMPARE(solver.setUseFullDictionary(true), available);
    QCOMPARE(solver.usingFullDictionary(), available);

    // No words.txt exists in this process's config dir (a fresh test/CI
    // environment), so the status message is the "not found" default rather
    // than the "found but empty" variant - see fullDictionary_foundButEmpty
    // for that branch.
    if (!available) {
        QVERIFY(solver.fullDictionaryStatus().contains(QStringLiteral("Add a words.txt")));
    }
}

#ifdef Q_OS_LINUX
void DictionaryTest::fullDictionary_foundOnDisk() {
    QTemporaryDir configDir;
    QVERIFY(configDir.isValid());
    QVERIFY(QDir(configDir.path()).mkpath(QStringLiteral("countdown-solver")));

    QFile wordsFile(configDir.path() + QStringLiteral("/countdown-solver/words.txt"));
    QVERIFY(wordsFile.open(QIODevice::WriteOnly | QIODevice::Text));
    wordsFile.write("apple\nbanana\ncherry\n");
    wordsFile.close();

    const QByteArray previous = qgetenv("XDG_CONFIG_HOME");
    qputenv("XDG_CONFIG_HOME", configDir.path().toUtf8());

    {
        // platform::current() (and so the full dictionary) is only read at
        // construction time, so this Solver must be built after the env var
        // is set.
        Solver solver;
        QVERIFY(solver.fullDictionaryAvailable());
        QCOMPARE(solver.setUseFullDictionary(true), true);
        QVERIFY(solver.usingFullDictionary());
        QVERIFY(solver.fullDictionaryStatus().contains(QStringLiteral("available")));
    }

    if (previous.isNull()) {
        qunsetenv("XDG_CONFIG_HOME");
    } else {
        qputenv("XDG_CONFIG_HOME", previous);
    }
}

void DictionaryTest::fullDictionary_foundButEmpty() {
    // Distinct from fullDictionary_foundOnDisk above: every line normalises
    // to nothing (digits aren't letters), so load_from_file() reports
    // dictionary_empty rather than dictionary_not_found.
    QTemporaryDir configDir;
    QVERIFY(configDir.isValid());
    QVERIFY(QDir(configDir.path()).mkpath(QStringLiteral("countdown-solver")));

    QFile wordsFile(configDir.path() + QStringLiteral("/countdown-solver/words.txt"));
    QVERIFY(wordsFile.open(QIODevice::WriteOnly | QIODevice::Text));
    wordsFile.write("123\n456\n789\n");
    wordsFile.close();

    const QByteArray previous = qgetenv("XDG_CONFIG_HOME");
    qputenv("XDG_CONFIG_HOME", configDir.path().toUtf8());

    {
        Solver solver;
        QVERIFY(!solver.fullDictionaryAvailable());
        QVERIFY(
            solver.fullDictionaryStatus().contains(QStringLiteral("contained no usable words")));
    }

    if (previous.isNull()) {
        qunsetenv("XDG_CONFIG_HOME");
    } else {
        qputenv("XDG_CONFIG_HOME", previous);
    }
}
#endif
