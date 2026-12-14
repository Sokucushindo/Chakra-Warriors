extends Node
## Suien NPC: teknik listesi + dövüşte attığı teknikler (Jutsu.execute izlenir)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	var c0: Vector3 = Exams.find_point(["training"], "taki") + Vector3(70, 0, 40)
	pl.respawn(c0 + Vector3(0, 1, 0))
	await _w(5.0)
	pl.max_hp = 1e7
	pl.hp = 1e7
	var a: Dictionary = ClanWorld.make_enemy("suien", 80, {})
	print("SA koy %s teknikler %s" % [a.get("village", "?"), str(a.get("jutsu", []))])
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(0, 0, -9)
	e.team = "enemy"
	e.target = pl
	var seen := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await _w(0.1)
		if e.has_meta("cast_id"):
			seen[String(e.get_meta("cast_id"))] = true
		if is_instance_valid(e):
			e.chakra = e.max_chakra
	print("SA atilan %s" % str(seen.keys()))
	print("SA oyuncu kaybi %.0f" % (1e7 - pl.hp))
	get_tree().quit()
