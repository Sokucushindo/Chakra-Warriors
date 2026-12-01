extends Node
## Şapka boyası + saç: hasır şapka ve Akatsuki şapkası kırmızıya boyanır, yeniden kurulur; önden / alttan / yandan
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "s2", "hair": Color(0.85, 0.6, 0.15), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 30
	var pr = Game.profile
	for id in (OS.get_environment("HATS") if OS.get_environment("HATS") != "" else "kasa,akatsuki_sapkasi").split(","):
		Gear.grant(pr, id, "kafa")
		var g: Dictionary = Gear.equipped(pr, "kafa")
		var dye := OS.get_environment("DYE") != "0"
		if dye:
			g["c1"] = Color(0.85, 0.1, 0.1).to_html(false)
			g["dyed_c1"] = true
		Gear.apply_look(pr)
		pl.rebuild_model()
		await _w(2.5)
		g["c1"] = Color(0.15, 0.3, 0.9).to_html(false)   # ikinci boya: mavi (önbellek eski rengi tutuyor mu)
		Gear.apply_look(pr)
		pl.rebuild_model()
		await _w(2.5)
		print("HAT %s id=%s c1=%s look.headgear=%s head_style=%s" % [id, g.get("id"), g.get("c1"), str(pl.model.look.get("headgear")), str(pl.model.look.get("head_style"))])
		cam.current = true
		var fd: Vector3 = pl.face_dir()
		var sd: Vector3 = fd.cross(Vector3.UP).normalized()
		var head: Vector3 = (pl.model.skel.global_transform * pl.model.skel.get_bone_global_pose(pl.model.skel.find_bone("Head"))).origin + Vector3.UP * 0.08
		for vv in [["on", fd * 1.6 + Vector3.UP * 0.1], ["alt", fd * 1.1 - Vector3.UP * 0.6], ["yan", -sd * 1.6], ["arka", -fd * 1.5 + Vector3.UP * 0.3]]:
			cam.global_position = head + vv[1]
			cam.look_at(head)
			await _w(0.15)
			await main.shot("hat_%s_%s" % [id, vv[0]])
	get_tree().quit()
