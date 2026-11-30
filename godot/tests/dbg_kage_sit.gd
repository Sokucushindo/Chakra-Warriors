extends Node
## Kage makamındaki Kage ve zirvedeki Kage'lerin oturuşu (yükseklik ölçümü)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _foot(n) -> float:
	var sk: Skeleton3D = n.model.skel
	var b := sk.find_bone("LeftFoot")
	return (sk.global_transform * sk.get_bone_global_pose(b)).origin.y
func _dump(tag: String, org: Vector3, f: Callable) -> void:
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.interior and f.call(n):
			print("KS ", tag, " ", String(n.display).get_slice(" ", 0), " rol=", n.role, " anim=", n.model.anim.current_animation, " pos=", snappedf(n.global_position.y - org.y, 0.01), " modelY=", snappedf(n.model.position.y, 0.01), " kalça=", snappedf(n._hips_w().y - org.y, 0.01), " ayak=", snappedf(_foot(n) - org.y, 0.01), " seat=", snappedf(n._seat_y - org.y, 0.01) if not is_nan(n._seat_y) else -1.0, " stool=", n._stool != null)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Game.profile["rank"] = 3
	var KS = LazyFx.g("KageSummit")
	var dr: Dictionary = KS.host_door("konoha")
	main.player.respawn(dr["pos"])
	await _w(1.5)
	Interiors.inst.enter(dr)
	await _w(6.0)
	var org: Vector3 = Interiors.inst.origin
	_dump("makam", org, func(n): return n.has_meta("kage_vid"))
	Interiors.inst.exit()
	await _w(3.0)
	Game.profile["rank"] = 6
	KS.D()["cur"] = {"host": "konoha", "items": [], "until": Aging.clock() + 999.0, "at": Aging.clock()}
	var d2: Dictionary = dr.duplicate()
	d2["room"] = "zirve"
	d2["vid"] = "konoha"
	Interiors.inst.enter(d2)
	await _w(7.0)
	_dump("zirve", Interiors.inst.origin, func(n): return n.has_meta("summit_kage"))
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.has_meta("summit_kage"):
			var sk: Skeleton3D = n.model.skel
			var hb := sk.find_bone("Hips")
			print("KS  ", String(n.display).get_slice(" ", 0), " ölçek=", n.model.age_scale, " oynuyor=", n.model.anim.is_playing(), " konum=", snappedf(n.model.anim.current_animation_position, 0.01), " hips_pose_y=", snappedf(sk.get_bone_pose_position(hb).y, 0.01), " rest_y=", snappedf(sk.get_bone_rest(hb).origin.y, 0.01), " skel_ölçek=", sk.global_transform.basis.get_scale().y, " footik=", n.model.overlay.foot_ik if n.model.overlay else null, " body=", n.model.look.get("body", ""), " build=", n.model.look.get("build", ""))
	var log := {}
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.has_meta("summit_kage"):
			var nm := String(n.display).get_slice(" ", 0)
			log[nm] = []
			n.model.anim.animation_started.connect(func(a): (log[nm] as Array).append(String(a)))
	for rep in 4:
		await _w(0.7)
		for n in get_tree().get_nodes_in_group("talkers"):
			if n is Villager and n.has_meta("summit_kage"):
				var sk: Skeleton3D = n.model.skel
				var cm = get_viewport().get_camera_3d()
				print("KS   vis=", n.model.is_visible_in_tree(), " skel_fr=", n.model._skel_fr, " kamera=", cm.name if cm else "yok", " uzaklık=", cm.global_position.distance_to(n.model.global_position) if cm else -1.0, " proc=", n.model.is_processing(), " model_pm=", n.model.process_mode, " can=", n.model.can_process())
				print("KS t%d %s konum=%.2f hips=%.2f anim_pm=%d skel_pm=%d thr=%s modelY=%.2f" % [rep, String(n.display).get_slice(" ", 0), n.model.anim.current_animation_position, sk.get_bone_pose_position(sk.find_bone("Hips")).y, n.model.anim.process_mode, sk.process_mode, str(n.model._thr_live), n.model.position.y])
	for k in log:
		print("KS anim başlangıçları ", k, " ", (log[k] as Array).size(), " ", (log[k] as Array).slice(0, 8))
	var o2: Vector3 = Interiors.inst.origin
	var cam2 := Camera3D.new()
	main.add_child(cam2)
	cam2.current = true
	cam2.fov = 55
	var cc := o2 + Vector3(0, 0, -19.0 * 0.55)
	cam2.global_position = cc + Vector3(0, 2.2, 7.5)
	cam2.look_at(cc + Vector3(0, 0.7, 0))
	Hud.show_game_hud(false)
	await _w(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ksit_zirve.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
