// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "game/round_clock.hpp"

#include <QDateTime>

#include <algorithm>
#include <utility>

namespace countdown::app {
namespace {

RoundClock::TimeSource& time_source() {
    static RoundClock::TimeSource source = [] { return QDateTime::currentMSecsSinceEpoch(); };
    return source;
}

constexpr int kTickMilliseconds = 100;

}  // namespace

RoundClock::RoundClock(QObject* parent) : QObject(parent) {
    timer_.setInterval(kTickMilliseconds);
    timer_.setTimerType(Qt::PreciseTimer);
    connect(&timer_, &QTimer::timeout, this, &RoundClock::advance);
}

void RoundClock::setTimeSource(TimeSource source) {
    time_source() = source ? std::move(source) : [] { return QDateTime::currentMSecsSinceEpoch(); };
}

void RoundClock::start(int durationSeconds) {
    startAt(time_source()(), durationSeconds);
}

void RoundClock::startAt(qint64 startedAtMs, int durationSeconds) {
    const int length = std::max(durationSeconds, 0);
    if (length != duration_) {
        duration_ = length;
        emit durationChanged();
    }
    started_at_ = startedAtMs;
    paused_ = false;
    running_ = true;
    expired_ = false;
    seconds_left_ = length == 0 ? -1 : length + 1;  // so that update() announces the first value
    remaining_hundredths_ = -100;
    elapsed_seconds_ = -1;
    emit expiredChanged();
    emit runningChanged();
    update(time_source()());
    if (running_) {
        timer_.start();
    }
}

void RoundClock::pause() {
    if (!running_ || paused_) {
        return;
    }
    paused_at_ = time_source()();
    update(paused_at_);
    paused_ = true;
    timer_.stop();
    emit runningChanged();
}

void RoundClock::resume() {
    if (!running_ || !paused_) {
        return;
    }
    started_at_ += time_source()() - paused_at_;
    paused_ = false;
    timer_.start();
    emit runningChanged();
}

void RoundClock::stop() {
    if (!running_) {
        return;
    }
    update(paused_ ? paused_at_ : time_source()());
    running_ = false;
    paused_ = false;
    timer_.stop();
    emit runningChanged();
}

void RoundClock::advance() {
    if (running_ && !paused_) {
        update(time_source()());
    }
}

void RoundClock::update(qint64 now) {
    const qint64 elapsed = std::max<qint64>(now - started_at_, 0);
    const int elapsed_seconds = static_cast<int>(elapsed / 1000);
    if (elapsed_seconds != elapsed_seconds_) {
        elapsed_seconds_ = elapsed_seconds;
        emit elapsedChanged();
    }
    if (duration_ == 0) {
        if (seconds_left_ != -1) {
            seconds_left_ = -1;
            emit secondsLeftChanged();
        }
        return;
    }
    const qint64 left_ms = std::max<qint64>(static_cast<qint64>(duration_) * 1000 - elapsed, 0);
    const qint64 remaining_hundredths = (left_ms + 5) / 10;
    if (remaining_hundredths != remaining_hundredths_) {
        remaining_hundredths_ = remaining_hundredths;
        emit remainingChanged();
    }
    const int seconds_left = static_cast<int>((left_ms + 999) / 1000);
    if (seconds_left != seconds_left_) {
        const int before = seconds_left_;
        seconds_left_ = seconds_left;
        emit secondsLeftChanged();
        for (const int mark : {10, 5}) {
            if (seconds_left <= mark && before > mark && seconds_left != 0) {
                emit warning(mark);
            }
        }
    }
    if (left_ms == 0 && !expired_) {
        expired_ = true;
        running_ = false;
        timer_.stop();
        emit expiredChanged();
        emit runningChanged();
        emit timeUp();
    }
}

}  // namespace countdown::app
