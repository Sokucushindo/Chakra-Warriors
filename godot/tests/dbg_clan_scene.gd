extends Node
## Klan kararlarının dünyadaki sahneleri: tören (düğün, cenaze, festival), takım, devriye, teslim, eğitim, kutlama, protesto + klan işleri
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cs_%s_%s.png" % [Progress.home(), n])
func _stand(at: Vector3, look: Vector3) -> void:
	var pl = main.player
	var p := at
	p.y = Game.ground_height(p.x, p.z) + 0.3
	pl.respawn(p)
	var to: Vector3 = look - p
	pl.yaw = rad_to_deg(atan2(-to.x, -to.z))
	pl.pitch = -10.0
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": (OS.get_environment("VID") if OS.get_environment("VID") != "" else "konoha"), "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	Game.profile["rank"] = 6
	LazyFx.g("KageGuard").D()["on"] = false
	var CS = LazyFx.g("ClanScene")
	var CP = LazyFx.g("ClanPolitics")
	var vid := Progress.home()
	var cl: String = OS.get_environment("CLAN") if OS.get_environment("CLAN") != "" else ("akimichi" if vid == "konoha" else String(LazyFx.g("ClanFolk").clans(vid).filter(func(x): return LazyFx.g("ClanFolk").count(vid, x) > 10)[0]))
	print("CS köy=", vid, " klan=", cl)
	var kinds := [["toren", "dugun"], ["toren", "cenaze"], ["toren", "festival"], ["takim", "kurtarma"], ["devriye", "anbu"], ["teslim", "pirinc"], ["egitim", "muhur"], ["kutlama", ""], ["protesto", ""]]
	var only := OS.get_environment("KINDS")
	for kd in kinds:
		if only != "" and not String(kd[0]) + String(kd[1]) in only.split(","):
			continue
		CS.D().clear()
		CS.add(vid, cl, kd[0], kd[1])
		var r: Dictionary = CS.D()[0]
		var c: Vector3 = CS.pos_of(r)
		var away := Vector3(1, 0, 0.4).normalized()
		await _stand(c + away * 32.0, c)
		await _w(3.0)
		var sc = CS.cur
		print("CS %s/%s: sahne=%s kişi=%d" % [kd[0], kd[1], str(sc != null and is_instance_valid(sc)), sc.people.size() if sc != null and is_instance_valid(sc) else -1])
		if sc == null or not is_instance_valid(sc):
			continue
		var rel0: int = int(CP.rec(vid, cl)["rel"])
		var near: Vector3 = sc.P(0, 7.5) if kd[0] == "toren" else (sc.P(0, 19.0) if kd[0] == "takim" else sc.P(0, 11.0))
		await _stand(near, sc.P(0, -2.5))
		await _w(4.5 if kd[0] == "toren" else 2.0)
		await _shot("%s_%s" % [kd[0], kd[1]])
		var t := 0.0
		while t < 25.0 and not sc.done and is_instance_valid(sc):
			await _w(0.5)
			t += 0.5
		if kd[0] == "toren":
			await _shot("%s_%s_son" % [kd[0], kd[1]])
		print("CS   dbg sc.rec.done=%s aynı=%s started=%s d=%.1f" % [str(sc.rec.get("done")) if is_instance_valid(sc) else "?", str(is_instance_valid(sc) and is_same(sc.rec, r)), str(sc.started) if is_instance_valid(sc) else "?", main.player.global_position.distance_to(c)])
		print("CS   bitti=%s bağlılık %d→%d" % [str(r["done"]), rel0, int(CP.rec(vid, cl)["rel"])])
		if is_instance_valid(sc):
			sc.queue_free()
		await _w(1.0)
	# klan işleri
	var KI = LazyFx.g("KageInvest")
	var works: Array = ["okul", "kuyu", "tapinak", "kule"] if OS.get_environment("WORKS") == "" else Array(OS.get_environment("WORKS").split(","))
	for wk in works:
		KI.add_work(vid, cl, wk)
	for k in 2:
		KI.day()
	await _w(6.0 + works.size() * 1.6)
	for wk in works:
		var pid := "cw_%s_%s" % [cl, wk]
		if not KI.D(vid).has(pid):
			print("CS iş %s: YER YOK" % wk)
			continue
		var wc: Vector3 = KI.world_pos(vid, pid)
		var r2: Dictionary = KI.D(vid)[pid]
		var f: Vector2 = Builder.rot(0.5, 1.0, float(r2["yaw"]))
		await _stand(wc + Vector3(f.x, 0, -f.y).normalized() * 30.0, wc)
		await _w(2.0)
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.global_position = wc + Vector3(f.x, 0, -f.y).normalized() * 9.0 + Vector3.UP * 9.0
		cam.look_at(wc + Vector3.UP * 1.5)
		cam.current = true
		Hud.close_dialog()
		Hud.show_game_hud(false)
		await _w(0.6)
		await _shot("is_" + wk)
		Hud.show_game_hud(true)
		cam.queue_free()
		print("CS iş %s: durum=%s" % [wk, r2["state"]])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
