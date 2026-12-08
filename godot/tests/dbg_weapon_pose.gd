extends Node
## Rikudō Sennin Mōdo kıyafeti: önce / açık (ön, arka, yan) / bitince
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/nb_%s.jpg" % n, 0.85)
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
	Gear.grant(Game.profile, OS.get_environment("W") if OS.get_environment("W") != "" else "nunoboko", "sag")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await _w(1.5)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var vw = func(n: String, dir: Vector3):
		var p: Vector3 = pl.global_position
		cam.global_position = p + dir * 2.6 + Vector3.UP * 1.2
		cam.look_at(p + Vector3.UP * 1.0, Vector3.UP)
		cam.current = true
		await _shot(n)
	var f: Vector3 = pl.face_dir()
	var sd: Vector3 = f.cross(Vector3.UP).normalized()
	await vw.call("w0_sirtta_on", f)
	await vw.call("w1_sirtta_yan", sd)
	await vw.call("w1b_sirtta_arka", -f)
	Game.profile["weapon_drawn"] = true
	pl.model.set_drawn(true, false)
	await _w(1.2)
	await vw.call("w2_elde_on", f)
	await vw.call("w3_elde_yan", sd)
	pl.model.fight_on = true
	pl.set("_fs_t", 99.0)
	await _w(1.2)
	await vw.call("w4_savas_on", f)
	await vw.call("w5_savas_yan", sd)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
