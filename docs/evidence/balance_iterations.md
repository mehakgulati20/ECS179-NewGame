# Balance iterations

Tool: `tools/balance_sim.gd`. It runs 200–300 seeded runs per condition and calls the real `LightTuning`, `LightReserve`, `ShadeBrain`, director and `UpgradeShop` code. Player skill is abstracted as `dodge_chance` (chance to avoid a contact): 0.3 is a weak player, 0.5 average, 0.7 strong. The run cap is 15 waves.

**Targets:** an average player reaches wave 3–5, skill visibly matters and no runaway runs (the 90th percentile stays well below the cap).

## Round 0: original numbers (all-default `LightTuning`)

| dodge | tuning | director | mean waves | median | kills/wave | ember light/wave |
|---|---|---|---|---|---|---|
| 0.5 | baseline | scripted | 0.03 | 0 | 5.2 | 23.5 |
| 0.5 | baseline | adaptive | 0.00 | 0 | 5.4 | 24.2 |
| 0.7 | baseline | scripted | 0.12 | 0 | – | – |

**Diagnosis:** almost no runs survived wave 1. Light budget per 45 s wave: passive drain 1.5/s ≈ 67, pulses ≈ 7/min × 12 ≈ 64, contact ≈ 1.2 × 18 ≈ 22. That's about 153 out against about 24 coming back from embers.

## Round 1: cut costs, raise income

`passive_drain 0.6, ember_value 8, pulse_cost 10, harbor_restore 40`. Mean waves at dodge 0.5 rose to **2.3** (median 2). The direction was right but income was still thin (≈ 70 light/wave).

## Round 2: raise burn damage → runaway

`ember_value 10, burn_dps 1.4` on top of round 1. Mean waves at dodge 0.5 jumped to **12.9**, median **15** (the cap). With `embers_per_kill 2` added, every run at every skill level hit the cap.

**Diagnosis:** `burn_dps` is a tipping point for a reinforcing loop: light → radius → burn kills → embers → light. Once a run gets ahead it never comes back down. Retuning numbers only moves the tipping point. The loop itself needs a brake.

## Round 3: add a balancing loop (design change, not a number change)

Added `LightTuning.ember_restore_for(light_ratio)`: an ember restores the full `ember_value` when the lantern is empty and 35% of it when full (`ember_full_light_factor`). Covered by `test_embers_restore_more_when_dim`.

Same numbers as round 2: mean **3.5**, median 2, **p90 15**. The runaway was mostly gone, but the distribution became **bimodal**: runs either died early or still snowballed. Late waves weren't ramping fast enough against compounding upgrades.

## Round 4: steeper per-wave growth

| change (on top of round 3, ember 12, burn 1.2) | mean (d=0.5) | p90 | note |
|---|---|---|---|
| hp +1.0/wave, speed +10%/wave | 1.9 | 3 | too hard |
| hp +1.5/wave, speed +10%/wave | 1.4 | 2 | far too hard: HP growth is very sensitive |
| hp +0.7, speed +8% | 2.8 | 4 | close, slightly hard |
| hp +0.6, speed +10% | 3.4 | 15 | runaway returns (adaptive) |
| **hp +0.8, speed +6%, ember 14** | **3.5** | **5** | **chosen** |

## Result: v1 tunings (`docs/evidence/balance_sim_v1.md`, 300 runs each)

| dodge | baseline / scripted | baseline / adaptive | no_drain / scripted | no_drain / adaptive |
|---|---|---|---|---|
| 0.3 | 3.07 (p90 5) | 2.98 | 1.30 | 1.32 |
| 0.5 | 3.45 (p90 5) | 3.27 | 1.54 | 1.56 |
| 0.7 | 4.04 (p90 6) | 3.78 | 2.05 | 2.03 |

**Findings:**

1. The **baseline** economy meets the targets: median wave 3–4, skill adds about one wave from weak to strong and no runaway runs.
2. The **no-drain** alternative is *harder*, not easier. Removing passive drain required a higher pulse cost (14) to keep pulses meaningful, so the bot pulses about 11 times per minute instead of 20 and takes almost twice the hits (≈1.1 vs 0.6 per wave). Passive drain turns out to be the gentler pressure. **Decision: keep the drain economy as default.**
3. The **adaptive** director produces longer calm windows (≈11 s vs ≈9 s) without changing survival much in the model. Its intended benefit (a tension/relief rhythm) isn't something survival numbers capture.

## Limits of this evidence

The simulator has no geometry, no kiting, a fixed pulse policy and a flat ember pickup chance. It's good at finding economy-level problems (round 0's dead economy, round 2's runaway loop). It can't say whether the game is fun or readable.
