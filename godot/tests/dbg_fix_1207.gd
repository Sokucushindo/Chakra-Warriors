extends Node
## 2026-12-07 düzeltmeleri: tanıdık kendi setini korur, etkinlikteki arkadaşa "Kendini tanıt" çıkmaz, örgüt sığınağında 2 nöbetçi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var FR = LazyFx.g("Friends")
	# 1) tanıdık kendi seti
	var fs: Dictionary = FR.all()
	fs["fT"] = {"name": "Uchiha Test", "role": "nurse", "ninja": true, "look": {"gender": "m", "set_id": "set_uchiha"}, "bond": 40, "village": "konoha", "party": false,
		"clan": "uchiha", "eye": [0, 0], "rank": 2, "family": [], "status": "", "log": [], "news": "", "title": "x"}
	var lk: Dictionary = FR.inst()._npc_look("fT")
	print("FIX1 npc_look set=%s (beklenen set_uchiha)" % str(lk.get("set_id")))
	fs["fT2"] = (fs["fT"] as Dictionary).duplicate(true)
	(fs["fT2"]["look"] as Dictionary).erase("set_id")
	print("FIX1b setsiz eski kayıt set=%s (köy seti beklenir)" % str(FR.inst()._npc_look("fT2").get("set_id")))
	# 2) etkinlikteki arkadaş
	var v = FR.inst()._spawn_npc("fT", pl.global_position + Vector3(2, 0, 0), false)
	await _w(1.0)
	v.remove_meta("friend_id")
	v.set_meta("act_fid", "fT")
	var op: Array = FR.options_for(v)
	print("FIX2 etkinlik seçenekleri=%d %s" % [op.size(), str(op.map(func(o): return o["label"]))])
	v.remove_meta("act_fid")
	print("FIX2b işaretsiz (eski hata) seçenekleri=%s" % str(FR.options_for(v).map(func(o): return o["label"])))
	# 3) örgüt nöbeti
	var ids := []
	for p in WorldPeople.all().values():
		if WorldPeople.alive(p) and not WorldAkatsuki.is_member(p) and int(p.get("level", 0)) > 20 and ids.size() < 3:
			ids.append(String(p["id"]))
			p["porg"] = true
	Game.profile["porg"] = {"name": "Kekkei no Mori", "goal": "kekkei", "target": "", "members": ids, "funds": 0, "founded": Aging.clock()}
	if is_instance_valid(Orgs._hideout_node):
		Orgs._hideout_node.queue_free()
		Orgs._hideout_node = null
		await get_tree().process_frame
	var hp: Vector3 = Orgs.hideout_pos()
	pl.global_position = hp + Vector3(0, 2, 30)
	await _w(3.0)
	Orgs._ensure_hideout()
	await _w(2.0)
	var gs := []
	for e in Orgs._hideout_node.get_children():
		if e.has_meta("porg_guard"):
			gs.append(e)
	print("FIX3 nöbetçi=%d" % gs.size())
	for e in gs:
		print("FIX3  %s team=%s at=%s mouth_d=%.1f" % [e.get("display_name") if e.get("display_name") != null else e.name, e.team, e.global_position.snapped(Vector3.ONE * 0.1), e.global_position.distance_to(Orgs._hideout_node.global_position)])
	var fz: Vector3 = Orgs._hideout_node.global_transform.basis.z.normalized()
	var cam := Camera3D.new()
	main.add_child(cam)
	var m: Vector3 = Orgs._hideout_node.global_position
	cam.global_position = m + fz * 16.0 + Vector3(0, 4.0, 0)
	cam.look_at(m + Vector3(0, 1.5, 0))
	cam.current = true
	pl.global_position = m + fz * 13.0 + Vector3(4, 0.5, 0)
	await _w(4.0)
	get_viewport().get_texture().get_image().save_png("res://../_tmp/names/org_guards.png")
	await _w(6.0)
	print("FIX3 6sn sonra: %s" % str(gs.map(func(e): return [is_instance_valid(e) and e.global_position.distance_to(e.home) < 1.5, e.team if is_instance_valid(e) else "yok"])))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
