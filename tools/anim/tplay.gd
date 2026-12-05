extends Node
## Gerçek akış: oyuncu temel komboyu saldırı tuşuyla rakibe vurur (rakip saldırmaz). Gerçek zaman kare kaydı + isabet günlüğü.
## Ortam: TAG, ENEMY=1 düşmanın kendi kombosu (oyuncuya vurur)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	Combat.storm = true
	load("res://scripts/combat/storm_moves.gd").use_old = OS.get_environment("OLD") != ""
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.25, 0.18, 0.12), "top": Color(0.9, 0.45, 0.12),
		"bottom": Color(0.15, 0.17, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	Hud.show_game_hud(false)
	var pl = main.player
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.settings["grass"] = 0
	await get_tree().create_timer(4.0).timeout
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var avg = 100.0 * pow(60.0 / 100.0, 1.0 / 0.7)
	Game.profile["mastery"] = {}
	for k in Mastery.KEYS:
		Game.profile["mastery"][k] = avg
	Mastery.refresh_level(Game.profile)
	pl.max_hp = Stats.max_hp(Game.profile)
	pl.hp = pl.max_hp
	var c = ChuninExam.stadium_pos("konoha")
	c.y = Game.ground_height(c.x, c.z) + 0.3
	pl.global_position = c + Vector3(0, 0, 1.2)
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	await get_tree().create_timer(1.0).timeout
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1 and String(q.get("clan", "")) == "")
	var wp: Dictionary = (cands[0] as Dictionary).duplicate(true)
	wp["level"] = 60
	WorldPeople._learn(wp)
	var a = WorldPeople.arch_of(wp)
	a.erase("world_person")
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = c + Vector3(0, 0, -1.0)
	e.home = e.global_position
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40.0
	cam.current = true
	var tag = OS.get_environment("TAG") if OS.get_environment("TAG") != "" else "p"
	e.hp = e.max_hp * 20.0
	e.max_hp = e.hp
	e.blind_t = 30.0
	e.dodge_cd = 30.0
	e.sub_bars = 0.0
	e.guard_bar = 0.0
	e.skill = 0.3
	e.facing = PI
	pl.combat.lock_target = e
	await get_tree().create_timer(1.0).timeout
	pl.global_position = Vector3(c.x, c.y, c.z + float(OS.get_environment("HD") if OS.get_environment("HD") != "" else "0.9"))
	var hd0 := float(OS.get_environment("HD") if OS.get_environment("HD") != "" else "0.9")
	e.global_position = Vector3(c.x, Game.ground_height(c.x, c.z - hd0) + 0.1, c.z - hd0)
	e.velocity = Vector3.ZERO
	e.set_physics_process(false)
	pl.velocity = Vector3.ZERO
	cam.global_position = (pl.global_position + e.global_position) * 0.5 + Vector3.UP * 1.25 + Vector3.RIGHT * 4.4
	cam.look_at((pl.global_position + e.global_position) * 0.5 + Vector3.UP * 0.95)
	await get_tree().create_timer(0.3).timeout
	print("TP bas mesafe %.2f" % pl.global_position.distance_to(e.global_position))
	var t := 0.0
	var fr := 0
	var last := ""
	var ftrack := OS.get_environment("DBGF") != ""
	if OS.get_environment("WID") != "":
		pl.combat.dbg_wid = OS.get_environment("WID")
	while t < 4.6:
		if ftrack:
			for _q in 3:
				await get_tree().physics_frame
				var bmf = pl.model.overlay._bm
				if bmf != null and bmf.eff_w.has("ankL"):
					var al: Vector3 = bmf.eff_w["ankL"]
					var ar: Vector3 = bmf.eff_w["ankR"]
					print("FT %.3f %d %s %.3f %.3f %.3f %.3f %.3f %.3f %.2f" % [Time.get_ticks_msec() / 1000.0, pl.combat.step, pl.combat.action, al.x, al.y - pl.global_position.y, al.z, ar.x, ar.y - pl.global_position.y, ar.z, pl.global_position.distance_to(e.global_position)]); if OS.get_environment("DBGP") != "": print("PZ %.3f pl %.3f %.3f e %.3f %.3f %s" % [Time.get_ticks_msec() / 1000.0, pl.global_position.x, pl.global_position.z, e.global_position.x, e.global_position.z, str(e.get("state"))])
		else:
			await get_tree().create_timer(0.05).timeout
		t += 0.05
		e.blind_t = 1.0
		if OS.get_environment("EF") != "":
			var to_pl: Vector3 = pl.global_position - e.global_position
			e.facing = atan2(-to_pl.x, -to_pl.z) + deg_to_rad(float(OS.get_environment("EF")))
		if e.state == "idle":   # test rakibi devriye gezmesin (yerinde dursun); vurulunca savrulma serbest
			e.velocity.x = 0.0
			e.velocity.z = 0.0
			e.home = e.global_position
			e.set_physics_process(false)
		else:
			e.set_physics_process(true)
		e.sub_bars = 0.0
		e.dodge_cd = 5.0
		e.guard_bar = 0.0
		if t < float(OS.get_environment("ATK") if OS.get_environment("ATK") != "" else "4.0") and pl.combat.action in ["", "attack"]:
			pl.combat.attack()
		if OS.get_environment("BR") != "" and pl.combat.step >= 1:
			pl.combat.branch_hint = float(OS.get_environment("BR"))
		var key = "%d%s%d" % [pl.combat.step, pl.combat.branch, pl.combat.bstep]
		if OS.get_environment("DBGC") != "" and t < float(OS.get_environment("DBGC")):
			var ka0 = pl.model.overlay.key_anim
			var cp0 = Combat.contact_pt(pl.model, ka0)
			var fd = pl.face_dir()
			var rel = cp0 - pl.global_position if cp0 != Vector3.INF else Vector3.ZERO
			print("DC t=%.2f kt=%.2f gap %.2f stand %.2f uzuv-ileri %.2f uzuv-yan %.2f y %.2f rt %.2f bm_s %.2f yuz-rakip %.0f lunge %.1f hiz %.2f hit %.2f t %.2f | rakip durum %s hiz %.2f" % [t, pl.model.overlay.key_t, pl.global_position.distance_to(e.global_position) - e.radius - pl.radius, Combat.contact_stand(pl.model, ka0, pl.radius), rel.dot(fd), rel.dot(fd.cross(Vector3.UP)), rel.y, pl.model.overlay.rt_now.z, pl.model.overlay._bm._s if pl.model.overlay._bm else -1.0, rad_to_deg(fd.angle_to((e.global_position - pl.global_position) * Vector3(1, 0, 1))), float(pl.combat._combo(pl.combat.step).get("lunge", -1)), Vector2(pl.velocity.x, pl.velocity.z).length(), float(pl.combat._combo(pl.combat.step)["hit"]), pl.combat.t, str(e.get("state")), Vector2(e.velocity.x, e.velocity.z).length()])
		if pl.combat.did_hit and key != last:
			print("TP tepki %s" % str(e.model.overlay.key_anim.get("src", "-")).get_file() if e.model.overlay.key_t >= 0.0 else "TP tepki yok")
			print("TP t=%.2f adim %d dal %s/%d degdi=%s rakip can %.0f mesafe %.2f rakip y %.2f" % [t, pl.combat.step, pl.combat.branch, pl.combat.bstep, str(pl.combat.landed), e.hp, pl.global_position.distance_to(e.global_position), e.global_position.y - pl.global_position.y])
			last = key
			var ka = pl.model.overlay.key_anim
			var cp = Combat.contact_pt(pl.model, ka)
			if cp != Vector3.INF:
				var ax0 = Vector3(e.global_position.x, clampf(cp.y, e.global_position.y + e.radius, e.global_position.y + e.height - e.radius), e.global_position.z)
				print("TP   temas: uzuv %s govdeye %.0f cm (uzuv y %.2f)" % [ka.get("eff"), (cp.distance_to(ax0) - e.radius) * 100.0, cp.y - e.global_position.y])
		var mid: Vector3 = (pl.global_position + e.global_position) * 0.5 + Vector3.UP * 0.95
		var ax: Vector3 = (e.global_position - pl.global_position)
		ax.y = 0
		ax = ax.normalized()
		var sd: Vector3 = ax.cross(Vector3.UP)
		cam.global_position = mid + sd * 4.4 + Vector3.UP * 0.3
		cam.look_at(mid)
		if fr < 90:
			await RenderingServer.frame_post_draw
			var im = get_viewport().get_texture().get_image()
			var w = im.get_width()
			var h = im.get_height()
			im = im.get_region(Rect2i(int(w * 0.25), int(h * 0.1), int(w * 0.5), int(h * 0.85)))
			im.resize(640, int(640.0 * h * 0.85 / (w * 0.5)))
			im.save_jpg("D:/Naruto 3D Game/_tmp/bm/%s_0_%02d_0.jpg" % [tag, fr], 0.85)
			im.save_jpg("D:/Naruto 3D Game/_tmp/bm/%s_0_%02d_1.jpg" % [tag, fr], 0.85)
			fr += 1
	print("TP bitti rakip can kaybi %.0f" % (e.max_hp - e.hp))
	get_tree().quit()
