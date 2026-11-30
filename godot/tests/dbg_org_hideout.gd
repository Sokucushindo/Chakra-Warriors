extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/oh_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["level"] = 150
	var PO = LazyFx.g("PlayerOrg")
	PO._create("yohei", "")
	Hud.close_dialog()
	for p in PO.candidates().slice(0, 3):
		p["porg"] = true
		(PO.D()["members"] as Array).append(String(p["id"]))
	await _w(1.0)
	var hp: Vector3 = Orgs.hideout_pos()
	var en: Array = Interact.items.filter(func(it): return String(it.get("room", "")) == "rogue_hideout")
	print("OH kaçak=", Orgs.is_rogue(), " sığınak kapısı=", en.size(), " işaret=", Game.profile.get("waypoint", [0,0,0,"-"])[3], " köye uzaklık=%.0f m" % hp.distance_to(main.player.global_position))
	print("OH haritada=", Interact.landmarks(hp, 50.0).map(func(l): return String(l["name"])))
	main.player.respawn(Orgs.call("_hideout_front") if Orgs.has_method("_hideout_front") else (en[0]["pos"] as Vector3) + Vector3(0, 1, 8))
	await _w(4.0)
	var to: Vector3 = (en[0]["pos"] as Vector3) - main.player.global_position
	main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
	await _w(1.5)
	await _shot("dis")
	Interiors.inst.enter(en[0])
	await _w(5.0)
	main.player.global_position = Interiors.inst.L(0, 0.1, 4.0)
	main.player.yaw = 0.0
	await _w(1.5)
	await _shot("ic")
	var ms: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.get("interior") == true and String(n.display) in PO.members().map(func(p): return String(p["name"])))
	print("OH içeride üye=", ms.size(), " masa=", Interact.items.filter(func(it): return String(it.get("kind", "")) == "org_table").size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
