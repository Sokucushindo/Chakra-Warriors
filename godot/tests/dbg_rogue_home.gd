extends Node
## Kaçakken eve girince çökme / donma: kendi evi ve köydeki başka evler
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
	var sid = F._make_friend("Haruno Emi", "", {"gender": "f"}, 90, "Eşin")
	F.all()[sid]["romance"] = "eş"
	F.all()[sid]["love"] = 90
	F.all()[sid]["village"] = "konoha"
	Game.profile["spouse"] = sid
	Game.profile["children"] = [{"name": "Test Kenta", "gender": "m", "born": Time.get_unix_time_from_system() - 300.0, "clans": []}, {"name": "Test Yui", "gender": "f", "born": Time.get_unix_time_from_system() - 5000.0, "clans": []}]
	Game.world.env.time_of_day = 0.9
	print("RH es %s" % F.spouse_id())
	Game.profile["rank"] = 2
	Game.profile["level"] = 60
	Orgs._defect_apply()
	await _w(1.0)
	Hud.close_dialog()
	var rooms := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and not rooms.has(String(it.get("room", ""))) and String(it.get("room", "")) in ["inn", "teahouse", "bbq", "pharmacy", "weapon_shop", "tailor", "gamble", "scrolls", "hospital"]:
			rooms[String(it.get("room", ""))] = it
	var kinds := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter":
			kinds[String(it.get("room", ""))] = true
	print("RH oda turleri %s" % str(kinds.keys()))
	for rk in rooms:
		var it = rooms[rk]
		pl.global_position = it["pos"] + Vector3(0, 0.5, 2)
		pl.reset_physics_interpolation()
		await _w(2.0)
		print("RH giriyor %s" % rk)
		await Interiors.inst.enter(it)
		await _w(8.0)
		print("RH icerde %s" % Interiors.inst.inside)
		get_viewport().get_texture().get_image().save_png("res://../_tmp/rh/%s.png" % rk)
		await Interiors.inst.exit()
		await _w(1.5)
	print("RH bitti")
	get_tree().quit()
