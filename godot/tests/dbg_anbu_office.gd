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
	Game.profile["rank"] = 6
	var dr: Dictionary = LazyFx.g("KageSummit").host_door("konoha")
	main.player.respawn(dr["pos"])
	await _w(1.5)
	Interiors.inst.enter(dr)
	await _w(6.0)
	var org: Vector3 = Interiors.inst.origin
	var gs = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is Villager and String(n.display).contains("ANBU"))
	print("AN muhafız=", gs.map(func(n): return String(n.model.look.get("set_id", ""))))
	var cam := Camera3D.new()
	main.add_child(cam)
	Hud.show_game_hud(false)
	var i := 0
	for g in gs:
		var p: Vector3 = g.global_position
		var fw: Vector3 = -g.model.global_transform.basis.z
		fw.y = 0
		cam.current = true
		cam.fov = 40
		cam.global_position = p + fw.normalized() * 2.6 + Vector3.UP * 1.3
		cam.look_at(p + Vector3.UP * 1.0)
		await _w(0.8)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/an_%d.png" % i)
		i += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
