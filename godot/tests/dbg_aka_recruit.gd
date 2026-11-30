extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/rc_%s.png" % n)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Uchiha Kenta", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 4
	Orgs.flags()["rogue"] = true
	Game.profile["level"] = 200
	var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = "player"
	d["slots"] = ["player", String(cs[0]["id"]), String(cs[1]["id"]), String(cs[2]["id"]), "", "", "", "", "", ""]
	d["me"] = {"ring": 0}
	d["funds"] = 0
	d["phase"] = "kane"
	d["cave"] = WorldAkatsuki._pick_cave()
	var AR = LazyFx.g("AkaRecruit")
	WorldAkatsuki._recruit()
	print("RC otomatik alım sonrası boş yüzük=", (d["slots"] as Array).count(""))
	AR._t = 0.0
	AR.tick(0.1)
	var c: Dictionary = AR.cand()
	print("RC aday=", c.get("name", "-"), " güç=", c.get("level"), " yer=", AR.spot())
	await _w(1.0)
	Hud.close_dialog()
	var P = LazyFx.g("AkatsukiPanel")
	Menus.clear()
	P.open("lider")
	await _w(3.0)
	var sc: ScrollContainer = null
	for n in get_tree().root.find_children("*", "ScrollContainer", true, false):
		if n.is_visible_in_tree():
			sc = n
	if sc:
		sc.scroll_vertical = 2000
	await _w(1.0)
	await _shot("pano")
	Menus.clear()
	ExamUI._resume()
	AR.go_self()
	print("RC işaret=", Game.profile.get("waypoint", [0, 0, 0, "-"])[3])
	var at: Vector3 = AR.spot()
	main.player.respawn(Missions.open_ground(at + Vector3(8, 0, 8), 10.0))
	await _w(6.0)
	var n = AR.node
	print("RC aday doğdu=", n != null and is_instance_valid(n), " uzaklık=%.1f" % (n.global_position.distance_to(main.player.global_position) if n else -1.0))
	if n:
		var to: Vector3 = n.global_position - main.player.global_position
		main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
		main.player.global_position = n.global_position - to.normalized() * 2.5
		await _w(1.0)
		print("RC HUD konuş=", Hud._near_talker(main.player) == n, " en yakın=", Hud._near_talker(main.player))
		AR.talk()
		await _w(3.0)
		print("RC konuşma: ", Hud.last_dialog, " ", Hud.last_options.map(func(o): return String(o["label"])))
		await _shot("konusma")
		for k in [1, 2, 3]:
			Hud.last_options[k]["cb"].call()
			await _w(0.3)
			print("RC yan soru %d: %s" % [k, Hud.last_dialog])
		Hud.last_options[0]["cb"].call()
		await _w(3.0)
		print("RC teklif: ", Hud.last_dialog, " ", Hud.last_options.map(func(o): return String(o["label"])))
		await _shot("teklif")
		Hud.last_options[1]["cb"].call()
		await _w(0.3)
		print("RC ne kazandırır: ", Hud.last_dialog)
		await _w(0.3)
		print("RC cevap: ", Hud.last_dialog, " ", Hud.last_options.map(func(o): return String(o["label"])))
		n.tree_exiting.connect(func(): print("RC SİLİNDİ: dövüş=", AR.fight_left, " aday=", AR.D().get("pid", "-"), " mod=", AR.D().get("mode", "-"), " hp=", n.hp, " ölü=", n.dead, " oyuncu_can=", main.player.hp))
		Hud.last_options[0]["cb"].call()
		Hud.close_dialog()
		for k in 6:
			await _w(0.5)
			if not is_instance_valid(n):
				break
			print("RC t=%.1f geçerli=%s takım=%s durum=%s" % [k * 0.5, is_instance_valid(n), n.team, n.state])
		if not is_instance_valid(n):
			Game.delete_slot(96); Game.profile = {}
			get_tree().quit()
			return
		main.player.hp = main.player.max_hp
		print("RC dövüş: süre=%.0f takım=%s hedef=%s" % [AR.fight_left, n.team, n.target == main.player])
		await _shot("dovus")
		n.hp = n.max_hp * 0.2
		await _w(1.0)
		print("RC sonuç: ", Hud.last_dialog.replace("\n", " "), " üye mi=", WorldAkatsuki.is_member(c), " canlı=", WorldPeople.alive(c))
		Hud.close_dialog()
	# takım gönderme
	AR._t = 0.0
	AR.D()["next"] = 0.0
	AR.tick(0.1)
	var c2: Dictionary = AR.cand()
	print("RC ikinci aday=", c2.get("name", "-"), " takım1 şans=%.2f" % AR.team_chance(1))
	print("RC gönder: ", AR.send_team(1))
	AR.D()["team_until"] = Aging.clock() - 1.0
	AR.tick(0.1)
	await _w(0.5)
	print("RC takım sonucu: ", Hud.last_dialog.substr(0, 80), " üye mi=", WorldAkatsuki.is_member(c2) if not c2.is_empty() else false)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
