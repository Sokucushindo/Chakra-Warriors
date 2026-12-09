extends Node
## Senju ipucu (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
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
	var ei := -1
	for k in Cheats.EYES.size():
		if String(Cheats.EYES[k][0]) == "goz_ems":
			ei = k
	Cheats.give_eye(ei, 0, 0)
	for k in 10:
		await _w(1.0)
		if Hud.dialog_open():
			break
	print("SH diyalog=%s | %s" % [str(Hud.dialog_open()), Hud.last_dialog.substr(0, 120)])
	var opts: Array = Hud.last_options
	if not opts.is_empty():
		opts[0]["cb"].call()
	var wp = Game.profile.get("waypoint", [])
	var lw: Vector3 = LazyFx.g("KgPaths").site_world("lab")
	print("SH isaret=%s lab=%s" % [str(wp), lw])
	get_tree().quit()
