extends Control

@export var invScreen: Inventory 
@export var codex: Codex 

@export var buttons: Control


func _ready() -> void:
	SignalBus.equip_paper.connect(_temp_hide_buttons)
	invScreen.inventory_item_equip.connect(_inventory_item_equipped)


func _inventory_item_equipped() -> void:
	buttons.hide()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if invScreen.inventoryOpen:
			codex.hide()
			buttons.hide()
			invScreen.close_inventory()
		else:
			if GlobalPlayerVariables.immutableMenuOpen: return
			#codex.show()
			buttons.show()
			invScreen.open_inventory()
	
	if event.is_action_released("quit") and invScreen.inventoryOpen:
		invScreen.close_inventory()
		codex.hide()
		buttons.hide()


func _temp_hide_buttons(_texture: Texture2D):
	buttons.hide()


func _on_inventory_button_pressed() -> void:
	invScreen.show()
	codex.hide()


func _on_codex_button_pressed() -> void:
	invScreen.hide()
	codex.show()
