extends Node
## Örgüt nöbetçisi (team player + post): oyuncuya saldıran düşmana giriyor mu, sonra nöbet yerine dönüyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	var at0 = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 80.0)
	at0.y = Game.ground_height(at0.x, at0.z) + 0.3
	pl.respawn(at0)
	pl.max_hp = 1.0e6
	pl.hp = pl.max_hp
	await _w(1.0)
	# nöbetçi: orgs._org_guards ile aynı kurulum
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 2)
	var a: Dictionary = WorldPeople.arch_of(cands[0])
	a.erase("world_person")
	a["respawn"] = false
	var g := Enemy.new()
	g.setup(a)
	get_tree().current_scene.add_child(g)
	var gq = at0 + Vector3(14, 0, 0)
	gq.y = Game.ground_height(gq.x, gq.z)
	g.global_position = gq
	g.home = gq
	g.wander_to = gq
	g.team = "player"
	g.set_meta("porg_guard", "x")
	g.set_meta("post", true)
	await _w(1.0)
	# saldırgan: oyuncuya yönelmiş av-ninjası
	var b = Enemy.archetype("genin_rival", 0)
	b["respawn"] = false
	var e := Enemy.new()
	e.setup(b)
	get_tree().current_scene.add_child(e)
	var eq = at0 + Vector3(-6, 0, -8)
	eq.y = Game.ground_height(eq.x, eq.z)
	e.global_position = eq
	e.target = pl
	for i in 8:
		await _w(1.0)
		print("PG t=%d nöbetçi hedef=%s durum=%s düşmana=%.1f yerinden=%.1f düşman can=%.0f/%.0f" % [i + 1, (g.target.name if g.target else "yok"), g.state,
			g.global_position.distance_to(e.global_position) if is_instance_valid(e) else -1.0, g.global_position.distance_to(gq), e.hp if is_instance_valid(e) else 0.0, e.max_hp if is_instance_valid(e) else 0.0])
	if is_instance_valid(e):
		e.take_hit({"dmg": 1.0e7, "attacker": pl, "kind": "heavy"})
	for i in 8:
		await _w(1.0)
	print("PG düşman bitti: nöbetçi durum=%s yerinden=%.1f" % [g.state, g.global_position.distance_to(gq)])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
