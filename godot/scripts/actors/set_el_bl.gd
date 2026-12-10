extends RefCounted
## Elle modellenmiş setler, parti bl (kullanıcı 2026-12-10, Desktop/kiyafet/6173e22b...png):
## ss_taka_kosode: önü derin V açık beyaz kimono üst (çıplak göğüs, ensede yaka bandı, dirseğe inen geniş kol), altında bileğe dek koyu kol,
## dize inen lacivert bel örtüsü (üstte kıvrık kat), kalçada iki tur kalın mor burgu ip + sağ önde düğüm ve uyluğa sarkan iki ilmek,
## siyah bol pantolon, koyu baldırlık, siyah sandalet. Arka: kimono sırtı düz, ip ve bel örtüsü arkada da tam tur.
const P = preload("res://scripts/actors/set_el_e.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const T = preload("res://scripts/actors/set_el_t.gd")
const AA = preload("res://scripts/actors/set_el_aa.gd")
const AN = preload("res://scripts/actors/set_el_an.gd")
const AJ = preload("res://scripts/actors/set_el_aj.gd")
const NN = preload("res://scripts/actors/set_el_n.gd")

const DONE := ["ss_taka_kosode"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_taka_kosode": _taka(k)
	P._cur_leg = 0.58
	P._cur_long = false


static func _taka(k) -> void:
	var wh := Color(0.9, 0.89, 0.95)
	var wl := Color(0.72, 0.71, 0.8)
	var nv := Color(0.2, 0.2, 0.37)
	var rp := Color(0.55, 0.45, 0.78)
	var pn := Color(0.09, 0.09, 0.11)
	var gd := Color(0.17, 0.17, 0.2)
	var am := Color(0.12, 0.12, 0.17)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	# çıplak gövde: kimononun açık önünde göğüs ve karın görünür
	R._bare_torso(k, b, H - 0.03, true)
	# pantolon + baldırlık
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.6 if sd == "Left" else 1.9
		Q._baggy(k, le, pn, pn.darkened(0.1), 0.012, 0.02, kn + 0.12, sv)
		var s0: float = kn + 0.07
		P._lt(k, le, func(s, a): return 0.011 + 0.006 * smoothstep(s0 + 0.06, s0, float(s)) + 0.0012 * sin(float(a) * 3.0 + float(s) * 24.0),
			func(s, a, ins): return gd.darkened(0.3) if ins else gd.lightened(0.05 * maxf(0.0, cos(float(a)))), s0, 0.93, 16, 20, 0.02)
		P._lt(k, le, func(_s, _a): return 0.0185, func(_s, _a, ins): return gd.darkened(0.3) if ins else gd.darkened(0.1), s0, s0 + 0.016, 2, 20)
	# bel örtüsü: belden dize, sarılı; önde sol yanda bindirme kenarı; arkası tam tur
	var hem: float = KN + 0.01
	var y0: float = H + 0.12
	var sk := [P._kp(wa, y0, 0.03), P._kp(k.M(H + 0.03, 0.3), H + 0.03, 0.03), P._kp(hp, H - 0.04, 0.04), [H - 0.14, hp.x + 0.064, hp.y + 0.06, hp.z - 0.078], [hem, hp.x + 0.075, hp.y + 0.064, hp.z - 0.09]]
	var fam := func(p): return T._bsk(k, p, hem - 0.03)
	var sf := func(a: float, y: float) -> float:
		var t: float = clampf((H - y) / (H - hem), 0.0, 1.0)
		return t * (0.024 * sin(a * 6.0 + 0.4) + 0.012 * sin(a * 11.0 + 1.7)) + 0.004 * sin(a * 9.0 + y * 20.0) + 0.012 * smoothstep(0.5, 0.56, a) * (1.0 - smoothstep(1.4, 2.0, a))
	var hemf := func(a: float) -> float: return hem + 0.025 * sin(a + 0.4) + 0.01 * sin(a * 3.0 + 1.0)
	var sg0: Dictionary = P._cl(k, {"keys": sk, "ny": 36, "na": 112, "top": func(_a): return y0, "hem": func(a): return hemf.call(float(a)), "fold": func(a, y, _v): return sf.call(float(a), float(y)),
		"col": func(_a, y, _v): return nv.darkened(0.06 * smoothstep(H, hem, float(y))), "gain": 6.0, "th": 0.007, "inner": nv.darkened(0.4), "skin": fam})
	P._bd(k, AA._yl(sg0["hem"], 0.008), 0.004, 0.0018, nv.darkened(0.25), true, fam)
	Q._run(k, sk, sf, [Vector2(0.55, y0 - 0.03), Vector2(0.56, H - 0.1), Vector2(0.58, hem + 0.05)], 0.0035, 0.004, 0.0024, nv.lightened(0.05), fam, 12)
	P._sash(k, [P._kp(wa, y0 + 0.02, 0.034), P._kp(k.M(H + 0.03, 0.3), H + 0.03, 0.03)], H + 0.075, 0.028, 0.006, nv.lightened(0.04), 0.18)
	# kimono üst: önü derin V açık (boyunda yanlara açılır, belde sola bindirerek kapanır), bel örtüsünün içine sokulu
	var tk := [P._kp(nk, N + 0.012, 0.026), [N - 0.055, ch.x * 1.04, ch.y * 0.98, ch.z * 1.06], P._kp(ch, C - 0.03, 0.032), P._kp(wa, H + 0.12, 0.01), P._kp(k.M(H + 0.06, 0.3), H + 0.06, 0.012)]   # belde örtünün İÇİNDE kalır
	var gap := func(y: float) -> float: return lerpf(0.1, 0.62, smoothstep(H + 0.08, N - 0.01, y))
	var rf := func(v: float) -> Vector2:
		var y: float = lerpf(N + 0.012, H + 0.06, v)
		return Vector2(gap.call(y), TAU - float(gap.call(y)))
	var tf := func(a: float, y: float, _v: float) -> float:
		return 0.006 * sin(a * 6.0 + y * 15.0) + 0.004 * sin(a * 11.0 - y * 9.0) + 0.004 * smoothstep(C, H + 0.06, y) * (0.5 + 0.5 * sin(a * 7.0))
	var topf := func(a: float) -> float:
		var fr: float = absf(wrapf(a, -PI, PI))
		return N + 0.012 - 0.05 * smoothstep(1.6, 0.6, fr)
	var tg: Dictionary = P._cl(k, {"keys": tk, "ny": 36, "na": 96, "rng": rf, "top": topf, "hem": func(_a): return H + 0.06, "fold": tf,
		"col": func(a, y, _v): return wh.darkened(0.05 * smoothstep(C, H, float(y)) + 0.04 * maxf(0.0, -cos(float(a)))), "gain": 5.0, "th": 0.006, "inner": wl, "skin": tsk})
	# yaka: ön kenarlar boyunca kalın kat (kimono eri), ensede dik yaka
	AA._edge_band(k, tg["ea"], 0.026, 0.005, wh.darkened(0.06), tsk, 1.0)
	AA._edge_band(k, tg["eb"], 0.026, 0.005, wh.darkened(0.06), tsk, -1.0)
	var cg: Dictionary = AJ._stand(k, nk, 0.035, 0.9, wh.darkened(0.03), wl, 0.04, 0.012)
	for e2 in [cg["ea"], cg["eb"]]:
		P._cord(k, e2, 0.005, wh.darkened(0.08), false, func(p): return k.torso_skin(minf(p.y, N)))
	# sırt dikişi (arkada ortadan inen ince kat) + omuz dikişleri
	Q._run(k, tk, func(a, y): return tf.call(float(a), float(y), 0.0), [Vector2(PI, N - 0.01), Vector2(PI, H + 0.06)], 0.0018, 0.0022, 0.0012, wh.darkened(0.12), tsk, 16)
	# kollar: dirseğe inen geniş kimono kolu, altında bileğe dek koyu sıkı kol
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.3 if sd == "Left" else 2.8
		P._lt(k, ar, func(s, a): return 0.007 + 0.001 * sin(float(a) * 5.0 + float(s) * 30.0), func(_s, _a, ins): return am.darkened(0.3) if ins else am, 0.0, 0.95, 24, 20, 0.02)
		NN._bell(k, ar, wh, wl, 0.045, 0.52, wh.darkened(0.07), 0.018, sv)
	# shimenawa: kalçada iki tur (önden arkaya tam halka) + sağ önde düğüm ve uyluğa sarkan iki ilmek
	var R0 := 0.02
	for e in [[H - 0.015, 0.012], [H - 0.055, -0.008]]:
		AN._rope_ring(k, sk, sf, float(e[0]), float(e[1]), 0.006, R0, rp, fam)
	var ka: float = -0.5
	var ky: float = H - 0.04
	for e in [[H - 0.3, 0.19, ka - 0.08], [H - 0.2, 0.16, ka + 0.07]]:
		var yb: float = e[0]
		var pts := []
		var n := 30
		for i in n:
			var t := TAU * i / n
			var yc: float = (ky + yb) * 0.5
			var ry: float = (ky - yb) * 0.5
			var y: float = yc + ry * cos(t)
			var wv: float = float(e[1]) * sin(t) * (0.35 + 0.65 * smoothstep(ky, yc, y))
			pts.append(Q._spt(sk, sf, float(e[2]) + wv, y, 0.008 + R0 * 2.0)[0])
		T._twist(k, pts, true, R0 * 0.95, 12.0, rp, fam)
	# düğümden aşağı sarkan iki kısa uç
	for e in [[ka - 0.02, H - 0.36], [ka + 0.1, H - 0.33]]:
		var pts2 := []
		for i in 8:
			var y2: float = lerpf(ky - 0.02, float(e[1]), float(i) / 7.0)
			pts2.append(Q._spt(sk, sf, float(e[0]) + 0.02 * sin(float(i) * 0.8), y2, 0.008 + R0 * 2.0)[0])
		T._twist(k, pts2, false, R0 * 0.85, 6.0, rp, fam, 0.35)
	var kc: Array = Q._spt(sk, sf, ka, ky, 0.032)
	P._tb(k, [(kc[0] as Vector3) - Vector3(0, 0.024, 0), (kc[0] as Vector3), (kc[0] as Vector3) + Vector3(0, 0.024, 0)], func(s, a): return R0 * (1.6 + 0.5 * sin(float(s) * PI)) * (1.0 + 0.15 * cos(3.0 * float(a) + float(s) * 9.0)),
		func(_s, a, _p): return rp.darkened(0.25) if cos(3.0 * float(a)) < -0.4 else rp, func(_s, p): return fam.call(p), 14)
