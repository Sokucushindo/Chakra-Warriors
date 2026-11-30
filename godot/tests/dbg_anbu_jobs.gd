extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 4
	var CP = LazyFx.g("ClanPolitics")
	var WR = LazyFx.g("WorldRelations")
	CP.rec("konoha", "inuzuka")["rel"] = -40
	CP.rec("konoha", "inuzuka")["plot"] = 1
	WR.D()["pairs"][WR.key("konoha", "kumo")] = -30
	Orgs.state()["hunt"] = true
	var ms: Array = Orgs.anbu_missions()
	print("AJ ANBU görevleri=", ms.map(func(m): return String(m["title"])))
	for m in Orgs.anbu_world_missions():
		Missions.accept(m)
		await _w(1.0)
		print("AJ kabul: ", m["title"], " aktif=", not Missions.active().is_empty(), " adım=", (m["steps"] as Array).size())
		Missions.abandon()
		await _w(0.5)
	var m1: Dictionary = Orgs.anbu_world_missions()[0]
	Orgs.anbu_done(m1, true)
	print("AJ gözetim sonucu: watch=", CP.rec("konoha", "inuzuka").get("watch"), " told=", CP.rec("konoha", "inuzuka").get("told"))
	var n0: int = LazyFx.g("ClanFolk").count("konoha", "inuzuka")
	Orgs.anbu_done({"anbu": "darbe", "clan": "inuzuka"}, true)
	print("AJ darbe önlendi: plot=", CP.rec("konoha", "inuzuka")["plot"], " nüfus ", n0, "→", LazyFx.g("ClanFolk").count("konoha", "inuzuka"))
	Orgs._anbu_call_t = 0.0
	Orgs.anbu_call(0.1)
	await _w(0.5)
	print("AJ Kage çağrısı: banner/ulak gönderildi")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
