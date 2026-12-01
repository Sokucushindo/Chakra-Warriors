extends Node
## Mangekyō açılış geçişi: yakın çekim kameradan kare kare (tomoe hızlanır -> desen dönerek açılır)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "MS", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(1.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	Cheats.set_on("god", true)
	var style := OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "itachi"
	Cheats.give_eye(3, 2, Cheats.ms_style_keys().find(style))
	await _w(0.4)
	var ey = pl.combat.modes.eyes
	ey.toggle()
	await _w(1.5)
	ey.open_ms()
	await _w(2.5)
	var sk: Skeleton3D = pl.model.skel
	var hb := sk.find_bone("Head")
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 26.0
	cam.near = 0.01
	cam.current = true
	for v in [0.15, 0.3, 0.45, 0.55, 0.7, 0.85, 0.0]:
		pl.model.eye_mat.set_shader_parameter("ms_morph", v)
		var f: Vector3 = pl.face_dir()
		f.y = 0.0
		f = f.normalized()
		var head: Vector3 = (sk.global_transform * sk.get_bone_global_pose(hb)).origin
		var ep: Vector3 = head + Vector3.UP * 0.075 * pl.model.age_scale + f * 0.085 * pl.model.age_scale
		cam.global_position = ep + f * 0.42
		cam.look_at(ep)
		await _w(0.15)
		await main.shot("msf_%02d" % int(v * 100))
	Game.delete_slot(95)
	get_tree().quit()
