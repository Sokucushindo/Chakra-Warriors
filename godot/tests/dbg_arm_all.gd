extends Node
## Tüm setler: sol önkol + el yakın çekim (kemiğin oyundaki gerçek konumuna kilitli kamera), yandan + önden; PART=i (70'er)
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
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 30
	cam.current = true
	var ids: Array = Gear.SETS.keys() + Gear.STRIKER.SETS.keys()
	var part = int(OS.get_environment("PART"))
	ids = ids.slice(part * 70, part * 70 + 70)
	for sid in ids:
		if Gear.REMOVED_SETS.has(sid) or Gear.MERGED_SETS.has(sid):
			continue
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.0)
		var ov = pl.model.overlay
		ov.probe_bones = ["LeftHand", "LeftLowerArm"]
		await _w(0.25)
		var hp: Vector3 = ov.probe.get("LeftHand", pl.global_position + Vector3.UP * 0.8)
		var ep: Vector3 = ov.probe.get("LeftLowerArm", pl.global_position + Vector3.UP * 1.1)
		var mid: Vector3 = (hp + ep) * 0.5
		var f: Vector3 = pl.face_dir()
		var r: Vector3 = f.cross(Vector3.UP)
		var k := 0
		for off in [-r * 1.15, f * 1.15 - r * 0.25]:
			cam.global_position = mid + off + Vector3.UP * 0.02
			cam.look_at(mid)
			await _w(0.12)
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			var w = im.get_width(); var h = im.get_height()
			im = im.get_region(Rect2i(w / 2 - h * 3 / 8, h / 8, h * 3 / 4, h * 3 / 4))
			im.resize(180, 180)
			im.save_png("D:/Naruto 3D Game/_tmp/armall/%s_%d.png" % [sid, k])
			k += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
