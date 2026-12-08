# moonbit-tetris-v1

The board is 10×24, with rows 0–3 hidden and rows 4–23 visible. Piece order is I, O, T, S, Z, J, L. Spawn origin is (3,3); geometry lives in `engine/geometry.mbt`. Locked cell IDs are piece index plus one; zero is empty. The active piece and ghost are separate from locked cells.

Rotation is a custom system: J/L/S/T/Z rotate in a 3×3 box and I in a 4×4 box. Clockwise maps `(x,y)` to `(size-1-y,x)`; counterclockwise is its inverse. O rotation is a no-op. Both directions try kicks `(0,0),(-1,0),(1,0),(-2,0),(2,0),(0,-1),(0,-2)` in that order. All four cells must be in bounds and unoccupied. The ghost and hard drop use the same maximal legal downward displacement.

Settlement validates four distinct empty cells, counters, and absence of full rows. The opaque board representation and its construction helpers preserve dimensions and cell values. It inserts once, removes all full logical rows simultaneously, preserves survivor order, prepends empty rows, and awards points once. Then any remaining hidden cell causes game over. Otherwise spawn collision is checked before consuming the preview queue. A failure consumes no queued piece or RNG draw. A successful spawn consumes one of five previews and draws one replacement. Clearing a hidden full row can rescue a board before top-out.

Only row clears score. Base points for 0,1,2,3,4 rows are 0,100,300,500,800, multiplied by the level **before** the clear. There are no drop bonuses. Score caps at 2,000,000,000 and total lines at 1,000,000,000. Saturation checks `old > cap-delta` before adding.

`level(lines) = 1 + min(lines div 10,19)`. Thresholds are 10,20,…,190; maximum level is 20. `gravity(level) = max(80,1000-50*(level-1))` milliseconds. For example nine lines plus one awards 100 points and starts the next piece at level two with 950 ms gravity. At level twenty gravity stays at 80 ms.

Simulation ticks are exactly 10 ms. Gameplay edges are processed in order, followed by horizontal repeat, shared fall timing, then grounded expiry. Left/right act immediately, repeat after 150 ms, then every 50 ms. The latest held direction wins; releasing it restarts a fresh cycle for the remaining direction. OS repeat events are ignored by the host.

One fall timer serves gravity and soft drop. Down changes its interval to 30 ms while preserving accumulated time, with no edge-triggered drop. Each tick adds 10 ms. Reaching the interval attempts one cell and resets the timer, including if blocked. Spawning resets it.

A grounded piece locks at 500 ms. The landing tick counts 10 ms. Successful lateral motion or nontrivial rotation that begins grounded resets the timer while the per-piece budget is below fifteen. The reset tick then counts 10 ms if still grounded. Failed actions and O rotations do not reset it. At fifteen resets the timer and count are preserved. Airborne time freezes the timer. Hard drop locks immediately even at zero distance, ends piece processing for that tick, discards later one-shot actions, and still drains key-state releases.

Pause/resume and focus cleanup happen immediately, independently of simulation. Paused/game-over states cannot advance board, counters, timers, queue, or RNG. Pausing clears held and pending input. Resume is explicit. The host discards paused/hidden time and resets its accumulator on resume. Each frame accepts at most 250 ms, intentionally dropping excess wall time after stalls.

Reset normalizes seed zero to `0x6D2B79F5`, then draws one active piece and five previews. Xorshift32 uses unsigned 32-bit XOR/shifts 13,17,5. Weights `[1,1,2,1,1,1,1]` assign tickets I:0, O:1, T:2–3, S:4, Z:5, J:6, L:7. Draws are independent with replacement. From a nonzero raw output use `u = UInt64(raw)-1` and `limit = 4294967295-(4294967295 mod W)`; reject `u >= limit`, otherwise map `u mod W` to the first greater cumulative weight. Default limit is 4294967288. General weights require seven positive integers summing to at most 65535 and remain fixed throughout a game. Only reset obtains a seed from browser crypto; all piece draws execute in MoonBit.

The engine has running, paused, and game-over modes. Reset creates a running game. The browser initially shows it paused behind a start screen. Hold, sound, touch controls, and alternate rulesets are not implemented.
