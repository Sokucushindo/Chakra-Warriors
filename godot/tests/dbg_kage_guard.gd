extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Game.profile["rank"] = 6
	var KG = LazyFx.g("KageGuard")
	await _w(3.0)
	print("KG korumalar=", KG.names(), " düğüm=", KG.nodes.size())
	var pl = main.player
	var p0: Vector3 = pl.global_position
	for k in 6:
		pl.global_position = p0 + Vector3(k * 6.0, 0, 0)
		pl.global_position.y = Game.ground_height(pl.global_position.x, pl.global_position.z) + 0.2
		await _w(1.5)
	var d := []
	for m in KG.nodes:
		if is_instance_valid(m["node"]):
			d.append(snappedf(m["node"].global_position.distance_to(pl.global_position), 0.1))
	print("KG yürüdükten sonra uzaklık=", d)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 50
	var fw: Vector3 = pl.face_dir() if pl.has_method("face_dir") else Vector3.FORWARD
	cam.global_position = pl.global_position + fw * 6.0 + Vector3.UP * 2.0
	cam.look_at(pl.global_position + Vector3.UP * 1.0 - fw * 1.5)
	Hud.show_game_hud(false)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/kg.png")
	cam.queue_free()
	pl.cam.current = true
	var o: Array = KG.options()
	o[0]["cb"].call()
	await _w(1.0)
	print("KG bırakıldı: düğüm=", KG.nodes.size(), " sahnede koruma=", get_tree().get_nodes_in_group("fighters").filter(func(n): return n.has_meta("kage_guard") and is_instance_valid(n) and not n.is_queued_for_deletion()).size())
	KG.options()[0]["cb"].call()
	await _w(2.0)
	print("KG geri çağrıldı: düğüm=", KG.nodes.size(), " cevap=", Hud.last_dialog)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
