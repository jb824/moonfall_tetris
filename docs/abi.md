# Browser ABI

The release uses linear-memory WebAssembly, with scalar `i32` arguments and results. The host loads `game.wasm` with no process, filesystem, clock, or printing imports and calls `game_reset` before reading game state. No heap layout is part of the interface.

Before reset, mode is 3, seed/RNG/score/lines are 0, level is 1, gravity is 1000, and cell/piece/pose/preview getters return -1. Input and step return -1. After reset, `game_step` returns 0, including while paused or game over; use `game_mode` to read the mode.

| Export | Meaning |
| --- | --- |
| `game_reset(seed)` | Normalize the unsigned 32-bit seed, initialize a running game, return 0. Interpret its argument as raw 32-bit bits. |
| `game_input(action, pressed)` | Submit a key edge (`pressed` is 0 or 1). Returns 0 on accepted arguments; -1 on invalid arguments or before reset. Gameplay edges wait for a running tick. Controls act immediately. |
| `game_step()` | Advance one 10 ms tick if running. |
| `game_cell(x,y)` | Locked cell ID, 0 empty or 1–7 corresponding to I/O/T/S/Z/J/L. Coordinates x=0–9, y=0–23; visible rows start at y=4. Invalid coordinates return -1. |
| `game_active_x(i)`, `game_active_y(i)` | Absolute coordinates of active cell i=0–3. Invalid index returns -1. |
| `game_ghost_y(i)` | Landing y coordinate of cell i=0–3; x equals `game_active_x(i)`. Observational. |
| `game_piece()` | Active piece ID 0–6 in I/O/T/S/Z/J/L order. |
| `game_next(i)` | Preview piece ID 0–6 for index 0–4. Invalid index returns -1. |
| `game_score()`, `game_lines()` | Exact bounded nonnegative counters: score cap 2,000,000,000; lines cap 1,000,000,000. |
| `game_level()`, `game_gravity()` | Level 1–20 and automatic fall interval in milliseconds. |
| `game_mode()` | 0 running, 1 paused, 2 game over, 3 before reset. |
| `game_seed()`, `game_rng()` | Normalized initial seed and current Xorshift32 state, as unsigned bits. In JavaScript use `value >>> 0`. |

Actions: 0 left, 1 right, 2 down, 3 clockwise, 4 counterclockwise, 5 hard drop, 6 pause toggle, 7 cleanup and auto-pause, 8 explicit resume. Controls react only to a press edge. Pause/cleanup clear held inputs. Reset clears all state. Getters never advance the RNG or simulation.

The ordinary-input queue holds at most 256 pending edges; a further submission returns -1. Ordinary edges submitted while paused or game over are ignored with status 0. Controls remain available while paused; game over requires reset.

The browser accumulates accepted elapsed time in 10 ms units. A frame accepts at most 250 ms; excess time from a long stall is deliberately discarded. It discards the accumulator and previous timestamp on pause, hidden-document transitions, loss of game focus, reset, and resume. OS repeat events are ignored. Arrow/space defaults are prevented only while the board owns keyboard focus; seed entry and buttons keep their ordinary keyboard behavior.

The preview drawing templates are presentation data. All active and ghost coordinates, board contents, selected pieces, counters, levels, collision decisions, rotations, and timing come from MoonBit.
