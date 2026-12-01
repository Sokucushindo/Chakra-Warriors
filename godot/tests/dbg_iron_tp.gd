extends Node
## Demir Ülkesi bölge ışınlanması: gömülme yok, oyuncu yürüyebiliyor + alet [T] döngüsünden çıkarma
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	# alet döngüsü: kunai + shuriken + senbon; kunai ve shuriken çıkarılır -> T hep senbon
	var pr = Game.profile
	pr["inventory"]["senbon"] = 1
	pr["tool_off"] = ["kunai", "shuriken"]
	pr["throw_sel"] = "senbon"
	var seen := {}
	for i in 5:
		var ev = InputEventAction.new()
		ev.action = "tool_next"
		ev.pressed = true
		main._route(ev)
		seen[pr["throw_sel"]] = true
	print("TOOLCYCLE ", seen.keys())
	pr["tool_off"] = []
	# bölge ışınlanması
	var c: Dictionary = {}
	for cc in Game.world_info["countries"]:
		if cc["id"] == "iron":
			c = cc
	var t0 = Time.get_ticks_msec()
	await main.travel_to_map(float(c["x"]), float(c["y"]), String(c["name"]))
	print("TP ms ", Time.get_ticks_msec() - t0)
	main.shot_dir = ProjectSettings.globalize_path("res://../_tmp")
	var w0 = Time.get_ticks_msec()
	while main.loading != null and Time.get_ticks_msec() - w0 < 60000:
		await get_tree().process_frame
	print("LOADWAIT ", Time.get_ticks_msec() - w0)
	await get_tree().create_timer(2.0).timeout
	await main.shot("iron_tp0")
	var pl = Game.player
	var p0 = pl.global_position
	print("STATE phys ", pl.is_physics_processing(), " lock ", pl.input_locked, " vel ", pl.velocity, " paused ", Game.paused, " tree ", get_tree().paused)
	print("POS ", p0, " ground ", Game.ground_height(p0.x, p0.z), " floor ", pl.is_on_floor())
	Input.action_press("forward")
	await get_tree().create_timer(2.0).timeout
	Input.action_release("forward")
	print("MOVED ", pl.global_position.distance_to(p0), " y ", pl.global_position.y)
	await main.shot("iron_tp")
	get_tree().quit()
