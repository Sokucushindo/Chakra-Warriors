extends Node
## Sürüm 2 pelerininde dört ayak koşu: yandan / önden görüntüler, el yere yakın mı (el kemiği yüksekliği)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/quad_%s%s.jpg" % [OS.get_environment("SPRINT"), n], 0.85)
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
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	if OS.get_environment("MODE") != "":
		TailedBeasts.beasts()[bid]["unbound"] = true
		TailedBeasts.beasts()[bid]["trust"] = 100.0
		Cheats.full_bond()
		if not Game.profile.has("mastery"):
			Game.profile["mastery"] = {}
		for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
			Game.profile["mastery"][k] = 230.0
		var M = LazyFx.g("Modes")
		M.select(OS.get_environment("MODE"))
		pl.max_chakra = maxf(pl.max_chakra, 600.0)
		pl.chakra = pl.max_chakra
		M.tap()
		print("QR mod=%s kilit=%s link=%s lvl=%d bound=%s" % [OS.get_environment("MODE"), M.lock_reason(OS.get_environment("MODE")), str(pl.combat.modes.cloak.get_meta("link", false)), pl.combat.modes.cloak.level, str(TailedBeasts.bound(bid))])
		await _w(1.0)
		print("BDm sel=%s msg=%s kc=%s" % [M.selected(), Hud.msg_lbl.text, str(Buffs.has("kyubi_chakura"))])
		TailedBeasts.teach_beast_arts()
		var a = Enemy.archetype("rogue", 0)
		a["respawn"] = false
		var e = Enemy.new()
		e.setup(a)
		get_tree().current_scene.add_child(e)
		e.global_position = pl.global_position + pl.face_dir() * 15.0 + Vector3.UP * 0.5
		var sl: Array = Game.profile.get("slots", [])
		sl[0] = "bijudama"
		Game.profile["slots"] = sl
		pl.chakra = pl.max_chakra
		pl.combat.cooldowns.erase("bijudama")
		await _w(1.5)
		var ch0: float = pl.chakra
		var BM = LazyFx.g("BijuModes")
		print("BD0 tier=%d bid=%s beast=%s tl=%d" % [int(BM.tier), String(BM.bid), pl.combat.modes.cloak.beast_id(), pl.combat.modes.cloak.tech_level()])
		pl.combat.begin_cast("bijudama")
		await _w(0.2)
		print("BD1 action=%s msg=%s" % [pl.combat.action, Hud.msg_lbl.text])
		await _w(2.8)
		print("BD ogrendi=%s chakra %.0f->%.0f cd=%.1f msg=%s ehp=%.0f/%.0f" % [str("bijudama" in Game.profile["learned"]), ch0, pl.chakra, float(pl.combat.cooldowns.get("bijudama", -1.0)), Hud.msg_lbl.text, e.hp, e.max_hp])
		Game.delete_slot(95); Game.profile = {}
		get_tree().quit()
		return
	else:
		pl.combat.modes.cloak.set_level(5)
	await _w(1.5)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	Input.action_press("forward")
	if OS.get_environment("SPRINT") == "1":
		for c in Keys.binds.get("dash", []):
			if c > 0:
				var ev := InputEventKey.new()
				ev.physical_keycode = c
				ev.keycode = c
				ev.pressed = true
				Input.parse_input_event(ev)
		Input.action_press("dash")
	for k in 8:
		await _w(0.13)
		var p: Vector3 = pl.global_position
		var side: Vector3 = pl.face_dir().cross(Vector3.UP).normalized()
		cam.global_position = p + side * 3.2 + Vector3.UP * 0.8
		cam.look_at(p + Vector3.UP * 0.6, Vector3.UP)
		cam.current = true
		var sk: Skeleton3D = pl.model.skel if pl.model.get("skel") else null
		var hy := "-"
		if sk:
			var parts := []
			for bn in ["Hips", "Chest", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftFoot"]:
				var i := sk.find_bone(bn)
				if i >= 0:
					parts.append("%s=%.2f" % [bn, (sk.global_transform * sk.get_bone_global_pose(i)).origin.y - p.y])
			hy = " ".join(parts)
		var lh := sk.find_bone("LeftHand")
		var hz: float = (pl.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(lh)).origin).z
		print("QR fs=%s k=%d anim=%s quad=%.2f kosu=%.2f dortnala=%s hiz=%.1f solel_ileri=%.2f elY=%s" % [pl.model.fstyle, k, pl.model.current, pl.model.overlay.weights.get("quad_run", 0.0), pl.model.overlay.weights.get("ninja_run", 0.0), str(pl.model.get_meta("quad_sprint", false)), Vector2(pl.velocity.x, pl.velocity.z).length(), hz, hy])
		await _shot("yan_%d" % k)
	Input.action_release("forward")
	Input.action_release("dash")
	# duruş: savaş beklemesi + yürüme (Bağ Modu insan hâlinde yere uzanmamalı)
	pl.model.fight_on = true
	for st in ["dur", "yuru"]:
		if st == "yuru":
			Input.action_press("forward")
		await _w(1.2)
		var p2: Vector3 = pl.global_position
		var side2: Vector3 = pl.face_dir().cross(Vector3.UP).normalized()
		cam.global_position = p2 + side2 * 3.2 + Vector3.UP * 0.9
		cam.look_at(p2 + Vector3.UP * 0.7, Vector3.UP)
		var sk2: Skeleton3D = pl.model.skel
		var hh := (sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone("LeftHand"))).origin.y - p2.y
		var hp := (sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone("Hips"))).origin.y - p2.y
		print("QR2 %s fs=%s anim=%s quad=%.2f el_y=%.2f kalca_y=%.2f" % [st, pl.model.fstyle, pl.model.current, pl.model.overlay.weights.get("quad_run", 0.0), hh, hp])
		await _shot("st_" + st)
		Input.action_release("forward")
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
