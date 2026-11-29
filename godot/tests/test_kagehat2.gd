extends Node
## Striker Kage şapkaları: 5 köy, ön + 3/4 + yan + arka
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "age": "adult", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "s2", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while main.loading != null:
		await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	var vv = Game.village("suna")
	main.player.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
	await get_tree().create_timer(2.0).timeout
	main.player.set_physics_process(false)
	Hud.show_game_hud(false)
	var vids = ["konoha", "kumo", "kiri", "iwa", "suna"]
	var ms = []
	for i in vids.size():
		var m = CharacterModel.new()
		get_tree().current_scene.add_child(m)
		var lk = Game.profile["look"].duplicate()
		lk["head_style"] = "kage"
		lk["hair_style"] = OS.get_environment("HAIR") if OS.get_environment("HAIR") != "" else lk.get("hair_style", "s2")
		lk["kage_vid"] = vids[i]
		m.setup(lk)
		m.global_position = main.player.global_position + Vector3(i * 6.0, 0, -4)
		m.rotation.y = PI
		ms.append(m)
	main.player.visible = false
	await get_tree().create_timer(0.8).timeout
	var cam = Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 30
	cam.current = true
	for i in vids.size():
		var hb = ms[i].skel.find_bone("Head")
		var c: Vector3 = (ms[i].skel.global_transform * ms[i].skel.get_bone_global_pose(hb)).origin + Vector3(0, 0.02, 0)
		for v in ([["alt", Vector3(0.4, -1.3, 1.3)], ["altyan", Vector3(1.3, -1.2, 0.5)], ["on", Vector3(0, 0.15, 2.0)], ["yan", Vector3(2.0, 0.1, 0)]] if OS.get_environment("ALT") != "" else [["on", Vector3(0, 0.15, 2.0)], ["ceyrek", Vector3(1.4, 0.15, 1.4)], ["yan", Vector3(2.0, 0.1, 0)], ["arka", Vector3(0, 0.3, -2.0)]]):
			cam.global_position = c + v[1]
			cam.look_at(c)
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			var w = im.get_width(); var h = im.get_height()
			im = im.get_region(Rect2i(w / 2 - h / 3, h / 6, h * 2 / 3, h * 2 / 3))
			im.resize(300, 300)
			im.save_png("D:/Naruto 3D Game/_tmp/kh/%s%s_%s.png" % [OS.get_environment("TAG"), vids[i], v[0]])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
