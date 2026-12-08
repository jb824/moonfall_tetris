# Moonfall

**[Play the demo →](https://jb824.github.io/moonfall_tetris/)** · [Source](https://github.com/jb824/moonfall_tetris) · [Verification](docs/verification.md)

A deterministic falling-tetromino game, with the game engine in MoonBit and a small Canvas host. The release uses linear-memory WebAssembly. The custom `moonbit-tetris-v1` rules favor T pieces; rotations use the documented custom kick system.

![Moonfall after the seeded replay: 1,500 points, 12 lines, level 2](docs/demo.png)

Features include a ghost piece, five-piece preview, lock delay, seeded replay, and pause/resume. The executable settlement, scoring, progression, and weighted-selection rules have 94 discharged proof obligations. The scheduler and RNG bit operations have deterministic regression tests. Gameplay requires a keyboard.

Build and serve from this directory using the installed MoonBit 1.0 RC1 toolchain and Python 3:

```sh
moonx scripts/build_web.mbtx
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist
```

Open <http://localhost:8000/> and select **Start playing**. The generated `dist/` bundle is already included. It contains no remote runtime dependencies.

Focus the board to play. Left/right move, Down soft-drops, Up/X rotate clockwise, Z rotates counterclockwise, Space hard-drops, P/Escape pause or resume, and R restarts the displayed seed. Leaving board focus or hiding the page pauses automatically. Use the seed field to replay a game; **New game** chooses a fresh seed. Seed zero normalizes to `1831565813`. Weighted draws are with replacement, so repeats and droughts are possible.

Run the checks:

```sh
npm ci --ignore-scripts
npx playwright install chromium
moonx scripts/validate.mbtx
```

All checks run locally. This repository has no CI test workflows, scheduled jobs, or automatic publishing on `main` pushes. The complete gate includes browser acceptance and needs the server running. The individual toolchain checks are:

```sh
moon check --target wasm --deny-warn
moon test --target wasm --deny-warn
moon test --target wasm --release --deny-warn
moon prove
moon info
moon fmt
```

`moon prove` needs a configured Why3 solver. This machine's CVC4 compatibility setup and sandbox IPC requirement are documented in [verification](docs/verification.md), along with the exact proved scope and remaining trusted boundaries. Browser acceptance uses `moonx scripts/browser_check.mbtx` with project-local Playwright and its installed Chromium. Reports/screenshots go to `_build/browser/`; overrides are `TETRIS_URL`, `TETRIS_OUTPUT_DIR`, `PLAYWRIGHT_MODULE`, and `CHROMIUM_EXECUTABLE`. The retained replay clears twelve rows using ordinary gameplay inputs and reaches level two. `moonx scripts/find_replay.mbtx` regenerates it through a MoonBit search executable.

After local validation, review, commit, and push the release to `main`. Publish explicitly:

```sh
moonx scripts/publish_web.mbtx --publish
```

The publisher checks bundle/source hashes before pushing only static files to `gh-pages`. With no arguments it prepares a local preview beneath `/moonfall_tetris/` without pushing. GitHub Pages serves the root of `gh-pages` using its standard managed deployment; tests stay on your machine. See [publishing and rollback](docs/publishing.md).

The deployable unit is the contents of `dist/`, with relative asset URLs and no remote runtime dependencies. `dist/release.json` records artifact and source digests. Serve WASM as `application/wasm`; the byte-fetch loader also works without streaming MIME support.

See [rules](docs/rules.md), [WASM ABI](docs/abi.md), and [verification evidence](docs/verification.md).
