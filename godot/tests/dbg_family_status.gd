extends Node
## Aile durumu (Discord yaparque.png): eski yarası kalmış, göreve çıkmış aile üyesi — liste ve Aile sekmesi aynı mı. "FS ..."
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	var F = LazyFx.g("Friends")
	var now := Time.get_unix_time_from_system()
	F.all()["f950"] = {"name": "Test Anne", "injury": "kırık kol", "inj_away": now - 3000.0, "away": now + 600.0, "status": "", "look": {"gender": "f"}}
	F.all()["f951"] = {"name": "Test Baba", "injury": "kırık kol", "inj_away": now + 600.0, "away": now + 600.0, "status": "", "look": {"gender": "m"}}
	for id in ["f950", "f951"]:
		var f: Dictionary = F.all()[id]
		print("FS %s: hastanede=%s aile_sekmesi='%s'" % [f["name"], F.in_hospital(f), F.where_text(id)])
	get_tree().quit()
