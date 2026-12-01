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
	Lang.apply("en")
	print("TC ", MissionWork.item_label("kâğıt fener"), " | ", Lang.t("%s topla (%d).") % [Lang.t("kâğıt fener").capitalize(), 1])
	print("TC buff: ", Lang.t(String(Buffs.NAMES["ev_yemegi"])), " / ", Lang.t(String(Buffs.NAMES["dinlenmis"])))
	print("TC sebep: ", Progress.reason_text("Güç 40 gerekli"), " | ", Progress.reason_text("Chūnin rütbesi gerekli"), " | ", Progress.reason_text("Katon doğası gerekli"))
	var p: Dictionary = WorldPeople.all().values().filter(func(q): return int(q["rank"]) == 1 and (q.get("log", []) as Array).size() > 0)[0]
	print("TC chūnin satırları: ", WorldDay.lines(p, "gezi"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
