class_name Enemy extends CharacterBody2D

signal dir_changed(new_dir: Vector2)
signal enemy_damaged(hit: HitData)
signal enemy_destroyed(hit: HitData)

## Template. Each enemy works on its own copy, so enemies sharing a .tres do not share health.
@export var stats: EnemyStats
## At Abyssal corruption this enemy runs from the player and never attacks.
@export var flees_when_abyssal: bool = false

var direction: Vector2 = Vector2.ZERO
var cardinal_dir: Vector2 = Vector2.DOWN
var player: Player
var invulnerable: bool = false

const dir4 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]

@onready var stun: EnemyStateStun = $"EnemyStateMachine/Stun"
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var effects_player: AnimationPlayer = $EffectsPlayer
@onready var sprite: Sprite2D = $Sprite2D
@onready var hurt_box: HurtBox = $HurtBox
@onready var hit_box: HitBox = $HitBox
@onready var enemy_state_machine: Node = $EnemyStateMachine

func _ready() -> void:
	if stats == null:
		push_warning("Enemy %s has no stats, using EnemyStats defaults" % name)
		stats = EnemyStats.new()
	stats = stats.duplicate(true) as EnemyStats
	stats.setup()
	hurt_box.source_stats = stats
	enemy_state_machine.initialize(self)
	player = GlobalPlayerManager.player

	hit_box.Damaged.connect(_take_damage)

	dir_changed.connect(update_hurtbox_dir)
	update_hurtbox_dir(cardinal_dir)
	pass

func _process(_delta: float) -> void:
	pass

func _physics_process(_delta: float) -> void:
	move_and_slide()
	pass

func set_direction(_new_dir: Vector2) -> bool:
	direction = _new_dir
	if direction == Vector2.ZERO:
		return false

	var new_dir: Vector2
	if abs(direction.x) >= abs(direction.y):
		new_dir = Vector2(sign(direction.x), 0)
	else:
		new_dir = Vector2(0, sign(direction.y))

	if new_dir == cardinal_dir:
		return false

	cardinal_dir = new_dir
	dir_changed.emit(cardinal_dir)

	if cardinal_dir == Vector2.LEFT:
		sprite.scale.x = -1
	elif cardinal_dir == Vector2.RIGHT:
		sprite.scale.x = 1
	return true

## Reads the tier on every call, so enemies spawned after the tier changed behave the same.
func is_fleeing() -> bool:
	return flees_when_abyssal and GlobalCorruptionManager.tier == GlobalCorruptionManager.Tier.ABYSSAL

func update_animation(state : String) -> void:
	animation_player.play(state)
	pass

## Hits during the hit reaction or after death are ignored and leave hit.applied false (no mana).
func _take_damage(hit: HitData) -> void:
	if invulnerable == true or stats.is_dead():
		return

	stats.take_damage(hit)
	if stats.is_dead():
		GlobalPlayerManager.player_stats.add_orbs(stats.orb_reward)
		enemy_destroyed.emit(hit)
	else:
		enemy_damaged.emit(hit)
	pass

func execute(hit: HitData) -> void:
	stats.kill()
	GlobalPlayerManager.player_stats.add_orbs(stats.orb_reward)
	enemy_destroyed.emit(hit)
	pass

func update_hurtbox_dir( new_dir: Vector2 ) -> void:
	hurt_box.rotation = new_dir.angle()
	pass
