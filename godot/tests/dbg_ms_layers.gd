extends Node
## Mangekyō ek desen katmanları (Discord 2026-12-06 Cottos): düzenleyici önizlemesi (2B) + karakter gözü yakın çekim
var main: Node
const COTTOS := {"style": 1, "blades": 6, "curve": 0.0, "thick": 0.6, "inner": 0.18, "ring": false, "invert": true, "spin": 0.0, "col": [0.85, 0.02, 0.04],
	"layers": [{"mode": 3, "style": 1, "blades": 6, "curve": 0.0, "thick": 0.6, "inner": 0.18, "size": 1.0, "spin": 0.0}, {"mode": 1, "style": 3, "blades": 3, "curve": 1.4, "thick": 0.4, "inner": 0.26, "size": 0.62, "spin": 0.0}]}


func _ready() -> void:
	await get_tree().process_frame
	Menus.clear()
	main.world.env.time_of_day = 0.42
	var designs := [
		{"style": 1, "blades": 6, "curve": 0.0, "thick": 0.6, "inner": 0.18, "invert": true, "spin": 0.0, "col": [0.85, 0.02, 0.04], "size": 0.75, "rot": 30.0,
			"layers": [{"mode": 2, "style": 3, "blades": 3, "curve": 1.4, "thick": 0.5, "inner": 0.25, "size": 0.3, "x": 0.55, "y": -0.45, "rot": 0.0, "spin": 0.0},
				{"mode": 2, "style": 14, "blades": 6, "curve": 0.0, "thick": 0.5, "inner": 0.1, "size": 0.25, "x": -0.5, "y": 0.5, "rot": 45.0, "spin": 0.0}]},
		COTTOS,
		{"style": 0, "blades": 3, "curve": 1.5, "thick": 0.5, "inner": 0.22, "spin": 0.0, "col": [0.9, 0.05, 0.06], "layers": [{"mode": 2, "style": 14, "blades": 6, "curve": 0.0, "thick": 0.5, "inner": 0.1, "size": 0.6, "spin": 0.0}, {"mode": 1, "style": 6, "blades": 3, "curve": 0.0, "thick": 0.5, "inner": 0.12, "size": 0.45, "spin": 0.0}]},
	]
	var cl = CanvasLayer.new()
	cl.layer = 50
	main.add_child(cl)
	var bg = ColorRect.new()
	bg.color = Color(0.12, 0.12, 0.14)
	bg.size = Vector2(1400, 520)
	cl.add_child(bg)
	for i in designs.size():
		var pv = ColorRect.new()
		pv.size = Vector2(420, 420)
		pv.position = Vector2(30 + i * 450, 50)
		var sm = ShaderMaterial.new()
		sm.shader = load("res://shaders/ms_preview.gdshader")
		var vv = Eyes.design_vecs(designs[i])
		sm.set_shader_parameter("ms_a", vv[0])
		sm.set_shader_parameter("ms_b", vv[1])
		sm.set_shader_parameter("col", vv[2])
		for li in Eyes.LAYER_KEYS.size():
			sm.set_shader_parameter("ms_" + Eyes.LAYER_KEYS[li], vv[3 + li])
		pv.material = sm
		cl.add_child(pv)
	await get_tree().create_timer(0.5).timeout
	await main.shot("ms_onizleme")
	cl.queue_free()
	# karakter gözü
	var v = Game.village("konoha")
	var p = Game.from_map(Vector2(v["x"] + 20, v["y"] - 300))
	p.y = Game.terrain_height(p.x, p.z)
	var L = CharacterModel.default_look()
	L["eye_r"] = {"kind": 4, "lvl": 3, "id": "goz_mangekyo", "origin": "uyanis"}
	L["eye_l"] = {"kind": 4, "lvl": 3, "id": "goz_mangekyo", "origin": "uyanis"}
	var m = CharacterModel.new()
	main.add_child(m)
	m.setup(L)
	m.global_position = p
	m.rotation.y = 0
	m.play("idle", 0.0)
	if OS.get_environment("TM") != "":   # sıradan Sharingan, tomoe sayısı (sağ TM, sol 3)
		m.set_dojutsu_eyes(1, int(OS.get_environment("TM")), 1, 3)
	else:
		m.set_dojutsu_eyes(4, 3, 4, 3)
		m.set_ms_designs(designs[0], designs[2])
	await get_tree().create_timer(1.0).timeout
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	main.world.env.attach_post(cam)
	var hb: int = m.skel.find_bone("Head")
	var hp: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(hb).origin
	var ey := hp + Vector3(0, 0.045 * m.age_scale, 0)
	cam.global_position = ey + Vector3(0, 0, -0.9)
	cam.look_at(ey)
	cam.fov = 9
	await get_tree().create_timer(0.4).timeout
	await main.shot("ms_goz")
	cam.global_position = ey + Vector3(0.35, 0.05, -0.85)
	cam.look_at(ey)
	await get_tree().create_timer(0.3).timeout
	await main.shot("ms_goz_yan")
	if OS.get_environment("TEAR") != "":   # Mangekyō bedeli: kanlı gözyaşı (sağ göz Ebedi -> yalnız sol kanar)
		m.set_dojutsu_eyes(5, 3, 4, 3)
		m.ms_strain_tear()
		await get_tree().create_timer(0.7).timeout
		cam.global_position = ey + Vector3(0, -0.03, -1.6)
		cam.look_at(ey + Vector3(0, -0.03, 0))
		await main.shot("tear_yari")
		await get_tree().create_timer(1.5).timeout
		await main.shot("tear_on")
		cam.global_position = ey + Vector3(0.9, -0.03, -1.3)
		cam.look_at(ey + Vector3(0, -0.03, 0))
		await get_tree().create_timer(0.2).timeout
		await main.shot("tear_yan")
		cam.global_position = ey + Vector3(-0.9, -0.03, -1.3)
		cam.look_at(ey + Vector3(0, -0.03, 0))
		await get_tree().create_timer(0.2).timeout
		await main.shot("tear_yan2")
	get_tree().quit()
