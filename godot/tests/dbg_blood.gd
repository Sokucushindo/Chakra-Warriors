extends Node
var VID := OS.get_environment("VIDT") if OS.get_environment("VIDT") != "" else "konoha"
## Kan alarmı + köy yok etme: köylüye vurunca alarm, ninjalar saldırır, siviller kaçar, konuşma kapanır; Kage + NEED ölüm -> köy düşer
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(nm: String) -> void:
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/bl_%s.png" % nm)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": VID, "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 1e8; pl.hp = 1e8
	Game.profile["ryo"] = 90000
	var c = LazyFx.g("VillageFall").center(VID)
	pl.respawn(Missions.open_ground(c, 30.0))
	await _w(12.0)
	if OS.get_environment("QUICK") != "":
		var kinds := {}
		var vr = VillageRuin._root_of(VID)
		for cs in vr.find_children("*", "CollisionShape3D", true, false):
			if cs.shape == null:
				continue
			var hh := 0.0
			var ww := 0.0
			if cs.shape is BoxShape3D:
				hh = cs.shape.size.y; ww = maxf(cs.shape.size.x, cs.shape.size.z)
			elif cs.shape is CylinderShape3D:
				hh = cs.shape.height; ww = cs.shape.radius * 2.0
			elif cs.shape is ConvexPolygonShape3D or cs.shape is ConcavePolygonShape3D:
				var pts = cs.shape.points if cs.shape is ConvexPolygonShape3D else cs.shape.get_faces()
				var lo := 1e9; var hi := -1e9; var xl := 1e9; var xh := -1e9
				for q in pts:
					lo = minf(lo, q.y); hi = maxf(hi, q.y); xl = minf(xl, q.x); xh = maxf(xh, q.x)
				hh = hi - lo; ww = xh - xl
			hh *= cs.global_transform.basis.get_scale().y
			if hh > 30.0:
				var kk = "%s w~%d h~%d up=%.1f dis=%s" % [cs.shape.get_class(), int(ww / 10.0) * 10, int(hh / 20.0) * 20, cs.global_transform.basis.y.normalized().y, cs.disabled]
				kinds[kk] = int(kinds.get(kk, 0)) + 1
		for k9 in kinds:
			print("BLQ şekil ", k9, " x", kinds[k9])
		LazyFx.g("VillageFall").destroy(VID)
		Hud.show_game_hud(false)
		await _w(float(OS.get_environment("WAITQ")) if OS.get_environment("WAITQ") != "" else 22.0)
		for zz in VillageRuin._z.values():
			print("BLQ durum busy=", zz.get("busy"), " cm_busy=", zz.get("cm_busy"), " grup=", zz.get("groups", []).size(), " gizli=", zz.get("groups", []).filter(func(g): return g["hidden"]).size(), " korunan=", zz.get("groups", []).filter(func(g): return g["prot"]).size(), " en geniş=", zz.get("groups", []).map(func(g): return int(maxf(g["w"], g["d"]))).max())
		var zr0 = WorldAssault.ruin_r(WorldAssault.ruins()[0])
		var up := 0
		for mm in get_tree().current_scene.find_children("*", "MultiMeshInstance3D", true, false):
			if mm.is_visible_in_tree() and mm.multimesh and mm.multimesh.mesh and mm.multimesh.visible_instance_count != 0:
				var a0: AABB = mm.global_transform * mm.get_aabb()
				if a0.size.y > 6.0 and Vector2(a0.get_center().x - c.x, a0.get_center().z - c.z).length() < zr0 * 0.8 and mm.multimesh.mesh.get_aabb().size.y > 5.0:
					up += 1
		var rows0 := {}
		for mm in get_tree().current_scene.find_children("*", "MultiMeshInstance3D", true, false):
			if mm.is_visible_in_tree() and mm.multimesh and mm.multimesh.mesh and mm.multimesh.visible_instance_count != 0:
				var a1: AABB = mm.global_transform * mm.get_aabb()
				var ms: Vector3 = mm.multimesh.mesh.get_aabb().size
				if a1.size.y > 6.0 and ms.y > 5.0 and Vector2(a1.get_center().x - c.x, a1.get_center().z - c.z).length() < zr0 * 0.8:
					var k1 = "MM %s/%s vis=%d mesh=%s" % [mm.get_parent().get_parent().name, mm.get_parent().name, int(mm.visibility_range_end), str(ms.snapped(Vector3.ONE))]
					rows0[k1] = int(rows0.get(k1, 0)) + 1
		for mi in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree() and mi.mesh:
				var a2: AABB = mi.global_transform * mi.get_aabb()
				if a2.size.y > 8.0 and a2.size.y < 200.0 and Vector2(a2.get_center().x - c.x, a2.get_center().z - c.z).length() < zr0 * 0.8:
					var k2 = "MI %s/%s %s" % [mi.get_parent().get_parent().name, mi.get_parent().name, String(mi.name).rstrip("0123456789-_")]
					if not rows0.has(k2):
						rows0[k2] = 0
					rows0[k2] += 1
		var ks0 = rows0.keys()
		ks0.sort_custom(func(x, y): return rows0[x] > rows0[y])
		for k3 in ks0.slice(0, 14):
			print("BLQ ayakta ", k3, " x", rows0[k3])
		var fr0 = LazyFx.g("VillageFall")._flag.get(VID)
		var fp0: Vector3 = fr0.get_ref().global_position if fr0 != null and fr0.get_ref() != null else c
		print("BLQ ", VID, ": düştü=", LazyFx.g("VillageFall").down(VID), " bölge=", Game.region_name(pl.global_position), " yarıçap=", int(zr0), " ayakta kalan ev kümesi=", up, " sancak var=", fr0 != null, " sancak merkeze=", int(fp0.distance_to(c)), " köylü=", get_tree().get_nodes_in_group("talkers").filter(func(v): return v is Villager and LazyFx.g("VillageFall").vid_at(v.global_position, 1.05) == VID).size())
		var tall: Array = []
		for mi in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree() and mi.mesh:
				var a4: AABB = mi.global_transform * mi.get_aabb()
				if a4.size.y > 14.0 and a4.size.y < 400.0 and Vector2(a4.get_center().x - fp0.x, a4.get_center().z - fp0.z).length() < 350.0:
					tall.append([a4.size.y, mi, a4])
		tall.sort_custom(func(x, y): return x[0] > y[0])
		for e4 in tall.slice(0, 10):
			var m4: MeshInstance3D = e4[1]
			var a5: AABB = e4[2]
			var q4 = PhysicsRayQueryParameters3D.create(a5.get_center() + Vector3(0, a5.size.y, 0), a5.get_center() - Vector3(0, a5.size.y, 0))
			var h4 = get_viewport().get_world_3d().direct_space_state.intersect_ray(q4)
			var sh4 = "-"
			if not h4.is_empty():
				var so = h4["collider"].shape_owner_get_owner(h4["collider"].shape_find_owner(h4["shape"]))
				sh4 = "%s %s y=%d" % [so.shape.get_class(), str(h4["collider"].get_path()).right(50), int(h4["position"].y - c.y)]
			print("BLQ uzun ", str(m4.get_path()).right(60), " boy=", a5.size.snapped(Vector3.ONE), " vis=", int(m4.visibility_range_begin), "-", int(m4.visibility_range_end), " | ", sh4)
		var solid := 0
		for mi in get_tree().current_scene.find_children("K?_*", "MeshInstance3D", true, false):
			if mi.visible:
				continue
			var a6: AABB = mi.global_transform * mi.get_aabb()
			var q6 = PhysicsRayQueryParameters3D.create(a6.get_center() + Vector3(0, 300, 0), a6.get_center() - Vector3(0, 300, 0))
			var h6 = get_viewport().get_world_3d().direct_space_state.intersect_ray(q6)
			if not h6.is_empty() and h6["position"].y - Game.terrain_height(a6.get_center().x, a6.get_center().z) > 6.0:
				solid += 1
				if solid <= 4:
					var so6 = h6["collider"].shape_owner_get_owner(h6["collider"].shape_find_owner(h6["shape"]))
					print("BLQ katı: ", so6.shape.get_class(), " ", str(h6["collider"].get_path()).right(70), " yükseklik=", int(h6["position"].y - Game.terrain_height(a6.get_center().x, a6.get_center().z)), " karo boyu=", int(a6.size.y))
		print("BLQ görünmez ama katı kalan kule karosu=", solid)
		var koy = get_tree().current_scene.find_child("Koy_%s" % VID, true, false)
		var hid := 0
		var rows9 := {}
		for mi in (koy.find_children("*", "GeometryInstance3D", true, false) if koy else []):
			if String(mi.name).begins_with("K2_") and not mi.visible:
				hid += 1
			if not mi.is_visible_in_tree():
				continue
			var a7: AABB = mi.global_transform * mi.get_aabb()
			if a7.size.y > 25.0:
				var k7 = "%s %s/%s h~%d vis=%d" % [mi.get_class(), mi.get_parent().name, String(mi.name).substr(0, 3), int(a7.size.y / 30.0) * 30, int(mi.visibility_range_end)]
				rows9[k7] = int(rows9.get(k7, 0)) + 1
		print("BLQ gizlenen K2=", hid, " kök=", VillageRuin._root_of(VID).get_path() if VillageRuin._root_of(VID) else "yok")
		for mm9 in (koy.find_children("*", "MultiMeshInstance3D", true, false) if koy else []):
			var a9: AABB = mm9.global_transform * mm9.get_aabb()
			if a9.size.y > 25.0 and mm9.is_visible_in_tree():
				var m9: MultiMesh = mm9.multimesh
				var alive := 0
				var smp: Array = []
				for i9 in m9.instance_count:
					var sc9 = m9.get_instance_transform(i9).basis.get_scale()
					if sc9.x > 0.01:
						alive += 1
						if smp.size() < 4:
							smp.append([sc9.snapped(Vector3.ONE * 0.1), (mm9.global_transform * m9.get_instance_transform(i9).origin).snapped(Vector3.ONE)])
				print("BLQ küme ", mm9.name, " mesh=", m9.mesh.get_aabb().size.snapped(Vector3.ONE * 0.1), " adet=", m9.instance_count, " görünen=", m9.visible_instance_count, " sağ=", alive, " boy=", a9.size.snapped(Vector3.ONE), " vis=", mm9.visibility_range_begin, "-", mm9.visibility_range_end, " mat=", m9.mesh.surface_get_material(0).resource_name if m9.mesh.surface_get_material(0) else "-", " örnek=", smp)
		var rows7 := {}
		for g7 in get_tree().current_scene.find_children("*", "GeometryInstance3D", true, false):
			if not g7.is_visible_in_tree() or (koy and koy.is_ancestor_of(g7)):
				continue
			var a8: AABB = g7.global_transform * g7.get_aabb()
			if a8.size.y > 30.0 and a8.size.y < 400.0 and Vector2(a8.get_center().x - c.x, a8.get_center().z - c.z).length() < zr0:
				var k6 = "%s %s" % [g7.get_class(), str(g7.get_path()).substr(0, 90).rstrip("0123456789")]
				rows7[k6] = int(rows7.get(k6, 0)) + 1
		for k5 in rows7:
			print("BLQ dışarıda ", k5, " x", rows7[k5])
		for k8 in rows9:
			print("BLQ görünür ", k8, " x", rows9[k8])
		var qi := 0
		for off0 in [Vector3(0, zr0 * 0.35, zr0 * 0.6), Vector3(60, 30, 40)]:
			var cq = Camera3D.new()
			main.add_child(cq)
			cq.far = 6000.0
			var base0: Vector3 = c if qi == 0 else fp0
			cq.global_position = base0 + off0
			cq.look_at(base0 + Vector3(0, 6, 0))
			cq.make_current()
			await _w(1.5)
			_shot("q_%s_%d" % [VID, qi])
			var im9 = Image.load_from_file("D:/Naruto 3D Game/_tmp/bl_q_%s_%d.png" % [VID, qi])
			if im9:
				im9.resize(1024, 576)
				im9.save_png("D:/Naruto 3D Game/_tmp/bl_q_%s_%d.png" % [VID, qi])
			cq.queue_free()
			qi += 1
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit(); return
	# 1) gizli öldürme: köyün ıssız kenarında, kimse görmeden -> alarm çalmamalı
	var all: Array = []
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and not v.interior and not LazyFx.g("Friends").is_ninja(v):
			all.append(v)
	print("BL sivil sayısı=", all.size())
	if all.size() >= 2:
		var civ0: Villager = all[0]
		var far = c
		var best = 0.0
		for a8 in 16:
			var q = c + Vector3(cos(a8 * 0.39), 0, sin(a8 * 0.39)) * 300.0
			var m = 1e9
			for v in get_tree().get_nodes_in_group("talkers"):
				if v is Node3D and v != civ0:
					m = minf(m, v.global_position.distance_to(q))
			if m > best and LazyFx.g("VillageFall").vid_at(q, 1.0) == VID:
				best = m; far = q
		pl.respawn(Missions.open_ground(far, 6.0))
		await _w(1.0)
		civ0.global_position = pl.global_position + Vector3(2, 0, 0)
		await _w(0.2)
		if is_instance_valid(civ0):
			LazyFx.g("Crime").on_struck(civ0)
		await _w(0.1)
		for vc in LazyFx.g("Crime").inst().victims:
			if is_instance_valid(vc["node"]):
				vc["node"].take_hit({"dmg": 1e9, "attacker": pl})
		await _w(1.0)
		print("BL gizli: kurban=", LazyFx.g("Crime").inst().victims.map(func(vc): return [is_instance_valid(vc["node"]), vc["dead"]]), " bekleyen=", LazyFx.g("Crime").inst()._pend.size(), " gören=", Orgs._spotted_by(VID))
		for q8 in 10:
			await _w(0.5)
			if Orgs.blood_on():
				var nr: Array = []
				for v in get_tree().get_nodes_in_group("talkers"):
					if v is Node3D and v.global_position.distance_to(pl.global_position) < 50.0:
						nr.append([v.get_class(), v.name, v.get("role"), v.visible, snappedf(v.global_position.distance_to(pl.global_position), 0.1), v.get_meta_list()])
				print("BL alarm çaldı t=", q8 * 0.5 + 1.0, " yakındakiler=", nr, " gören=", Orgs._spotted_by(VID), " kurban=", LazyFx.g("Crime").inst().victims.map(func(vc): return [is_instance_valid(vc["node"]), vc["dead"]]))
				break
		print("BL gizli öldürme: en yakın kişi=", snappedf(best, 1.0), " m, alarm=", Orgs.blood_on(), " (false olmalı)")
		Orgs._blood = {}
		Orgs._end_raid()
	# 2) kalabalıkta saldırı
	pl.respawn(Missions.open_ground(c, 30.0))
	await _w(6.0)
	var civs: Array = []
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and not v.interior and not LazyFx.g("Friends").is_ninja(v):
			civs.append(v)
	civs.sort_custom(func(x, y): return x.global_position.distance_to(pl.global_position) < y.global_position.distance_to(pl.global_position))
	var watch: Array = civs.slice(1, 6)
	for w in watch:
		w.global_position = Missions.open_ground(pl.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(12.0, 20.0), 6.0)
	await _w(0.3)
	var d0 = watch.map(func(v): return snappedf(v.global_position.distance_to(pl.global_position), 0.1))
	Orgs.flags()["rogue"] = true
	await _w(3.0)
	var dr = watch.filter(func(v): return is_instance_valid(v)).map(func(v): return snappedf(v.global_position.distance_to(pl.global_position), 0.1))
	print("BL kaçakken sivil uzaklık önce=", d0, " 3 sn sonra=", dr)
	Orgs.flags()["rogue"] = false
	print("BL kalabalık: sivil=", civs.size())
	var vic = null
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and not v.interior and not LazyFx.g("Friends").is_ninja(v) and not v.is_queued_for_deletion() and not watch.has(v):
			vic = v
			break
	print("BL kurban bulundu=", vic != null)
	if vic != null:
		vic.global_position = pl.global_position + Vector3(2, 0, 0)
		await _w(0.2)
		if is_instance_valid(vic):
			LazyFx.g("Crime").on_struck(vic)
		await _w(5.0)
		print("BL kalabalıkta: alarm=", Orgs.blood_on(), " baskın=", not Orgs._raid.is_empty())
		var foes := 0
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and not f.dead and f.target == pl:
				foes += 1
		print("BL bana saldıran=", foes, " sivil uzaklık=", watch.filter(func(v): return is_instance_valid(v)).map(func(v): return snappedf(v.global_position.distance_to(pl.global_position), 0.1)))
	_shot("alarm")
	if OS.get_environment("ONLY") != "":
		var tgt: Array = []
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and not f.dead and f.global_position.distance_to(pl.global_position) < 60.0:
				tgt.append(f)
		for r8 in 40:
			for f in tgt:
				if is_instance_valid(f) and not f.dead:
					f.take_hit({"dmg": 400.0, "attacker": pl})
			await _w(0.12)
		await _w(2.2)
		var cams: Array = tgt.filter(func(f): return is_instance_valid(f))
		print("BL ölüler: ", cams.map(func(f): return [f.dead, f.model.current, f.model.death_lock]))
		for f in cams:
			f.model.play("idle", 0.1)   # gecikmeli bir hareket çağrısı taklidi: kilit tutmalı
		await _w(1.0)
		print("BL ölüler (bekleyiş çağrısından sonra): ", cams.filter(func(f): return is_instance_valid(f)).map(func(f): return f.model.current))
		if not cams.is_empty() and is_instance_valid(cams[0]):
			var cam = Camera3D.new()
			main.add_child(cam)
			cam.global_position = cams[0].global_position + Vector3(4, 2.5, 4)
			cam.look_at(cams[0].global_position + Vector3(0, 0.4, 0))
			cam.make_current()
			await _w(0.5)
			_shot("oluler")
			cam.queue_free()
			pl.cam.make_current()
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy:
				f.queue_free()
		await _w(0.3)
		Orgs._raid["nodes"] = []
		Orgs._raid_wave(VID, Orgs.RAID_WAVES[2])
		await _w(3.0)
		var cl: Array = []
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and f.has_meta("world_person"):
				var wp = WorldPeople.get_p(String(f.get_meta("world_person")))
				cl.append("%s (%s, Güç %d) hedef=%s" % [wp.get("name"), wp.get("clan"), int(wp.get("level", 0)), f.target == pl])
		print("BL klan dalgası: ", cl)
		for rr in 3:
			var cw: Array = []
			for f in get_tree().get_nodes_in_group("fighters"):
				if f is Enemy and not f.dead and f.has_meta("village_guard"):
					cw.append(f)
			for r9 in 80:
				for f in cw:
					if is_instance_valid(f) and not f.dead:
						f.take_hit({"dmg": 300.0, "attacker": pl, "kind": "heavy" if r9 % 3 == 0 else "light", "dir": Vector3(0, 0, 1)})
				await _w(0.15)
			var sv: Array = []
			for f in cw:
				if is_instance_valid(f) and not f.dead:
					sv.append([f.display_name, snappedf(f.hp, 1.0), f.max_hp, f.state, f.model.current, f.get_meta_list()])
			print("BL klan dalgası ", rr, " öldürme: gelen=", cw.size(), " sağ kalan=", sv)
			Orgs._raid["nodes"] = []
			Orgs._raid_clans(VID, 5)
			await _w(2.0)
		_shot("klan")
		if not watch.is_empty() and is_instance_valid(watch[0]):
			watch[0].talk()
			await _w(0.3)
			print("BL konuşma açıldı mı=", Hud.dialog_layer.get_child_count() > 0)
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit(); return
	# köy yok etme
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Enemy:
			f.queue_free()
	var fs0 = LazyFx.g("Friends").all()
	fs0["ftest"] = {"name": "Deneme Anne", "role": "family", "ninja": false, "look": {}, "bond": 80, "village": VID, "party": false, "last_talk": 0.0, "family": [], "status": "", "log": [], "news": "", "rank": 0}
	print("BL klan nüfusu=", WorldPeople.clans_left(VID), " Uchiha=", WorldPeople.clan_alive("uchiha", VID))
	var kn0 = Kage.kage_name(VID)
	Kage.kage_killed(VID, true)
	await _w(0.5)
	print("BL Kage öldü: düştü=", LazyFx.g("VillageFall").down(VID), " kuşatma=", LazyFx.g("VillageFall").siege(VID), " yeni Kage seçildi mi=", Kage.kage_name(VID) != kn0)
	Orgs.blood_alarm(VID)
	var rounds := 0
	while not LazyFx.g("VillageFall").down(VID) and rounds < 12:
		rounds += 1
		Orgs._raid["t"] = 0.0
		await _w(1.5)
		var got := 0
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and not f.dead and f.has_meta("world_person") and f.has_meta("village_guard"):
				got += 1
				f.take_hit({"dmg": 1e9, "attacker": pl})
				if not f.dead:
					WorldPeople.on_enemy_died(f, {"attacker": pl})
					f.queue_free()
		await _w(0.6)
		Orgs._raid["nodes"] = (Orgs._raid.get("nodes", []) as Array).filter(func(n): return is_instance_valid(n) and not n.dead and not n.is_queued_for_deletion()) if not Orgs._raid.is_empty() else []
		print("BL kuşatma dalgası ", rounds, ": gelen=", got, " kalan=", WorldPeople.clans_left(VID), " düştü=", LazyFx.g("VillageFall").down(VID))
	print("BL yok olan klanlar=", WorldPeople.data().get("extinct", {}).keys().size(), " Kage adı değişti mi=", Kage.kage_name(VID) != kn0)
	await _w(1.0)
	print("BL düştü=", LazyFx.g("VillageFall").down(VID), " bölge=", Game.region_name(pl.global_position), " yıkıntı=", WorldAssault.ruins().size())
	Orgs._blood = {}
	Orgs._end_raid()
	Hud.show_game_hud(false)
	Orgs.flags()["rogue"] = true   # kaçakken yıkık köyde: alarm / muhafız / devriye çıkmamalı
	pl.fight_until = Game.now() + 30.0
	await _w(25.0)
	var gd := 0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Enemy and not f.dead and (f.has_meta("village_guard") or f.target == pl):
			gd += 1
	var stay := 0
	var went := {}
	for wp in WorldPeople.all().values():
		if WorldPeople.alive(wp) and not WorldPeople.is_rogue(wp):
			if String(wp["village"]) == VID:
				stay += 1
			elif String(wp.get("from_fall", "")) == VID:
				went[String(wp["village"])] = int(went.get(String(wp["village"]), 0)) + 1
	print("BL yerleşme: köyde kalan dünya ninjası=", stay, " gidenler=", went, " aile=", LazyFx.g("Friends").all()["ftest"]["village"], " sığınak=", LazyFx.g("VillageFall").refuge_of(VID))
	print("BL yıkık köyde kaçakken 25 sn: baskın=", not Orgs._raid.is_empty(), " muhafız/saldıran=", gd, " alarm=", Orgs.blood_on())
	Orgs.flags()["rogue"] = false
	var left := 0
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and LazyFx.g("VillageFall").vid_at(v.global_position, 1.05) == VID:
			left += 1
	print("BL köyde kalan köylü=", left, " direk=", LazyFx.g("VillageFall")._flag.has(VID))
	# ayakta kalan büyük parçalar (tüm sahne)
	var zr = WorldAssault.ruin_r(WorldAssault.ruins()[0]) if not WorldAssault.ruins().is_empty() else 0.0
	print("BL yıkım yarıçapı=", snappedf(zr, 1.0))
	var seen := {}
	for mi in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var cc = ab.get_center()
		if ab.size.y < 6.0 or minf(ab.size.x, ab.size.z) < 5.0 or Vector2(cc.x - c.x, cc.z - c.z).length() > zr:
			continue
		if mi.get_parent().name == "Konoha" and ab.size.y <= 90.0 and maxf(ab.size.x, ab.size.z) <= 160.0:
			print("BL kalan ", mi.name, " boy=", ab.size.snapped(Vector3.ONE), " uzak=", int(Vector2(cc.x - c.x, cc.z - c.z).length()), " y=", int(cc.y - c.y))
		var key = "%s/%s" % [mi.get_parent().get_parent().name if mi.get_parent().get_parent() else "", mi.get_parent().name]
		if not seen.has(key):
			seen[key] = [0, ab.size.snapped(Vector3.ONE), int(Vector2(cc.x - c.x, cc.z - c.z).length()), mi.get_parent() == Game.world.find_child("Konoha", true, false)]
		seen[key][0] += 1
	for k2 in seen:
		print("BL ayakta ", k2, " ", seen[k2])
	var fr = LazyFx.g("VillageFall")._flag.get(VID)
	if fr != null and fr.get_ref() != null:
		var fp: Vector3 = fr.get_ref().global_position
		print("BL sancak: merkeze uzaklık=", snappedf(fp.distance_to(c), 1.0), " m, F ile bulunuyor mu=", get_tree().get_nodes_in_group("catchables").has(fr.get_ref()))
		for q2 in 2:
			var cam2 = Camera3D.new()
			main.add_child(cam2)
			cam2.far = 3000.0
			cam2.global_position = fp + [Vector3(7, 3.5, 7), Vector3(160, 60, 120)][q2]
			cam2.look_at(fp + Vector3(0, [1.0, 12.0][q2], 0))
			cam2.make_current()
			await _w(1.2)
			_shot("sancak%d" % q2)
			cam2.queue_free()
	var k := 0
	for off in [Vector3(0, 60, 90), Vector3(120, 45, 0), Vector3(-40, 12, 30)]:
		var cam = Camera3D.new()
		main.add_child(cam)
		cam.far = 3000.0
		cam.global_position = c + off
		cam.look_at(c + Vector3(0, 5, 0))
		cam.make_current()
		await _w(1.5)
		_shot("ruin%d" % k)
		cam.queue_free()
		k += 1
	LazyFx.g("VillageFall").rebuild(VID)
	await _w(1.0)
	print("BL yeniden: düştü=", LazyFx.g("VillageFall").down(VID), " kuruldu=", LazyFx.g("VillageFall").rebuilt(VID), " aileler=", LazyFx.g("VillageFall").rec(VID).get("clans"), " para=", Game.profile["ryo"], " bölge=", Game.region_name(pl.global_position))
	Game.delete_slot(96)
	Game.profile = {}
	get_tree().quit()
