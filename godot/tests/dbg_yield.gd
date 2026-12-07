extends Node
## Kaçak pes etme: pencere seçimsiz kapanınca dövüşe döner mi, bir daha pes eder mi (2026-12-08)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	Cheats.set_on("god", true)
	var pl = main.player
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1)
	var a = WorldPeople.arch_of(cands[0])
	a.erase("world_person")
	a["no_world"] = true
	a["kind"] = "rogue"
	a["respawn"] = false
	a["name"] = "Kaçak Deneme"
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	var p: Vector3 = pl.global_position + pl.face_dir() * 4.0
	e.global_position = Vector3(p.x, Game.ground_height(p.x, p.z) + 0.3, p.z)
	await _w(1.5)
	RogueBonds.yield_to(e)
	await _w(1.0)
	print("YLD pes: takım=%s savaşçı=%s pencere=%s" % [e.team, str(e.is_in_group("fighters")), str(Hud.dialog_open())])
	Hud.close_dialog()   # Esc / Kapat
	await _w(1.2)
	print("YLD kapatınca: takım=%s savaşçı=%s düşman=%s durum=%s" % [e.team, str(e.is_in_group("fighters")), str(Combat.hostile(pl, e)), e.state])
	var hp0: float = e.hp
	e.take_hit({"dmg": 30.0, "attacker": pl, "kind": "light"})
	await _w(0.5)
	print("YLD vurunca: can %.0f -> %.0f  spareable=%s" % [hp0, e.hp, str(RogueBonds.spareable(e, {"attacker": pl}))])
	get_tree().quit()
