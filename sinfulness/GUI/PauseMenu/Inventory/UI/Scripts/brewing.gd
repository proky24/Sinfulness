class_name Brewing extends Control

signal slot_chosen(item: ItemData)

enum brewing_state{EMPTY, BOTTLE_IN, BREWING, HALFWAY}
var state = brewing_state.EMPTY

@onready var bottle_icon: TextureRect = %BottleIcon
@onready var ingredient_slot: TextureRect = %IngredientIcon
@onready var brew_progress: TextureProgressBar = %BrewProgress
@onready var potions_page: PotionsPage = $"../../../../PotionsPage"

var halfway_potion: Texture = preload("res://Assets/Potions/items/halfway_potion.png")

var used_items: Array[ItemData] = []
var brew_time: float = 1.5

var item: ItemData = null

var desired_potion: PotionData = null
var second_mushroom: MaterialData = null

var tween_to_kill: Tween = null

func _init() -> void:
	slot_chosen.connect(_on_slot_chosen)
	pass

func try_add(_material: MaterialData) -> bool:
	match state:
		brewing_state.EMPTY:
			if _material.id == &"empty_bottle":
				state = brewing_state.BOTTLE_IN
				bottle_icon.texture = _material.texture
				_on_slot_chosen(_material)
				return true
		brewing_state.BOTTLE_IN:
			if _material.id != &"empty_bottle":
				state = brewing_state.BREWING
				ingredient_slot.texture = _material.texture
				_on_slot_chosen(_material)
				return true
			return false
		brewing_state.HALFWAY:
			if _material.id == second_mushroom.id:
				ingredient_slot.texture = _material.texture
				_on_slot_chosen(_material)
				return true
		brewing_state.BREWING:
			return false
	#potions_page.label.text = "try adding bottle first"
	return false

func brew() -> void:
	if state == brewing_state.BREWING or state == brewing_state.HALFWAY:
		var tween: Tween = create_tween()
		tween_to_kill = tween

		tween.tween_property(brew_progress, "value", 100, brew_time)

		if brew_progress.value_changed.is_connected(_on_brew_progress) == false:
			brew_progress.value_changed.connect(_on_brew_progress)

func find_crafted_potion(mushroom: MaterialData) -> PotionData:
	for p in potions_page.craftable_potions:
		for j in p.recipe:
			if j == mushroom:
				desired_potion = p
				var recipe = p.recipe.duplicate()
				recipe.erase(mushroom)
				second_mushroom = recipe[0]
	return desired_potion

func _on_brew_progress(_value: float) -> void:
	if _value == brew_progress.max_value and state != brewing_state.HALFWAY:
		state = brewing_state.HALFWAY
		reset_slots(halfway_potion)

	elif _value == brew_progress.max_value and state == brewing_state.HALFWAY:
		reset_slots(desired_potion.texture)

		await get_tree().create_timer(0.75).timeout

		reset_slots()
		for i in used_items:
			GlobalInventory.remove_item(i)
		GlobalInventory.add_item(desired_potion)
		used_items = []
		second_mushroom = null
		GlobalPlayerManager.player_stats.add_orbs(desired_potion.reward_orbs)
		desired_potion = null


		state = brewing_state.EMPTY
	pass

func reset_slots(_bottle_icon_texture: Texture = null) -> void:
	bottle_icon.texture = _bottle_icon_texture 
	ingredient_slot.texture = null
	brew_progress.value = 0.0
	tween_to_kill.kill()
	pass

func _on_slot_chosen(_item: ItemData) -> void:
	item = _item
	used_items.append(item)

	if item.id != &"empty_bottle" and desired_potion == null:
		find_crafted_potion(item)

	brew()
	pass

	
