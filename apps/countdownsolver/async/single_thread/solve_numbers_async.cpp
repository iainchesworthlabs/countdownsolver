// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "solver.hpp"

#include <QTimer>

namespace countdown::app {

// For a build without threads (the browser). The solve runs on the one thread there is, so the
// page does not respond while it runs. The delay lets the "solving" state be drawn first, and the
// result still arrives through numbersSolved, after this call has returned, as it does with threads.
void Solver::solveNumbersAsync(const QVariantList& numbers, int target) {
    QTimer::singleShot(50, this, [this, numbers, target]() {
        emit numbersSolved(solveNumbers(numbers, target));
    });
}

}  // namespace countdown::app
