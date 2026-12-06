extends Node
## Mangekyō açılışında ek katmanlar desenle birlikte mi geliyor (2026-12-06 "pattern sonradan geliyor"): katmanlı desen,
## open_ms, göz yakın çekimi 0.3 / 0.7 / 1.1 / 1.8 sn
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	var pl = main.player
	Cheats.give_eye(3, 2, 0)
	await get_tree().create_timer(1.0).timeout
	var ey = pl.combat.modes.eyes
	for sl in ["sag_goz", "sol_goz"]:
		var d: Dictionary = Eyes.design_for(Game.profile, sl)
		d["style"] = 3
		d["blades"] = 3
		var l := Eyes.new_layer()
		l["mode"] = 1
		l["style"] = 5
		l["blades"] = 6
		l["size"] = 0.9
		d["layers"] = [l, Eyes.new_layer()]
	if ey.active:
		ey.toggle()
	await get_tree().create_timer(1.0).timeout
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 9
	var shots := []
	ey.open_ms()
	var t0 := Time.get_ticks_msec()
	for at in [0.3, 0.7, 1.1, 1.8]:
		while Time.get_ticks_msec() - t0 < int(at * 1000):
			await get_tree().process_frame
		var c: Vector3 = pl.model.global_transform * pl.model.eye_center_model
		var fw: Vector3 = -pl.model.global_transform.basis.z.normalized()
		cam.global_position = c + fw * 1.6
		cam.look_at(c)
		cam.current = true
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		var w = im.get_width(); var h = im.get_height()
		im = im.get_region(Rect2i(w / 2 - h / 3, h / 6, h * 2 / 3, h / 3))
		im.save_png("D:/Naruto 3D Game/_tmp/msm_%d.png" % shots.size())
		shots.append(at)
	print("MSM bitti %s" % str(shots))
	get_tree().quit()
