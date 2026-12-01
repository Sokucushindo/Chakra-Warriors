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
	Game.profile["rank"] = 2
	Game.profile["level"] = 60
	var opts: Array = Progress.village_trainer_options("kusa")
	print("OL Kusagakure eğitmeni: ", opts.filter(func(o): return "Onid" in String(o["label"])).map(func(o): return String(o["label"])), " / toplam ", opts.size())
	print("OL öğrenme şartı: '", Progress.can_learn("katon_onidoro"), "'")
	var n := 0
	var k := 0
	for p in WorldPeople.all().values():
		if String(p["village"]) == "kusa" and "katon" in p["els"] and WorldPeople.alive(p):
			WorldPeople._learn(p)
			n += 1
			if "katon_onidoro" in p["jutsu"]:
				k += 1
	print("OL Kusagakure Katon ninjası=%d, Onidōrō bilen=%d" % [n, k])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
