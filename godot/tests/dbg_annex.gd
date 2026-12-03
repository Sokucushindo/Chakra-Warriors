extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../_tmp/annex_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	Game.profile["rank"] = 6
	print("AX kage=", Kage.is_kage())
	var once = Outfits.uniform("chunin", "kiri")
	print("AX once kiri_chunin set=", once.get("set", once.get("set_id", "?")), " koy=", once.get("village"))
	WorldRelations.declare_war("konoha", "kiri")
	print("AX savas=", WorldRelations.at_war("konoha", "kiri"))
	WorldRelations._end_war(WorldRelations.key("konoha", "kiri"), "test", "kiri")
	await _w(0.5)
	print("AX diyalog=", Hud.last_dialog.substr(0, 80), " secenek=", Hud.last_options.size())
	await _shot("karar")
	Hud.last_options[0]["cb"].call()
	Hud.close_dialog()
	await _w(0.5)
	print("AX ilhak=", WorldRelations.annexed("kiri"), " kiri_kage=", Kage.kage_name("kiri"))
	var sonra = Outfits.uniform("chunin", "kiri")
	print("AX sonra kiri_chunin set=", sonra.get("set", sonra.get("set_id", "?")), " koy=", sonra.get("village"))
	WorldRelations.declare_war("kiri", "konoha")
	print("AX yeniden_savas=", WorldRelations.at_war("konoha", "kiri"))
	var e: Enemy = Kage._ninja_of("kiri", 0, 25, "enemy")
	get_tree().current_scene.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	for k in 8:
		var cam = get_viewport().get_camera_3d()
		var fw: Vector3 = -cam.global_basis.z
		fw.y = 0
		fw = fw.normalized()
		var q: Vector3 = cam.global_position + fw * 4.0
		q.y = Game.ground_height(q.x, q.z)
		e.global_position = q
		e.model.rotation.y = atan2(-fw.x, -fw.z) + PI
		await _w(0.5)
	await _shot("kiri_ninja")
	get_tree().quit()
