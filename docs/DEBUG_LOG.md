# Debug log

### 1. Harbor menu stayed open after "Set sail" (found by the smoke test)
- **Symptom:** `tests/smoke/smoke_test.gd` reported `FAIL harbor closes`, though wave 2 had started.
- **Diagnosis:** the test emitted `set_sail_requested` directly. The menu's own handler `_on_set_sail()` (which hides the menu) is only connected to the button, so the test skipped it. The game was correct, but the test wasn't exercising what a player does.
- **Fix:** added `_press_button()` to the smoke test, which finds the real button by its label and emits `pressed`, as a click does. It also asserts that the button is enabled.
- **Verified:** smoke test passes and the purchase path now goes through the real button too.

### 2. `grab_focus` error: "Condition !is_inside_tree() is true"
- **Symptom:** an engine error printed during the smoke test right after buying an upgrade.
- **Diagnosis:** `HarborMenu.refresh()` rebuilds its buttons and defers `grab_focus()` on the previously focused one. Two refreshes in the same frame meant the deferred call ran on a button that the second refresh had already removed.
- **Fix:** `_focus_later(button)` checks `is_instance_valid` and `is_inside_tree()` before focusing. `MenuPanel._focus_first_button` got the same guard.
- **Verified:** the error no longer appears in smoke test output.

### 3. "17 ObjectDB instances were leaked at exit"
- **Symptom:** a leak warning at the end of every headless run.
- **Diagnosis:** `--verbose` listed the leaked instances: 13 `AudioStreamPlaybackWAV` and 4 `AudioStreamWAV`, all from `Sfx`. Stopping players in `_exit_tree` only reduced it to 16. Headless Godot uses the **Dummy** audio driver, which never mixes, so stopped playbacks were never released.
- **Fix:** `Sfx` skips playback when `AudioServer.get_driver_name() == "Dummy"` (nothing is audible there) and still stops and clears players on exit.
- **Verified:** the smoke test exits with no leak warning.

### 4. Untyped ternary rejected by the parser
- **Symptom:** `balance_sim.gd` failed to load: "variable type is being inferred from a Variant value".
- **Diagnosis:** `var d := A.new() if x else B.new()` has two different types, so inference gives `Variant`. The project's stricter warning settings treat that as an error.
- **Fix:** typed it explicitly as the shared interface: `var d: SpawnDirector = ...`.

### 5. The burn radius was invisible (found by screenshot review)
- **Symptom:** in `docs/media/` captures, the lantern was dim and its edge faded into the dark. That edge is the burn radius, the single most important distance for the player to judge.
- **Fix:** raised lantern energy (`1.3–2.2` by light ratio), brightened the water, made the player unshaded and drew a thin ring at the true radius (it turns red at ≤25% light). Because the ring is *information*, it stays on when feedback is off.

### 6. Economy unsurvivable, then runaway (found by the balance simulator)
See [evidence/balance_iterations.md](evidence/balance_iterations.md). Diagnosed with per-wave light budgets (income vs. drain) and fixed by adding a balancing loop rather than only changing numbers.

### 7. Telemetry runs overwrote each other
- **Symptom:** two quick headless runs produced one telemetry file.
- **Diagnosis:** filenames used a seconds-resolution timestamp, so two runs starting in the same second collided. In a playtest session, a fast "Sail again" could lose a run.
- **Fix:** `Telemetry` appends `_2`, `_3`, … if the file already exists.
- **Verified:** two back-to-back runs now produce two files.
