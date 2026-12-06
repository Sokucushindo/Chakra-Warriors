extends Node
## Hangi kare işlevi (_process / _physics_process) kare başına kaç ms yiyor? _tmp/instr.py ile sarılı koşulur.
## Her sahne: toplam işleyiş/fizik süresi + en pahalı 25 işlev (kare başı ort ms, tepe ms).
var main: Node
var pl: Player
var vp_rid: RID


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Hud.show_game_hud(true)
	pl = main.player
	vp_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	await _wait(3.0)
	Hud.close_dialog()
	# 2026-12-04'ten beri yeni oyun evin içinde başlar (iç mekân 1500 m yukarıda): ölçümden önce dışarı çık
	var t_in := Time.get_ticks_msec()
	while Interiors.inst and (Interiors.inst.busy or Interiors.inst.inside == "") and Time.get_ticks_msec() - t_in < 8000:
		await get_tree().process_frame
	if Interiors.inst and Interiors.inst.inside != "":
		print("PT ic mekandan cikiliyor: ", Interiors.inst.inside)
		await Interiors.inst.exit()
		await _wait(1.0)
	Hud.close_dialog()
	Game.world.env.weather_t = 999
	Game.profile["kd_wait"] = 99999.0
	if OS.get_environment("PT_MC") == "0":   # modeller ana iş parçacığında: parça ölçümü kilit çekişmesiz
		Game.settings["multicore"] = false
	if OS.get_environment("PT_LOD") != "":   # uzak model sadeleştirme eşiği denemesi
		get_viewport().mesh_lod_threshold = float(OS.get_environment("PT_LOD"))
		print("PT lod esigi ", get_viewport().mesh_lod_threshold)
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	var scen = [
		["pazar_oglen", c + Vector2(0, -60), 0.5, false],
		["konoha_sokak", c + Vector2(420, -380), 0.4, false],
		["orman", c + Vector2(0, -2600), 0.4, false],
		["yol_kosu", c + Vector2(0, -1650), 0.4, true],
	]
	var only = OS.get_environment("PT_ONLY")
	for s in scen:
		if only != "" and not String(s[0]) in only.split(","):
			continue
		Game.world.env.time_of_day = s[2]
		var p = Game.from_map(s[1])
		p.y = Game.ground_height(p.x, p.z) + 0.1
		pl.respawn(p)
		await _wait(5.0)
		print("PT yer ", s[0], " hedef=", p, " oyuncu=", pl.global_position, " kamera=", get_viewport().get_camera_3d().global_position, " far=", get_viewport().get_camera_3d().far, " zaman olcegi=", Engine.time_scale, " duraklama=", get_tree().paused)
		await _sample(s[0], 10.0, Vector3(0, 0, 19.0) if s[3] else Vector3.ZERO)
		if OS.get_environment("PT_GEO") == "1" and not s[3]:
			await _geo_breakdown(s[0])
	print("PT bitti")
	get_tree().quit()


func _sample(label: String, secs: float, move: Vector3) -> void:
	Prof.reset()
	var n := 0
	var t := 0.0
	var proc := 0.0
	var phys := 0.0
	var gpu := 0.0
	var calls := 0.0
	var prims := 0.0
	var calls_max := 0.0
	var prims_max := 0.0
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		pl.yaw += dt * 25.0
		if move != Vector3.ZERO:
			var np = pl.global_position + move * dt
			np.y = Game.ground_height(np.x, np.z)
			pl.global_position = np
			pl.velocity = Vector3.ZERO
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
		var c := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var pr := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		calls += c
		prims += pr
		calls_max = maxf(calls_max, c)
		prims_max = maxf(prims_max, pr)
		n += 1
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
	print("PT %s GPU %.2f ms/kare | draw call ort %d tepe %d | ucgen ort %dk tepe %dk | oyuncu %s ic=%s" % [label, gpu / n, int(calls / n), int(calls_max), int(prims / n / 1000.0), int(prims_max / 1000.0), str(pl.global_position.round()), Interiors.inst.inside if Interiors.inst else "-"])
	var tot := 0.0
	var arr := []
	for k in Prof.data:
		var a: float = Prof.data[k] / float(n) / 1000.0
		tot += a
		arr.append([a, k, Prof.peak[k] / 1000.0])
	arr.sort()
	arr.reverse()
	print("PT %s kare %.1f ms | islem %.2f | fizik %.2f | sarili toplam %.2f ms/kare" % [label, ms, proc / n, phys / n, tot])
	for e in arr.slice(0, 40):
		print("PT    %-40s %6.3f ms/kare  tepe %5.1f" % [e[1], e[0], e[2]])


## Çizim çağrısı / üçgen dökümü (PT_GEO=1): yalnız ölçüm, oyuna dokunmaz.
## 1) Gizleme farkı: dünyanın her ana kolu tek tek gizlenir, tam tur dönüşte ölçülen draw call / üçgen düşüşü (gölge geçişi dahil gerçek sayı).
## 2) Durağan döküm: görünür menzildeki her model yolu (2-3 düzey) altında toplanır: yüzey (≈draw call) ve LOD0 üçgen.
var _tri_cache := {}

func _spin_sample(secs: float) -> Vector2:
	var calls := 0.0
	var prims := 0.0
	var n := 0
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0):
		await get_tree().process_frame
		pl.yaw += get_process_delta_time() * 120.0
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		n += 1
	return Vector2(calls / n, prims / n)


func _geo_breakdown(label: String) -> void:
	var base := await _spin_sample(3.0)
	print("GEO %s TUR temel: draw call %d, ucgen %dk" % [label, int(base.x), int(base.y / 1000.0)])
	var cands := []
	for ch in Game.world.get_children():
		if ch is Node3D and ch.visible:
			cands.append(ch)
	for ch in main.get_children():
		if ch is Node3D and ch.visible and ch != Game.world:
			cands.append(ch)
	for ch in cands:
		if not is_instance_valid(ch):
			continue
		ch.visible = false
		await _wait(0.25)
		var r := await _spin_sample(3.0)
		if not is_instance_valid(ch):
			continue
		ch.visible = true
		var d := base - r
		if d.x > 5 or d.y > 20000:
			print("GEO %s GIZLE %-28s -%5d draw call  -%6dk ucgen" % [label, String(ch.name), int(d.x), int(d.y / 1000.0)])
	await _wait(0.25)
	# durağan döküm
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position
	var far := cam.far
	var groups := {}
	var root: Node = get_tree().current_scene
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var inst := 1
		if g is MeshInstance3D:
			mesh = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			mesh = g.multimesh.mesh
			inst = g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count
		if mesh == null or inst <= 0:
			continue
		var bb: AABB = g.global_transform * g.get_aabb()
		var q := cp.clamp(bb.position, bb.end)
		var dist := cp.distance_to(q)
		var vend: float = g.visibility_range_end
		if dist > far or (vend > 0.0 and dist > vend + g.visibility_range_end_margin):
			continue
		var surf := mesh.get_surface_count()
		var tri := _tris(mesh) * inst
		var shadow := surf if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		var path := String(root.get_path_to(g)).split("/")
		for depth in [2, 3, 4]:
			var key := "/".join(Array(path.slice(0, mini(depth, path.size() - 1))).map(func(x): return _clean(String(x))))
			key = "L%d %s" % [depth, key]
			var a: Array = groups.get(key, [0, 0, 0, 0])
			a[0] += surf; a[1] += tri; a[2] += shadow; a[3] += 1
			groups[key] = a
		# yaprak: ilk 3 düzey + modelin kendi adı (yapı / bitki türü)
		var lk := "L9 " + "/".join(Array(path.slice(0, mini(3, path.size() - 1))).map(func(x): return _clean(String(x)))) + " :: " + _clean(String(g.name)) + " [" + _clean(mesh.resource_name if mesh.resource_name != "" else mesh.get_class()) + "]"
		var b: Array = groups.get(lk, [0, 0, 0, 0])
		b[0] += surf; b[1] += tri; b[2] += shadow; b[3] += 1
		groups[lk] = b
	for depth in [2, 3, 9]:
		var arr := []
		for k in groups:
			if String(k).begins_with("L%d " % depth):
				arr.append([groups[k][0], k, groups[k][1], groups[k][2], groups[k][3]])
		arr.sort()
		arr.reverse()
		print("GEO %s DURAGAN duzey %d (yuzey sirasi):" % [label, depth])
		for e in arr.slice(0, 25 if depth == 9 else 12):
			print("GEO    %-90s yuzey %5d  golge %5d  ucgen %7dk  model %d" % [String(e[1]).substr(3), e[0], e[3], int(e[2] / 1000.0), e[4]])
		var tarr := []
		for e in arr:
			tarr.append([e[2], e[1], e[0]])
		tarr.sort()
		tarr.reverse()
		print("GEO %s DURAGAN duzey %d (ucgen sirasi):" % [label, depth])
		for e in tarr.slice(0, 20 if depth == 9 else 8):
			print("GEO    %-90s ucgen %7dk  yuzey %5d" % [String(e[1]).substr(3), int(e[0] / 1000.0), e[2]])


func _tris(m: Mesh) -> int:
	var id := m.get_rid()
	if _tri_cache.has(id):
		return _tri_cache[id]
	var t := 0
	if m is ArrayMesh:
		for s in m.get_surface_count():
			var il: int = m.surface_get_array_index_len(s)
			t += (il if il > 0 else m.surface_get_array_len(s)) / 3
	else:
		t = m.get_faces().size() / 3
	_tri_cache[id] = t
	return t


func _clean(s: String) -> String:
	var r := RegEx.create_from_string("[0-9@]+")
	return r.sub(s, "#", true)


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(s * 1000000.0):
		await get_tree().process_frame
