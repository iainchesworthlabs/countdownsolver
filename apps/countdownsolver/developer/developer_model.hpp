// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QString>
#include <QStringList>

#include <chrono>
#include <functional>

namespace countdown::app {

// The profiler as the Developer card and the start of the app see it. Tests give one that opens no
// port.
struct Profiler {
    std::function<bool()> available;
    std::function<void()> start;
    std::function<bool()> started;
    std::function<bool()> connected;
    std::function<bool(std::chrono::milliseconds)> wait_for_connection;
    std::function<void()> listen_again;
    std::function<QStringList()> addresses;
};

// The app's own profiler (countdown::profiling).
[[nodiscard]] Profiler program_profiler();

// How long a start of the app waits for Tracy to connect when the Developer card asked for it: long
// enough to press Connect on the computer, and well inside the time iOS gives an app to start.
inline constexpr std::chrono::seconds kLaunchWait{10};

// Starts the profiler if the switch on the Developer card is on. "Wait for Tracy" starts it for
// this start of the app whatever the switch says, and waits for Tracy to connect, because nothing
// before the connection is recorded. The wait is for one start: it is forgotten here, before the
// wait.
void start_profiler_at_launch(const Profiler& profiler);

// The switches of the Developer card in Settings (docs/profiling.md), and what the profiler is
// doing. The profiler never starts by itself, in any build. Exposed to QML as the `developer`
// context property. Keys: developer/profiling and developer/waitNextLaunch.
class DeveloperModel : public QObject {
    Q_OBJECT
    // Whether this build has Tracy's client.
    Q_PROPERTY(bool profilingAvailable READ profilingAvailable CONSTANT)
    // Whether the profiler starts with the app. On starts it now as well. Off takes effect at the
    // next start: Tracy cannot stop while the app runs.
    Q_PROPERTY(bool profilingOn READ profilingOn WRITE setProfilingOn NOTIFY changed)
    // "off", "listening", "connected" (to Tracy on a computer), or "stopping" (switched off, and
    // running until the app is closed).
    Q_PROPERTY(QString profilingStatus READ profilingStatus NOTIFY changed)
    // The addresses to type in Tracy, while the profiler runs.
    Q_PROPERTY(QStringList addresses READ addresses NOTIFY changed)
    // Whether the next start of the app waits for Tracy. Once, then it is off again.
    Q_PROPERTY(bool waitNextLaunch READ waitNextLaunch WRITE setWaitNextLaunch NOTIFY changed)
    Q_PROPERTY(int launchWaitSeconds READ launchWaitSeconds CONSTANT)

public:
    explicit DeveloperModel(Profiler profiler, QObject* parent = nullptr);

    [[nodiscard]] bool profilingAvailable() const;
    [[nodiscard]] bool profilingOn() const;
    void setProfilingOn(bool on);
    [[nodiscard]] QString profilingStatus() const;
    [[nodiscard]] QStringList addresses() const;
    [[nodiscard]] bool waitNextLaunch() const;
    void setWaitNextLaunch(bool on);
    [[nodiscard]] int launchWaitSeconds() const noexcept;

    // Looks at the profiler again. The card asks every second while it shows, because Tracy says
    // nothing when a computer connects.
    Q_INVOKABLE void refresh();

    // The app came to the front: opens the profiler's port again, which iOS takes from an app that
    // it suspends.
    void cameBack();

signals:
    void changed();

private:
    Profiler profiler_;
    QString seen_status_;
    QStringList seen_addresses_;
};

}  // namespace countdown::app
