extends Node
## Flail zinciri görünüyor mu: çekili duruş + vuruş ortası, yakın ve oyun kamerası uzaklığı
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
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"] + float(v["r"]) + 500)))
	await _w(2.0)
	Gear.grant(Game.profile, "flail", "sag")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await _w(2.5)
	var bcam = Camera3D.new()
	main.add_child(bcam)
	bcam.fov = 40
	bcam.current = true
	var bf = pl.face_dir()
	bcam.global_position = pl.global_position + Vector3.UP * 1.0 - bf * 3.0 + bf.cross(Vector3.UP) * 1.0
	bcam.look_at(pl.global_position + Vector3.UP * 0.9)
	await _w(1.5)
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/flail_3.png")
	bcam.queue_free()
	pl.set_process(false)
	pl.set_physics_process(false)
	pl.model.set_drawn(true, false)
	await _w(2.0)
	print("FL çekili=", pl.model.get("drawn"))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40
	cam.current = true
	var fw = pl.face_dir()
	var c0 = pl.global_position + Vector3.UP * 1.0
	var i := 0
	for d in [2.6, 6.0]:
		cam.global_position = c0 + fw * d - fw.cross(Vector3.UP) * d * 0.5 + Vector3(0, 0.4, 0)
		cam.look_at(c0)
		await _w(0.4)
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/flail_%d.png" % i)
		i += 1
	var ch = load("res://scripts/combat/fx/flail_fx.gd")._chain(pl)
	print("FL zincir düğümü=", ch != null, " görünür=", ch.visible if ch else "-", " halka=", ch.multimesh.instance_count if ch else 0, " halka boyu=", ch.multimesh.mesh.get_aabb().size if ch else "-")
	cam.global_position = c0 + fw * 5.0 + Vector3(0, 2.5, 0)
	cam.look_at(c0)
	load("res://scripts/combat/fx/flail_fx.gd").start(pl, 0)
	await _w(0.3)
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/flail_2.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
