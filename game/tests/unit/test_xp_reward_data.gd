extends GutTest
## XP of the sources that are not kills (spec 017, R-017-07): data with the
## values of BALANCE §6.2. The expected values mirror BALANCE.md §6.2; update both together.

const XP_REWARDS_PATH := "res://resources/progression/xp_rewards.tres"
const EXPECTED_CRAFT_PIECE := 5
const EXPECTED_REPAIR_PIECE := 3
const EXPECTED_LOOT_STACK := 1


func test_r_017_07_values_match_balance() -> void:
	var rewards: XpRewardData = load(XP_REWARDS_PATH) as XpRewardData
	assert_not_null(rewards, "xp_rewards.tres exists and is an XpRewardData")
	if rewards == null:
		return
	assert_eq(rewards.craft_piece, EXPECTED_CRAFT_PIECE, "crafting a piece (BALANCE §6.2)")
	assert_eq(rewards.repair_piece, EXPECTED_REPAIR_PIECE, "repairing a piece (BALANCE §6.2)")
	assert_eq(rewards.loot_stack, EXPECTED_LOOT_STACK, "each looted stack (BALANCE §6.2)")
