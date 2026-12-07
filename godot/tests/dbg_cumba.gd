extends Node
## Çıkma pencere (cumba) kontrolü (2026-12-06): "w" ekli ev türleri gökte, yakından 3 açıdan -> OUT/cumba_<tür>_<açı>.jpg
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var HV = load("res://scripts/world/house_variety.gd")
	var base = main.player.global_position + Vector3(0, 900, 0)
	var out := OS.get_environment("OUT")
	var cam = Camera3D.new()
	cam.fov = 50.0
	get_tree().current_scene.add_child(cam)
	main.player.respawn(base + Vector3(150, 2, -40))
	await get_tree().create_timer(1.0).timeout
	main.player.visible = false
	var n := 0
	for i in HV.SPECS.size():
		if not "w" in String(HV.SPECS[i][4]) or n >= 3:
			continue
		n += 1
		var rng = RandomNumberGenerator.new()
		rng.seed = 7
		var t: Dictionary = HV.make(rng, i)
		var p = base + Vector3(i * 60.0, 0, 0)
		for pair in [["walls", Color(0.9, 0.84, 0.72)], ["roof", Color(0.93, 0.56, 0.2)], ["detail", Color.WHITE]]:
			var mi = MeshInstance3D.new()
			mi.mesh = t[pair[0]]
			var m = StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.albedo_color = pair[1]
			mi.material_override = m
			get_tree().current_scene.add_child(mi)
			mi.global_position = p
		var fz = -float(t["d"]) * 0.5
		var tgt = p + Vector3(-float(t["w"]) * 0.22, 6.0, fz)
		var views = [Vector3(-5, -1.5, -9), Vector3(6, 1, -6), Vector3(-1, -3.5, -4)]
		for v in views.size():
			cam.global_position = tgt + views[v]
			cam.look_at(tgt)
			cam.current = true
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			var im = get_viewport().get_texture().get_image()
			im.resize(640, int(640.0 * im.get_height() / im.get_width()))
			im.save_jpg(out + "/cumba_%d_%d.jpg" % [i, v], 0.85)
	get_tree().quit()
