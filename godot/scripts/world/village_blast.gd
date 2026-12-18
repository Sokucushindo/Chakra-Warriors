extends RefCounted
## Köyün örnekli ev olmayan binaları da (Kage kulesi, akademi, hastane, dükkân, sur...) dev darbeyle yıkılır.
## Bina = üst üste / yan yana çarpışma şekilleri kümesi, darbe yerinden fizik sorgusuyla bulunur; görüntüsü birleşik köy
## karolarından MeshCut ile çıkarılır. strip() örnekli evlerin uzak kabuğunu ve üstündeki süsleri de aynı yolla kaldırır.

const MC = preload("res://scripts/world/mesh_cut.gd")
const CELL := 64.0
static var _idx := {}      # köy kökü kimliği -> {ref, mesh: {hücre: [[düğüm, kutu]]}, mm: {hücre: [...]}, occ, n}
static var _q: Array = []  # sırada çökecek binalar [küme, darbe yeri]
static var _down: Array = []
static var _cs_used := {}  # çarpışma şekli kimliği -> true (yıkık / sırada)
static var _seq := 0


static func _index(root: Node) -> Dictionary:
	var k := root.get_instance_id()
	if _idx.has(k):
		return _idx[k]
	for o in _idx.keys():
		if _idx[o]["ref"].get_ref() == null:
			_idx.erase(o)
	var e := {"ref": weakref(root), "mesh": {}, "mm": {}, "occ": [], "n": 0}
	for n in root.find_children("*", "VisualInstance3D", true, false):
		_index_one(n, e)
	_idx[k] = e
	return e


static func _index_one(n: Node, e: Dictionary) -> void:
	if n is OccluderInstance3D:
		e["occ"].append(weakref(n))
		return
	if not n is GeometryInstance3D or n is GPUParticles3D or n is CPUParticles3D:
		return
	var d := "mm" if n is MultiMeshInstance3D else "mesh"
	if d == "mm" and (n.multimesh == null or n.multimesh.mesh == null):
		return
	if n is MeshInstance3D and (n.skin != null or n.mesh == null):
		return   # insan / hayvan modeli
	var ab: AABB = n.global_transform * n.get_aabb()
	if ab.size.x > 3000.0 or ab.size.z > 3000.0:
		return
	var it := [weakref(n), ab]
	for gx in range(floori(ab.position.x / CELL), floori(ab.end.x / CELL) + 1):
		for gz in range(floori(ab.position.z / CELL), floori(ab.end.z / CELL) + 1):
			var gk := Vector2i(gx, gz)
			if not e[d].has(gk):
				e[d][gk] = []
			e[d][gk].append(it)


## Dizin ilk patlamada tek karede ~150 ms sürüyordu: kaçak oyuncu köye girince karelere yayılarak önceden hazırlanır
static var _warm := {}   # {ref, e, st}
static func warm(root: Node) -> void:
	if root == null or _idx.has(root.get_instance_id()):
		_warm = {}
		return
	if _warm.is_empty() or _warm["ref"].get_ref() != root:
		_warm = {"ref": weakref(root), "st": [root], "e": {"ref": weakref(root), "mesh": {}, "mm": {}, "occ": [], "n": 0}}
	var t0 := Time.get_ticks_usec()
	var st: Array = _warm["st"]
	while not st.is_empty():
		var n = st.pop_back()
		if is_instance_valid(n) and n.is_inside_tree():
			if n is VisualInstance3D:
				_index_one(n, _warm["e"])
			if not n is CollisionObject3D:
				st.append_array(n.get_children())
		if Time.get_ticks_usec() - t0 > 1500:
			return
	_idx[root.get_instance_id()] = _warm["e"]
	_warm = {}


static func _near(tbl: Dictionary, f: Array) -> Array:
	var r := float(f[7]) + 3.0
	var out: Array = []
	var seen := {}
	for gx in range(floori((float(f[0]) - r) / CELL), floori((float(f[0]) + r) / CELL) + 1):
		for gz in range(floori((float(f[1]) - r) / CELL), floori((float(f[1]) + r) / CELL) + 1):
			for it in tbl.get(Vector2i(gx, gz), []):
				var ab: AABB = it[1]
				if ab.position.x > float(f[0]) + r or ab.end.x < float(f[0]) - r or ab.position.z > float(f[1]) + r or ab.end.z < float(f[1]) - r:
					continue
				var id: int = it[0].get_instance_id()
				if not seen.has(id):
					seen[id] = true
					out.append(it)
	return out


## Taban izlerinin içindeki her görüntüyü kaldır: karo üçgenleri, ayrı süs düğümleri, örnekli süsler. Geri alma kaydı döner.
static func strip(root: Node, feet: Array, skip_mm: Dictionary) -> Dictionary:
	_seq += 1
	var u := {"id": _seq, "root": weakref(root), "cut": [], "hid": [], "inst": []}
	var ix := _index(root)
	for f in feet:
		for it in _near(ix["mesh"], f):
			var n = it[0].get_ref()
			if n == null or not is_instance_valid(n):
				continue
			var ab: AABB = it[1]
			var c := ab.get_center()
			var foot2 := float(f[7]) * 2.0 + 2.0
			if n is MeshInstance3D and n.mesh is ArrayMesh and maxf(ab.size.x, ab.size.z) > 6.0:
				if ab.end.y > float(f[9]) + 0.6:
					MC.cut(n, _seq, f)
					u["cut"].append(it[0])
			elif n.visible and c.y > float(f[9]) + 0.6 and maxf(ab.size.x, ab.size.z) < foot2 and MC.in_foot(f, c.x, c.z, float(f[10])):
				n.visible = false
				u["hid"].append(it[0])
		for it in _near(ix["mm"], f):
			var mn = it[0].get_ref()
			if mn == null or not is_instance_valid(mn) or mn.multimesh == null or skip_mm.has(mn.multimesh):
				continue
			var mm: MultiMesh = mn.multimesh
			if mm.transform_format != MultiMesh.TRANSFORM_3D or mm.mesh == null:
				continue
			var xs: Array = _xforms(mm)
			var gt: Transform3D = mn.global_transform
			for i in mini(xs.size(), mm.instance_count):
				var xf: Transform3D = xs[i]
				var o: Vector3 = gt * xf.origin
				if o.y > float(f[9]) - 1.0 and o.y < float(f[9]) + float(f[8]) + 12.0 and MC.in_foot(f, o.x, o.z, 0.6):
					u["inst"].append([mm, i, xf])
					mm.set_instance_transform(i, Transform3D(xf.basis.scaled(Vector3.ONE * 0.001), xf.origin))
	if not feet.is_empty():
		if int(ix["n"]) == 0:   # yıkık binaların gizleyici kutuları arkasındaki her şeyi yok eder
			for wr in ix["occ"]:
				if wr.get_ref() != null:
					wr.get_ref().set_meta("occ_off", true)
					wr.get_ref().visible = false
		ix["n"] = int(ix["n"]) + 1
	return u


## Örnek dönüşümleri bir kez okunur (ekran kartından geri okuma pahalı)
static func _xforms(mm: MultiMesh) -> Array:
	if mm.has_meta("vb_xf"):
		return mm.get_meta("vb_xf")
	var out: Array = []
	var buf := mm.buffer
	var st := 12 + (4 if mm.use_colors else 0) + (4 if mm.use_custom_data else 0)
	for i in mm.instance_count:
		var o := i * st
		out.append(Transform3D(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]),
			Vector3(buf[o + 2], buf[o + 6], buf[o + 10]), Vector3(buf[o + 3], buf[o + 7], buf[o + 11])))
	mm.set_meta("vb_xf", out)
	return out


static func unstrip(u: Dictionary) -> void:
	for wr in u["cut"]:
		var n = wr.get_ref()
		if n != null and is_instance_valid(n):
			MC.uncut(n, u["id"])
	for wr in u["hid"]:
		if wr.get_ref() != null:
			wr.get_ref().visible = true
	for e in u["inst"]:
		if is_instance_valid(e[0]) and int(e[1]) < e[0].instance_count:
			e[0].set_instance_transform(e[1], e[2])
	var root = u["root"].get_ref()
	if root == null or not _idx.has(root.get_instance_id()):
		return
	var ix: Dictionary = _idx[root.get_instance_id()]
	ix["n"] = maxi(0, int(ix["n"]) - 1)
	if int(ix["n"]) == 0:
		for wr in ix["occ"]:
			if wr.get_ref() != null:
				wr.get_ref().remove_meta("occ_off")
				wr.get_ref().visible = true


## Köyün en üst düğümü (Konoha, Koy_<ad>, Story_<ad>_...)
static func root_of(n: Node) -> Node:
	while n != null and n.get_parent() != null:
		var nm := String(n.name)
		if nm == "Konoha" or nm.begins_with("Koy_") or nm.begins_with("Story_"):
			return n
		n = n.get_parent()
	return null


static func _foot(cs: CollisionShape3D) -> Array:
	var sh = cs.shape
	var gt: Transform3D = cs.global_transform
	var sc := gt.basis.get_scale()
	var o := gt.origin
	if sh is BoxShape3D and gt.basis.y.normalized().y > 0.9:
		var yaw := gt.basis.get_euler().y
		var hx: float = sh.size.x * sc.x * 0.5
		var hz: float = sh.size.z * sc.z * 0.5
		return [o.x, o.z, cos(yaw), sin(yaw), hx, hz, false, sqrt(hx * hx + hz * hz), sh.size.y * sc.y, o.y - sh.size.y * sc.y * 0.5, 1.0]
	if sh is CylinderShape3D:
		var r: float = sh.radius * maxf(sc.x, sc.z)
		return [o.x, o.z, 1.0, 0.0, r, r, true, r, sh.height * sc.y, o.y - sh.height * sc.y * 0.5, 1.0]
	if not (sh is BoxShape3D or sh is ConvexPolygonShape3D or sh is ConcavePolygonShape3D):
		return []
	var ab: AABB = LazyFx.g("VillageRuin")._cs_box(cs)
	var c := ab.get_center()
	return [c.x, c.z, 1.0, 0.0, ab.size.x * 0.5, ab.size.z * 0.5, false, Vector2(ab.size.x, ab.size.z).length() * 0.5, ab.size.y, ab.position.y, 0.6]


static func _long_foot(cs: CollisionShape3D, f: Array) -> Array:
	var o: Array = f.duplicate()
	if cs.shape is ConvexPolygonShape3D:
		var pts: Array = []
		for q in (cs.shape as ConvexPolygonShape3D).points:
			var w: Vector3 = cs.global_transform * q
			pts.append(Vector2(w.x, w.z))
		var ax := Vector2.RIGHT
		for a in pts:
			for b in pts:
				if (b - a).length() > ax.length():
					ax = b - a
		ax = ax.normalized()
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for a in pts:
			var v := Vector2(a.dot(ax), a.dot(ax.orthogonal()))
			lo = lo.min(v)
			hi = hi.max(v)
		var c: Vector2 = ax * (lo.x + hi.x) * 0.5 + ax.orthogonal() * (lo.y + hi.y) * 0.5
		var he := (hi - lo) * 0.5
		o = [c.x, c.y, ax.x, -ax.y, he.x, he.y, false, he.length(), f[8], f[9], 1.2]
	o[8] = float(o[8]) + 6.0   # tabliyenin altındaki kiriş de iner
	o[9] = float(o[9]) - 5.5
	o.append(0.5)   # üst pay
	return o


## Darbe çevresindeki binaları çökme sırasına koy
static func hit(pos: Vector3, reach: float, host: Node) -> void:
	if LazyFx.g("VillageFall").vid_at(pos, 1.1) == "":
		return
	var sp: PhysicsDirectSpaceState3D = Game.player.get_world_3d().direct_space_state
	var pq := PhysicsShapeQueryParameters3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = reach + 25.0
	cy.height = maxf(80.0, reach * 2.0)
	pq.shape = cy
	pq.transform = Transform3D(Basis.IDENTITY, pos)
	pq.collision_mask = 1
	var ents: Array = []
	for h in sp.intersect_shape(pq, 4096):
		var b = h["collider"]
		if not b is StaticBody3D or b == host._body:
			continue
		var cs = b.shape_owner_get_owner(b.shape_find_owner(int(h["shape"])))
		if not cs is CollisionShape3D or cs.disabled or cs.has_meta("wd_h") or cs.has_meta("wd_reg") or _cs_used.has(cs.get_instance_id()):
			continue
		if String(b.name).begins_with("Gate_") or String(b.get_parent().name).begins_with("Gate_"):
			continue
		var f := _foot(cs)
		if f.is_empty() or float(f[8]) > 155.0 or float(f[7]) > 75.0 or (cs.shape is ConcavePolygonShape3D and float(f[8]) > 35.0):   # yar / Hokage yüzleri kalır
			continue
		ents.append([f, cs])
	ents.sort_custom(func(a, b): return float(a[0][7]) > float(b[0][7]))
	var gs: Array = []
	for e in ents:
		var f: Array = e[0]
		var home = null
		for g in gs:
			if MC.in_foot(g["feet"][0], float(f[0]), float(f[1]), 0.8):
				home = g
				break
		if home != null:
			home["feet"].append(f)
			home["shapes"].append(e[1])
			home["top"] = maxf(home["top"], float(f[9]) + float(f[8]))
			continue
		# kuleler arası köprü ince ama uzun ve havada: kuleler yıkılınca asılı kalmasın
		var br: bool = float(f[8]) < 2.6 and float(f[7]) > 12.0 and not e[1].shape is ConcavePolygonShape3D and float(f[9]) - Game.ground_height(float(f[0]), float(f[1])) > 8.0
		if float(f[7]) < 1.8 or (float(f[8]) < 2.6 and not br):
			continue
		gs.append({"bridge": br, "feet": [f], "shapes": [e[1]], "top": float(f[9]) + float(f[8])})
	for g in gs:
		var f: Array = g["feet"][0]
		var dx := maxf(absf(float(f[0]) - pos.x) - float(f[4]), 0.0)
		var dz := maxf(absf(float(f[1]) - pos.z) - float(f[5]), 0.0)
		var gy: float = Game.ground_height(float(f[0]), float(f[1]))
		if dx * dx + dz * dz > reach * reach or pos.y > float(g["top"]) + reach or float(g["top"]) - gy < 2.4:
			continue
		g["pos"] = Vector3(float(f[0]), gy, float(f[1]))
		for s in g["shapes"]:
			_cs_used[s.get_instance_id()] = true
		_q.append([g, pos])


static func tick(host: Node) -> void:
	MC.tick()
	if Engine.get_process_frames() % 2 == 0 and Game.player != null:
		if _warm.is_empty():
			if Engine.get_process_frames() % 60 == 0:
				var vid: String = LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.3)
				if vid != "":
					warm(LazyFx.g("VillageRuin")._root_of(vid))
		else:
			warm(_warm["ref"].get_ref())
	if _q.is_empty() or Engine.get_process_frames() % 2 != 0:
		return
	var bi := 0
	var bd := 1e18
	for i in _q.size():
		var d: float = (_q[i][0]["pos"] as Vector3).distance_squared_to(_q[i][1])
		if d < bd:
			bd = d
			bi = i
	_fall(_q.pop_at(bi)[0], host)


static func _fall(g: Dictionary, host: Node) -> void:
	if not is_instance_valid(g["shapes"][0]):
		return
	var root := root_of(g["shapes"][0])
	if root == null:
		return
	var f: Array = g["feet"][0]
	var p: Vector3 = g["pos"]
	var feet: Array = []
	for q in g["feet"]:
		if float(q[7]) >= 1.0:
			q[9] = minf(float(q[9]), p.y + 1.0) if q == f and not g["bridge"] else q[9]
			feet.append(q)
	f[8] = float(g["top"]) - float(f[9])
	if g["bridge"]:
		feet.clear()   # çapraz köprünün kutusu yanındaki kuleye taşar: gerçek yönünde dar iz, üstüne pay yok
		for i in g["shapes"].size():
			feet.append(_long_foot(g["shapes"][i], g["feet"][i]))
	elif float(g["top"]) - p.y > 20.0:   # yüksek yapının arması, pencere bandı gövdeden taşar: havada asılı kalıyordu (Kazekage kulesi)
		var over: Array = f.duplicate()
		over[10] = clampf(minf(float(f[4]), float(f[5])) * 0.3, 1.0, 16.0)
		over[7] = float(f[7]) + float(over[10])
		over[9] = p.y + 12.0
		over[8] = float(g["top"]) - float(over[9])
		feet.append(over)
	g["undo"] = strip(root, feet, {})
	g["root"] = weakref(root)
	g["t"] = host._now
	for s in g["shapes"]:
		if is_instance_valid(s):
			s.set_deferred("disabled", true)
	var w := float(f[4]) * 2.0
	var d := float(f[5]) * 2.0
	g["w"] = w; g["d"] = d; g["h"] = float(g["top"]) - p.y; g["items"] = []
	g["wall"] = Color(0.8, 0.76, 0.68); g["roof"] = Color(0.5, 0.3, 0.24)
	g["basis"] = Basis(Vector3.UP, atan2(float(f[3]), float(f[2])))
	var VR = LazyFx.g("VillageRuin")
	if not g["bridge"]:
		VR._rubble(g, host, false)
	var rub = g.get("rubble")
	if rub != null and is_instance_valid(rub):
		var k := Vector3(clampf(w / 26.0, 1.0, 4.0), clampf(float(g["h"]) / 14.0, 1.0, 2.2), clampf(d / 26.0, 1.0, 4.0))
		if w * d > 1500.0:   # dev yapı: tek yassı leke değil, ortaya doğru yükselen enkaz yığınları
			k.y = clampf(float(g["h"]) / 14.0, 2.2, 5.0)
			var rr := RandomNumberGenerator.new()
			rr.seed = int(p.x * 7.0 + p.z * 13.0)
			var n := clampi(int(w * d / 350.0), 5, 24)
			for i in n:
				var q := sqrt((i + 0.5) / n) * 0.95
				var a := i * 2.4
				var s := rr.randf_range(0.75, 1.25)
				var m := MeshInstance3D.new()
				m.mesh = rub.mesh
				m.layers = rub.layers
				rub.add_child(m)
				m.position = Vector3(cos(a) * q * w * 0.45 / k.x, (1.0 - q) * float(g["h"]) * 0.1 / k.y, sin(a) * q * d * 0.45 / k.z)
				m.basis = Basis.from_scale(Vector3(1.0 / k.x, 1.0 / k.y, 1.0 / k.z)) * Basis(Vector3.UP, rr.randf() * TAU) * Basis.from_scale(Vector3(s, s * rr.randf_range(1.4, 2.6), s))
		rub.create_tween().tween_method(func(x: float): rub.scale = Vector3(k.x, k.y * x, k.z), 0.05, 1.0, 1.4).set_trans(Tween.TRANS_QUAD)
	if host.fx_ok():
		VR._collapse_fx(g, host)
	_down.append(g)


static func _restore(g: Dictionary) -> void:
	for k in ["rubble", "rubble_cs"]:
		var n = g.get(k)
		if n != null and is_instance_valid(n):
			n.queue_free()
	for s in g["shapes"]:
		if is_instance_valid(s):
			_cs_used.erase(s.get_instance_id())
			s.set_deferred("disabled", false)
	unstrip(g["undo"])


## Onarım: köyden ayrılınca (WorldDamage ile aynı kural). all_in: yalnız bu kökü hemen onar
static func renew(host: Node, all_in: Node = null) -> void:
	for g in _down.duplicate():
		var root = g["root"].get_ref()
		if root == null or not is_instance_valid(root) or root == all_in or (all_in == null and host.may_renew(g["pos"], float(g["t"]))):
			_restore(g)
			_down.erase(g)
