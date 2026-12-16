extends Node

signal load_floor_finished
signal load_floor_started
signal load_floor_ready

var curr_tilemap_bounds: Array[Vector2]
signal tilemap_bounds_changed( bounds: Array[Vector2] )

func change_tilemap_bounds(bounds: Array[Vector2]) -> void:
	curr_tilemap_bounds = bounds
	tilemap_bounds_changed.emit(bounds)
	pass 

func transition_floor(floor: String) -> void:
	# The player lives inside the floor scene: take it out first, or the scene change frees it.
	GlobalPlayerManager.reclaim_player()
	GlobalPlayerManager.player_spawned = false
	get_tree().change_scene_to_file(floor)
	pass
