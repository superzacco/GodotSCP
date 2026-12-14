extends Node

signal player_disconnected(id: int)
signal remove_player(id: int)

signal spawn_player(id: int)

signal win_game(time: String)
signal hide_main_menu
signal facility_manager_ready

# // COMMUNICATION // #
signal add_codex_knowledge(knowledgeBtnText: String, knowledgeText: String)
signal show_interaction_text(text: String)
signal equip_paper(texture: Texture2D)
signal setup_pd_release_point(point: PDReleasePoint)
signal connect_elevator(elevator: Elevator)
signal setup_body(id: String)
signal reparent_item(item: Item)
signal hide_inventory


# // DEBUG/COMMANDS // #
signal teleport_173_to_player(position: Vector3)
signal teleport_096_to_player(position: Vector3)
signal summon_096
signal activate_173
signal relocate_173
signal activate_106
signal show_hidden_rooms
signal shut_up_sounds
signal come_back_sounds

signal generate_level
signal level_generation_finished


signal send_player_to_106(player: Player)
signal toggle_gas_mask_overlay
signal toggle_gasmask_model
