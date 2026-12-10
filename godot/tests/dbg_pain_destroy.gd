extends Node
## 2026-12-10 Pein beden yok etme (dbg_pain_destroy). Kaynak: test_six_paths — ceset al -> yola ata -> çağır -> bedenler yol teknikleriyle dövüşür -> Jigokudō diriltir -> geri gönder -> kayıt biçimi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _foe(at: Vector3, lv: int, i: int) -> Enemy:
	var a = Enemy.archetype(["kumo", "kiri", "iwa", "suna"][i % 4], i)
	a["respawn"] = false
	a["no_world"] = true
	Stats.npc_ninja(a, lv, 1.0)
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = at
	e.home = at
	return e
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "eye": Color(0.2, 0.2, 0.2), "skin": Color(0.9, 0.75, 0.6), "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.2, 0.2, 0.3)}
	main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 1e9; pl.hp = 1e9
	var vs = Game.village("konoha")
	pl.respawn(Game.from_map(Vector2(float(vs["x"]) + float(vs["r"]) + 400.0, float(vs["y"]))) + Vector3(0, 1, 0))
	await _w(3.0)
	Hud.close_dialog()
	var pr = Game.profile
	var SP = LazyFx.g("SixPaths")
	print("SP rinnegan once=%s" % SP.has_rinnegan())
	Gear.grant(pr, "goz_rinnegan", "sag_goz", null, null, {"lvl": 3, "origin": "nakil"})
	Gear.grant(pr, "goz_rinnegan", "sol_goz", null, null, {"lvl": 3, "origin": "nakil"})
	Gear.apply_look(pr)
	pl.rebuild_model()
	await _w(1.0)
	print("SP rinnegan=%s" % SP.has_rinnegan())
	# 7 düşman öldür, cesetleri al
	var pp: Vector3 = pl.global_position
	var foes = []
	for i in 7:
		foes.append(_foe(pp + Vector3(cos(i * 0.9), 0, sin(i * 0.9)) * 6.0, 40 + i * 6, i))
	await _w(1.5)
	for e in foes:
		e.die({"attacker": pl})
	await _w(4.5)   # eskiden ceset 3 sn'de kalkıyordu
	var left = get_tree().get_nodes_in_group("pain_corpses").size()
	print("SP 4.5 sn sonra yerdeki alinabilir ceset=%d" % left)
	var took = 0
	for e in foes:
		if not is_instance_valid(e):
			continue
		SP.take(e)
		took += 1
		await _w(0.3)
	var d = SP.data()
	print("SP alinan=%d arsiv=%d yuvalar=%s" % [took, d["bodies"].size(), JSON.stringify(d["slots"])])
	for b in d["bodies"]:
		print("SP  beden %d %s guc=%d kayit=%d karakter" % [b["id"], b["name"], b["level"], String(b["arch"]).length()])
	await _w(1.2)
	pl.chakra = pl.max_chakra
	PathJutsu.cast_path(pl, "pein_rikudo", null)
	await _w(2.5)
	print("PD sahada=%d arsiv=%d" % [SP.count_out(), SP.data()["bodies"].size()])
	var sh = SP._alive("shurado")
	var tn = SP._alive("tendo")
	var sh_id: int = SP.slot_id("shurado")
	var tn_id: int = SP.slot_id("tendo")
	if sh:
		sh.die({"attacker": null, "dmg": sh.max_hp * 0.5})   # ağır darbe: yok olur
	if tn:
		tn.die({"attacker": null, "dmg": tn.max_hp * 0.5})   # ağır
	await _w(1.5)
	var ids = SP.data()["bodies"].map(func(b): return int(b["id"]))
	print("PD shurado yok edildi=%s (arsivde=%s, lost=%s) | tendo dustu arsivde=%s lost=%s" % [not sh_id in ids, sh_id in ids, SP.lost.has("shurado"), tn_id in ids, SP.lost.has("tendo")])
	get_tree().quit()
