extends Node
## Bağışlanan kaçak dostun kampı bölge haritasında + dünya haritasında görünüyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	var at0 = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 80.0)
	at0.y = Game.ground_height(at0.x, at0.z) + 0.3
	pl.respawn(at0)
	await _w(1.0)
	var b = Enemy.archetype("rogue", 0)
	b["respawn"] = false
	var e := Enemy.new()
	e.setup(b)
	get_tree().current_scene.add_child(e)
	e.global_position = at0 + Vector3(5, 0, 5)
	await _w(0.5)
	LazyFx.g("RogueBonds").spare(e)
	await _w(1.0)
	Hud.close_dialog()
	for fid in LazyFx.g("Friends").all():
		var f = LazyFx.g("Friends").all()[fid]
		if f.has("lair"):
			print("RC kamp ", f["name"], " uzaklık=", int(LazyFx.g("Friends").where(fid).distance_to(pl.global_position)))
	main._pause()
	Menus.region_map(main)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/rcamp_region.png")
	main.resume()
	main._pause()
	Menus.world_map(main)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/rcamp_world.png")
	main.resume()
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
