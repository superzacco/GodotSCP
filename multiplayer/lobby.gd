extends Node

var lobby_data
var lobby_ID: int = 0
var lobby_members: Array = []

var menuLobbyList: Control
const LOBBY_MODE := "SCP Game Test"

var peer: SteamMultiplayerPeer



func _init() -> void:
	Steam.lobby_match_list.connect(_on_lobby_match_list)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.join_requested.connect(_on_lobby_join_requested)
	#Steam.lobby_chat_update.connect(_on_lobby_chat_update)
	#Steam.lobby_data_update.connect(_on_lobby_data_update)
	#Steam.lobby_invite.connect(_on_lobby_invite)
	#Steam.lobby_message.connect(_on_lobby_message)
	#Steam.persona_state_change.connect(_on_persona_change)
	
	check_command_line()


func create_lobby():
	if lobby_ID == 0:
		_make_new_peer()
		peer.create_lobby(SteamMultiplayerPeer.LOBBY_TYPE_PUBLIC)
		multiplayer.multiplayer_peer = peer
	else:
		print("You are already hosting a lobby! -- "+ str(lobby_ID))


func _make_new_peer() -> void:
	peer = SteamMultiplayerPeer.new()
	peer.lobby_created.connect(_on_lobby_created)


func check_command_line() -> void:
	var these_arguments: Array = OS.get_cmdline_args()
	
	# There are arguments to process
	if these_arguments.size() > 0:
		# A Steam connection argument exists
		if these_arguments[0] == "+connect_lobby":
			# Lobby invite exists so try to connect to it
			if int(these_arguments[1]) > 0:
				# At this point, you'll probably want to change scenes
				# Something like a loading into lobby screen
				print("Command line lobby ID: %s" % these_arguments[1])
				#join_lobby(int(these_arguments[1]))


func _on_lobby_created(connect: int, this_lobby_id: int) -> void:
	if connect == 1:
		# Set the lobby ID
		lobby_ID = this_lobby_id
		print("Created a lobby: %s" % lobby_ID)
		
		# Set this lobby as joinable, just in case, though this should be done by default
		Steam.setLobbyJoinable(lobby_ID, true)
		
		# Set some lobby data
		Steam.setLobbyData(lobby_ID, "name", SteamManager.steamUsername +"'s Lobby")
		Steam.setLobbyData(lobby_ID, "mode", LOBBY_MODE)


func on_open_lobby_list_pressed() -> void:
	# Set distance to worldwide
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.addRequestLobbyListStringFilter("mode", LOBBY_MODE, Steam.LOBBY_COMPARISON_EQUAL)
	
	print("Requesting a lobby list")
	Steam.requestLobbyList()


func _on_lobby_match_list(these_lobbies: Array) -> void:
	# Erase previous entries
	for child in menuLobbyList.get_children():
		child.queue_free()
	
	for this_lobby in these_lobbies:
		# Pull lobby data from Steam, these are specific to our example
		var lobby_name: String = Steam.getLobbyData(this_lobby, "name")
		var lobby_mode: String = Steam.getLobbyData(this_lobby, "mode")
		
		# Get the current number of members
		var lobby_num_members: int = Steam.getNumLobbyMembers(this_lobby)
		
		# Create a button for the lobby
		var lobby_button: Button = Button.new()
		lobby_button.set_text("%s -- %s Player(s)" % [lobby_name, lobby_num_members])
		lobby_button.set_size(Vector2(400, 50))
		lobby_button.set_name("lobby_%s" % this_lobby)
		lobby_button.connect("pressed", Callable(self, "join_lobby").bind(this_lobby))
		
		lobby_button.autowrap_mode = TextServer.AUTOWRAP_WORD
		
		# Add the new lobby to the list
		menuLobbyList.add_child(lobby_button)


func join_lobby(this_lobby_id: int) -> void:
	if lobby_ID != 0:
		print("Already in Lobby! -- " + str(lobby_ID))
		return
	
	print("Attempting to join lobby %s" % this_lobby_id)
	
	# Clear any previous lobby members lists, if you were in a previous lobby
	lobby_members.clear()
	
	# Make the lobby join request to Steam
	_make_new_peer()
	peer.connect_lobby(this_lobby_id)
	multiplayer.multiplayer_peer = peer


func _on_lobby_join_requested(this_lobby_id: int, friend_id: int) -> void:
	# Get the lobby owner's name
	var owner_name: String = Steam.getFriendPersonaName(friend_id)
	
	print("Joining %s's lobby..." % owner_name)
	
	# Attempt to join the lobby
	join_lobby(this_lobby_id)


func _on_lobby_joined(this_lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	# If joining was successful
	if response == Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		# Set this lobby ID as your lobby ID
		lobby_ID = this_lobby_id
			
		# Get the lobby members
		get_lobby_members()
		
		print("Successfully Joined Lobby! " + str(lobby_ID))
		print(lobby_members)
		
		SignalBus.emit_signal("hide_main_menu")
		# Else it failed for some reason
	else:
		# Get the failure reason
		var fail_reason: String
		
		match response:
			Steam.CHAT_ROOM_ENTER_RESPONSE_DOESNT_EXIST: fail_reason = "This lobby no longer exists."
			Steam.CHAT_ROOM_ENTER_RESPONSE_NOT_ALLOWED: fail_reason = "You don't have permission to join this lobby."
			Steam.CHAT_ROOM_ENTER_RESPONSE_FULL: fail_reason = "The lobby is now full."
			Steam.CHAT_ROOM_ENTER_RESPONSE_ERROR: fail_reason = "Uh... something unexpected happened!"
			Steam.CHAT_ROOM_ENTER_RESPONSE_BANNED: fail_reason = "You are banned from this lobby."
			Steam.CHAT_ROOM_ENTER_RESPONSE_LIMITED: fail_reason = "You cannot join due to having a limited account."
			Steam.CHAT_ROOM_ENTER_RESPONSE_CLAN_DISABLED: fail_reason = "This lobby is locked or disabled."
			Steam.CHAT_ROOM_ENTER_RESPONSE_COMMUNITY_BAN: fail_reason = "This lobby is community locked."
			Steam.CHAT_ROOM_ENTER_RESPONSE_MEMBER_BLOCKED_YOU: fail_reason = "A user in the lobby has blocked you from joining."
			Steam.CHAT_ROOM_ENTER_RESPONSE_YOU_BLOCKED_MEMBER: fail_reason = "A user you have blocked is in the lobby."
		
		print("Failed to join this chat room: %s" % fail_reason)
		
		#Reopen the lobby list
		on_open_lobby_list_pressed()


func leave_lobby() -> void:
	if lobby_ID == 0: return
	Steam.leaveLobby(lobby_ID)
	peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	lobby_members.clear()
	print("left lobby %s" % lobby_ID)
	lobby_ID = 0


func get_lobby_members() -> void:
	# Clear your previous lobby list
	lobby_members.clear()
	
	# Get the number of members from this lobby from Steam
	var num_of_members: int = Steam.getNumLobbyMembers(lobby_ID)
	
	# Get the data of these players from Steam
	for this_member in range(0, num_of_members):
		# Get the member's Steam ID
		var member_steam_id: int = Steam.getLobbyMemberByIndex(lobby_ID, this_member)
		
		# Get the member's Steam name
		var member_steam_name: String = Steam.getFriendPersonaName(member_steam_id)
		
		# Add them to the list
		lobby_members.append({"steam_id":member_steam_id, "steam_name":member_steam_name})
