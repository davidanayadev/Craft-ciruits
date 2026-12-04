extends GutTest
## MusicCrossfade (spec 023, R-023-07): which track plays and the gains of the
## fade. Deltas are powers of two so the float sums are exact.


const A: StringName = &"track_a"
const B: StringName = &"track_b"
const C: StringName = &"track_c"


func _fade() -> MusicCrossfade:
	return MusicCrossfade.new(2.0)


func test_r_023_07_starts_in_silence() -> void:
	var fade: MusicCrossfade = _fade()
	assert_eq(fade.get_track(), &"", "no track")
	assert_eq(fade.get_outgoing_track(), &"", "no outgoing track")
	assert_eq(fade.get_incoming_gain(), 0.0, "incoming gain")
	assert_eq(fade.get_outgoing_gain(), 0.0, "outgoing gain")
	assert_true(fade.is_outgoing_done(), "nothing to fade out")


func test_r_023_07_silence_request_silence_is_none() -> void:
	assert_eq(_fade().request(&""), MusicCrossfade.Change.NONE, "already silent")


func test_r_023_07_fade_in_from_silence() -> void:
	var fade: MusicCrossfade = _fade()
	assert_eq(fade.request(A), MusicCrossfade.Change.FADE_IN, "change kind")
	assert_eq(fade.get_track(), A, "incoming track")
	assert_eq(fade.get_incoming_gain(), 0.0, "starts at zero")
	assert_true(fade.is_outgoing_done(), "nothing outgoing")


func test_r_023_07_fade_in_is_linear() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(1.0)
	assert_almost_eq(fade.get_incoming_gain(), 0.5, 0.0001, "half the fade")
	fade.advance(1.0)
	assert_almost_eq(fade.get_incoming_gain(), 1.0, 0.0001, "full fade")


func test_r_023_07_gain_is_clamped() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(10.0)
	assert_eq(fade.get_incoming_gain(), 1.0, "never above one")


func test_r_023_07_same_track_is_none() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(1.0)
	assert_eq(fade.request(A), MusicCrossfade.Change.NONE, "same track")
	assert_almost_eq(fade.get_incoming_gain(), 0.5, 0.0001, "nothing restarted")
	assert_eq(fade.get_track(), A, "track unchanged")


func test_r_023_07_crossfade_to_other_track() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(2.0)
	assert_eq(fade.request(B), MusicCrossfade.Change.CROSSFADE, "change kind")
	assert_eq(fade.get_track(), B, "incoming track")
	assert_eq(fade.get_incoming_gain(), 0.0, "incoming starts at zero")
	assert_eq(fade.get_outgoing_track(), A, "outgoing track")
	assert_eq(fade.get_outgoing_gain(), 1.0, "outgoing starts at its current gain")
	assert_false(fade.is_outgoing_done(), "still fading out")


func test_r_023_07_crossfade_progress_and_end() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(2.0)
	fade.request(B)
	fade.advance(1.0)
	assert_almost_eq(fade.get_outgoing_gain(), 0.5, 0.0001, "outgoing half")
	assert_almost_eq(fade.get_incoming_gain(), 0.5, 0.0001, "incoming half")
	fade.advance(1.0)
	assert_eq(fade.get_outgoing_gain(), 0.0, "outgoing gone")
	assert_eq(fade.get_incoming_gain(), 1.0, "incoming full")
	assert_true(fade.is_outgoing_done(), "done")


func test_r_023_07_fade_out_to_silence() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(2.0)
	assert_eq(fade.request(&""), MusicCrossfade.Change.FADE_OUT, "change kind")
	assert_eq(fade.get_track(), &"", "silent track")
	assert_eq(fade.get_outgoing_track(), A, "previous track fades")
	assert_eq(fade.get_outgoing_gain(), 1.0, "from its current gain")
	assert_eq(fade.get_incoming_gain(), 0.0, "no incoming")
	fade.advance(2.0)
	assert_true(fade.is_outgoing_done(), "faded out")
	assert_eq(fade.get_outgoing_gain(), 0.0, "gain zero")


func test_r_023_07_fade_out_from_partial_gain() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(1.0)
	fade.request(&"")
	assert_almost_eq(fade.get_outgoing_gain(), 0.5, 0.0001, "starts from the current gain")
	fade.advance(1.0)
	assert_eq(fade.get_outgoing_gain(), 0.0, "reaches zero")


func test_r_023_07_request_during_fade_drops_oldest() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(2.0)
	fade.request(B)
	fade.advance(1.0)
	assert_eq(fade.request(C), MusicCrossfade.Change.CROSSFADE, "change kind")
	assert_eq(fade.get_track(), C, "newest incoming")
	assert_eq(fade.get_incoming_gain(), 0.0, "newest from zero")
	assert_eq(fade.get_outgoing_track(), B, "B becomes outgoing")
	assert_almost_eq(fade.get_outgoing_gain(), 0.5, 0.0001, "from B's current gain")
	fade.advance(1.0)
	assert_almost_eq(fade.get_outgoing_gain(), 0.0, 0.0001, "B fades, A is not kept")
	assert_true(fade.is_outgoing_done(), "only one outgoing track")


func test_r_023_07_zero_fade_is_instant() -> void:
	var fade: MusicCrossfade = MusicCrossfade.new(0.0)
	fade.request(A)
	assert_eq(fade.get_incoming_gain(), 1.0, "instant in")
	fade.request(B)
	assert_eq(fade.get_incoming_gain(), 1.0, "instant crossfade in")
	assert_eq(fade.get_outgoing_gain(), 0.0, "instant crossfade out")
	assert_true(fade.is_outgoing_done(), "nothing left to fade")


func test_r_023_07_negative_fade_is_instant() -> void:
	var fade: MusicCrossfade = MusicCrossfade.new(-1.0)
	fade.request(A)
	assert_eq(fade.get_incoming_gain(), 1.0, "instant in")
	fade.request(&"")
	assert_eq(fade.get_outgoing_gain(), 0.0, "instant out")
	assert_true(fade.is_outgoing_done(), "done")


func test_r_023_07_fade_in_after_silence_keeps_fading_out() -> void:
	var fade: MusicCrossfade = _fade()
	fade.request(A)
	fade.advance(2.0)
	fade.request(&"")
	fade.advance(1.0)
	assert_eq(fade.request(B), MusicCrossfade.Change.FADE_IN, "from silence")
	assert_eq(fade.get_outgoing_track(), A, "A goes on fading")
	assert_almost_eq(fade.get_outgoing_gain(), 0.5, 0.0001, "from where it was")
	fade.advance(1.0)
	assert_true(fade.is_outgoing_done(), "A faded out")
	assert_almost_eq(fade.get_incoming_gain(), 0.5, 0.0001, "B half way")
