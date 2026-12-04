# Peer review

Reviewer: Pritul

## Review 1 - Gameplay and interaction design

Project: Lantern Drift

Review type: Mock interaction and gameplay review

The idea of using the lantern as both health and a weapon is interesting because it makes the player think before attacking. The relationship between the lantern's brightness and the number of enemies it attracts also creates a meaningful challenge.

One issue I would point out is that the original pulse message does not clearly explain whether the player needs to wait for the cooldown or collect more light. These are two different situations that require different actions.

I would recommend separating these messages and displaying the pulse cost so that the player can make a better decision before attacking.

The revised implementation addresses this issue by introducing separate messages for pulse readiness, cooldown and insufficient light. I would verify these three situations during a gameplay session before approving the change.

review recommendation: Approve after runtime verification.

## Review 2 - Code quality and architecture

Project: Lantern Drift

Review type: Mock technical code review

The project has a clear structure that separates gameplay rules from visual effects and user interface components. I particularly like that the upgrade system uses resource files because new upgrades can be added without creating separate scripts for every upgrade.

I would recommend adding a defensive upgrade to give players another option when spending their embers. Most of the existing upgrades focus on improving the player's offensive ability, visibility or movement.

The Steady Flame upgrade addresses this by reducing light lost during enemy contact. The additional regression test checks the purchase cost, maximum level and whether purchasing an upgrade changes the original shared resource.

I also noticed that the CI smoke test uses a shell pipeline. Adding pipefail is a useful improvement because it ensures that failures from the game process are not ignored.

review recommendation: The changes are reasonable and should be approved once automated tests and manual gameplay checks succeed

## What changed

| Point | Change | Where |
|---|---|---|
| Pulse message unclear | Three states: "Pulse ready (costs N light)" / "Pulse cooling down" / "Too dim to pulse (needs N light)". A low light refusal also shows in the center of the screen | `scripts/systems/pulse_status.gd`, `scripts/ui/hud.gd`, `scripts/world/main.gd` |
| No defensive upgrade | Steady Flame: -3 contact drain per level, max 3 (18 to 9), cost 4 | `resources/upgrades/steady_flame.tres`, `scripts/autoload/run_settings.gd` |
| Regression test | Cost, max level, final value and shared `baseline.tres` unchanged | `tests/test_upgrade_shop.gd`, `tests/test_pulse_status.gd` |
| CI pipeline | `set -o pipefail` in the smoke step | `.github/workflows/ci.yml` |

## Verification

- Unit tests: 43 passed, 0 failed
