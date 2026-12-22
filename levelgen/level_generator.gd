extends Node3D
class_name LevelGenerator

@export var roomsParent: Node3D   # rooms are added here (FacilityRegion for the main facility)
@export var doorsParent: Node3D   # generated doors are added here
@export var door: PackedScene
@export var zones: Array[ZoneRoomSet]
@export var mapWidth: int
@export var mapHeight: int
@export var seedSalt: String = ""

const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 4
const WEST: int = 8

var spaceMultiplier: float = 15
var mapRNG := RandomNumberGenerator.new()
var shape: Array = []
var roomCells: Dictionary[Node3D, Vector2i] = {}
var finishedRooms: Array = []
var finishedRoomGrid: Array = []
var replaceable: Array = []
var entryCell := Vector2i(-1, -1) 

const BITS_TO_SHAPE := { # bits -> [shape, timesToRotate]
	1: [ZoneRoomSet.Shape.END, 2],  2: [ZoneRoomSet.Shape.END, 1],
	4: [ZoneRoomSet.Shape.END, 0],  8: [ZoneRoomSet.Shape.END, 3],
	5: [ZoneRoomSet.Shape.HALL, 0], 10: [ZoneRoomSet.Shape.HALL, 1],
	3: [ZoneRoomSet.Shape.BEND, 2], 6: [ZoneRoomSet.Shape.BEND, 1],
	12: [ZoneRoomSet.Shape.BEND, 0], 9: [ZoneRoomSet.Shape.BEND, 3],
	11: [ZoneRoomSet.Shape.THREEWAY, 0], 13: [ZoneRoomSet.Shape.THREEWAY, 1],
	14: [ZoneRoomSet.Shape.THREEWAY, 2], 7: [ZoneRoomSet.Shape.THREEWAY, 3],
	15: [ZoneRoomSet.Shape.FOURWAY, 0],
}

func init_grid() -> void:
	shape.clear()
	finishedRoomGrid.clear()
	replaceable.clear()
	for x in mapWidth:
		shape.append([])
		finishedRoomGrid.append([])
		for z in mapHeight:
			shape[x].append(false)
			finishedRoomGrid[x].append(null)
	for zone in zones:
		var perShape := {}
		for s in ZoneRoomSet.Shape.values():
			perShape[s] = []
		replaceable.append(perShape)


func generate(baseSeed: int) -> void:
	mapRNG = RandomNumberGenerator.new()
	mapRNG.seed = baseSeed if seedSalt.is_empty() else hash([baseSeed, seedSalt])
	_build_shape()
	replace_shape_with_halls()
	_place_necessary_rooms()
	place_doors()




#region // OVERRIDE THESE IN EACH GENERATOR
func _build_shape() -> void:
	push_error("%s didn't override _build_shape" % name)

func _place_necessary_rooms() -> void:
	for zoneIdx in zones.size():
		for s in ZoneRoomSet.Shape.values():
			room_replacer(zones[zoneIdx].necessary(s), replaceable[zoneIdx][s])

func zone_index_for_z(_z: int) -> int:
	return 0

func is_replaceable_row(_z: int) -> bool:
	return true

func get_rooms_for_doors() -> Array:
	return finishedRooms
#endregion



func rotate_room(room: Node3D, timesToRotate):
	for i in timesToRotate:
		room.rotate(Vector3.UP, deg_to_rad(-90))

func in_grid(x: int, z: int) -> bool:
	return x >= 0 and x < mapWidth and z >= 0 and z < mapHeight

func has_room(x: int, z: int) -> bool:
	return in_grid(x, z) and shape[x][z]

func is_empty_cell(x: int, z: int) -> bool:
	return in_grid(x, z) and !shape[x][z]

func place_shape_cell(x: int, z: int) -> void:
	if in_grid(x, z):
		shape[x][z] = true

func pos_from_coords(x: int, z: int) -> Vector3:
	return Vector3(x, 0, z) * spaceMultiplier

func is_surrounded_by_other_rooms(pos: Vector2i, excludePos := Vector2i(-1, -1)) -> bool:
	if pos.x <= 0 or pos.x >= mapWidth - 1 or !in_grid(pos.x, pos.y):
		return true
	
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = pos + offset
		if n == excludePos:
			continue
		if has_room(n.x, n.y):
			return true
	
	return false


func room_replacer(necessaryRoomArray: Array, replacableRoomArray: Array):
	for i in necessaryRoomArray.size():
		if replacableRoomArray.is_empty():
			var errorStr := "Missing some necessary rooms! There are more required rooms than there were replacable rooms. %s was not placed" % necessaryRoomArray[i]
			Commands.console.println(errorStr, Commands.errorColor)
			printerr(errorStr)
			push_error(errorStr)
			break
		
		var idx: int = mapRNG.randi_range(0, replacableRoomArray.size() - 1)
		var replacedRoom: Node3D = replacableRoomArray[idx]
		var cell: Vector2i = roomCells[replacedRoom]
		
		var r: Node3D = spawn_room(necessaryRoomArray[i], cell.x, cell.y)
		r.rotation.y = replacedRoom.rotation.y
		
		replacableRoomArray.remove_at(idx)
		finishedRooms.erase(replacedRoom)
		roomCells.erase(replacedRoom)
		replacedRoom.queue_free()
		
		finishedRooms.append(r)
		finishedRoomGrid[cell.x][cell.y] = r


func spawn_room(room: PackedScene, x: int, z: int) -> Node3D:
	var spawnedRoom: Node3D = room.instantiate()
	spawnedRoom.position = pos_from_coords(x, z)
	roomsParent.add_child(spawnedRoom)
	roomCells[spawnedRoom] = Vector2i(x, z)
	return spawnedRoom

func replace_shape_with_halls():
	for x in mapWidth:
		for z in mapHeight:
			if !shape[x][z] or Vector2i(x, z) == entryCell:
				continue
			var bits := get_direction_bits(x, z)
			if bits > 0:
				replace_shape_rooms(bits, x, z)
			else:
				push_error("%s: room with no neighbors at %s" % [name, Vector2i(x, z)])


func replace_shape_rooms(bits: int, x: int, z: int):
	var shapeType: ZoneRoomSet.Shape = BITS_TO_SHAPE[bits][0]
	var timesToRotate: int = BITS_TO_SHAPE[bits][1]
	var zoneIdx := zone_index_for_z(z)
	
	var fillerRoom := spawn_room(ZFunc.pick_from_list(zones[zoneIdx].filler(shapeType), mapRNG), x, z)
	if is_replaceable_row(z):
		replaceable[zoneIdx][shapeType].append(fillerRoom)
	
	finishedRooms.append(fillerRoom)
	finishedRoomGrid[x][z] = fillerRoom
	if timesToRotate > 0:
		rotate_room(fillerRoom, timesToRotate)

func get_direction_bits(x: int, z: int) -> int:
	var bits: int = 0
	if has_room(x, z + 1): bits += NORTH
	if has_room(x + 1, z): bits += EAST
	if has_room(x, z - 1): bits += SOUTH
	if has_room(x - 1, z): bits += WEST
	return bits

func place_doors():
	var placedDoors := {} # Vector3i -> true
	for room: Node3D in get_rooms_for_doors():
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
			doorsParent.add_child(spawnedDoor)
			spawnedDoor.global_position = pos + Vector3(0, 1.2, 0)
			spawnedDoor.global_basis = point.global_basis
