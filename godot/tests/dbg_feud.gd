extends Node
## Kan davası: savaşsız Kage öldürme -> savaş ilanı, köye girişte alarm, sivillerin bir kısmı saldırır
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 999999.0
	pl.hp = 999999.0
	var hm := Progress.home()
	print("FD once savas=", WorldRelations.at_war(hm, "suna"))
	Kage.kage_killed("suna", true)
	print("FD sonra savas=", WorldRelations.at_war(hm, "suna"), " davasi=", Orgs.feud_on("suna"), " kusatma=", LazyFx.g("VillageFall").siege("suna"))
	var v = Game.village("suna")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var at: Vector3 = Missions.open_ground(c + Vector3(25, 0, 25), 20.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.respawn(at)
	await _w(8.0)
	print("FD alarm=", Orgs.blood_on("suna"))
	var roles := {}
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and is_instance_valid(n):
			var key := "%s ninja=%s davali=%s yas=%d" % [n.role, str(LazyFx.g("Friends").is_ninja(n)), str(Orgs.feud_on(LazyFx.g("VillageFall").vid_at(n.global_position, 1.08))), int(float(n.look.get("years", 30.0)) / 10) * 10]
			roles[key] = int(roles.get(key, 0)) + 1
	for k2 in roles:
		print("FD tur ", k2, " x", roles[k2])
	var best = null
	var bd := 99999.0
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and is_instance_valid(n) and n.role == "walker" and not LazyFx.g("Friends").is_ninja(n):
			var dd: float = n.global_position.distance_to(pl.global_position)
			if dd < bd:
				bd = dd
				best = n
	if best:
		var q: Vector3 = best.global_position + Vector3(2, 0, 0)
		pl.respawn(q + Vector3.UP * 0.3)
	var hp0: float = pl.hp
	for k in 4:
		await _w(5.0)
		var att := 0
		var flee := 0
		var near := 0
		var allv := 0
		var mind := 99999.0
		for n in get_tree().get_nodes_in_group("talkers"):
			if n is Villager and is_instance_valid(n):
				allv += 1
				mind = minf(mind, n.global_position.distance_to(pl.global_position))
		print("FD koylu toplam=%d en_yakin=%.0f m" % [allv, mind])
		for n in get_tree().get_nodes_in_group("talkers"):
			if n is Villager and is_instance_valid(n) and n.global_position.distance_to(pl.global_position) < 45.0:
				near += 1
				if n._ff == 1:
					att += 1
				elif n._ff == 0:
					flee += 1
		print("FD t=%d yakin=%d saldiran=%d kacan/diger=%d can_kaybi=%.0f alarm=%s" % [(k + 1) * 5, near, att, flee, hp0 - pl.hp, str(Orgs.blood_on("suna"))])
	var img = get_viewport().get_texture().get_image()
	img.save_png("res://../_tmp/feud.png")
	get_tree().quit()
