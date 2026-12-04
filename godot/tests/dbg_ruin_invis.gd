extends Node
## Discord: yok edilen Konoha'da görünmez duvar. Köy yıkılınca hâlâ açık kalan yüksek çarpışma şekilleri (RI satırları)
var main: Node


static func _bounds(cs: CollisionShape3D) -> AABB:
	var s = cs.shape
	var pts := PackedVector3Array()
	if s is ConvexPolygonShape3D:
		pts = s.points
	elif s is ConcavePolygonShape3D:
		var f: PackedVector3Array = s.get_faces()
		for q in range(0, f.size(), maxi(1, f.size() / 60)):
			pts.append(f[q])
	elif s is BoxShape3D:
		var h = s.size * 0.5
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				for sz in [-1, 1]:
					pts.append(Vector3(h.x * sx, h.y * sy, h.z * sz))
	elif s is CylinderShape3D or s is CapsuleShape3D:
		pts.append(Vector3(-s.radius, -s.height * 0.5, -s.radius)); pts.append(Vector3(s.radius, s.height * 0.5, s.radius))
	elif s is SphereShape3D:
		pts.append(Vector3.ONE * -s.radius); pts.append(Vector3.ONE * s.radius)
	if pts.is_empty():
		return AABB(cs.global_position, Vector3.ZERO)
	var ab = AABB(cs.global_transform * pts[0], Vector3.ZERO)
	for p in pts:
		ab = ab.expand(cs.global_transform * p)
	return ab


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	for w in 40:
		await get_tree().create_timer(0.5).timeout
		if Interiors.inst.inside != "" and not Interiors.inst.busy and w > 6:
			break
	Hud.close_dialog()
	Interiors.inst.exit()
	await get_tree().create_timer(3.0).timeout
	VillageFall.destroy("konoha", "")
	await get_tree().create_timer(25.0).timeout
	var root = Game.world.find_child("Konoha", true, false)
	var c = VillageFall.center("konoha")
	var R = float(Game.village("konoha")["r"])
	var by := {}
	var tot = 0
	for cs in root.find_children("*", "CollisionShape3D", true, false):
		if cs.disabled or cs.shape == null:
			continue
		var ab = _bounds(cs)
		var cc = ab.get_center()
		if Vector2(cc.x - c.x, cc.z - c.z).length() > R * 0.95:
			continue
		var top = ab.end.y - Game.terrain_height(cc.x, cc.z)
		if top < 3.5 or ab.size.y > 150.0:
			continue
		var owner_n = cs.get_parent().get_parent()
		var k = "%s/%s %s" % [String(owner_n.name) if owner_n else "?", String(cs.get_parent().name), cs.shape.get_class()]
		by[k] = int(by.get(k, 0)) + 1
		if tot < 6:
			var gp = cs.global_position
			var best = null; var bd = 1e9
			for id in VillageRuin._z:
				for g in VillageRuin._z[id]["groups"]:
					var dd = Vector2(gp.x - g["pos"].x, gp.z - g["pos"].z).length()
					if dd < bd: bd = dd; best = g
			print("RI ornek sekil gp=%s ab=%s | en yakin grup %.1f m w=%.1f d=%.1f ev=%s gizli=%s" % [gp, ab, bd, best["w"], best["d"], best["house"], best["hidden"]])
		tot += 1
	print("RI acik yuksek sekil=%d" % tot)
	for id in VillageRuin._z:
		var st = VillageRuin._z[id]
		var gs: Array = st.get("groups", [])
		var nh = 0; var nho = 0; var nsh = 0; var npr = 0
		for g in gs:
			if g["house"]: nho += 1
			if g["hidden"]: nh += 1
			if g["prot"]: npr += 1
			nsh += g["shapes"].size()
		print("RI bolge %d: grup=%d ev=%d gizli=%d korunan=%d sekil=%d busy=%s applied=%s shells=%d" % [id, gs.size(), nho, nh, npr, nsh, st.get("busy"), st.get("applied"), st.get("shells", []).size()])
	var mmis = root.find_children("*", "MultiMeshInstance3D", true, false)
	var hidden_det = 0; var vis_det = 0
	for mmi in mmis:
		var mm: MultiMesh = mmi.multimesh
		if mm == null or not mm.use_colors: continue
		for i in mm.instance_count:
			var o = mmi.global_transform * mm.get_instance_transform(i).origin
			if Vector2(o.x - c.x, o.z - c.z).length() < R * 0.9:
				if mm.get_instance_transform(i).basis.get_scale().x < 0.01: hidden_det += 1
				else: vis_det += 1
	print("RI renkli MM ornek: gizli=%d gorunur=%d" % [hidden_det, vis_det])
	var fl := {}
	var fpos := []
	for mmi in mmis:
		var mm: MultiMesh = mmi.multimesh
		if mm == null or mm.mesh == null or not mmi.visible: continue
		for i in mm.instance_count:
			var xf = mm.get_instance_transform(i)
			if xf.basis.get_scale().x < 0.01: continue
			var o = mmi.global_transform * xf.origin
			if Vector2(o.x - c.x, o.z - c.z).length() > R * 0.9: continue
			var ab: AABB = (mmi.global_transform * xf) * mm.mesh.get_aabb()
			if ab.position.y - Game.terrain_height(o.x, o.z) > 3.0:
				var k = "MM %s parent=%s colors=%s end=%.0f" % [str(mm.mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)), mmi.get_parent().name, mm.use_colors, mmi.visibility_range_end]
				fl[k] = int(fl.get(k, 0)) + 1
				if fpos.size() < 5: fpos.append(o)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var ab2: AABB = mi.global_transform * mi.get_aabb()
		var o2 = ab2.get_center()
		if Vector2(o2.x - c.x, o2.z - c.z).length() > R * 0.9 or ab2.size.y > 100: continue
		if ab2.position.y - Game.terrain_height(o2.x, o2.z) > 3.0:
			var k2 = "MI %s parent=%s" % [mi.name, mi.get_parent().name]
			fl[k2] = int(fl.get(k2, 0)) + 1
			if fpos.size() < 10: fpos.append(o2)
	var ks2 = fl.keys(); ks2.sort_custom(func(a, b): return fl[a] > fl[b])
	for k in ks2.slice(0, 30): print("RI havada %s : %d" % [k, fl[k]])
	print("RI havada ornek yerler %s" % str(fpos))
	var pp = Game.player.global_position
	var cam = Camera3D.new(); get_tree().current_scene.add_child(cam)
	cam.global_position = c + Vector3(60, 40, 60); cam.look_at(c, Vector3.UP); cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/ri.png"))
	var ks = by.keys()
	ks.sort_custom(func(a, b): return by[a] > by[b])
	for k in ks.slice(0, 25):
		print("RI   %s : %d" % [k, by[k]])
	get_tree().quit()
