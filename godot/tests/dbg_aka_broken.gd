extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ab_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["level"] = 300
	var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = String(cs[0]["id"])
	d["slots"] = [String(cs[0]["id"]), "player", String(cs[1]["id"]), "", "", "", "", "", "", ""]
	d["cave"] = WorldAkatsuki._pick_cave()
	d["me"] = {"ring": 1}
	Exams.flags()["akatsuki_member"] = true
	print("AB üye=", WorldAkatsuki.player_in(), " lider=", WorldAkatsuki.leader().get("name"))
	# kapı kuralı: üye değilken sınavı geçmiş kaçak kapıda yüzük teklifi alır, içeri girmez
	d["slots"][1] = ""
	d["me"] = {"test": "pass"}
	WorldAkatsuki.gate({"pos": WorldAkatsuki.cave_pos()})
	await _w(0.5)
	print("AB üye değilken kapı: oda=", Interiors.inst.inside, " diyalog=", Hud.last_dialog.substr(0, 70), " seçenek=", Hud.last_options.map(func(o): return String(o["label"])))
	Hud.close_dialog()
	d["slots"][1] = "player"
	d["me"] = {"ring": 1}
	# uzaktan ışınlanma (harita düğmesiyle aynı yol): mühürlü kayanın önü
	var gp: Vector3 = AkatsukiCave.gate_pos()
	main.player.respawn(Missions.open_ground(gp, 8.0))
	await _w(6.0)
	var to: Vector3 = WorldAkatsuki.cave_pos() - main.player.global_position
	main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
	await _w(1.5)
	await _shot("isinlanma")
	print("AB ışınlanma: kayaya uzaklık=%.0f m  kapı noktası=%s" % [main.player.global_position.distance_to(WorldAkatsuki.cave_pos()), Interact.items.filter(func(it): return String(it.get("kind", "")) in ["aka_gate", "aka_tag"]).size()])
	# üye değil + sınav yok: kapı açılmaz
	d["slots"][1] = ""
	d["me"] = {}
	WorldAkatsuki.gate({"pos": main.player.global_position})
	await _w(0.5)
	print("AB yabancı kapıda: oda='", Interiors.inst.inside, "' yazı=", Hud.last_dialog.substr(0, 50))
	Hud.close_dialog()
	d["slots"][1] = "player"
	d["me"] = {"ring": 1}
	Interiors.inst.enter({"pos": main.player.global_position, "out": main.player.global_position, "room": "akatsuki_cave", "kind": "enter"})
	await _w(5.0)
	var I = Interiors.inst
	var pan: Array = Interact.items.filter(func(it): return String(it.get("kind", "")) in ["aka_panel", "aka_leader"])
	for it in pan:
		print("AB nokta ", it["kind"], " konum=", it["pos"], " yarıçap=", it.get("radius"), " zemin=", Game.ground_height(it["pos"].x, it["pos"].z))
	var pp = pan.filter(func(it): return it["kind"] == "aka_leader")
	if not pp.is_empty():
		main.player.global_position = pp[0]["pos"] + Vector3(0, 0.2, 1.0)
		await _w(1.5)
		print("AB oyuncu konum=", main.player.global_position, " en yakın=", Interact.nearest(main.player.global_position).get("kind", "yok"))
		await _shot("panel_yer")
		Progress.interact(Interact.nearest(main.player.global_position))
		await _w(2.0)
		print("AB F sonrası duraklama=", get_tree().paused)
		await _shot("panel")
		Menus.clear()
		ExamUI._resume()
	main.player.global_position = I.L(0.0, 0.2, AkatsukiCave.STATUE_D - 52.0)
	await _w(1.0)
	WorldAkatsuki._challenge()
	await _w(1.0)
	var e = WorldAkatsuki.duel
	print("AB düello=", e != null, " düşman mı=", Combat.hostile(e, main.player) if e else false, " dostça=", Combat.friendly_bout(e) if e else false, " takım=", e.team if e else "-", " meta=", e.get_meta_list() if e else [], " oyuncu takımı=", main.player.get("team"), " tören=", is_instance_valid(Ceremony.cur), " gizli=", Combat.hidden_from(e, main.player) if e else false)
	if e:
		main.player.hp = main.player.max_hp
		for k in 8:
			await _w(1.0)
			print("AB t=%d durum=%s hedef=%s uzaklık=%.1f oyuncu_can=%.0f" % [k, e.state, e.target.name if e.target else "-", e.global_position.distance_to(main.player.global_position), main.player.hp])
		await _shot("duello")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
