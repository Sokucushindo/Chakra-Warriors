extends Node
## Göz tuşu teknikleri ustalık veriyor mu: Rinnegan'la Shinra Tensei (sağ) + Banshō Ten'in (sol) -> ustalık / kullanım sayısı farkı (EYM satırı)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	Game.profile["look"]["eye_r"] = {"kind": 6, "lvl": 3, "id": "goz_rinnegan", "origin": "uyanis"}
	Game.profile["look"]["eye_l"] = {"kind": 6, "lvl": 3, "id": "goz_rinnegan", "origin": "uyanis"}
	var e = Enemy.new()
	e.setup(Enemy.archetype("rogue", 0))
	e.max_hp = 99999.0
	e.hp = 99999.0
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 8.0
	e.home = e.global_position
	var eyes = pl.combat.modes.eyes
	var m0: Dictionary = (Game.profile.get("mastery", {}) as Dictionary).duplicate()
	for side in ["sag", "sol"]:
		pl.chakra = 9999.0
		eyes.cd[side] = 0.0
		await get_tree().create_timer(6.0).timeout   # Tendō dolumu
		eyes.use_skill(side)
	await get_tree().create_timer(1.0).timeout
	var m1: Dictionary = Game.profile.get("mastery", {})
	var diff := {}
	for k in m1:
		var d: float = float(m1[k]) - float(m0.get(k, 0.0))
		if absf(d) > 0.0001:
			diff[k] = snappedf(d, 0.001)
	print("EYM fark=%s jcast=%s" % [str(diff), str(Game.profile.get("jcast", {}))])
	get_tree().quit()
