// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QVariantMap>

#include <functional>

namespace countdown::app {

// Runs `work` off the interface thread and hands its result to `done` on the thread of `context`.
// Where there are no threads (the browser build) `work` runs on the one thread there is, from the
// event loop after this call has returned, so the result still arrives later and in the same way;
// the page then does not respond while it runs. CMake picks the implementation
// (async/threaded or async/single_thread).
//
// `work` must touch only what it captured. `done` is dropped if `context` has gone.
void run_async(QObject* context, std::function<QVariantMap()> work,
               std::function<void(QVariantMap)> done);

}  // namespace countdown::app
