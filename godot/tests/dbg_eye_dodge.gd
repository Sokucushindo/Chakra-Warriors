extends Node
## Göz kaçınması ölçümü: EMS / MS / 3 tomoe açıkken 200 hafif + 200 ağır + 200 jutsu darbesi; kaçınılan sayısı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(0, 0.2, -3)
	e.attack_cd = 999.0
	for ei in [2, 3, 4]:
		Cheats.give_eye(ei, 2, 0)
		await _w(0.3)
		var ey = pl.combat.modes.eyes
		if not ey.active:
			ey.toggle()
		await _w(0.5)
		if ei >= 3:
			ey.open_ms()
			await _w(1.6)
		var res := []
		for kind in ["light", "heavy", "jutsu"]:
			var n := 0
			for i in 200:
				pl.hp = pl.max_hp
				pl.combat.invuln = 0.0
				var info := {"dmg": 1.0, "attacker": e, "kind": "heavy" if kind != "light" else "light"}
				if kind == "jutsu":
					info["element"] = "katon"; info["jutsu"] = "katon_goukakyuu"
				var h0: float = pl.hp
				var p0: Vector3 = pl.global_position
				pl.take_hit(info)
				if pl.hp >= h0:
					n += 1
				pl.global_position = p0
			res.append("%s %d/200" % [kind, n])
		print("ED goz=%s aktif=%s sans=%.2f -> %s" % [Cheats.EYES[ei][2], ey.active, ey.dodge_chance(), ", ".join(res)])
	get_tree().quit()
