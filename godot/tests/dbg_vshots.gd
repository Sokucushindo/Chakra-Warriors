extends Node
## Köy serbest kamera (VID=köy, varsayılan konoha): CAMS="x,n,yükseklik,hx,hn;..." (köy yerel; kamera (x,n)'de zeminden yükseklikte, (hx,hn)'ye bakar)
var main: Node
const VL = preload("res://scripts/world/village_life.gd")
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": (OS.get_environment("VID") if OS.get_environment("VID") != "" else "konoha"), "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":   # yeni oyun evde başlar
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	Hud.show_game_hud(false)
	main.world.env.time_of_day = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	WorldDay.auto = false
	var v = Game.village(OS.get_environment("VID") if OS.get_environment("VID") != "" else "konoha")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	get_tree().current_scene.add_child(cam)
	var i = 0
	var specs = Array(OS.get_environment("CAMS").split(";", false))
	if OS.get_environment("STADGATE") != "":   # arena girişi: dışarıdan yüksek, kapı önü, tünel içi, sahadan kapıya
		var sp: Vector2 = LazyFx.g("BuildVillageStory")._sites(v)["stadium"]
		var so := sp - Vector2(float(v["x"]), float(v["y"]))
		var ga := rad_to_deg(atan2(float(v["x"]) - sp.x, float(v["y"]) - sp.y)) + 180.0
		var gu := Vector2(sin(deg_to_rad(ga)), cos(deg_to_rad(ga)))
		var gs := Vector2(gu.y, -gu.x)
		for e in [[150.0, 0.0, 45.0, 0.0], [40.0, 0.0, 3.0, 0.0], [110.0, 40.0, 14.0, 0.0], [72.0, 0.0, 2.5, 30.0], [20.0, 12.0, 4.0, 90.0]]:
			var cp: Vector2 = so + gu * float(e[0]) + gs * float(e[1])
			var tp: Vector2 = so + gu * float(e[3])
			specs.append("%f,%f,%f,%f,%f" % [cp.x, cp.y, float(e[2]), tp.x, tp.y])
	var npk = int(OS.get_environment("PARKS")) if OS.get_environment("PARKS") != "" else 0
	var pks: Array = CityLandscape.parks_by.get("konoha", [])
	for k in mini(npk, pks.size()):
		var pp: Vector2 = pks[(k * 7) % pks.size()]
		specs.append("%f,%f,7,%f,%f" % [pp.x - 22.0, pp.y - 22.0, pp.x, pp.y])
	print("KSHOT parks=%d" % pks.size())
	# ROADS=N: köy içi sokak noktaları (sokağın ortasında, sokak boyunca bakar); BENCH=N: park bankları
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	var nroad = int(OS.get_environment("ROADS")) if OS.get_environment("ROADS") != "" else 0
	var tries = 0
	while nroad > 0 and tries < 5000:
		tries += 1
		var rl: Dictionary = Game.roads[rng.randi() % Game.roads.size()]
		var pts: PackedVector2Array = rl["pts"]
		if pts.size() < 2:
			continue
		var k2 = rng.randi() % (pts.size() - 1)
		var m = pts[k2].lerp(pts[k2 + 1], 0.5)
		var lx = m.x - float(v["x"]); var ln = m.y - float(v["y"])
		if Vector2(lx, ln).length() > 900.0:
			continue
		var dd = (pts[k2 + 1] - pts[k2]).normalized() * 40.0
		specs.append("%f,%f,2.2,%f,%f" % [lx, ln, lx + dd.x, ln + dd.y])
		nroad -= 1
	var nb = int(OS.get_environment("BENCH")) if OS.get_environment("BENCH") != "" else 0
	var bs: Array = VL.sites.get("konoha", []).filter(func(e): return String(e.get("type", "")) == "bench")
	print("KSHOT bench=%d" % bs.size())
	for k in mini(nb, bs.size()):
		var be: Dictionary = bs[(k * 5) % bs.size()]
		var bp: Vector3 = be["pos"]
		var f = float(be.get("face", 0.0))
		var fd = Vector2(-sin(f), cos(f))   # bank -> park ortası (yerel x, n)
		var lx2 = bp.x - c.x; var ln2 = -(bp.z - c.z)
		specs.append("%f,%f,5,%f,%f" % [lx2 - fd.x * 6.0, ln2 - fd.y * 6.0, lx2 + fd.x * 9.0, ln2 + fd.y * 9.0])
	var nofog := OS.get_environment("NOFOG") != ""
	if OS.get_environment("WAIT") != "":   # köy akışla kurulurken bekle
		main.player.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z))
		await get_tree().create_timer(float(OS.get_environment("WAIT"))).timeout
	if OS.get_environment("SITES") != "":   # köy yapıları (akademi, kule, antrenman, hastane): güneyden eğik bakış
		var st: Dictionary = BuildVillageStory._sites(v)
		for kk in ["academy", "lookout", "training", "hospital"]:
			if st.has(kk):
				var sp: Vector2 = st[kk] - Vector2(v["x"], v["y"])
				specs.append("%f,%f,%f,%f,%f" % [sp.x + 14.0, sp.y - 42.0, 22.0 if kk != "lookout" else 40.0, sp.x, sp.y])
				if kk == "academy":   # avlu kapısı (güneyden alçak)
					specs.append("%f,%f,%f,%f,%f" % [sp.x + 8.0, sp.y - 80.0, 8.0, sp.x, sp.y - 40.0])
	if OS.get_environment("KBOX") != "":   # arena Kage locası: locadan sahaya + sahadan locaya
		var kb = Stadium.kage_box(String(v["id"]))
		print("KSHOT kage_box ", kb != null)
		if kb:
			var kp: Vector3 = kb.global_position
			var fc: Vector3 = kb.get_meta("face")
			var fl := kp + fc * 60.0
			specs.append("%f,%f,%f,%f,%f" % [fl.x - c.x, -(fl.z - c.z), 6.0, kp.x - c.x, -(kp.z - c.z)])
			var bk := kp - fc * 3.0 + Vector3(fc.z, 0, -fc.x) * 6.0
			specs.append("%f,%f,%f,%f,%f" % [bk.x - c.x, -(bk.z - c.z), kp.y - Game.terrain_height(bk.x, bk.z) + 3.0, fl.x - c.x, -(fl.z - c.z)])
	for spec in specs:
		var f = spec.split(",")
		var p = Vector3(c.x + float(f[0]), 0, c.z - float(f[1]))
		var t = Vector3(c.x + float(f[3]), 0, c.z - float(f[4]))
		main.player.respawn(Vector3(p.x, Game.terrain_height(p.x, p.z) + 1.0, p.z))
		await get_tree().create_timer(2.0).timeout
		main.player.visible = false
		p.y = Game.terrain_height(p.x, p.z) + float(f[2])
		t.y = Game.terrain_height(t.x, t.z) + (float(OS.get_environment("TY")) if OS.get_environment("TY") != "" else 4.0)
		cam.global_position = p
		cam.look_at(t, Vector3.UP)
		cam.current = true
		if nofog:   # test: sis / kum fırtınası kapalı (yapıları görmek için)
			for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
				if we.environment:
					we.environment.fog_enabled = false
					we.environment.volumetric_fog_enabled = false
		await get_tree().create_timer(0.5).timeout
		await main.shot("kc_%02d" % i)
		if OS.get_environment("FPS") != "":   # FPS=sn: bu kamerada ortalama kare hızı
			var f0 = Engine.get_frames_drawn(); var t0 = Time.get_ticks_msec()
			await get_tree().create_timer(float(OS.get_environment("FPS"))).timeout
			print("KFPS %d %.1f" % [i, (Engine.get_frames_drawn() - f0) * 1000.0 / float(Time.get_ticks_msec() - t0)])
		i += 1
	get_tree().quit()
