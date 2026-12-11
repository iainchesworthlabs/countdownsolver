// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QTemporaryDir>

// The sound and haptics layer: what each event plays (DESIGN_SPEC.md section
// 6), and that the two settings gate it. A recording device stands in for the
// speaker and the vibration motor.
class FeedbackTest : public QObject {
    Q_OBJECT

private slots:
    void initTestCase();
    void cleanupTestCase();
    void init();

    void eventsMapToTheDesignTable_data();
    void eventsMapToTheDesignTable();
    void unknownEventsPlayNothing();
    void everyClipIsBundled();
    void byDefaultOnlyHapticsPlay();
    void eachSettingGatesItsOwnHalf();
    void clipsArePreparedOnceSoundIsOn();
    void onlyTheLastFiveTicksAreFelt();
    void clipFileWritesTheBundledSound();

private:
    QTemporaryDir store_dir_;
};
