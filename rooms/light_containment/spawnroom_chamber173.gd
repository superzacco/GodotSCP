extends Room

@export var fullsiteLockdown: AudioStreamPlayer
@export var doorsToMaybeOpen: Array[Door] = []

func _ready() -> void:
	if !multiplayer.is_server():
		return
	
	await SignalBus.level_generation_finished
	for door: Door in doorsToMaybeOpen:
		if ZFunc.randInPercent(50): door.open.rpc()
	fullsiteLockdown.play()
	
