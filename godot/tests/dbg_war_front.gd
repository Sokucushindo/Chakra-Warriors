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
	await get_tree().create_timer(20.0).timeout
	cam.global_position = cpos + Vector3(-25, 9, 20)
	cam.look_at(cpos + Vector3(0, 1, 0))
	await get_tree().create_timer(0.2).timeout
	await main.shot("cephe_2")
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
	await get_tree().create_timer(15.0).timeout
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
