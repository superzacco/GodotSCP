extends Node3D
class_name DoorButton

signal activated

@export var animationPlayer: AnimationPlayer

@export var doorsToControl: Array[Door]
@export var rejectionText: String = "You press the button, but nothing happens."
@export var rejectionTxtNoKeycard: String = "You need a keycard to open this door."
@export var rejectionTextKeycard: String = "You insert the keycard, but nothing happens."
@export var wontOpen: bool = false
@export var disabled: bool = false

@export var extraToControl: Node3D

# button 0, keycardbutton 1
@export var buttonType: ButtonTypes = ButtonTypes.BUTTON
enum ButtonTypes {
	BUTTON,
	KEYCARD,
	CODE
}
@export var keycardLevel: int = 0

func _ready() -> void:
	if disabled:
		queue_free()


func on_pressed():
	if animationPlayer:
		animationPlayer.stop()
		animationPlayer.play("press")
	
	if wontOpen:
		reject_open.rpc()
		return
	
	if buttonType == ButtonTypes.BUTTON:
		activate_things.rpc()
		return
	
	if buttonType == ButtonTypes.KEYCARD:
		
		if !equipped_item_is_keycard():
			SignalBus.show_interaction_text.emit(rejectionTxtNoKeycard)
			$Button.play()
			return
		
		var equippedKeycard: Keycard = get_keycard()
		if equippedKeycard == null:
			SignalBus.show_interaction_text.emit(rejectionTxtNoKeycard)
			GlobalPlayerVariables.inventory.clear_equip()
			$Fail.play()
			return
		
		GlobalPlayerVariables.inventory.clear_equip()
		
		if !equippedKeycard.keycardLevel >= keycardLevel:
			SignalBus.show_interaction_text.emit("You need a higher level keycard to open this door.")
			$Fail.play()
			return
		
		activate_things.rpc()
		return


func equipped_item_is_keycard() -> bool:
	var item: Item = GlobalPlayerVariables.inventory.equippedItem
	
	if item == null:
		return false
	
	if item.itemType != item.ItemType.type_card:
		return false
	
	return true


func get_keycard() -> Keycard:
	var item: Item = GlobalPlayerVariables.inventory.equippedItem
	
	if item == null:
		return null
	if item.itemType != item.ItemType.type_card:
		return null
	
	var keycard: Keycard = item.functionItem
	
	if keycard == null:
		return null
	
	return keycard


@rpc("reliable", "call_local", "any_peer")
func reject_open():
	$Fail.play()
	if multiplayer.get_unique_id() != multiplayer.get_remote_sender_id():
		return
	
	if buttonType == ButtonTypes.BUTTON:
		SignalBus.show_interaction_text.emit(rejectionText)
		return
	elif buttonType == ButtonTypes.KEYCARD:
		if equipped_item_is_keycard():
			SignalBus.show_interaction_text.emit(rejectionTextKeycard)
			GlobalPlayerVariables.inventory.clear_equip()
		else:
			SignalBus.show_interaction_text.emit(rejectionTxtNoKeycard)
			return


@rpc("reliable", "call_local", "any_peer")
func activate_things():
	activated.emit()
	
	$Sound.play()
	if extraToControl != null:
		extraToControl.activate()
	
	if !multiplayer.get_remote_sender_id() == multiplayer.get_unique_id(): return
	for door: Door in doorsToControl:
			door.toggle_door.rpc()
