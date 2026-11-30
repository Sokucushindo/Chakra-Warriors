extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var k = Kage.st()
	Kage._ensure_squads()
	for i in 3:
		Kage._gen_requests()
	for rq in k["requests"]:
		rq["title"] = "Kaçakçı baskını"
	for lang in ["tr", "en"]:
		Lang.apply(lang)
		Menus.clear()
		LazyFx.g("KageDesk").open("gorev")
		await _w(1.5)
		for l in get_tree().root.find_children("*", "Label", true, false):
			var t: String = String(l.text)
			if ("aka" in t.to_lower() or "raid" in t.to_lower() or "baskın" in t.to_lower()) and l.is_visible_in_tree():
				print("DR %s: '%s' -> ekranda '%s'" % [lang, t, l.tr(t) if l.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else t])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/dr_%s.png" % lang)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
