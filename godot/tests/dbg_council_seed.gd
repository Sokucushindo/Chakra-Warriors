extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var CC = LazyFx.g("ClanCouncil")
	CC.D("konoha")["next"] = 0.0
	CC.tick("konoha")
	print("CO çağrıldı=", CC.D("konoha").get("called"), " koltuklu=", CC.seated("konoha"))
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(4.0)
	CC.enter_room("konoha")
	await _w(5.0)
	var ns: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.has_meta("council_clan"))
	print("CO salonda oturan klan başı=", ns.map(func(n): return String(n.display)))
	main.player.global_position = Interiors.inst.L(0, 0.1, 4.0)
	main.player.yaw = 0.0
	main.player.pitch = -12.0
	await _w(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/council_seed.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
