extends Node
## İç mekânda kaydet -> kayıttaki konum kapının dışında, zeminde mi
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var dr = LazyFx.g("KageSummit").host_door("konoha")
	print("DOOR ", dr.get("pos"))
	await Interiors.inst.enter(dr)
	await get_tree().create_timer(1.0).timeout
	print("INSIDE ", Interiors.inst.inside, " player y ", Game.player.global_position.y)
	Game.save_game()
	var pos = Game.profile["pos"]
	print("SAVEDPOS ", pos, " ground ", Game.ground_height(pos[0], pos[2]), " dist door ", Vector3(pos[0], pos[1], pos[2]).distance_to(dr["pos"]))
	await Interiors.inst.exit()
	await main.load_slot(95)
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	print("LOADED ", Game.player.global_position, " ground ", Game.ground_height(Game.player.global_position.x, Game.player.global_position.z), " floor ", Game.player.is_on_floor())
	get_tree().quit()
