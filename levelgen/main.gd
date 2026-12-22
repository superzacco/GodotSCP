extends Node3D

@export var facilityGenerator: FacilityGenerator
@export var generators: Array[LevelGenerator] # facility first, then sub-levels
@export var navigationRegion: NavigationRegion3D


func _ready() -> void:
	GameManager.map = facilityGenerator
	for gen in generators:
		gen.init_grid()
	facilityGenerator.spawn_start_room()
	
	await SignalBus.generate_level
	print("Generating with Seed: %s" % GameManager.seed)
	
	for gen in generators:
		gen.generate(GameManager.seed)
	
	# Must happen before level_generation_finished: FacilityManager looks
	# for chamber096 / chamber106 in this list as soon as the signal fires.
	for gen in generators:
		for room in gen.finishedRooms:
			if room != null:
				GlobalPlayerVariables.facilityManager.rooms.append(room)
				room.hide()
	
	await get_tree().create_timer(0.25).timeout
	navigationRegion.bake_navigation_mesh()
	await navigationRegion.bake_finished
	SignalBus.level_generation_finished.emit()
