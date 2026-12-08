# AGENTS.md — MoonBit Tetris with verified rules and a browser WASM build

## 1. Mission and completion contract

Build a playable falling-tetromino game in MoonBit. Apply formal methods to the executable row-clearing, scoring, level, and gravity rules. Compile the same implementation to WebAssembly and deliver a static browser application that runs at `http://localhost:8000/`.

This file is an implementation harness: its checks are requirements for the eventual game, not a claim that implementation or verification has already happened. Numerical values and gameplay policies below are explicit project defaults. They define a custom ruleset, `moonbit-tetris-v1`, and are not a claim of conformance to an official Tetris guideline.

Complete the work through the following outcomes:

1. A playable browser game with movement, clockwise/counterclockwise rotation, soft drop, hard drop, row clearing, pause, restart, next-piece preview, and a ghost piece.
2. Machine-checked contracts connecting actual completed rows to the score awarded by the executable MoonBit code.
3. Machine-checked level thresholds and gravity intervals, with explicit runtime integer bounds.
4. Seeded Xorshift32 and deliberate nonuniform tetromino selection, with reproducible tests.
5. A release `.wasm` artifact, a minimal HTML/CSS/JavaScript host, and a reproducible `dist/` assembly command.
6. Browser validation of the final release artifact on port 8000, including a row clear and a level transition.
7. A concise README and a verification report recording successful checks, assumptions, and any remaining limitations.

Keep implementing and validating until these outcomes are met. A scaffold, a passing type check, a JavaScript-only game, or proof annotations without discharged obligations does not satisfy the task. If a required tool or proof capability is genuinely unavailable, finish the independent work, preserve a small reproducer, and report the exact blocked requirement; do not mark the project verified or complete.

## 2. Read the MoonBit skills and inspect the installed toolchain first

MoonBit is already installed in the intended development environment. Use that installation; do not begin by reinstalling or upgrading it.

Read the enclosing repository instructions and locate the module and package manifests. Read the installed `moonbit-agent-guide` and `moonbit-proof` skills. Their upstream sources are:

- [MoonBit agent guide](https://github.com/moonbitlang/moonbit-agent-guide/blob/main/moonbit-agent-guide/SKILL.md)
- [MoonBit proof skill](https://github.com/moonbitlang/moonbit-agent-guide/blob/main/moonbit-proof/SKILL.md)
- [Skill repository](https://github.com/moonbitlang/moonbit-agent-guide)

Resolve the actual installed skill paths. If missing, retrieve the relevant official skill files and their required references, recording the source revision. Read referenced build or proof examples when needed. Do not substitute an unrelated MoonBit tutorial for the proof skill.

Record the results of these capability checks in `docs/verification.md`:

```bash
moon version --all
moon check --help
moon test --help
moon prove --help
moon build --help
moonx --help
```

If a flag is unavailable, use the installed command's documented equivalent and record it. Inspect the available solver and its version, then run one small, satisfiable contract through the actual prover. A help page alone does not establish that verification works.

Version-sensitive rules:

- Follow the local toolchain's accepted syntax. Current upstream guidance uses `moon.mod`, `moon.pkg`, explicit-width integer names, `proof_enabled = true`, and foreign-library exports. Older installations may need their documented equivalents. Do not mix manifest generations or create legacy JSON manifests for a toolchain that supports the current form.
- MoonBit v0.10.9 release notes say Why3 components are bundled and at least one of Z3, CVC5, or Alt-Ergo is needed. Older verification setup pages describe a separate Why3 installation. Establish the local behavior with a proof probe before installing anything.
- Use `moon ide doc` for API discovery and the semantic navigation commands from the skill. Do not guess standard-library APIs or copy unsupported syntax.
- Follow the agent guide's `.mbtx` convention for authored build/check automation. Use `moonx` to run those scripts. Direct commands such as the standard Python HTTP server are permitted. Browser JavaScript is application code.
- If the installed compiler predates `.mbtx` support, keep initial build/check steps as direct documented commands and record the compatibility limitation before choosing an equivalent workflow. Do not silently upgrade the user's tools.
- Separate top-level MoonBit items with `///|`. Use dedicated `_test.mbt` files and `_wbtest.mbt` only where private access is necessary. Regenerate and review `pkg.generated.mbti`; never edit it by hand.

## 3. Architecture: verified core and a small browser host

Keep domain behavior in MoonBit. JavaScript loads WASM, translates browser events, schedules ticks, renders snapshots, and updates accessible UI text.

| Area | Responsibility |
| --- | --- |
| `rules/` | Pure board operations, placement validation, row compaction, scoring, level calculation, gravity calculation, contracts and proof models. |
| `rng/` | Xorshift32 state, seed normalization, bounded sampling, weighted ticket mapping, and known-answer tests. |
| `engine/` | Deterministic game state, inputs, timers, spawning, queue, ghost calculation, and calls into the verified rules. |
| `web_api/` | Scalar WASM exports, argument validation, and the single owned engine instance. |
| `web/` | HTML, CSS, browser loader, Canvas renderer, input adapter, and status controls. |
| `scripts/` | Build/check/staging automation in `.mbtx`, where supported by the installed toolchain. |
| `docs/` | Rules, ABI, verification evidence, and publication instructions. |
| `dist/` | Generated static release site. |

Use package manifests in actual package directories. Adapt this layout to an existing repository rather than duplicating its module.

The rules package must be proof-friendly. Prefer immutable records and functional transformations. Choose a representation the installed verifier can lower; a small immutable row/cell structure is acceptable for a 240-cell board. Probe unfamiliar array usage early: current proof documentation restricts escaping mutable `FixedArray` values. If a separate optimized representation is introduced, prove its correspondence or explicitly restrict the verified claim; do not replace proved code with an unproved runtime copy.

JavaScript must not recompute score, count cleared rows, choose pieces, resolve collisions, implement rotation, or derive levels. The WASM artifact must execute the same rule functions that were proved. Rendering and state getters must be observational: they cannot consume RNG state or advance the game.

## 4. Authoritative ruleset

### 4.1 Constants and state

| Setting | Default |
| --- | --- |
| Visible playfield | 10 columns by 20 rows |
| Hidden spawn rows | 4; logical board height is 24 |
| Coordinates | `x = 0..9`, `y = 0..23`, increasing downward; visible rows are `4..23` |
| Spawn origin | `(3, 3)` for the local piece coordinates below |
| Initial score / total lines / level | `0 / 0 / 1` |
| Lines per level | 10 |
| Maximum level | 20 |
| Fixed simulation step | 10 ms |
| Lock delay | 500 ms of grounded time |
| Maximum lock-delay resets | 15 per spawned piece |
| Next-piece preview | 5 pieces |
| Counter representation | Bounded nonnegative `Int32` |
| Score cap | 2,000,000,000 |
| Total-lines cap | 1,000,000,000 |

The core owns the locked board, active piece, preview queue, PRNG state, counters, mode, held inputs, and bounded per-piece timers. Keep active/ghost cells separate from locked cells. Derive level and gravity from total lines, or enforce that cached values agree with those functions.

Modes are `Running`, `Paused`, and `GameOver`. Reset starts a new running game; the browser can show a start screen before requesting reset. Paused or game-over state cannot advance board, counters, queue, PRNG, or simulation timers. Input cleanup and an explicit resume/reset are allowed state transitions.

### 4.2 Piece geometry, movement, and rotation

Use piece order `I, O, T, S, Z, J, L` consistently for RNG weights, fixtures, and ABI IDs. Store all occupied offsets as distinct integer pairs. Initial orientations are:

| Piece | Occupied offsets from its origin |
| --- | --- |
| I | `(0,1), (1,1), (2,1), (3,1)` |
| O | `(1,0), (2,0), (1,1), (2,1)` |
| T | `(1,0), (0,1), (1,1), (2,1)` |
| S | `(1,0), (2,0), (0,1), (1,1)` |
| Z | `(0,0), (1,0), (1,1), (2,1)` |
| J | `(0,0), (0,1), (1,1), (2,1)` |
| L | `(2,0), (0,1), (1,1), (2,1)` |

Use a documented custom rotation system:

- For `J/L/S/T/Z`, rotate inside a 3-by-3 box. Clockwise: `(x,y) -> (2-y,x)`; counterclockwise: `(x,y) -> (y,2-x)`.
- For `I`, use the corresponding 4-by-4 formulas with `3` replacing `2`.
- `O` rotation is a no-op and cannot reset the lock timer.
- Try kick offsets in this exact order: `(0,0), (-1,0), (1,0), (-2,0), (2,0), (0,-1), (0,-2)`. Negative `y` means upward. Apply the same order for either rotation direction.
- Commit the first candidate whose four cells are within the logical board and do not overlap locked cells. If every candidate fails, leave pose and lock timer unchanged.
- Call this a custom rotation system. It is not SRS. Changing to SRS later requires a versioned rules change and complete orientation/kick fixtures.

Movement accepts a candidate only when all four cells are legal. A failed movement must not write any board cells. Hard drop computes the largest nonnegative legal downward displacement and locks immediately, including when that displacement is zero. The ghost uses this same landing calculation without changing state.

### 4.3 Lock, clear, award, top-out, and spawn order

Process a lock as one atomic core transition:

1. Establish that the active piece has four distinct legal cells and that the locked board contains no already-full rows.
2. Insert the four cells into the locked board exactly once.
3. Identify every full logical row, including hidden rows.
4. Remove all full rows simultaneously. Preserve the contents and relative order of surviving rows; prepend the same number of empty rows.
5. Use the returned clear count to update score and total lines once. Derive the new level and gravity.
6. Consume the old active piece and reset its timers and pending one-shot actions.
7. If any locked cell remains in the hidden rows after compaction, enter `GameOver` without consuming or replenishing the preview queue.
8. Otherwise inspect the front preview piece at its initial spawn pose. If it collides, enter `GameOver` without consuming or replenishing that queue.
9. On a successful spawn, consume that front piece, generate exactly one replacement at the queue tail, and reset all per-piece timing/reset counters.

Checking hidden-row top-out after clearing allows a line clear to rescue the board. Define this behavior in fixtures. Do not animate a second logical clear or award points from an animation callback.

At reset, normalize the seed, generate one active piece and then five queued pieces in that order, and zero counters, timers, pending inputs, and per-piece flags. Replaying with the same seed must reproduce this initialization exactly.

### 4.4 Scoring, thresholds, and speed

Only row clears award points in this ruleset. Use this base table:

| Rows cleared by this lock `k` | 0 | 1 | 2 | 3 | 4 |
| --- | --- | --- | --- | --- | --- |
| Base points `B(k)` | 0 | 100 | 300 | 500 | 800 |

For nonnegative total cleared lines `n`:

```text
level(n) = 1 + min(n div 10, 19)
gravity_ms(level) = max(80, 1000 - 50 * (level - 1))

old_level = level(old_lines)
award = B(k) * old_level
new_score = saturating_add(old_score, award, SCORE_CAP)
new_lines = saturating_add(old_lines, k, LINES_CAP)
new_level = level(new_lines)
new_gravity = gravity_ms(new_level)
```

The multiplier is the level **before** the clear. The next piece uses the new level's gravity. Levels increase at 10, 20, 30, ... cleared lines, reaching level 20 at 190 lines. Level 20 stays at 80 ms per automatic downward cell.

Implement saturation by checking against `cap - delta` before addition, rather than adding and then attempting to detect overflow. Establish `0 <= delta <= cap` first. Here the maximum line award is `800 * 20 = 16,000`; even intermediate arithmetic must stay in the declared machine range. Display a capped counter consistently and describe its cap in the rules.

Required examples, before score saturation:

| Old total lines | Cleared | Award | New total lines | New level | New gravity |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 0 | 0 | 0 | 1 | 1000 ms |
| 9 | 1 | 100 | 10 | 2 | 950 ms |
| 8 | 4 | 800 | 12 | 2 | 950 ms |
| 19 | 4 | 1600 | 23 | 3 | 900 ms |
| 189 | 1 | 1900 | 190 | 20 | 80 ms |

Soft/hard drops have no bonus in v1. T-spins, combos, back-to-back bonuses, and perfect-clear bonuses are later ruleset extensions; they require new formulas and proof/test cases.

### 4.5 Time and input

Use a 10 ms deterministic core tick. Browser animation frequency must not determine gravity. The browser accumulates elapsed time and sends whole ticks; clamp one frame's accepted elapsed time to 250 ms. Discard time spent paused or hidden. Document that this clamp intentionally drops excess wall time after a long stall.

Suggested controls:

| Input | Action |
| --- | --- |
| Left / Right | Move horizontally |
| Down | Soft drop |
| Up or X | Rotate clockwise |
| Z | Rotate counterclockwise |
| Space | Hard drop |
| P or Escape | Pause/resume |
| R | Restart with the displayed seed |
| New game button | Choose a new seed and reset |

Implement horizontal repeat in the core: one immediate move, a 150 ms initial delay, then a 50 ms repeat interval. Ignore browser/OS repeat events. If left and right are both held, the most recently pressed direction wins; after its release, the remaining held direction begins a fresh repeat cycle.

Use one shared fall timer for automatic gravity and soft drop. Its interval is `gravity_ms(level)` normally and `min(gravity_ms(level), 30)` while Down is held. Changing the held state preserves accumulated fall time. Add 10 ms per running tick; when the interval is reached, attempt one downward move and reset the fall timer to zero whether the move succeeds or is blocked. Do not apply a second gravity move, carry a backlog, or add a separate downward move on the Down key edge. Spawning resets the fall timer. Soft drop awards no points.

Process pause, resume, reset, and focus-loss cleanup independently of simulation advancement, including while paused. Only ordinary gameplay edges wait for running tick boundaries. Resuming must not require advancing a paused timer. In a running tick, process those gameplay edges in recorded order, then horizontal repeat, then the shared fall timer, then grounded-time expiry. Avoid repeating a direction twice on its initial-press tick.

A hard drop that locks ends that tick's piece processing: suppress remaining movement, rotation, drop, and gravity effects on the newly spawned piece. Still drain key-state edges, especially key releases, and apply control/cleanup transitions. Do not defer discarded one-shot actions to the new piece. Otherwise a late key-up can leave an input permanently held.

A successful lateral move or nontrivial rotation that starts grounded must reset grounded time to zero and increment the reset count exactly once if that count is below 15. At 15, preserve both values. Failed actions and O rotations leave both unchanged. Airborne time freezes accumulated grounded time; reaching air does not replenish the reset budget. Hard drop bypasses the delay.

Use this precise boundary convention: after input and falling, if the same active piece is grounded, add 10 ms to its grounded timer, including on its first landing tick or a tick that reset the timer. Lock when the resulting value reaches 500 ms. If airborne, retain the timer without advancing it. A valid reset action is processed before that tick's expiry check. A hard-drop settlement or mode change ends this timing phase. Cover these conventions with exact 490/500 ms fixtures.

Automatically pause on document hiding or loss of gameplay focus. Clear held inputs on pause, blur, reset, and game over. Resume requires an explicit action and resets the browser's wall-clock accumulator. Prevent arrow/space scrolling only while gameplay owns focus; buttons and seed entry remain keyboard accessible.

Hold is optional after the required game works. If added, allow it once between successful locks, reset the held-in piece to its initial spawn pose, and document queue/RNG consumption. A nonempty hold swap must not draw another piece; an empty hold consumes and replenishes the queue exactly once. Version and test the top-out behavior of a failed hold spawn.

## 5. Xorshift32 and deliberately weighted piece selection

Xorshift is the raw pseudorandom stream. Nonuniform piece probabilities come from a separate weight table. Implement these as separate functions so their contracts and tests remain clear.

### 5.1 Raw generator

Use classic Xorshift32 with shifts `(13, 17, 5)`:

```text
x = x XOR (x << 13)
x = x XOR (x >> 17)
x = x XOR (x << 5)
```

Every operation uses unsigned 32-bit semantics: left-shifted high bits are discarded and right shift is logical. Use the installed MoonBit toolchain's explicit unsigned type. Normalize seed `0` to `0x6D2B79F5`; retain every other 32-bit seed unchanged. Display and record the normalized seed.

For a new game, the host may obtain one seed from `crypto.getRandomValues`, then pass it to MoonBit. All subsequent piece generation uses the MoonBit PRNG. No per-piece calls to browser randomness, wall-clock time, or `Math.random` are allowed.

Known-answer fixture for seed `1`, with one generator advance per output:

```text
270369, 67634689, 2647435461, 307599695, 2398689233,
745495504, 632435482, 435756210, 2005365029, 2916098932
```

### 5.2 Weight table and bounded mapping

The v1 default deliberately favors T pieces. These are project choices, not a claim that the resulting difficulty has been statistically optimized.

| Piece | I | O | T | S | Z | J | L |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Weight | 1 | 1 | 2 | 1 | 1 | 1 | 1 |
| Ticket interval | `[0,1)` | `[1,2)` | `[2,4)` | `[4,5)` | `[5,6)` | `[6,7)` | `[7,8)` |

Sampling is with replacement. Repeats and long droughts are possible. Do not silently replace this with a seven-bag randomizer. If a bag mode or anti-drought rule is added later, name it as a different mode with its own rules and tests.

Validate exactly seven positive integer weights and total `1 <= W <= 65,535`. Keep weights fixed during a game. Compute sums and range-reduction intermediates in a sufficiently wide unsigned type.

For the nonzero-state Xorshift32 stream, the raw domain has `M = 2^32 - 1` values. Use:

```text
M = 4,294,967,295
u = widen(next_xorshift32()) - 1
limit = M - (M mod W)

if u >= limit: advance the PRNG and retry
otherwise: ticket = u mod W

choose the first piece whose cumulative weight is greater than ticket
```

For the default `W = 8`, `limit = 4,294,967,288`. This mapping removes the extra modulo bias from reducing the raw domain to tickets. Do not substitute a rejection formula that assumes Xorshift32 emits zero or covers all `2^32` words. Do not use a biased fallback after a retry limit; an explicitly reported internal RNG failure is preferable to silently changing the distribution.

The first ten accepted tickets for seed `1` are `0,0,4,6,0,7,1,1,4,3`, selecting `I,I,S,J,I,L,O,O,S,T` in the declared order.

The defensible mapping claim is that accepted raw words are divided evenly among tickets, and each piece receives its weight's number of tickets. This does not establish independent PRNG outputs or exact frequencies in a short game. A histogram is a diagnostic, not a proof.

## 6. Formal verification obligations

### 6.1 Use actual contracts and prove the executable functions

Enable proof support in every package owning required obligations. Current syntax is `proof_enabled = true` in `moon.pkg`; validate the installed form first. Keep executable functions and their contracts in `.mbt`; keep models, predicates, and lemmas in `.mbtp`.

Use `proof_require`, `proof_ensure`, `proof_assert`, and proof-relevant loop invariants. Use `proof_yield` for facts about a loop's returned value and `proof_decrease` when termination needs an explicit measure. Prefer named `*_inv`, `*_pre`, and `*_post` predicates and small lemmas introduced in response to actual failing obligations.

A syntax illustration, to adapt and compile with the installed toolchain:

```moonbit
pub fn score_award(cleared : Int32, level : Int32) -> Int32 where {
  proof_require: score_award_pre(cleared, level),
  proof_ensure: result => score_award_post(cleared, level, result),
} {
  // Implement the executable points rule here.
}
```

The illustration is deliberately not an implementation. Required postconditions must state the rule independently of the implementation; `result == the_same_function(...)` is not a useful specification.

### 6.2 Required proof inventory

Assign stable obligation IDs and map them to actual functions and proof output:

| ID | Required property |
| --- | --- |
| P01 | The line-award function implements all five entries of `B(k) * old_level`; `0 <= k <= 4`, `1 <= level <= 20`, and `0 <= award <= 16,000`. |
| P02 | Saturating addition implements `min(cap, old + delta)` in the mathematical model, is monotone, and uses machine-safe intermediates. Score calls have `old in 0..SCORE_CAP`, `delta in 0..16000`; line calls have `old in 0..LINES_CAP`, `delta in 0..4`. The helper requires `0 <= delta <= cap`. |
| P03 | `level(n)` equals `1 + min(n div 10, 19)`, is monotone, and lies in `1..20`; every threshold uses the correct interval. |
| P04 | Gravity matches the formula, lies in `80..1000` ms, and decreases strictly between successive valid levels 1 through 20. For `190 <= n <= LINES_CAP`, the composition `gravity_ms(level(n))` equals 80 ms. |
| P05 | Full-row detection is exact; compaction removes precisely those rows, preserves survivor contents/order and board dimensions, inserts empty top rows, and returns the exact number removed. |
| P06 | A legal placement inserts four distinct previously empty cells. Starting from a board with no full rows, the ensuing clear count is in `0..4`; the resulting board has no full rows. |
| P07 | The executable settlement operation composes placement, P05, and P01–P04, using the actual clear count and pre-clear level to produce the specified new board and counters. |
| P08 | For valid positive weights and a ticket in `0..W-1`, weighted selection returns exactly one valid piece whose cumulative interval contains that ticket. |

The core board invariants must include valid dimensions/cell values and no full rows between settlements. The active-piece invariant states exactly four distinct cells and legal occupancy. For a successful lock and clear, require the conservation relation:

```text
occupied_after = occupied_before + 4 - 10 * cleared
```

The bound `cleared <= 4` requires the no-preexisting-full-row invariant. A general compaction helper accepting arbitrary boards can clear up to 24 rows; do not incorrectly apply the scoring precondition to every arbitrary board fixture.

P07 must verify the actual composed function invoked by the engine. Proving a mathematical model, table, or unused helper is insufficient. Prove callers establish required preconditions inside the verified kernel. Document the engine-to-kernel boundary and validate it at runtime. Exactly-once consumption of an active piece by the scheduler also needs regression coverage; do not claim it is formally proved unless the scheduler transition itself was included in discharged obligations.

### 6.3 Proof integrity and trust boundary

- Required game-rule claims must have successful proof obligations. Unknown, timed out, skipped, empty, or assumed results are not passes.
- Do not use `proof_axiomatized`, `assume false`, impossible preconditions, or equivalent shortcuts to satisfy P01–P08. Use concrete gameplay witnesses to demonstrate satisfiability and an invariant argument to establish coverage of reachable legal states.
- Inspect the actual failure and generated proof report before editing a contract. Distinguish a false property, a missing invariant, and a compiler-lowering limitation. Do not weaken the rules to make the prover green.
- Keep imported proof theories and their declared mappings explicit. Record every external assumption and all trusted dependencies.
- Current MoonBit proof documentation uses mathematical integers and does not automatically establish machine-overflow behavior. Establish range discipline for every arithmetic intermediate and test machine-boundary cases on the WASM backend. Timer values, seed conversions, and weighted sums need their own bounds.
- Xorshift's word-level correctness is a known-answer/cross-backend test obligation by default. Do not call it formally verified based only on unbounded-integer proofs. A stronger claim requires a bitvector model linked to the executable XOR/shift/conversion operations.
- The compiler, proof translation, SMT solver, WASM runtime, browser, and host interface remain trusted. Source-level contracts do not constitute an end-to-end compiler-correctness theorem.

Run targeted proofs during development, then run `moon prove` from the module root for the final gate. Targeted package proving may assume dependency contracts. Do not append `--target wasm` to `moon prove` unless the installed help explicitly supports it.

Keep an evidence matrix distinguishing `proved`, `tested`, `trusted`, and `blocked`. Final proof evidence must record the source revision or content digest, compiler/solver versions, commands, obligation results, report paths, and relevant assumptions.

## 7. Tests that exercise meaningful risks

Use deterministic fixtures and independent expected results. Run the same core behavior on the WASM target. Do not auto-update snapshots merely to erase a failure.

| Area | Minimum meaningful cases |
| --- | --- |
| Geometry | Every piece has four distinct cells in each orientation; four rotations return to the original pose in open space without kicks. |
| Collision/rotation | Both walls, floor, hidden rows, locked obstacles, successful kicks in priority order, and a fully blocked rotation that changes nothing. |
| Compaction | Zero through four rows from legal locks; adjacent and separated full rows; survivor order; empty rows at the top; conservation of occupied cells. |
| Scoring | Every base score, every level, pre-clear multiplier across a threshold, zero clear, and repeated settlement/animation events causing no duplicate award. |
| Progression | Totals `0,9,10,19,20,189,190,199`, multirow threshold crossing, and both counter caps. |
| Locking/top-out | 490 versus 500 grounded milliseconds; reset counts 14/15/16; failed moves; airborne timer retention; zero-distance hard drop; post-clear rescue; spawn collision and unchanged queue/RNG on failure. |
| RNG | Seed `0`, seed `1` golden vector, high-bit seeds/outputs, all ticket boundaries, `limit-1` acceptance, `limit` rejection, mocked rejection followed by acceptance, and invalid weights. |
| Determinism | Same seed/rules and ordered tick/input trace gives identical board, pose, queue, PRNG state, counters, and timers. Getters/rendering do not change any of them. |
| Browser timing | Equivalent accepted simulation time split across different frame schedules; pause/hidden tab; resume without catch-up; input cleanup; OS repeat ignored. |
| WASM boundary | Correct unsigned seed bits, invalid action/index rejection, exact counter display, expected exports/imports, and no traps for valid inputs. |

Retain a short deterministic replay fixture that completes at least one row and crosses a level threshold. Compare its expected final state in the MoonBit test runner and the browser-loaded release artifact. A fixture can preload a legal board through a dedicated test build, but the final release also needs an ordinary-input replay or manual scenario; test-only state injection cannot be the sole browser acceptance evidence.

Do not expose unrestricted board mutation/debug setters in the shipped release ABI. If a test harness has additional exports, label and build it separately.

## 8. Browser WASM interface and publication output

### 8.1 Build the linear-memory WASM target

Use explicit `--target wasm` for the initial release. Keep the domain core backend-neutral. A WASM GC variant is optional after the primary build works and its browser requirements are recorded.

Current package guidance prefers `pkgtype(kind: "foreign_library")` for the exporting package and `#export_name("symbol")` on public, nongeneric wrapper functions. Verify support locally. The wrappers belong in the package that emits the final artifact; exports on dependency packages do not automatically become exports of that artifact.

Define and document a small scalar ABI, such as:

| Export family | Contract |
| --- | --- |
| `game_reset(seed)` | Normalize the 32-bit seed and completely initialize a running game. |
| `game_input(action, pressed)` | Validate codes; queue ordinary gameplay edges and handle mode/cleanup controls even while ticks are suspended. Ignore browser key repeat. |
| `game_step()` | Advance exactly one 10 ms simulation tick, respecting mode. |
| Board/active/ghost/preview getters | Return documented cell IDs and coordinates without exposing the MoonBit heap representation. |
| Score/line/level/status/seed getters | Return exact scalar values; document signed versus unsigned interpretation. |

Document concrete export names, numeric IDs, dimensions, and invalid-input behavior in `docs/abi.md`. The host calls `game_reset` before gameplay or state reads; earlier calls must return documented safe defaults/error codes rather than trap. A getter with an invalid coordinate returns a documented error/sentinel, not an unchecked array access. Prefer explicit status codes for rejected host inputs. Do not assume MoonBit arrays or structs can be directly interpreted as JavaScript objects.

Use bounded `Int32` counters at this interface. Interpret unsigned seed bits correctly in JavaScript, including values above `2^31-1`. If the numeric design changes to `Int64`/`UInt64`, update the ABI for JavaScript `BigInt` and recheck every conversion.

Keep the WASM package free of accidental process, filesystem, clock, and printing imports. Inspect `WebAssembly.Module.imports()` and `.exports()` on the built module. Supply only the imports actually required. Use an explicit game reset; honor the compiled module's initialization behavior and do not guess that `_start` must be called on a foreign library.

### 8.2 Static output and loader

Produce these files as one release unit:

- `dist/index.html`
- `dist/app.js`
- `dist/styles.css`
- `dist/game.wasm`

Use relative asset URLs so deployment under a path prefix works. Display loading and actionable failure states. Check HTTP status before instantiation. A byte-fetch plus `WebAssembly.instantiate` loader is acceptable; if using streaming instantiation, serve `.wasm` as `application/wasm` and implement a deliberate fallback for MIME mismatch.

Use Canvas for the board plus ordinary DOM text for score, lines, level, pause/game-over state, seed, and controls. Keep the board and controls legible on a small viewport. Use visible focus indicators and piece outlines/patterns so colors are not the only cue. Reduced-motion support applies to optional effects. Touch controls, sound, and local high scores are follow-up enhancements.

Create `scripts/build_web.mbtx` when the installed toolchain supports it. It must:

1. Run the explicit release WASM build and propagate failure.
2. Identify the final web package's actual artifact. Prefer the build command's structured artifact output when supported; otherwise discover the current build output deterministically.
3. Check that the selected artifact is the intended WASM module, not a test module or stale output.
4. Stage exactly that module and the web assets into `dist/`.
5. Record a release manifest/digest linking the shipped files to the source revision and validation run.

Do not hardcode an output path copied from a different compiler version or choose the first file matching `*.wasm`. Current toolchain conventions have changed over time.

### 8.3 Local server on port 8000

From the project root after staging:

```bash
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist
```

Open `http://localhost:8000/`. If the platform uses the Windows Python launcher, document the equivalent `py -m http.server 8000 --bind 127.0.0.1 --directory dist` command. Validate the actual served release directory through HTTP.

For public publication, the deployable unit is the contents of `dist/` on a static host. Document that host's asset paths and WASM MIME configuration when selected. `moon publish` publishes a Mooncakes module; it does not publish the browser site. Do not report a public URL unless that site was actually deployed and checked.

## 9. Implementation sequence and gates

Work in small vertical increments. Parallelize independent rendering, test-fixture, and rule-proof work only after their shared interfaces are specified.

1. **Capability probe:** read skills, inspect versions, prove one tiny contract, and instantiate one minimal WASM export in the browser. Resolve toolchain/FFI problems before expanding the game.
2. **Arithmetic kernel:** specify and discharge P01–P04, including exact threshold examples and machine bounds.
3. **Board settlement:** implement geometry and legal placement, discharge P05–P07, and test row-removal fixtures and top-out order.
4. **Random stream:** implement Xorshift32, rejection mapping, and weighted selection; discharge P08 and pass independent known-answer fixtures.
5. **Deterministic game:** connect the core, preview, inputs, ghost, lock timing, pause, reset, and trace fixtures.
6. **Browser integration:** export the ABI, render the state, use real inputs, and run the release artifact through the port-8000 server.
7. **Release evidence:** run all final gates against the same source revision, stage `dist/`, and complete documentation.

Baseline final commands, adapting flags only where local help requires it:

```bash
moon fmt
moon check --target wasm
moon prove
moon test --target wasm
moon test --target wasm --release
moon build --target wasm --release
moonx scripts/build_web.mbtx
```

The script invocation is required once that script has been implemented and validated; it is not a preexisting tool. Use a small direct-command equivalent if the installed toolchain lacks script support, and document that choice. Add warning-denial flags where supported after resolving warnings; do not suppress warnings globally. A second backend is useful for deterministic core comparisons when available, but it does not replace tests of the shipped WASM.

For browser acceptance, record actual browser versions and observations. Check the primary browser and a second engine where available. If an engine cannot be tested, state that specifically rather than claiming coverage. The essential release-artifact checks are successful loading, ordinary keyboard play, a line clear, a level threshold, pause/resume, restart, and absence of asset failures or WASM traps.

## 10. Required handoff and truthful status

Deliver the source, proof files, tests, web assets, and staging workflow. Include:

- `README.md`: prerequisites that are actually missing, exact build/serve commands, controls, seed usage, and static publication steps.
- `docs/rules.md`: the implemented version of this ruleset, including rotations, scoring, counter caps, timing, top-out, and weighted sampling.
- `docs/abi.md`: the real WASM boundary and its validation behavior.
- `docs/verification.md`: P01–P08 mapped to functions/results, tool versions, assumptions, machine bounds, test/browser evidence, and artifact provenance.
- The generated `dist/` release site and the deterministic replay fixture used to validate it.

The final response must say what is playable, what was formally proved, what was tested, and what remains trusted or blocked. Report commands as passed only if they ran successfully. Distinguish local port-8000 availability, a publication-ready static bundle, and an actually deployed public site.

## 11. Primary references and version discipline

Reference review date: 2026-12-06. The installed compiler and matched documentation determine accepted syntax; upstream `main`/nightly pages can move.

- [MoonBit website](https://www.moonbitlang.com/)
- [MoonBit agent and proof skills](https://github.com/moonbitlang/moonbit-agent-guide)
- [MoonBit formal verification: contracts, proof scope, and trust limitations](https://docs.moonbitlang.com/en/latest/language/verification.html)
- [MoonBit v0.10.9 release: bundled Why3 and explicit toolchain changes](https://www.moonbitlang.com/updates/2026/08/19/index)
- [Moon command reference](https://moonbitlang.github.io/moon/commands.html)
- [MoonBit package configuration and exports](https://docs.moonbitlang.com/en/latest/toolchain/moon/package.html)
- [MoonBit FFI and WASM interface](https://docs.moonbitlang.com/en/latest/language/ffi.html)
- [Marsaglia, Xorshift RNGs](https://www.jstatsoft.org/article/view/v008i14)
- [Brent, Using Magma to find good xorshift random number generators](https://maths-people.anu.edu.au/brent/pd/Magma06t4.pdf)
- [MDN: WebAssembly streaming instantiation](https://developer.mozilla.org/en-US/docs/WebAssembly/Reference/JavaScript_interface/instantiateStreaming_static)
- [Python HTTP server command](https://docs.python.org/3/library/http.server.html)

The weight table, scoring choices, rotation policy, level curve, and `2^32-1` rejection-mapping derivation are project design decisions. The sources establish the language/toolchain and generator context; they are not evidence that this game's future implementation has already passed verification.
