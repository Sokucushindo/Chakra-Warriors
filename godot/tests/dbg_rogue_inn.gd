extends Node
## Kaçak, gece, büyük köylerin hanına girer (Discord: hana girince 1 sn içeridekiler görünüp oyun çöküyor)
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
	Game.profile["rank"] = 2
	Game.profile["level"] = 60
	Orgs._defect_apply()
	await _w(1.0)
	Hud.close_dialog()
	var vids = OS.get_environment("VIDS").split(",") if OS.get_environment("VIDS") != "" else PackedStringArray(["suna", "kiri", "kumo", "iwa", "kusa"])
	for vid in vids:
		var v = Game.village(vid)
		var c = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
		pl.global_position = c + Vector3(0, 30, 0)
		pl.reset_physics_interpolation()
		await _w(10.0)
		Game.world.env.time_of_day = 0.9
		var best = null
		var bd = 1e9
		for it in Interact.items:
			if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "inn" and it["pos"].distance_to(c) < bd:
				bd = it["pos"].distance_to(c)
				best = it
		if best == null:
			print("RI %s han yok" % vid)
			continue
		pl.global_position = best["pos"] + Vector3(0, 0.5, 2)
		pl.reset_physics_interpolation()
		await _w(3.0)
		print("RI %s hana giriyor (%.0f m)" % [vid, bd])
		await Interiors.inst.enter(best)
		await _w(6.0)
		print("RI %s icerde %s" % [vid, Interiors.inst.inside])
		get_viewport().get_texture().get_image().save_png("res://../_tmp/rh/inn_%s.png" % vid)
		await Interiors.inst.exit()
		await _w(1.0)
	print("RI bitti")
	get_tree().quit()
