extends Node
## Akatsuki panosu: her sekmenin görüntüsü, kasaya para koyma, ortağı takıma alma
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ap_%s.png" % n)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Uchiha Kenta", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["level"] = 160
	for k in 40:
		WorldAkatsuki.world_tick()
	var d: Dictionary = WorldAkatsuki.D()
	if not WorldAkatsuki.exists():
		var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
		d["leader"] = String(cs[0]["id"])
		d["slots"] = [String(cs[0]["id"]), String(cs[1]["id"]), "", "", String(cs[2]["id"]), String(cs[3]["id"]), "", "", "", ""]
	var free: int = (d["slots"] as Array).find("", 1)
	d["slots"][free] = "player"
	d["me"] = {"ring": free}
	WorldAkatsuki._recruit()
	d["funds"] = 325750
	for k in 3:
		Missions._bb_new()
	Game.profile["ryo"] = 120000
	print("AP üyeler=", (d["slots"] as Array).filter(func(x): return x != "").size(), " ortak=", WorldAkatsuki.partner_of("player"), " bingo=", (Missions._bingo()["list"] as Array).size())
	var P = LazyFx.g("AkatsukiPanel")
	for t in ["genel", "kasa", "bingo", "uye", "hedef"]:
		Menus.clear()
		P.open(t)
		await _w(2.5)
		await _shot(t)
	P._amt = 1
	P._donate()
	print("AP kasaya koy: kasa=", d["funds"], " cep=", Game.profile["ryo"], " güven=", P.me().get("trust"))
	Menus.clear()
	ExamUI._resume()
	P.me()["follow"] = true
	await _w(3.0)
	print("AP ortak yanında=", P.mate != null and is_instance_valid(P.mate), " uzaklık=%.1f" % (P.mate.global_position.distance_to(main.player.global_position) if P.mate else -1.0))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
