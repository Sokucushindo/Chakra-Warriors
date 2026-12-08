extends Node
## Sürüm 2 pelerininde dört ayak koşu: yandan / önden görüntüler, el yere yakın mı (el kemiği yüksekliği)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/v2b_%s.jpg" % n, 0.85)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var bid := OS.get_environment("BEAST") if OS.get_environment("BEAST") != "" else "kurama"
	var fl := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 2, 400)
	cs.shape = bx
	fl.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	fl.add_child(mi)
	get_tree().current_scene.add_child(fl)
	fl.global_position = pl.global_position + Vector3(0, 400, 0)
	pl.respawn(fl.global_position + Vector3(0, 1.5, 0))
	await _w(1.0)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var lv := int(OS.get_environment("LVL")) if OS.get_environment("LVL") != "" else 5
	for b in ["kurama", "matatabi", "gyuki", "son_goku", "saiken"]:
		TailedBeasts.make_jinchuriki(b, true)
		await _w(0.5)
		pl.combat.modes.cloak.set_level(lv)
		await _w(1.2)
		var p: Vector3 = pl.global_position
		for v in 2:
			var d: Vector3 = -pl.face_dir() if v == 0 else pl.face_dir().cross(Vector3.UP).normalized()
			cam.global_position = p + d * 2.6 + Vector3.UP * 1.0
			cam.look_at(p + Vector3.UP * 1.2, Vector3.UP)
			cam.current = true
			await _shot("v2_%s_%d" % [b, v])
		pl.combat.modes.cloak.set_level(0)
		await _w(0.5)
		TailedBeasts.extract_from_player()
		await _w(0.3)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
