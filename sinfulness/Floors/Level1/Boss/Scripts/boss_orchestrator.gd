class_name BossOrchestrator extends Node

signal boss_battle_started
signal boss_battle_ended
signal boss_reward_collected

@export var boss: Enemy
@export var trigger_area: Area2D
@export var reward: Node2D

@export_group("Boss Music")
@export var boss_track: AudioStream
@export var post_boss_track: AudioStream

@export_group("Boss Tiles")
@export var tiles: Array[TileMapLayer]

func _ready() -> void:
	if boss:
		boss.process_mode = Node.PROCESS_MODE_DISABLED
	
	for t in tiles:
		t.enabled = true
	
	if trigger_area:
		trigger_area.body_entered.connect(_on_body_entered)
	
	if reward:
		reward.process_mode = Node.PROCESS_MODE_DISABLED
		reward.visible = false
	pass

func start_boss_battle() -> void:
	boss_battle_started.emit()
	
	if boss:
		boss.process_mode = Node.PROCESS_MODE_INHERIT
		boss.tree_exiting.connect(end_boss_battle)
	
	for t in tiles:
		t.enabled = true
	
	AudioManager.change_music(boss_track)
	pass

func end_boss_battle() -> void:
	boss_battle_ended.emit()
	
	await deliver_reward()
	
	for t in tiles:
		t.enabled = false
	
	AudioManager.change_music(post_boss_track)
	pass

func deliver_reward() -> bool:
	if not reward:
		return false
	
	if reward:
		reward.process_mode = Node.PROCESS_MODE_INHERIT
		reward.visible = true
	
	await reward.tree_exiting
	
	boss_reward_collected.emit()
	return true

func _on_body_entered(b: Node2D) -> void:
	if b is Player:
		start_boss_battle()
		trigger_area.body_entered.disconnect(_on_body_entered)
	pass
