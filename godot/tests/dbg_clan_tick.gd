extends Node
## Klan sakinleri güncellemesinin (1,5 sn'de bir) hangi parçası pahalı? Konoha klan mahallesinde parça parça süre.
var main: Node
var pl: Player


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	pl = main.player
	await _wait(3.0)
	Hud.close_dialog()
	var v = Game.village("konoha")
	var p = Game.from_map(Vector2(v["x"], v["y"]) + Vector2(0, -60))
	p.y = Game.ground_height(p.x, p.z) + 0.1
	pl.respawn(p)
	await _wait(12.0)
	var cw = ClanWorld
	print("CT cw=", cw, " nodes=", get_tree().get_node_count())
	for k in 3:
		var t := Time.get_ticks_usec()
		var life = cw._life()
		var a := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var here = cw._village_here(pl.global_position)
		var b := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var nres := 0
		for vid in cw._groups:
			for g in cw._groups[vid]:
				g["nodes"] = (g["nodes"] as Array).filter(func(r): return is_instance_valid(r) and not r.is_queued_for_deletion())
				nres += g["nodes"].size()
		var c := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var gs = cw._groups_of(here) if not here.is_empty() else []
		var d := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		cw._tick_residents()
		var e := Time.get_ticks_usec() - t
		print("CT find_child=%.2f village_here=%.2f filter=%.2f groups_of=%.2f tick=%.2f ms  res=%d groups=%d life=%s" % [a / 1000.0, b / 1000.0, c / 1000.0, d / 1000.0, e / 1000.0, nres, gs.size(), life != null])
		await _wait(0.5)
	print("CT bitti")
	get_tree().quit()


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await get_tree().process_frame
