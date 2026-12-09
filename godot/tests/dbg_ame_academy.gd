extends Node
## Ame akademi (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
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
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "ame", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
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
	var vp = Game.from_map(Game.village("ame")["pos"]) if Game.village("ame").has("pos") else pl.global_position
	print("AM oyuncu=%s story=%d rank=%d home=%s" % [pl.global_position, Progress.story(), int(Game.profile.get("rank", 0)), Progress.home()])
	var found := []
	for it in Interact.items:
		if String(it.get("alias", "")) == "academy" or String(it.get("room", "")) == "academy" or String(it.get("kind", "")) == "academy":
			var p: Vector3 = it["pos"]
			found.append(it)
			print("AM akademi vid=%s pos=%s zemin=%.1f su=%.1f uzak=%.0f label=%s" % [str(it.get("vid", "")), p, Game.ground_height(p.x, p.z), Game.water_level(p.x, p.z) if Game.has_method("water_level") else -999.0, p.distance_to(pl.global_position), str(it.get("label", ""))])
	for it in found:
		if String(it.get("vid", "")) == "ame":
			pl.respawn(it["pos"] + Vector3(0, 0.5, 2.0))
			await _w(3.0)
			print("AM oyuncu kapida=%s yuzuyor=%s" % [pl.global_position, str(pl.swimming)])
			var nn = Interact.nearest(pl.global_position)
			print("AM yakin=%s" % str(nn.get("label", "")))
			await _shot("ame_akademi_kapi")
			Interiors.inst.enter(it)
			await _w(4.0)
			print("AM ic=%s" % Interiors.inst.inside)
			await _shot("ame_akademi_ic")
			for it2 in Interact.items:
				if it2["pos"].distance_to(pl.global_position) < 30.0:
					print("AM ic nokta kind=%s label=%s" % [str(it2.get("kind", "")), str(it2.get("label", ""))])
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	var tp: Vector3 = Exams.find_point(["training"])
	print("AM antrenman=%s zemin=%.1f su=%.1f" % [tp, Game.ground_height(tp.x, tp.z), Game.water_level(tp.x, tp.z)])
	Progress.set_story(3)
	Exams.flags()["academy_passed"] = true
	pl.respawn(tp + Vector3(0, 0.5, 3.0))
	for k in 12:
		await _w(1.0)
		if Exams.cur != "":
			break
	print("AM zil sinavi cur=%s oyuncu=%s ui=%s selam=%s story=%d" % [Exams.cur, pl.global_position, str(Game.ui_open), str(Exams._bell_greeted), Progress.story()])
	await _shot("ame_zil_selam")
	Exams.bell_start()
	await _w(2.0)
	print("AM zil basladi cur=%s" % Exams.cur)
	await _w(3.0)
	await _shot("ame_zil")
	for vid in []:
		var ap := Vector3.INF
		for it in Interact.items:
			if String(it.get("vid", "")) == vid and String(it.get("label", "")).contains("Akademi"):
				ap = it["pos"]
		var n := 0
		var nn := 1e9
		for d in get_tree().get_nodes_in_group("fighters").filter(func(q): return q is TrainingDummy):
			var dd: float = d.global_position.distance_to(ap)
			nn = minf(nn, dd)
			if dd < 80.0:
				n += 1
		print("AM kukla %s: 80m icinde=%d en_yakin=%.0f" % [vid, n, nn])
	get_tree().quit()
