class_name StateStun extends State

@onready var idle: StateIdle = $"../Idle"
@onready var camera: PlayerCamera = $"../../Camera2D"
@onready var audio: AudioStreamPlayer2D = $"../../Audio/AudioStreamPlayer2D"

@export var knockback_speed: float = 50
@export var decelerate_speed: float = 10.0

@export_group("SFX")
@export var hit_sfx: Array[AudioStream]

var _direction: Vector2 
var animation_finished: bool = false
var stun_duration: float = 0.3
var player_camera_shake: float = 0.0

var damage_suffered: float = 0.0
var above_player: Vector2 = Vector2(0, -36)

var attacker: Enemy

func init() -> void:
	GlobalPlayerManager.player_stats.stance_depleted.connect(_on_stance_depleted)
	player.animation_player.animation_finished.connect(_on_animation_finished)
	pass

func enter() -> void:
	GlobalEffectsManager.damage_text(damage_suffered, player.global_position + above_player)

	player_camera_shake = attacker.stun.global_player_camera_shake

	animation_finished = false

	_direction = player.global_position.direction_to(attacker.global_position)
	player.cardinal_dir = _direction
	player.set_dir()

	camera.trigger_shake(player_camera_shake)

	audio.pitch_scale = randf_range(0.7, 1.1)

	var rnd = randi_range(0, hit_sfx.size() - 1)
	audio.stream = hit_sfx[rnd]
	audio.play()
	player.update_animation("stun")
	pass

func _on_animation_finished(_anim_name: StringName) -> void:
	animation_finished = true
	pass

func exit() -> void:
	GlobalPlayerManager.player_stats.reset_stance()
	pass

func process(_delta: float) -> State:
	player.velocity -= player.velocity * decelerate_speed * _delta

	if animation_finished == true:
		return idle
	return null

func _on_stance_depleted() -> void:
	if player.stats.is_dead() or state_machine.curr_state == StateAbility:
		return
	damage_suffered = 1000000.0
	state_machine.change_state(self)
	print("stunned")
	pass
