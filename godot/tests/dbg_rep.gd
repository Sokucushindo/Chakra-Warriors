extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Game.profile.get_or_add("rep", {})["konoha"] = 900
	Game.profile.get_or_add("rep", {})["suna"] = 900
	Orgs.blood_alarm("suna")
	print("RP saldiri sonrasi suna %d" % Game.profile["rep"]["suna"])
	Orgs._defect_apply()
	print("RP kacak olunca konoha %d" % Game.profile["rep"]["konoha"])
	get_tree().quit()
