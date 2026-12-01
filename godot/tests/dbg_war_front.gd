extends Node
## Cephe (WarFront) + flört engeli düzeltmesi
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	Hud.close_dialog()
	# ---- flört
	var F = Friends
	var ids = F.all().keys()
	if ids.size() >= 3:
		var a = ids[0]; var b = ids[1]; var c = ids[2]
		for x in [a, b, c]:
			F.all()[x]["look"]["gender"] = "f"; F.all()[x]["rank"] = 2; F.all()[x]["bond"] = 80; F.all()[x].erase("kin"); F.all()[x]["pupil"] = false; F.all()[x]["status"] = ""
		F.all()[a]["romance"] = "sevgili"; F.all()[a]["status"] = "öldü"
		F.all()[c]["romance"] = "flört"
		print("FL olu sevgili: partner=", F.partner_id(c), " etiketler=", F._romance_opts(c).map(func(o): return o["label"]).slice(0, 3))
		F.all()[b]["romance"] = "sevgili"
		print("FL canli sevgili: partner=", F.partner_id(c), " etiketler=", F._romance_opts(c).map(func(o): return o["label"]).slice(0, 2))
		F.break_up(b, true)
		print("FL ayrildiktan sonra: partner=", F.partner_id(c), " b=", F.romance_of(b), " etiketler=", F._romance_opts(c).map(func(o): return o["label"]).slice(0, 2))
	# ---- cephe (oyuncu tarafı)
	var WR = WorldRelations
	var WFr = LazyFx.g("WarFront")
	WFr.enabled = true
	WR.declare_war("konoha", "iwa")
	var k = WR.key("konoha", "iwa")
	var cpos: Vector3 = WFr.center_of(k)
	print("WF cephe=", WR.D()["war"][k]["front"], " merkez=", cpos)
	var pl = main.player
	pl.max_hp = 99999.0; pl.hp = 99999.0
	pl.respawn(cpos + Vector3(0, 0, 60))
	await get_tree().create_timer(6.0).timeout
	print("WF acik=", not WFr.cur.is_empty(), " konoha=", WFr.cur.get("nodes", {}).get("konoha", []).size(), " iwa=", WFr.cur.get("nodes", {}).get("iwa", []).size())
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 55
	cam.global_position = cpos + Vector3(30, 22, 40)
	cam.look_at(cpos)
	await get_tree().create_timer(0.3).timeout
	await main.shot("cephe_1")
	for t5 in 4:
		await get_tree().create_timer(5.0).timeout
		for side in WFr.cur.get("nodes", {}):
			for e in WFr.cur["nodes"][side]:
				if is_instance_valid(e):
					print("WF iz t=%d %s can %.0f/%.0f durum=%s hedef=%s uzak=%.0f takim=%s" % [t5 * 5 + 5, side, e.hp, e.max_hp, e.state, (String(e.target.display_name) if e.target is Enemy else ("oyuncu" if e.target == pl else "yok")) if e.target != null and is_instance_valid(e.target) else "yok", e.global_position.distance_to(cpos), e.team])
	cam.global_position = cpos + Vector3(-25, 9, 20)
	cam.look_at(cpos + Vector3(0, 1, 0))
	await get_tree().create_timer(0.2).timeout
	await main.shot("cephe_2")
	var victim = null
	for e in WFr.cur["nodes"]["iwa"]:
		if is_instance_valid(e) and not e.dead:
			victim = e
	var killer = WFr.cur["nodes"]["konoha"][0]
	if victim != null:
		victim.take_hit({"dmg": 999999.0, "attacker": killer, "kind": "heavy"})
	await get_tree().create_timer(1.5).timeout
	var vp = WorldPeople.get_p(String(victim.arch.get("world_person", ""))) if victim != null and is_instance_valid(victim) else {}
	print("WF zorla olum: kisi yasiyor=", WorldPeople.alive(vp) if not vp.is_empty() else "?", " sayim=", WR.D()["war"].get(k, {}).get("dead", {}), " iwa yorgunluk=", LazyFx.g("WarHome").weary("iwa"))
	await get_tree().create_timer(40.0).timeout
	print("WF takviye: iwa sahada=", WFr.cur.get("nodes", {}).get("iwa", []).size(), " gonderilen=", WFr.cur.get("sent", {}))
	var dead = WR.D()["war"].get(k, {}).get("dead", {})
	print("WF 26 sn sonra: konoha=", WFr.cur.get("nodes", {}).get("konoha", []).size(), " iwa=", WFr.cur.get("nodes", {}).get("iwa", []).size(), " gonderilen=", WFr.cur.get("sent", {}), " olu=", dead, " oyuncu can=", int(pl.hp), " yorgunluk=", LazyFx.g("WarHome").weary("konoha"))
	# ---- tarafsız cephe
	WFr.close()
	WR._end_war(k, "test")
	WR.declare_war("kumo", "suna")
	var k2 = WR.key("kumo", "suna")
	var c2: Vector3 = WFr.center_of(k2)
	pl.respawn(c2 + Vector3(0, 0, 8))
	pl.hp = 99999.0
	var hp_last: float = pl.hp
	for t6 in 30:
		await get_tree().create_timer(0.5).timeout
		if pl.hp < hp_last - 1.0:
			var near := []
			for f in get_tree().get_nodes_in_group("fighters"):
				if f is Enemy and not f.dead and f.global_position.distance_to(pl.global_position) < 40.0:
					near.append("%s(%s,%s,hedef=%s,meta_n=%s)" % [f.display_name, f.team, f.get_meta("faction", ""), "oyuncu" if f.target == pl else "-", f.has_meta("war_neutral")])
			print("WF hasar -%.0f yakin=%s" % [hp_last - pl.hp, str(near)])
		hp_last = pl.hp
	var att := 0
	for side in WFr.cur.get("nodes", {}):
		for e in WFr.cur["nodes"][side]:
			if is_instance_valid(e) and e.target == pl:
				att += 1
	print("WF tarafsiz: acik=", not WFr.cur.is_empty(), " cephe=", WR.D()["war"].get(k2, {}).get("front", ""), " oyuncuyu hedefleyen=", att, " oyuncu can kaybi=", int(99999.0 - pl.hp), " olu=", WR.D()["war"].get(k2, {}).get("dead", {}))
	cam.global_position = c2 + Vector3(25, 14, 30)
	cam.look_at(c2)
	await get_tree().create_timer(0.2).timeout
	await main.shot("cephe_tarafsiz")
	get_tree().quit()
