extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ou_%s.png" % n)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	# 1) görev kayıt memuru
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(5.0)
	var II = Interiors.inst
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = II.L(3.6, 1.8, 7.0)
	cam.look_at(II.L(5.6, 1.1, 4.3))
	cam.current = true
	Hud.show_game_hud(false)
	await _w(1.5)
	await _shot("memur")
	cam.queue_free()
	Hud.show_game_hud(true)
	Interiors.inst.exit_room() if Interiors.inst.has_method("exit_room") else null
	await _w(2.0)
	# 2) örgüt + forma
	Game.profile["level"] = 150
	var PO = LazyFx.g("PlayerOrg")
	PO._create("yohei", "")
	Hud.close_dialog()
	for p in PO.candidates().slice(0, 3):
		p["porg"] = true
		(PO.D()["members"] as Array).append(String(p["id"]))
	print("OU set sayısı=", PO.uniform_sets().size())
	var OP = LazyFx.g("OrgPanel")
	OP._fs = maxi(0, PO.uniform_sets().find("set_ronin"))
	OP._fc = [1, 3]
	Menus.clear()
	OP.open("forma")
	await _w(3.0)
	await _shot("pano1")
	PO.set_uniform(String(PO.uniform_sets()[OP._fs]), PO.UNI_COLORS[1][1], PO.UNI_COLORS[3][1])
	Menus.clear()
	OP.open("forma")
	await _w(1.0)
	PO.wear_uniform()
	print("OU oyuncu seti=", Game.profile["look"].get("set_id"), " boya=", Game.profile["look"].get("set_dye"))
	var m0: Dictionary = PO.members()[0]
	var lk: Dictionary = WorldPeople.look_of(m0)
	print("OU üye seti=", lk.get("set_id"), " boya=", lk.get("set_dye"))
	Menus.clear()
	OP.open("uye")
	await _w(3.0)
	await _shot("pano2")
	Menus.clear()
	ExamUI._resume()
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
