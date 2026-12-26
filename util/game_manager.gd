extends Node

var startingCell
var map: FacilityGenerator
var rng: RandomNumberGenerator
var seed: int

var players: Dictionary[int, Player]
var gameTime: float
var gameStarted: bool = false

var mainMenu: PackedScene = preload("res://scenes/menu.tscn")
var devScene : PackedScene = preload("res://scenes/dev.tscn")
var facilityScene: PackedScene = preload("res://scenes/main.tscn")


func _ready() -> void:
	make_seed()
	
	rng = RandomNumberGenerator.new()
	rng.seed = seed

func make_seed():
	seed = randi_range(-999999999, 999999999)
	print("made new seed: %s" % seed)


func _physics_process(delta: float) -> void:
	if gameStarted: gameTime += delta


func get_player_by_id(id: int) -> Player:
	return players.get(id)


func quit_to_menu():
	gameStarted = false
	
	SignalBus.player_disconnected.emit(multiplayer.get_unique_id())
	Lobby.leave_lobby()
	
	get_tree().change_scene_to_packed(mainMenu)


func reset_round():
	gameTime = 0.0
	
	ItemManager.itemDict.clear()
	ItemManager.limitedSupplyItems.clear()
	
	GlobalPlayerVariables.nearbyRoomLights.clear()
	GlobalPlayerVariables.godEnabled = false
	GlobalPlayerVariables.immutableNonMenuOpen = false


func clear_state():
	GlobalPlayerVariables.blinkingEnabled = true
	GlobalPlayerVariables.consoleOpen = false
	GlobalPlayerVariables.lookingEnabled = true
	GlobalPlayerVariables.roomCullingEnabled = true
	GlobalPlayerVariables.immutableMenuOpen = false
	GlobalPlayerVariables.immutableNonMenuOpen = false
	
	if GlobalPlayerVariables.noclipEnabled:
		Commands.noclip()


@rpc("reliable", "call_local", "any_peer")
func game_start(passedSeed: int):
	if gameStarted:
		return
	
	seed = passedSeed
	SignalBus.emit_signal("generate_level")
	startingCell.on_start_game()
	gameStarted = true


func game_win():
	gameStarted = false
	var finalTime: String = str(gameTime)
	var decimalIdx = finalTime.find(".")
	
	if decimalIdx > 0:
		finalTime = finalTime.left(decimalIdx + 3)
	
	SignalBus.emit_signal("win_game", finalTime)
