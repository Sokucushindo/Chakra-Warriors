extends Node
## Konsey salonu + toplantı: oturan klan başları, gündem, tepkiler, oylama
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
	main.world.env.time_of_day = 0.5
	WorldDay.auto = false
	Game.profile["rank"] = 6
	var vid := "konoha"
	var CF = LazyFx.g("ClanFolk")
	var CI = LazyFx.g("ClanIssues")
	var CP = LazyFx.g("ClanPolitics")
	var CC = LazyFx.g("ClanCouncil")
	for c in ["nara", "akimichi", "yamanaka", "hyuga", "tsuchigumo"]:
		CP.rec(vid, c)["seat"] = true
	CF.kill(vid, "nara", 3, "düşmanları ile savaşırken öldü")
	CI.scan(vid, "nara")
	CI.scan(vid, "uchiha")
	CI._open(vid, "hyuga", "muhur")
	CC.D(vid)["called"] = true
	print("CO gündem=", CC.agenda(vid).map(func(a): return "%s: %s" % [a["clan"], CI.title(vid, a["clan"], a["e"])]))
	var door = {}
	var v: Dictionary = Game.village(vid)
	for it in Interact.items:
		if it.get("kind", "") == "enter" and (String(it.get("room", "")).begins_with("kage") or String(it.get("room", "")) == "hokage"):
			if Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				door = it
	main.player.respawn(door["pos"])
	await _w(1.0)
	var d2: Dictionary = door.duplicate()
	d2["room"] = "konsey"
	d2["vid"] = vid
	Interiors.inst.enter(d2)
	await _w(6.0)
	var ppl: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.has_meta("council_clan") or n.has_meta("council_elder"))
	print("CO salonda oturan=", ppl.map(func(n): return String(n.display)))
	var pl = main.player
	var org: Vector3 = Interiors.inst.origin
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 55
	cam.global_position = org + Vector3(0, 3.6, -3.0)
	cam.look_at(org + Vector3(0, 0.8, -11.0))
	await _w(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/co_0.png")
	CC.open_meeting(vid, Interiors.inst.room)
	var shot := 1
	var t := 0.0
	while t < 60.0 and (not CC.live.is_empty() or t < 1.0):
		await _w(0.5)
		t += 0.5
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			print("CO soru: ", Hud.last_dialog.substr(0, 110), " | ", Hud.last_options.map(func(o): return String(o["label"])))
			if shot < 3:
				cam.global_position = org + Vector3(-3.4, 2.4, -6.0)
				cam.look_at(org + Vector3(0.6, 0.9, -11.0))
				await _w(0.4)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/co_%d.png" % shot)
				shot += 1
			Hud.last_options[0]["cb"].call()
		elif Hud.dialog_open():
			print("CO sonuç: ", Hud.last_dialog.replace("\n", " ").substr(0, 160))
	print("CO bitti: toplantı açık=", not CC.live.is_empty(), " sıradaki toplantı çağrılı=", CC.D(vid)["called"], " açık dertler=", ["nara", "hyuga", "uchiha"].map(func(c): return CI.issues(vid, c).size()))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
