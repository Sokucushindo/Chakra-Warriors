extends Node
## Pein Rikudō beden seçici (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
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
	var ri := -1
	for k in Cheats.EYES.size():
		if String(Cheats.EYES[k][0]) == "goz_rinnegan":
			ri = k
	Cheats.give_eye(ri, 0, 0)
	await _w(0.5)
	Hud.close_dialog()
	var SP = SixPaths
	var d: Dictionary = SP.data()
	var a: Dictionary = Enemy.archetype("kumo", 0)
	for k in 3:
		d["bodies"].append({"id": k + 1, "name": "Beden %d" % (k + 1), "level": 40, "arch": var_to_str(a)})
	d["slots"] = {"tendo": 1, "shurado": 2}
	Menus._eyes_paths = true
	Menus.ninja_menu(main, "eyes")
	await _w(1.0)
	var rows: Array = []
	for lb in get_tree().root.find_children("*", "Label", true, false):
		if lb.text == Lang.upper(Lang.t("Shuradō")):
			rows.append(lb.get_parent())
	print("RK satir=%d" % rows.size())
	if not rows.is_empty():
		var nxt: Button = null
		for b in rows[0].get_children():
			if b is Button and b.text == "▶":
				nxt = b
		for k in 6:
			nxt.pressed.emit()
			await _w(0.1)
			print("RK adim %d tendo=%d shurado=%d" % [k, SP.slot_id("tendo"), SP.slot_id("shurado")])
	get_tree().quit()
