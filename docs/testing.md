# Testing & coverage

Testing is mandatory and drives development (TDD): new behaviour gets a
test alongside it, not after the fact.

- **Unit tests** ([`libs/solver/tests/unit`](https://github.com/iainchesworthlabs/countdownsolver/tree/develop/libs/solver/tests/unit))
  cover each behaviour in isolation, including the Numbers, Letters, and
  Conundrum game logic in `countdown::solver`.
- **Integration tests** ([`libs/solver/tests/integration`](https://github.com/iainchesworthlabs/countdownsolver/tree/develop/libs/solver/tests/integration))
  exercise the file-backed dictionary and full solve pipelines together.
- **App tests** ([`apps/countdownsolver/tests`](https://github.com/iainchesworthlabs/countdownsolver/tree/develop/apps/countdownsolver/tests))
  exercise the Qt-facing `Solver` facade with Qt Test.
- **QML tests** ([`apps/countdownsolver/ui-tests`](https://github.com/iainchesworthlabs/countdownsolver/tree/develop/apps/countdownsolver/ui-tests))
  drive the real `Countdown` QML module (Numbers/Letters/Conundrum/Settings
  pages) headlessly with Qt Quick Test, exercising the QML → `solver` →
  library round trip end to end.

The Catch2 suites are registered with CTest via `catch_discover_tests`, so
each `TEST_CASE` is an individually runnable CTest; the Qt Test/Quick Test
suites each register as a single CTest entry covering every case in that
binary.

```sh
ctest --preset windows-msvc-debug
```

Every test carries a label, so one kind can be run on its own:

| Label | Tests |
|---|---|
| `unit` | `libs/solver/tests/unit` |
| `integration` | `libs/solver/tests/integration`, and the app tests in `apps/countdownsolver/tests` |
| `ui` | the QML tests in `apps/countdownsolver/ui-tests` |

```sh
ctest --preset windows-msvc-debug -L unit
```

The benchmarks in `libs/solver/bench` are not registered with CTest.

## Performance budgets

[Engine requirements](product/engine-requirements.md#e12-performance-budgets) sets budgets for a phone and for the
web, and a fifth of the phone figure as the limit on a desktop until they are measured there.
`engine_benchmark.cpp` times each row with a fixed, near-worst input:

```sh
cmake --build --preset windows-msvc-release --target countdown_benchmark_tests
build/windows-msvc-release/bin/countdown_benchmark_tests "[budget]" --benchmark-samples 20
```

Measured on 11 December 2026, MSVC Release, one thread, on a Windows desktop (not a CI runner, phone or browser), with
the English list of 140,425 words:

| Operation | Phone budget | Desktop limit | Measured |
|---|---|---|---|
| Load the dictionary | 1 s | 200 ms | 108 ms |
| Check a word or a numbers answer | 5 ms | 1 ms | under 0.001 ms |
| All words in a rack | 100 ms | 20 ms | 1.5 ms |
| Best numbers solution | 500 ms | 100 ms | 8.5 ms |
| All solutions | 2 s | 400 ms | 15 ms |
| Generate one round | 500 ms | 100 ms | 15 ms (conundrum, the slowest) |
| Generate a Daily set | 2 s | 400 ms | 23 ms |
| Stop after cancellation is requested | 50 ms | 10 ms | 0.7 ms |
| Memory held by the dictionary | 50 MB | 50 MB | 30 MB |

Memory was measured as the growth in the process's private bytes over loading the list, and grows with the list, at
about 220 bytes a word. Loading the dictionary cannot be cancelled.

## The Daily golden file

`libs/solver/tests/data/daily_golden.txt` holds the Daily sets for a few dozen dates, with the generator version and a
checksum of the English word list. It fails if anything would change a set: the generators, the difficulty
thresholds, the word list, or a platform that computes something differently. When the change is intended, raise
`daily::kGeneratorVersion`, run the integration tests, and replace the golden file with the `daily_golden.actual.txt`
the failing test writes in its build directory. Before Daily has shipped, the file may be regenerated without raising
the version.

## Coverage

A dedicated `linux-gcc-coverage` preset builds everything with
`--coverage` (gcov) instrumentation:

```console
$ cmake --preset linux-gcc-coverage -DCMAKE_PREFIX_PATH=<qt>/6.12.0/gcc_64
$ cmake --build --preset linux-gcc-coverage
$ QT_QPA_PLATFORM=offscreen ctest --preset linux-gcc-coverage
$ gcovr --root . --filter 'libs/.*' --filter 'apps/.*' \
    --exclude '.*/(tests|ui-tests|fuzz|bench)/.*' --exclude 'apps/countdownsolver/main\.cpp' \
    --exclude-throw-branches --exclude-unreachable-branches \
    --gcov-ignore-errors=no_working_dir_found \
    --object-directory build/linux-gcc-coverage --print-summary
```

If your default `gcov` doesn't match the compiler that built the coverage
data (e.g. building with `g++-16` but `gcov` resolves to an older
default), add `--gcov-executable gcov-<N>` — a version mismatch doesn't
error, it just silently reports 0% coverage.

CI runs this on every push/PR (`Coverage (Linux, GCC)` in `ci.yml`,
pinning `--gcov-executable gcov-16` to match the `g++-16` it builds with)
and holds each component (`libs/solver`, `apps/countdownsolver`) to the floors in
`tools/coverage-floors.json` with the shared coverage gate. The default is
**90% of lines and 80% of branches**, and a component's floor may be set lower
or higher. A job fails when a component falls below its floor, or when a source
file belongs to no listed component. The gate prints a hint when a component is
more than a point above its floor: raise the floor in the same pull request
that raised the coverage, so it only goes up. The `coverage-report` artifact of a run
holds `coverage.json`; to raise the floors to what that run measured, rounded down, run

```sh
python3 <icl-common-infra>/scripts/coverage_gate.py --report coverage.json --floors tools/coverage-floors.json --write-floors
```

and commit `tools/coverage-floors.json`. It never lowers a floor.
