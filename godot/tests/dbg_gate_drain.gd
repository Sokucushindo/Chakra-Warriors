extends Node
## Sekiz Kapı can bedeli: Güç 10 ve 60'ta 5. ve 7. kapıda 10 sn'de giden can (%)
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	LegendPaths.set_state("kapi", LegendPaths.JOINED)
	for pw in [10.0, 60.0]:
		var avg = 100.0 * pow(pw / 100.0, 1.0 / 0.7)
		Game.profile["mastery"] = {"ninjutsu": avg, "taijutsu": avg, "chakra": avg, "dayaniklilik": avg}
		Mastery.refresh_level(Game.profile)
		pl.apply_profile_stats()
		for g in [5, 7]:
			pl.combat.modes.gates = 0
			for k in g:
				pl.combat.modes.next_gate()
			pl.hp = pl.max_hp
			await get_tree().create_timer(10.0).timeout
			print("GD guc=%d kapi=%d maxhp=%.0f 10sn_kayip=%.1f%%" % [Game.profile["level"], pl.combat.modes.gates, pl.max_hp, 100.0 * (1.0 - pl.hp / pl.max_hp)])
			pl.combat.modes.gates = 7
			pl.combat.modes.next_gate()
			await get_tree().create_timer(0.5).timeout
	get_tree().quit()
