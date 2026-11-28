extends GutTest
## R-018-21: the sonar's cost, cooldown, range and fade live in a data resource
## with the values of BALANCE.md §11 "HUD"; update both together.

const SONAR_PATH := "res://resources/config/sonar.tres"


func test_r_018_21_values_from_balance() -> void:
	var config: SonarConfigData = load(SONAR_PATH) as SonarConfigData
	assert_not_null(config, "sonar.tres exists and is a SonarConfigData")
	if config == null:
		return
	assert_eq(config.range_m, 20.0, "sonar range (BALANCE §11)")
	assert_eq(config.pulse_cost, 1.0, "pulse cost (BALANCE §11)")
	assert_eq(config.cooldown_s, 8.0, "sonar cooldown (BALANCE §11)")
	assert_eq(config.mark_fade_s, 3.0, "mark fade (BALANCE §11)")
