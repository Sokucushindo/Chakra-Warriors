extends Node
## Kuyruklu chakra modları: Modlar sekmesinden aç (1 / 2 / 3), vuruş mekaniği, Baryon sonu canavar ölür; NPC açar
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String, pl) -> void:
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 45
	var fw: Vector3 = pl.face_dir()
	cam.global_position = pl.global_position + fw.rotated(Vector3.UP, 2.6) * 4.6 + Vector3.UP * 1.6
	cam.look_at(pl.global_position + Vector3.UP * 1.0, Vector3.UP)
	cam.current = true
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/bm_%s.jpg" % n, 0.85)
	cam.queue_free()
	pl.cam.current = true
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	pl.yaw += 180.0
	await _w(0.5)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 30
	var BM = LazyFx.g("BijuModes")
	var ids := ["kurama", "gyuki", "baryon"]
	for i in ids.size():
		var b: String = ids[i]
		var want: Array = BM.eye_want("kurama", 0, 0, false, true) if b == "baryon" else BM.EYES[b]
		pl.model.set_beast_eyes(int(want[0]), Color(want[1]), int(want[2]) if want.size() > 2 else -1)
		await _w(0.3)
		var hc: Vector3 = pl.model.global_transform * pl.model._head_center()
		var fw: Vector3 = pl.face_dir()
		cam.global_position = hc + fw * 0.42 + Vector3.UP * 0.02
		cam.look_at(hc + Vector3.UP * 0.0, Vector3.UP)
		cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		var h = im.get_height()
		im = im.get_region(Rect2i(im.get_width() / 2 - h / 4, h / 4, h / 2, h / 2))
		im.resize(300, 300)
		im.save_jpg("../_tmp/eye_%s.jpg" % b, 0.88)
	print("EY done")
	get_tree().quit()
