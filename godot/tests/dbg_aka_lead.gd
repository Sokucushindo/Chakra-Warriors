extends Node
## Akatsuki liderlik sekmesi: dönem, takımların avı (◀▶), yüzük adayları, kovma, kasadan alma — görüntüler
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/al_%s.png" % n)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Uchiha Kenta", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Lang.apply("en")
	Game.profile["level"] = 200
	var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = "player"
	d["slots"] = ["player", String(cs[0]["id"]), String(cs[1]["id"]), String(cs[2]["id"]), String(cs[3]["id"]), "", "", "", "", ""]
	d["me"] = {"ring": 0}
	d["funds"] = 420000
	var P = LazyFx.g("AkatsukiPanel")
	var ci: Array = WorldAkatsuki.ring_candidates().map(func(q): return String(q["id"]))
	print("AL aday-üye çakışması=", ci.filter(func(x): return x in d["slots"]), " slot isimleri=", (d["slots"] as Array).filter(func(x): return x != "" and x != "player").map(func(x): return String(WorldPeople.get_p(x).get("name")) + "/" + str(WorldPeople.get_p(x).get("level"))), " adaylar=", WorldAkatsuki.ring_candidates().map(func(q): return String(q["name"]) + "/" + str(q["level"])))
	print("AL lider=", WorldAkatsuki.player_leads(), " üyede=", WorldAkatsuki.player_in(), " aday=", WorldAkatsuki.ring_candidates().size())
	Menus.clear(); P.open("lider"); await _w(3.0); await _shot("para")
	d["phase"] = "biju"
	Menus.clear(); P.open("lider"); await _w(3.0); await _shot("canavar")
	d["assign"]["1"] = WorldAkatsuki._free_beasts()[0]
	print("AL takım 1 hedef=", d["assign"].get("1"))
	Menus.clear(); P.open("uye"); await _w(3.0); await _shot("uye")
	Menus.clear(); P.open("kasa"); await _w(2.0); await _shot("kasa")
	var c0 := (d["slots"] as Array).filter(func(x): return x != "").size()
	var cand: Array = WorldAkatsuki.ring_candidates()
	var res := ""
	if not cand.is_empty():
		res = WorldAkatsuki.offer_ring(String(cand[0]["id"]))
	WorldAkatsuki.expel(String(cs[3]["id"]))
	print("AL yüzük: ", res, " | kovma sonrası üye ", c0, " -> ", (d["slots"] as Array).filter(func(x): return x != "").size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
