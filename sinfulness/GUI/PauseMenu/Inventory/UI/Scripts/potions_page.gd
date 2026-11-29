class_name PotionsPage extends ItemsPage

@onready var bottle_icon: TextureRect = %BottleIcon
@onready var ingredient_slot: TextureRect = %IngredientIcon
@onready var brew_progress: TextureProgressBar = %BrewProgress
@onready var alchemy_area: Brewing = %AlchemyArea

@export var craftable_potions: Array[PotionData]

var second_mushroom: MaterialData = null

func _ready() -> void:
	super()
	alchemy_area.crafting_potion.connect(_on_crafting_potion)
	GlobalInventory.inventory_changed.connect(_on_invetory_change, CONNECT_DEFERRED)
	pass

func _on_slot_chosen(slot_ui: InventorySlotUI) -> void:
	var item: ItemData = slot_ui.get_item()
	if item.category != item.Category.MATERIAL:
		return
	
	if item.id == &"empty_bottle" and bottle_icon.texture == null:
		alchemy_area.slot_chosen.emit(item)
		bottle_icon.texture = item.texture
	elif bottle_icon.texture != null:
		if second_mushroom == null or item.id == second_mushroom.id:
			alchemy_area.slot_chosen.emit(item)
			ingredient_slot.texture = item.texture
	pass

func _on_crafting_potion(_potion: PotionData, _already_have: MaterialData) -> void:
	if second_mushroom == null:
		for p in _potion.recipe:
			if _already_have != p:
				second_mushroom = p 
	pass

func _on_invetory_change() -> void:
	var grids = _get_grids()
	for g in grids:
		_refill_after_use(g, 1)
	pass