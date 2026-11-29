extends Node
## Yen ağzı ↔ el: oyundaki duruşta kıyafet ağını kemiklerle konumlar (CPU deri), sol kolun yen ağzı halkasının merkezini
## bulur; ağız merkezinin kol ekseninden kayması ve elin ağız merkezinden yanal kayması (cm), ağız yarıçapı. SETS=a,b  ya da PART=i
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


var dom := []   # her nokta için en ağır kemiğin adı
var PP := {}    # poz katmanı sonrası kemik pozları (indeks -> Transform3D)
var wts := []   # her nokta: {kemik adı: ağırlık}
func _skinned(mi: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	dom = []
	wts = []
	var skel: Skeleton3D = mi.get_node_or_null(mi.skeleton)
	if skel == null or mi.skin == null:
		return out
	var skin: Skin = mi.skin
	var mats := []
	var names := []
	for i in skin.get_bind_count():
		var bi := skin.get_bind_bone(i)
		if bi < 0:
			bi = skel.find_bone(skin.get_bind_name(i))
		mats.append(skel.global_transform * (PP[bi] if PP.has(bi) else skel.get_bone_global_pose(bi)) * skin.get_bind_pose(i))
		names.append(skel.get_bone_name(bi))
	for si in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bs = arr[Mesh.ARRAY_BONES]
		var ws = arr[Mesh.ARRAY_WEIGHTS]
		if bs == null or ws == null:
			continue
		var nw: int = ws.size() / vs.size()
		for v in vs.size():
			var p := Vector3.ZERO
			var tw := 0.0
			var bw := -1.0
			var bn := ""
			for k in nw:
				var w: float = ws[v * nw + k]
				if w <= 0.0:
					continue
				p += (mats[int(bs[v * nw + k])] as Transform3D) * vs[v] * w
				tw += w
				if w > bw:
					bw = w
					bn = String(names[int(bs[v * nw + k])])
			out.append(p / maxf(tw, 1e-6))
			dom.append(bn)
			var wd := {}
			for k in nw:
				var w2: float = ws[v * nw + k]
				if w2 > 0.0:
					var nm2 := String(names[int(bs[v * nw + k])])
					wd[nm2] = float(wd.get(nm2, 0.0)) + w2
			wts.append(wd)
	return out


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var vv = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
	await _w(2.0)
	pl.set_physics_process(false)
	var ids: Array
	if OS.get_environment("SETS") != "":
		ids = Array(OS.get_environment("SETS").split(","))
	else:
		ids = Gear.SETS.keys() + Gear.STRIKER.SETS.keys()
		var part = int(OS.get_environment("PART"))
		ids = ids.slice(part * 70, part * 70 + 70)
	var shot := OS.get_environment("SHOT") != ""
	var cam: Camera3D = null
	if shot:
		cam = Camera3D.new()
		main.add_child(cam)
		cam.fov = 30
		cam.current = true
	for sid in ids:
		if Gear.REMOVED_SETS.has(sid) or Gear.MERGED_SETS.has(sid):
			continue
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.2)
		var skel: Skeleton3D = pl.model.find_children("*", "Skeleton3D", true, false)[0]
		pl.model.overlay.probe_all = true
		await get_tree().process_frame
		await get_tree().process_frame
		PP = pl.model.overlay.probe_pose.duplicate()
		var gp := func(n: String) -> Vector3:
			var b := skel.find_bone(n)
			return (skel.global_transform * (PP[b] if PP.has(b) else skel.get_bone_global_pose(b))).origin if b >= 0 else Vector3.ZERO
		var E: Vector3 = gp.call("LeftLowerArm")
		var W: Vector3 = gp.call("LeftHand")
		var M: Vector3 = gp.call("LeftMiddleProximal")
		var d := (W - E).normalized()
		var L := (W - E).length()
		if OS.get_environment("LIST") != "":
			for mi in pl.model.find_children("*", "MeshInstance3D", true, false):
				if mi.is_visible_in_tree() and mi.mesh != null:
					print("SC ağ ", String(mi.name), " <- ", String(mi.get_parent().name), " nokta=", mi.mesh.surface_get_array_len(0) if mi.mesh.get_surface_count() > 0 else 0, " deri=", mi.skin != null)
		var cloth: MeshInstance3D = null
		var best := 0
		for mi in pl.model.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree() or mi.skin == null or mi.mesh == null or String(mi.name) in ["Body", "Cloth", "VHair"]:
				continue
			var nv: int = mi.mesh.surface_get_array_len(0)
			if nv > best:
				best = nv
				cloth = mi
		if cloth == null:
			print("SC ", sid, " kıyafet ağı yok")
			continue
		if OS.get_environment("LIST") != "":
			var bn := {}
			for i in cloth.skin.get_bind_count():
				bn[cloth.skin.get_bind_name(i) if cloth.skin.get_bind_name(i) != &"" else str(cloth.skin.get_bind_bone(i))] = 1
			print("SC bağlar(standart dışı)=", bn.keys().filter(func(x): return not (String(x).begins_with("Left") or String(x).begins_with("Right") or String(x) in ["Root","Hips","Spine","Chest","UpperChest","Neck","Head"])), " toplam=", bn.size())
			var mt = cloth.material_override if cloth.material_override else cloth.mesh.surface_get_material(0)
			print("SC malzeme=", mt.shader.resource_path if mt is ShaderMaterial and mt.shader else str(mt))
			print("SC iskelet modifier=", (cloth.get_node(cloth.skeleton) as Skeleton3D).get_children().map(func(n): return n.get_class() + ":" + String(n.name)))
		var vs := _skinned(cloth)
		var cand := []
		var tmax := -1.0
		for vi in vs.size():
			var v: Vector3 = vs[vi]
			if String(dom[vi]) != "LeftLowerArm":
				continue
			var t := (v - E).dot(d)
			if t < 0.35 * L or t > L + 0.12:
				continue
			var perp: Vector3 = (v - E) - d * t
			if perp.length() > 0.17:
				continue
			cand.append([v, t, vi])
			tmax = maxf(tmax, t)
		if cand.is_empty():
			print("SC ", sid, " kolsuz")
			continue
		var ring := cand.filter(func(c): return float(c[1]) > tmax - 0.015)
		var C := Vector3.ZERO
		for c in ring:
			C += c[0]
		C /= ring.size()
		var rr := 0.0
		for c in ring:
			var q: Vector3 = (c[0] - C) - d * (c[0] - C).dot(d)
			rr += q.length()
		rr /= ring.size()
		var axo: Vector3 = (C - E) - d * (C - E).dot(d)
		var Hc := (W + M) * 0.5
		var ho: Vector3 = (Hc - C) - d * (Hc - C).dot(d)
		var wo: Vector3 = (W - C) - d * (W - C).dot(d)
		# dış ağız: kol ekseninden 4 cm'den uzak (geniş yen / çan) noktaların en uçtaki halkası
		var outer := cand.filter(func(c): return ((c[0] - E) - d * float(c[1])).length() > 0.04)
		var dtxt := "dış ağız yok"
		if outer.size() > 12:
			var to := -1.0
			for c in outer:
				to = maxf(to, float(c[1]))
			var ro := outer.filter(func(c): return float(c[1]) > to - 0.02)
			var Co := Vector3.ZERO
			for c in ro:
				Co += c[0]
			Co /= ro.size()
			var rro := 0.0
			for c in ro:
				rro += ((c[0] - Co) - d * (c[0] - Co).dot(d)).length()
			rro /= ro.size()
			var hoo: Vector3 = (Hc - Co) - d * (Hc - Co).dot(d)
			# gerçek bilek: gövde ağının (deri) ağız düzlemindeki kesiti ve elin ağ merkezi
			var body_mi: MeshInstance3D = null
			for mi2 in pl.model.find_children("*", "MeshInstance3D", true, false):
				if String(mi2.name) == "Body":
					body_mi = mi2
			var keep_dom := dom.duplicate()
			var keep_w := wts.duplicate()
			var bv := _skinned(body_mi)
			var Bc := Vector3.ZERO
			var bn_ := 0
			var Hm := Vector3.ZERO
			var hn := 0
			for i3 in bv.size():
				var dn := String(dom[i3])
				var q3: Vector3 = bv[i3]
				var t3 := (q3 - E).dot(d)
				if dn in ["LeftLowerArm", "LeftHand"] and absf(t3 - to) < 0.012 and ((q3 - E) - d * t3).length() < 0.09:
					Bc += q3
					bn_ += 1
				if dn.begins_with("Left") and (dn == "LeftHand" or dn.contains("Proximal") or dn.contains("Intermediate") or dn.contains("Metacarpal")):
					Hm += q3
					hn += 1
			dom = keep_dom
			wts = keep_w
			if bn_ > 0 and hn > 0:
				Bc /= bn_
				Hm /= hn
				var bo: Vector3 = (Bc - Co) - d * (Bc - Co).dot(d)
				var hmo: Vector3 = (Hm - Co) - d * (Hm - Co).dot(d)
				print("SC   GERÇEK %s bilek_ağ_kayma=%.1f el_ağ_kayma=%.1f ağız_r=%.1f oran=%.2f" % [sid, bo.length() * 100, hmo.length() * 100, rro * 100, bo.length() / maxf(rro, 0.001)])
			var agg := {}
			for c in ro:
				for nm3 in wts[int(c[2])]:
					agg[nm3] = float(agg.get(nm3, 0.0)) + float(wts[int(c[2])][nm3]) / ro.size()
			print("SC   ağız halkası ağırlıkları ", sid, " ", agg)
			var woo: Vector3 = (W - Co) - d * (W - Co).dot(d)
			if OS.get_environment("MARK") != "":
				for mk in [[Co, Color(1, 0, 0)], [W, Color(0, 1, 0)]]:
					var sp := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = 0.008
					sm.height = 0.016
					sp.mesh = sm
					var mm := StandardMaterial3D.new()
					mm.albedo_color = mk[1]
					mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mm.no_depth_test = true
					sp.material_override = mm
					main.add_child(sp)
					sp.global_position = mk[0]
					get_tree().create_timer(3.0).timeout.connect(sp.queue_free)
				for c in ro:
					var sp2 := MeshInstance3D.new()
					var sm2 := SphereMesh.new()
					sm2.radius = 0.003
					sm2.height = 0.006
					sp2.mesh = sm2
					var mm2 := StandardMaterial3D.new()
					mm2.albedo_color = Color(1, 1, 0)
					mm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mm2.no_depth_test = true
					sp2.material_override = mm2
					main.add_child(sp2)
					sp2.global_position = c[0]
					get_tree().create_timer(3.0).timeout.connect(sp2.queue_free)
			dtxt = "DIŞ uç=%.2fL r=%.1f bilek_kayma=%.1f el_kayma=%.1f oran=%.2f" % [to / L, rro * 100, woo.length() * 100, hoo.length() * 100, woo.length() / maxf(rro, 0.001)]
		print("SC %s %s | uç=%.2fL ağız_r=%.1f eksen_kayma=%.1f bilek_kayma=%.1f el_kayma=%.1f oran=%.2f" % [sid, dtxt, tmax / L, rr * 100, axo.length() * 100, wo.length() * 100, ho.length() * 100, ho.length() / maxf(rr, 0.001)])
		if shot:
			var f: Vector3 = pl.face_dir()
			var r: Vector3 = f.cross(Vector3.UP)
			var k := 0
			for off in ([-r * 1.0 + Vector3.UP * -0.35, f * 0.55 - r * 0.45 + Vector3.UP * -0.75] if OS.get_environment("CENSUS") != "" else [-r * 1.0 + Vector3.UP * -0.35, f * 1.0 - r * 0.3 + Vector3.UP * -0.35, f * 0.55 - r * 0.45 + Vector3.UP * -0.75, d * 0.9]):
				cam.global_position = W + off
				cam.look_at(E if off == d * 0.9 else W, Vector3.FORWARD if off == d * 0.9 else Vector3.UP)
				await _w(0.12)
				await RenderingServer.frame_post_draw
				var im: Image = get_viewport().get_texture().get_image()
				var w = im.get_width(); var h = im.get_height()
				im = im.get_region(Rect2i(w / 2 - h * 3 / 8, h / 8, h * 3 / 4, h * 3 / 4))
				im.resize(240, 240)
				im.save_png("D:/Naruto 3D Game/_tmp/sc/%s_%d.png" % [sid, k])
				k += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
