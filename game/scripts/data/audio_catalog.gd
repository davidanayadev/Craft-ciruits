class_name AudioCatalog
extends Resource
## Every sound and music track, indexed by id (spec 023, R-023-02), apart from
## DataCatalog: audio is presentation and never travels to a server (plan D2).
## Listed by hand, like DataCatalog, because exported builds remap resource files.

@export var sounds: Array[SoundData] = []
@export var tracks: Array[MusicTrackData] = []
@export var config: AudioConfigData

var _sounds_by_id: Dictionary[StringName, SoundData] = {}
var _tracks_by_id: Dictionary[StringName, MusicTrackData] = {}
var _index_built: bool = false


## Builds the id indexes; returns one message per empty slot, missing id,
## repeated id or missing stream, and for a missing config. The first resource
## with an id keeps it.
func build_index() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	_index("sounds", sounds, _sounds_by_id, problems)
	_index("tracks", tracks, _tracks_by_id, problems)
	if config == null:
		problems.append("the audio config is missing")
	_index_built = true
	return problems


func has_sound(id: StringName) -> bool:
	_ensure_index()
	return _sounds_by_id.has(id)


## Unknown id → null; AudioManager reports it with its context.
func get_sound(id: StringName) -> SoundData:
	_ensure_index()
	return _sounds_by_id.get(id, null)


func has_track(id: StringName) -> bool:
	_ensure_index()
	return _tracks_by_id.has(id)


## Unknown id → null; AudioManager reports it with its context.
func get_track(id: StringName) -> MusicTrackData:
	_ensure_index()
	return _tracks_by_id.get(id, null)


func _ensure_index() -> void:
	if not _index_built:
		build_index()


static func _index(kind: String, resources: Array, by_id: Dictionary, problems: PackedStringArray) -> void:
	by_id.clear()
	for i: int in resources.size():
		var resource: Resource = resources[i]
		if resource == null:
			problems.append("%s[%d] is empty" % [kind, i])
			continue
		var id: StringName = resource.get(&"id")
		if id.is_empty():
			problems.append("%s[%d] (%s) has no id" % [kind, i, resource.resource_path])
			continue
		if by_id.has(id):
			problems.append("%s[%d] repeats the id '%s'" % [kind, i, id])
			continue
		if resource.get(&"stream") == null:
			problems.append("%s '%s' has no stream" % [kind, id])
		by_id[id] = resource
