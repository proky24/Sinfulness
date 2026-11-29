class_name Brewing extends Control

signal slot_chosen(item: ItemData)

enum brewing_state{EMPTY, BREWING, HOLD, HALFWAY, DONE}
var state = brewing_state.EMPTY

@onready var bottle_icon: TextureRect = %BottleIcon
@onready var ingredient_slot: TextureRect = %IngredientIcon
@onready var brew_progress: TextureProgressBar = %BrewProgress
@onready var potions_page: PotionsPage = $"../../../../PotionsPage"

var halfway_potion: Texture = preload("res://Assets/Potions/items/halfway_potion.png")

var used_items: Array[ItemData] = []
var brew_time: float = 1.5

var item: ItemData = null

func _init() -> void:
	slot_chosen.connect(_on_slot_chosen)
	pass

func is_brewing_possible() -> void:
	if used_items.size() >= 2:
		var tween: Tween = create_tween()
		tween.tween_property(brew_progress, "value", 100, brew_time)

		state = brewing_state.BREWING

		if brew_progress.value_changed.is_connected(_on_brew_progress) == false:
			brew_progress.value_changed.connect(_on_brew_progress)

func find_crafted_potion() -> PotionData:
	var used_mushroom: MaterialData = used_items[1]

	for p in potions_page.craftable_potions:
		var i = 0
		if p.recipe[i] == used_mushroom:
			return p 
		i += 1
	return null

func _on_brew_progress(_value: float) -> void:
	if _value == brew_progress.max_value and state != brewing_state.HALFWAY:
		bottle_icon.texture = halfway_potion
		ingredient_slot.texture = null
		brew_progress.value = 0.0

		state = brewing_state.HALFWAY
	elif _value == brew_progress.max_value and state == brewing_state.HALFWAY:
		var crafted_potion: PotionData = find_crafted_potion()
		print(crafted_potion)
		await get_tree().create_timer(1).timeout

	pass

func _on_slot_chosen(_item: ItemData) -> void:
	item = _item
	used_items.append(item)
	is_brewing_possible()
	pass
