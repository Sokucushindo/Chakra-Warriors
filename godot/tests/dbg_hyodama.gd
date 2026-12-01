extends Node
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	Hud.show_game_hud(false)
	Game.world.env.time_of_day = 0.45
	var pl = main.player
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 200.0), 40.0)
	pl.respawn(at)
	await get_tree().create_timer(1.5).timeout
	var p: Vector3 = at + Vector3(0, 0, -7)
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = p + Vector3(0.6, 0.3, 0)
	e.attack_cd = 999.0
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 50
	cam.current = true
	load("res://scripts/combat/fx/hyodama_fx.gd").erupt(pl, p)
	var t0 := Time.get_ticks_msec()
	for at2 in [0.6, 1.9, 2.15, 2.4, 2.8]:
		while (Time.get_ticks_msec() - t0) / 1000.0 < at2:
			await get_tree().process_frame
		for v in [["yan", Vector3(6.0, 2.5, 4.0)], ["ust", Vector3(2.0, 6.5, 3.0)]]:
			cam.global_position = p + v[1]
			cam.look_at(p + Vector3.UP * 1.0)
			await RenderingServer.frame_post_draw
			await main.shot("hyo_%02d_%s" % [int(at2 * 10), v[0]])
	get_tree().quit()
