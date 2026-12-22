class_name ZoneRoomSet extends Resource

enum Shape { END, HALL, THREEWAY, FOURWAY, BEND }

@export var zoneName: String

@export_group("Necessary")
@export var necessaryEnds: Array[PackedScene]
@export var necessaryHalls: Array[PackedScene]
@export var necessaryThreeWays: Array[PackedScene]
@export var necessaryFourWays: Array[PackedScene]
@export var necessaryBends: Array[PackedScene]

@export_group("Filler")
@export var fillerEnds: Dictionary[PackedScene, int]
@export var fillerHalls: Dictionary[PackedScene, int]
@export var fillerThreeWays: Dictionary[PackedScene, int]
@export var fillerFourWays: Dictionary[PackedScene, int]
@export var fillerBends: Dictionary[PackedScene, int]


func necessary(shape: Shape) -> Array[PackedScene]:
	match shape:
		Shape.END: return necessaryEnds
		Shape.HALL: return necessaryHalls
		Shape.THREEWAY: return necessaryThreeWays
		Shape.FOURWAY: return necessaryFourWays
		_: return necessaryBends


func filler(shape: Shape) -> Dictionary:
	match shape:
		Shape.END: return fillerEnds
		Shape.HALL: return fillerHalls
		Shape.THREEWAY: return fillerThreeWays
		Shape.FOURWAY: return fillerFourWays
		_: return fillerBends
