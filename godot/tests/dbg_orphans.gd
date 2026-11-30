extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/or_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = ""
	d["slots"] = []
	WorldAkatsuki.world_tick()
	var o: Dictionary = Game.profile.get("orphans", {})
	var heir: Dictionary = WorldPeople.get_p(String(Game.profile.get("aka_heir", "")))
	var lead: Dictionary = WorldPeople.get_p(String(o.get("lead", "")))
	var girl: Dictionary = WorldPeople.get_p(String(o.get("girl", "")))
	print("OR yetimler: ", heir.get("name"), " / ", lead.get("name"), " (saç ", lead.get("look", {}).get("hair"), ") / ", girl.get("name"), " (saç ", girl.get("look", {}).get("hair"), ")")
	# yolda: görevine yürürken
	o["rest"] = 0.0
	var q: Array = Missions._spot("ame", 900.0, 2600.0)
	var nd := Game.from_map(Vector2(float(q[0]), float(q[1])))
	o["dest"] = [nd.x, nd.z]
	var pos := Vector3(float(o["pos"][0]), 0, float(o["pos"][1]))
	var mid := pos.lerp(nd, 0.3)
	o["pos"] = [mid.x, mid.z]
	main.player.respawn(Missions.open_ground(Vector3(mid.x, Game.ground_height(mid.x, mid.z), mid.z) + Vector3(10, 0, 10), 10.0))
	await _w(8.0)
	print("OR sahnede=", WorldAkatsuki.orphan_nodes.size())
	if not WorldAkatsuki.orphan_nodes.is_empty():
		var ln = WorldAkatsuki.orphan_nodes[0]
		var to: Vector3 = ln.global_position - main.player.global_position
		main.player.global_position = ln.global_position - to.normalized() * 5.0 + Vector3(2, 0, 0)
		main.player.yaw = rad_to_deg(atan2(-(ln.global_position - main.player.global_position).x, -(ln.global_position - main.player.global_position).z))
		await _w(2.5)
		await _shot("yolda")
		print("OR yürüyor mu: hedefe uzaklık %.0f" % ln.global_position.distance_to(Vector3(nd.x, ln.global_position.y, nd.z)))
	# oğlanın ölümü -> sayaç -> kuruluş
	WorldPeople._die(lead, "test")
	WorldAkatsuki.orphan_tick(0.1)
	print("OR yas sayacı=", o.has("grief_t"))
	o["grief_t"] = Aging.clock() - 1.0
	Game.profile["aka_t0"] = Aging.clock()
	WorldAkatsuki.world_tick()
	print("OR kuruldu=", WorldAkatsuki.exists(), " lider=", WorldAkatsuki.leader().get("name"), " 2. yüzük=", WorldPeople.get_p(String(d["slots"][1])).get("name") if (d["slots"] as Array).size() > 1 else "-")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
