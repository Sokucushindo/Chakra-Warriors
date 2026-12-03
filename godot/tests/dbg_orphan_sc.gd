extends Node
var main: Node
var OP
var _cam: Camera3D
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String, from: Vector3, to: Vector3) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		get_tree().current_scene.add_child(_cam)
	_cam.global_position = from
	_cam.look_at(to)
	_cam.make_current()
	Hud.close_dialog()
	await _w(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../_tmp/orsc_%s.png" % n)
func _go(p: Vector3) -> void:
	main.player.respawn(Vector3(p.x, Game.ground_height(p.x, p.z) + 0.3, p.z))
	await _w(2.5)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "ame", "origin": "orphan", "hair_style": "uzun", "hair": Color(0.7, 0.1, 0.1), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "child"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	Game.world.set("time_of_day", 0.45) if Game.world.get("time_of_day") != null else null
	OP = LazyFx.g("OrphanPath")
	OP._job_start("steal")
	var job: Dictionary = OP.D()["job"]
	var at := Vector3(job["at"][0], job["at"][1], job["at"][2])
	await _go(at + Vector3(0, 0, 8))
	await _w(3.0)
	print("SC pazar sahne=", is_instance_valid(OP._scene), " calma_noktasi=", Interact.items.filter(func(i): return i.get("kind", "") == "orphan_steal").size())
	await _w(3.0)
	print("SC fps_pazar=", Engine.get_frames_per_second())
	await _shot("pazar1", at + Vector3(0.5, 2.0, 9), at + Vector3(0, 1.2, 0))
	await _shot("pazar2", at + Vector3(-7, 2.2, 1.5), at + Vector3(2, 1, 0))
	await _shot("pazar3", at + Vector3(0.5, 6, 10), at)
	OP._job_end(false, "")
	OP._job_start("scavenge")
	job = OP.D()["job"]
	at = Vector3(job["at"][0], job["at"][1], job["at"][2])
	await _go(at + Vector3(0, 0, 20))
	await _w(6.0)
	for n in OP._nodes:
		if is_instance_valid(n):
			n.queue_free()
	OP._nodes.clear()
	await _w(1.0)
	var lying := 0
	for c in OP._scene.get_children():
		if c is Enemy and c.model:
			lying += 1
			print("SC ceset ", c.display_name, " klip=", c.model.get("cur") if c.model.get("cur") != null else "?", " bas_y=", snappedf(c.model.global_position.y - c.global_position.y, 0.01))
	print("SC savas sahne=", is_instance_valid(OP._scene), " ceset=", lying, " canta=", Interact.items.filter(func(i): return i.get("kind", "") == "orphan_loot").size())
	await _w(4.0)
	main.player.global_position = at + Vector3(0, 0.3, 18)
	await _w(3.0)
	print("SC fps_savas=", Engine.get_frames_per_second())
	await _shot("savas1", at + Vector3(12, 5, 12), at)
	var cs: Array = OP._scene.get_children().filter(func(c): return c is Enemy)
	for k in 3:
		var cp: Vector3 = cs[k].global_position
		await _shot("ceset%d" % k, cp + Vector3(1.6, 2.6, 1.6), cp + Vector3(0, 0.1, 0))
	await _shot("savas3", at + Vector3(-10, 2.2, 6), at)
	get_tree().quit()
