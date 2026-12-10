extends Node3D

@export var on := true

@export var detectionArea: Area3D
@export var light: OmniLight3D
@export var lightOnMesh: MeshInstance3D


func _on_detection_area_area_entered(area: Area3D) -> void:
	if area.is_in_group("noclip_player_area"):
		_beep()


func _beep():
	if !on: return
	await get_tree().create_timer(0.4).timeout
	
	light.show()
	lightOnMesh.show()
	
	await get_tree().create_timer(0.25).timeout
	
	light.hide()
	lightOnMesh.hide()
