@tool
class_name LevelTransition extends Node2D

@onready var area_2d: Area2D = $Area2D

enum SIDE {LEFT, RIGHT, TOP, BOTTOM}
@export var location: SIDE = SIDE.LEFT: 
	set(value):
		location = value
		apply_area_settings()

@export_range(1, 12, 1, "or_greater") var size: int = 1 : 
	set(value):
		size = value
		apply_area_settings()

@export_file("*.tscn") var target_floor: String = ""
@export var target_area_name: String = "LevelTransition"

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	area_2d.body_entered.connect(_on_body_entered)
 
func apply_area_settings() -> void:
	if not area_2d:
		return
	area_2d.scale.y = size
	pass


func _on_body_entered(_n: Node2D) -> void:
	GlobalLevelManager.transition_floor.call_deferred(target_floor)
	pass
