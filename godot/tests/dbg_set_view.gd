extends Node
## Tek setin yetişkin gövdede görüntüsü: SID (set kimliği), OUT (jpg). Üst sıra 4 açı tam boy, alt sıra yaka + baldır yakın.
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "kısa", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	Hud.visible = false
	var pl = main.player
	Gear.grant(Game.profile, OS.get_environment("SID"), "sag")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	pl.global_position += Vector3(0, 300, 0)
	pl.set_physics_process(false)
	await get_tree().create_timer(3.0).timeout
	if OS.get_environment("ANIM") != "":
		pl.model.play(OS.get_environment("ANIM"), 0.1)
		await get_tree().create_timer(float(OS.get_environment("ANIM_T")) if OS.get_environment("ANIM_T") != "" else 0.7).timeout
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	var sk: Skeleton3D = pl.model.skel
	var fw: Vector3 = sk.global_basis.z
	fw = Vector3(fw.x, 0, fw.z).normalized()
	var base: Vector3 = pl.global_position
	var shots := []
	var bp = func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
	var neck: Vector3 = bp.call("Neck")
	var knee: Vector3 = (bp.call("LeftLowerLeg") + bp.call("LeftFoot")) * 0.5
	for v in [[0.0, base + Vector3.UP * 0.95, 3.4, 40], [40.0, base + Vector3.UP * 0.95, 3.4, 40], [180.0, base + Vector3.UP * 0.95, 3.4, 40], [-60.0, base + Vector3.UP * 0.95, 3.4, 40], [20.0, neck, 0.9, 40], [160.0, neck, 0.9, 40], [30.0, knee, 1.1, 40]]:
		var d: Vector3 = fw.rotated(Vector3.UP, deg_to_rad(v[0]))
		var c: Vector3 = v[1]
		cam.fov = v[3]
		cam.global_position = c + d * v[2]
		cam.look_at(c)
		if OS.get_environment("ANIM") == "":
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		var w = im.get_width(); var h = im.get_height()
		im = im.get_region(Rect2i(w / 2 - h * 3 / 10, 0, h * 3 / 5, h))
		im.resize(300, 500)
		shots.append(im)
	var sheet = Image.create(300 * shots.size(), 500, false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, 300, 500), Vector2i(i * 300, 0))
	sheet.save_jpg(OS.get_environment("OUT"), 0.88)
	print("SETVIEW bitti")
	get_tree().quit()
