class_name SonarConfigData
extends Resource
## Numbers of the robot's sonar (BALANCE.md §11 "HUD", spec 018). The robot's
## SonarComponent owns the instance; the HUD reads range and fade from it.

## Horizontal distance a pulse reaches (R-018-15, R-018-18).
@export var range_m: float = 0.0
## Battery points a pulse costs, charged when it leaves (R-018-16).
@export var pulse_cost: float = 0.0
## Seconds between pulses (R-018-16, R-018-17).
@export var cooldown_s: float = 0.0
## Seconds the marks of a pulse take to fade out (R-018-18).
@export var mark_fade_s: float = 0.0
