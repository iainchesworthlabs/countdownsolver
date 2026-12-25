// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

class QQuickWindow;

namespace countdown::app {

// Gives Tracy the window's frames (docs/profiling.md): a mark at each swap, and the time that each
// frame's synchronisation and rendering took, as plots. Nothing is recorded while the profiler is
// off.
void profile_frames(QQuickWindow& window);

}  // namespace countdown::app
