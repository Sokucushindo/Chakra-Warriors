extends Node
## Dikey dövüş (2026-12-05): duvarda vuruş = hedefe atılış, duvarda jutsu = geri sekip havada atış, duvarda kaçış = yana kayış (WF satırları)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await _w(9.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	var pl = main.player
	pl.chakra = 9999.0
	pl.max_chakra = 9999.0
	await _w(1.0)
	var f: Vector3 = pl.face_dir()
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 60, 2)
	cs.shape = bx
	wall.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	wall.add_child(mi)
	main.add_child(wall)
	wall.global_position = pl.global_position + f * 1.5 + Vector3.UP * 29.0
	wall.look_at(wall.global_position + f, Vector3.UP)
	var e := Enemy.new()
	e.setup(Enemy.archetype("rogue", 5))
	main.actors.add_child(e)
	e.global_position = pl.global_position - f * 7.0
	e.max_hp = 1e6; e.hp = 1e6
	e.set_physics_process(false)
	var base: Vector3 = pl.global_position
	# 1) duvardan vuruş
	pl._enter_wall(-f, false)
	pl.global_position = base + Vector3.UP * 4.0
	await _w(0.4)
	var hp0 = e.hp
	pl.combat.attack()
	print("WF vurus basladi action=%s air=%s wall=%s v=%s" % [pl.combat.action, pl.combat.air_attack, str(pl.wall_n), str(pl.velocity.snapped(Vector3.ONE * 0.1))])
	await _w(1.2)
	print("WF vurus sonu action=%s hasar=%.1f mesafe=%.1f" % [pl.combat.action, hp0 - e.hp, pl.global_position.distance_to(e.global_position)])
	# 2) duvardan jutsu
	await _w(1.0)
	pl.global_position = base
	pl._enter_wall(-f, false)
	pl.global_position = base + Vector3.UP * 4.0
	await _w(0.4)
	var jid := ""
	for j in ["katon_goukakyuu", "katon_gokakyu", "katon_hosenka"]:
		if Data.jutsu.has(j):
			jid = j
			break
	pl.combat.cooldowns.clear()
	pl.combat.jutsu_gcd = 0.0
	hp0 = e.hp
	pl.combat.begin_cast(jid)
	print("WF jutsu %s basladi action=%s wall=%s" % [jid, pl.combat.action, str(pl.wall_n)])
	var seen := false
	for q in 40:
		await _w(0.1)
		if pl.combat.action == "":
			seen = true
			break
	await _w(1.5)
	print("WF jutsu sonu salindi=%s action=%s hasar=%.1f" % [seen, pl.combat.action, hp0 - e.hp])
	# 3) duvarda kaçış
	await _w(1.0)
	pl.global_position = base
	pl._enter_wall(-f, false)
	pl.global_position = base + Vector3.UP * 4.0
	await _w(0.4)
	var p0: Vector3 = pl.global_position
	pl._wall_dodge()
	var ev = pl.evade_t
	await _w(0.35)
	print("WF kacis evade=%.2f kayis=%.2f m wall=%s" % [ev, (pl.global_position - p0).length(), str(pl.wall_n)])
	# 4) yapay zekâ: duvarın dibinde, oyuncu 9 m ötede yerde -> duvara çıkıp atılmalı; oyuncu duvardayken yerden atılmalı
	pl._leave_wall()
	pl.global_position = base - f * 9.0
	await _w(0.8)
	var e2 := Enemy.new()
	var a2 = Enemy.archetype("rogue", 40)
	a2["respawn"] = false
	e2.setup(a2)
	main.actors.add_child(e2)
	e2.global_position = base + Vector3(0, 0.2, 0) - f * 0.3
	e2.skill = 0.9
	e2.max_hp = 1e6; e2.hp = 1e6
	await _w(0.5)
	e2.target = pl
	e2.state = "chase"
	e2._wall_cd = 0.0
	var states := {}
	var php = pl.hp
	pl.max_hp = 1e6; pl.hp = 1e6
	php = pl.hp
	for q in 120:
		await _w(0.05)
		states[e2.state] = true
		if e2.state == "pounce":
			print("WF AI atilis st=%.2f mesafe=%.2f y=%.1f oy=%.1f inv=%.2f" % [e2.state_t, e2.global_position.distance_to(pl.global_position), e2.global_position.y, pl.global_position.y, pl.combat.invuln])
			print("WF AI  e=%s v=%s p=%s" % [str(e2.global_position.snapped(Vector3.ONE*0.1)), str(e2.velocity.snapped(Vector3.ONE*0.1)), str(pl.global_position.snapped(Vector3.ONE*0.1))])
		if e2.state == "chase" and e2._wall_cd > 0.0 and states.has("pounce"):
			break
		if e2.state == "chase":
			e2._wall_cd = 0.0
	print("WF AI durumlar=%s oyuncu_hasar=%.1f" % [str(states.keys()), php - pl.hp])
	# 5) oyuncu duvarda, düşman yerde 8 m: yerden duvardaki oyuncuya atılış
	pl.global_position = base
	pl._enter_wall(-f, false)
	pl.global_position = base + Vector3.UP * 2.5
	e2.global_position = base - f * 8.0
	e2.state = "chase"
	e2._wall_cd = 0.0
	await _w(0.1)
	php = pl.hp
	var st2 := {}
	for q in 40:
		await _w(0.05)
		st2[e2.state] = true
		pl.wall_n = -f
	print("WF AI2 durumlar=%s duvardaki_oyuncu_hasar=%.1f" % [str(st2.keys()), php - pl.hp])
	get_tree().quit()
