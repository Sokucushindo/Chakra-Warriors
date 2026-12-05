extends Node
## Silahlı blok duruşu (2026-12-05): WIDS silahlarının her biriyle blok pozu, önden + yandan + 3/4 görüntü, silah ekseni sayıyla.
## Çıktı: GW satırları (silah, tür, uzun eksen karakter uzayında: +X sol, +Y yukarı, +Z ön), gw_<silah>_<açı>.png
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(9.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	await get_tree().create_timer(1.0).timeout
	if OS.get_environment("TURN") != "":
		pl.facing += deg_to_rad(float(OS.get_environment("TURN")))
		pl.model.rotation.y = pl.facing
	Hud.show_game_hud(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 32
	var wids := OS.get_environment("WIDS").split(",", false)
	for wid in wids:
		Gear.grant(Game.profile, wid, "sag")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.5).timeout
		Game.profile["weapon_drawn"] = true
		pl.model.set_drawn(true, false)
		await get_tree().create_timer(1.0).timeout
		pl.set_physics_process(true)
		pl.model.play("block", 0.08)
		pl.model.overlay.set_pose("guard", 1.0)
		pl.model.overlay.guard_dbg = true
		pl.set_physics_process(false)
		await get_tree().create_timer(1.2).timeout
		var sk: Skeleton3D = pl.model.skel
		var ga: Dictionary = pl.model._g_axes
		for sd0 in pl.model.overlay.guard_dbg_out:
			var o: Array = pl.model.overlay.guard_dbg_out[sd0]
			print("GW %s kind=%s side=%s len=%.2f long=%s thin=%s hand=%s" % [wid, pl.model.guard_kind, sd0, float(ga[sd0][2]), o[0].snapped(Vector3.ONE * 0.01), o[1].snapped(Vector3.ONE * 0.01), o[2].snapped(Vector3.ONE * 0.01)])
			print("GWS %s c=%s gs=%s" % [wid, str(ga[sd0].slice(3)), str(pl.model._gs_node)])
		pl.model.overlay.guard_dbg_out.clear()
		var hd: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin
		var fw: Vector3 = (sk.global_transform.basis * Vector3(0, 0, 1)).normalized()
		fw = Vector3(fw.x, 0, fw.z).normalized()
		var sd = fw.cross(Vector3.UP)
		var c = Vector3(pl.global_position.x, hd.y - 0.45, pl.global_position.z)
		var k := 0
		for o in [fw * 4.2, sd * 4.2, fw * 3.0 - sd * 3.0]:
			cam.global_position = c + o + Vector3.UP * 0.2
			cam.look_at(c, Vector3.UP)
			await get_tree().create_timer(0.25).timeout
			await main.shot("gw_%s_%d" % [wid, k])
			k += 1
		pl.model.overlay.set_pose("guard", 0.0)
	get_tree().quit()
