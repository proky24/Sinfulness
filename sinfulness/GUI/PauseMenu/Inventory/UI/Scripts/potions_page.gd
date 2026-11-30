class_name PotionsPage extends ItemsPage

@onready var bottle_icon: TextureRect = %BottleIcon
@onready var ingredient_slot: TextureRect = %IngredientIcon
@onready var brew_progress: TextureProgressBar = %BrewProgress
@onready var label: Label = $"RightPage/Column/AlchemyArea/Label"
@onready var alchemy_area: Brewing = %AlchemyArea

@export var craftable_potions: Array[PotionData]

var second_mushroom: MaterialData = null

func _ready() -> void:
	super()
	GlobalInventory.inventory_changed.connect(_on_invetory_change, CONNECT_DEFERRED)
	pass

func _on_slot_chosen(slot_ui: InventorySlotUI) -> void:
	var item: ItemData = slot_ui.get_item()
	
	if item.category != item.Category.MATERIAL:
		return
	
	if alchemy_area.try_add(item) == true:
		var next: Control = slot_ui.find_prev_valid_focus()
		next.grab_focus()
		slot_ui.set_interactive(false)
	pass

func _on_invetory_change() -> void:
	var grids = _get_grids()
	for g in grids:
		_refill_after_use(g, 1)
	pass