class_name EnemyStateHit extends EnemyState

@export var anim_name: String = "hit"
@export var knockback_speed: float = 50.0
@export var decelerate_speed: float = 10.0
@export var hit_amount_to_change_state: int = 0
var hits_registered: int = 0

@export_category("AI")
@export var next_state: EnemyState

@export_category("SFX")
@export var hit_sfx: Array[AudioStream]

var _direction: Vector2
var animation_finished: bool = false

var damage_suffered: float = 0.0
var above_enemy: Vector2 = Vector2(0, -36)
var crit: bool = false

@onready var audio_player: AudioStreamPlayer2D = $"../../AudioStreamPlayer2D"

func enter() -> void:
	GlobalEffectsManager.damage_text(damage_suffered, enemy.global_position + above_enemy, crit)

	audio_player.pitch_scale = randf_range(0.7, 1.1)
	audio_player.stream = hit_sfx.pick_random()
	audio_player.play()

	GlobalPlayerManager.player.camera.trigger_shake(enemy.stun.player_camera_shake)

	animation_finished = false
	enemy.invulnerable = true

	_direction = -enemy.global_position.direction_to(enemy.player.global_position)

	enemy.set_direction(-_direction)
	enemy.velocity = _direction * knockback_speed

	enemy.update_animation(anim_name)
	enemy.animation_player.animation_finished.connect(_on_animation_finished)
	pass

func exit() -> void:
	enemy.invulnerable = false
	enemy.animation_player.animation_finished.disconnect(_on_animation_finished)
	pass

func init() -> void:
	enemy.enemy_damaged.connect(_on_enemy_damaged)
	pass

func process(_delta: float) -> EnemyState:
	if animation_finished == true:
		return next_state
	enemy.velocity -= enemy.velocity * decelerate_speed * _delta
	return null

func physics_process(_delta: float) -> EnemyState:
	return null

func _on_enemy_damaged(_hit: HitData) -> void:
	# The hit that broke the stance already put the enemy into Stun; don't cut it short.
	hits_registered += 1
	if state_machine.curr_state is EnemyStateStun:
		return
	damage_suffered = _hit.amount
	crit = _hit.is_crit
	if hits_registered >= hit_amount_to_change_state:
		state_machine.change_state(self)
		hits_registered = 0
	pass

func _on_animation_finished(_a: String) -> void:
	animation_finished = true
	pass
