// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QTemporaryDir>

// The Developer card's model and the start of the profiler, with a profiler that opens no port, and
// countdown::profiling itself while it is off. Each case runs against an emptied INI store.
class DeveloperTest : public QObject {
    Q_OBJECT

private slots:
    void initTestCase();
    void cleanupTestCase();
    void init();

    void profilingIsOffUntilChosen();
    void turningItOnStartsItNowAndAtTheNextStart();
    void turningItOffTakesEffectAtTheNextStart();
    void theWaitIsForOneStart();
    void comingBackOpensThePortAgain();
    void refreshReportsOnlyChanges();
    void aBuildWithoutTheProfilerHasNothingToSwitch();
    void theProgramsOwnProfilerIsNotRunning();

private:
    QTemporaryDir store_dir_;
};
