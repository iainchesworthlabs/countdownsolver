# Sound effects

All of these are synthesised by [`tools/build_sounds.py`](../../../../tools/build_sounds.py) from sine waves and
filtered noise. Nothing is sampled or taken from anywhere else, and they carry the project's licence
(GPL-3.0-or-later).

Do not edit a `.wav` by hand. Change the script, run it, and commit what it writes:

```sh
python3 tools/build_sounds.py
```

| File | Event | What it is |
|---|---|---|
| `pick.wav` | `pick` | A wooden "tok" |
| `combine.wav` | `combine` | Two toks, the second higher |
| `reject.wav` | `reject` | A dull thud |
| `tick_10.wav` … `tick_1.wav` | `tick` | A clack for each of the last ten seconds, rising |
| `time_up.wav` | `timeUp` | Blocks falling |
| `step_1.wav` … `step_6.wav` | `step` | A clack, a little higher each step |
| `exact.wav` | `exact` | A run of clacks and a clap |

Nothing here may borrow from the TV show's music ([the design spec](../../DESIGN_SPEC.md)).
