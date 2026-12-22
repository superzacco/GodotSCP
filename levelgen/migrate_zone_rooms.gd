@tool
extends EditorScript

const FIELDS := {
	"necessary%sEndRooms": "necessaryEnds",
	"necessary%sTwoWayHalls": "necessaryHalls",
	"necessary%sThreeWayHalls": "necessaryThreeWays",
	"necessary%sFourWayHalls": "necessaryFourWays",
	"necessary%sBends": "necessaryBends",
	"filler%sEndRooms": "fillerEnds",
	"filler%sTwoWayHalls": "fillerHalls",
	"filler%sThreeWayHalls": "fillerThreeWays",
	"filler%sFourWayHalls": "fillerFourWays",
	"filler%sBends": "fillerBends",
}

func _run() -> void:
	var main := get_scene() # main.tscn must be the open scene tab
	for zone in ["LCon", "HCon", "Ent"]:
		var zoneSet := ZoneRoomSet.new()
		zoneSet.zoneName = zone
		for oldFmt in FIELDS:
			var oldName: String = oldFmt % zone
			if oldName in main:
				zoneSet.set(FIELDS[oldFmt], main.get(oldName))
			else:
				push_warning("Main has no export named " + oldName)
		ResourceSaver.save(zoneSet, "res://levelgen/%s_rooms.tres" % zone.to_lower())
	print("Zone migration done")
