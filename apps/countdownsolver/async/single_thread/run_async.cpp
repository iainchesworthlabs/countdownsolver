// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "async/run_async.hpp"

#include <QTimer>

#include <utility>

namespace countdown::app {

// For a build without threads (the browser). The delay lets the screen draw its "working" state
// before the one thread is busy.
void run_async(QObject* context, std::function<QVariantMap()> work,
               std::function<void(QVariantMap)> done) {
    QTimer::singleShot(50, context,
                       [work = std::move(work), done = std::move(done)]() { done(work()); });
}

}  // namespace countdown::app
