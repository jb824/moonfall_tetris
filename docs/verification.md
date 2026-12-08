# Verification record

Ruleset: `moonbit-tetris-v1`. This repository initially had no commit, so content digests identify the checked source. `dist/release.json` records the build command, compiler version, exact source digests, and all shipped asset digests. The browser report records the bytes actually fetched over HTTP. `docs/evidence/validation.txt` is written only after all gates in `scripts/validate.mbtx` pass.

Final result: **94/94 proof obligations discharged** (88 rules, 6 RNG), with zero timeouts, unknowns, invalid results, or skipped goals. P01–P08 are proved within the kernel scope below. Debug and release WASM each passed **26/26 tests**, and JavaScript core tests passed **25/25**; checks/builds denied warnings. Chromium passed **15/15 acceptance checks**. The served release WASM SHA256 is `8842b5766fb3b24e2581d296cc0610baf079f8ed04550864d593ada29b64bb9d`. No required outcome remains blocked.

| Evidence category | Scope |
| --- | --- |
| Proved | P01–P08; retained [rules report](evidence/rules.proof.json), [RNG report](evidence/rng.proof.json), and generated WhyML. |
| Tested | Scheduler, runtime validation, bitwise RNG, WASM ABI, seeded replay, browser host; [validation log](evidence/validation.txt) and [browser report](browser-report.json). |
| Trusted | Compiler/proof translation, integer prelude, Why3/CVC4, WASM/browser execution; detailed below. |
| Blocked | None. Second browser engine coverage was unavailable and is explicitly excluded. |

## Reproduce

```sh
moonx scripts/validate.mbtx
```

Start the port-8000 server first using the README command. The script formats, checks with warnings denied, proves the whole module, tests debug/release WASM and the core on JavaScript, regenerates interfaces, formats again, stages the release, checks bundle integrity, runs three publication regression tests, and drives the actual served bundle in Chromium. Browser checks use the project-local Playwright package and its installed Chromium; optional overrides are `PLAYWRIGHT_MODULE` and `CHROMIUM_EXECUTABLE`. Reports/screenshots go to `_build/browser/` or `TETRIS_OUTPUT_DIR`. The browser check defaults to `fixtures/replay.json`. All validation runs locally; the repository has no CI workflow.

For proof alone:

```sh
moonx scripts/prove.mbtx
```

The wrapper uses system Why3 detection to generate `_build/why3.conf`, resolves bundled Why3 paths from the actual `moon` installation, and runs **module-root** `moon prove --why3-config _build/why3.conf`. It accepts extra `moon prove` arguments. This machine requires `WHY3DATA=~/.moon/share/why3` and `WHY3LIB=~/.moon/lib/why3` to avoid obsolete compiled-in paths. The wrapper supplies them, honoring explicit overrides. CVC4 1.8 works through this configuration. Default `moon prove` searches only Z3/CVC5/Alt-Ergo and therefore does not discover this CVC4 installation. Why3's local server requires IPC outside the restricted agent sandbox: sandboxed attempts hung; approved execution completed. This is an execution-permission requirement, not a weakened proof mode.

## Tool capabilities

The complete output of `moon version --all`, `moon check --help`, `moon test --help`, `moon prove --help`, `moon build --help`, `moonx --help`, `why3 --version`, and `cvc4 --version` is saved in [toolchain.txt](evidence/toolchain.txt).

Observed toolchain: Moon 0.1.20261126 (`ccd306a`), moonc 1.0.0-rc1+3c0520448, moonrun 0.1.20261126; Why3 1.8.0; CVC4 1.8. The current `moon.mod`/`moon.pkg`, explicit-width integers, proof-enabled packages, foreign libraries, scalar `#export_name`, and `.mbtx` scripts are supported. Structured build artifacts identify the release package, backend, and actual path. No legacy manifest compatibility workaround or MoonBit upgrade was needed. The six RNG proof obligations were the initial successful satisfiable proof probe.

`moon ide doc` could not load bundled core metadata in this installation; API discovery used the installed source/interface files after that failure. Semantic `moon ide rename` successfully renamed the engine's movement helper. No standard-library API behavior was inferred from unsupported documentation syntax.

## Proof scope

The executable rules use immutable ten-cell rows and an immutable recursive board. `.mbtp` files define exact semantic observers, invariants, and postconditions. Runtime operations carry contracts; the engine calls the same settlement kernel compiled into the release WASM. There is no separate optimized runtime implementation. The generated WhyML and proof reports are retained in `docs/evidence/` by the final validation script.

| Obligation | Executable functions and claim |
| --- | --- |
| P01 | `score_award`: exact 0/100/300/500/800 base table times the old level; nonnegative and at most 16000. |
| P02 | `saturating_add`: exact mathematical minimum, bounded result, no decrease, safe branch-before-add implementation. |
| P03 | `level`: exact capped quotient formula, bounds 1–20; threshold and monotonicity lemmas. |
| P04 | `gravity`: exact floor-at-80 formula, bounds 80–1000; strict successive-level decrease and maximum-level composition. |
| P05 | `is_full`, `remove_full`, `prepend_empty`: exact full-row detection and count, unchanged ordered survivors, restored dimensions, empty top rows, occupancy conservation. |
| P06 | `row_put`, `put_at`, settlement kernel: insert into empty cells, exact unchanged-cell behavior and occupancy increment; each cell adds at most one full row, so four distinct cells clear at most four rows from a no-full-row board. |
| P07 | `settle_kernel`: compose placement and compaction, establish helper preconditions, award from actual returned count and pre-clear level, saturate both counters; preserve valid no-full-row board and `occupied_after = occupied_before + 4 - 10*cleared`. |
| P08 | `select_weighted`, `selection_unique`, weight validation/total: unique valid piece in the cumulative interval for every valid ticket and positive seven-weight table. |

Proof results must be read from the retained reports; a timeout, unknown, skipped result, or empty report is not a pass. There are no `proof_axiomatized` declarations or user-supplied axioms. Conditions use explicit semantic functions to avoid the installed verifier's problematic lowering of mixed boolean connectives. Exact recurrence definitions describe survivor content and order; conservation alone is not treated as a compaction proof.

## Runtime boundary and machine bounds

The engine-to-kernel adapter is checked executable code. It rejects invalid counters/color, a non-four-cell array, duplicate/out-of-bounds/occupied points, and preexisting full rows. Immutable board constructors are opaque outside the rules package; the exported construction helpers preserve dimensions and cell values. The verified kernel then establishes preconditions for each subsequent insertion, compaction, and arithmetic call. The mutable scheduler, host adapter, and the validation of array inputs are tested rather than claimed as formally verified.

Every legal active piece has four distinct cells by the seven geometry tables and invertible box rotations; translation preserves distinctness. Candidate validation preserves occupancy. Reset supplies an empty 24-row board. Successful settlement preserves dimensions/cell ranges and absence of full rows. This gives the reachable-state invariant at the engine-to-kernel boundary. Legal nonempty examples, including every clear count, threshold crossings, and hidden-row rescue, exercise satisfiable preconditions.

MoonBit proof arithmetic uses mathematical integers, so machine bounds require a separate range argument and WASM tests. For valid rules inputs, base×level is at most 16000; caps are below Int32 maximum. `cap-delta` is nonnegative and addition occurs only when its result is at most cap. Quotient inputs are at most one billion; level arithmetic remains at most twenty. Gravity intermediates are at most 950. Board height is at most24, row occupancy at most10, board occupancy at most240, and `10*cleared` at most240 for general compaction. Four-cell settlement restricts clears to at most4.

Engine poses remain near the 10×24 board: only validated moves/kicks commit. Fall timers reach at most1000 ms before reset, repeat timers at most150 ms, grounded time at most500 ms before settlement, and reset count at most15. Input queues reject beyond256 pending edges. Each tick adds only10 ms and each frame emits at most25 ticks. The bounded scheduler never accumulates an unbounded elapsed-time backlog.

Xorshift uses UInt32 wrapping bit operations; known-answer tests establish the expected implementation behavior. Widening to UInt64 precedes subtract-one, rejection limit, and modulo arithmetic. Weights are individually bounded and validated before their sum (at most458745 during validation and at most65535 when accepted). Unsigned seed bits cross the scalar ABI unchanged and are displayed with JavaScript `>>>0`. No claim of a bitvector proof of Xorshift, unpredictability, independence, or empirical fairness is made.

## Test and browser evidence

Runtime tests cover every piece/orientation, inverse rotations, walls/floor/hidden rows, ordered floor kicks, blocked rotations, zero-to-four legal clears, separated survivor rows, scoring across all levels, threshold examples, both caps, exact490/500ms locking, reset-budget exhaustion, airborne timer retention, shared soft-drop timing, horizontal repeat, hard-drop action draining, pause immobility, rescue/top-out, unchanged queue/RNG on failed spawn, seeded determinism, observational getters, invalid ABI inputs, raw RNG vectors, rejection boundaries/retry, and invalid weights.

The retained 33-placement replay starts from empty state with seed1, submits only ordinary rotation/movement/hard-drop inputs, and finishes running with12 lines,1500 points,level2,950ms gravity,RNG832402814,queue `[L,T,O,O,Z]`. The first clear occurs at placement5 and the tenth line at placement31. The MoonBit replay checks all final board cells, queue, RNG, pose, counters, and timers. The browser repeats the same keyboard trace against the HTTP-loaded release artifact and compares every exposed state field; private timers are checked in MoonBit tests.

[browser-report.json](browser-report.json) records Chromium141.0.7390.37 from the pinned Playwright1.56.1 package, actual URL and artifact SHA256, imports/exports, full replay result, and15 acceptance checks. The initial implementation was also checked with Chromium151.0.7922.34. Checks include ordinary keyboard play, soft/hard drop, both rotations, pause/resume, restart, game-over behavior, focus cleanup, simulated hidden-document notification, OS-repeat rejection, equivalent accepted frame schedules,250ms clamp, high-bit/zero seeds, invalid arguments, observational getters, and desktop/375px layout. No asset failures, console errors, or WASM traps were observed. The module has zero imports. Desktop and mobile screenshots were inspected. A second browser engine was unavailable and was not tested.

## Trusted dependencies and publication status

The MoonBit compiler and proof translation, bundled mathematical-integer prelude, Why3 drivers, CVC4, WASM runtime, browser, Canvas renderer, browser clock/focus notifications, host input adapter, and mutable scheduler remain trusted or tested boundaries. Source-level verification is not a compiler-correctness or end-to-end browser theorem. Exactly-once scheduling and input cleanup have regression evidence, not a discharged scheduler proof.

The reviewed bundle is published at <https://jb824.github.io/moonfall_tetris/> using the root of `gh-pages`. On 2026-12-08, the public HTTPS site passed all 15 browser checks, including the 12-line replay, level 2 transition, and exact WASM digest comparison; see [publication-report.json](publication-report.json). Source release commit: `5d2ab6c70c4e15a86a3f7604135a6c839af7d397`; initial Pages commit: `a8e9802c48515fb0b6681d4fc69ed64075602ddb`. The same checks also passed locally under `/moonfall_tetris/` before publication.

Publication is manual through `moonx scripts/publish_web.mbtx --publish`. The previous test workflow is disabled and removed; all validation runs locally. GitHub Pages performs its standard managed deployment for the publishing branch. No additional network service is required to play after the bundle is fetched. See [publishing and rollback](publishing.md).
