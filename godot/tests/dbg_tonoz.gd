extends Node
## Ame tonoz önizleme (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
## tabuta dön -> kurbansız yeniden çağır -> yok et. OUT=klasör (görüntüler).
var main: Node
var out := ""


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(nm: String) -> void:
	await _w(0.3)
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(960, int(960.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	Cheats.set_on("god", true)
	Game.profile.erase("active_mission")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	pl.respawn(Vector3(550, 12, 208))
	await _w(3.0)
	var mp: Vector2 = Game.to_map(Vector3(600, 0, 300))
	var base: float = Game.terrain_height(mp.x, -mp.y)
	var b = Builder.new(get_tree().current_scene, mp.x, mp.y, base, "AmePrev")
	load("res://scripts/world/ame_b/houses.gd").build(b, 0.0, 0.0, -1.0)
	await _w(3.0)
	var tp: Vector3 = b.w(Vector3(11.0, 0, 26.0))
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	for k in 3:
		var a: float = [0.0, 50.0, 160.0][k]
		var off := Vector3(sin(deg_to_rad(a)), 0, -cos(deg_to_rad(a))) * 18.0
		cam.global_position = tp + off + Vector3(0, 6, 0)
		cam.look_at(tp + Vector3(0, 3, 0), Vector3.UP)
		cam.current = true
		await _w(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/tonoz_%d.jpg" % k, 0.85)
	get_tree().quit()
