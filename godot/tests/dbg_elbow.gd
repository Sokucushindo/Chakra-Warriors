extends Node
## Dirsek bükülüyken kol kumaşı: dövüş duruşu (temel), yan ve ön yakın çekim; SETS=, TAG=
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
	pl.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
	await _w(2.0)
	pl.set_process(false); pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 26
	cam.current = true
	for sid in Array(OS.get_environment("SETS").split(",")):
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.4)
		var ov = pl.model.overlay
		ov.fstance_id = "temel"
		ov.snap("seal", 1.0)
		ov.probe_bones = ["RightLowerArm", "LeftLowerArm"]
		await _w(0.6)
		var f: Vector3 = pl.face_dir()
		var r: Vector3 = f.cross(Vector3.UP)
		var k := 0
		for bn in ["LeftLowerArm", "RightLowerArm"]:
			var e: Vector3 = ov.probe.get(bn, pl.global_position + Vector3.UP * 1.1)
			var sd := 1.0 if bn.begins_with("Left") else -1.0
			for off in [-r * sd * 1.2 + f * 0.2, f * 1.2 - r * sd * 0.3]:
				cam.global_position = e + off
				cam.look_at(e)
				await _w(0.2)
				await RenderingServer.frame_post_draw
				var im: Image = get_viewport().get_texture().get_image()
				var w = im.get_width(); var h = im.get_height()
				im = im.get_region(Rect2i(w / 2 - h / 2, 0, h, h))
				im.resize(300, 300)
				im.save_png("D:/Naruto 3D Game/_tmp/elb/%s%s_%d.png" % [OS.get_environment("TAG"), sid, k])
				k += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
