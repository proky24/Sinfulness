extends Sprite2D
## Player sprite: drives the corruption eyes in its material (corruption_eyes.gdshader). Off up to
## start_ratio (Tainted), full at end_ratio; follows GlobalCorruptionManager.display_ratio.

@export var start_ratio: float = 0.25
@export var end_ratio: float = 1.0

func _process(_delta: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"intensity", get_intensity(GlobalCorruptionManager.display_ratio))

func get_intensity(value: float) -> float:
	return clampf(remap(value, start_ratio, end_ratio, 0.0, 1.0), 0.0, 1.0)
