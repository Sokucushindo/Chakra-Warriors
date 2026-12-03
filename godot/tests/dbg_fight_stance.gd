extends Node
## Savaş duruşu yalnız isabette (2026-12-02): havaya vuruş -> kapalı; antrenman kuklasına isabet -> açık; 6 sn sonra kapanır
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	await _w(1.0)
	var a2: Dictionary = Enemy.archetype("rogue", 0)
	a2["respawn"] = false
	var e := Enemy.new()
	e.setup(a2)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(8, 0.5, 0)
	e.attack_cd = 999.0
	e.target = null
	e.process_mode = Node.PROCESS_MODE_DISABLED   # yalnız yakında dursun (saldırmasın)
	await _w(1.0)
	print("FS yakinda dusman (vurus yok): muzik=%s" % main._music_state())
	pl.combat.attack()
	await _w(0.6)
	print("FS havaya vurus: fight_on=%s muzik=%s" % [pl.model.fight_on, main._music_state()])
	e.queue_free()
	var d := TrainingDummy.new()
	get_tree().current_scene.add_child(d)
	d.global_position = pl.global_position - pl.face_dir() * -1.2 + pl.face_dir() * 1.2
	await _w(0.3)
	d.take_hit({"dmg": 5.0, "kind": "light", "attacker": pl, "dir": pl.face_dir()})
	await _w(0.4)
	print("FS kuklaya isabet: fight_on=%s muzik=%s" % [pl.model.fight_on, main._music_state()])
	await _w(6.0)
	print("FS 6 sn sonra: fight_on=%s" % pl.model.fight_on)
	get_tree().quit()
