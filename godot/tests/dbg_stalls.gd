extends Node
## Köy yemek tezgâhları + ayakta yeme + arena kapısı + sözleşme salonu denetimi (2026-12-05).
## VID=köy. Çıktı: ST satırları, görüntüler main.shot (st_*): tezgâh önden / yandan / üstten, yeme kareleri (iki açı), arena kapısı.
var main: Node


func _cam(cam: Camera3D, p: Vector3, t: Vector3, nm: String) -> void:
	cam.global_position = p
	cam.look_at(t, Vector3.UP)
	cam.current = true
	await get_tree().create_timer(0.35).timeout
	await main.shot(nm)


func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "kumo"
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": vid, "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var v = Game.village(vid)
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var pl = main.player
	pl.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z))
	await get_tree().create_timer(float(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 25.0).timeout
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 3000.0
	get_tree().current_scene.add_child(cam)
	# --- tezgâhlar
	var its := []
	var seen := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "street_food" and String(it.get("vid", "")) == vid:
			its.append(it)
	print("ST %s tezgah=%d" % [vid, its.size()])
	var pick := []
	for it in its:
		var fd := String(it["food"])
		if not seen.has(fd):
			seen[fd] = true
			pick.append(it)
	print("ST yemekler=%s" % str(seen.keys()))
	var only := OS.get_environment("FOOD")
	for i in pick.size():
		var it: Dictionary = pick[i]
		var p: Vector3 = it["pos"]
		var sc: Vector3 = it.get("c", p)
		var fwd := Vector3(p.x - sc.x, 0, p.z - sc.z).normalized()
		var rgt := Vector3.UP.cross(fwd).normalized()
		pl.respawn(p + Vector3(0, 1, 0) + fwd * 30.0)
		await get_tree().create_timer(1.5).timeout
		pl.visible = false
		await _cam(cam, sc + fwd * 6.5 + rgt * 2.5 + Vector3.UP * 2.6, sc + Vector3.UP * 1.3, "st_%s_on" % it["food"])
		await _cam(cam, sc + fwd * 2.0 + rgt * 6.0 + Vector3.UP * 3.0, sc + Vector3.UP * 1.2, "st_%s_yan" % it["food"])
		await _cam(cam, sc + fwd * 1.9 + Vector3.UP * 2.3, sc + Vector3.UP * 1.0 - fwd * 0.1, "st_%s_ust" % it["food"])
	# --- yeme: istenen ya da ilk iki yemek
	var eat := []
	for it in pick:
		if only == "" or String(it["food"]) in only.split(","):
			eat.append(it)
	if only == "":
		eat = eat.slice(0, 2)
	for it in eat:
		var p: Vector3 = it["pos"]
		var sc: Vector3 = it.get("c", p)
		var fwd := Vector3(p.x - sc.x, 0, p.z - sc.z).normalized()
		pl.visible = true
		pl.respawn(p + fwd * 0.6 + Vector3(0, 1, 0))
		await get_tree().create_timer(1.5).timeout
		pl.facing = atan2(fwd.x, fwd.z)   # tezgâha sırtı dönük: yüz kameraya (müşteri tarafı)
		Game.profile["ryo"] = 999
		var food := String(it["food"])
		var hp0: float = pl.max_hp * 0.3
		pl.hp = hp0
		Progress._street_eat(food, 1)
		var ts := [0.5, 1.15, 1.45, 2.6, 3.3]
		var last := 0.0
		for k in ts.size():
			await get_tree().create_timer(float(ts[k]) - last).timeout
			last = float(ts[k])
			var hd: Vector3 = pl.global_position + Vector3.UP * 1.45
			var fd2: Vector3 = pl.face_dir()
			var rg := fd2.cross(Vector3.UP).normalized()
			await _cam(cam, hd + fd2 * 1.3 + rg * 0.55 + Vector3.UP * 0.1, hd - Vector3.UP * 0.15, "st_ye_%s_%d" % [food, k])
			if k == 2 or k == 3:
				await _cam(cam, hd + rg * 1.3 + fd2 * 0.35, hd - Vector3.UP * 0.15, "st_ye_%s_%dy" % [food, k])
		while pl.get_node_or_null("EatAnim"):
			await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(0.3).timeout
		print("ST yedi %s can %.0f -> %.0f / %.0f" % [food, hp0, pl.hp, pl.max_hp])
	# --- arena kapısı + sözleşme salonu
	var st: Dictionary = BuildVillageStory._sites(v)
	for it in Interact.items:
		if String(it.get("room", "")) == "contract_hall" and String(it.get("vid", "")) == vid:
			var hp2: Vector3 = it["pos"]
			for sk in st:
				var dd: float = Vector2(hp2.x, -hp2.z).distance_to(st[sk])
				if dd < float(BuildVillageStory.CLEAR.get(sk, 40.0)) + 12.0:
					print("ST HATA salon %s alaninda (%.0f m)" % [sk, dd])
			print("ST salon pos=%s" % hp2)
	if st.has("stadium") and OS.get_environment("NOARENA") == "":
		pl.visible = false
		var sp: Vector2 = st["stadium"]
		var ga := rad_to_deg(atan2(float(v["x"]) - sp.x, float(v["y"]) - sp.y)) + 180.0
		var gu := Vector2(sin(deg_to_rad(ga)), cos(deg_to_rad(ga)))
		var gs := Vector2(gu.y, -gu.x)
		var k2 := 0
		for e in [[150.0, 0.0, 45.0, 0.0], [100.0, 0.0, 3.0, 0.0], [110.0, 40.0, 14.0, 0.0], [72.0, 0.0, 2.5, 30.0], [20.0, 12.0, 4.0, 90.0]]:
			var cp: Vector2 = sp + gu * float(e[0]) + gs * float(e[1])
			var tp: Vector2 = sp + gu * float(e[3])
			var cw := Game.from_map(cp)
			var tw := Game.from_map(tp)
			pl.respawn(Vector3(cw.x, Game.terrain_height(cw.x, cw.z) + 1.0, cw.z))
			await get_tree().create_timer(1.5).timeout
			pl.visible = false
			cw.y = Game.terrain_height(cw.x, cw.z) + float(e[2])
			tw.y = Game.terrain_height(tw.x, tw.z) + 4.0
			await _cam(cam, cw, tw, "st_arena_%d" % k2)
			k2 += 1
	get_tree().quit()
