extends Node
## Kaçak + gece: köy DIŞI hanlar (içeride insan var) + kaçak sığınağı; kapıdan F ile gir, içeride 15 sn bekle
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
	Game.world.env.time_of_day = 0.9
	# dünyadaki tüm han kapıları: köy dışı olanlar
	var rooms := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter":
			rooms[String(it.get("room", ""))] = int(rooms.get(String(it.get("room", "")), 0)) + 1
	print("RJ oda turleri ", rooms)
	var outs: Array = []
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["inn", "rogue_hideout", "teahouse", "ramen"]:
			var vid = String(LazyFx.g("VillageFall").vid_at(it.get("out", it["pos"]), 1.08))
			if vid == "" or String(it.get("room", "")) == "rogue_hideout":
				outs.append(it)
	print("RJ koy disi kapi: %d" % outs.size())
	var n := 0
	for it in outs:
		if n >= int(OS.get_environment("NMAX") if OS.get_environment("NMAX") != "" else "5"):
			break
		n += 1
		pl.global_position = it["pos"] + Vector3(0, 0.5, 2)
		pl.reset_physics_interpolation()
		await _w(8.0)
		Hud.close_dialog()
		print("RJ %s giriyor %s" % [String(it.get("room", "")), str(it["pos"])])
		Progress.interact(it)
		for k in 15:
			await _w(1.0)
			if k == 1:
				print("RJ icerde %s kisi %d" % [Interiors.inst.inside, Interiors.inst.npcs.size()])
		print("RJ 15 sn tamam")
		if Interiors.inst.inside != "":
			await Interiors.inst.exit()
		await _w(1.0)
	print("RJ bitti")
	get_tree().quit()
