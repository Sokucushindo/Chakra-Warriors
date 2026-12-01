extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.25, 0.17, 0.12), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	var p: Vector3 = main.player.global_position
	var f: Vector3 = main.player.face_dir()
	var i := 0
	for sk in [Color(0.37, 0.25, 0.18), Color(0.25, 0.17, 0.12)]:
		Game.profile["look"]["skin"] = sk
		LazyFx.g("Gear").apply_look(Game.profile)
		main.player.rebuild_model()
		await _w(2.5)
		cam.global_position = p + f * 2.2 + Vector3.UP * 1.6
		cam.look_at(p + Vector3.UP * 1.35)
		cam.current = true
		await _w(0.6)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/skin_%d.png" % i)
		i += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
