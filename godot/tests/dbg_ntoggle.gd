extends Node
## N: silah kınındayken saldırı taijutsu (silah çekilmez), çekiliyken kenjutsu (NT satırları)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl: Player = main.player
	var pr = Game.profile
	var vs = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(vs["x"] + float(vs["r"]) + 400, vs["y"])))
	await _w(1.5)
	Gear.grant(pr, "katana", "sag")
	pr["weapon_drawn"] = true
	Gear.apply_look(pr)
	pl.rebuild_model()
	await _w(2.0)
	for k in 2:
		pl.combat.toggle_weapon()
		await _w(1.5)
		var c0: Dictionary = pl.combat._combo_base(0)
		pl.combat.attack()
		await _w(0.6)
		print("NT drawn=%s model_drawn=%s kombo_reach=%.2f dmg=%.2f keys=%s" % [pr["weapon_drawn"], pl.model.drawn, float(c0["reach"]), float(c0["dmg"]), str(c0.has("keys"))])
		await _w(1.5)
	get_tree().quit()
