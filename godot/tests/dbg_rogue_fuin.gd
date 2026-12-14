extends Node
## Discord 2026-12-14: kaçak Kara Parşömenci'den mühür tekniği öğrenebiliyor mu
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	Game.profile["level"] = 60
	Orgs.defect()
	await get_tree().create_timer(1.0).timeout
	Hud.close_dialog()
	for rep in [0, 950]:
		Exams.flags()["infamy"] = rep
		var fo: Array = Progress.trainer_options(["fuin"])
		print("RF rep=%d kacak=%s etkin_rutbe=%d mühür_secenek=%d: %s" % [rep, str(Orgs.is_rogue()), LazyFx.g("Gear").eff_rank(Game.profile), fo.size(), ", ".join(fo.map(func(o): return String(o["label"]).split(" [")[0]))])
	Orgs.rogue_shop("rogue_scrolls")
	await get_tree().create_timer(0.5).timeout
	main.shot("rogue_fuin")
	get_tree().quit()
