extends Node2D
## Abyssal shadow afterimages: while the player moves, leaves fading dark copies of the current
## sprite frame. Spawn rate and alpha rise with GlobalCorruptionManager.display_ratio from
## start_ratio. Sits before Sprite2D in the tree, so the copies draw behind the player.

@export var start_ratio: float = 0.75
@export var color: Color = Color(0.1, 0.1, 0.25)
@export var lifetime: float = 0.4
@export_group("At start_ratio, then at 100 %")
@export var slowest_interval: float = 0.15
@export var fastest_interval: float = 0.05
@export var min_alpha: float = 0.25
@export var max_alpha: float = 0.6

## Enough copies for lifetime / fastest_interval.
const POOL_SIZE: int = 8

@onready var player: CharacterBody2D = get_parent()
@onready var sprite: Sprite2D = $"../Sprite2D"

var _images: Array[Sprite2D] = []
var _ages: PackedFloat32Array
var _start_alphas: PackedFloat32Array
var _positions: PackedVector2Array
var _next: int = 0
var _cooldown: float = 0.0

func _ready() -> void:
	for i in POOL_SIZE:
		var image := Sprite2D.new()
		image.visible = false
		add_child(image)
		_images.append(image)
	_ages.resize(POOL_SIZE)
	_start_alphas.resize(POOL_SIZE)
	_positions.resize(POOL_SIZE)

# Physics tick, not _process: with physics interpolation on, the copies must move in step with the
# player (their parent), or each one jitters by up to a tick of movement.
func _physics_process(delta: float) -> void:
	_cooldown -= delta
	var strength: float = get_strength(GlobalCorruptionManager.display_ratio)
	# Real velocity: walking into a wall is not moving.
	if strength > 0.0 and player.get_real_velocity().length_squared() > 1.0 and _cooldown <= 0.0:
		_cooldown = lerpf(slowest_interval, fastest_interval, strength)
		_spawn(lerpf(min_alpha, max_alpha, strength))

	for i in POOL_SIZE:
		var image: Sprite2D = _images[i]
		if not image.visible:
			continue
		_ages[i] += delta
		image.visible = _ages[i] < lifetime
		# Copies stay where they were left while the player (their parent) moves on.
		image.global_position = _positions[i]
		image.modulate.a = _start_alphas[i] * (1.0 - _ages[i] / lifetime)

## 0 up to start_ratio, 1 at full corruption.
func get_strength(value: float) -> float:
	return clampf(remap(value, start_ratio, 1.0, 0.0, 1.0), 0.0, 1.0)

func _spawn(alpha: float) -> void:
	var image: Sprite2D = _images[_next]
	_ages[_next] = 0.0
	_start_alphas[_next] = alpha
	_positions[_next] = sprite.global_position
	_next = (_next + 1) % POOL_SIZE

	image.texture = sprite.texture
	image.hframes = sprite.hframes
	image.vframes = sprite.vframes
	image.frame = sprite.frame
	image.offset = sprite.offset
	image.scale = sprite.scale  # keeps the left/right flip
	image.modulate = Color(color, alpha)
	# Show first: Godot skips the interpolation reset on hidden nodes, and a reused copy would then
	# flash at the spot where it last faded out.
	image.visible = true
	image.global_position = sprite.global_position
	image.reset_physics_interpolation()
