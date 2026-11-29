class_name PotionsPage extends ItemsPage

@onready var bottle_icon: TextureRect = %BottleIcon
@onready var ingredient_slot: TextureRect = %IngredientIcon
@onready var brew_progress: TextureProgressBar = %BrewProgress
@onready var alchemy_area: Control = %AlchemyArea

@export var craftable_potions: Array[PotionData]

func _on_slot_chosen(slot_ui: InventorySlotUI) -> void:
	var item: ItemData = slot_ui.get_item()
	if item.category != item.Category.MATERIAL:
		return
	
	if item.id == &"empty_bottle" and bottle_icon.texture == null:
		alchemy_area.slot_chosen.emit(item)
		bottle_icon.texture = item.texture
	elif bottle_icon.texture != null:
		alchemy_area.slot_chosen.emit(item)
		ingredient_slot.texture = item.texture
	pass
