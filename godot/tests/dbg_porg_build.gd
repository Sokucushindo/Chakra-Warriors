extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	var PO = LazyFx.g("PlayerOrg")
	PO._create("kakurega", "")
	Hud.close_dialog()
	Game.profile["ryo"] = 20000
	var old: Vector3 = Orgs.hideout_pos()
	print("PB orgut=", PO.exists(), " eski_siginak=", old)
	PO.build_start()
	# köyde dene: reddedilmeli
	print("PB koyde=", PO.build_ok(pl.global_position))
	var v = Game.village("konoha")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var sp = Missions._spot("konoha", 1700.0, 2400.0)
	var at: Vector3 = Missions.open_ground(Game.from_map(Vector2(float(sp[0]), float(sp[1]))), 40.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.respawn(at)
	await _w(3.0)
	var it = Interact.nearest(pl.global_position)
	print("PB yakin_nokta=", it.get("kind", ""), " etiket=", it.get("label", ""))
	print("PB dista=", PO.build_ok(pl.global_position))
	Progress.interact(it)
	await _w(7.0)
	var nw: Vector3 = Orgs.hideout_pos()
	print("PB yeni_siginak=", nw, " oyuncuya=", nw.distance_to(pl.global_position), " dugum=", is_instance_valid(Orgs._hideout_node), " ryo=", Game.profile["ryo"], " build=", PO.D().get("build", false))
	var mouth: Vector3 = Orgs._hideout_node.global_position
	var cam = get_viewport().get_camera_3d()
	pl.global_position = mouth + (nw - mouth).normalized() * 18.0 + Vector3.UP * 0.3
	await _w(1.5)
	cam = get_viewport().get_camera_3d()
	cam.global_position = mouth + (nw - mouth).normalized() * 16.0 + Vector3.UP * 5.0
	cam.look_at(mouth + Vector3.UP * 1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../_tmp/porg_build.png")
	get_tree().quit()
