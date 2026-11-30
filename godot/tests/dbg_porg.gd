extends Node
## Kendi örgütün (amaçlar, alım, tick) + Akatsuki kurma / liderlik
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
	Game.profile["level"] = 200
	var PO = LazyFx.g("PlayerOrg")
	for g in PO.GOALS:
		Game.profile.erase("porg")
		PO._create(g, "iwa" if g == "kakumei" else "")
		Hud.close_dialog()
		var cs: Array = PO.candidates()
		var n0: int = 0
		for p in cs.slice(0, 3):
			Game.profile["level"] = 400
			PO._invite(String(p["id"]))
			Hud.close_dialog()
		Game.profile["level"] = 200
		PO._t = 0.0
		PO.tick(0.1)
		print("PO ", g, ": aday=", cs.size(), " ", cs.slice(0, 3).map(func(p): return "%s(%d,%s)" % [p["name"], p["level"], p.get("clan", "")]), " üye=", PO.members().size(), " güç=", PO.power(), " kasa=", PO.D()["funds"])
	PO._create("kariudo", "")
	Hud.close_dialog()
	# Akatsuki: oyuncu kurar
	Orgs._defect_apply()
	await _w(0.5)
	Hud.close_dialog()
	if WorldAkatsuki.exists():
		WorldAkatsuki._dissolve("test")
	Game.profile.erase("porg")
	PO.table()
	await _w(0.2)
	print("PO kuruluş seçenekleri=", Hud.last_options.map(func(o): return String(o["label"])))
	WorldAkatsuki.found_by_player()
	print("PO Akatsuki: lider oyuncu=", WorldAkatsuki.player_leads(), " üye mi=", WorldAkatsuki.player_in())
	WorldAkatsuki.world_tick()
	WorldAkatsuki.boss_dialog()
	await _w(0.2)
	print("PO lider penceresi: ", Hud.last_dialog.replace("\n", " ").substr(0, 160), " | ", Hud.last_options.map(func(o): return String(o["label"])))
	WorldAkatsuki._recruit_pick()
	await _w(0.2)
	print("PO yüzük adayları=", Hud.last_options.map(func(o): return String(o["label"])))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
