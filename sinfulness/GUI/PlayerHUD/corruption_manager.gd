class_name GLobalCorruptionManager extends Node

var ratio: float = 0.0

func _ready() -> void:
    GlobalPlayerManager.player_stats.corruption_changed.connect(_on_corruption_changed)

func _on_corruption_changed(corruption: float, max_corruption: float) -> void:
    
    pass
