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
	var it := {}
	for x in Interact.items:
		if String(x.get("room", "")) == "secret_hq":
			it = x
	print("AD kapı=", it.get("pos"), " çıkış=", it.get("out"), " fark=", (it["pos"] as Vector3).distance_to(it.get("out", it["pos"])))
	var p: Vector3 = it["pos"]
	main.player.respawn(p + Vector3(0, 0, 6))
	await _w(3.0)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	Hud.show_game_hud(false)
	cam.global_position = p + Vector3(6, 6, 18)
	cam.look_at(p + Vector3(0, 3, -4))
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ad_door.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
