extends Node
## Silah bloğu kuralı (2026-12-05): oyuncu katana ile blok tutar; düz vuruş hasarsız + stamina, stamina bitince kırılır; jutsu geçer.
## Yapay zekâ: kılıçlı düşman aynı kural (WB satırları)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl: Player = main.player
	var pr = Game.profile
	Game.set_meta("sandbox", true)
	var vs = Game.village("suna")
	var base = Game.from_map(Vector2(vs["x"] + float(vs["r"]) + 400, vs["y"]))
	pl.respawn(base)
	await _w(1.5)
	Gear.grant(pr, "katana", "sag")
	pr["weapon_drawn"] = true
	Gear.apply_look(pr)
	pl.rebuild_model()
	pl.model.set_drawn(true, false)
	await _w(2.0)
	var e := Enemy.new()
	e.setup(Enemy.archetype("rogue", 10))
	main.actors.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 1.6
	e.max_hp = 1e9; e.hp = 1e9
	e.set_physics_process(false)
	await _w(0.5)
	pl.hp = pl.max_hp
	pl.stamina = pl.max_stamina
	Input.action_press("guard")
	await _w(0.6)
	print("WB guard action=%s kind=%s st=%.0f/%.0f" % [pl.combat.action, pl.model.overlay.guard_kind, pl.stamina, pl.max_stamina])
	var d: Vector3 = -pl.face_dir()
	for k in 16:
		var h0 = pl.hp
		pl.combat.invuln = 0.0
		e.global_position = pl.global_position + pl.face_dir() * 1.6
		d = -pl.face_dir()
		var tw: Vector3 = e.global_position - pl.global_position
		tw.y = 0
		print("WB once %d action=%s dot=%.2f dist=%.2f gt=%.2f" % [k, pl.combat.action, tw.normalized().dot(pl.face_dir()), tw.length(), pl.combat.guard_t])
		if k == 0:
			print("WB onkosul inv=%s cer=%s" % [pl.combat.invuln, is_instance_valid(Ceremony.cur)])
		pl.take_hit({"dmg": 20.0, "kind": "heavy" if k % 4 == 3 else "light", "attacker": e, "dir": d, "melee": true, "knock": 1.0})
		print("WB vurus %d hasar=%.1f stamina=%.1f action=%s" % [k, h0 - pl.hp, pl.stamina, pl.combat.action])
		await _w(0.3)
		if pl.combat.action != "guard":
			break
	Input.action_release("guard")
	await _w(2.5)
	pl.stamina = pl.max_stamina
	Input.action_press("guard")
	await _w(0.6)
	e.set_meta("jid", "katon_goukakyuu"); e.set_meta("jid_t", Time.get_ticks_msec() / 1000.0)
	e.global_position = pl.global_position + pl.face_dir() * 1.6
	d = -pl.face_dir()
	var h1 = pl.hp
	pl.combat.invuln = 0.0
	pl.take_hit({"dmg": 30.0, "kind": "heavy", "attacker": e, "dir": d, "tier": 2, "element": "katon"})
	print("WB ninjutsu hasar=%.1f action=%s" % [h1 - pl.hp, pl.combat.action])
	Input.action_release("guard")
	await _w(3.0)
	var kj := ""
	for jid in Data.jutsu:
		if String(Data.jutsu[jid].get("category", "")) == "kenjutsu":
			kj = jid
			break
	pl.stamina = pl.max_stamina
	Input.action_press("guard")
	await _w(0.8)
	e.set_meta("jid", kj); e.set_meta("jid_t", Time.get_ticks_msec() / 1000.0)
	e.global_position = pl.global_position + pl.face_dir() * 1.6
	d = -pl.face_dir()
	h1 = pl.hp
	pl.combat.invuln = 0.0
	pl.take_hit({"dmg": 30.0, "kind": "heavy", "attacker": e, "dir": d, "tier": 2})
	print("WB kenjutsu(%s) hasar=%.1f stamina=%.1f action=%s" % [kj, h1 - pl.hp, pl.stamina, pl.combat.action])
	Input.action_release("guard")
	e.remove_meta("jid")
	get_tree().quit()
	return
	# yapay zekâ: kılıçlı düşman bloğu
	var a2 = Enemy.archetype("rogue", 30)
	var e2 := Enemy.new()
	e2.setup(a2)
	main.actors.add_child(e2)
	e2.global_position = pl.global_position + pl.face_dir() * 2.5
	await _w(1.0)
	e2.look_at(pl.global_position, Vector3.UP)
	if e2.model:
		var lk: Dictionary = e2.model.look.duplicate()
		lk["weapon_r"] = "katana"
		lk["drawn"] = true
		e2.model.setup(lk)
	await _w(2.0)
	if e2.model:
		e2.model.set_drawn(true, false)
	await _w(1.0)
	e2.set_physics_process(false)
	e2.guarding = true
	e2.state = "guard"
	e2.max_hp = 1e9; e2.hp = 1e9
	print("WB AI kind=%s wguard=%s st=%.0f" % [e2.model.overlay.guard_kind if e2.model else "-", e2._wguard(), e2.stamina])
	for k in 16:
		var h2 = e2.hp
		e2.take_hit({"dmg": 20.0, "kind": "light", "attacker": pl, "dir": pl.face_dir(), "melee": true, "knock": 1.0})
		print("WB AI vurus %d hasar=%.1f stamina=%.1f guarding=%s" % [k, h2 - e2.hp, e2.stamina, e2.guarding])
		if not e2.guarding:
			break
		e2.state = "guard"
		await _w(0.2)
	get_tree().quit()
