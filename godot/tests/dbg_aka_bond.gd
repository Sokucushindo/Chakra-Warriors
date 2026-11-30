extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/bd_%s.png" % n)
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
	Game.profile["level"] = 200
	Game.profile["ryo"] = 50000
	var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = "player"
	d["slots"] = ["player", String(cs[0]["id"]), String(cs[1]["id"]), String(cs[2]["id"]), String(cs[3]["id"]), "", "", "", "", ""]
	d["me"] = {"ring": 0, "trust": 40}
	d["funds"] = 1500000
	d["phase"] = "kane"
	d["cave"] = WorldAkatsuki._pick_cave()
	var P = LazyFx.g("AkatsukiPanel")
	Menus.clear()
	P.open("uye")
	await _w(3.0)
	await _shot("uye")
	Menus.clear()
	P.open("lider")
	await _w(3.0)
	await _shot("lider")
	Menus.clear()
	P.open("kasa")
	await _w(2.0)
	await _shot("kasa")
	print("BD kademe=", P.tier())
	# yüzük değiştir: ortağım (slot1) <-> slot3
	var p1 := String(d["slots"][1]); var p3 := String(d["slots"][3])
	P.add_bond(p3, 30)
	P._swap(1, 3)
	await _w(0.5)
	print("BD takas: önce ortak=", WorldPeople.get_p(p1)["name"], " sonra ortak=", WorldPeople.get_p(WorldAkatsuki.partner_of("player"))["name"], " yeni güven=", P.me().get("trust"), " eski ortağın gönlü=", P.bond(p1))
	Menus.clear()
	# gönlü kırık üye reddeder
	var p2 := String(d["slots"][2])
	P.me()["bond"][p2] = 5
	P._swap(2, 4)
	await _w(0.3)
	print("BD gönlü kırık takas: slot2 hâlâ=", String(d["slots"][2]) == p2, " yazı=", Hud.last_dialog.substr(0, 60))
	Hud.close_dialog()
	Menus.clear()
	ExamUI._resume()
	P.talk_member(p2)
	await _w(0.3)
	print("BD konuşma: ", Hud.last_dialog.replace("\n", " ").substr(0, 80), " seçenek=", Hud.last_options.map(func(o): return String(o["label"])))
	Hud.last_options[0]["cb"].call()
	await _w(0.3)
	print("BD sohbet sonrası gönül=", P.bond(p2), " yazı=", Hud.last_dialog.replace("\n", " ").substr(0, 80))
	await _shot("konusma")
	Hud.close_dialog()
	# yüzük ücreti
	var cand: Array = WorldAkatsuki.ring_candidates()
	if not cand.is_empty():
		print("BD ücret: ", cand.slice(0, 4).map(func(q): return "%s Güç %d -> %d" % [q["name"], q["level"], WorldAkatsuki.ring_price(q)]))
		d["funds"] = 1000
		print("BD parasız teklif: ", WorldAkatsuki.offer_ring(String(cand[0]["id"])))
	# kasa sınırı
	d["funds"] = 2990000
	Game.profile["ryo"] = 100000
	P._amt = 2
	P._donate()
	print("BD bağış sonrası kasa=", d["funds"], " cep=", Game.profile["ryo"])
	await _w(1.0)
	await _shot("kasa_dolu")
	Menus.clear()
	ExamUI._resume()
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
