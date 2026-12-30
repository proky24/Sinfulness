class_name BossOrchestrator extends Node

signal boss_battle_started
signal boss_battle_ended
signal reward_collected

@export var boss: Enemy
@export var trigger_area: Area2D
@export var reward: Node

@export_group("Boss Music")
@export var boss_track: AudioStream
@export var post_boss_track: AudioStream

func _ready() -> void:
	pass
