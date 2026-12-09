class_name AbilitiesDisplay extends HBoxContainer

const COOLDOWN_SHADER: Shader = preload("res://GUI/PlayerHUD/ability_cooldown.gdshader")

const q_purr: Texture = preload("res://Assets/UI pack/Individual files/1x/AbilityIcons/Cleanse_icon.png")
const e_purr: Texture = preload("res://Assets/UI pack/Individual files/1x/AbilityIcons/Sunrise_icon.png")
const x_purr: Texture = preload("res://Assets/UI pack/Individual files/1x/AbilityIcons/GodsSoldier_icon.png")

const q_corr: Texture = preload("res://Assets/UI pack/Individual files/1x/AbilityIcons/RageOverFlow_icon.png")
const e_corr: Texture = preload("res://Assets/UI pack/Individual files/1x/AbilityIcons/MeetTheEnd_icon.png")
const x_corr: Texture = preload("res://Assets/UI pack/Individual files/1x/AbilityIcons/TasteYourOwnHate_icon.png")

@onready var q: TextureRect = $Q
@onready var e: TextureRect = $E
@onready var x: TextureRect = $X

const purr_sprites: Array = [q_purr, e_purr, x_purr]
const corr_sprites: Array = [q_corr, e_corr, x_corr]
var texture_rects: Array[TextureRect] = []

func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	texture_rects = [q, e, x]
	pass

func switch_sprites(stance: int) -> void:
	if stance == 0:
			var i = 0
			for s in purr_sprites:
				texture_rects[i].texture = PlayerHud.hud_texture(s)
				i += 1
	else:
		var i = 0
		for s in corr_sprites:
			texture_rects[i].texture = PlayerHud.hud_texture(s)
			i += 1
	pass

## Shows what is left of [param ability]'s cooldown on its slot; a ready ability gets the plain icon.
func cooldown_animation(ability: Ability) -> void:
	var ability_to_animate: TextureRect = get_node(ability.slot)
	var time_left: float = ability.timer.time_left
	if time_left <= 0.0:
		ability_to_animate.material = null
		return

	var cooldown_material := ShaderMaterial.new()
	cooldown_material.shader = COOLDOWN_SHADER
	cooldown_material.set_shader_parameter("remaining", time_left / ability.cooldown)

	ability_to_animate.material = cooldown_material
	create_tween().tween_property(cooldown_material, "shader_parameter/remaining", 0.0, time_left)
	pass
