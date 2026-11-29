extends Node
## Canavar yürüyüşü: yandan 2 sn boyunca 8 kare (ağırlık / tempo), adım frekansı ölçümü; TAG= dosya adına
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
	var vv = Game.village("suna")
	var base: Vector3 = Game.from_map(Vector2(vv["x"] + 2500, vv["y"] + float(vv["r"]) + 1500))
	base.y = Game.ground_height(base.x, base.z)
	pl.respawn(base + Vector3(0, 0, 200))
	await _w(1.5)
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40
	cam.far = 4000
	cam.current = true
	for id in Array(OS.get_environment("IDS").split(",")):
		var r = BeastModels.build(id)
		main.add_child(r)
		r.global_position = base
		var h: float = r.height_m
		r.move_speed = 1.0
		cam.global_position = base + Vector3(h * 3.2, h * 0.7, 0)
		cam.look_at(base + Vector3(0, h * 0.4, 0))
		await _w(1.5)
		var g0: float = r.gp
		for k in 8:
			await _w(0.25)
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			im.resize(320, 172)
			im.save_png("D:/Naruto 3D Game/_tmp/bw/%s%s_%d.png" % [OS.get_environment("TAG"), id, k])
		print("BW ", id, " boy=", snappedf(h, 0.1), " adım/sn=", snappedf((r.gp - g0) / PI / 2.0, 0.01))
		r.queue_free()
		await _w(0.3)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
