extends Node
## Bütün canavarlar zihin dünyasında: kafesin ardında mı (en ön nokta, tepe), önden + yandan kare _tmp/mind_<id>_<k>.png
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var ids = ["kurama", "shukaku", "matatabi", "isobu", "son_goku", "kokuo", "saiken", "chomei", "gyuki", "raiju"]
	for id in ids:
		Game.profile["jinchuriki"] = id
		TailedBeasts.enter_mindscape()
		await _w(2.2)
		var m = TailedBeasts.mind
		if m == null:
			print("MA ", id, " zihin yok"); continue
		var ab: AABB = m._rig_aabb()
		print("MA ", id, " ön z=", snappedf(ab.end.z, 0.1), " (kafes -48) tepe=", snappedf(ab.end.y, 0.1), " (tavan 31) genişlik=", snappedf(ab.size.x, 0.1), " ölçek=", snappedf(m.rig.scale.x, 0.01))
		pl.set_physics_process(false)
		var g: Vector3 = m.global_position
		for k in 2:
			if k == 0:
				pl.cam.global_position = g + Vector3(0, 4.0, -20.0)
				pl.cam.look_at(g + Vector3(0, 10.0, -60.0))
			else:
				pl.cam.global_position = g + Vector3(19.0, 14.0, -36.0)
				pl.cam.look_at(g + Vector3(-6.0, 10.0, -54.0))
			await _w(0.3)
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			im.resize(640, 345)
			im.save_png("D:/Naruto 3D Game/_tmp/mind_%s_%d.png" % [id, k])
		pl.set_physics_process(true)
		TailedBeasts.exit_mindscape()
		await _w(1.6)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
