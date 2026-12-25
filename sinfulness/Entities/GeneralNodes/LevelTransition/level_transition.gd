@tool
class_name LevelTransition extends Node2D

@onready var area_2d: Area2D = $Area2D

enum SIDE {TOP, BOTTOM}
@export var location: SIDE = SIDE.TOP: 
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
	GlobalLevelManager.new_floor_ready.connect(_on_new_floor_ready)
	GlobalLevelManager.load_floor_finished.connect(_on_load_floor_finished)
 
func apply_area_settings() -> void:
	if not area_2d:
		return
	area_2d.scale.y = size
	pass

func get_offset(player: Node2D) -> Vector2:
	var offset: Vector2 = Vector2.ZERO
	
	if location == SIDE.TOP:
		offset.y = 32
	else: 
		offset.y = -32
	return offset

func get_transition_dir() -> String:
	match location:
		SIDE.TOP:
			return "up"
		SIDE.BOTTOM:
			return "down"
	return ""

func _on_body_entered(_n: Node2D) -> void:
	GlobalLevelManager.transition_floor.call_deferred(target_floor, target_area_name, get_offset(_n), get_transition_dir())
	area_2d.set_deferred("monitoring", false)
	pass

func _on_new_floor_ready(target_name: String, offset: Vector2) -> void:
	if target_name == name:
		var player: Node = get_tree().get_first_node_in_group("Player")
		player.global_position = global_position + offset
	pass

func _on_load_floor_finished() -> void:
	area_2d.monitoring = false
	
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	area_2d.monitoring = true
	pass
