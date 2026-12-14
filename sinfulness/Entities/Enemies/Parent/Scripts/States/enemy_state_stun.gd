class_name EnemyStateStun extends EnemyState

@export var anim_name: String = "stun"
@export var knockback_speed: float = 50.0
@export var decelerate_speed: float = 10.0
@export var player_camera_shake: float = 2.5

@export_category("AI")
@export var next_state: EnemyState

@export_category("SFX")
@export var hit_sfx: Array[AudioStream]

var _direction: Vector2
var animation_finished: bool = false
var global_player_camera_shake: float

var damage_suffered: float = 0.0
var above_enemy: Vector2 = Vector2(0, -36)
var crit: bool = false

@onready var audio_player: AudioStreamPlayer2D = $"../../AudioStreamPlayer2D"

func _ready() -> void:
	global_player_camera_shake = player_camera_shake
	pass

func enter() -> void:
	GlobalEffectsManager.damage_text(damage_suffered, enemy.global_position + above_enemy, crit)

	audio_player.pitch_scale = randf_range(0.7, 1.1)
	audio_player.stream = hit_sfx.pick_random()
	audio_player.play()

	GlobalPlayerManager.player.camera.trigger_shake(player_camera_shake)

	animation_finished = false

	_direction = -enemy.global_position.direction_to(enemy.player.global_position)

	enemy.set_direction(-_direction)
	enemy.velocity = _direction * knockback_speed

	enemy.update_animation(anim_name)
	enemy.animation_player.animation_finished.connect(_on_animation_finished)
	pass

func exit() -> void:
	enemy.stats.reset_stance()
	enemy.animation_player.animation_finished.disconnect(_on_animation_finished)
	pass

func init() -> void:
	enemy.stats.stance_depleted.connect(_on_stance_depleted)
	pass

func process(_delta: float) -> EnemyState:
	if animation_finished == true:
		return next_state
	enemy.velocity -= enemy.velocity * decelerate_speed * _delta
	return null

func physics_process(_delta: float) -> EnemyState:
	return null

func _on_stance_depleted() -> void:
	if enemy.stats.is_dead():
		return
	damage_suffered = 1000000.0 # DamageText shows "Stunned" for this value
	crit = false
	state_machine.change_state(self)
	pass

func _on_animation_finished(_a: String) -> void:
	animation_finished = true
	pass
