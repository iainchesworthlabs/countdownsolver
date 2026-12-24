// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include "game/game.hpp"
#include "solver.hpp"

#include <QObject>
#include <QTemporaryDir>

// countdown::app::RoundClock against a time source the test moves by hand.
class RoundClockTest : public QObject {
    Q_OBJECT

private slots:
    void init();
    void cleanup();

    void countsDownAndExpiresOnce();
    void secondsLeftRoundsUp();
    void remainingIsToAHundredth();
    void warnsAtTenAndFive();
    void pauseTakesTheTimeOff();
    void noClockCountsUpAndNeverExpires();
    void startAtResumesWhereItWas();
    void startAtAfterTheTimeIsUpExpiresAtOnce();
    void stopKeepsWhatItShowed();
    void callsThatDoNothingDoNothing();
    void theSystemClockIsTheDefaultSource();
};

// countdown::app::GameStore: the Daily history, statistics and Host game, and what happens to
// data it cannot read or does not know. Runs against a private INI store.
class GameStoreTest : public QObject {
    Q_OBJECT

private slots:
    void initTestCase();
    void cleanupTestCase();
    void init();

    void freshStoreIsEmptyAndVersioned();
    void dailyRecordRoundTrips();
    void completedIsDerivedFromFiveSubmittedRounds();
    void aCompletedDateCannotBeReplayed();
    void streaksComeFromCompletedDates();
    void recordRoundAddsToTheStatistics();
    void resetKeepsSettingsAndTheHostGame();
    void unreadableHistoryIsSetAsideNotDeleted();
    void aNewerVersionIsLeftAlone();
    void hostGameRoundTrips();
    void settingsFromTheCurrentReleaseSurviveAnUpgrade();
    void isoDatesAreChecked();
    void unreadableStatisticsAndHostGameAreSetAside();
    void statisticsAreClampedAndMissingFieldsAreZero();
    void aRecordWithABadDateIsIgnored();
    void readOnlyStoreRefusesHostWrites();

private:
    QTemporaryDir store_dir_;
};

// countdown::app::Game: checking, scoring, dealing and the Daily set.
class GameBackendTest : public QObject {
    Q_OBJECT

public:
    explicit GameBackendTest(countdown::app::Solver& solver) : solver_(solver) {}

private slots:
    void checkWordExplainsWhyAWordDoesNotCount();
    void checkWordScoresLengthAndDoublesTheWholeRack();
    void typedLettersFindUnusedTiles();
    void conundrumChecksEveryTileUsed();
    void numbersStepRefusesWhatIsNotPositiveAndWhole();
    void scoreNumbersFollowsTheTable();
    void scoreNumbersRefusesBadWorking();
    void hostScoringScoresOnlyTheBestClaim();
    void rackBuilderRespectsTheVowelRule();
    void dealingGivesLegalRoundsOffThread();
    void revealNumbersFindsTheBestAnswer();
    void revealLettersGroupsWordsByLength();
    void dailySetIsTheSameForTheSameDate();
    void dailySetForADateThatDoesNotExistFails();
    void dailyUsesEnglishWhereTheListIsSmall();
    void aLanguageWithoutAListPlaysTheEnglishDaily_data();
    void aLanguageWithoutAListPlaysTheEnglishDaily();
    void dailyRoundsAreCheckedAgainstTheListTheyWereMadeFrom();
    void aDealCanOutliveTheGame();
    void everyDifficultyDeals();
    void numbersStepKnowsEveryOperator();
    void rackBuilderStartsItselfAndAnswersBeforeItBegins();
    void consonantsAndAccentsAreHandled();
    void todayIsTheLocalDateAndCanBeOverriddenOnlyInADebugBuild();
    void hostScoringReadsDeclaredNothingAndInvalidAnswers();
    void numbersWorkingThatDoesNotParseIsRefused();
    void solveAllListsEveryDistinctSolutionShortestFirst();
    void solveAllWithNoExactSolutionGivesTheClosest();
    void ratingsFollowTheThresholds();

private:
    [[nodiscard]] QVariantMap wait(countdown::app::Game& game, int id) const;
    countdown::app::Solver& solver_;
};

// countdown::app::ShareService with a device that records what it is given.
class ShareServiceTest : public QObject {
    Q_OBJECT

private slots:
    void handsTextAndImageToTheDevice();
    void saysWhetherItUsesAShareSheet();
    void imagePathIsAPngInTheTemporaryFolder();
    void worksWithNoDevice();
};
