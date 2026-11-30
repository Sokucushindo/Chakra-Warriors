extends Node
## Klan sakinleri gerçek nüfustan: Uchiha mahallesinde çıkanlar kayıttaki kişiler mi, adları / konuşmaları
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
	Hud.show_game_hud(false)
	var v: Dictionary = Game.village(OS.get_environment("VIDT") if OS.get_environment("VIDT") != "" else "konoha")
	var c := OS.get_environment("CLAN") if OS.get_environment("CLAN") != "" else "uchiha"
	var at: Vector3
	if String(v["id"]) == "konoha" and ClanWorld.KONOHA_DISTRICT.has(c):
		at = Game.from_map(Vector2(v["x"], v["y"]) + (ClanWorld.KONOHA_DISTRICT[c][0] as Vector2))
	else:
		at = Game.from_map(Vector2(v["x"], v["y"]) + Vector2(60, 60))
	at.y = Game.ground_height(at.x, at.z) + 1.0
	main.world.env.time_of_day = 0.5
	WorldDay.auto = false
	var CFd = LazyFx.g("ClanFolk")
	var dline := []
	for cc in CFd.clans(String(v["id"])):
		dline.append("%s %d ev/%d hane" % [cc, CFd.clan_doors(String(v["id"]), cc).size(), int(CFd.rec(String(v["id"]), cc).get("h", 0))])
	print("CL köyün ev (çatı) sayısı=", (Builder.roof_points as Dictionary).get(String(v["id"]).to_lower(), []).size())
	print("CL evler: ", ", ".join(dline))
	main.player.global_position = at
	await _w(14.0)
	var rs: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is ClanResident)
	print("CL sakin sayısı=", rs.size(), " kayıtlı=", rs.filter(func(n): return n.has_meta("clan_folk")).size())
	for n in rs.slice(0, 8):
		print("CL  ", n.display, " | ", (n.lines_override as Array).slice(0, 3) if n.get("lines_override") else [])
	var dd := rs.filter(func(n): return n.has_meta("home_door")).map(func(n): return snappedf(n.global_position.distance_to(n.get_meta("home_door")), 0.1))
	print("CL gündüz ev kapısına uzaklık (m)=", dd)
	var near := rs.filter(func(n): return n.global_position.distance_to(at) < 120.0)
	if not near.is_empty():
		var t: Vector3 = near[0].global_position
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.current = true
		cam.fov = 50
		cam.global_position = t + Vector3(14, 9, 18)
		cam.look_at(t + Vector3.UP)
		await _w(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cl_0.png")
		cam.current = false
	# akşam: eve dönüş
	main.world.env.time_of_day = 0.7
	await _w(25.0)
	var rs2: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is ClanResident and is_instance_valid(n))
	print("CL akşam 25 sn sonra sokakta=", rs2.size(), " eve yürüyen=", rs2.filter(func(n): return n.going_home).size(), " gece dışarıda kalan=", rs2.filter(func(n): return n.has_meta("night_out")).size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
