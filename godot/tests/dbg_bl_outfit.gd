extends Node
## Blender'da yapılan chūnin kıyafetini (assets/outfit_bl/chunin_bl.glb) oyuncunun gerçek modeline giydir, çok açıdan çek
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _toon(col: Color) -> Material:
	# oyunun kendi toon gölgelendiricisi (kıyafetlerle aynı ışık / kenar parlaması), düz renk
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("use_vertex_color", false)
	m.set_shader_parameter("rim_amount", 0.45)
	m.set_shader_parameter("spec_amount", 0.05)
	return m

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.08, 0.06), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Game.world.env.time_of_day = 0.42
	var c0: Vector3 = Exams.find_point([OS.get_environment("PT") if OS.get_environment("PT") != "" else "ramen"], "konoha")
	var sp: Vector3 = c0 + Vector3(float(OS.get_environment("SX")) if OS.get_environment("SX") != "" else 0.0, 0, float(OS.get_environment("SZ")) if OS.get_environment("SZ") != "" else 0.0)
	sp.y = Game.ground_height(sp.x, sp.z) + 0.2
	main.player.respawn(sp)
	await _w(5.0)
	Hud.close_dialog()
	var pl = main.player
	print("BL ayni %s" % str(pl == Game.player))
	var mdl = pl.model
	var skel: Skeleton3D = mdl.skel
	print("BL skel=%s bones=%d hips=%d jbip=%d" % [skel.name, skel.get_bone_count(), skel.find_bone("Hips"), skel.find_bone("J_Bip_C_Hips")])
	for ch in skel.get_children():
		print("BL kid %s %s vis=%s" % [ch.name, ch.get_class(), str(ch.visible) if ch is Node3D else "-"])
	var sc: PackedScene = load("res://assets/outfit_bl/chunin_bl.glb")
	var inst = sc.instantiate()
	var oskel: Skeleton3D = inst.find_child("*", true, false) as Skeleton3D
	for n in inst.find_children("*", "Skeleton3D", true, false):
		oskel = n
	print("BL outfit skel=%s bones=%d hips=%d" % [oskel.name, oskel.get_bone_count(), oskel.find_bone("Hips")])
	var keep := ["Body", "Face"]
	if OS.get_environment("HIDE") != "0":
		for ch in skel.get_children():
			if ch is MeshInstance3D and not String(ch.name) in keep and not String(ch.name).to_lower().contains("hair") and not String(ch.name).to_lower().contains("face"):
				ch.visible = false
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.get_parent().remove_child(m)
		skel.add_child(m)
		m.skeleton = m.get_path_to(skel)
		# oyunun gövdesi gibi: bağ pozları düzeltilmiş dinlenme pozundan (içe aktarıcı boyun / göğüs / ayak dinlenmesini döndürüyor)
		if m.skin:
			var sk2: Skin = m.skin.duplicate()
			for i in sk2.get_bind_count():
				var bi := skel.find_bone(String(sk2.get_bind_name(i)))
				if bi >= 0:
					sk2.set_bind_pose(i, skel.get_bone_global_rest(bi).affine_inverse())
			m.skin = sk2
		for s in m.get_surface_override_material_count():
			var sm = m.mesh.surface_get_material(s)
			if sm is BaseMaterial3D:
				m.set_surface_override_material(s, _toon(sm.albedo_color))
		print("BL takildi %s" % m.name)
	inst.queue_free()
	# gövdenin eski el sargısı / eldiven boyası kapalı: eller ten renginde (Iruka çıplak el)
	var bmi: MeshInstance3D = skel.get_node_or_null("Body")
	if bmi:
		var mats := [bmi.material_override]
		for s in bmi.get_surface_override_material_count():
			mats.append(bmi.get_surface_override_material(s))
		for mm in mats:
			if mm is ShaderMaterial:
				mm.set_shader_parameter("no_wraps", true)
				mm.set_shader_parameter("arm_wraps", false)
				mm.set_shader_parameter("arm_wraps_full", false)
				mm.set_shader_parameter("gloves", false)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 40
	await _w(0.5)
	Hud.root.visible = false
	pl.input_locked = 99.0
	pl.model.play("idle", 0.1)
	pl.velocity = Vector3.ZERO
	var c: Vector3 = pl.global_position
	var fw: Vector3 = pl.model.global_transform.basis.z
	print("BL zemin %.2f sp %s ic %s" % [Game.ground_height(c.x, c.z), str(sp), str(Interiors.inst.inside if Interiors.inst else "")])
	print("BL poz %s model %s gorunur %s" % [str(c), str(pl.model.global_position), str(pl.model.is_visible_in_tree())])
	fw = -fw.normalized()
	var D := float(OS.get_environment("CD")) if OS.get_environment("CD") != "" else 5.0
	var shots := {"on": [fw.rotated(Vector3.UP, float(OS.get_environment("FA")) if OS.get_environment("FA") != "" else 0.0) * D * 0.7 + Vector3.UP * 1.2, 0.95], "yan": [fw.rotated(Vector3.UP, 1.0) * D + Vector3.UP * 1.4, 0.9],
		"arka": [-fw * D + Vector3.UP * 1.4, 0.9], "yakin": [fw.rotated(Vector3.UP, 0.5) * D * 0.5 + Vector3.UP * 1.45, 1.15]}
	for nm in shots:
		c = pl.global_position
		cam.global_position = c + shots[nm][0]
		cam.look_at(c + Vector3.UP * shots[nm][1])
		await _w(0.4)
		print("BL cek %s cam %s oyuncu %s aktif_kamera %s fw %s" % [nm, str(cam.global_position), str(pl.global_position), str(get_viewport().get_camera_3d() == cam), str(fw)])
		await main.shot("bl_" + nm)
		await main.shot("bl_" + nm)
	# yürürken de bak (deri bağı doğru mu)
	pl.model.play("run", 0.1)
	await _w(0.6)
	cam.global_position = c + fw.rotated(Vector3.UP, 1.2) * 3.0 + Vector3.UP * 1.2
	cam.look_at(c + Vector3.UP * 0.95)
	await main.shot("bl_kosu")
	get_tree().quit()
