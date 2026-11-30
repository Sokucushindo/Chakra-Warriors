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
	var pl = main.player
	var base: Vector3 = pl.global_position + Vector3(0, 0, -6)
	var looks := []
	for c in ["hyuga", "nara", "akimichi"]:
		var lk: Dictionary = ClanWorld.clan_look(c, "chunin", "konoha", false, "adult")
		print("SH ", c, " set=", lk.get("set", ""), " pants_style=", lk.get("pants_style", ""), " sandal=", lk.get("sandal", ""), " legs=", lk.get("leg_style", ""))
		looks.append(lk)
	var vs := []
	for i in 3:
		var v = load("res://scripts/actors/villager.gd").new()
		v.role = ["guard", "keeper", "wander"][i]
		var o: Dictionary = (looks[i] as Dictionary).duplicate()
		o["whole"] = true
		v.look_extra = o
		main.add_child(v)
		var p := base + Vector3((i - 1) * 1.4, 0, 0)
		p.y = Game.ground_height(p.x, p.z)
		v.global_position = p
		vs.append(v)
	await _w(5.0)
	for v in vs:
		v.set_physics_process(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 40
	cam.global_position = base + Vector3(0, 1.0, -4.0)
	cam.look_at(base + Vector3(0, 0.8, 0))
	pl.global_position = base + Vector3(0, 0, 10)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/shin.png")
	print("SH ok")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
