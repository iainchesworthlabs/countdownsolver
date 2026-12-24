// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "async/run_async.hpp"

#include <countdown/profiling/zones.hpp>

#include <QFutureWatcher>
#include <QtConcurrent/QtConcurrentRun>

#include <utility>

namespace countdown::app {

void run_async(QObject* context, std::function<QVariantMap()> work,
               std::function<void(QVariantMap)> done) {
    auto* watcher = new QFutureWatcher<QVariantMap>(context);
    QObject::connect(watcher, &QFutureWatcherBase::finished, context,
                     [watcher, done = std::move(done)]() {
                         done(watcher->result());
                         watcher->deleteLater();
                     });
    watcher->setFuture(QtConcurrent::run([work = std::move(work)] {
        COUNTDOWN_PROFILE_ZONE("solver: work");
        return work();
    }));
}

}  // namespace countdown::app
