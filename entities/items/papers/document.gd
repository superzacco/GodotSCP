extends Node3D
class_name Paper

var known := false
@export var paper: Texture2D
@export_multiline var textContents: String

func equip():
	SignalBus.equip_paper.emit(paper)
	if !known:
		SignalBus.add_codex_knowledge.emit(get_parent().inventoryName, textContents)
		known = true
