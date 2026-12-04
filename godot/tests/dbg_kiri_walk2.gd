extends Node
## Kiri ikinci geçiş (2026-12-05): dış kuşak görüntüleri (kiri_2x_*), uçtan uca yürüyüşler (arena içi, liman iskeleleri, teraslar,
## tuzla, balık havuzları) ve yürürken FPS. K2 satırları. ONLY=shots|walk
var main: Node
var c: Vector3
var pl
var fwd_sign := 1.0
var yaw_off := 0.0


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _wp(x: float, n: float, dy := 1.0) -> Vector3:
	var p := Vector3(c.x + x, 0, c.z - n)
	p.y = Game.ground_height(p.x, p.z) + dy
	return p


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 97, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "kiri", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null and main.get("loading"):
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	await main.fast_travel("kiri")
	await _w(6.0)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var v = Game.village("kiri")
	c = Game.from_map(Vector2(v["x"], v["y"]))
	pl = main.player
	var FL = load("res://scripts/world/kiri_b/farmland.gd")
	var HB = load("res://scripts/world/kiri_b/harbor.gd")
	print("K2 tarla ", FL.stats, " mezra ", FL.hamlets_dbg.size(), " iskele ", HB.piers_dbg.size())
	var only := OS.get_environment("ONLY")
	if only != "shots":
		await _calib()
		var routes: Array = [["arena_dogu_bati", Vector2(684, 42), Vector2(528, 37)], ["arena_saha_capraz", Vector2(548, 8), Vector2(606, 70)],
			["arena_saha_kg", Vector2(560, 80), Vector2(596, 0)]]
		var k := 0
		for pd in HB.piers_dbg:
			if k % 3 == 0 and routes.size() < 7:
				routes.append(["iskele_%d" % k, pd[0], pd[1]])
			k += 1
		if HB.piers_dbg.is_empty():
			for tt in [PI * 1.3, PI * 1.5, PI * 1.7]:
				var s0: Vector2 = HB.shore(tt, 0.0)
				var nr: Vector2 = (HB.shore(tt, 1.0) - s0).normalized()
				routes.append(["kiyi_%d" % int(tt * 100), s0 + nr * 6.0, s0 - nr * 30.0])
		routes.append(["teras_radyal", Builder.rot(0.0, 728.0, 262.0), Builder.rot(0.0, 866.0, 262.0)])
		routes.append(["teras_radyal2", Builder.rot(0.0, 728.0, 300.0), Builder.rot(0.0, 866.0, 300.0)])
		routes.append(["teras_teget", Builder.rot(0.0, 822.0, 230.0), Builder.rot(0.0, 822.0, 245.0)])
		routes.append(["tuz_radyal", Builder.rot(0.0, 728.0, 104.0), Builder.rot(0.0, 866.0, 104.0)])
		routes.append(["balik_radyal", Builder.rot(0.0, 728.0, 44.0), Builder.rot(0.0, 866.0, 44.0)])
		for r in routes:
			await _route(String(r[0]), r[1], r[2])
	if only != "walk":
		await _shots(FL)
	print("K2 bitti")
	get_tree().quit()


## yaw -> yürüyüş yönü eşlemesi: yaw 0 ve 90 ile kısa yürü
func _calib() -> void:
	var p0 := _wp(0, -70)
	var d := []
	for yv in [0.0, 90.0]:
		pl.respawn(p0)
		await _w(0.8)
		var s: Vector3 = pl.global_position
		pl.yaw = yv
		Input.action_press("forward")
		await _w(0.6)
		Input.action_release("forward")
		var e: Vector3 = pl.global_position - s
		d.append(Vector2(e.x, e.z).normalized())
	var a0 := atan2(d[0].x, d[0].y)
	var a90 := atan2(d[1].x, d[1].y)
	fwd_sign = 1.0 if wrapf(a90 - a0, -PI, PI) > 0.0 else -1.0
	yaw_off = a0
	print("K2 kalibrasyon yaw0=%s yaw90=%s isaret=%.0f" % [d[0], d[1], fwd_sign])


func _face(to: Vector3) -> void:
	var dv: Vector3 = to - pl.global_position
	var ang := atan2(dv.x, dv.z)
	pl.yaw = rad_to_deg(wrapf(ang - yaw_off, -PI, PI)) * fwd_sign


func _route(nm: String, a: Vector2, e: Vector2) -> void:
	var pa := _wp(a.x, a.y)
	var pe := _wp(e.x, e.y, 0.0)
	pl.respawn(pa)
	await _w(1.2)
	var total := Vector2(pe.x - pa.x, pe.z - pa.z).length()
	var tmax := total / 4.0 + 10.0
	var t := 0.0
	var best := total
	var last_best := total
	var stall := 0.0
	var jumps := 0
	var miny := 1e9
	var f0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_msec()
	Input.action_press("forward")
	while t < tmax:
		_face(pe)
		await _w(0.25)
		t += 0.25
		var q: Vector3 = pl.global_position
		miny = minf(miny, q.y - Game.terrain_height(q.x, q.z))
		var dd := Vector2(pe.x - q.x, pe.z - q.z).length()
		best = minf(best, dd)
		if dd < 3.0:
			break
		if last_best - best < 0.4:
			stall += 0.25
			if stall >= 1.0:
				var ev := InputEventAction.new()
				ev.action = "jump"
				ev.pressed = true
				Input.parse_input_event(ev)
				await _w(0.1)
				var ev2 := InputEventAction.new()
				ev2.action = "jump"
				ev2.pressed = false
				Input.parse_input_event(ev2)
				jumps += 1
				stall = 0.0
		else:
			stall = 0.0
		last_best = best
	Input.action_release("forward")
	var fps := (Engine.get_frames_drawn() - f0) * 1000.0 / maxf(1.0, float(Time.get_ticks_msec() - t0))
	var q2: Vector3 = pl.global_position
	print("K2 yol %s mesafe=%.0f kalan=%.1f %s ziplama=%d sure=%.1f en_alt=%.1f son=(%d,%d) FPS %.0f" % [nm, total, best,
		"VARDI" if best < 3.0 else "TAKILDI", jumps, t, miny, int(q2.x - c.x), int(c.z - q2.z), fps])


func _shots(FL) -> void:
	var cams: Array = []
	var P := func(r: float, a: float) -> Vector2:
		return Builder.rot(0.0, r, a)
	cams.append([P.call(640.0, 262.0), 48.0, P.call(820.0, 262.0), "celtik_genis"])
	cams.append([P.call(762.0, 250.0), 6.0, P.call(806.0, 257.0), "celtik_yakin"])
	cams.append([P.call(796.0, 285.0), 2.5, P.call(822.0, 292.0), "teras_rampa"])
	cams.append([P.call(690.0, 100.0), 38.0, P.call(830.0, 106.0), "tuz_genis"])
	cams.append([P.call(768.0, 96.0), 5.0, P.call(806.0, 103.0), "tuz_yakin"])
	cams.append([P.call(700.0, 40.0), 30.0, P.call(812.0, 46.0), "balik"])
	cams.append([P.call(770.0, 52.0), 4.0, P.call(800.0, 46.0), "balik_yakin"])
	cams.append([P.call(690.0, 164.0), 26.0, P.call(805.0, 160.0), "bahce"])
	if FL.hamlets_dbg.size() > 0:
		var h: Vector2 = FL.hamlets_dbg[0][0]
		var hd := h.normalized()
		cams.append([h - hd * 40.0 + Vector2(hd.y, -hd.x) * 12.0, 14.0, h, "mezra"])
	if FL.hamlets_dbg.size() > 2:
		var h2: Vector2 = FL.hamlets_dbg[2][0]
		var hd2 := h2.normalized()
		cams.append([h2 - hd2 * 36.0, 10.0, h2, "mezra2"])
	cams.append([Vector2(-60, 300), 50.0, Vector2(-40, 585), "liman"])
	cams.append([Vector2(-110, 400), 14.0, Vector2(-50, 540), "iskele"])
	cams.append([Vector2(-336, -120), 6.0, Vector2(-336, -57), "akademi"])
	cams.append([Vector2(610, 42), 12.0, Vector2(520, 36), "arena_ici"])
	cams.append([Vector2(120, 0), 120.0, Vector2(0, 0), "kus"])
	cams.append([Vector2(-520, -600), 90.0, Vector2(-700, -420), "kus_bati"])
	var cam := Camera3D.new()
	cam.far = 6000.0
	get_tree().current_scene.add_child(cam)
	Hud.show_game_hud(false)
	for e in cams:
		var a: Vector2 = e[0]
		var b: Vector2 = e[2]
		var p := Vector3(c.x + a.x, 0, c.z - a.y)
		var t := Vector3(c.x + b.x, 0, c.z - b.y)
		pl.respawn(Vector3(p.x, Game.ground_height(p.x, p.z) + 1.0, p.z))
		await _w(2.5)
		pl.visible = false
		p.y = Game.terrain_height(p.x, p.z) + float(e[1])
		t.y = Game.terrain_height(t.x, t.z) + 2.0
		cam.global_position = p
		cam.look_at(t, Vector3.UP)
		cam.current = true
		await _w(1.0)
		await main.shot("k2_%s" % e[3])
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		await _w(1.5)
		print("K2 fps %s %.1f" % [e[3], (Engine.get_frames_drawn() - f0) * 1000.0 / float(Time.get_ticks_msec() - t0)])
	cam.current = false
	pl.visible = true
