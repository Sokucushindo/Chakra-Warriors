extends Node
## Kıyafetlerde el / kol ucu: sağ el yakın çekim (ön + yan), boyasız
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
	var pl = main.player
	Hud.show_game_hud(false)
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
		await _w(1.6)
		var sk: Skeleton3D = pl.model.skel
		var hb = sk.find_bone("RightHand")
		var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(hb).origin
		var f: Vector3 = pl.face_dir()
		var k := 0
		for off in [f * 1.5 + Vector3(0, 0.25, 0), f.cross(Vector3.UP) * -1.5 + f * 0.3 + Vector3(0, 0.2, 0)]:
			cam.global_position = hp + Vector3(0, 0.12, 0) + off
			cam.look_at(hp + Vector3(0, 0.1, 0))
			await _w(0.25)
			var im: Image = get_viewport().get_texture().get_image()
			var w = im.get_width(); var h = im.get_height()
			im = im.get_region(Rect2i(w / 2 - h / 2, 0, h, h))
			im.resize(300, 300)
			im.save_png("D:/Naruto 3D Game/_tmp/dye/h_%s_%d.png" % [sid, k])
			k += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
