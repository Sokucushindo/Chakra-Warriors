extends RefCounted
## Jūbi — On Kuyruk İKİNCİ FORM, ELLE MODELLENMİŞ (beast_el yöntemi). Kaynak: refs/jubi_forms/Juubi_Revolution.png +
## Narutopedia "Appearance" (bölüm 613): okunan tasarım:
##  - sıska, kaburgaları sayılan insansı gövde; uzun ince uzuvlar, kıvrık uzun boyun; çömelik duruş
##  - bacaklar ve SAĞ kol yere basar (sağ el yerde, uzun parmaklar yayılır); SOL kol dirsekten aşağısı YOK (güdük)
##  - baş: önde tek iri Rinne-Sharingan göz, sol yanda sırıtan ağız (düz dişler), sağda tek kulak, göz çevresinde boynuzlar
##  - on kuyruk kalın hortum gibi; uçlarındaki tomurcuklar açılmış, her biri iri bir el
## Uzuv ve kuyruk eli üçüncü formla aynı yardımcıdan (J3._hand / J3._tail_hand), gövde bu forma özgü.
const BE = preload("res://scripts/actors/beast_el.gd")
const J1 = preload("res://scripts/actors/beast_el_jubi.gd")
const J3 = preload("res://scripts/actors/beast_el_jubi3.gd")

const C := Color(0.66, 0.6, 0.46)
const CL := Color(0.78, 0.72, 0.58)
const LINE := Color(0.3, 0.25, 0.18)


static func build(r: BeastRig, root: Node3D) -> void:
	r.quadruped = false
	r.upright = true
	var HP := Vector3(0, 6.2, 1.0)
	r.hips = r._pivot(root, HP, "kalca_kok")
	r._collider(r.hips, Vector3(0, 0.2, 0), Vector3(4.6, 3.0, 3.6))
	var CH := Vector3(0, 10.2, -1.6)   # gövde öne eğik
	r.chest = r._pivot(r.hips, CH - HP, "gogus")
	r._collider(r.chest, Vector3(0, 0.3, 0), Vector3(5.2, 4.6, 3.6))
	var HD := Vector3(0.8, 14.4, -3.2)   # boyun kıvrılıp başı öne-yana taşır
	r.head = r._pivot(r.chest, HD - CH, "bas")
	r.head.rotation.z = 0.35   # baş yana yatık (ref)
	r._collider(r.head, Vector3(0, 0.6, 0), Vector3(2.6, 3.4, 2.8))
	# bacaklar: geniş açık, dizler dışa, çömelik
	var LG := {}
	for sx: float in [-1.0, 1.0]:
		var H := Vector3(1.4 * sx, 6.0, 1.0)
		var K := Vector3(4.2 * sx, 6.6, -1.6)
		var A := Vector3(5.4 * sx, 0.4, 0.2)
		var hi := r._pivot(r.hips, H - HP, "kalca")
		var kn := r._pivot(hi, K - H, "diz")
		r.legs.append({"hip": hi, "kn": kn, "side": sx, "front": false})
		LG[sx] = {"H": H, "K": K, "A": A, "hi": hi, "kn": kn}
	# kollar: sağ (-x, karşıdan bakınca solda) uzun, eli yerde; sol güdük (dirsekte biter)
	var AR := {}
	for sx: float in [-1.0, 1.0]:
		var S := Vector3(2.6 * sx, 11.6, -1.8)
		var stump := sx > 0.0
		var E := Vector3(4.4 * sx, 8.2, -4.0) if not stump else Vector3(3.8 * sx, 9.4, -2.6)
		var W := Vector3(5.0 * sx, 0.6, -6.6)
		var sh := r._pivot(r.chest, S - CH, "omuz")
		var el := r._pivot(sh, E - S, "dirsek")
		r.arms.append({"sh": sh, "el": el, "side": sx})
		AR[sx] = {"S": S, "E": E, "W": W, "sh": sh, "el": el, "stump": stump}
	# on kuyruk: kalçanın arkasından her yöne kıvrılan kalın hortumlar
	var n := 8
	var tbase := r._pivot(r.hips, Vector3(0, 7.0, 2.4) - HP, "kuyruk_koku")
	r.tail_curl = 0.0
	var TL := []
	for ti in 10:
		var u := ti / 9.0
		var phi := deg_to_rad(lerpf(-80.0, 80.0, u))
		var length := 20.0 + 5.0 * fposmod(ti * 0.61, 1.0)
		var seg_len := length / n
		var pitch := -20.0 + 35.0 * fposmod(ti * 0.37, 1.0)
		var fan := r._pivot(tbase, Vector3(sin(phi) * 1.6, cos(phi) * 0.5, 0.3), "yelpaze")
		fan.rotation.z = -phi
		fan.rotation.y = phi * 1.2
		var troot := r._pivot(fan, Vector3.ZERO, "tail")
		troot.rotation = Vector3(deg_to_rad(pitch), 0, 0)
		var segs := []
		var parent: Node3D = troot
		for i in n:
			var piv := r._pivot(parent, Vector3(0, 0, seg_len) if i > 0 else Vector3.ZERO, "s%d" % i)
			segs.append(piv)
			parent = piv
		r.tails.append(segs)
		r.tail_cfg.append({"yaw": 0.0, "pitch": deg_to_rad(pitch), "amp": 0.1, "phase": randf() * TAU, "style": "fur", "root": troot,
			"s_amp": 0.8 + 0.25 * fposmod(ti * 0.53, 1.0), "s_yaw": (1.0 if ti % 2 == 0 else -1.0) * 0.4})
		TL.append([troot, segs, length, seg_len])
	r._weak(r.head, Vector3(0, 1.0, -1.2))
	var be = BE.new()
	be.rig(r, root, [["bel", r.hips, r.chest, 0.5, Vector3(0, 8.2, -0.3)]])
	be.shade = func(c: Color, nrm: Vector3) -> Color: return c.lerp(Color(c.r * 0.7, c.g * 0.64, c.b * 0.6), smoothstep(0.2, 0.85, -nrm.y) * 0.75)
	_body(be, r, AR, LG, HD)
	for sx: float in [-1.0, 1.0]:
		_leg(be, LG[sx], sx)
		_arm(be, r, AR[sx], sx)
	for e in TL:
		J1._tail(be, e[0], e[1], e[2], e[3], 0.5)   # ikinci formda kuyruklar daha kalın
		J3._tail_hand(be, e[1], e[2], e[3])
	be.finish(BeastKurama.mat())
	_face(r)


## gövde: kalça -> çukur karın -> kaburgalı göğüs -> uzun kıvrık boyun, tek tüp
static func _body(be, r: BeastRig, AR: Dictionary, LG: Dictionary, HD: Vector3) -> void:
	var tp := [Vector3(0, 5.0, 1.2), Vector3(0, 6.2, 1.0), Vector3(0, 7.6, 0.4), Vector3(0, 9.0, -0.6), Vector3(0, 10.4, -1.6), Vector3(0, 11.6, -2.2),
		Vector3(0.2, 12.4, -2.4), Vector3(0.5, 13.4, -2.8), HD + Vector3(0, -0.4, 0)]
	var tr := [Vector2(1.2, 1.0), Vector2(2.0, 1.5), Vector2(1.5, 1.1), Vector2(2.2, 1.6), Vector2(2.6, 1.8), Vector2(2.2, 1.5), Vector2(0.75, 0.75), Vector2(0.6, 0.6), Vector2(0.55, 0.55)]
	var anch := [[6.2, r.hips], [8.2, "bel"], [10.2, r.chest], [12.8, r.chest], [13.8, r.head]]
	var sk := func(_t: float, _a: float, p: Vector3) -> Array:
		var l: Array = BE.chain(p.y, anch)
		for sx: float in [-1.0, 1.0]:
			var g: Dictionary = AR[sx]
			var w := 0.5 * (1.0 - smoothstep(0.6, 2.0, p.distance_to(g["S"])))
			if w > 0.0:
				for e in l:
					e[1] = float(e[1]) * (1.0 - w)
				l.append([g["sh"], w])
			var gl: Dictionary = LG[sx]
			var wl := 0.5 * (1.0 - smoothstep(0.6, 2.0, p.distance_to(gl["H"])))
			if wl > 0.0:
				for e in l:
					e[1] = float(e[1]) * (1.0 - wl)
				l.append([gl["hi"], wl])
		return l
	var bump := func(t: float, a: float) -> float:
		var aw := wrapf(a, -PI, PI)
		var side := _g(absf(absf(aw) - PI * 0.7), 0.9)
		var ribs := 0.06 * side * maxf(0.0, sin(t * 70.0)) * smoothstep(0.38, 0.45, t) * (1.0 - smoothstep(0.62, 0.68, t))   # kaburgalar
		var belly := -0.08 * _g(t - 0.3, 0.06) * _g(absf(aw) - PI, 0.9)   # çukur karın
		return ribs + belly
	var info: Dictionary = be.tube(tp, tr, func(_t, _a, _p): return C, sk, 72, 32, Vector3.FORWARD, true, true, bump)
	var lsk := func(_t, _a, p): return sk.call(0.0, 0.0, p)
	for q in [[0.2, 0.62, PI - 0.5], [0.2, 0.62, PI + 0.5], [0.25, 0.7, 0.0]]:
		var path := []
		for k in 6:
			path.append(Vector2(lerpf(float(q[0]), float(q[1]), k / 5.0), float(q[2]) + 0.05 * sin(k * 1.9)))
		be.band(info, path, func(u): return 0.035 * sin(clampf(u, 0.05, 0.95) * PI) + 0.008, LINE, lsk, 0.03)
	# sırtta deniz kabuğu gibi dikenler (kanon ortak özellik)
	var csk := func(_t, _a, _p): return [[r.chest, 1.0]]
	for k in 5:
		var p0 := Vector3(lerpf(-0.6, 0.6, fposmod(k * 0.37, 1.0)), 11.0 - k * 0.9, -0.2 + k * 0.5)
		var d := Vector3(0.1 * (k - 2), 0.6, 1.0).normalized()
		be.tube([p0, p0 + d * 1.0, p0 + d * 2.2], [Vector2(0.4, 0.4), Vector2(0.22, 0.22), Vector2(0.02, 0.02)], func(_t, _a, _p): return CL, csk, 8, 8, Vector3.UP, false, true)


static func _g(x: float, s: float) -> float:
	return exp(-x * x / (s * s))


static func _leg(be, g: Dictionary, sx: float) -> void:
	var H: Vector3 = g["H"]
	var K: Vector3 = g["K"]
	var A: Vector3 = g["A"]
	var pts := [H + Vector3(0, 0.4, 0), H.lerp(K, 0.5) + Vector3(0, 0.4, 0), K, K.lerp(A, 0.5) + Vector3(0.2 * sx, 0, 0.2), A]
	var rad := [Vector2(1.1, 1.1), Vector2(0.75, 0.8), Vector2(0.6, 0.65), Vector2(0.45, 0.5), Vector2(0.38, 0.38)]
	var hi: Node3D = g["hi"]
	var kn: Node3D = g["kn"]
	be.tube(pts, rad, func(_t, _a, _p): return C, func(t: float, _a: float, _p: Vector3) -> Array: return BE.chain(t, [[0.42, hi], [0.55, kn]]), 40, 16, Vector3.FORWARD, false, false)
	var fsk := [[kn, 1.0]]
	for f in 4:
		var fa := lerpf(-0.6, 0.6, f / 3.0) + 0.25 * sx
		var b1 := A + Vector3(sin(fa) * 1.0, -0.3, -cos(fa) * 1.4)
		var b2 := A + Vector3(sin(fa) * 1.7, -0.38, -cos(fa) * 2.5)
		be.tube([A + Vector3(0, -0.15, 0), b1, b2], [Vector2(0.26, 0.2), Vector2(0.18, 0.14), Vector2(0.08, 0.07)], func(_t, _a, _p): return C, func(_t, _a, _p): return fsk, 10, 10, Vector3.UP, false, true)


static func _arm(be, r: BeastRig, g: Dictionary, sx: float) -> void:
	var S: Vector3 = g["S"]
	var E: Vector3 = g["E"]
	var sh: Node3D = g["sh"]
	var el: Node3D = g["el"]
	if g["stump"]:   # kanon: sol kol dirsekten aşağısı yok — yuvarlanmış güdük
		be.tube([S + Vector3(-0.5 * sx, 0.2, 0), S, S.lerp(E, 0.6), E, E + (E - S).normalized() * 0.5], [Vector2(0.9, 0.9), Vector2(0.75, 0.75), Vector2(0.55, 0.55), Vector2(0.5, 0.5), Vector2(0.05, 0.05)],
			func(_t, _a, _p): return C, func(t: float, _a: float, _p: Vector3) -> Array: return BE.chain(t, [[0.1, r.chest], [0.25, sh], [0.7, sh], [0.85, el]]), 24, 14, Vector3.UP, false, true)
		return
	var W: Vector3 = g["W"]
	var pts := [S + Vector3(-0.5 * sx, 0.2, 0), S, S.lerp(E, 0.5), E, E.lerp(W, 0.5), W]
	var rad := [Vector2(0.9, 0.9), Vector2(0.75, 0.75), Vector2(0.55, 0.55), Vector2(0.45, 0.45), Vector2(0.42, 0.42), Vector2(0.34, 0.34)]
	be.tube(pts, rad, func(_t, _a, _p): return C, func(t: float, _a: float, _p: Vector3) -> Array: return BE.chain(t, [[0.1, r.chest], [0.2, sh], [0.55, sh], [0.66, el]]), 44, 16, Vector3.UP, false, false)
	# el yere yayılır: avuç yere bakar, parmaklar öne
	J3._hand(be, W, Vector3(0.05 * sx, -0.2, -1.0).normalized(), sx, [[el, 1.0]], 1.1)


## baş: önde iri tek göz, sol yanda sırıtan ağız (düz dişler), sağda tek kulak, göz çevresinde boynuzlar, üçgen burun deliği
static func _face(r: BeastRig) -> void:
	var mb := MB.new()
	mb.add("sphere", Vector3(0, 0.5, -0.1), Vector3(2.0, 2.8, 2.2), C, Vector3.ZERO, 16)
	# sol yan sırıtış: koyu yarık + düz dişler
	mb.add("box", Vector3(0.85, -0.35, -0.75), Vector3(0.12, 0.28, 1.0), Color(0.1, 0.06, 0.05), Vector3(0, 0.5, 0.25))
	for k in 6:
		mb.add("box", Vector3(0.9, -0.3, -0.35 - k * 0.15), Vector3(0.06, 0.18, 0.1), Color(0.9, 0.86, 0.76), Vector3(0, 0.5, 0.25))
	mb.add("box", Vector3(0.55, 0.0, -1.05), Vector3(0.12, 0.14, 0.06), Color(0.15, 0.1, 0.08))   # üçgen burun deliği
	mb.add("sphere", Vector3(-1.05, 0.6, 0.0), Vector3(0.25, 0.9, 0.6), C, Vector3.ZERO, 8)        # sağda tek kulak
	for h in [[Vector3(-0.7, 1.6, -0.4), Vector3(-0.5, 1.0, 0.1), 1.6], [Vector3(0.7, 1.6, -0.4), Vector3(0.5, 1.0, 0.1), 1.5],
			[Vector3(-0.5, 1.9, 0.1), Vector3(-0.3, 1.0, 0.3), 1.2], [Vector3(0.5, 1.9, 0.1), Vector3(0.3, 1.0, 0.3), 1.3],
			[Vector3(-0.6, -0.2, -0.9), Vector3(-0.6, -0.6, -0.4), 0.8], [Vector3(0.4, -0.3, -0.9), Vector3(0.5, -0.7, -0.4), 0.7],
			[Vector3(-1.0, 0.0, 0.1), Vector3(-1.0, -0.4, 0.2), 0.8]]:
		BeastRig.claw(mb, h[0], (h[1] as Vector3).normalized(), float(h[2]), 0.2, CL)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build(BeastKurama.mat())
	r.head.add_child(mi)
	r._eye(r.head, Vector3(-0.1, 0.75, -1.2), Vector3(0.85, 0.85, 0.25), Color(0.85, 0.08, 0.1), Color(0.05, 0.0, 0.0), Vector3.ZERO, false)
