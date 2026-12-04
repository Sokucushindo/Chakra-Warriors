extends Node
## Demir Ülkesi açık zirve köşkü (2026-12-05 elle 3B): birkaç açıdan
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	var v = Game.village("tetsu")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var hp := Vector3(c.x, 0, c.z + 101.0)
	hp.y = Game.terrain_height(hp.x, hp.z)
	main.player.respawn(hp + Vector3(0, 1, -30))
	await _w(30.0)
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Hud.show_game_hud(false)
	main.player.visible = false
	var cam := Camera3D.new()
	cam.fov = 60
	main.add_child(cam)
	cam.current = true
	var i := 0
	for o in [Vector3(0, 6, 38), Vector3(30, 10, 30), Vector3(-28, 4, 22), Vector3(10, 2.2, 14), Vector3(40, 26, 20), Vector3(0, 3, 0)]:
		cam.global_position = hp + o
		cam.look_at(hp + Vector3(0, 6, 0) if o.length() > 5.0 else hp + Vector3(0, 9, 9))
		await _w(0.8)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/th_%d.png" % i)
		i += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
