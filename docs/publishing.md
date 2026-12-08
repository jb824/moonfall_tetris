# Manual GitHub Pages publication

Live demo: <https://jb824.github.io/moonfall_tetris/>. Source stays on `main`; `gh-pages` contains only `index.html`, `app.js`, `styles.css`, `game.wasm`, `release.json`, and `.nojekyll`.

The first publication was verified on 2026-12-08: all 15 acceptance checks passed against the public HTTPS site, including 12 cleared rows and level 2. The fetched WASM digest matched the reviewed release; see [publication evidence](publication-report.json).

The project has no CI workflows. The old test workflow was disabled and removed. Pushing source commits does not run project tests or publish a new demo. GitHub Pages still performs its standard managed deployment when its publishing branch changes.

## Local release preparation

Use the installed MoonBit toolchain, Python 3, Git, Node.js, npm, and GNU `sha256sum`. Formal checks use the existing Why3/CVC4 installation; `scripts/prove.mbtx` configures its bundled driver paths. Install local browser tools once with `npm ci --ignore-scripts` and `npx playwright install chromium`. No browser tooling is shipped with the game.

Build and serve the bundle, then run all checks locally:

```sh
moonx scripts/build_web.mbtx
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist
```

In another terminal:

```sh
moonx scripts/validate.mbtx
```

The gate runs proofs, tests, bundle checks, publication regression tests, and browser acceptance. Next prepare a preview at the same path prefix used by GitHub Pages:

```sh
moonx scripts/publish_web.mbtx --prepare
```

Serve the printed preview root on an available port, such as 8001, and point the browser check at it:

```sh
python3 -m http.server 8001 --bind 127.0.0.1 --directory <printed-preview-root>
TETRIS_URL=http://127.0.0.1:8001/moonfall_tetris/ moonx scripts/browser_check.mbtx
```

Review the diffs, reports, and screenshots before committing. Include regenerated `dist/` and evidence files in the source commit and push it to `main`. No automated test run follows that push.

## Publish

```sh
moonx scripts/publish_web.mbtx --publish
```

The command requires a clean checkout and a source commit already in `origin/main` history. It verifies the manifest against actual files, rejects added/deleted/changed recorded sources, and checks that staged HTML/JavaScript/CSS match `web/`. A temporary Git repository preserves existing publication history, creates a commit identifying the source revision, and pushes normally to `gh-pages`. It never force-pushes or switches the source working branch. A concurrent update causes a normal Git rejection; fetch/review and retry.

The manifest's `revision` and `source_dirty_at_build` describe the moment the bundle was built. If files were edited before building and then committed, the base revision differs from the publication's source commit. Content hashes bind the exact inputs; the `gh-pages` commit message records the final reviewed source commit. Neither value relabels historical proof results.

Pages is configured once in **Settings → Pages → Deploy from a branch → gh-pages → /(root)**. The repository homepage links to the demo. The `.nojekyll` file requests static-file publication. No custom Actions workflow or paid service is configured.

After publication, open the HTTPS demo and verify loading, controls, pause/restart, assets, and the deterministic replay. For the complete browser check against the actual site:

```sh
TETRIS_URL=https://jb824.github.io/moonfall_tetris/ moonx scripts/browser_check.mbtx
```

The browser report records the fetched WASM digest. A deployment/cache delay can temporarily serve the prior version; compare this digest with the intended manifest before declaring the release live.

## Roll back

Find a source commit corresponding to a previously reviewed release in `gh-pages` history, then run:

```sh
moonx scripts/publish_web.mbtx --publish --revision <source-commit>
```

The publisher extracts that committed source into a temporary directory and validates its recorded bundle before creating a new publication commit. This preserves both branch histories and the current checkout. Rollback requires a release using the v2 manifest and the publishing inputs introduced with this workflow. The previous live site stays in place if local checks or a push fail.
