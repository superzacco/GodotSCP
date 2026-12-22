extends Node3D
class_name Elevator

@onready var rng := RandomNumberGenerator.new()

var destination: Node3D
var otherElevator: Elevator

@export var disabled: bool = false

@export var id: String
@export var ownDestination: Node3D
@export var door: Door

@export var beepPlayer: AudioStreamPlayer3D
@export var movingPlayer: AudioStreamPlayer3D

var tempLocked: bool = false
var moving: bool = false
@export var atCurrentFloor := false
var passengersInElevator: Array[Node3D]

var alreadyMovingStr: String = "You pressed the button, but the elevator was already moving."
var pressingNotFasterStr: String = "Pressing the button more wont make the elevator come any faster."
var disabledStr: String = "The elevator does not seem to function."


func _ready() -> void:
	SignalBus.connect("connect_elevator", elevator_setup)
	
	await SignalBus.level_generation_finished
	SignalBus.emit_signal("connect_elevator", self)


func elevator_setup(passedElevator: Elevator):
	if disabled: return
	
	if id == passedElevator.id and passedElevator != self:
		otherElevator = passedElevator
		if otherElevator.ownDestination != ownDestination:
			destination = otherElevator.ownDestination
			
			if atCurrentFloor == false:
				# Seeded per elevator, so every player gets the same result
				# no matter which node became ready first.
				rng.seed = hash([GameManager.seed, id, Vector3i(global_position.round())])
				if rng.randf() < 0.2:
					atCurrentFloor = true
	
	#print("")
	#print("Elevator: %s" % self)
	#print("Own Destination: %s" % ownDestination)
	#print("Destination: %s" % destination)
	#print("")

@rpc("reliable", "call_local", "any_peer")
func activate():
	if disabled: SignalBus.show_interaction_text.emit(disabledStr); return
	
	if tempLocked:
		if multiplayer.get_remote_sender_id() == multiplayer.get_unique_id():
			SignalBus.show_interaction_text.emit(pressingNotFasterStr)
			return
	
	if moving:
		if multiplayer.get_remote_sender_id() == multiplayer.get_unique_id():
			if ZFunc.randInPercent(10):
				SignalBus.show_interaction_text.emit(pressingNotFasterStr)
			else:
				SignalBus.show_interaction_text.emit(alreadyMovingStr)
		
		return
	
	if !atCurrentFloor:
		move_elevator_to_floor()
		
	elif atCurrentFloor and !door.doorOpen:
		open_door_with_delay()
		
	elif atCurrentFloor and door.doorOpen:
		match id:
			"win":
				door.close()
				await get_tree().create_timer(1.5).timeout
				movingPlayer.play()
				GameManager.game_win()
				return
			"":
				push_error("Elevator %s with no id!" % self.get_path())
		
		send_elevator()


func open_door_with_delay():
	tempLocked = true
	await get_tree().create_timer(.25).timeout
	door.open()
	await get_tree().create_timer(.25).timeout
	tempLocked = false


func move_elevator_to_floor():
	SignalBus.show_interaction_text.emit("You called the elevator.")
	
	moving = true
	otherElevator.moving = true
	otherElevator.send_elevator()
	
	movingPlayer.play()
	await get_tree().create_timer(8).timeout
	beepPlayer.play()
	door.open()
	
	atCurrentFloor = true
	
	await get_tree().create_timer(1.5).timeout
	otherElevator.moving = false
	moving = false


func send_elevator():
	if moving:
		return
	
	otherElevator.moving = true
	moving = true
	
	door.close()
	otherElevator.door.close()
	await get_tree().create_timer(1).timeout
	
	movingPlayer.play()
	otherElevator.movingPlayer.play()
	await get_tree().create_timer(6).timeout
	
	for passenger in passengersInElevator:
		var fromTransform := ownDestination.global_transform
		var toTransform := destination.global_transform
		
		var passengerOffset := fromTransform.affine_inverse() * passenger.global_transform
		var finalTransform: Transform3D = toTransform * passengerOffset
		
		if passenger.is_in_group("player"):
			var player: Player = passenger
			var playerRotateBasis = player.stuffToRotate.basis
			
			player.global_transform = finalTransform
			player.stuffToRotate.basis = playerRotateBasis
			player.blinkinator.blink()
			
		else:
			passenger.global_transform = finalTransform
	
	await get_tree().create_timer(1).timeout
	
	otherElevator.beepPlayer.play()
	otherElevator.door.open()
	
	otherElevator.atCurrentFloor = true
	atCurrentFloor = false
	
	await get_tree().create_timer(1.5).timeout
	otherElevator.moving = false
	moving = false


func _on_inside_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("elevatorpassenger"):
		passengersInElevator.append(body)
func _on_inside_area_body_exited(body: Node3D) -> void:
	if body.is_in_group("elevatorpassenger"):
		passengersInElevator.erase(body)
