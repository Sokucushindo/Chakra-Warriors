extends Node
## Harita noktasından görüntü: PTS="x,y;x,y" (harita koordinatı), her nokta için 40 m yukarıdan eğik bakış -> OUT/spot_<i>.jpg
## + oyuncu orada yere konunca yüksekliği (batıyor mu). Çıktı "SPOT ..." satırları.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	Hud.show_game_hud(false)
	var env = Game.world.env
	env.time_of_day = 0.42
	WorldDay.auto = false
	var cam = Camera3D.new()
	cam.far = 6000.0
	main.add_child(cam)
	var out := OS.get_environment("OUT")
	var pts := OS.get_environment("PTS").split(";", false)
	for i in pts.size():
		var xy := pts[i].split(",")
		var m := Vector2(float(xy[0]), float(xy[1]))
		var w := Game.from_map(m)
		w.y = Game.ground_height(w.x, w.z)
		main.player.respawn(w + Vector3(0, 2, 0))
		await get_tree().create_timer(4.0).timeout
		print("SPOT %d %s zemin=%.1f su=%.1f oyuncu_y=%.1f" % [i, str(Vector2i(m)), Game.ground_height(w.x, w.z), Game.water_level(w.x, w.z, Game.terrain_height(w.x, w.z)), main.player.global_position.y])
		cam.global_position = main.player.global_position + Vector3(30, 35, 30)
		cam.look_at(main.player.global_position, Vector3.UP)
		cam.current = true
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		im.resize(800, int(800.0 * im.get_height() / im.get_width()))
		im.save_jpg(out + "/spot_%d.jpg" % i, 0.85)
		cam.current = false
	get_tree().quit()
