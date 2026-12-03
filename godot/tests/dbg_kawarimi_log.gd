extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var at: Vector3 = pl.global_position + pl.face_dir() * 3.0
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.current = true
	cam.global_position = at + Vector3(0.9, 1.4, 2.0)
	cam.look_at(at + Vector3(0.6, 0.4, 0))
	pl.visible = false
	Combat.kawarimi_log(at, Vector3(1, 0, 0))
	for k in 2:
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < (120 if k == 0 else 520):
			cam.current = true
			await get_tree().process_frame
		await main.shot("kawa_%d" % k)
	get_tree().quit()
