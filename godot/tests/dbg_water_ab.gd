extends Node
## Su yaması A/B (ChatGPT GRAPHICS 2/4): aynı kamera, eski / yeni su gölgelendiricisi; Konoha kanalı + kıyı, öğle / gün batımı / gece,
## yakın + yüksek (çatı) açı. Deniz FPS: eski ağ (240) + eski gölge. / yeni. Satırlar "WAB".
var main: Node
var cam: Camera3D
var NEW: Shader
var OLD: Shader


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
	for c in n.get_children():
		_mats(c, out)


func _swap(old: bool) -> int:
	var ms = []
	_mats(get_tree().current_scene, ms)
	var k := 0
	for m in ms:
		if m.shader == NEW or m.shader == OLD:
			m.shader = OLD if old else NEW
			k += 1
	var pm = Game.world.water.mesh as PlaneMesh
	pm.subdivide_width = 240 if old else 32
	pm.subdivide_depth = pm.subdivide_width
	return k


func _pair(tag: String, at: Vector3, from: Vector3) -> void:
	cam.global_position = from
	cam.look_at(at, Vector3.UP)
	cam.current = true
	for v in [["eski", true], ["yeni", false]]:
		var k = _swap(v[1])
		await _wait(0.6)
		await RenderingServer.frame_post_draw
		await main.shot("wab_%s_%s" % [tag, v[0]])
		if tag.ends_with("ogle_yuksek"):
			print("WAB %s %s malzeme=%d fps=%.1f" % [tag, v[0], k, await _fps(3.0)])


func _ready() -> void:
	await get_tree().process_frame
	NEW = load("res://shaders/water.gdshader")
	OLD = load("res://tests/_water_old.gdshader")
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33),
		"bottom": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _wait(3.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	WorldDay.auto = false
	var pl = main.player
	pl.max_hp = 99999.0; pl.hp = 99999.0
	cam = Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	# Konoha kanalı (dbg_water_waves ile aynı arama)
	var canal = null
	for k in Game._water_grid:
		for e in Game._water_grid[k]:
			if canal == null and is_instance_valid(e[0]) and float(e[4]) > 0.5 and Game.terrain_height(e[1].x, e[1].y) < e[4] - 0.25 \
					and Vector2(e[1]).distance_to(Vector2(pl.global_position.x, pl.global_position.z)) < 900.0:
				canal = Vector3(e[1].x, e[4], e[1].y)
	var coast = Vector3(-2720, 0, 630)
	print("WAB kanal=", canal)
	for tod in [["ogle", 0.42], ["aksam", 0.74], ["gece", 0.93]]:
		Game.world.env.time_of_day = tod[1]
		if canal != null:
			pl.respawn(canal + Vector3(6, 1, 6))
			await _wait(3.0)
			await _pair("kanal_%s" % tod[0], canal, canal + Vector3(9, 4, 7))
			await _pair("kanal_%s_cati" % tod[0], canal, canal + Vector3(22, 18, 14))
		pl.respawn(coast + Vector3(0, 3, 30))
		await _wait(3.0)
		await _pair("kiyi_%s" % tod[0], coast, coast + Vector3(14, 6, 26))
		await _pair("kiyi_%s_yuksek" % tod[0], coast + Vector3(0, 0, -80), coast + Vector3(30, 60, 60))
	print("WAB BITTI")
	get_tree().quit()
