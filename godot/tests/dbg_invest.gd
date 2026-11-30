extends Node
## Köy yatırımları: sipariş (para kontrolü), yer seçimi, iskele, bitmiş yapı görüntüleri; Kage masasına oturma
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/inv_%s_%s.png" % [Progress.home(), n])
func _look_at_site(vid: String, pid: String, side := 0.0) -> void:
	var KI = LazyFx.g("KageInvest")
	var r: Dictionary = KI.D(vid)[pid]
	var c: Vector3 = KI.world_pos(vid, pid)
	var f: Vector2 = Builder.rot(side, 1.0, float(r["yaw"]))
	var dir := Vector3(f.x, 0, -f.y).normalized()
	var p: Vector3 = c + dir * (float(KI.P[pid]["d"]) * 0.5 + 13.0)
	p.y = Game.ground_height(p.x, p.z) + 0.3
	var pl = main.player
	pl.respawn(p)
	var to: Vector3 = c - p
	pl.yaw = rad_to_deg(atan2(-to.x, -to.z))
	pl.pitch = -14.0
	await _w(2.5)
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
	var KI = LazyFx.g("KageInvest")
	var vid := Progress.home()
	var k = Kage.st()
	k["funds"] = 10000
	KI.order(vid, "ichiba", "T")
	print("IV az para: ", Hud.last_dialog.substr(0, 90), " | kayıt=", KI.D(vid).keys())
	k["funds"] = 400000
	var only := String(OS.get_environment("PIDS"))
	for pid in KI.projects(vid):
		if only != "" and not pid in only.split(","):
			continue
		var t0 := Time.get_ticks_msec()
		KI.order(vid, pid, "T")
		var r: Dictionary = KI.D(vid).get(pid, {})
		print("IV %s: %s (%d ms) yer=%s hazine=%d" % [pid, "kuruldu" if not r.is_empty() else "YER YOK", Time.get_ticks_msec() - t0, str([int(r.get("x", 0)), int(r.get("n", 0)), int(r.get("yaw", 0))]), int(k["funds"])])
	Hud.close_dialog()
	await _w(4.0)
	var first: String = KI.D(vid).keys()[0]
	await _look_at_site(vid, first)
	await _shot("iskele_" + first)
	for d in 4:
		KI.day()
	await _w(4.0)
	print("IV gelir=", KI.income(vid), " günlük toplam=", Kage.daily_income(), " harita=", Interact.items.filter(func(it): return String(it.get("kind", "")) == "invest_site").size())
	for pid in KI.D(vid):
		await _look_at_site(vid, pid)
		await _shot(pid + "_a")
		await _look_at_site(vid, pid, 0.9)
		await _shot(pid + "_b")
	if OS.get_environment("VID") != "":
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit()
		return
	# masaya otur
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(4.0)
	LazyFx.g("KageOffice").desk_sit(false)
	await _w(2.5)
	var sk: Skeleton3D = main.player.model.skel
	var hb: int = sk.find_bone("Hips")
	var hips: Vector3 = (sk.global_transform * sk.get_bone_global_pose(hb)).origin
	print("IV oturuş: kalça yüksekliği %.2f (oturak üstü 0.56)" % (hips.y - Interiors.inst.origin.y))
	await _shot("masa")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
