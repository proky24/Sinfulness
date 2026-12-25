extends Node

signal load_floor_finished
signal load_floor_started
signal new_floor_ready(target_name: String, offset: Vector2)

var curr_tilemap_bounds: Array[Vector2]
signal tilemap_bounds_changed( bounds: Array[Vector2] )

@onready var fade: Control = $Fade

func change_tilemap_bounds(bounds: Array[Vector2]) -> void:
	curr_tilemap_bounds = bounds
	tilemap_bounds_changed.emit(bounds)
	pass 

func transition_floor(floor: String, target_area: String, player_offset: Vector2, dir: String) -> void:
	
	fade.visible = true
	
	load_floor_started.emit()
	
	var fade_pos: Vector2 = get_fade_pos(dir)
	await fade_screen(fade_pos, Vector2.ZERO)
	
	# The player lives inside the floor scene: take it out first, or the scene change frees it.
	GlobalPlayerManager.reclaim_player()
	GlobalPlayerManager.player_spawned = false
	
	get_tree().change_scene_to_file(floor)
	await get_tree().scene_changed
	new_floor_ready.emit(target_area, player_offset)
	
	await fade_screen(Vector2.ZERO, -fade_pos)
	load_floor_finished.emit()
	pass

func fade_screen(from: Vector2, to: Vector2) -> Signal:
	fade.position = from
	
	var tween: Tween = create_tween()
	tween.tween_property(fade, "position", to, 0.5)
	
	return tween.finished
	

func get_fade_pos(dir: String) -> Vector2:
	var pos: Vector2 = Vector2(640 * 3, 360 * 3)
	
	match dir:
		"left":
			pos *= Vector2(-1, 0)
		"right":
			pos *= Vector2(1, 0)
		"up":
			pos *= Vector2(0, -1)
		"down":
			pos *= Vector2(0, 1)
	
	return pos
