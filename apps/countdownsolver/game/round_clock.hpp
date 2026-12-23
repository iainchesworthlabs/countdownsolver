// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QTimer>

#include <functional>

namespace countdown::app {

// The clock of one round. Registered with QML as `RoundClock`; Play, Daily and Host each own one.
//
// It keeps the moment the round started rather than counting ticks, so a late or missed tick cannot
// make it drift, a pause can be taken off the elapsed time exactly, and Daily can start it again
// from the moment a round began after the app has been closed (startAt). A duration of 0 is "no
// clock": time counts up, nothing expires, and secondsLeft is -1.
//
// The tests replace the time source (setTimeSource) and call advance() instead of waiting.
class RoundClock : public QObject {
    Q_OBJECT
    Q_PROPERTY(int duration READ duration NOTIFY durationChanged)
    Q_PROPERTY(int secondsLeft READ secondsLeft NOTIFY secondsLeftChanged)
    Q_PROPERTY(double remaining READ remaining NOTIFY remainingChanged)
    Q_PROPERTY(int elapsedSeconds READ elapsedSeconds NOTIFY elapsedChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(bool paused READ paused NOTIFY runningChanged)
    Q_PROPERTY(bool expired READ expired NOTIFY expiredChanged)

public:
    using TimeSource = std::function<qint64()>;

    explicit RoundClock(QObject* parent = nullptr);

    // Milliseconds since the epoch. The default is the system clock.
    static void setTimeSource(TimeSource source);

    [[nodiscard]] int duration() const noexcept { return duration_; }
    // Whole seconds that remain, rounded up (the last second shows 1 until it is over); -1 with no
    // clock.
    [[nodiscard]] int secondsLeft() const noexcept { return seconds_left_; }
    // Seconds that remain, to a hundredth; 0 once expired and with no clock.
    [[nodiscard]] double remaining() const noexcept {
        return static_cast<double>(remaining_hundredths_) / 100.0;
    }
    [[nodiscard]] int elapsedSeconds() const noexcept { return elapsed_seconds_; }
    [[nodiscard]] bool running() const noexcept { return running_; }
    [[nodiscard]] bool paused() const noexcept { return paused_; }
    [[nodiscard]] bool expired() const noexcept { return expired_; }

    // Starts now. `durationSeconds` is 0 for no clock.
    Q_INVOKABLE void start(int durationSeconds);
    // Starts as if it had begun at `startedAtMs`: what is left may already be 0, in which case the
    // clock expires at once (and `expired` is emitted).
    Q_INVOKABLE void startAt(qint64 startedAtMs, int durationSeconds);
    // The moment the round began, for saving.
    Q_INVOKABLE qint64 startedAt() const noexcept { return started_at_; }
    Q_INVOKABLE void pause();
    Q_INVOKABLE void resume();
    // Stops without expiring; the clock keeps what it showed.
    Q_INVOKABLE void stop();

    // Brings the clock up to date. The timer calls this; tests call it with a time of their own.
    Q_INVOKABLE void advance();

signals:
    void durationChanged();
    void secondsLeftChanged();
    void remainingChanged();
    void elapsedChanged();
    void runningChanged();
    void expiredChanged();
    // Once, as the clock reaches 10 seconds and again at 5, for the announcement and the sound.
    void warning(int secondsLeft);
    // Once, when the time is up.
    void timeUp();

private:
    void update(qint64 now);

    QTimer timer_;
    int duration_ = 0;
    qint64 started_at_ = 0;
    qint64 paused_at_ = 0;
    int seconds_left_ = -1;
    qint64 remaining_hundredths_ = 0;
    int elapsed_seconds_ = 0;
    bool running_ = false;
    bool paused_ = false;
    bool expired_ = false;
};

}  // namespace countdown::app
