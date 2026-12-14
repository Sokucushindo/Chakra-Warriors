extends Node
## Çim / yaprak yaması A/B (ChatGPT GRAPHICS 3/4): aynı kamera, eski / yeni çim + yaprak gölgelendiricisi; çayır, orman, öğle / akşam / gece.
## Ayrıca çim ayarına göre çizilen tutam sayısı ve FPS. Satırlar "GAB".
var main: Node
var cam: Camera3D
var GN: Shader
var GO: Shader
var LN: Shader
var LO: Shader


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _fps(sec: float) -> float:
	var n := 0
	var t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await get_tree().process_frame
		n += 1
	return n / ((Time.get_ticks_msec() - t0) / 1000.0)


func _mats(n: Node, out: Array) -> void:
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		if gi.material_override is ShaderMaterial:
			out.append(gi.material_override)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				for m in [mi.get_surface_override_material(i), mi.mesh.surface_get_material(i)]:
					if m is ShaderMaterial:
						out.append(m)
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mesh = (n as MultiMeshInstance3D).multimesh.mesh
			for i in mesh.get_surface_count():
				if mesh.surface_get_material(i) is ShaderMaterial:
					out.append(mesh.surface_get_material(i))
	for c in n.get_children():
		_mats(c, out)


func _swap(old: bool) -> int:
	var ms = []
	_mats(get_tree().current_scene, ms)
	var k := 0
	for m in ms:
		if m.shader == GN or m.shader == GO:
			m.shader = GO if old else GN
			k += 1
		elif m.shader == LN or m.shader == LO:
			m.shader = LO if old else LN
			k += 1
	var g = Game.world.get_node_or_null("Grass")
	if g:
		g.multimesh.visible_instance_count = -1 if old else g._draw_counts[3]
	return k


func _pair(tag: String, at: Vector3, from: Vector3, fps := false) -> void:
	cam.global_position = from
	cam.look_at(at, Vector3.UP)
	cam.current = true
	for v in [["eski", true], ["yeni", false]]:
		var k = _swap(v[1])
		await _wait(0.8)
		await RenderingServer.frame_post_draw
		await main.shot("gab_%s_%s" % [tag, v[0]])
		if fps:
			print("GAB %s %s malzeme=%d fps=%.1f" % [tag, v[0], k, await _fps(3.0)])


func _ready() -> void:
	await get_tree().process_frame
	GN = load("res://shaders/grass.gdshader")
	GO = load("res://tests/_grass_old.gdshader")
	LN = load("res://shaders/anime_leaf.gdshader")
	LO = load("res://tests/_leaf_old.gdshader")
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33),
		"bottom": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _wait(3.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	WorldDay.auto = false
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
		await _wait(2.0)
	print("GAB oyuncu=", pl.global_position)
	pl.max_hp = 99999.0; pl.hp = 99999.0
	cam = Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var g = Game.world.get_node("Grass")
	print("GAB tutam az=%d orta=%d cok=%d toplam=%d" % [g._draw_counts[1], g._draw_counts[2], g._draw_counts[3], g.multimesh.instance_count])
	# köy dışında çayır + orman: Konoha merkezinden dışarı, biyom 7 (çimen) / 2 (orman) arayan halka
	var c0 := Vector3.ZERO
	for v in Game.world_info["villages"]:
		if String(v["id"]) == "konoha":
			c0 = Vector3(float(v["x"]), 0.0, -float(v["y"]))
	var town := c0 + Vector3(60, 0, 40)
	var meadow = null
	var forest = null
	for r in range(900, 3200, 70):
		for a in 24:
			var q = c0 + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * r
			var b = Game.biome_at(q.x, q.z) if Game.has_method("biome_at") else -1
			if Game.terrain_height(q.x, q.z) > 400.0 or Game.terrain_height(q.x, q.z) < 2.0:
				continue
			if meadow == null and b in [7, 6, 4]:
				meadow = q
			if forest == null and b == 2:
				forest = q
	print("GAB cayir=", meadow, " orman=", forest)
	for tod in [["ogle", 0.42], ["aksam", 0.74], ["gece", 0.93]]:
		Game.world.env.time_of_day = tod[1]
		for spot in [["cayir", meadow], ["orman", forest], ["koy", town]]:
			if spot[1] == null:
				continue
			var p: Vector3 = spot[1]
			p.y = Game.terrain_height(p.x, p.z)
			pl.respawn(p + Vector3(0, 0.5, 0))
			await _wait(4.0)
			print("GAB %s oyuncu=%s cim=%s" % [spot[0], pl.global_position, g.global_position])
			var fw = Vector3(1, 0, 0.3).normalized()
			var at = p + fw * 10.0
			at.y = Game.terrain_height(at.x, at.z) + 1.0
			await _pair("%s_%s" % [spot[0], tod[0]], at, p - fw * 2.0 + Vector3(0, 1.3, 0), tod[0] == "ogle")
			var at2 = p + fw * 30.0
			at2.y = Game.terrain_height(at2.x, at2.z) + 6.0
			await _pair("%s_%s_uzak" % [spot[0], tod[0]], at2, p - fw * 6.0 + Vector3(0, 7.0, 0))
	# çim ayarı değişimi: Az / Orta / Çok, oyun içi yoldan
	Game.world.env.time_of_day = 0.42
	for lv in [1, 2, 3, 0, 3]:
		Game.settings["grass"] = lv
		Game.apply_graphics()
		await _wait(0.5)
		print("GAB ayar=%d gorunur=%s cizilen=%d yaricap=%.0f fps=%.1f" % [lv, g.visible, g.multimesh.visible_instance_count, float(g.mat.get_shader_parameter("radius")), await _fps(2.0)])
	print("GAB BITTI")
	get_tree().quit()
