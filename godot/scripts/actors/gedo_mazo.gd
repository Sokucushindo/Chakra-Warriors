class_name GedoMazo
extends Node3D
## Gedō Mazō (kanon): On Kuyruk'un kabuğu, Rinnegan ile çağrılan dev heykel. Referans (Narutopedia kareleri):
## zayıf ama iri omuzlu insansı beden, ağaç damarlı gri-mor deri ve sarmal izler; sırttan yukarı-dışa yelpaze gibi açılan,
## uçları düz kesik kalın kütük çıkıntılar; dikey oluklu kubbe kafa; DOKUZ göz delikli bağlı göz bandı (gözler kapalı,
## her mühürlenen kuyruklu canavarla biri açılır); uzun çene ve iri dişler; bandın altından iki yana sarkan düğümlü ipler
## (savaşta ağızdaki parşömen sol ipe küpe gibi asılı kalır); bileklerde ve ayak bileklerinde kırık prangalar.
## Boy: ayakta ~100 m (kanon: "dokuz gözünün her biri yetişkin bir insan boyunda").
## Tasarım birimi: ayakta boy 10 birim (BeastRig.D), ön -Z.

## 2026-12-17: model Blender'dan (plan/blender/assets/gedo_mazo.py -> assets/chars/gedo/gedo_mazo.glb, kemikli).
## Pozlar eski tasarım açılarıyla aynı: her eklem için model ekseninde dönüş, gerçek kemiğe uygulanır (eski pivot düzeniyle bire bir).

const H := 100.0
const GLB := "res://assets/chars/gedo/gedo_mazo.glb"
const GLB_H := 51.0   # glb ayakta boy (ölçüm: AABB y 51.08)

var root: Node3D
var skel: Skeleton3D
var S := 1.0           # glb birimi -> metre
var arms: Array = []   # [{"side"}] (eski arayüz)
var legs: Array = []   # [{"hip": Node3D, "side"}]: hip görünmez yapılırsa bacak kemiği büzülür (mağarada gömülü heykel)
var eyes_open := 0
var t := 0.0
var pose_from := {}
var pose_to := {}
var pose_k := 1.0
var pose_dur := 0.5
var jaw_open := 0.0
var jaw_want := 0.0
var head_pitch := 0.0
var shake := 0.0
## Yürüyüş katmanı (GedoWalker yazar): poza eklenen uzuv başına açılar. aL/aR omuz, zL/zR omuz yana açılma, eL/eR dirsek,
## lL/lR kalça, kL/kR diz, hy kalça yüksekliği, roll gövde yalpası, twist gövde burgusu
var gait := {}
var _b := {}            # kemik adı -> indeks
var _rl := {}           # indeks -> dinlenme yerel dönüşü (Quaternion)
var _rg := {}           # indeks -> dinlenme küresel dönüşü (Basis, iskelet uzayı)
var _hip_rest := Vector3.ZERO
var _jaw_open_q := {}   # indeks -> ağız tam açıkken yerel dönüş (glb mouth_open klibinden)
var _rest_abd := {"R": 0.0, "L": 0.0}
var _rest_leg := {"R": 0.0, "L": 0.0}
var _mouth_l := Vector3.ZERO   # baş kemiği uzayında ağız ağzı
var _top_l := Vector3.ZERO     # baş kemiği uzayında kafa tepesi
var _eyes_shown := -1
var _shape_mis: Array = []


static func spawn(parent: Node, at: Vector3, yaw: float, open_eyes := 0) -> GedoMazo:
	var g = GedoMazo.new()
	g.eyes_open = open_eyes
	parent.add_child(g)
	g.global_position = at
	g.rotation.y = yaw
	return g


func _ready() -> void:
	_build()
	set_pose("crouch", 0.0)


# ------------------------------------------------------------------ kurulum
func _build() -> void:
	S = H / GLB_H
	root = (load(GLB) as PackedScene).instantiate()
	root.name = "Design"
	root.scale = Vector3.ONE * S
	add_child(root)
	skel = root.find_children("*", "Skeleton3D", true, false)[0]
	for ap in root.find_children("*", "AnimationPlayer", true, false):
		var a: Animation = (ap as AnimationPlayer).get_animation("mouth_open") if (ap as AnimationPlayer).has_animation("mouth_open") else null
		if a:
			_read_mouth(a)
		(ap as AnimationPlayer).stop()
		ap.queue_free()   # pozları kemiklere biz yazarız; klip oynatıcı araya girmesin
	for i in skel.get_bone_count():
		_b[skel.get_bone_name(i)] = i
		_rl[i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
		_rg[i] = skel.get_bone_global_rest(i).basis.orthonormalized()
	_hip_rest = skel.get_bone_rest(_b["hips"]).origin
	for sd in ["R", "L"]:
		var u: Vector3 = _gp("forearm." + sd) - _gp("upper_arm." + sd)
		_rest_abd[sd] = atan2(absf(u.x), -u.y)
		var l: Vector3 = _gp("shin." + sd) - _gp("thigh." + sd)
		_rest_leg[sd] = atan2(absf(l.x), -l.y)
	for s in [-1.0, 1.0]:
		arms.append({"side": s})
		var hp := Node3D.new()
		add_child(hp)
		legs.append({"hip": hp, "kn": hp, "side": s})
	# ağız ve kafa tepesi: ağların kendi köşelerinden (dinlenme), baş kemiği uzayına
	var head_rest: Transform3D = skel.get_bone_global_rest(_b["head"])
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if m.mesh is ArrayMesh and (m.mesh as ArrayMesh).get_blend_shape_count() > 0:
			_shape_mis.append(m)
		if m.name == "Gedo_mouth_in":
			var ab := m.get_aabb()
			_mouth_l = head_rest.affine_inverse() * Vector3(ab.get_center().x, ab.get_center().y, ab.position.z)
		elif m.name == "Gedo_body":
			var vs: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var top := Vector3(0, -1e9, 0)
			var hz: float = head_rest.origin.z
			for v in vs:
				if absf(v.x) < 1.2 and absf(v.z - hz) < 2.5 and v.y > top.y:
					top = v
			_top_l = head_rest.affine_inverse() * top
	_set_eyes()


func _gp(bn: String) -> Vector3:
	return skel.get_bone_global_rest(_b[bn]).origin


func _read_mouth(a: Animation) -> void:
	# kükreme klibinde çenenin en açık olduğu an (kare 30): çene + dil kemiklerinin o anki yerel dönüşü
	var tm := minf(1.0, a.length * 0.5)
	for tr in a.get_track_count():
		if a.track_get_type(tr) != Animation.TYPE_ROTATION_3D:
			continue
		var bn := String(a.track_get_path(tr).get_concatenated_subnames())
		if bn in ["jaw", "tongue_1", "tongue_2", "tongue_3"]:
			_jaw_open_q[bn] = a.rotation_track_interpolate(tr, tm)


## Gözler: hiç göz açılmamışsa bağ takılı (gözler kafaya gömülü, Hanzō savaşındaki gibi); her mühürlenen canavarla kapaklar açılır
func _set_eyes() -> void:
	var n := clampi(eyes_open, 0, 9)
	if n == _eyes_shown:
		return
	_eyes_shown = n
	for nd in root.find_children("Gedo_blindfold", "MeshInstance3D", true, false):
		nd.visible = n == 0
	for m in _shape_mis:
		var am: ArrayMesh = m.mesh
		for i in am.get_blend_shape_count():
			match String(am.get_blend_shape_name(i)):
				"eyes_hidden":
					m.set_blend_shape_value(i, 1.0 if n == 0 else 0.0)
				"eyes_open":
					m.set_blend_shape_value(i, n / 9.0)


# ------------------------------------------------------------------ pozlar
## Pozlar: pivot dönüşleri (radyan) + kalça yüksekliği (tasarım birimi)
func _pose(nm: String) -> Dictionary:
	match nm:
		"stand":
			return {"hy": 4.7, "tx": 0.0, "hx": 0.0, "ax": 0.0, "az": 0.12, "ex": 0.0, "wx": 0.0, "lx": 0.0, "lz": 0.05, "kx": 0.0}
		"rise":   # yerden çıkarken: dimdik, kollar yanlarda, baş hafif öne
			return {"hy": 4.7, "tx": -0.15, "hx": 0.2, "ax": 0.2, "az": 0.2, "ex": -0.3, "wx": 0.0, "lx": 0.0, "lz": 0.05, "kx": 0.0}
		"walk":   # yürüyüş duruşu: öne kambur, kollar önde sarkık, dizler hafif kırık
			return {"hy": 4.5, "tx": -0.4, "hx": 0.45, "ax": 0.45, "az": 0.22, "ex": -0.5, "wx": 0.0, "lx": 0.22, "lz": 0.08, "kx": -0.4}
		"rear":   # ezme öncesi: geriye yaylanır, iki kol başın üstünde
			return {"hy": 4.7, "tx": 0.3, "hx": 0.1, "ax": 2.7, "az": 0.35, "ex": -0.5, "wx": 0.0, "lx": 0.0, "lz": 0.12, "kx": 0.0}
		"roar":   # kükreme: bacaklar açık, gövde öne, kollar geride gergin, baş ileri
			return {"hy": 4.35, "tx": -0.7, "hx": 0.55, "ax": -0.5, "az": 0.5, "ex": -0.6, "wx": 0.0, "lx": 0.45, "lz": 0.2, "kx": -0.75}
		"sweep":   # tek el süpürme: alçak, öne yatık, bacaklar açık
			return {"hy": 3.3, "tx": -1.0, "hx": 1.0, "ax": 0.3, "az": 0.3, "ex": -0.2, "wx": 0.0, "lx": 0.75, "lz": 0.35, "kx": -1.5}
		"ritual":   # Akatsuki mühür töreni: prangalı eller göğsün önünde, avuçlar açık, parmaklar yukarı (üyeler uçlarında durur)
			return {"hy": 4.7, "tx": 0.0, "hx": 0.12, "ax": 0.6, "az": 0.2, "ex": 1.07, "wx": 1.23, "lx": 0.0, "lz": 0.05, "kx": 0.0}
		_:   # crouch: Hanzō savaşındaki dört ayak üstü çömelme — gövde öne eğik, eller yerde, baş kalkık
			return {"hy": 1.7, "tx": -1.2, "hx": 1.35, "ax": 1.4, "az": 0.75, "ex": -0.3, "ez": 1.2, "wx": 1.6, "lx": 0.9, "lz": 0.42, "kx": -2.5}


func _rot(bn: String, e: Vector3) -> void:
	var i: int = _b.get(bn, -1)
	if i < 0:
		return
	var rg: Basis = _rg[i]
	var q: Basis = Basis.from_euler(e)
	skel.set_bone_pose_rotation(i, (Basis(_rl[i]) * (rg.inverse() * q * rg)).get_rotation_quaternion())


func _apply(p: Dictionary) -> void:
	# kalça yüksekliği: tasarım birimi (boy 10) -> glb birimi
	var dy: float = (float(p["hy"]) - 4.7 + float(gait.get("hy", 0.0))) * (H / 10.0) / S
	var hpar := skel.get_bone_parent(_b["hips"])
	var up_l := (_rg[hpar] as Basis).inverse() * Vector3(0, dy, 0) if hpar >= 0 else Vector3(0, dy, 0)   # kök kemik Blender'dan dönük gelir
	skel.set_bone_pose_position(_b["hips"], _hip_rest + up_l)
	var tx: float = p["tx"]
	var tz: float = float(gait.get("roll", 0.0))
	var ty: float = float(gait.get("twist", 0.0))
	for bw in [["spine1", 0.4], ["spine2", 0.3], ["chest", 0.3]]:
		_rot(bw[0], Vector3(tx, ty, tz) * float(bw[1]))
	var hx: float = float(p["hx"]) + head_pitch
	var hz := sin(t * 0.6) * 0.04
	_rot("neck", Vector3(hx * 0.4, 0, hz * 0.4))
	_rot("head", Vector3(hx * 0.6, 0, hz * 0.6))
	for a in arms:
		var sd = "R" if a["side"] > 0.0 else "L"
		var sg: float = a["side"]
		_rot("upper_arm." + sd, Vector3(float(p["ax"]) + float(gait.get("a" + sd, 0.0)), 0, sg * (float(p["az"]) + float(gait.get("z" + sd, 0.0)) - _rest_abd[sd])))
		_rot("forearm." + sd, Vector3(float(p["ex"]) + float(gait.get("e" + sd, 0.0)), 0, -sg * float(p.get("ez", 0.0))))
		_rot("hand." + sd, Vector3(float(p["wx"]), 0, 0))
	for l in legs:
		var sl = "R" if l["side"] > 0.0 else "L"
		var sg2: float = l["side"]
		if not (l["hip"] as Node3D).visible:
			skel.set_bone_pose_scale(_b["thigh." + sl], Vector3.ONE * 0.001)
			continue
		skel.set_bone_pose_scale(_b["thigh." + sl], Vector3.ONE)
		_rot("thigh." + sl, Vector3(float(p["lx"]) + float(gait.get("l" + sl, 0.0)), 0, sg2 * (float(p["lz"]) - _rest_leg[sl])))
		_rot("shin." + sl, Vector3(float(p["kx"]) + float(gait.get("k" + sl, 0.0)), 0, 0))
		_rot("foot." + sl, Vector3(-(float(p["lx"]) + float(p["kx"]) + float(gait.get("l" + sl, 0.0)) + float(gait.get("k" + sl, 0.0))), 0, 0))   # taban yere paralel kalsın
	# çene + dil: dinlenmeden klipteki tam açık hâle
	for bn in _jaw_open_q:
		var i: int = _b[bn]
		skel.set_bone_pose_rotation(i, (_rl[i] as Quaternion).slerp(_jaw_open_q[bn], clampf(jaw_open, 0.0, 1.2)))
	# nefes: göğüs ağır ağır şişer
	var br := 1.0 + sin(t * 0.9) * 0.012
	skel.set_bone_pose_scale(_b["chest"], Vector3(br, 1.0, br))


func _bone_xf(bn: String) -> Transform3D:
	return skel.global_transform * skel.get_bone_global_pose(_b[bn])


## On parmak ucu (dünya konumu): sıra sol elden sağ ele; Akatsuki mühür töreninde üyeler bunların üstünde durur
func finger_tips() -> Array:
	var out = []
	for sd in ["L", "R"]:
		for f in ["thumb", "finger1", "finger2", "finger3", "finger4"]:
			var a := _bone_xf(f + "_1." + sd).origin
			var b := _bone_xf(f + "_2." + sd).origin
			out.append(b + (b - a))
	return out


func set_pose(nm: String, dur := 0.5) -> void:
	pose_from = pose_to.duplicate() if not pose_to.is_empty() else _pose(nm)
	if pose_k < 1.0 and not pose_from.is_empty():
		pose_from = _blend(pose_from, pose_to, pose_k)
	pose_to = _pose(nm)
	pose_dur = maxf(0.01, dur)
	pose_k = 0.0 if dur > 0.0 else 1.0
	if dur <= 0.0 and skel:
		_apply(pose_to)


func _blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var o = {}
	var s = k * k * (3.0 - 2.0 * k)
	for key in b:
		o[key] = lerpf(float(a.get(key, b[key])), float(b[key]), s)
	return o


func open_mouth(v: float) -> void:
	jaw_want = v


func _process(dt: float) -> void:
	t += dt
	_set_eyes()
	if pose_k < 1.0:
		pose_k = minf(1.0, pose_k + dt / pose_dur)
	var p = _blend(pose_from, pose_to, pose_k) if pose_k < 1.0 else pose_to
	if p.is_empty():
		return
	jaw_open = lerpf(jaw_open, jaw_want, minf(1.0, dt * 6.0))
	_apply(p)
	if shake > 0.0:
		shake = maxf(0.0, shake - dt)
		root.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * shake * 0.3
	else:
		root.position = Vector3.ZERO


## Ağız (dünya): hayalet ejderhalar ve zincirler buradan çıkar
func mouth_pos() -> Vector3:
	return _bone_xf("head") * _mouth_l


## Göğüs (dünya): kara alıcılar (göbek bağı gibi) buradan çağırana uzanır
func chest_pos() -> Vector3:
	return _bone_xf("chest") * ((_rg[_b["chest"]] as Basis).inverse() * Vector3(0, 0, -5.0))


## Kafanın tepesi (dünya): binici burada durur
func head_top() -> Vector3:
	return _bone_xf("head") * _top_l


## Ayak tabanı (dünya): side < 0 sol, > 0 sağ
func foot_pos(side: float) -> Vector3:
	var sd := "R" if side > 0.0 else "L"
	var f := _bone_xf("foot." + sd)
	var r: Transform3D = skel.get_bone_global_rest(_b["foot." + sd])
	var sole := Vector3(r.origin.x, 0.0, r.origin.z - 1.5)
	return f * (r.affine_inverse() * sole)


## Ayak tabanlarının (topuk + parmak ucu, iki ayak) dünya noktaları: yere oturtma için
func sole_points() -> Array:
	var out := []
	for sd in ["R", "L"]:
		var f := _bone_xf("foot." + sd)
		var r: Transform3D = skel.get_bone_global_rest(_b["foot." + sd])
		out.append(f * (r.affine_inverse() * Vector3(r.origin.x, 0.0, r.origin.z + 1.4)))
		out.append(f * (r.affine_inverse() * Vector3(r.origin.x, 0.0, r.origin.z - 5.4)))
	return out


func forward() -> Vector3:
	return Vector3(-sin(rotation.y), 0, -cos(rotation.y))
