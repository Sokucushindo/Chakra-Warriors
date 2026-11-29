extends RefCounted
## Jūbi — On Kuyruk ÜÇÜNCÜ FORM (insansı), ELLE MODELLENMİŞ (beast_el yöntemi: iskelet + derili tüpler). Kaynak:
## refs/jubi_forms/Juubi_NXB_3rd_form.png + kullanıcının Desktop/bukac.png. Okunan tasarım:
##  - dik iki ayaklı insansı gövde: geniş göğüs, dar bel, belirgin karın kasları; uzun ince bacaklar, uzun parmaklı ayak
##  - kollar çok uzun ve ince, eller diz hizasına iner; eller iri, uzun parmaklı
##  - baş küçük, uzun boyun; başın tepesinde diken tacı, yüzün ortasında TEK kırmızı Rinne-Sharingan göz, ağız ince yarık
##  - on kuyruk sırttan / kalçadan çıkar, uzun yuvarlak hortum gibi kıvrılır; HER KUYRUĞUN UCU AÇIK BİR EL
##  - renk: ilk formla aynı gri-bej deri (düz cel), seyrek koyu çizgi
const BE = preload("res://scripts/actors/beast_el.gd")
const J1 = preload("res://scripts/actors/beast_el_jubi.gd")

const C := Color(0.72, 0.66, 0.56)
const CD := Color(0.52, 0.46, 0.38)
const CL := Color(0.82, 0.77, 0.67)
const LINE := Color(0.32, 0.26, 0.21)
const CLAW := Color(0.86, 0.82, 0.72)


static func _g(x: float, s: float) -> float:
	return exp(-x * x / (s * s))


static func build(r: BeastRig, root: Node3D) -> void:
	r.quadruped = false
	r.upright = true
	var HP := Vector3(0, 8.0, 0.4)
	r.hips = r._pivot(root, HP, "kalca_kok")
	r._collider(r.hips, Vector3(0, 0.2, 0), Vector3(6.0, 3.4, 4.2))
	var CH := Vector3(0, 12.6, 0.0)
	r.chest = r._pivot(r.hips, CH - HP, "gogus")
	r._collider(r.chest, Vector3(0, 0.4, 0), Vector3(7.6, 5.6, 4.6))
	var HD := Vector3(0, 17.4, -0.8)
	r.head = r._pivot(r.chest, HD - CH, "bas")
	r._collider(r.head, Vector3(0, 0.6, 0), Vector3(2.6, 3.4, 2.8))
	# bacaklar: kalçadan dize, dizden ayağa (uzun, ince)
	var LG := {}
	for sx: float in [-1.0, 1.0]:
		var H := Vector3(1.7 * sx, 7.6, 0.4)
		var K := Vector3(2.3 * sx, 4.0, -0.6)
		var A := Vector3(2.6 * sx, 0.4, 0.4)
		var hi := r._pivot(r.hips, H - HP, "kalca")
		var kn := r._pivot(hi, K - H, "diz")
		r.legs.append({"hip": hi, "kn": kn, "side": sx, "front": false})
		LG[sx] = {"H": H, "K": K, "A": A, "hi": hi, "kn": kn}
	# kollar: omuz -> dirsek -> bilek (diz hizasına iner)
	var AR := {}
	for sx: float in [-1.0, 1.0]:
		var S := Vector3(3.8 * sx, 14.2, 0.0)
		var E := Vector3(5.6 * sx, 9.6, -0.6)
		var W := Vector3(6.4 * sx, 4.8, -1.6)
		var sh := r._pivot(r.chest, S - CH, "omuz")
		var el := r._pivot(sh, E - S, "dirsek")
		r.arms.append({"sh": sh, "el": el, "side": sx})
		AR[sx] = {"S": S, "E": E, "W": W, "sh": sh, "el": el}
	# on kuyruk: kalçanın arkasından yelpaze; uzun hortum, ucunda el
	var n := 8
	var tbase := r._pivot(r.hips, Vector3(0, 9.0, 1.8) - HP, "kuyruk_koku")
	r.tail_curl = 0.0
	var TL := []
	for ti in 10:
		var u := ti / 9.0
		var phi := deg_to_rad(lerpf(-75.0, 75.0, u))
		var length := 22.0 + 4.0 * fposmod(ti * 0.61, 1.0)
		var seg_len := length / n
		var pitch := -12.0 + 22.0 * fposmod(ti * 0.37, 1.0)   # yataya yakın çıkar, uca doğru kıvrılıp gövdeyi sarar (ref)
		var fan := r._pivot(tbase, Vector3(sin(phi) * 2.0, cos(phi) * 0.6, 0.4), "yelpaze")
		fan.rotation.z = -phi
		fan.rotation.y = phi * 1.1
		var troot := r._pivot(fan, Vector3.ZERO, "tail")
		troot.rotation = Vector3(deg_to_rad(pitch), 0, 0)
		var segs := []
		var parent: Node3D = troot
		for i in n:
			var piv := r._pivot(parent, Vector3(0, 0, seg_len) if i > 0 else Vector3.ZERO, "s%d" % i)
			segs.append(piv)
			parent = piv
		r.tails.append(segs)
		r.tail_cfg.append({"yaw": 0.0, "pitch": deg_to_rad(pitch), "amp": 0.09, "phase": randf() * TAU, "style": "fur", "root": troot,
			"s_amp": 0.75 + 0.2 * fposmod(ti * 0.53, 1.0), "s_yaw": (1.0 if ti % 2 == 0 else -1.0) * 0.35})
		TL.append([troot, segs, length, seg_len])
	r._weak(r.head, Vector3(0, 1.0, -1.2))
	# ---------------- iskelet + derili yüzey
	var be = BE.new()
	be.rig(r, root, [["bel", r.hips, r.chest, 0.5, Vector3(0, 10.4, 0.2)]])
	be.shade = func(c: Color, nrm: Vector3) -> Color: return c.lerp(Color(c.r * 0.72, c.g * 0.66, c.b * 0.66), smoothstep(0.2, 0.85, -nrm.y) * 0.75)
	_body(be, r, AR, LG)
	for sx: float in [-1.0, 1.0]:
		_leg(be, r, LG[sx], sx)
		_arm(be, r, AR[sx], sx)
	for e in TL:
		J1._tail(be, e[0], e[1], e[2], e[3], 0.2)
		_tail_hand(be, e[1], e[2], e[3])
	be.finish(BeastKurama.mat())
	_face(r, HD)


# gövde: kalça -> bel -> göğüs -> boyun, tek tüp (dar bel, geniş göğüs), karın kası çıkıntıları
static func _body(be, r: BeastRig, AR: Dictionary, LG: Dictionary) -> void:
	var tp := [Vector3(0, 6.6, 0.4), Vector3(0, 8.0, 0.4), Vector3(0, 9.6, 0.2), Vector3(0, 11.2, 0.0), Vector3(0, 12.8, 0.0), Vector3(0, 14.2, 0.1), Vector3(0, 15.2, -0.3), Vector3(0, 16.2, -0.6)]
	var tr := [Vector2(1.4, 1.2), Vector2(2.6, 1.9), Vector2(2.2, 1.6), Vector2(2.8, 1.9), Vector2(3.6, 2.2), Vector2(3.2, 2.0), Vector2(1.0, 1.0), Vector2(0.8, 0.8)]
	var anch := [[8.0, r.hips], [10.4, "bel"], [12.6, r.chest], [16.0, r.head]]
	var sk := func(_t: float, _a: float, p: Vector3) -> Array:
		var l: Array = BE.chain(p.y, anch)
		for sx: float in [-1.0, 1.0]:
			var g: Dictionary = AR[sx]
			var w := 0.5 * (1.0 - smoothstep(0.8, 2.4, p.distance_to(g["S"])))
			if w > 0.0:
				for e in l:
					e[1] = float(e[1]) * (1.0 - w)
				l.append([g["sh"], w])
			var gl: Dictionary = LG[sx]
			var wl := 0.5 * (1.0 - smoothstep(0.8, 2.2, p.distance_to(gl["H"])))
			if wl > 0.0:
				for e in l:
					e[1] = float(e[1]) * (1.0 - wl)
				l.append([gl["hi"], wl])
		return l
	var bump := func(t: float, a: float) -> float:
		var aw := wrapf(a, -PI, PI)
		var front := _g(absf(aw) - PI, 0.7)
		var abs_ := 0.05 * front * (_g(t - 0.3, 0.03) + _g(t - 0.38, 0.03) + _g(t - 0.46, 0.03)) * (0.6 + 0.4 * _g(absf(absf(aw) - PI) - 0.25, 0.18))
		var pec := 0.07 * _g(t - 0.6, 0.06) * _g(absf(aw) - 2.6, 0.45)
		return abs_ + pec
	var info: Dictionary = be.tube(tp, tr, func(_t, _a, _p): return C, sk, 64, 36, Vector3.FORWARD, true, true, bump)
	var lsk := func(_t, _a, p): return sk.call(0.0, 0.0, p)
	for q in [[0.25, 0.7, PI - 0.4], [0.25, 0.7, PI + 0.4], [0.3, 0.75, 0.0]]:
		var path := []
		for k in 6:
			path.append(Vector2(lerpf(float(q[0]), float(q[1]), k / 5.0), float(q[2]) + 0.05 * sin(k * 1.9)))
		be.band(info, path, func(u): return 0.04 * sin(clampf(u, 0.05, 0.95) * PI) + 0.008, LINE, lsk, 0.03)


static func _leg(be, r: BeastRig, g: Dictionary, sx: float) -> void:
	var H: Vector3 = g["H"]
	var K: Vector3 = g["K"]
	var A: Vector3 = g["A"]
	var pts := [H + Vector3(0, 0.6, 0), H.lerp(K, 0.5) + Vector3(0, 0, -0.2), K, K.lerp(A, 0.5) + Vector3(0, 0, 0.3), A]
	var rad := [Vector2(1.5, 1.5), Vector2(1.1, 1.15), Vector2(0.8, 0.85), Vector2(0.75, 0.8), Vector2(0.5, 0.5)]
	var hi: Node3D = g["hi"]
	var kn: Node3D = g["kn"]
	var sk := func(t: float, _a: float, _p: Vector3) -> Array: return BE.chain(t, [[0.42, hi], [0.58, kn]])
	be.tube(pts, rad, func(_t, _a, _p): return C, sk, 40, 20, Vector3.FORWARD, false, false)
	# ayak: uzun parmaklı, yere yayılır
	var fsk := [[kn, 1.0]]
	for f in 4:
		var fa := lerpf(-0.5, 0.5, f / 3.0) + 0.1 * sx
		var b0 := A + Vector3(0, -0.2, 0)
		var b1 := A + Vector3(sin(fa) * 1.0, -0.35, -cos(fa) * 1.4)
		var b2 := A + Vector3(sin(fa) * 1.6, -0.4, -cos(fa) * 2.4)
		be.tube([b0, b1, b2], [Vector2(0.32, 0.26), Vector2(0.22, 0.18), Vector2(0.1, 0.08)], func(_t, _a, _p): return C, func(_t, _a, _p): return fsk, 10, 10, Vector3.UP, false, true)


static func _arm(be, r: BeastRig, g: Dictionary, sx: float) -> void:
	var S: Vector3 = g["S"]
	var E: Vector3 = g["E"]
	var W: Vector3 = g["W"]
	var pts := [S + Vector3(-0.8 * sx, 0.3, 0), S, S.lerp(E, 0.5), E, E.lerp(W, 0.5), W]
	var rad := [Vector2(1.3, 1.3), Vector2(1.15, 1.15), Vector2(0.85, 0.85), Vector2(0.62, 0.62), Vector2(0.6, 0.6), Vector2(0.45, 0.45)]
	var sh: Node3D = g["sh"]
	var el: Node3D = g["el"]
	var sk := func(t: float, _a: float, _p: Vector3) -> Array: return BE.chain(t, [[0.1, r.chest], [0.2, sh], [0.55, sh], [0.66, el]])
	be.tube(pts, rad, func(_t, _a, _p): return C, sk, 44, 20, Vector3.UP, false, false)
	_hand(be, W, (W - E).normalized(), sx, [[el, 1.0]], 1.0)


## İri, uzun parmaklı el (kol ucu ve kuyruk ucu): avuç + beş boğumlu parmak + tırnak
static func _hand(be, W: Vector3, d: Vector3, sx: float, skin: Array, s: float) -> void:
	var up := Vector3.UP if absf(d.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
	var side := d.cross(up).normalized()
	var nrm := side.cross(d).normalized()
	var palm: Vector3 = W + d * 0.6 * s
	be.tube([W, palm, W + d * 1.3 * s], [Vector2(0.55, 0.32) * s, Vector2(0.85, 0.36) * s, Vector2(0.75, 0.3) * s], func(_t, _a, _p): return C, func(_t, _a, _p): return skin, 12, 14, nrm, true, true)
	for f in 5:
		var fu := lerpf(-1.0, 1.0, f / 4.0)
		var thumb := f == 0
		var base: Vector3 = W + d * (0.7 if thumb else 1.2) * s + side * fu * 0.65 * s * sx
		var fd: Vector3 = (d + side * fu * (0.6 if thumb else 0.15) * sx).normalized()
		var L := (1.3 if thumb else 2.0 - absf(fu - 0.2) * 0.4) * s
		var b1: Vector3 = base + fd * L * 0.45 - nrm * 0.15 * s
		var b2: Vector3 = base + fd * L - nrm * 0.45 * s
		be.tube([base, b1, b2], [Vector2(0.2, 0.18) * s, Vector2(0.17, 0.15) * s, Vector2(0.11, 0.1) * s], func(_t, _a, _p): return C, func(_t, _a, _p): return skin, 10, 10, nrm, false, true)
		be.claw(b2, (fd - nrm * 0.6).normalized(), 0.35 * s, 0.09 * s, CLAW, skin)


## Kuyruk ucundaki el: son eklemin ucunda, kuyruğun yönünde açık el
static func _tail_hand(be, segs: Array, length: float, seg_len: float) -> void:
	var X: Transform3D = be.rs(segs[0].get_parent())
	var tip := X * Vector3(0, 0, length - seg_len * 0.2)
	var dirv := (X.basis * Vector3(0, 0, 1)).normalized()
	_hand(be, tip, dirv, 1.0, [[segs[segs.size() - 1], 1.0]], 1.35)


## Yüz: küçük baş (uzun kafatası), tepede diken tacı, ortada tek Rinne-Sharingan göz, ince ağız yarığı
static func _face(r: BeastRig, HD: Vector3) -> void:
	var mb := MB.new()
	mb.add("sphere", Vector3(0, 0.6, -0.2), Vector3(2.2, 3.0, 2.4), C, Vector3.ZERO, 16)
	mb.add("box", Vector3(0, -0.4, -1.3), Vector3(0.9, 0.08, 0.1), Color(0.12, 0.08, 0.07))
	for k in 9:
		var a := lerpf(-1.3, 1.3, k / 8.0)
		var base := Vector3(sin(a) * 0.9, 1.9, cos(a) * 0.5 + 0.2)
		var dirv := Vector3(sin(a) * 0.5, 1.0, 0.25 + absf(sin(a)) * 0.2).normalized()
		BeastRig.claw(mb, base, dirv, 1.1 + 0.6 * (1.0 - absf(a) / 1.3), 0.22, CL)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build(BeastKurama.mat())
	r.head.add_child(mi)
	r._eye(r.head, Vector3(0, 0.75, -1.25), Vector3(0.75, 0.75, 0.25), Color(0.85, 0.08, 0.1), Color(0.05, 0.0, 0.0), Vector3.ZERO, false)
