class_name WorldSummary
extends RefCounted
## One World of the save store as the menu shows it (spec 020, R-020-11).
## Never a part of a player: the menu reads headers only (spec question 15).

var world_id: String = ""
## The N of "World N" (spec question 15); 1 when the header has none.
var number: int = 1
var saved_at_unix: int = 0
## False for a World of a newer schema (R-020-18).
var playable: bool = true
