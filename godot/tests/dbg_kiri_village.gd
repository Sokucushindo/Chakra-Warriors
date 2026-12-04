extends Node
## Kiri elle 3B köy: kurulum + oyun işlevi (2026-12-05). NO_BAKE=1 ile koş (köy önbelleği kiri_b alt klasörünü saymıyor).
## KV satırları: köy istatistikleri, Kage locası, Mizukage kapısı gir/çık, pazar etkileşimi, yürüme (takılma), FPS; kv_*.png görüntüler.
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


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
	var c: Vector3 = Game.from_map(Vector2(v["x"], v["y"]))
	var pl = main.player
	if OS.get_environment("PROBE") != "":   # stadyum iç duvarı: çarpışma ve görsel karşılaştırması
		var sc := Vector3(c.x + 578.0, 0, c.z - 39.0)
		sc.y = Game.terrain_height(sc.x, sc.z)
		pl.respawn(sc + Vector3(0, 1, -40))
		await _w(3.0)
		var space = get_viewport().world_3d.direct_space_state
		for dd in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0)]:
			var o: Vector3 = sc + Vector3(0, 1.0, 0) + dd * 50.0
			var h = space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dd * 40.0))
			if h.is_empty():
				print("KV probe ", dd, " bos")
				continue
			var hp: Vector3 = h["position"]
			print("KV probe ", dd, " carpma r=%.2f y=%.2f %s" % [Vector2(hp.x - sc.x, hp.z - sc.z).length(), hp.y - sc.y, h["collider"].get_parent().name])
			var nvis := 0
			for mi in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
				var ab: AABB = mi.global_transform * mi.get_aabb()
				if ab.grow(0.5).has_point(hp):
					nvis += 1
					print("    gorsel ", mi.get_class(), " ", mi.name, "/", mi.get_parent().name, " gorunur=", mi.is_visible_in_tree(), " menzil=", mi.visibility_range_begin, "-", mi.visibility_range_end, " aabb=", ab)
			print("    gorsel sayisi ", nvis)
		get_tree().quit()
		return
	# --- Kage locası
	var kb = Stadium.kage_box("kiri")
	print("KV kage_box ", kb != null, " ", kb.global_position if kb else Vector3.ZERO, " koltuk ", kb.get_meta("seats").size() if kb else 0)
	# --- Mizukage kapısı
	var doors = Interact.items.filter(func(it): return String(it.get("kind", "")) == "enter" and Vector2(it["pos"].x - c.x, it["pos"].z - c.z).length() < 1000.0 and ("Mizukage" in String(it.get("label", "")) or "Hastanesi" in String(it.get("label", "")) or "Akademisi" in String(it.get("label", ""))))
	print("KV mizukage kapi sayisi ", doors.size())
	for it in doors:
		pl.global_position = it["pos"] + Vector3.UP * 0.3
		pl.velocity = Vector3.ZERO
		await _w(0.5)
		Interiors.inst.enter(it)
		await _w(2.0)
		for q in 20:
			if not Interiors.inst.busy:
				break
			await _w(0.5)
		Hud.close_dialog()
		await _w(0.5)
		var inside = Interiors.inst.inside
		Interiors.inst.exit()
		await _w(2.5)
		if Interiors.inst.inside != "":
			print("KV kapi cikis olmadi (", Interiors.inst.inside, ") -> abort")
			main._leave_interior()
			await _w(2.0)
		var p0: Vector3 = pl.global_position
		var moved := await _walk_test(pl, p0, 0.6)
		print("KV kapi %s oda=%s cikis=%s zeminde=%s hareket=%.1f" % [String(it.get("label", "")).substr(7, 22), inside, str(p0.snapped(Vector3.ONE * 0.1)), pl.is_on_floor(), moved])
	# --- gözetleme kulesi tepesi: platformda durabiliyor mu
	var lk = Interact.items.filter(func(it): return String(it.get("kind", "")) == "lookout" and Vector2(it["pos"].x - c.x, it["pos"].z - c.z).length() < 1000.0)
	for it in lk:
		pl.respawn(it["pos"] + Vector3(3.0, 1.5, 0.0))
		await _w(2.0)
		print("KV kule tepe y=%.1f hedef=%.1f zeminde=%s" % [pl.global_position.y, it["pos"].y, pl.is_on_floor()])
	# --- pazar
	var shops = Interact.items.filter(func(it): return String(it.get("kind", "")) == "shop_items" and Vector2(it["pos"].x - c.x, it["pos"].z - c.z).length() < 1000.0)
	print("KV pazar sayisi ", shops.size(), " ", shops.map(func(it): return String(it.get("label", ""))))
	for it in shops:
		pl.global_position = it["pos"] + Vector3.UP * 0.5
		await _w(1.0)
		var nr: Dictionary = Interact.nearest(pl.global_position)
		Progress.interact(it)
		await _w(0.6)
		print("KV pazar en_yakin=%s pencere=%s" % [String(nr.get("kind", "")), Hud.dialog_open() or _any_shop()])
		Hud.close_dialog()
		await _w(0.3)
	# --- yürüme: köyün farklı bölgelerinde 8 yönde koş, takılma ve düşme
	var spots := [Vector2(0, -70), Vector2(54, -150), Vector2(-150, 150), Vector2(200, -200), Vector2(-250, -250), Vector2(300, 250), Vector2(-400, 60),
		Vector2(450, -300), Vector2(578, 39), Vector2(540, 20), Vector2(0, 470), Vector2(-60, 700), Vector2(600, 400), Vector2(-500, -500), Vector2(780, 300), Vector2(-700, -300), Vector2(0, -800)]
	var stuck := 0
	for s in spots:
		var p := Vector3(c.x + s.x, 0, c.z - s.y)
		p.y = Game.ground_height(p.x, p.z) + 1.0
		pl.respawn(p)
		await _w(1.2)
		var p0: Vector3 = pl.global_position
		var mv := await _walk_test(pl, p0, 1.0)
		var bad: bool = mv < 2.0 or pl.global_position.y < Game.terrain_height(pl.global_position.x, pl.global_position.z) - 2.0
		if bad:
			stuck += 1
		print("KV yuru (%d,%d) y=%.1f hareket=%.1f %s" % [s.x, s.y, p0.y - c.y, mv, "TAKILDI" if bad else "ok"])
	print("KV yuru takilan=", stuck)
	# --- görüntüler + FPS (yerel x, n, yükseklik, bakış x, n)
	var cams := [[0, -260, 60, 0, 0, "merkez"], [210, -380, 40, 54, -150, "pazar"], [-60, 300, 50, -40, 585, "liman"], [120, 0, 120, 0, 0, "kus"],
		[700, -140, 45, 578, 39, "arena"], [620, 470, 50, 790, 300, "kusak"], [-600, -380, 50, -760, -520, "celtik"], [0, -760, 8, 0, -905, "kapi"],
		[30, -110, 3, 0, 0, "goz"], [-240, 140, 4, -120, 260, "sokak"],
		[-110, 400, 14, -50, 540, "iskele"], [-336, -120, 6, -336, -57, "akademi"], [639, -380, 22, 639, -322, "hastane"], [331, -380, 20, 331, -315, "kule"],
		[-510, -470, 8, -510, -422, "antrenman"], [0, -880, 6, 0, -960, "kapi_yakin"], [330, 440, 25, 397, 530, "tersane"], [60, -110, 2.5, 54, -150, "carsi_ici"]]
	if OS.get_environment("NOFOG") != "":
		for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			if we.environment:
				we.environment.fog_enabled = false
				we.environment.volumetric_fog_enabled = false
	var cam := Camera3D.new()
	cam.far = 6000.0
	get_tree().current_scene.add_child(cam)
	Hud.show_game_hud(false)
	for k in cams.size():
		var e: Array = cams[k]
		var p := Vector3(c.x + float(e[0]), 0, c.z - float(e[1]))
		var t := Vector3(c.x + float(e[3]), 0, c.z - float(e[4]))
		pl.respawn(Vector3(p.x, Game.ground_height(p.x, p.z) + 1.0, p.z))
		await _w(2.5)
		pl.visible = false
		p.y = Game.terrain_height(p.x, p.z) + float(e[2])
		t.y = Game.terrain_height(t.x, t.z) + 6.0
		cam.global_position = p
		cam.look_at(t, Vector3.UP)
		cam.current = true
		await _w(1.0)
		await main.shot("kv_%s" % e[5])
		var f0 := Engine.get_frames_drawn()
		var t0 := Time.get_ticks_msec()
		await _w(2.0)
		print("KV fps %s %.1f" % [e[5], (Engine.get_frames_drawn() - f0) * 1000.0 / float(Time.get_ticks_msec() - t0)])
	print("KV bitti")
	get_tree().quit()


func _any_shop() -> bool:
	for n in get_tree().root.find_children("*", "Control", true, false):
		if n.visible and ("Shop" in n.name or "shop" in n.name):
			return true
	return false


func _walk_test(pl, p0: Vector3, t: float) -> float:
	var moved := 0.0
	for dir in [0.0, 45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]:
		pl.yaw = dir
		Input.action_press("forward")
		await _w(t)
		Input.action_release("forward")
		moved = maxf(moved, pl.global_position.distance_to(p0))
		pl.global_position = p0
		pl.velocity = Vector3.ZERO
		await _w(0.1)
	return moved
