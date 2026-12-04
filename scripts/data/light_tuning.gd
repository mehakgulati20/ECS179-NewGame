## Every number that shapes the light economy lives here, in one Resource, so that alternative economies can be swapped from the title screen, the command line or the balance simulator without touching gameplay code.
class_name LightTuning
extends Resource

@export var display_name := "Baseline"

@export_group("Light reserve")
@export var max_light := 100.0
@export var start_light := 100.0
## Light lost per second just by existing in the dark.
@export var passive_drain := 1.5
## Light restored for free when the player reaches the harbor between waves.
@export var harbor_restore := 35.0

@export_group("Lantern")
@export var min_radius := 70.0
@export var max_radius := 260.0
## Damage per second dealt to shades standing inside the lantern radius.
@export var burn_dps := 0.9

@export_group("Pulse")
@export var pulse_cost := 12.0
@export var pulse_cooldown := 0.55
## Pulse radius = current lantern radius * this factor.
@export var pulse_radius_factor := 1.6
@export var pulse_damage := 2.0
@export var pulse_stun := 1.2

@export_group("Contact")
@export var contact_drain := 18.0
@export var invulnerable_time := 0.9

@export_group("Embers")
## Light restored by each ember.
@export var ember_value := 6.0
@export var embers_per_kill := 1
## Balancing loop: an ember restores ember_value * this factor when the lantern is full and the full ember_value when it is empty (linear in between).
@export_range(0.0, 1.0) var ember_full_light_factor := 0.35

@export_group("Movement")
@export var move_speed := 260.0
@export var acceleration := 1600.0
@export var friction := 1200.0

@export_group("Shades")
@export var shade_speed := 95.0
@export var shade_hp := 3.0
## Shades notice the player within (lantern radius * aggro_factor).
@export var aggro_factor := 1.5
@export var wave_speed_growth := 0.07
@export var wave_hp_growth := 0.5


## Maps the current light to the lantern radius.
func radius_for(light: float) -> float:
	var ratio := clampf(light / max_light, 0.0, 1.0) if max_light > 0.0 else 0.0
	return lerpf(min_radius, max_radius, ratio)


func ember_restore_for(light_ratio: float) -> float:
	return ember_value * lerpf(1.0, ember_full_light_factor, clampf(light_ratio, 0.0, 1.0))


func shade_speed_for_wave(wave: int) -> float:
	return shade_speed * (1.0 + wave_speed_growth * float(maxi(wave - 1, 0)))


func shade_hp_for_wave(wave: int) -> float:
	return shade_hp + wave_hp_growth * float(maxi(wave - 1, 0))
