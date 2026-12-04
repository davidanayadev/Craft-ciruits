class_name AudioConfigData
extends Resource
## The audio numbers of BALANCE §11 ("Audio"), spec 023.

## One-shot voices that can sound at once (R-023-06).
@export var sfx_voices: int = 0
## Seconds of a music fade in, out or crossfade (R-023-07).
@export var music_fade_s: float = 0.0
## Seconds between footsteps (R-023-22).
@export var step_interval_walk_s: float = 0.0
@export var step_interval_run_s: float = 0.0
## A zombie groans every random interval in this range (R-023-28).
@export var groan_interval_min_s: float = 0.0
@export var groan_interval_max_s: float = 0.0
## Positional sounds are silent beyond this distance from the listener (R-023-29).
@export var positional_max_distance_m: float = 0.0
