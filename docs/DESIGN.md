# Design notes

## Pillars

1. **One resource, many meanings.** Light is health, weapon, vision and a beacon at once. Every decision is a trade between them.
2. **Readable danger.** The player should always be able to see why they lost light.
3. **Short, legible runs.** A run should take 3–6 minutes, so the player learns between runs, not only within them.

- **R1 (reinforcing):** light → radius → burn kills → embers → light. Left alone, this loop ran away (see the balance log, round 2).
- **B1 (balancing):** light → bigger aggro radius → more shades → more contact drain.
- **B2 (balancing, added after evidence):** embers restore `ember_value × lerp(1.0, 0.35, light_ratio)`. Dim players catch up; bright players can't snowball.

## Decisions and alternatives

| Decision | Alternatives considered | Why this one |
|---|---|---|
| A pulse can't spend your last light (`LightReserve.can_spend`) | Allow suicide pulses; separate pulse energy bar | Dying to your own button feels unfair and unreadable. A second bar breaks pillar 1. |
| Radius is **linear** in light | Square-root curve (keeps radius larger for longer) | The bar and the circle must read as the same quantity. Linear makes the drain visible. |
| Pulse radius is measured **before** paying | After paying (slightly smaller) | The pulse should cover the circle the player was looking at when they pressed. |
| Embers glow **unshaded** | Lit like everything else | They're a lure into the dark. You have to see them to make the risk decision. |
| Shades' eyes glow unshaded, bodies are lit | Fully visible or fully hidden shades | Telegraphs position (fair) without revealing the full threat (tension). |
| Two spawn directors behind one `SpawnDirector` interface | One hard-coded spawner | Let pacing be compared in play and in simulation without touching the game loop. |
| All juice in one `Feedback` node | Shake/sound calls spread across actors | Makes the feedback on/off A/B a single switch and keeps actors free of presentation code. |
| Lantern edge drawn as a thin ring | Rely on light falloff only | Screenshot review showed the burn radius was invisible at the falloff edge (see the debug log). |
| Harbor auto-collects remaining embers at dawn | Embers lost at wave end | Ending a wave should feel like relief, not a final scramble. |

## Tuning

All numbers live in `resources/tuning/*.tres` (`LightTuning`). The current values and how they were reached are in [evidence/balance_iterations.md](evidence/balance_iterations.md).
