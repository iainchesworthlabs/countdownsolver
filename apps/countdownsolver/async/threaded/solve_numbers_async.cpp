// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "solver.hpp"

#include <QFutureWatcher>
#include <QtConcurrent/QtConcurrentRun>

namespace countdown::app {

void Solver::solveNumbersAsync(const QVariantList& numbers, int target) {
    // solveNumbers() touches only its arguments and NumbersGame's local
    // state - no dictionary access - so running it on QtConcurrent's thread
    // pool needs no synchronization with the rest of Solver.
    auto* watcher = new QFutureWatcher<QVariantMap>(this);
    connect(watcher, &QFutureWatcherBase::finished, this, [this, watcher]() {
        emit numbersSolved(watcher->result());
        watcher->deleteLater();
    });
    watcher->setFuture(
        QtConcurrent::run([this, numbers, target]() { return solveNumbers(numbers, target); }));
}

}  // namespace countdown::app
