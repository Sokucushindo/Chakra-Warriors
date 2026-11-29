extends Node
## Kıyafetlerde önkol / bilek kalınlığı: kıyafet ağının önkol ekseninden en uzak noktası ÷ çıplak kolun yarıçapı (bağ pozu).
## Çıktı: ARM <set> önkol=<oran> bilek=<oran> el=<cm>  (bilek = el kemiğine yakın son dilim; el = bilek ötesine taşan kumaş)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout

static func _only(vs: PackedVector3Array, d: PackedStringArray, sd: String) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in vs.size():
		if d[i] == sd + "LowerArm" or d[i].begins_with(sd + "Hand") or (d[i].begins_with(sd) and (d[i].contains("Thumb") or d[i].contains("Index") or d[i].contains("Middle") or d[i].contains("Ring") or d[i].contains("Little"))):
			o.append(vs[i])
	return o

static func _avg(vs: PackedVector3Array, a: Vector3, b: Vector3, rmax: float) -> Array:
	var ax := b - a
	var L := ax.length()
	var d := ax / L
	var sm := [0.0, 0.0, 0.0, 0.0, 0.0]
	var mn := [9.0, 9.0, 9.0, 9.0, 9.0]
	var n := [0, 0, 0, 0, 0]
	for v in vs:
		var t := (v - a).dot(d) / L
		var r := ((v - a) - d * (v - a).dot(d)).length()
		if r > rmax or t < 0.2 or t >= 0.95:
			continue
		var bi := int((t - 0.2) / 0.15)
		sm[bi] += r
		n[bi] += 1
		mn[bi] = minf(mn[bi], r)
	var o := []
	for i in 5:
		o.append("%.1f/%.1f" % [sm[i] / maxf(n[i], 1) * 100.0, mn[i] * 100.0])
	return o

static func _cen(vs: PackedVector3Array, a: Vector3, b: Vector3, rmax: float) -> Array:
	var ax := b - a
	var L := ax.length()
	var d := ax / L
	var o := []
	for bi in 5:
		var pts := []
		var c := Vector3.ZERO
		for v in vs:
			var t := (v - a).dot(d) / L
			var pv := (v - a) - d * (v - a).dot(d)
			if pv.length() > rmax or t < 0.2 + bi * 0.15 or t >= 0.35 + bi * 0.15:
				continue
			pts.append(pv)
			c += pv
		if pts.is_empty():
			o.append("-")
			continue
		c /= pts.size()
		var ds := []
		for q in pts:
			ds.append((q - c).length())
		ds.sort()
		o.append("kay%.1f r%.1f/%.1f/%.1f" % [c.length() * 100.0, ds[int(ds.size() * 0.5)] * 100.0, ds[int(ds.size() * 0.9)] * 100.0, ds[ds.size() - 1] * 100.0])
	return o

static func _prof(vs: PackedVector3Array, a: Vector3, b: Vector3, rmax: float) -> Array:
	var ax := b - a
	var L := ax.length()
	var d := ax / L
	var bins := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # t: .2-.35 .35-.5 .5-.65 .65-.8 .8-.95 | 1.0-1.35 (el)
	for v in vs:
		var t := (v - a).dot(d) / L
		var r := ((v - a) - d * (v - a).dot(d)).length()
		if r > rmax:
			continue
		var bi := -1
		if t >= 0.2 and t < 0.95:
			bi = int((t - 0.2) / 0.15)
		elif t >= 1.0 and t < 1.35:
			bi = 5
		if bi >= 0:
			bins[bi] = maxf(bins[bi], r)
	return bins

## Duruştaki (derili) köşe konumları: iskelet uzayında
static var dom := PackedStringArray()   # son _posed: her köşenin en ağır kemiği
static func _posed(mi: MeshInstance3D, sk: Skeleton3D) -> PackedVector3Array:
	var arr: Array = preload("res://scripts/core/mesh_arr.gd").get_arrays(mi.mesh, 0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo = arr[Mesh.ARRAY_BONES]
	var we = arr[Mesh.ARRAY_WEIGHTS]
	var sn: Skin = mi.skin
	if sn == null or bo == null or we == null:
		return vs
	var mats := []
	for i in sn.get_bind_count():
		var bn := sn.get_bind_name(i)
		var b := sk.find_bone(bn) if bn != "" else sn.get_bind_bone(i)
		mats.append(sk.get_bone_global_pose(b) * sn.get_bind_pose(i) if b >= 0 else Transform3D())
	var per := int(we.size() / vs.size())
	var out := PackedVector3Array()
	out.resize(vs.size())
	dom.resize(vs.size())
	for i in vs.size():
		var acc := Vector3.ZERO
		var tw := 0.0
		var bw := 0.0
		for j in per:
			var w: float = we[i * per + j]
			if w <= 0.0:
				continue
			if w > bw:
				bw = w
				var bi: int = bo[i * per + j]
				dom[i] = String(sn.get_bind_name(bi)) if String(sn.get_bind_name(bi)) != "" else sk.get_bone_name(sn.get_bind_bone(bi))
			acc += (mats[bo[i * per + j]] as Transform3D) * vs[i] * w
			tw += w
		out[i] = acc / tw if tw > 0.0 else vs[i]
	return out

static func _bpos(sk: Skeleton3D, n: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": OS.get_environment("GEN") if OS.get_environment("GEN") != "" else "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": OS.get_environment("AGE") if OS.get_environment("AGE") != "" else "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var only = OS.get_environment("SETS")
	var ids: Array = (Gear.SETS.keys() + Gear.STRIKER.SETS.keys()) if only == "" else Array(only.split(","))
	var part = OS.get_environment("PART")
	if part != "":
		ids = ids.slice(int(part) * 70, int(part) * 70 + 70)
	var m = pl.model
	var a: Vector3 = m._bp("RightLowerArm")
	var b: Vector3 = m._bp("RightHand")
	var bv: PackedVector3Array = preload("res://scripts/core/mesh_arr.gd").get_arrays(m.body_mesh.mesh, 0)[Mesh.ARRAY_VERTEX]
	var body := _prof(bv, a, b, 0.09)
	print("ARM beden önkol yarıçapı cm ", body.map(func(x): return snappedf(x * 100.0, 0.1)), " önkol boyu ", snappedf(a.distance_to(b) * 100.0, 0.1))
	for sid in ids:
		if Gear.REMOVED_SETS.has(sid) or Gear.MERGED_SETS.has(sid):
			continue
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		var smi: MeshInstance3D = null
		for i in 20:
			await _w(0.15)
			for mi in pl.model.skel.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and mi.mesh.has_meta("skin0"):
					smi = mi
			if smi != null:
				break
		if smi == null:
			print("ARM ", sid, " AĞ YOK")
			continue
		var m2 = pl.model
		var sk2: Skeleton3D = m2.skel
		var ov0 := _posed(smi, sk2)
		var od := dom.duplicate()
		var bv0 := _posed(m2.body_mesh, sk2)
		var bd := dom.duplicate()
		var o := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for sd in ["Left", "Right"]:
			var pa := _bpos(sk2, sd + "LowerArm")
			var pb := _bpos(sk2, sd + "Hand")
			var o1 := _prof(_only(ov0, od, sd), pa, pb, 0.3)
			var b1 := _prof(_only(bv0, bd, sd), pa, pb, 0.09)
			print("ARMAVG ", sid, " ", sd, " kumaş ort/min=", _avg(_only(ov0, od, sd), pa, pb, 0.3), " beden ort/min=", _avg(_only(bv0, bd, sd), pa, pb, 0.09))
			print("ARMCEN ", sid, " ", sd, " beden=", _cen(_only(bv0, bd, sd), pa, pb, 0.09), " kumaş=", _cen(_only(ov0, od, sd), pa, pb, 0.3))
			print("ARMRAW ", sid, " ", sd, " kumaş=", o1.map(func(x): return snappedf(x * 100.0, 0.1)), " beden=", b1.map(func(x): return snappedf(x * 100.0, 0.1)))
			for i in 6:
				if b1[i] > 0.0 and o1[i] / b1[i] > (o[i] / body[i] if body[i] > 0.0 else 0.0):
					o[i] = o1[i] * body[i] / b1[i]   # beden yarıçapına göre ölçekli (iki kolun en kötüsü)
		var fr := 0.0
		for i in 4:
			if o[i] > 0.0:
				fr = maxf(fr, o[i] / maxf(body[i], 0.01))
		var wr: float = o[4] / maxf(body[4], 0.01) if o[4] > 0.0 else 0.0
		print("ARM ", sid, " önkol=", snappedf(fr, 0.01), " bilek=", snappedf(wr, 0.01), " el_cm=", snappedf(o[5] * 100.0, 0.1), " cm=", o.map(func(x): return snappedf(x * 100.0, 0.1)))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
