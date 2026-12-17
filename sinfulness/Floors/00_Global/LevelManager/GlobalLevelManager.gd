extends Node

signal load_floor_finished
signal load_floor_started
signal new_floor_ready(target_name: String, offset: Vector2)

var curr_tilemap_bounds: Array[Vector2]
signal tilemap_bounds_changed( bounds: Array[Vector2] )

func change_tilemap_bounds(bounds: Array[Vector2]) -> void:
	curr_tilemap_bounds = bounds
	tilemap_bounds_changed.emit(bounds)
	pass 

func transition_floor(floor: String, target_area: String, player_offset: Vector2) -> void:
	# The player lives inside the floor scene: take it out first, or the scene change frees it.
	GlobalPlayerManager.reclaim_player()
	GlobalPlayerManager.player_spawned = false
	
	load_floor_started.emit()
	
	get_tree().change_scene_to_file(floor)
	await get_tree().scene_changed
	new_floor_ready.emit(target_area, player_offset)
	
	load_floor_finished.emit()
	pass
