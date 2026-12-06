extends Node
## Silah kombosu kare kare (2026-12-06): WIDS × STS için oyuncu rakibe kombo yapar, CAM açısından (0 ön 3/4, 1 sağ yan) her DT sn'de kare
## -> OUT/wcs_<silah>_<duruş>_<kare>.jpg ; WCS satırı: aile, kombo adımı, eylem.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.25, 0.18, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.15, 0.17, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.settings["grass"] = 0
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var c = ChuninExam.stadium_pos("konoha")
	c.y = Game.ground_height(c.x, c.z) + 0.3
	pl.respawn(c)
	await get_tree().create_timer(1.5).timeout
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	Hud.show_game_hud(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 34
	var out := OS.get_environment("OUT")
	var view := int(OS.get_environment("CAM")) if OS.get_environment("CAM") != "" else 0
	var dt := float(OS.get_environment("DT")) if OS.get_environment("DT") != "" else 0.1
	var dur := float(OS.get_environment("DUR")) if OS.get_environment("DUR") != "" else 3.2
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	for wid in OS.get_environment("WIDS").split(",", false):
		Gear.grant(Game.profile, wid, "sag")
		if OS.get_environment("SID") != "":   # SID: kıyafet seti (kumaş kombo sırasında sallanıyor mu)
			Gear.grant(Game.profile, OS.get_environment("SID"), "sag")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.0).timeout
		Game.profile["weapon_drawn"] = true
		pl.model.set_drawn(true, false)
		for st in (OS.get_environment("STS") if OS.get_environment("STS") != "" else "hafif,orta,agir").split(",", false):
			Game.profile["wstance"] = st
			pl.model.wstance = st
			pl.global_position = c + Vector3(0, 0, 1.2)
			e.global_position = Vector3(c.x, Game.ground_height(c.x, c.z - 0.9) + 0.1, c.z - 1.0)
			e.hp = 99999.0
			e.max_hp = 99999.0
			e.set_physics_process(false)
			pl.combat.lock_target = e
			pl.look_at(Vector3(e.global_position.x, pl.global_position.y, e.global_position.z), Vector3.UP)
			await get_tree().create_timer(0.8).timeout
			var p0: Vector3 = pl.global_position
			var fw: Vector3 = (e.global_position - p0)
			fw = Vector3(fw.x, 0, fw.z).normalized()
			var sd: Vector3 = fw.cross(Vector3.UP)
			var off: Vector3 = (fw * 2.0 - sd * 2.2) if view == 0 else (-sd * 3.4 + fw * 0.3)
			var t := 0.0
			var nx := 0.0
			var n := 0
			var hits := {}
			while t < dur:
				await get_tree().process_frame
				t += get_process_delta_time()
				e.blind_t = 1.0
				e.sub_bars = 0.0
				e.guard_bar = 0.0
				e.dodge_cd = 5.0
				if pl.combat.action in ["", "attack"]:
					pl.combat.attack()
				if pl.combat.did_hit:
					hits[pl.combat.step] = pl.combat.landed
				if t >= nx:
					nx += dt
					var ctr: Vector3 = pl.global_position + Vector3.UP * 0.95
					cam.global_position = ctr + off + Vector3.UP * 0.25
					cam.look_at(ctr, Vector3.UP)
					await RenderingServer.frame_post_draw
					var im = get_viewport().get_texture().get_image()
					var w = im.get_width()
					var h = im.get_height()
					im = im.get_region(Rect2i(int(w * 0.3), int(h * 0.0), int(w * 0.4), int(h * 1.0)))
					im.resize(300, int(300.0 * h / (w * 0.4)))
					im.save_jpg(out + "/wcs_%s_%s_%02d.jpg" % [wid, st, n], 0.82)
					var skl: Skeleton3D = pl.model.skel
					var lhp: Vector3 = _bone_at(skl, "LeftHand")
					var gd := -1.0
					for ww in pl.model.weapons:
						if ww["side"] == "Right":
							var wn: Node3D = ww["node"]
							var rel: Vector3 = lhp - wn.global_position
							var ax: Vector3 = wn.global_basis.z.normalized()
							gd = (rel - ax * rel.dot(ax)).length()
					var cr: Vector3 = _bone_at(skl, "RightUpperArm") - _bone_at(skl, "LeftUpperArm")
					var hr: Vector3 = _bone_at(skl, "RightUpperLeg") - _bone_at(skl, "LeftUpperLeg")
					var mb: Basis = skl.global_basis.orthonormalized().inverse()
					cr = mb * cr
					hr = mb * hr
					var cyaw: float = rad_to_deg(atan2(cr.z, -cr.x))
					var hyaw: float = rad_to_deg(atan2(hr.z, -hr.x))
					print("WCSF %s %s %02d step=%d act=%s tw=%.2f solel_sap=%.2f gogus=%.0f kalca=%.0f" % [wid, st, n, pl.combat.step, pl.combat.action, pl.model.rig.two_hand_w, gd, cyaw, hyaw])
					n += 1
			print("WCS %s %s fam=%s kombo=%s isabet=%s" % [wid, st, load("res://scripts/combat/weapon_bm.gd").family(wid), pl.combat._stance_wid(Gear.visual_id(wid)), str(hits)])
			pl.combat.action = ""
			await get_tree().create_timer(0.6).timeout
	get_tree().quit()


var _ba := {}
func _bone_at(sk: Skeleton3D, b: String) -> Vector3:
	var a = _ba.get(b)
	if a == null or not is_instance_valid(a) or a.get_parent() != sk:
		a = BoneAttachment3D.new()
		a.bone_name = b
		sk.add_child(a)
		_ba[b] = a
	return (a as Node3D).global_position
