extends Node
## Tenrō klanı mekanik denetimi: Tenrō Kai (damga kalkar), Gōka Tenrō bastırması (jinchūriki pelerini söner), bekçi köpeğinin ateşi (hasar)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _enemy(at: Vector3, beast := "") -> Enemy:
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	a["jutsu"] = []
	if beast != "":
		a["beast"] = beast
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = at
	e.attack_cd = 999.0
	e.max_hp = 99999.0; e.hp = 99999.0
	return e


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Cheats.set_on("god", false)
	pl.max_hp = 99999.0; pl.hp = 99999.0; pl.max_chakra = 99999.0; pl.chakra = 99999.0
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, -600.0), 60.0)
	pl.respawn(at)
	await _w(1.0)
	# 1) düşman oyuncuyu damgalar -> oyuncu Tenrō Kai
	var e1 := _enemy(at + Vector3(0, 0.3, -2.0))
	Jutsu.execute(e1, "katon_tenro", pl)
	await _w(1.2)
	var before: bool = pl.has_meta("tenro")
	Jutsu.execute(pl, "tenro_kai", null)
	await _w(0.6)
	print("TM kai: damga_once=%s sonra=%s" % [before, pl.has_meta("tenro")])
	e1.queue_free()
	await _w(0.5)
	# 2) jinchūriki pelerini -> Gōka Tenrō
	var e2 := _enemy(at + Vector3(0, 0.3, -4.0), "kurama")
	e2.set_meta("jin_ok", true)
	LazyFx.g("EnemyJin").set_level(e2, 2)
	await _w(0.5)
	var lv0 := int(e2.get_meta("jin_lvl", 0))
	var bf0: bool = e2.buffs.has("beast")
	pl.combat.lock_target = e2
	Jutsu.execute(pl, "katon_goka_tenro", e2)
	await _w(1.5)
	print("TM goka: jin_lvl %d->%d beast_buff %s->%s damga=%s" % [lv0, int(e2.get_meta("jin_lvl", 0)), bf0, e2.buffs.has("beast"), e2.has_meta("tenro")])
	e2.queue_free()
	await _w(0.5)
	# 3) bekçi köpeği ateşi
	var e3 := _enemy(at + Vector3(0, 0.3, -12.0))
	Jutsu.execute(pl, "kuchiyose_sototo_kaenken", e3)
	await _w(1.5)
	var hound = null
	for s in get_tree().get_nodes_in_group("summons"):
		if String(s.def.get("model", "")) == "hozuki_hound":
			hound = s
	print("TM kopek: cagrildi=%s hedef=%s" % [hound != null, hound != null and hound.tgt == e3])
	if hound:
		var h0: float = e3.hp
		hound.tgt = e3
		hound.face_to(e3.global_position) if hound.has_method("face_to") else null
		LazyFx.g("TenroClanFX").hound_breath(hound, e3, float(hound.def.get("dmg", 45.0)) * 0.6)
		await _w(1.0)
		print("TM kopek ates hasari=%.0f yaniyor=%s" % [h0 - e3.hp, e3.has_status("burn")])
		var cam = Camera3D.new()
		main.add_child(cam)
		cam.global_position = hound.global_position + Vector3(9, 5, 6)
		cam.look_at(hound.global_position + Vector3.UP * 2.5)
		cam.current = true
		LazyFx.g("TenroClanFX").hound_breath(hound, e3, 1.0)
		await _w(0.35)
		await main.shot("tm_kopek")
	get_tree().quit()
