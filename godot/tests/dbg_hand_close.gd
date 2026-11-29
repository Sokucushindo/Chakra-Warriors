extends Node
## El + bilek yakın çekim (çıplak kollu set, yetişkin): ön, yan, üst; HK= etiketi dosya adına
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
	await _w(2.5)
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 22
	cam.current = true
	for sid in Array(OS.get_environment("SETS").split(",")):
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.4)
		await _shoot(pl, cam, sid)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()


func _shoot(pl, cam, sid) -> void:
	var ov = pl.model.overlay
	ov.probe_bones = ["LeftHand", "LeftLowerArm"]
	await _w(0.5)
	var hp: Vector3 = ov.probe.get("LeftHand", pl.global_position + Vector3.UP)
	var f: Vector3 = pl.face_dir()
	var r: Vector3 = f.cross(Vector3.UP)
	var k := 0
	for off in [f * 1.1, -r * 1.1 + f * 0.2, (f - r).normalized() * 1.1 + Vector3.UP * 0.3]:
		cam.global_position = hp + off - Vector3.UP * 0.06
		cam.look_at(hp - Vector3.UP * 0.06)
		await _w(0.25)
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		var w = im.get_width(); var h = im.get_height()
		im = im.get_region(Rect2i(w / 2 - h / 2, 0, h, h))
		im.resize(420, 420)
		im.save_png("D:/Naruto 3D Game/_tmp/hand_%s_%d.png" % [sid, k])
		k += 1
