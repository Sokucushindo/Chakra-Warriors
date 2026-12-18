class_name VillageBake
extends RefCounted
const OccGuard = preload("res://scripts/world/occ_guard.gd")
## Köyleri önceden pişirme: köy ilk kurulduğunda sahne ağacı (.scn) + köyün dünyaya kaydettiği veriler (.dat) diske yazılır;
## sonraki açılışlarda saniyede yüklenir (Konoha ~15 sn -> ~1-2 sn, hızlı seyahat anında).
## Anahtar: dünya kodu + dünya verisinin içerik özeti (dev) ya da build.json "world" alanı (exe). Kod değişirse önbellek yenilenir.
## WorldDamage ev kayıtları da pişer (2026-12-08): çarpışma parçalarına "wd_h", MultiMesh'lere "wd_i" etiketi, temel veri .dat "wd".

const DIR := "user://bake"
const VL = preload("res://scripts/world/village_life.gd")
const RM = preload("res://scripts/world/road_map.gd")
static var _key := ""
static var _dev := false


static func key() -> String:
	if _key != "":
		return _key
	var bj = JSON.parse_string(FileAccess.get_file_as_string("res://data/build.json"))
	if bj is Dictionary and String(bj.get("world", "")) != "":
		_key = String(bj["world"])
		return _key
	_dev = true
	var files: Array = []
	var dirs: Array = ["res://scripts/world", "res://data/world"]
	for sd in DirAccess.get_directories_at("res://scripts/world"):   # 2026-12-04: köylerin elle 3B klasörleri (konoha_b, suna_b, ...)
		dirs.append("res://scripts/world".path_join(sd))
	for d in dirs:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") or f.ends_with(".json") or f.ends_with(".bin") or f.ends_with(".png"):
				files.append(d.path_join(f))
	for f in ["res://scripts/actors/character_model.gd", "res://scripts/actors/outfit_parts.gd"]:
		files.append(f)
	files.sort()
	var acc = ""
	for f in files:
		acc += f + FileAccess.get_md5(f)
	acc += OS.get_environment("LODCFG")   # mesafe ölçüm koşuları kendi önbelleğini kurar
	_key = acc.md5_text().substr(0, 12)
	return _key


## Geliştirme koşuları (kaynaktan, build.json'da dünya anahtarı yok) kendi klasörüne pişirir: eskiden test koşuları oyunla aynı
## klasörü paylaşıyor, her kayıtta oyunun Konoha önbelleğini siliyordu (oyun bir sonraki açılışta köyü baştan kuruyordu).
static var _dev_dir := ""
static func _dir() -> String:
	key()
	if not _dev:
		return DIR
	if _dev_dir == "":
		_dev_dir = ProjectSettings.globalize_path("res://").path_join("../_tmp/bake_dev").simplify_path()
	return _dev_dir


static func _path(vid: String, ext: String) -> String:
	return _dir().path_join("%s_%s.%s" % [_vk(vid), key(), ext])


## Gizli köy ilan edilmiş küçük köy (surlu) ayrı önbellekte tutulur: eski (sursuz) önbellek yüklenmesin
static func _vk(vid: String) -> String:
	return vid + "_city" if LazyFx.g("VillageRise").is_city(vid) else vid


## BAKE_ANY=1 (yalnız geliştirme; ölçüm / sözdizimi koşuları): tam anahtar yoksa o köyün en yeni önbelleği kullanılır. Köy
## kurulumuna dokunmayan bir betik değişikliği (character_model, village_life...) anahtarı değiştirip her koşuda Konoha'yı
## 35-47 sn baştan kurduruyordu. Köy binalarını / yerleşimini değiştirdiğin koşuda KULLANMA (eski köy görünür).
static func _any_path(vid: String, ext: String) -> String:
	var exact = _path(vid, ext)
	if FileAccess.file_exists(exact) or not _dev or OS.get_environment("BAKE_ANY") == "":
		return exact
	var best = ""
	var bt = 0
	for f in DirAccess.get_files_at(_dir()):
		if f.begins_with(_vk(vid) + "_") and (_vk(vid) != vid or not f.begins_with(vid + "_city_")) and f.ends_with(".scn") and FileAccess.file_exists(_dir().path_join(f.get_basename() + ".dat")):
			var mt = FileAccess.get_modified_time(_dir().path_join(f))
			if mt > bt:
				bt = mt
				best = f.get_basename()
	return exact if best == "" else _dir().path_join(best + "." + ext)


static func snapshot(vid: String) -> Dictionary:
	return {"inter": Interact.items.size(), "pre_inter": Interact.items.duplicate(), "lights": Lights.points.size(), "leaf": Builder.leaf_spots.size(), "spawn": Spawner.pending.size(), "lanes": RM.lanes.size(), "water": Game.water_list.size()}


## Kurulmuş köyü kaydet (root: köyün kök düğümü, snap: kurulumdan önceki snapshot)
static func save(root: Node3D, vid: String, snap: Dictionary) -> void:
	if OS.get_environment("NO_BAKE") != "" or not is_instance_valid(root):
		return
	# ekransız (headless) çalışmada çizim sunucusu sahte: MultiMesh tamponları SIFIR okunur -> pişmiş köyde bütün evler
	# görünmez olur (testler oyunla aynı user:// klasörünü paylaşıyor; bozuk önbelleği oyun yüklüyordu)
	if DisplayServer.get_name() == "headless" or not _mm_ok(root):
		push_warning("VillageBake: %s pişirilmedi (headless ya da boş MultiMesh)" % vid)
		return
	var t0 = Time.get_ticks_msec()
	var wd_base: Array = _tag_houses(root)   # yıkılabilir evler (bölmeden önce: şekiller taşınsa da etiket kalır)
	# çok şekilli gövdeler KAYITTAN ÖNCE bölünür: Konoha'nın peyzaj gövdesi (~16 bin şekil) bölünmeden kaydediliyor,
	# her açılışta yüklemede bölünüyordu (Konoha yüklemesi 7 sn -> 40 sn + binlerce "owner" uyarısı)
	split_bodies(root)
	DirAccess.make_dir_recursive_absolute(_dir())
	for f in DirAccess.get_files_at(_dir()):   # aynı köyün eski sürümleri
		if f.begins_with(vid + "_") and not f.contains(key()):
			DirAccess.remove_absolute(_dir().path_join(f))
	var lk = vid.to_lower()
	var data = {
		# kimlikle: kurulum boyunca başka sistemler listeden silince dilim kayıyor, köyün ilk eklenen noktaları
		# (Kage kapısı) önbelleğe girmiyordu -> sonraki açılışlarda Kage binasına girilemiyordu
		"inter": Interact.items.filter(func(it): return not (snap["pre_inter"] as Array).has(it)) if snap.has("pre_inter") else Interact.items.slice(int(snap["inter"])),
		"lights": Array(Lights.points).slice(int(snap["lights"])),
		"leaf": Builder.leaf_spots.slice(int(snap["leaf"])),
		"spawn": Spawner.pending.slice(int(snap["spawn"])),
		"lanes": RM.lanes.slice(int(snap.get("lanes", 0))),   # ara sokak patikaları (çimen maskesi)
		"water": Game.water_list.slice(int(snap.get("water", 0))).map(func(e): return [e[1], e[2] * 2.0, e[3], e[4], e[5]]),   # su üstü yürüme yüzeyleri
		"sites": VL.sites.get(vid, []), "doors": VL.doors.get(vid, []),
		"roofs": Builder.roof_points.get(lk, []),
		"lots": CityInfill.lots_by.get(vid, []), "lots_done": CityInfill.done.has(vid),
		"wd": wd_base,
	}
	# betikli düğümler (Hokage taş kafaları: CharacterModel) durağan: betik çıkar, iskelet pozu ve meshler kalsın
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null:
			n.set_script(null)
		n.owner = root
	var ps = PackedScene.new()
	if ps.pack(root) != OK:
		push_warning("VillageBake: paketlenemedi " + vid)
		return
	if ResourceSaver.save(ps, _path(vid, "scn"), ResourceSaver.FLAG_COMPRESS) != OK:
		push_warning("VillageBake: kaydedilemedi " + vid)
		return
	var f = FileAccess.open(_path(vid, "dat"), FileAccess.WRITE)
	f.store_var(data)
	print("Pişirildi %s: %d ms" % [vid, Time.get_ticks_msec() - t0])


## Köyün WorldDamage ev kayıtlarını sahneye etiketle (kayıt nesne tutar, pişmez): ev numarası çarpışma parçasında
## ve MultiMesh örneğinde; temel veri (konum, yön, şablon, renk) .dat'a
static func _tag_houses(root: Node3D) -> Array:
	var out: Array = []
	var WD = root.get_node_or_null("/root/WorldDamage")
	if WD == null:
		return out
	WD._drain()
	var mmi_of := {}
	for mi in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mi.multimesh != null:
			mmi_of[mi.multimesh] = mi
	for k in WD.hgrid:
		for rec in WD.hgrid[k]:
			var shp: Array = rec.get("shapes", [])
			if shp.is_empty() or not is_instance_valid(shp[0]) or not root.is_ancestor_of(shp[0]):
				continue
			var r := out.size()
			out.append({"pos": rec["pos"], "basis": rec["basis"], "ti": rec["ti"], "scale": rec["scale"], "wall": rec["wall"], "roof": rec["roof"]})
			for sh in shp:
				if is_instance_valid(sh):
					sh.set_meta("wd_h", r)
			for e in rec["mm"]:
				var mi = mmi_of.get(e[0])
				if mi == null:
					continue
				var l: Array = mi.get_meta("wd_i", [])
				l.append([int(e[1]), r, String(e[2]), e[3]])   # konum da pişer: yüklemede ekran kartından geri okumak köy başına 30 sn sürüyordu
				mi.set_meta("wd_i", l)
	return out


static func _untag_houses(root: Node3D, base: Array) -> void:
	if base.is_empty():
		return
	var recs: Array = []
	for b in base:
		var rec: Dictionary = (b as Dictionary).duplicate()
		rec["mm"] = []
		rec["shapes"] = []
		rec["body"] = null
		rec["resolved"] = true   # örnekler etiketten bağlı (şablon eşleme gerekmez)
		recs.append(rec)
	for cs in root.find_children("*", "CollisionShape3D", true, false):
		if cs.has_meta("wd_h"):
			var i := int(cs.get_meta("wd_h"))
			if i >= 0 and i < recs.size():
				recs[i]["shapes"].append(cs)
				if recs[i]["body"] == null:
					recs[i]["body"] = cs.get_parent()
	for mi in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mi.has_meta("wd_i") and mi.multimesh != null:
			var mm: MultiMesh = mi.multimesh
			for e in mi.get_meta("wd_i"):
				var i := int(e[1])
				if i >= 0 and i < recs.size() and int(e[0]) < mm.instance_count:
					recs[i]["mm"].append([mm, int(e[0]), String(e[2]), e[3] if e.size() > 3 else mm.get_instance_transform(int(e[0]))])
	var WD = Engine.get_main_loop().root.get_node_or_null("WorldDamage")
	if WD != null:
		WD.register_houses(recs.filter(func(r): return r["body"] != null))


## Çok şekilli statik gövdeleri parçala: Jolt bir gövdedeki alt şekil kimlik bitlerini aşınca gövdeyi HİÇ kurmuyor
## (Konoha'nın pişmiş çarpışması: duvarların içinden geçiliyordu). Her gövde en fazla MAX_SHAPES şekil taşır.
const MAX_SHAPES := 200
static func split_bodies(root: Node, into: Node = null) -> int:
	if root == null or not is_instance_valid(root):
		return 0
	var _t0 = Time.get_ticks_msec()
	var made = 0
	var list: Array = [root] if root is StaticBody3D else root.find_children("*", "StaticBody3D", true, false)
	for sb in list:
		var par: Node = into if into != null else sb.get_parent()
		# üçgen-mesh şekilleri (ConcavePolygon) bileşikte çok bit yer: her biri kendi gövdesinde (158 bin üçgenlik Konoha zemini)
		var meshes = sb.get_children().filter(func(ch): return ch is CollisionShape3D and ch.shape is ConcavePolygonShape3D)
		if sb.get_children().filter(func(ch): return ch is CollisionShape3D or ch is CollisionPolygon3D).size() > 1:
			for s in meshes:
				var mb = StaticBody3D.new()
				mb.collision_layer = sb.collision_layer
				mb.collision_mask = sb.collision_mask
				mb.physics_material_override = sb.physics_material_override
				mb.transform = sb.transform
				for g in sb.get_groups():
					mb.add_to_group(g)
				sb.remove_child(s)
				mb.add_child(s)   # şekil gövde ağaca girmeden taşınır (ağaçtaki gövdeye her ekleme bileşiği baştan kurar)
				par.add_child(mb)
				mb.owner = sb.owner
				s.owner = sb.owner
				made += 1
		var shapes = sb.get_children().filter(func(ch): return ch is CollisionShape3D or ch is CollisionPolygon3D)
		if shapes.size() <= MAX_SHAPES:
			continue
		# SONDAN sök: ortadan/baştan remove_child her seferinde dizi kaydırır (77 bin şekilde 97 sn sürüyordu); sondan O(1)
		var nb: StaticBody3D = null
		var cnt = 0
		for idx in range(shapes.size() - 1, MAX_SHAPES - 1, -1):
			if nb == null:
				nb = StaticBody3D.new()
				nb.collision_layer = sb.collision_layer
				nb.collision_mask = sb.collision_mask
				nb.physics_material_override = sb.physics_material_override
				nb.transform = sb.transform
				for g in sb.get_groups():
					nb.add_to_group(g)
			var s = shapes[idx]
			sb.remove_child(s)
			nb.add_child(s)
			cnt += 1
			if cnt >= MAX_SHAPES or idx == MAX_SHAPES:
				par.add_child(nb)
				nb.owner = sb.owner
				for ch in nb.get_children():
					ch.owner = sb.owner
				made += 1
				nb = null
				cnt = 0
	return made


## Köydeki örnekli (MultiMesh) geometrinin tamponu dolu mu? İlk 40 MultiMesh'in çoğu sıfır sınır kutusuysa bozuk.
static func _mm_ok(root: Node) -> bool:
	var n = 0
	var bad = 0
	for m in root.find_children("*", "MultiMeshInstance3D", true, false):
		if m.multimesh == null or m.multimesh.instance_count == 0:
			continue
		n += 1
		if m.multimesh.get_aabb().size.length() < 0.001:
			bad += 1
		if n >= 40:
			break
	return n == 0 or bad * 2 < n


## Önbellekten yükle; yoksa false (normal kurulum yapılır)
static func try_load(parent: Node3D, vid: String) -> Node3D:
	var fp := _find(vid)
	if fp.is_empty():
		return null
	var sp: String = fp[0]
	var dp: String = fp[1]
	var t0 = Time.get_ticks_msec()
	var ps = ResourceLoader.load(sp, "", ResourceLoader.CACHE_MODE_IGNORE)
	var f = FileAccess.open(dp, FileAccess.READ)
	var data = f.get_var() if f else null
	if not ps is PackedScene or not data is Dictionary:
		return null
	var root: Node3D = ps.instantiate()
	if DisplayServer.get_name() != "headless" and not _mm_ok(root):   # bozuk önbellek (sıfır tamponlu evler): sil, normal kur
		push_warning("VillageBake: %s önbelleği bozuk, yeniden kurulacak" % vid)
		root.free()
		DirAccess.remove_absolute(sp)
		DirAccess.remove_absolute(dp)
		return null
	OccGuard.scan.call_deferred(root)   # gizleyici kutular: kamera içlerine düşmesin (etraf kayboluyordu)
	_untag_houses(root, data.get("wd", []))   # yıkılabilir evler (pişmiş köyde de bina yıkılır)
	split_bodies(root)   # çarpışma: tek gövdede binlerce şekil Jolt'ta kurulamıyordu ("Compound hierarchy is too deep") -> duvarlardan geçiliyordu
	parent.add_child(root)
	_register(root, vid, data)
	print("Önbellekten yüklendi %s: %d ms" % [vid, Time.get_ticks_msec() - t0])
	return root


## Önbellek dosyaları [scn, dat]; yoksa boş
static func _find(vid: String) -> Array:
	if OS.get_environment("NO_BAKE") != "":
		return []
	var sp = _any_path(vid, "scn")
	var dp = _any_path(vid, "dat")
	if (not FileAccess.file_exists(sp) or not FileAccess.file_exists(dp)) and not _dev:
		# oyuncunun kendi önbelleği yok (ilk açılış): pakete konmuş hazır köyü kullan (tools/ship_bake.py, ~20 sn kazandırır)
		var shp = "res://data/bake/%s_%s." % [vid, key()]
		if FileAccess.file_exists(shp + "scn") and FileAccess.file_exists(shp + "dat"):
			sp = shp + "scn"
			dp = shp + "dat"
	if not FileAccess.file_exists(sp) or not FileAccess.file_exists(dp):
		return []
	return [sp, dp]


## Oyun sürerken köy yükleme (VillageStream): okuma + düğüm kurma iş parçacığında, sahneye ekleme kare bütçesiyle parça parça.
## Tek karede yüklenince köye yaklaşan oyuncu 160-2250 ms donuyordu.
static func load_async(parent: Node3D, vid: String, rec: Dictionary) -> Node3D:
	var fp := _find(vid)
	if fp.is_empty():
		return null
	var t0 := Time.get_ticks_msec()
	var box := {}
	var task := WorkerThreadPool.add_task(_read_job.bind(fp[0], fp[1], box))
	while not WorkerThreadPool.is_task_completed(task):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	var root: Node3D = box.get("root")
	if root == null:
		return null
	var t1 := Time.get_ticks_msec()
	var parts: Array = box["parts"]   # [düğüm, ebeveyn]: ebeveyn hep önce
	if not is_instance_valid(parent):
		_drop(root, parts, 0)
		return null
	var bad := 0
	for mm in box["mm"]:
		if mm.get_aabb().size.length() < 0.001:
			bad += 1
	if bad > 0 and bad * 2 >= (box["mm"] as Array).size():
		push_warning("VillageBake: %s önbelleği bozuk, yeniden kurulacak" % vid)
		_drop(root, parts, 0)
		DirAccess.remove_absolute(fp[0])
		DirAccess.remove_absolute(fp[1])
		return null
	var ft := Time.get_ticks_usec()   # kendi kare payı: ortak bütçede köy 20-100 sn yarım kalıyordu; hızlı seyahat ekranında geniş
	var recs: Array = box["recs"]
	for mi in box["wd_mm"]:
		var mm: MultiMesh = mi.multimesh
		for e in mi.get_meta("wd_i"):
			var i := int(e[1])
			if i >= 0 and i < recs.size() and int(e[0]) < mm.instance_count:
				recs[i]["mm"].append([mm, int(e[0]), String(e[2]), e[3] if e.size() > 3 else mm.get_instance_transform(int(e[0]))])
		if Time.get_ticks_usec() - ft > (60000 if BuildSites.budget_ms > 50.0 else 3000):
			await Engine.get_main_loop().process_frame
			ft = Time.get_ticks_usec()
			if not is_instance_valid(parent):
				_drop(root, parts, 0)
				return null
	parent.add_child(root)
	var worst := 0
	var worst_n := ""
	for k in parts.size():
		if Time.get_ticks_usec() - ft > (60000 if BuildSites.budget_ms > 50.0 else 3000):
			await Engine.get_main_loop().process_frame
			ft = Time.get_ticks_usec()
			if not is_instance_valid(root):   # beklerken köy boşaltıldı: eklenmemiş parçalar sızmasın
				_drop(null, parts, k)
				return null
		var u := Time.get_ticks_usec()
		(parts[k][1] as Node).add_child(parts[k][0])
		u = Time.get_ticks_usec() - u
		if u > worst:
			worst = u
			worst_n = "%s/%s" % [parts[k][0].get_class(), parts[k][0].name]
	for e in box["vis"]:   # uzak / yakın görünüm eşleri: ikisi de sahnedeyken bağlanır
		if Time.get_ticks_usec() - ft > (60000 if BuildSites.budget_ms > 50.0 else 3000):
			await Engine.get_main_loop().process_frame
			ft = Time.get_ticks_usec()
			if not is_instance_valid(root):
				return null
		(e[0] as Node3D).visibility_parent = (e[0] as Node3D).get_path_to(e[1])
	for oi in box["occ"]:
		if is_instance_valid(oi):
			OccGuard.add(oi)
	var WD = Engine.get_main_loop().root.get_node_or_null("WorldDamage")
	if WD != null and not recs.is_empty():
		WD.register_houses(recs.filter(func(r): return r["body"] != null))
	var before := Interact.items.size()
	_register(root, vid, box["data"])
	rec["inter"] = Interact.items.slice(before)
	print("Önbellekten yüklendi %s: arka plan %d ms + ekleme %d ms, %d parça, en uzun %.1f ms (%s)" % [vid, t1 - t0, Time.get_ticks_msec() - t1, parts.size(), worst / 1000.0, worst_n])
	return root


## İş parçacığı: sahne ağacına dokunmaz. Çizim sunucusundan DEĞER OKUMAZ (her okuma ana iş parçacığını bir kare bekler).
static func _read_job(sp: String, dp: String, box: Dictionary) -> void:
	var ps = ResourceLoader.load(sp, "", ResourceLoader.CACHE_MODE_IGNORE)
	var f = FileAccess.open(dp, FileAccess.READ)
	var data = f.get_var() if f else null
	if not ps is PackedScene or not data is Dictionary:
		return
	var root: Node3D = ps.instantiate()
	split_bodies(root)
	var recs: Array = []
	for b in data.get("wd", []):
		var rec: Dictionary = (b as Dictionary).duplicate()
		rec["mm"] = []
		rec["shapes"] = []
		rec["body"] = null
		rec["resolved"] = true
		recs.append(rec)
	if not recs.is_empty():
		for cs in root.find_children("*", "CollisionShape3D", true, false):
			if cs.has_meta("wd_h"):
				var i := int(cs.get_meta("wd_h"))
				if i >= 0 and i < recs.size():
					recs[i]["shapes"].append(cs)
					if recs[i]["body"] == null:
						recs[i]["body"] = cs.get_parent()
	var wd_mm: Array = []
	var mm: Array = []
	for mi in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mi.multimesh == null:
			continue
		if not recs.is_empty() and mi.has_meta("wd_i"):
			wd_mm.append(mi)
		if mm.size() < 40 and mi.multimesh.instance_count > 0:
			mm.append(mi.multimesh)
	var parts: Array = []
	var occ: Array = root.find_children("*", "OccluderInstance3D", true, false)
	var vis: Array = []
	for n in root.find_children("*", "", true, false):
		n.owner = null   # parça parça eklenirken her düğüm için "owner" uyarısı basılıyordu (ekleme 15 kat uzuyordu)
		if not n is Node3D:
			continue
		if not (n as Node3D).visibility_parent.is_empty():
			var to = n.get_node_or_null(n.visibility_parent)
			if to != null:
				vis.append([n, to])
			n.visibility_parent = NodePath()
	_detach(root, parts)
	box["vis"] = vis
	box["data"] = data
	box["recs"] = recs
	box["wd_mm"] = wd_mm
	box["mm"] = mm
	box["occ"] = occ
	box["parts"] = parts
	box["root"] = root


## Büyük ağacı eklenebilir parçalara ayır (yalnız düz Node3D kapları açılır; gövde, iskelet, canlandırma bütün kalır)
static func _detach(n: Node, parts: Array) -> void:
	var chs := n.get_children()
	for i in range(chs.size() - 1, -1, -1):
		n.remove_child(chs[i])
	for c in chs:
		parts.append([c, n])
		if c.get_class() == "Node3D" and c.get_child_count() > 0 and not c.get_children().any(func(x): return x is Skeleton3D or x is AnimationPlayer) and c.find_children("*", "", true, false).size() > 24:
			_detach(c, parts)


static func _drop(root, parts: Array, from: int) -> void:
	for k in range(parts.size() - 1, from - 1, -1):
		if is_instance_valid(parts[k][0]):
			parts[k][0].free()
	if root != null and is_instance_valid(root):
		root.free()


## Köyün dünyaya kaydettiği veriler
static func _register(root: Node3D, vid: String, data: Dictionary) -> void:
	# aynı nokta ikinci kez eklenmez (Kusa meclis kapısı listede iki kez çıkıyordu: köy yeniden yüklenince kopya kalıyordu)
	var seen := {}
	for it0 in Interact.items:
		seen["%s|%s|%s" % [String(it0.get("kind", "")), String(it0.get("label", "")), str((it0["pos"] as Vector3).snapped(Vector3.ONE * 0.5))]] = true
	for it in data["inter"]:
		var key := "%s|%s|%s" % [String(it.get("kind", "")), String(it.get("label", "")), str((it["pos"] as Vector3).snapped(Vector3.ONE * 0.5))]
		if seen.has(key):
			continue
		seen[key] = true
		Interact.items.append(it)
	for p in data["lights"]:
		Lights.add(p)
	Builder.leaf_spots.append_array(data["leaf"])
	Spawner.pending.append_array(data["spawn"])
	if data.has("lanes") and not (data["lanes"] as Array).is_empty():
		RM.lanes.append_array(data["lanes"])
		RM.lanes_dirty = true
	for w in data.get("water", []):
		Game.add_water(root, w[0], w[1], w[2], w[3], w[4])   # köy kökü boşaltılınca kayıt düşer
	VL.sites[vid] = data["sites"]
	VL.doors[vid] = data["doors"]
	Builder.roof_points[vid.to_lower()] = data["roofs"]
	CityInfill.lots_by[vid] = data["lots"]
	if data["lots_done"]:
		CityInfill.done[vid] = true

