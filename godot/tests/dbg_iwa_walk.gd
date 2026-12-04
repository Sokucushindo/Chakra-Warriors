extends Node
## Iwa yürüme testi (gerçek yürüyüş, ışınlama yok): ana kapıdan sokakla Tsuchikage zemin kapısına, oradan sarmal rampayla üst
## kapıya (y 50); Chūnin arenasında sahadan Kage locası koltuklarına (gerekirse zıplayarak). Her ara noktada takılma raporu.
var main: Node
var v: Dictionary
var c: Vector3


func _w(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _loc(p: Vector3) -> Vector3:
	return Vector3(p.x - c.x, p.y - float(v["base"]), -(p.z - c.z))


func _jump() -> void:
	var e := InputEventAction.new()
	e.action = "jump"
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var e2 := InputEventAction.new()
	e2.action = "jump"
	e2.pressed = false
	Input.parse_input_event(e2)


## Yerel (x, y, n) ara noktalarını sırayla yürü (q.z = n). Takılırsa (1.5 sn'de < 0.6 m) zıplar (may_jump); 4 takılmada durur.
func _route(tag: String, pts: Array, reach := 2.2, may_jump := true) -> bool:
	var pl = main.player
	var stuck_total := 0
	for i in pts.size():
		var q: Vector3 = pts[i]
		var t0 := Time.get_ticks_msec()
		var last: Vector3 = pl.global_position
		var lt := t0
		var stucks := 0
		while true:
			var lp := _loc(pl.global_position)
			var d := Vector2(q.x - lp.x, q.z - lp.z)
			if d.length() < reach:
				break
			var D := Vector3(d.x, 0, -d.y).normalized()
			pl.yaw = rad_to_deg(atan2(-D.x, -D.z))
			if Hud.dialog_open():   # yolda açılan konuşma (satıcı / köylü): oyuncu gibi kapatıp devam
				print("IWAW   yolda diyalog acildi @ %.0f,%.0f -> kapatildi" % [lp.x, lp.z])
				Hud.close_dialog()
			Input.action_press("forward")
			await get_tree().physics_frame
			if Time.get_ticks_msec() - lt > 1500:
				if pl.global_position.distance_to(last) < 0.6:
					stucks += 1
					stuck_total += 1
					if may_jump:
						await _jump()
				last = pl.global_position
				lt = Time.get_ticks_msec()
			if stucks >= 4 or Time.get_ticks_msec() - t0 > 150000:
				Input.action_release("forward")
				var e := _loc(pl.global_position)
				var fw := Vector3(-sin(deg_to_rad(pl.yaw)), 0, -cos(deg_to_rad(pl.yaw)))
				print("IWAW   diyalog %s kilit %.1f hiz %s" % [str(Hud.dialog_open()), float(pl.input_locked), str(pl.velocity)])
				for hh in [0.05, 0.15, 0.3, 1.0, 1.8]:
					var o: Vector3 = pl.global_position + Vector3(0, hh, 0)
					var rq := PhysicsRayQueryParameters3D.create(o, o + fw * 3.0)
					rq.exclude = [pl.get_rid()]
					var hit: Dictionary = get_tree().current_scene.get_world_3d().direct_space_state.intersect_ray(rq)
					if not hit.is_empty():
						var hp := _loc(hit["position"])
						print("IWAW   engel h%.1f: %s @ %.1f,%.1f y%.1f normal %s" % [hh, str(hit["collider"].name if hit["collider"] else "?"), hp.x, hp.z, hp.y, str(hit["normal"])])
				print("IWAW %s TAKILDI nokta %d/%d hedef %.0f,%.0f y%.1f  konum %.1f,%.1f y%.1f" % [tag, i, pts.size(), q.x, q.z, q.y, e.x, e.z, e.y])
				return false
	Input.action_release("forward")
	var e := _loc(pl.global_position)
	print("IWAW %s TAMAM son konum %.1f,%.1f y%.1f (takilma %d)" % [tag, e.x, e.z, e.y, stuck_total])
	return true


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "iwa", "element": "doton", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.5, 0.3, 0.2), "eye": Color(0.2, 0.2, 0.2), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	v = Game.village("iwa")
	c = Game.from_map(Vector2(v["x"], v["y"]))
	var vs = get_tree().current_scene.find_child("VillageStream", true, false)
	if vs != null:
		var rec = vs.request("iwa")
		var t := 0.0
		while not rec.get("done", false) and t < 240.0:
			await _w(0.5)
			t += 0.5
	await _w(3.0)
	var pl = main.player
	# --- 1) ana kapı yolu: köy surunu (r ~1045) geçen yol; surun hemen içinden (r 1000) merkeze doğru
	var best: Array = []
	var bestr := 0.0
	for rd in Game.roads:
		var pts: Array = []
		for p2 in rd["pts"]:
			pts.append(Vector2(p2.x - c.x, p2.y + c.z))
		var rmax := 0.0
		var rmin := 1e9
		for l in pts:
			if l.length() < 1250.0:
				rmax = maxf(rmax, l.length())
			rmin = minf(rmin, l.length())
		if rmax > 1030.0 and rmin < 500.0 and rmax > bestr:
			bestr = rmax
			best = pts
	if best.is_empty():
		print("IWAW kapi yolu bulunamadi")
	else:
		if (best[0] as Vector2).length() < (best[best.size() - 1] as Vector2).length():
			best.reverse()
		var route: Array = []
		var st: Vector2 = best[0]
		for k in best.size() - 1:
			var A: Vector2 = best[k]
			var B: Vector2 = best[k + 1]
			if A.length() >= 1000.0 and B.length() < 1000.0:
				var tt := (A.length() - 1000.0) / maxf(0.1, A.length() - B.length())
				st = A.lerp(B, tt)
			if B.length() < 1000.0 and B.length() > 120.0:
				route.append(Vector3(B.x, 0, B.y))
		print("IWAW kapi yolu: %d nokta, giris %.0f,%.0f" % [route.size(), st.x, st.y])
		pl.respawn(Vector3(c.x + st.x, Game.terrain_height(c.x + st.x, c.z - st.y) + 1.0, c.z - st.y))
		await _w(1.5)
		route.append(Vector3(0, 0, -110.0))
		route.append(Vector3(0, 0, -72.0))
		var ok := await _route("kapi->tsuchikage_zemin", route, 3.0)
		if ok:
			var e := _loc(pl.global_position)
			print("IWAW zemin kapisina uzaklik %.1f m" % Vector2(e.x, e.z + 68.0).length())
	# --- 2) rampa: rampa başından boyunca üst kapıya
	var ramp: Array = load("res://scripts/world/iwa_b/village.gd").dbg_ramp
	print("IWAW rampa noktasi %d" % ramp.size())
	if ramp.size() > 10:
		var r0: Vector3 = ramp[0]
		var rpts: Array = [Vector3(r0.x * 1.15, 0, r0.z * 1.15)]
		for k in range(0, ramp.size(), 3):
			rpts.append(ramp[k])
		rpts.append(ramp[ramp.size() - 1])
		rpts.append(Vector3(0, 50, -36.0))
		var sp := Vector2(r0.x * 1.3, r0.z * 1.3)
		pl.respawn(Vector3(c.x + sp.x, Game.terrain_height(c.x + sp.x, c.z - sp.y) + 1.0, c.z - sp.y))
		await _w(1.5)
		await _route("rampa->ust_kapi", rpts, 2.5, false)
		var e := _loc(pl.global_position)
		print("IWAW ust kapiya uzaklik %.1f m, yukseklik %.1f" % [Vector2(e.x, e.z + 34.0).length(), e.y])
	# --- 3) arena: sahadan Kage locası koltuğuna
	var kb = Stadium.kage_box("iwa")
	if kb == null:
		print("IWAW kage_box YOK")
	else:
		var seats: Array = kb.get_meta("seats")
		var s0: Vector3 = _loc(seats[0])
		var kc: Vector3 = _loc(kb.global_position)
		var sc := Vector3(-370.0, 0, -152.0)   # saha merkezi (köy yereli)
		var u := Vector2(kc.x - sc.x, kc.z - sc.z).normalized()
		pl.respawn(Vector3(c.x + sc.x, Game.terrain_height(c.x + sc.x, c.z - sc.z) + 1.0, c.z - sc.z))
		await _w(1.5)
		var apts: Array = [Vector3(sc.x + u.x * 50.0 + u.y * 14.0, 0, sc.z + u.y * 50.0 - u.x * 14.0)]
		for t in 7:   # basamaklardan yukarı (yan dilimden)
			var rr := 58.0 + 2.4 + t * 2.4
			apts.append(Vector3(sc.x + u.x * rr + u.y * 14.0, 0, sc.z + u.y * rr - u.x * 14.0))
		apts.append(Vector3(sc.x + u.x * 72.0 + u.y * 6.0, 0, sc.z + u.y * 72.0 - u.x * 6.0))
		apts.append(s0)
		await _route("arena->kage_koltuk", apts, 1.6, true)
		var e := _loc(pl.global_position)
		print("IWAW koltuga uzaklik %.1f m (koltuk y%.1f, oyuncu y%.1f)" % [Vector2(e.x - s0.x, e.z - s0.z).length(), s0.y, e.y])
	get_tree().quit()
