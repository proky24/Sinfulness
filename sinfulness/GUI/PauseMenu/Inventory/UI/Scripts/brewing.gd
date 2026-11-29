class_name Brewing extends Control

signal slot_chosen(item: ItemData)
signal crafting_potion(potion: PotionData, already_have: MaterialData)

enum brewing_state{EMPTY, BREWING, HALFWAY}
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

var tween_to_kill: Tween = null

func _init() -> void:
	slot_chosen.connect(_on_slot_chosen)
	pass

func is_brewing_possible() -> void:
	if used_items.size() >= 2:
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
	crafting_potion.emit(desired_potion, mushroom)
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
		potions_page.second_mushroom = null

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

	if item.id != &"empty_bottle":
		find_crafted_potion(item)

	is_brewing_possible()
	pass

	