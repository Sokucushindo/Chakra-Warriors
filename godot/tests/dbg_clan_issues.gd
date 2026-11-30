extends Node
## Klan dertleri oyun içinde: ulak gelir, makamda sözcüler sıra bekler, görüşme kararı, danışman + ANBU konuşmaları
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
	Game.profile["level"] = 220
	var vid := "konoha"
	var CF = LazyFx.g("ClanFolk")
	var CI = LazyFx.g("ClanIssues")
	var CP = LazyFx.g("ClanPolitics")
	var pl = main.player
	var v: Dictionary = Game.village(vid)
	var c0: Vector3 = Game.from_map(Vector2(v["x"], v["y"]) + Vector2(80, 120))
	c0.y = Game.ground_height(c0.x, c0.z) + 1.0
	pl.global_position = c0
	await _w(4.0)
	CF.kill(vid, "nara", 3, "düşmanları ile savaşırken öldü")
	for c in CP.clans_of(vid):
		CI.scan(vid, c)
	for c in CP.clans_of(vid):
		var iss: Array = CI.issues(vid, c)
		if not iss.is_empty():
			print("CI dert: ", c, " -> ", iss.map(func(e): return CI.title(vid, c, e)))
	await _w(14.0)
	print("CI ulak: pencere=", Hud.last_dialog.substr(0, 120), " | işaret=", Game.profile.get("waypoint", []))
	Hud.close_dialog()
	# makam
	var door = {}
	for it in Interact.items:
		if it.get("kind", "") == "enter" and (String(it.get("room", "")).begins_with("kage") or String(it.get("room", "")) == "hokage"):
			if Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				door = it
	pl.respawn(door["pos"])
	await _w(1.0)
	Interiors.inst.enter(door)
	await _w(5.0)
	var pets: Array = Interact.items.filter(func(it): return String(it.get("kind", "")) == "petition")
	print("CI makamda bekleyen sözcü=", pets.size(), " ", pets.map(func(it): return "%s (%s)" % [it["who"], it["clan"]]))
	var org: Vector3 = Interiors.inst.origin
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.interior and n.global_position.distance_to(org) < 30.0:
			print("CI kişi ", n.display, " rol=", n.role, " ayak y-zemin=", snappedf(n.global_position.y - org.y, 0.01), " model y=", snappedf(n.model.global_position.y - org.y, 0.01) if n.model else -9.0)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 50
	cam.global_position = org + Vector3(5.5, 1.6, -6.5)
	cam.look_at(org + Vector3(0, 0.9, -6.8))
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ci_yan.png")
	cam.current = false
	pl.yaw = 180.0; pl.pitch = -8.0; pl.cam_dist = 6.0
	pl.global_position = Interiors.inst.room.global_position + Vector3(0, 0.1, 12.5) if Interiors.inst.get("room") else pl.global_position
	await _w(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ci_ofis.png")
	for it in pets:
		if String(it["clan"]) == "uchiha":
			var d0: int = CF.clan_doors(vid, "uchiha").size()
			CI.audience(it)
			await _w(0.3)
			print("CI görüşme: ", Hud.last_dialog.substr(0, 160), " | seçenekler=", Hud.last_options.map(func(o): return String(o["label"])))
			for o in Hud.last_options:
				if String(o["label"]).contains("genişlet") or String(o["label"]).contains("Expand"):
					o["cb"].call()
					break
			await _w(0.3)
			print("CI karar sonucu: ", Hud.last_dialog.substr(0, 160), " | Uchiha ev ", d0, " -> ", CF.clan_doors(vid, "uchiha").size())
	Hud.close_dialog()
	CP.advisor_report(vid)
	await _w(0.3)
	print("CI danışman: ", Hud.last_dialog.replace("\n", " / ").substr(0, 500))
	Hud.close_dialog()
	CP.anbu_talk(vid)
	await _w(0.3)
	print("CI ANBU: ", Hud.last_dialog.substr(0, 120), " | ", Hud.last_options.map(func(o): return String(o["label"])))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
