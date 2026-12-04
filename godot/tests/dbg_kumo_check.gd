extends Node
## Kumo elle köy denetimi (2026-12-05): yürüyüş (sokak, pazar, kapı yolu, meydan), Raikage merdiveni / zirve / kapıları,
## dükkân + ev kapıları (Interact.nearest), mesa güverteleri, arena Kage locası. Çıktı satırları "KUMOC ...".
## SHOTS=1: kontrol görüntüleri (kk_NN.png)
var main: Node
const KV = preload("res://scripts/world/kumo_b/village.gd")
var v: Dictionary
var c: Vector3


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _wp(x: float, n: float, y := -1.0) -> Vector3:
	var p := Vector3(c.x + x, 0, c.z - n)
	p.y = (Game.terrain_height(p.x, p.z) if y < 0.0 else float(v["base"]) + y)
	return p


## (x, n) yerelden açı (derece, yerel) yönünde sec saniye yürü; dönüş: [kat edilen yatay yol, son konum]
func _walk(from: Vector3, ang: float, sec: float) -> Array:
	var pl = main.player
	pl.respawn(from + Vector3(0, 1.0, 0))
	await _w(1.2)
	var st: Vector3 = pl.global_position
	var D := Vector3(sin(deg_to_rad(ang)), 0, -cos(deg_to_rad(ang)))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		pl.yaw = rad_to_deg(atan2(-D.x, -D.z))
		Input.action_press("forward")
		await get_tree().physics_frame
	Input.action_release("forward")
	await _w(0.3)
	var e: Vector3 = pl.global_position
	return [Vector2(e.x - st.x, e.z - st.z).dot(Vector2(D.x, D.z)), e]


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "kumo", "element": "raiton", "hair_style": "diken", "hair": Color(0.85, 0.85, 0.82), "top": Color(0.3, 0.4, 0.6), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.7, 0.55, 0.42), "age": "adult"}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	v = Game.village("kumo")
	c = Game.from_map(Vector2(v["x"], v["y"]))
	var pl = main.player
	# --- kapılar / dükkânlar
	var doors := 0
	for it in Interact.items:
		var p: Vector3 = it["pos"]
		var m = Game.to_map(p)
		if m.distance_to(Vector2(v["x"], v["y"])) > 1200.0:
			continue
		if String(it.get("kind", "")) != "enter":
			continue
		doors += 1
		var lx: float = m.x - float(v["x"])
		var ln: float = m.y - float(v["y"])
		pl.respawn(p + Vector3(0, 1.0, 0))
		await _w(0.8)
		var nr: Dictionary = Interact.nearest(pl.global_position)
		var ok := not nr.is_empty() and String(nr.get("room", "")) == String(it.get("room", ""))
		var dy: float = pl.global_position.y - p.y
		print("KUMOC kapi %s room=%s (%d,%d) y=%.1f oyuncu_dy=%.1f nearest=%s" % ["OK" if ok and absf(dy) < 2.0 else "HATA", String(it.get("room", "")), int(lx), int(ln), p.y - float(v["base"]), dy, String(nr.get("room", "-"))])
		# kapıdan dışarı 4 sn yürü (sokağa çıkabiliyor mu)
		var out: Vector3 = it.get("out", p)
		var od := Vector2(out.x - p.x, -(out.z - p.z))
		var oa := rad_to_deg(atan2(lx, ln)) + 180.0
		if od.length() > 0.5:
			oa = rad_to_deg(atan2(od.x, od.y))
		if p.y - float(v["base"]) < 5.0:
			# dükkân kapısı: kapıdan uzağa, yola doğru (kapı noktası binanın önü; binanın tersine yürü)
			var r := await _walk(p, _door_out(p), 3.0)
			print("KUMOC kapi_cikis room=%s yol=%.1f m" % [String(it.get("room", "")), float(r[0])])
	print("KUMOC kapi_sayisi %d" % doors)
	# --- yürüyüşler (yerel nokta, açı, süre)
	var walks := [
		["kapi_yolu_1", Vector2(-160, -116), 234.0, 6.0], ["kapi_yolu_2", Vector2(-190, 60), 287.5, 6.0],
		["meydan", Vector2(0, -110), 0.0, 4.0], ["halka_sokak", Vector2(455, 0), 180.0, 5.0],
		["pazar_tezgah", Vector2(-300, -217), 234.0, 6.0], ["demirhane", Vector2(200, 8), 88.0, 6.0],
		["sehir_disi", Vector2(-600, -434), 234.0, 6.0],
	]
	for wk in walks:
		var q: Vector2 = wk[1]
		var r2 := await _walk(_wp(q.x, q.y), float(wk[2]), float(wk[3]))
		print("KUMOC yuru %s yol=%.1f m (beklenen ~%.0f) son_y=%.1f" % [wk[0], float(r2[0]), float(wk[3]) * 6.0, (r2[1] as Vector3).y - float(v["base"])])
	# --- Raikage sarmal merdiveni: basamakların üstünde durulur mu (her 20 basamakta)
	for s in range(5, 140, 20):
		var t := float(s) / 140.0
		var y := t * 250.0
		var rr := 60.0 * (1.0 - 0.28 * pow(t, 1.3)) + 6.5
		var a := t * 360.0 * 4.0
		var o := Builder.rot(0, rr, a)
		var sp := _wp(o.x, o.y, y + 0.3)
		pl.respawn(sp + Vector3(0, 0.8, 0))
		await _w(1.0)
		print("KUMOC basamak %d y=%.1f oyuncu_y=%.1f %s" % [s, y + 0.3, pl.global_position.y - float(v["base"]), "OK" if absf(pl.global_position.y - sp.y) < 1.6 else "DUSTU"])
	# basamaktan yukarı yürüyüş (merdiven yönünde, 4 sn): yükseliyor mu
	for s0 in [20, 60, 100]:
		var sp0: Vector4 = KV._stair(s0)
		var st0 := _wp(sp0.x, sp0.z, sp0.y + 0.3)
		pl.respawn(st0 + Vector3(0, 0.8, 0))
		await _w(1.0)
		var y0: float = pl.global_position.y
		var stuck := 0
		for f in 300:
			var pp: Vector3 = pl.global_position
			var lxx := pp.x - c.x
			var lnn := -(pp.z - c.z)
			var tt := clampf((pp.y - float(v["base"])) / 250.0 + 1.2 / 140.0, 0.0, 1.0)
			var on := Builder.rot(0, 60.0 * (1.0 - 0.28 * pow(tt, 1.3)) + 6.5, tt * 1440.0)
			var D2 := Vector3(on.x - lxx, 0, -(on.y - lnn)).normalized()
			pl.yaw = rad_to_deg(atan2(-D2.x, -D2.z))
			Input.action_press("forward")
			await get_tree().physics_frame
			if f == 150:
				var sp := get_viewport().get_world_3d().direct_space_state
				for hy in [0.15, 0.5, 1.0]:
					var q := PhysicsRayQueryParameters3D.create(pp + Vector3(0, hy, 0), pp + Vector3(0, hy, 0) + D2 * 3.0)
					q.exclude = [pl.get_rid()]
					var hit := sp.intersect_ray(q)
					print("KUMOC mt s0=%d ray h=%.2f %s" % [s0, hy, ("yok" if hit.is_empty() else "%s d=%.2f n=%s" % [str(hit["collider"]), (hit["position"] as Vector3).distance_to(pp + Vector3(0, hy, 0)), str(hit["normal"])])])
		Input.action_release("forward")
		await _w(0.3)
		print("KUMOC merdiven_tirmanis s0=%d dy=%.1f m (5 sn)" % [s0, pl.global_position.y - y0])
	# son basamaktan zirve platformuna çıkış rampası
	var se: Vector4 = KV._stair(146)
	pl.respawn(_wp(se.x, se.z, se.y + 0.3) + Vector3(0, 0.8, 0))
	await _w(1.0)
	var rl := await _walk(_wp(se.x, se.z, se.y + 0.3), se.w + 180.0, 3.0)
	var le: Vector3 = rl[1]
	print("KUMOC zirve_rampasi son_y=%.1f r=%.1f %s" % [le.y - float(v["base"]), Vector2(le.x - c.x, le.z - c.z).length(), "OK" if le.y - float(v["base"]) > 260.0 else "HATA"])
	# --- zirve platformu ve yumurta bina kapısı
	pl.respawn(_wp(0, -24, 261.5) + Vector3(0, 1, 0))
	await _w(1.2)
	print("KUMOC zirve oyuncu_y=%.1f (261.5) nearest=%s" % [pl.global_position.y - float(v["base"]), String(Interact.nearest(pl.global_position).get("label", "-"))])
	var rz := await _walk(_wp(0, -28, 261.5), 0.0, 1.0)
	print("KUMOC zirve_kapiya_yuru yol=%.1f" % float(rz[0]))
	pl.respawn(_wp(0, -66) + Vector3(0, 1, 0))
	await _w(1.0)
	print("KUMOC taban_kapi nearest=%s" % String(Interact.nearest(pl.global_position).get("label", "-")))
	# --- mesa güverteleri
	var pi := 0
	for pr in KV.last_pillars:
		var pp2 := _wp(float(pr[0]), float(pr[1]), float(pr[3]) + 0.4)
		pl.respawn(pp2 + Vector3(0, 1.5, 0))
		await _w(1.0)
		print("KUMOC mesa %d (%d,%d) h=%.0f oyuncu_dy=%.1f" % [pi, int(pr[0]), int(pr[1]), float(pr[3]), pl.global_position.y - pp2.y])
		pi += 1
		if pi >= 6:
			break
	# --- arena
	var kb = Stadium.kage_box("kumo")
	print("KUMOC kage_box %s" % ("YOK" if kb == null else "%s seats=%d" % [str(kb.global_position), (kb.get_meta("seats", []) as Array).size()]))
	# --- asma köprüler: bir uçtan öbürüne yürü
	var bi := 0
	for br in KV.last_bridges:
		var a0: Vector3 = br[0]
		var a1: Vector3 = br[1]
		var L := Vector2(a1.x - a0.x, a1.z - a0.z).length()
		var dir := Vector2(a1.x - a0.x, a1.z - a0.z).normalized()
		var st := _wp(a0.x + dir.x * 1.5, a0.z + dir.y * 1.5, a0.y + 0.3)
		var rb := await _walk(st, rad_to_deg(atan2(dir.x, dir.y)), L / 9.0 + 1.0)
		var e: Vector3 = rb[1]
		print("KUMOC kopru %d L=%.0f yol=%.1f son_y=%.1f (uc y %.1f) %s" % [bi, L, float(rb[0]), e.y - float(v["base"]), a1.y, "OK" if float(rb[0]) > L - 6.0 and e.y - float(v["base"]) > minf(a0.y, a1.y) - 6.0 else "HATA"])
		bi += 1
		if bi >= 4:
			break
	# --- arena: giriş tünelinden sahaya, sahadan tribün merdiveni
	var sites0: Dictionary = BuildVillageStory._sites(v)
	var spc: Vector2 = sites0["stadium"]
	var kd := rad_to_deg(atan2(float(v["x"]) - spc.x, float(v["y"]) - spc.y))
	var ga := kd + 180.0
	var sl := Vector2(spc.x - float(v["x"]), spc.y - float(v["y"]))
	var gst := sl + Vector2(sin(deg_to_rad(ga)), cos(deg_to_rad(ga))) * 100.0
	var ra := await _walk(_wp(gst.x, gst.y), ga + 180.0, 7.0)
	var ae: Vector3 = ra[1]
	var ad := Vector2(ae.x - c.x - sl.x, -(ae.z - c.z) - sl.y).length()
	print("KUMOC arena_tunel yol=%.1f sahaya_uzaklik=%.1f %s" % [float(ra[0]), ad, "OK" if ad < 55.0 else "HATA"])
	for k in 8:
		var a2 := ga + 22.5 + 45.0 * k
		if absf(wrapf(a2 - kd, -180.0, 180.0)) < 14.0:
			continue
		var u2 := Vector2(sin(deg_to_rad(a2)), cos(deg_to_rad(a2)))
		var tg := Vector2(sin(deg_to_rad(a2 + 90.0)), cos(deg_to_rad(a2 + 90.0)))
		var s0p := sl + u2 * 57.4 - tg * 7.5
		var rs := await _walk(_wp(s0p.x, s0p.y), a2 + 90.0, 2.2)
		var se2: Vector3 = rs[1]
		print("KUMOC arena_merdiven a=%.0f son_y=%.1f %s" % [a2, se2.y - Game.terrain_height(se2.x, se2.z), "OK" if se2.y - Game.terrain_height(se2.x, se2.z) > 8.0 else "HATA"])
		break
	if OS.get_environment("FPS") != "":
		await _fps()
	if OS.get_environment("SHOTS") != "":
		await _shots(kb)
	get_tree().quit()


## Kapı noktasından en yakın yola doğru açı (yerel)
func _door_out(p: Vector3) -> float:
	var m = Game.to_map(p)
	var best := Vector2.ZERO
	var bd := 1e9
	for e in Game.road_segments_near(m, 80.0):
		var pts: PackedVector2Array = Game.roads[e.x]["pts"]
		var q := Geometry2D.get_closest_point_to_segment(m, pts[e.y], pts[e.y + 1])
		if q.distance_to(m) < bd:
			bd = q.distance_to(m)
			best = q
	if bd > 1e8:
		return 0.0
	var d: Vector2 = best - m
	return rad_to_deg(atan2(d.x, d.y))


func _shots(kb) -> void:
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 4000.0
	get_tree().current_scene.add_child(cam)
	var specs: Array = []
	if kb != null:
		var kp: Vector3 = kb.global_position
		var f: Vector3 = kb.get_meta("face")
		specs.append([kp + f * 70.0 + Vector3(0, 10, 0), kp])
		specs.append([kp - f * 60.0 + Vector3(40, 90, 0), kp + f * 60.0])
		specs.append([kp + f * 150.0 + Vector3(60, 25, 0), kp + f * 60.0])
	var sites: Dictionary = BuildVillageStory._sites(v)
	for k in ["academy", "training", "lookout", "hospital"]:
		var sp2: Vector2 = sites[k]
		var w2 := Game.from_map(sp2)
		var gy := Game.terrain_height(w2.x, w2.z)
		var hh := 55.0 if k == "lookout" else 14.0
		var dd := 60.0 if k == "lookout" else 34.0
		print("KUMOC site %s (%d,%d)" % [k, int(sp2.x - float(v["x"])), int(sp2.y - float(v["y"]))])
		specs.append([Vector3(w2.x + dd * 0.5, gy + hh, w2.z + dd), Vector3(w2.x, gy + (30.0 if k == "lookout" else 4.0), w2.z)])
	for e in OS.get_environment("CAMS").split(";", false):
		var g = e.split(",")
		specs.append([Vector3(c.x + float(g[0]), float(v["base"]) + float(g[1]), c.z - float(g[2])), Vector3(c.x + float(g[3]), float(v["base"]) + float(g[4]), c.z - float(g[5]))])
	var i := 0
	for sp in specs:
		main.player.respawn((sp[0] as Vector3) + Vector3(0, 2, 0))
		await _w(1.5)
		main.player.visible = false
		cam.global_position = sp[0]
		cam.look_at(sp[1], Vector3.UP)
		cam.current = true
		await _w(0.6)
		await main.shot("kk_%02d" % i)
		i += 1


func _fps() -> void:
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	for spec in [[Vector2(-160, -116), 234.0, "kapi_yolu"], [Vector2(300, 60), 270.0, "sokak"], [Vector2(-60, -100), 0.0, "meydan_raikage"]]:
		var p: Vector3 = _wp(spec[0].x, spec[0].y)
		main.player.respawn(p + Vector3(0, 1, 0))
		var D := Vector3(sin(deg_to_rad(float(spec[1]))), 0, -cos(deg_to_rad(float(spec[1]))))
		main.player.yaw = rad_to_deg(atan2(-D.x, -D.z))
		await _w(3.0)
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		await _w(4.0)
		print("KUMOC FPS %s %.1f" % [spec[2], (Engine.get_frames_drawn() - f0) * 1000.0 / float(Time.get_ticks_msec() - t0)])
