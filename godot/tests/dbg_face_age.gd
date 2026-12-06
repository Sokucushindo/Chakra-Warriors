extends Node
## Yaşa göre yüz (çene ucu, olgunlaşma): her satır bir kişi (yaş / cinsiyet / yüz hattı), ön + 3/4 yakın çekim.
## env OUT (jpg), CUTS (virgüllü yüz hattı listesi, varsayılan 3,11), WAIT
func _ready() -> void:
	await get_tree().process_frame
	var cc = Camera3D.new()
	get_tree().current_scene.add_child(cc)
	cc.fov = 22
	cc.current = true
	var cfgs := []
	var cuts: Array = Array(OS.get_environment("CUTS").split(",")) if OS.get_environment("CUTS") != "" else ["3", "11"]
	for g in ["m", "f"]:
		for c in cuts:
			for age in [["child", 0.0], ["teen", 0.0], ["adult", 0.0], ["adult", 0.8]]:
				cfgs.append([g, int(c), age[0], age[1]])
	var cw := 300
	var cols := 8
	var rows := ceili(cfgs.size() * 2.0 / cols)
	var sheet = Image.create(cw * cols, cw * rows, false, Image.FORMAT_RGB8)
	var isit = CharacterModel.new()
	get_tree().current_scene.add_child(isit)
	isit.global_position = Vector3(50, 2000, 0)
	isit.setup({"gender": "m", "hair_style": "kısa", "hair": Color(0.1, 0.1, 0.1), "eye": Color(0.2, 0.2, 0.2), "skin": Color(0.9, 0.72, 0.58), "top": Color(0.3, 0.3, 0.3), "pants": Color(0.2, 0.2, 0.2), "face_id": 0})
	isit.play("idle")
	await get_tree().create_timer(2.0).timeout
	isit.queue_free()
	var n := 0
	for cf in cfgs:
		var lk = {"gender": cf[0], "hair_style": "kısa", "hair": Color(0.85, 0.7, 0.3), "eye": Color(0.3, 0.25, 0.2), "skin": Color(0.95, 0.8, 0.68), "top": Color(0.7, 0.2, 0.25),
			"pants": Color(0.2, 0.2, 0.25), "face_id": 2, "face_cut": cf[1], "age": cf[2], "old": cf[3], "lines": cf[3], "band": null}
		var m = CharacterModel.new()
		get_tree().current_scene.add_child(m)
		m.global_position = Vector3(0, 2000, 0)
		m.setup(lk)
		for _w in 30:
			if m.anim != null:
				break
			await get_tree().process_frame
		m.play("idle", 0.0, 1.0, true)
		await get_tree().create_timer(0.5).timeout
		var hb = m.skel.find_bone("Head")
		var hp: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(hb).origin
		var c: Vector3 = hp + Vector3.UP * 0.0 * m.age_scale
		var fw: Vector3 = -m.global_transform.basis.z.normalized()
		for yaw in [0.0, 35.0]:
			cc.global_position = c + fw.rotated(Vector3.UP, deg_to_rad(yaw)) * 0.95 * m.age_scale
			cc.look_at(c, Vector3.UP)
			m.set_process(false)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im = get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var h = im.get_height()
			var w = im.get_width()
			im = im.get_region(Rect2i(w / 2 - h / 2, 0, h, h))
			im.resize(cw, cw)
			sheet.blit_rect(im, Rect2i(0, 0, cw, cw), Vector2i((n % cols) * cw, int(n / cols) * cw))
			n += 1
			m.set_process(true)
		print("FACE %s" % str(cf))
		m.queue_free()
		await get_tree().process_frame
	sheet.save_jpg(OS.get_environment("OUT"), 0.88)
	print("FACE bitti")
	get_tree().quit()
