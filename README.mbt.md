# MoonBit Tetris

A deterministic falling-tetromino game, with the game engine in MoonBit and a small Canvas host. The release uses linear-memory WebAssembly. The custom `moonbit-tetris-v1` rules favor T pieces; rotations use the documented custom kick system.

Build and serve from this directory using the installed MoonBit 1.0 RC1 toolchain and Python 3:

```sh
moonx scripts/build_web.mbtx
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist
```

Open <http://localhost:8000/> and select **Start playing**. The generated `dist/` bundle is already included. It contains no remote runtime dependencies.

Focus the board to play. Left/right move, Down soft-drops, Up/X rotate clockwise, Z rotates counterclockwise, Space hard-drops, P/Escape pause or resume, and R restarts the displayed seed. Leaving board focus or hiding the page pauses automatically. Use the seed field to replay a game; **New game** chooses a fresh seed. Seed zero normalizes to `1831565813`. Weighted draws are with replacement, so repeats and droughts are possible.

Run the checks:

```sh
moonx scripts/validate.mbtx
```

That complete gate includes browser acceptance and needs the server running. The individual toolchain checks are:

```sh
moon check --target wasm --deny-warn
moon test --target wasm --deny-warn
moon test --target wasm --release --deny-warn
moon prove
moon info
moon fmt
```

`moon prove` needs a configured Why3 solver. This machine's CVC4 compatibility setup and sandbox IPC requirement are documented in [verification](docs/verification.md), along with the exact proved scope and remaining trusted boundaries. Browser acceptance uses `moonx scripts/browser_check.mbtx`; set `PLAYWRIGHT_MODULE`, `CHROMIUM_EXECUTABLE`, and `TETRIS_REPLAY=fixtures/replay.json` for your environment. The retained replay clears twelve rows using ordinary gameplay inputs and reaches level two. `moonx scripts/find_replay.mbtx` regenerates it through a MoonBit search executable.

Publish the **contents** of `dist/` to a static host. Keep `game.wasm`, `app.js`, and `styles.css` beside `index.html`; relative URLs also support a subdirectory. Serve WASM as `application/wasm`. The loader fetches bytes and does not depend on streaming MIME support. `dist/release.json` records artifact and source digests. No public deployment is included.

See [rules](docs/rules.md), [WASM ABI](docs/abi.md), and [verification evidence](docs/verification.md).
