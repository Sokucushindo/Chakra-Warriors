extends Node
## Kaçak Uchiha Konoha'da Naka Tapınağı: tatami → gizli salona inebiliyor mu, tablete ulaşıyor mu
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _w(1.0)
	Game.profile["rank"] = 2
	Game.profile["level"] = 60
	Orgs._defect_apply()
	await _w(1.0)
	Hud.close_dialog()
	var door = null
	for it in Interact.items:
		if String(it.get("room", "")) == "naka_shrine":
			door = it
	print("NK kapi %s" % str(door != null))
	pl.global_position = door["pos"] + Vector3(0, 0.5, 2)
	pl.reset_physics_interpolation()
	await _w(2.0)
	await Interiors.inst.enter(door)
	await _w(1.0)
	print("NK ic %s" % Interiors.inst.inside)
	var tat = null
	var tab = null
	for it in Interact.items:
		if String(it.get("kind", "")) == "naka_tatami":
			tat = it
		if String(it.get("kind", "")) == "naka_tablet":
			tab = it
	print("NK tatami %s tablet %s" % [str(tat != null), str(tab != null)])
	if tat:
		pl.global_position = tat["pos"] + Vector3(0, 0.2, 0)
		pl.reset_physics_interpolation()
		await _w(1.0)
		print("NK yakin etkilesim %s" % str(Interact.current.get("kind", "") if "current" in Interact and Interact.current is Dictionary else "?"))
		Progress.interact(tat)
		await _w(0.5)
		print("NK diyalog: %s / secenek %d" % [Hud.last_dialog.substr(0, 60), Hud.last_options.size()])
		if Hud.last_options.size() > 0:
			(Hud.last_options[0]["cb"] as Callable).call()
		await _w(3.0)
		print("NK sonrasi konum %s tablet uzakligi %.1f ic %s" % [pl.global_position, pl.global_position.distance_to(tab["pos"]) if tab else -1.0, Interiors.inst.inside])
		get_viewport().get_texture().get_image().save_png("res://../_tmp/nk/alt.png")
		await _w(3.0)
		print("NK 3sn sonra konum %s ic %s" % [pl.global_position, Interiors.inst.inside])
	get_tree().quit()
