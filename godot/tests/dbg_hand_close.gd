extends Node
## El + bilek yakın çekim (çıplak kollu set, yetişkin): ön, yan, üst; HK= etiketi dosya adına
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": OS.get_environment("GEN") if OS.get_environment("GEN") != "" else "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var vv = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
	await _w(2.5)
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 22
	cam.current = true
	for sid in Array(OS.get_environment("SETS").split(",")):
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		if OS.get_environment("FIGHT") != "":   # savaş duruşu: yumruklar sıkılı (eldiveni en çok zorlayan)
			pl.fight_until = Game.now() + 999.0
			pl.model.fight_on = true
		if OS.get_environment("ANIM") != "":
			pl.model.play(OS.get_environment("ANIM"), 0.1)
		await _w(1.4)
		await _shoot(pl, cam, sid)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()


func _shoot(pl, cam, sid) -> void:
	var ov = pl.model.overlay
	ov.probe_bones = ["LeftHand", "LeftLowerArm"]
	var md = null
	if OS.get_environment("LIFT") != "":
		md = SkeletonModifier3D.new()
		md.set_script(load("res://tests/arm_lift_mod.gd"))
		md.ang = float(OS.get_environment("LIFT"))
		pl.model.skel.add_child(md)
	await _w(0.5)
	if OS.get_environment("HIDEBODY") != "":
		pl.model.body_mesh.visible = false
	if OS.get_environment("BONECOL") != "":   # deri: baskın kemiğe göre renk (sızıntının kaynağı)
		var bmi: MeshInstance3D = pl.model.body_mesh
		var skn2: Skin = bmi.skin
		var pal := {"Hand": Color(1, 0, 0), "Thumb": Color(0, 1, 0), "Index": Color(0, 0, 1), "Middle": Color(1, 1, 0), "Ring": Color(0, 1, 1), "Little": Color(1, 0, 1), "LowerArm": Color(1, 0.5, 0)}
		var nm := ArrayMesh.new()
		for s in bmi.mesh.get_surface_count():
			var a = bmi.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var B = a[Mesh.ARRAY_BONES]
			var W = a[Mesh.ARRAY_WEIGHTS]
			var per: int = B.size() / maxi(1, V.size())
			var C := PackedColorArray()
			C.resize(V.size())
			for i in V.size():
				var bw := 0.0
				var bn := ""
				for j in per:
					if float(W[i * per + j]) > bw:
						bw = W[i * per + j]
						bn = String(skn2.get_bind_name(int(B[i * per + j])))
						if bn == "":
							bn = pl.model.skel.get_bone_name(skn2.get_bind_bone(int(B[i * per + j])))
				var cc := Color(0.5, 0.5, 0.5)
				for k in pal:
					if bn.contains(k) and not (k == "Hand" and bn.contains("Thumb")):
						cc = pal[k]
				if bn.contains("Metacarpal"):
					cc = cc.darkened(0.5)
				if bn.contains("Distal"):
					cc = cc.lightened(0.5)
				C[i] = cc
			a[Mesh.ARRAY_COLOR] = C
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		bmi.mesh = nm
		var mt := StandardMaterial3D.new()
		mt.vertex_color_use_as_albedo = true
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmi.material_override = mt
	while md != null and md.gp.is_empty():
		await _w(0.1)
	await _w(0.2)
	var skl: Skeleton3D = pl.model.skel
	var HN := OS.get_environment("HAND") if OS.get_environment("HAND") != "" else "Left"
	var hbi := skl.find_bone(HN + "Hand")
	var hp: Vector3 = (skl.global_transform * skl.get_bone_global_pose(hbi)).origin
	var f: Vector3 = pl.face_dir()
	var r: Vector3 = f.cross(Vector3.UP)
	var k := 0
	var D := float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 1.1
	var offs: Array = [f * 1.1, -r * 1.1 + f * 0.2, (f - r).normalized() * 1.1 + Vector3.UP * 0.3]
	var lk0: Vector3 = hp - Vector3.UP * 0.06
	if D < 1.0:   # elin kendi ekseni: el sırtı, avuç, başparmak yanı, serçe yanı
		var gp = func(bn: String) -> Vector3: return skl.global_transform * (md.gp[bn] if md != null and md.gp.has(bn) else skl.get_bone_global_pose(skl.find_bone(bn)).origin)
		var h0: Vector3 = gp.call(HN + "Hand")
		var mp: Vector3 = gp.call(HN + "MiddleProximal")
		var dd: Vector3 = (mp - h0).normalized()
		var sd: Vector3 = (gp.call(HN + "IndexProximal") - gp.call(HN + "LittleProximal")).normalized()
		var nn: Vector3 = dd.cross(sd).normalized()
		if nn.dot(-r if HN == "Left" else r) < 0.0:
			nn = -nn
		lk0 = h0.lerp(mp, 0.75)
		offs = [(nn + dd * 0.15).normalized() * D, (-nn + dd * 0.15).normalized() * D, (sd + nn * 0.4).normalized() * D, (-sd + nn * 0.4).normalized() * D]
	if OS.get_environment("WIDE") != "":
		offs = [f * 2.5]
		lk0 = pl.global_position + Vector3.UP * 1.0
	for off in offs:
		var lk: Vector3 = lk0
		cam.global_position = lk + off
		cam.look_at(lk, Vector3.UP if absf((off as Vector3).normalized().y) < 0.9 else Vector3.FORWARD)
		await _w(0.25)
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		var w = im.get_width(); var h = im.get_height()
		im = im.get_region(Rect2i(w / 2 - h / 2, 0, h, h))
		im.resize(420, 420)
		im.save_png("D:/Naruto 3D Game/_tmp/gl/%shand_%s_%d.png" % [OS.get_environment("PFX"), sid, k])
		k += 1
