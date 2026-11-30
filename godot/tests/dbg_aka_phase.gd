extends Node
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
	var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = String(cs[0]["id"])
	cs[0]["eye"] = [0, 0]
	d["slots"] = [String(cs[0]["id"]), "player", String(cs[1]["id"]), String(cs[2]["id"]), String(cs[3]["id"]), String(cs[4]["id"]), "", "", "", ""]
	d["me"] = {"ring": 1}
	d["phase"] = "kane"
	d["assign"] = {}
	d["funds"] = 1500000
	d["cave"] = WorldAkatsuki._pick_cave()
	Orgs.flags()["rogue"] = true
	WorldAkatsuki._phase()
	WorldAkatsuki._hunt()
	print("PH dönem=", d["phase"], " takım hedefleri=", d["assign"], " lider gözü=", cs[0]["eye"])
	# oyuncu Rinnegan'sız meydan okuyamaz / kuramaz
	WorldAkatsuki.found_by_player()
	print("PH oyuncu kurma: ", Hud.last_dialog)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
