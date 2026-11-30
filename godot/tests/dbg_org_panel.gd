extends Node
## Kendi örgütün panosu: kur, genel, üyeler, aday, görev (avcı / ihtilal), rehineler — görüntüler
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/op_%s.png" % n)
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
	var OP = LazyFx.g("OrgPanel")
	var PO = LazyFx.g("PlayerOrg")
	Menus.clear(); OP.open(); await _w(1.5); await _shot("kur")
	PO._create("kariudo", "")
	Hud.close_dialog()
	var cs: Array = PO.candidates()
	for p in cs.slice(0, 3):
		p["porg"] = true
		(PO.D()["members"] as Array).append(String(p["id"]))
	PO.D()["funds"] = 48000
	# rehine
	LazyFx.g("Kidnap").D()["held"] = [{"name": "Sunagawa Shun", "look": WorldPeople.arch_of(cs[3]).get("look", {}) if cs.size() > 3 else {}, "vid": "suna", "ninja": true, "level": 80, "rank": 2, "wp": ""}]
	print("OP örgüt=", PO.D()["name"], " üye=", PO.members().size(), " aday=", PO.candidates().size())
	for t in ["genel", "uye", "ara", "gorev", "rehine"]:
		Menus.clear(); OP.open(t); await _w(2.5); await _shot(t)
	PO.D()["goal"] = "kakumei"
	PO.D()["target"] = "kumo"
	Menus.clear(); OP.open("gorev"); await _w(1.5); await _shot("gorev_kakumei")
	Lang.apply("en")
	PO.D()["goal"] = "kariudo"
	Menus.clear(); OP.open("uye"); await _w(2.5); await _shot("uye_en")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
