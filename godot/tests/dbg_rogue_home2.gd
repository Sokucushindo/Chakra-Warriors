extends Node
## Kaçak + gece + eş + çocuklar + aile: KENDİ evine kapıdan (F) gir, içeride 25 sn kal (Discord: 1 sn görüp çöküyor)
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
	await _w(1.0)
	var F = LazyFx.g("Friends")
	if OS.get_environment("NOSPOUSE") == "":
		var sid = F._make_friend("Haruno Emi", "", {"gender": "f"}, 90, "Eşin")
		F.all()[sid]["romance"] = "eş"
		F.all()[sid]["love"] = 90
		F.all()[sid]["village"] = "konoha"
		Game.profile["spouse"] = sid
		Game.profile["children"] = [{"name": "Test Kenta", "gender": "m", "born": Time.get_unix_time_from_system() - 300.0, "clans": []}, {"name": "Test Yui", "gender": "f", "born": Time.get_unix_time_from_system() - 5000.0, "clans": []}]
	Game.profile["rank"] = 2
	Game.profile["level"] = 60
	Orgs._defect_apply()
	await _w(1.0)
	Hud.close_dialog()
	Game.world.env.time_of_day = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.92
	var door = null
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "home_player":
			door = it
	if door == null:
		print("RK ev kapisi yok")
		get_tree().quit()
		return
	pl.global_position = door["pos"] + Vector3(0, 0.5, 2.5)
	pl.reset_physics_interpolation()
	await _w(6.0)
	Hud.close_dialog()
	print("RK kacak %s eve giriyor" % str(Orgs.is_rogue()))
	Progress.interact(door)
	for k in 25:
		await _w(1.0)
		if k < 4 or k % 5 == 0:
			print("RK %d sn icerde %s kisi %d" % [k, Interiors.inst.inside, Interiors.inst.npcs.size()])
	get_viewport().get_texture().get_image().save_png("res://../_tmp/rh/home_rogue.png")
	print("RK bitti")
	get_tree().quit()
