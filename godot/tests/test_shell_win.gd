extends Node
## Uzak kabuk pencereleri: menü açıları + 120 m geçişi görüntüleri, çizim çağrısı dağılımı, kare hızı, yakında detay kaybı sayımı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _measure(tag: String) -> Array:
	await _w(0.6)
	var t0 := Time.get_ticks_usec()
	var n := 0
	var dr := 0.0
	var pr := 0.0
	while Time.get_ticks_usec() - t0 < 2000000:
		await get_tree().process_frame
		n += 1
		dr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print("SW %s: %.0f fps (%.1f ms, gpu %.1f) | cizim %.0f | ucgen %.2f M" % [tag, 1000.0 / ms, ms, gpu, dr / n, pr / n / 1e6])
	return [dr / n, pr / n]


## düğümleri kamera katmanından çıkar (visibility_parent ilişkisi bozulmaz), farkı yaz
func _breakdown(tag: String, groups: Dictionary) -> void:
	var base: Array = await _measure(tag + " TOPLAM")
	for g in groups:
		var old := []
		for n in groups[g]:
			if is_instance_valid(n):
				old.append([n, n.layers])
				n.layers = 0
		var r: Array = await _measure("%s -%s" % [tag, g])
		print("SWD %s | %s | dugum %d | cizim %.0f | ucgen %.2f M" % [tag, g, old.size(), base[0] - r[0], (base[1] - r[1]) / 1e6])
		for o in old:
			o[0].layers = o[1]


func _flag(m, p: String) -> bool:
	return m is ShaderMaterial and m.get_shader_parameter(p) == true


func _groups() -> Dictionary:
	var gr := {"ev_detay": [], "ev_yakin_duvar_cati": [], "ev_uzak_kabuk": [], "yapi_TIERS": [], "agac_hazir_model": [], "konoha_diger": [], "konoha_disi_arazi_bitki": []}
	var k: Node = main.world.get_node("Sites/Konoha")
	var inside := {}
	for n in k.find_children("*", "GeometryInstance3D", true, false):
		inside[n] = true
		var key := "konoha_diger"
		if n is MeshInstance3D and _flag(n.material_override, "roof_by_uv"):
			key = "ev_uzak_kabuk"
		elif n is MultiMeshInstance3D and n.material_override is ShaderMaterial:
			key = "ev_yakin_duvar_cati" if not n.visibility_parent.is_empty() else "ev_detay"
		elif n is MultiMeshInstance3D:
			key = "agac_hazir_model"
		elif n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() == 1 and n.mesh.surface_get_material(0) is ShaderMaterial and String(n.mesh.surface_get_material(0).shader.resource_path).ends_with("toon.gdshader"):
			key = "yapi_TIERS"
		gr[key].append(n)
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not inside.has(n):
			gr["konoha_disi_arazi_bitki"].append(n)
	return gr


func _menu_cam(a: float) -> void:
	main.menu_t = a
	main.menu_cam.current = true


func _ready() -> void:
	await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	while Builder.dressing > 0 or Builder.resting > 0:
		await _w(1.0)
	await _w(6.0)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(2560, 1380))
	await _w(2.0)
	print("SW view=", Game.settings["view"], " win=", get_window().size)
	var gr := _groups()
	main.mode = "menu"
	main._menu_view(true)
	var angles := [0.3, 2.4, 4.5]
	for i in angles.size():
		_menu_cam(angles[i])
		await _w(3.0)
		await main.shot("sw_menu%d" % i)
		# yakınlaştırılmış kare: uzak kabuk pencereleri seçiliyor mu
		main.menu_cam.fov = 22.0
		await _w(0.5)
		await main.shot("sw_menu%d_zoom" % i)
		main.menu_cam.fov = 75.0
	_menu_cam(0.3)
	main.set_process(false)   # ölçüm boyunca kamera sabit
	await _measure("menu isinma")
	await _breakdown("menu", gr)
	main.set_process(true)
	main._menu_view(false)

	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "eye": Color(0.2, 0.2, 0.2), "skin": Color(0.96, 0.8, 0.66)}
	main._start_new_game()
	Hud.show_game_hud(false)
	await _w(5.0)
	Hud.close_dialog()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(2560, 1380))
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _w(3.0)
	print("SW oyun win=", get_window().size, " icerde=", Interiors.inst.inside if Interiors.inst else "")
	Game.world.env.time_of_day = 0.45
	Game.world.env.weather_t = 999
	WorldDay.auto = false
	Game.profile["kd_wait"] = 99999.0
	var v: Dictionary = Game.village("konoha")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var pl = main.player
	var q: Vector3 = Missions.open_ground(Game.from_map(Vector2(float(v["x"]), float(v["y"]) + 250.0)), 8.0)
	q.y = Game.ground_height(q.x, q.z) + 0.5
	pl.global_position = q
	pl.velocity = Vector3.ZERO
	await _w(14.0)
	gr = _groups()
	for yaw in [0.0, PI]:
		pl.yaw = yaw
		await _w(1.0)
		await main.shot("sw_ic_%d" % int(yaw))
	for yaw in [0.0, PI]:
		pl.yaw = yaw
		await _breakdown("koy_ici_%d" % int(yaw), gr)

	# 120 m geçişi: aynı ev kümesine farklı uzaklıktan, görüntü boyu eşit kalsın diye yakınlaştırarak
	var rp: Array = Builder.roof_points.get("konoha", [])
	var tgt: Vector3 = rp[rp.size() / 2]
	var cc := Camera3D.new()
	cc.far = 5000.0
	get_tree().current_scene.add_child(cc)
	for dir in [Vector3(1, 0, 0.35), Vector3(-0.3, 0, -1)]:
		var dn: Vector3 = (dir as Vector3).normalized()
		for d in [70.0, 110.0, 135.0, 170.0, 230.0]:
			cc.global_position = tgt + dn * d + Vector3(0, d * 0.28, 0)
			cc.look_at(tgt + Vector3(0, -3, 0))
			cc.fov = rad_to_deg(2.0 * atan(28.0 / d))
			cc.current = true
			await _w(1.5)
			await main.shot("sw_gecis_%s_%d" % ["a" if dn.x > 0.0 else "b", int(d)])

	# yakında detay kaybı: her ev örneğinin 20 m önündeki (hücre merkezinden öteye) kameradan detay düğümü menzil dışı mı
	var total := 0
	var lost := 0
	var worst := 0.0
	var wpos := Vector3.ZERO
	var wdir := Vector3.FORWARD
	for n in gr["ev_detay"]:
		var mm: MultiMesh = n.multimesh
		var ctr: Vector3 = (n.global_transform * n.get_aabb()).get_center()
		for i in mm.instance_count:
			var p: Vector3 = n.global_transform * mm.get_instance_transform(i).origin
			var away := Vector3(p.x - ctr.x, 0, p.z - ctr.z).normalized()
			var cam := p + away * 20.0 + Vector3(0, 6, 0)
			var d: float = cam.distance_to(ctr)
			total += 1
			if d > n.visibility_range_end:
				lost += 1
				if d > worst:
					worst = d
					wpos = p
					wdir = away
	for vw in [0.7, 1.0, 1.3]:
		var cnt := 0
		for n in gr["ev_detay"]:
			var mm2: MultiMesh = n.multimesh
			var ct2: Vector3 = (n.global_transform * n.get_aabb()).get_center()
			var lim: float = HouseKit.DET_VIEW * vw
			for i in mm2.instance_count:
				var p2: Vector3 = n.global_transform * mm2.get_instance_transform(i).origin
				var aw := Vector3(p2.x - ct2.x, 0, p2.z - ct2.z).normalized()
				if (p2 + aw * 20.0 + Vector3(0, 6, 0)).distance_to(ct2) > lim:
					cnt += 1
		print("SW gorus %.1f: 20 m bakista menzil disi %d / %d" % [vw, cnt, total])
	print("SW yakin detay: %d ev orneginden %d tanesi 20 m'den bakista menzil disi (en uzak hucre merkezi %.0f m)" % [total, lost, worst])
	if lost > 0:
		pl.global_position = wpos + wdir * 22.0 + Vector3(0, 1, 0)
		pl.velocity = Vector3.ZERO
		cc.global_position = wpos + wdir * 24.0 + Vector3(0, 9, 0)
		cc.look_at(wpos + Vector3(0, 5, 0))
		cc.fov = 60.0
		cc.current = true
		await _w(3.0)
		await main.shot("sw_yakin_kayip")
	var wt := 0
	var ht := 0
	var mod = load("res://scripts/world/konoha_b/houses.gd")
	mod.ensure()
	for t in mod.templates:
		var wa: Array = t["arr"].get("win", [])
		if not wa.is_empty():
			wt += (wa[3] as PackedInt32Array).size() / 3
		ht += ((t["arr"]["walls"][3] as PackedInt32Array).size() + (t["arr"]["roof"][3] as PackedInt32Array).size()) / 3
	print("SW sablon ortalamasi: duvar+cati %d ucgen, pencere %d ucgen" % [ht / mod.templates.size(), wt / mod.templates.size()])
	print("SW done")
	get_tree().quit()
