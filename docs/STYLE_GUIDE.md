# Code style

Follows the official GDScript style guide, plus:

- Static types everywhere. The project warns on untyped declarations and unsafe access (`project.godot` → `[debug]`).
- Game rules go in pure classes (`RefCounted`/`Resource`) with no scene-tree access, so they can be tested and simulated.
- Gameplay numbers live in `LightTuning`, not as literals in actors.
- Actors emit on `Events`; they never call the HUD, audio or telemetry directly.
- Juice (shake, hit-stop, particles, sound) goes in `Feedback`. Information the player needs to decide doesn't, so it still shows with feedback off.
- Runs use a copy of the tuning resource. Never modify a loaded `.tres`.
- Private members start with `_`. Signals are named in past tense.
