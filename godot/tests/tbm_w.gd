extends Node
## Temel kombo kare kaydı: oyuncu stadyumda, style_temel adımları overlay.play_keys ile ağır çekimde oynar.
## Her 0.05 sn (animasyon zamanı) iki açıdan (yan / 3-4 ön) kare -> _tmp/bm/<TAG>_<adım>_<kare>_<açı>.jpg
## Ortam: TAG (çıktı öneki), STEPS (ör. 0,1,2), SPD (ağır çekim katsayısı, varsayılan 0.25)
var main: Node
const KEYED = preload("res://scripts/combat/keyed_combos.gd")


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.25, 0.18, 0.12), "top": Color(0.15, 0.17, 0.2),
		"bottom": Color(0.15, 0.17, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	Hud.show_game_hud(false)
	var pl = main.player
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.settings["grass"] = 0
	await get_tree().create_timer(4.0).timeout
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var c = ChuninExam.stadium_pos("konoha")
	c.y = Game.ground_height(c.x, c.z) + 0.1
	pl.global_position = c
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	await get_tree().create_timer(2.0).timeout
	pl.set_physics_process(false)
	pl.global_position = Vector3(c.x, Game.ground_height(c.x, c.z), c.z)
	pl.rotation = Vector3.ZERO
	pl.model.rotation.y = 0.0
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 30.0
	cam.current = true
	var tag = OS.get_environment("TAG") if OS.get_environment("TAG") != "" else "old"
	var spd = float(OS.get_environment("SPD")) if OS.get_environment("SPD") != "" else 0.25
	var steps: Array = KEYED.steps("style_temel")
	var cid := OS.get_environment("CID")
	var wid := OS.get_environment("WID")
	if wid != "":
		Gear.grant(Game.profile, wid, "sag")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.5).timeout
		Game.profile["weapon_drawn"] = true
		pl.model.set_drawn(true, false)
		var wst := OS.get_environment("WST") if OS.get_environment("WST") != "" else "orta"
		Game.profile["wstance"] = wst
		pl.model.wstance = wst
		await get_tree().create_timer(1.0).timeout
		if cid == "":
			cid = load("res://scripts/combat/weapon_stance.gd").combo_id(Gear.base_id(wid), wst)
		print("WBM wid=%s st=%s cid=%s fam=%s" % [wid, wst, cid, load("res://scripts/combat/weapon_bm.gd").family(wid)])
	if cid != "":
		steps = KEYED.steps(cid)
	if OS.get_environment("BM") != "":
		steps = load("res://scripts/combat/temel_bm.gd").steps()
	if OS.get_environment("MEAS") != "":
		steps = []
		for mn in OS.get_environment("MEAS").split(","):
			steps.append(load("res://scripts/combat/temel_bm.gd").measured(mn))
	var only = OS.get_environment("STEPS")
	if OS.get_environment("JDUMP") != "":
		load("res://scripts/actors/body_mech.gd").dbg_dump = true
	pl.model.play("idle", 0.1)
	await get_tree().create_timer(0.5).timeout
	var sk: Skeleton3D = pl.model.skel
	var fw: Vector3 = (sk.global_transform.basis * Vector3(0, 0, 1))
	fw = Vector3(fw.x, 0, fw.z).normalized()
	var sd = fw.cross(Vector3.UP)
	print("BM fw=", fw, " pos=", pl.global_position)
	_dump_rest(sk)
	if OS.get_environment("IDLE") != "":
		pl.fight_until = Game.now() + 999.0
		pl.model.fight_on = true
		pl.model.fstyle = "temel"
		pl.model.play("idle", 0.1)
		pl.set_physics_process(true)
		await get_tree().create_timer(1.0).timeout
		for q in 60:
			pl.model.skel.process_mode = Node.PROCESS_MODE_INHERIT
			await get_tree().process_frame
		for q in 2:
			await get_tree().process_frame
			print("IDLEQ w=", pl.model.overlay.weights.get("fstance"), " spd=", pl.model.overlay.speed, " active=", pl.model.overlay.active, " skelproc=", pl.model.skel.process_mode, " cb=", pl.model.skel.modifier_callback_mode_process, " infl=", pl.model.overlay.influence)
		print("IDLEDBG cur=", pl.model.current, " key_t=", pl.model.overlay.key_t, " w_fs=", pl.model.overlay.weights.get("fstance", -1), " id=", pl.model.overlay.fstance_id, " bm=", pl.model.overlay._bm, " drawn=", pl.model.drawn, " weapons=", pl.model.weapons.size(), " tgt=", pl.model.overlay.targets.get("fstance", -1), " fon_in=", pl.model.fight_on, " st=", pl.model.fstyle, " w=", pl.model.overlay.weights, " proc=", pl.model.is_processing())
		for w in pl.model.weapons:
			if w["side"] == "Right":
				var wn: Node3D = w["node"]
				var dz: Vector3 = (pl.model.skel.global_basis.inverse() * wn.global_basis.z).normalized()
				print("WDIR sap ucu yönü (iskelet: +X sol, +Y yukarı, +Z ön) = %s  istenen bl = %s" % [str(dz.snapped(Vector3.ONE * 0.01)), str(pl.model.overlay.get("_bm_blade"))])
		for fr in 26:
			var ctr: Vector3 = pl.global_position + Vector3.UP * 1.0
			for v in 2:
				var off: Vector3 = (sd * 3.3) if v == 0 else (fw * 2.9 + sd * 1.7)
				cam.global_position = ctr + off + Vector3.UP * 0.15
				cam.look_at(ctr, Vector3.UP)
				await RenderingServer.frame_post_draw
				var im = get_viewport().get_texture().get_image()
				var w = im.get_width()
				var h = im.get_height()
				im = im.get_region(Rect2i(int(w * 0.32), 0, int(w * 0.36), h))
				im.resize(480, int(480.0 * h / (w * 0.36)))
				im.save_jpg(OS.get_environment("OUT") + "/%s_9_%02d_%d.jpg" % [tag, fr, v], 0.85)
			for q2 in 3:
				pl.model.skel.process_mode = Node.PROCESS_MODE_INHERIT
				await get_tree().process_frame
		get_tree().quit()
		return
	for i in steps.size():
		if only != "" and not (str(i) in only.split(",")):
			continue
		var st: Dictionary = steps[i]
		pl.model.overlay.key_mass = KEYED.mass(cid if cid != "" else "style_temel")
		if bool(st.get("two", false)) and not pl.model.weapons.is_empty():
			pl.model.rig.two_hand_node = pl.model.weapons[0]["node"]
			pl.model.rig.two_hand_off = KEYED.two_off(cid)
			pl.model.rig.two_hand_w = 1.0
		else:
			pl.model.rig.two_hand_w = 0.0
		pl.model.overlay.play_keys(st, spd)
		print("STEP %d %s len=%.2f hit=%.2f" % [i, String(st.get("name", "")), float(st["len"]), float(st["hit"])])
		var ln: float = float(st["len"])
		var fr := 0
		var at := 0.0
		var fst: float = float(OS.get_environment("FSTEP")) if OS.get_environment("FSTEP") != "" else 0.05
		while at <= ln + 0.001:
			var ctr: Vector3 = pl.global_position + Vector3.UP * 1.0
			var foot := OS.get_environment("FOOT")
			if foot != "":
				ctr = sk.global_transform * ((sk.get_bone_global_pose(sk.find_bone(foot + "Foot")).origin + sk.get_bone_global_pose(sk.find_bone(foot + "LowerLeg")).origin) * 0.5)
			for v in 2:
				var off: Vector3 = (sd * 3.3) if v == 0 else (fw * 2.9 + sd * 1.7)
				if foot != "":
					off = off * 0.5
				if v == 1 and OS.get_environment("TGT") != "":
					off = fw * 3.4 + Vector3.UP * 0.4
				if v == 1 and OS.get_environment("TOP") != "":
					off = Vector3.UP * 3.6 - fw * 0.05
				cam.global_position = ctr + off + Vector3.UP * 0.15
				cam.look_at(ctr, Vector3.UP)
				await RenderingServer.frame_post_draw
				var im = get_viewport().get_texture().get_image()
				var w = im.get_width()
				var h = im.get_height()
				var cw := 0.6 if OS.get_environment("WIDE") != "" else 0.36
				im = im.get_region(Rect2i(int(w * (0.5 - cw * 0.5)), 0, int(w * cw), h))
				im.resize(480, int(480.0 * h / (w * cw)))
				im.save_jpg(OS.get_environment("OUT") + "/%s_%d_%02d_%d.jpg" % [tag, i, fr, v], 0.85)
			var bmo = pl.model.overlay._bm
			if bmo != null:
				var js := ""
				for kk in bmo.dbg_joint:
					var vv = bmo.dbg_joint[kk]
					js += ("%s=%s " % [kk, str(vv.snapped(Vector3.ONE * 0.01))]) if vv is Vector3 else ("%s=%.0f " % [kk, vv])
				print("EKLEM adim %d t=%.2f %s" % [i, fr * 0.05, js])
				var bp := ""
				for bn in ["RightUpperLeg", "RightLowerLeg", "RightFoot", "Hips"]:
					bp += "%s=%s " % [bn, str(sk.get_bone_global_pose(sk.find_bone(bn)).origin.snapped(Vector3.ONE * 0.01))]
				print("GERCEK adim %d t=%.2f %s" % [i, fr * 0.05, bp])
			if OS.get_environment("JDUMP") != "" and bmo != null:
				var jd := ""
				for bn in bmo.DUMP_BONES:
					var q: Vector3 = bmo.dbg_pose.get(bn, Vector3.ZERO)
					jd += "%.4f,%.4f,%.4f;" % [q.x, q.y, q.z]
				print("JD %d %.4f %s" % [i, fr * fst, jd])
			if bmo != null and bmo.dbg_err >= 0.0:
				print("BAL adim %d t=%.2f agirlik merkezi - basan ayak = %.3f m" % [i, fr * 0.05, bmo.dbg_err])
			# 0.05 sn animasyon zamanı ilerle
			var target_t: float = minf(ln, (fr + 1) * fst)
			while pl.model.overlay.key_t >= 0.0 and pl.model.overlay.key_t < target_t - 0.0005:
				await get_tree().process_frame
			fr += 1
			at = fr * fst
		pl.model.overlay.stop_keys()
		await get_tree().create_timer(0.5).timeout
	get_tree().quit()


func _dump_rest(sk: Skeleton3D) -> void:
	for b in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes"]:
		var bi = sk.find_bone(b)
		if bi >= 0:
			print("REST %s %s par=%s" % [b, str(sk.get_bone_global_rest(bi).origin.snapped(Vector3.ONE * 0.001)), sk.get_bone_name(sk.get_bone_parent(bi))])
