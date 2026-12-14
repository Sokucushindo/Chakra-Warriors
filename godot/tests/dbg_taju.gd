extends Node
## Tajū Kage Bunshin: klonlar sahibine bağlı mı, süresiz mi, chakra yiyor mu (12 sn izler); chakra bitince dağılıyor mu
var main: Node


func _cl() -> Array:
	return get_tree().get_nodes_in_group("fighters").filter(func(f): return f is ShadowClone and not f.dead)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "uzun", "hair": Color(0.85, 0.8, 0.5), "top": Color(0.3, 0.3, 0.35), "pants": Color(0.1, 0.1, 0.12), "skin": Color(1.0, 0.86, 0.72), "eye": Color(0.2, 0.4, 0.9)}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 120.0)
	pl.respawn(at)
	await get_tree().create_timer(1.0).timeout
	Game.profile["learned"] = Game.profile.get("learned", []) + ["taju_kage_bunshin_no_jutsu"]
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in ["ninjutsu", "chakra", "genjutsu", "taijutsu", "speed", "strength"]:
		Game.profile["mastery"][k] = 60.0
	pl.max_chakra = 400.0
	pl.chakra = 400.0
	pl.combat.cooldowns.clear()
	pl.combat.begin_cast("taju_kage_bunshin_no_jutsu")
	await get_tree().process_frame
	print("TAJU atis: eylem '%s', mesaj '%s'" % [str(pl.combat.action), Hud.msg_lbl.text])
	await get_tree().create_timer(2.0).timeout
	var c0 = pl.chakra
	var cl = _cl()
	var bound = cl.filter(func(f): return f.owner_f == pl and not f.timed).size()
	print("TAJU 2sn: klon %d, sahibine bagli+suresiz %d, chakra %.0f" % [cl.size(), bound, pl.chakra])
	for s in [4, 8, 12]:
		await get_tree().create_timer(4.0).timeout
		print("TAJU %dsn: klon %d, chakra %.0f (2. saniyeden beri -%.1f/sn)" % [s + 2, _cl().size(), pl.chakra, (c0 - pl.chakra) / float(s)])
	pl.chakra = 1.0
	await get_tree().create_timer(1.0).timeout
	print("TAJU chakra bitince: klon %d" % _cl().size())
	get_tree().quit()
