extends GutTest
## SonarRules (spec 018): what a pulse reaches and where a world position lands
## on the sonar. Pure: positions, camera yaw and range come by parameter.
## Covers R-018-15 and R-018-18 (the conversion).

const RANGE_M := 20.0
const ORIGIN := Vector3(5.0, 0.0, -3.0)


func test_r_018_15_in_range_counts_only_horizontal_distance() -> void:
	assert_true(SonarRules.is_in_range(ORIGIN + Vector3(10.0, 0.0, 0.0), ORIGIN, RANGE_M), "half range")
	assert_true(
		SonarRules.is_in_range(ORIGIN + Vector3(0.0, 50.0, 5.0), ORIGIN, RANGE_M),
		"height does not count"
	)
	assert_false(SonarRules.is_in_range(ORIGIN + Vector3(15.0, 0.0, 15.0), ORIGIN, RANGE_M), "beyond the range")


func test_r_018_15_range_edge_is_included() -> void:
	assert_true(SonarRules.is_in_range(ORIGIN + Vector3(0.0, 0.0, RANGE_M), ORIGIN, RANGE_M), "on the edge")
	assert_false(
		SonarRules.is_in_range(ORIGIN + Vector3(0.0, 0.0, RANGE_M + 0.01), ORIGIN, RANGE_M),
		"just past the edge"
	)


func test_r_018_15_player_is_the_centre() -> void:
	assert_eq(SonarRules.to_sonar_point(ORIGIN, ORIGIN, 0.7, RANGE_M), Vector2.ZERO, "the origin is the centre")


func test_r_018_15_no_rotation_maps_axes() -> void:
	var up: Vector2 = SonarRules.to_sonar_point(ORIGIN + Vector3(0.0, 0.0, -10.0), ORIGIN, 0.0, RANGE_M)
	assert_almost_eq(up, Vector2(0.0, -0.5), Vector2(0.0001, 0.0001), "-Z is the top of the screen")
	var right: Vector2 = SonarRules.to_sonar_point(ORIGIN + Vector3(20.0, 0.0, 0.0), ORIGIN, 0.0, RANGE_M)
	assert_almost_eq(right, Vector2(1.0, 0.0), Vector2(0.0001, 0.0001), "+X at the range is the right edge")


func test_r_018_15_camera_yaw_rotates_the_sonar() -> void:
	# With the isometric yaw of 45°, "forward" on the screen is world -X-Z.
	var yaw: float = deg_to_rad(45.0)
	var forward: Vector3 = Vector3(-1.0, 0.0, -1.0).normalized() * 10.0
	var point: Vector2 = SonarRules.to_sonar_point(ORIGIN + forward, ORIGIN, yaw, RANGE_M)
	assert_almost_eq(point, Vector2(0.0, -0.5), Vector2(0.0001, 0.0001), "what is ahead on screen is up")


func test_r_018_15_round_trip_with_locomotion() -> void:
	# The top of the sonar is the top of the screen with any camera yaw: a stick
	# pushed in a screen direction moves the robot toward the same sonar point.
	var screen_dirs: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(-0.6, 0.8)]
	for yaw_deg: float in [0.0, 45.0, 130.0, -90.0]:
		var yaw: float = deg_to_rad(yaw_deg)
		for screen_dir: Vector2 in screen_dirs:
			var world_dir: Vector3 = LocomotionSystem.world_direction(screen_dir, yaw)
			var point: Vector2 = SonarRules.to_sonar_point(ORIGIN + world_dir * RANGE_M, ORIGIN, yaw, RANGE_M)
			assert_almost_eq(
				point, screen_dir.normalized(), Vector2(0.0001, 0.0001),
				"yaw %s, screen direction %s" % [yaw_deg, screen_dir]
			)


func test_r_018_18_invalid_range_gives_centre() -> void:
	var point: Vector2 = SonarRules.to_sonar_point(ORIGIN + Vector3.ONE, ORIGIN, 0.0, 0.0)
	assert_push_error("range")
	assert_eq(point, Vector2.ZERO, "no range: the centre")


func test_r_018_18_contact_keeps_category_and_position() -> void:
	var contact: SonarContact = SonarContact.new(SonarContact.Category.LOOT, Vector3(1.0, 2.0, 3.0))
	assert_eq(contact.category, SonarContact.Category.LOOT, "category")
	assert_eq(contact.world_position, Vector3(1.0, 2.0, 3.0), "position at the pulse")
