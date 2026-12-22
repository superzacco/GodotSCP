extends LevelGenerator
class_name FacilityGenerator
@export var facilityMultiplayerSpawner: MultiplayerSpawner
@export var doorMultiplayerSpawner: MultiplayerSpawner

@export var navigationRegion: NavigationRegion3D 
@export var doorsNode: Node3D
#region // ROOMS

@export_group("Necessary Rooms")
@export var spawnRoom: PackedScene
@export var LContoHConCheckpoint: PackedScene
#@export var HContoENTCheckpoint: PackedScene

var replacableLConEndRooms: Array
var replacableLConTwoWayHalls: Array
var replacableLConThreeWayHalls: Array
var replacableLConFourWayHalls: Array
var replacableLConBends: Array

var replacableHConEndRooms: Array
var replacableHConTwoWayHalls: Array
var replacableHConThreeWayHalls: Array
var replacableHConFourWayHalls: Array
var replacableHConBends: Array

var replacableEntEndRooms: Array
var replacableEntTwoWayHalls: Array
var replacableEntThreeWayHalls: Array
var replacableEntFourWayHalls: Array
var replacableEntBends: Array
#endregion

@export_group("everything else")

@export var connnectingHallLength: int
@export var amountOfConnectingHalls: int

@export var LContoHConCheckpointLine: int = 5
@export var HContoEntranceCheckpointLine: int = 10
var spawnRoomNode: Node3D
var shapedRooms = []

var xSize: int
var zSize: int
var navMesh: NavigationMesh 
var navRegion: NavigationRegion3D

var spawnRoomPosition := Vector2i.ZERO


#region // SHAPE
func spawn_start_room() -> void:
	spawnRoomPosition = Vector2i(mapWidth / 2, 0)
	entryCell = spawnRoomPosition
	spawnRoomNode = spawn_room(spawnRoom, spawnRoomPosition.x, spawnRoomPosition.y)
	shape[spawnRoomPosition.x][spawnRoomPosition.y] = true


func _build_shape() -> void:
	make_layout_shape()
	check_if_rooms_fit()


func _place_necessary_rooms() -> void:
	for zoneIdx in zones.size():
		if zoneIdx == 1:
			spawn_checkpoint_room(LContoHConCheckpointLine, LContoHConCheckpoint)
		for s in ZoneRoomSet.Shape.values():
			room_replacer(zones[zoneIdx].necessary(s), replaceable[zoneIdx][s])


func is_replaceable_row(z: int) -> bool:
	return z != LContoHConCheckpointLine and z != HContoEntranceCheckpointLine


func get_rooms_for_doors() -> Array:
	var rooms: Array = finishedRooms.duplicate()
	rooms.append(spawnRoomNode)
	return rooms

func make_layout_shape():
	var zOffset = 1
	for i in 5:
		if i == 2 or i == 4: zOffset += 1
		
		generate_long_hall(zOffset)
		zOffset += 3


func generate_long_hall(zOffset: int):
	var hallLength: int = mapRNG.randi_range(mapWidth-3, mapWidth)
	var hallOffset: int = mapRNG.randi_range(0, mapWidth - hallLength)
	
	if zOffset >= HContoEntranceCheckpointLine: hallLength = mapWidth; hallOffset = 0
	for x in hallLength:
		place_shape_cell(x + hallOffset, get_grid_layout_z(zOffset))
	
	generate_connecting_halls(hallOffset, hallOffset + hallLength - 1, zOffset)


func generate_connecting_halls(startX: int, endX: int, zOffset: int):
	var xPosition: int = startX
	
	for i in amountOfConnectingHalls:
		var distanceAddedBetween: int = mapRNG.randi_range(1,3) + mapRNG.randi_range(1,3)
		if i == 0: distanceAddedBetween = mapRNG.randi_range(0,2)
		
		xPosition += distanceAddedBetween
		if xPosition > endX:
			return
		
		for i2 in connnectingHallLength:
			place_shape_cell(xPosition, get_grid_layout_z(zOffset + 1 + i2))
#endregion // SHAPE


func spawn_room(room: PackedScene, x: int, z: int) -> Node3D:
	var spawnedRoom: Node3D = room.instantiate()
	spawnedRoom.position = pos_from_coords(x, z)
	navigationRegion.add_child(spawnedRoom)
	roomCells[spawnedRoom] = Vector2i(x, z)
	return spawnedRoom




func get_grid_layout_z(z: int) -> int:
	return z + 2 if z > HContoEntranceCheckpointLine else z

func zone_index_for_z(z: int) -> int:
	if z < LContoHConCheckpointLine: return 0
	if z <= HContoEntranceCheckpointLine: return 1
	return 2

#region // MAKE SURE ALL ROOMS CAN SPAWN
func check_if_rooms_fit():
	print("Checking room fits!")
	var bounds := [
		[0, LContoHConCheckpointLine],
		[LContoHConCheckpointLine, HContoEntranceCheckpointLine],
		[HContoEntranceCheckpointLine, mapHeight],
	]
	for i in zones.size():
		ensure_zone_has_ends(bounds[i][0], bounds[i][1], zones[i].necessaryEnds)
	for i in zones.size():
		ensure_zone_has_bends(bounds[i][0], bounds[i][1], zones[i].necessaryBends)


func get_zone_room_positions(zMin: int, zMax: int) -> Dictionary:
	var roomPositions := {
		"ends":		[] as Array[Vector2i],
		"bends":	[] as Array[Vector2i],
		"halls":	[] as Array[Vector2i],
		"threeway":	[] as Array[Vector2i],
		"fourway":	[] as Array[Vector2i]
	}
	
	for x in mapWidth:
		for z in range(zMin, zMax):
			if !shape[x][z]:
				continue
			if z == LContoHConCheckpointLine or z == HContoEntranceCheckpointLine:
				continue
			
			var bits := get_direction_bits(x, z)
			if bits == 0:
				continue
			match BITS_TO_SHAPE[bits][0]:
				ZoneRoomSet.Shape.END:		roomPositions.ends.append(Vector2i(x,z))
				ZoneRoomSet.Shape.BEND:		roomPositions.bends.append(Vector2i(x,z))
				ZoneRoomSet.Shape.HALL:		roomPositions.halls.append(Vector2i(x,z))
				ZoneRoomSet.Shape.THREEWAY:	roomPositions.threeway.append(Vector2i(x,z))
				ZoneRoomSet.Shape.FOURWAY:	roomPositions.fourway.append(Vector2i(x,z))
	
	return roomPositions

func ensure_zone_has_ends(zMin: int, zMax: int, roomTypeArray: Array) -> void:
	var amtRequired: int = roomTypeArray.size() - get_zone_room_positions(zMin, zMax).ends.size()
	if zMin == 0: # // have to add 1 bc spawnroom
		amtRequired += 1
	
	for i in amtRequired:
		var placablePositions := get_end_room_candidates(zMin, zMax)
		if placablePositions.is_empty():
			push_warning("Zone z%s-%s: no space for %s more end rooms" % [zMin, zMax, amtRequired - i])
			return
		
		var pick: Vector2i = ZFunc.rand_from(placablePositions, mapRNG)
		place_shape_cell(pick.x, pick.y)
		print("end room was missing and placed at: %s" % pick)

func get_end_room_candidates(zMin: int, zMax: int) -> Array[Vector2i]:
	var placablePositions: Array[Vector2i] = []
	
	for hallPos: Vector2i in get_zone_room_positions(zMin, zMax).halls:
		var isVertical := get_direction_bits(hallPos.x, hallPos.y) == (NORTH + SOUTH)
		var sides: Array[Vector2i] = []
		if isVertical:
			sides = [hallPos + Vector2i(1, 0), hallPos + Vector2i(-1, 0)]
		else:
			sides = [hallPos + Vector2i(0, 1), hallPos + Vector2i(0, -1)]
		
		for pos in sides:
			if pos.y < zMin or pos.y >= zMax: continue
			if pos.y == LContoHConCheckpointLine or pos.y == HContoEntranceCheckpointLine: continue
			if !is_empty_cell(pos.x, pos.y): continue
			if placablePositions.has(pos): continue
			if is_surrounded_by_other_rooms(pos, hallPos): continue
			placablePositions.append(pos)
	
	return placablePositions

func ensure_zone_has_bends(zMin: int, zMax: int, roomTypeArray: Array) -> void:
	var amtRequired: int = roomTypeArray.size() - get_zone_room_positions(zMin, zMax).bends.size()
	
	for i in amtRequired:
		var safePositions := get_bend_candidates(zMin, zMax)
		if safePositions.is_empty():
			push_warning("Zone z%s-%s: no space for %s more bends" % [zMin, zMax, amtRequired - i])
			return
		
		var pick: Vector2i = ZFunc.rand_from(safePositions, mapRNG)
		place_shape_cell(pick.x, pick.y)

func get_bend_candidates(zMin: int, zMax: int) -> Array[Vector2i]:
	var safePositions: Array[Vector2i] = []
	
	for endCoord: Vector2i in get_zone_room_positions(zMin, zMax).ends:
		if endCoord == spawnRoomPosition:
			continue
		
		var endBits := get_direction_bits(endCoord.x, endCoord.y)
		var isVertical := endBits == NORTH or endBits == SOUTH
		var sides: Array[Vector2i] = []
		if isVertical:
			sides = [endCoord + Vector2i(1, 0), endCoord + Vector2i(-1, 0)]
		else:
			sides = [endCoord + Vector2i(0, 1), endCoord + Vector2i(0, -1)]
		
		for pos in sides:
			if pos.y < zMin or pos.y >= zMax: continue
			if pos.y == LContoHConCheckpointLine or pos.y == HContoEntranceCheckpointLine: continue
			if !is_empty_cell(pos.x, pos.y): continue
			if safePositions.has(pos): continue
			var posBits := get_direction_bits(pos.x, pos.y)
			if posBits == NORTH or posBits == SOUTH or posBits == EAST or posBits == WEST:
				safePositions.append(pos)
	
	return safePositions
#endregion




func get_rooms_in_slice(zMin: int, zMax: int) -> Array[Room]:
	var roomsInSlice: Array[Room] = []
	
	for x in mapWidth:
		for z in range(zMin, zMax):
			if finishedRoomGrid[x][z] == null:
				continue
			
			roomsInSlice.append(finishedRoomGrid[x][z])
	
	return roomsInSlice



#region // SPAWN CORRECT ROOMS FOR SHAPE
func replace_shape_with_halls():
	for x in mapWidth:
		for z in mapHeight:
			if !shape[x][z] or Vector2i(x, z) == spawnRoomPosition:
				continue
			
			var bits := get_direction_bits(x, z)
			if bits > 0:
				replace_shape_rooms(bits, x, z)
			else:
				push_error("Room with no neighbors at %s" % Vector2i(x, z))


## // DIRECTION MASK CHEAT SHEET // ##
# 1 = NORTH 	// 3 = NORTH & EAST 	// 7 = NORTH & EAST & SOUTH 	// 15 = NORTH & EAST & SOUTH & WEST
# 2 = EAST 		// 6 = EAST & SOUTH 	// 11 = EAST & WEST & NORTH 	// 14 = EAST & SOUTH & WEST
# 4 = SOUTH 	// 5 = SOUTH & NORTH 	// 13 = WEST & SOUTH & NORTH 
# 8 = WEST 		// 9 = WEST & NORTH 	// 10 = WEST & EAST 			// 12 = WEST & SOUTH 


func replace_shape_rooms(bits: int, x: int, z: int):
	var shapeType: ZoneRoomSet.Shape = BITS_TO_SHAPE[bits][0]
	var timesToRotate: int = BITS_TO_SHAPE[bits][1]
	var zoneIdx := zone_index_for_z(z)
	
	var fillerRoom := spawn_room(ZFunc.pick_from_list(zones[zoneIdx].filler(shapeType), mapRNG), x, z)
	
	if z != LContoHConCheckpointLine and z != HContoEntranceCheckpointLine:
		replaceable[zoneIdx][shapeType].append(fillerRoom)
	
	finishedRooms.append(fillerRoom)
	finishedRoomGrid[x][z] = fillerRoom
	
	if timesToRotate > 0:
		rotate_room(fillerRoom, timesToRotate)
#endregion // TEMPORARY ROOM REPLACMENT


#region // PLACE NECESSARY ROOMS
func replace_filler_rooms():
	for zoneIdx in zones.size():
		if zoneIdx == 1:
			spawn_checkpoint_room(LContoHConCheckpointLine, LContoHConCheckpoint)
		for s in ZoneRoomSet.Shape.values():
			room_replacer(zones[zoneIdx].necessary(s), replaceable[zoneIdx][s])
#endregion


func place_doors():
	var placedDoors := {} # Vector3i -> true
	var roomsWithDoors: Array = finishedRooms.duplicate()
	roomsWithDoors.append(spawnRoomNode)
	
	for room: Node3D in roomsWithDoors:
		if room == null:
			continue
		
		for point in room.find_children("*", "Node3D", true, false):
			if not point is RoomConnectionPoint:
				continue
			
			var pos: Vector3 = point.global_position
			var key := Vector3i((pos * 10.0).round())
			if placedDoors.has(key):
				continue
			placedDoors[key] = true
			
			var spawnedDoor: Door = door.instantiate()
			spawnedDoor.generatedDoor = true
			spawnedDoor.closableBy079 = true
			doorsNode.add_child(spawnedDoor)
			
			spawnedDoor.global_position = pos + Vector3(0, 1.2, 0)
			spawnedDoor.global_basis = point.global_basis


func spawn_checkpoint_room(zDepth: int, checkpointRoom: PackedScene):
	for x in mapWidth:
		var oldRoom: Node3D = finishedRoomGrid[x][zDepth]
		if oldRoom == null:
			continue
		
		var r: Node3D = spawn_room(checkpointRoom, x, zDepth)
		finishedRooms.erase(oldRoom)
		roomCells.erase(oldRoom)
		oldRoom.queue_free()
		
		finishedRooms.append(r)
		finishedRoomGrid[x][zDepth] = r


func generate_nav_mesh():
	await get_tree().create_timer(0.25).timeout
	navigationRegion.bake_navigation_mesh()
	await navigationRegion.bake_finished
	
	SignalBus.level_generation_finished.emit()
