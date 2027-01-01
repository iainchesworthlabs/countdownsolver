# Profiling with Tracy

`countdown::profiling` (`libs/profiling`) holds the zone macros for [Tracy](https://github.com/wolfpld/tracy) and the switch
that starts its profiler. Only the iPhone and iPad builds have it: the `ios-*` presets set `ICL_ENABLE_TRACY`. In the
other builds the macros are empty and the Developer card says that there is no profiler.

## The Developer card

In Settings, About, tap the version five times. The card has two switches:

- **Profiling** starts the profiler now, and each time the app starts. When you set it to off, the profiler stops when the
  app closes, because Tracy cannot stop before that. While it is on, the card shows without the taps.
- **Wait for Tracy** makes the next start of the app wait up to 10 seconds for Tracy to connect. Tracy records nothing
  before it connects, so this is how to record a start. It is for one start only.

The profiler never starts by itself, in TestFlight or in the App Store. The switches are in the settings, under
`developer/`.

## Connecting

1. Use Tracy 0.15.1, the version in `cmake/TracyClient.cmake`. Other versions refuse the connection.
   Version 1.0.0 of the app needs Tracy 0.14.1.
2. Put the computer and the device on the same network.
3. Set **Profiling** to on. The first time, iOS asks to allow the local network. Allow it.
4. In Tracy, type the address that the card shows, and connect. Tracy's own list of clients does not show an iPhone: that
   needs an entitlement from Apple that the app does not have.

Keep the app in front while you connect. iOS suspends an app in the background and takes its port. When the app comes
back, `DeveloperModel::cameBack()` opens the port again.

The profiler listens on TCP port 8086 and announces itself on the network. Anyone on that network can connect while it is
on. They see zone names, timings and what Tracy says about the device: the processor, the memory, the system version, and
the device and user names where the system gives them. A zone never holds what a person typed. The
[privacy page](privacy.md) says this too: keep the two the same.

To try it on a computer, configure a Release build with `-DICL_ENABLE_TRACY=ON`. Tracy does not work with the sanitizers of
the Debug builds.

## Zones

```cpp
#include <countdown/profiling/zones.hpp>

COUNTDOWN_PROFILE_ZONE("save: write");            // to the end of the scope
COUNTDOWN_PROFILE_FRAME();                        // one frame of the window
COUNTDOWN_PROFILE_PLOT("render: sync ms", ms);    // a value over time
COUNTDOWN_PROFILE_MESSAGE("app: came back");      // an event with no duration
```

A name is a string literal, `"<area>: <what>"`, in lower case. Each macro first asks if the profiler was started, which is
one atomic load.

| Where | Zones and plots |
|---|---|
| `main.cpp` | `app: load qml` |
| `solver.cpp` | `words: load` |
| `async/threaded` | `solver: work`, each job that runs off the interface thread |
| `game/game_store.cpp` | `save: write` |
| `developer/frame_profiler.cpp` | each frame of the window, `render: sync ms`, `render: render ms` |

Tracy does not see inside QML: the QML Profiler of Qt Creator does.

## Moving to a new Tracy version

1. In `cmake/TracyClient.cmake`, change the version in the URL and the SHA-512 hash.
2. Make `cmake/tracy/listen-again.patch` again from the new source. Configuring fails if the patch does not apply.
3. Change the version in `LicensesDialog.qml` (two places), on this page and in `docs/store/name-and-licences.md`.
4. Build with `-DICL_ENABLE_TRACY=ON`, and connect with the same version of Tracy.
