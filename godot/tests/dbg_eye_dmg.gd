extends Node
## Göz tuşu Amaterasu / Kotoamatsukami dışı göz hasarı ustalıkla büyüyor mu: ustalık 0 ve 60'ta toplam hasar (EYD satırları)
var main: Node


func _run(pl: Node3D, mv: float) -> float:
	Game.profile["mastery"] = Game.profile.get("mastery", {})
	Game.profile["mastery"]["ninjutsu"] = mv
	Game.profile["mastery"]["dojutsu"] = mv
	var e = Enemy.new()
	e.setup(Enemy.archetype("rogue", 0))
	e.max_hp = 99999.0
	e.hp = 99999.0
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 8.0
	e.home = e.global_position
	e.set_physics_process(false)
	await get_tree().create_timer(0.5).timeout
	pl.combat.modes.eyes._amaterasu(e, true)
	await get_tree().create_timer(10.5).timeout
	var dealt: float = 99999.0 - e.hp
	e.queue_free()
	return dealt


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	var a: float = await _run(pl, 0.0)
	var b: float = await _run(pl, 60.0)
	var eyes = pl.combat.modes.eyes
	Game.profile["mastery"]["dojutsu"] = 0.0
	Game.profile["mastery"]["ninjutsu"] = 0.0
	var f0: float = eyes._eye_dmg(20.0)
	Game.profile["mastery"]["dojutsu"] = 60.0
	Game.profile["mastery"]["ninjutsu"] = 60.0
	var f1: float = eyes._eye_dmg(20.0)
	print("EYD amaterasu toplam: ustalik0 %.0f | ustalik60 %.0f" % [a, b])
	print("EYD itme (taban 20): ustalik0 %.1f | ustalik60 %.1f" % [f0, f1])
	get_tree().quit()
