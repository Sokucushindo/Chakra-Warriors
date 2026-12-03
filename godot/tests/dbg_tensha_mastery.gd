extends Node
## Discord: Tensha Fūin: Amaterasu taijutsu ustalığı veriyor mu? Atış + tetiklenme boyunca ustalık değişimleri (TM satırları)
var main: Node


func _m() -> Dictionary:
	return (Game.profile.get("mastery", {}) as Dictionary).duplicate()


func _diff(a: Dictionary, b: Dictionary) -> String:
	var s := ""
	for k in b:
		var d = float(b[k]) - float(a.get(k, 0.0))
		if absf(d) > 0.0001:
			s += "%s %+.3f  " % [k, d]
	return s


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	var pl = main.player
	Gear.grant(Game.profile, "goz_mangekyo", "sag_goz", null, null, {"lvl": 3})
	Gear.grant(Game.profile, "goz_mangekyo", "sol_goz", null, null, {"lvl": 3})
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	pl.combat.modes.eyes.open_ms()
	await get_tree().create_timer(1.5).timeout
	pl.max_hp = 99999.0; pl.hp = 99999.0; pl.chakra = 9999.0
	var e = Enemy.new()
	e.setup(Enemy.archetype("rogue", 0))
	e.max_hp = 99999.0; e.hp = 99999.0
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 8.0
	e.home = e.global_position
	e.set_physics_process(false)
	await get_tree().create_timer(0.5).timeout
	pl.combat.lock_target = e
	Game.profile["mastery"] = Game.profile.get("mastery", {})
	Game.profile["mastery"]["ninjutsu"] = 40.0
	print("TM ms_on=%s" % pl.combat.modes.eyes.ms_on)
	var m0 = _m()
	pl.combat.begin_cast("tensha_fuin_amaterasu")
	await get_tree().create_timer(2.5).timeout
	var m1 = _m()
	print("TM atis sonrasi: action='%s' msg='%s' | %s" % [pl.combat.action, Hud.msg_lbl.text, _diff(m0, m1)])
	# hedef görüşten çıkıp geri gelsin: arkanı dön, sonra yeniden bak
	pl.rotation.y += PI
	await get_tree().create_timer(1.0).timeout
	pl.rotation.y -= PI
	await get_tree().create_timer(8.0).timeout
	var m2 = _m()
	print("TM tetik sonrasi: hedef_hasar=%.0f | %s" % [99999.0 - e.hp, _diff(m1, m2)])
	get_tree().quit()
