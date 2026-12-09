extends Node
## Çocuk görünüşü + örgüt tekilliği (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
## tabuta dön -> kurbansız yeniden çağır -> yok et. OUT=klasör (görüntüler).
var main: Node
var out := ""


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(nm: String) -> void:
	await _w(0.3)
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(960, int(960.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	Cheats.set_on("god", true)
	Game.profile.erase("active_mission")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	var WA = WorldAkatsuki
	print("KD akatsuki var=%s" % str(WA.exists()))
	if not WA.exists():   # elle kur: lider + iki üye (sıradan kişiler)
		var ids: Array = WorldPeople.all().keys().slice(0, 3)
		WA.D()["leader"] = String(ids[0])
		WA.D()["slots"] = [String(ids[0]), String(ids[1]), String(ids[2]), "", "", "", "", "", "", ""]
	print("KD akatsuki var2=%s slots=%s" % [str(WA.exists()), str(WA.D().get("slots", [])) if WA.exists() else ""])
	if WA.exists():
		var sl: Array = WA.D()["slots"]
		var pid := ""
		for i in range(1, sl.size()):
			if String(sl[i]) != "" and String(sl[i]) != "player":
				pid = String(sl[i])
				break
		if pid != "":
			WorldPeople.get_p(pid)["porg"] = true
			WA.dedupe_orgs()
			print("KD cift uye temizlendi=%s" % str(not pid in WA.D()["slots"]))
			var bad := 0
			for q in WA.ring_candidates():
				if q.get("porg", false):
					bad += 1
			print("KD aday porg=%d" % bad)
	get_tree().quit()
