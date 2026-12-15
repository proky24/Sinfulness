extends CanvasLayer
## Darkens the screen with corruption: the edges first, then everything. From Abyssal, blue
## cracks also grow in from the screen borders. Instanced by GlobalCorruptionManager and follows
## its display_ratio. The darkening is on the HUD's and menus' layer and draws below them because
## it is child 0 of its parent (CanvasLayers on one layer are ordered by their index in the parent).
## The cracks are on their own layer 2, above the HUD; they hide while the game is paused, so the
## pause menu and campfire (both pause the tree) stay clear. Runs while paused for that.
## Crack look (colour, size, reach) is tuned in the shader parameters of Cracks/ColorRect's material.

## display_ratio where the darkening starts and where it is strongest.
@export var start_ratio: float = 0.5
@export var end_ratio: float = 1.0
## Darkness at end_ratio. 1 = black.
@export_range(0.0, 1.0) var max_darkness: float = 0.95

@export_group("Cracks")
## display_ratio where the cracks appear and where they reach furthest.
@export var cracks_start_ratio: float = 0.75
@export var cracks_end_ratio: float = 1.0

@onready var _material: ShaderMaterial = $ColorRect.material
@onready var _cracks_layer: CanvasLayer = $Cracks
@onready var _cracks_material: ShaderMaterial = $Cracks/ColorRect.material


func _process(_delta: float) -> void:
	var value: float = GlobalCorruptionManager.display_ratio
	_material.set_shader_parameter("intensity", get_intensity(value))
	_cracks_material.set_shader_parameter("cracks", get_cracks(value))
	_cracks_layer.visible = not get_tree().paused


## 0 up to start_ratio, rising to max_darkness at end_ratio.
func get_intensity(value: float) -> float:
	return clampf(remap(value, start_ratio, end_ratio, 0.0, 1.0), 0.0, 1.0) * max_darkness


## 0 up to cracks_start_ratio, rising to 1 at cracks_end_ratio.
func get_cracks(value: float) -> float:
	return clampf(remap(value, cracks_start_ratio, cracks_end_ratio, 0.0, 1.0), 0.0, 1.0)
