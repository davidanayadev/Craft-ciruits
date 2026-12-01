class_name GraphicsPresetData
extends Resource
## One graphics quality of the options (spec 020, R-020-39, BALANCE §11).

## The directional light of the loaded zone casts shadows.
@export var shadows_enabled: bool = false
## Size of the directional shadow atlas; 0 = not applied (no shadows).
@export var shadow_atlas_size: int = 0
@export var msaa_3d: Viewport.MSAA = Viewport.MSAA_DISABLED
## 3D render scale of the viewport, bilinear.
@export var scaling_3d_scale: float = 1.0
