extends Node
## Çıplak kol (kolsuz kıyafet): el-kol birleşimi, ten rengi, kol kalınlığı / pürüzsüzlük — tüm kol yakın çekim, yandan + önden
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": OS.get_environment("GEN") if OS.get_environment("GEN") != "" else "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.6, 0.1, 0.1), "bottom": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.82, 0.7), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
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
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 30
	cam.current = true
	for sid in Array(OS.get_environment("SETS").split(",")):
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		if OS.get_environment("MUS") != "":
			Game.profile["look"]["mus"] = float(OS.get_environment("MUS"))
			Game.profile["look"]["fat"] = float(OS.get_environment("FAT")) if OS.get_environment("FAT") != "" else 0.0
		pl.rebuild_model()
		await _w(1.2)
		var ov = pl.model.overlay
		ov.probe_bones = ["LeftHand", "LeftUpperArm", "LeftLowerArm"]
		for i in 20:
			await get_tree().process_frame
			if ov.probe.has("LeftHand") and ov.probe.has("LeftUpperArm"):
				break
		var hp: Vector3 = ov.probe.get("LeftHand", pl.global_position + Vector3.UP * 0.8)
		var up: Vector3 = ov.probe.get("LeftUpperArm", pl.global_position + Vector3.UP * 1.3)
		var mid: Vector3 = up.lerp(hp, 0.6)
		var f: Vector3 = pl.face_dir()
		var r: Vector3 = f.cross(Vector3.UP)
		var k := 0
		for off in [-r * 1.6, f * 1.6 - r * 0.4, f * 0.8 - r * 1.1 + Vector3.UP * -0.6]:
			cam.global_position = mid + off
			cam.look_at(mid)
			await _w(0.15)
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			var w = im.get_width(); var h = im.get_height()
			im = im.get_region(Rect2i(w / 2 - h * 3 / 8, h / 8, h * 3 / 4, h * 3 / 4))
			im.resize(320, 320)
			im.save_png("D:/Naruto 3D Game/_tmp/ba/%s%s_%d.png" % [OS.get_environment("TAG"), sid, k])
			k += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
