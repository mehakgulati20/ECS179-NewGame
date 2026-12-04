# Lantern Drift

Top-down survival game in Godot 4.7.2. Your lantern's light is your health, your weapon and your vision. Shades are drawn to it, a pulse costs light and getting touched drains it. Kill shades for embers, survive until dawn and buy upgrades at the harbor between waves.

![Gameplay](docs/media/gameplay.png)

## Controls
- WASD / arrow keys / left stick: move
- Space / left click / A: pulse (costs light)
- Esc: pause
- F3: debug overlay (F5 +50 light, F6 end wave in debug builds)

## Running
Open in Godot 4.7.2 and press Play. The title screen can switch the economy (`baseline` / `no_drain`), the spawn director (`scripted` / `adaptive`) and feedback (`on` / `off`). The same options work from the command line:

```bash
godot --path . -- --tuning=no_drain --director=adaptive --feedback=off --seed=42
```

## Tests and tools
```bash
godot --headless --path . --import                                         # first run only
godot --headless --path . --script res://tests/run_tests.gd                # unit tests
godot --headless --path . --fixed-fps 60 res://tests/smoke/smoke_test.tscn # smoke test
godot --headless --path . --script res://tools/balance_sim.gd -- --runs=300 --dodge=0.5
python3 tools/analyze_telemetry.py "$HOME/Library/Application Support/Godot/app_userdata/Lantern Drift/telemetry"
```

CI runs the tests on every push and PR.

## Code layout
- `scripts/data`, `scripts/systems`: rules (LightTuning, LightReserve, UpgradeShop, spawn directors)
- `scripts/actors`: Player, Shade (+ ShadeBrain state logic), Ember
- `scripts/world`: run manager, feedback/juice, camera
- `scripts/ui`: HUD, harbor, menus, debug overlay
- `scripts/autoload`: event bus, run settings, telemetry, sound
- `resources`: tuning variants and upgrades as `.tres`

Notes: [design](docs/DESIGN.md) · [balance iterations](docs/evidence/balance_iterations.md) · [debug log](docs/DEBUG_LOG.md) · [style](docs/STYLE_GUIDE.md)

## AI usage

I used Claude to help me when I got stuck, understand where I went wrong and assist with debugging and testing. I also used it to improve the clarity and wording of my project documentation.
