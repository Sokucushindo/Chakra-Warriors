extends Node
## Silah gövde mekaniği komboları gerçek akışta (2026-12-06): oyuncu saldırı tuşuyla her kombo (CIDS) ile rakibe vurur — adım başına
## değdi mi, rakip can kaybı; sonra düşman (silahlı, Ağır / Hafif duruş) oyuncuya kendi duruş kombosuyla saldırır. WBP satırları.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.25, 0.18, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.15, 0.17, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var c = ChuninExam.stadium_pos("konoha")
	c.y = Game.ground_height(c.x, c.z) + 0.3
	pl.respawn(c)
	await get_tree().create_timer(1.5).timeout
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	Gear.grant(Game.profile, OS.get_environment("W") if OS.get_environment("W") != "" else "katana", "sag")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await get_tree().create_timer(1.0).timeout
	Game.profile["weapon_drawn"] = true
	pl.model.set_drawn(true, false)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	for st in (OS.get_environment("STS") if OS.get_environment("STS") != "" else "hafif,orta,agir").split(","):
		Game.profile["wstance"] = st
		pl.model.wstance = st
		pl.global_position = c + Vector3(0, 0, 1.0)
		e.global_position = Vector3(c.x, Game.ground_height(c.x, c.z - 0.9) + 0.1, c.z - 0.9)
		e.hp = 99999.0
		e.max_hp = 99999.0
		e.set_physics_process(false)
		pl.combat.lock_target = e
		await get_tree().create_timer(0.6).timeout
		var hp0: float = e.hp
		var hits := {}
		var t := 0.0
		var cid := ""
		while t < 4.0:
			await get_tree().create_timer(0.05).timeout
			t += 0.05
			e.blind_t = 1.0
			e.sub_bars = 0.0
			e.guard_bar = 0.0
			e.dodge_cd = 5.0
			if pl.combat.action in ["", "attack"]:
				pl.combat.attack()
			var cc = pl.combat._combo(pl.combat.step)
			if cc.has("keyed_id"):
				cid = String(cc["keyed_id"])
			elif cc.has("keys"):
				cid = String(cc["keys"].get("name", cid))
			if pl.combat.did_hit:
				hits[pl.combat.step] = pl.combat.landed
		print("WBP oyuncu %s duruş=%s kombo=%s adımlar=%s can kaybı=%.0f" % [Game.profile["wstance"], st, pl.combat._stance_wid(Gear.visual_id(String(Gear.equipped(Game.profile, "sag").get("id", "")))), str(hits), hp0 - e.hp])
	# düşman: silahlı, oyuncuya saldırır (kendi duruş kombosu)
	e.queue_free()
	for st in ["hafif", "agir", "agir"]:
		var a2 = Enemy.archetype("rogue", 0)
		a2["respawn"] = false
		a2["look"] = (a2.get("look", {}) as Dictionary).duplicate()
		a2["look"]["weapon_r"] = OS.get_environment("W") if OS.get_environment("W") != "" else "katana"
		var e2 = Enemy.new()
		e2.setup(a2)
		get_tree().current_scene.add_child(e2)
		e2.global_position = pl.global_position + Vector3(0, 0, -3.0)
		e2.home = e2.global_position
		e2.target = pl
		e2.state = "chase"
		var hp1: float = pl.hp
		var ids := {}
		var t2 := 0.0
		while t2 < 8.0:
			await get_tree().create_timer(0.1).timeout
			t2 += 0.1
			e2.wstance = st
			e2._ws_t = 99.0
			e2.model.wstance = st
			if e2.key_step is Dictionary and not (e2.key_step as Dictionary).is_empty():
				ids[String(e2.key_step.get("id", ""))] = true
		print("WBP düşman duruş=%s kombolar=%s oyuncu can kaybı=%.0f" % [st, str(ids.keys()), hp1 - pl.hp])
		e2.queue_free()
	get_tree().quit()
