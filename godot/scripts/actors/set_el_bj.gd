extends RefCounted
## Elle modellenmiş setler, parti bj: Desktop/kiyafet numaralı görseller (2026-12-10).
## ss_ao_choshan (2.png: Çin yakalı uzun petrol giysi, sağ yan yırtmaç), ss_kon_osode (3.png: geniş yenli lacivert cübbe + sargılı baldır),
## ss_murasaki_kaji (4.png: yakası dik açık mor kısa kollu ceket + siyah tişört + zeytin pantolon), ss_fuji_obi (5.png: kolsuz mor üst + lila
## bel bağı + lacivert kapri, kadın), ss_hai_kunoichi (6.png: dik yakalı kısa kollu gri-pembe üst + yırtmaçlı lacivert etek, kadın).
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const X = preload("res://scripts/actors/set_el_x.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const B = preload("res://scripts/actors/set_el_b.gd")
const G = preload("res://scripts/actors/set_el_g.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const AV = preload("res://scripts/actors/set_el_av.gd")
const BE = preload("res://scripts/actors/set_el_be.gd")
const BH = preload("res://scripts/actors/set_el_bh.gd")

const DONE := ["ss_ao_choshan", "ss_kon_osode", "ss_murasaki_kaji", "ss_fuji_obi", "ss_hai_kunoichi"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_ao_choshan": _choshan(k)
		"ss_kon_osode": _osode(k)
		"ss_murasaki_kaji": _kaji(k)
		"ss_fuji_obi": _fuji_obi(k)
		"ss_hai_kunoichi": _hai_ku(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Kolsuz dik yakalı gövde (kol oyuğu derin değil); döner {g, keys, ff}
static func _sleeveless(k, b: Dictionary, col: Color, hem: float) -> Dictionary:
	var N: float = k.N
	var C: float = k.C
	var H: float = k.H
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var hp: Vector3 = b["hp"]
	var tk := [P._kp(nk, N + 0.01, 0.018), [N - 0.055, ch.x * 0.98, ch.y * 0.96, ch.z * 1.03], P._kp(ch, C - 0.03, 0.012), P._kp(wa, H + 0.12, 0.016), P._kp(hp, hem, 0.026)]
	var ff := func(a: float, y: float) -> float:
		return 0.005 * sin(a * 7.0 + y * 9.0) * smoothstep(C - 0.04, H + 0.08, y) + 0.003 * sin(a * 4.0 + y * 18.0)
	var g: Dictionary = P._cl(k, {"keys": tk, "ny": 30, "na": 88, "top": func(a): return lerpf(N + 0.01, N - 0.07, smoothstep(0.72, 0.95, absf(sin(float(a))))), "hem": func(_a): return hem,
		"fold": func(a, y, _v): return ff.call(float(a), float(y)), "col": func(a, y, _v): return P._fs(col, ff.call(float(a), float(y)), 8.0), "gain": 8.0, "skin": func(p): return k.cloth_skin(p, hem)})
	return {"g": g, "keys": tk, "ff": ff}


# ------------------------------------------------------------------ Ao Chōshan (ref 2.png): baldıra inen petrol mavisi uzun giysi (Çin dik yakası, yakadan sağ koltuk
## altına kapanış + düğmeler, sağ yanda belden yırtmaç), bileğe inen kollar (koyu kol ağzı), siyah pantolon, siyah ayakkabı
static func _choshan(k) -> void:
	var te := Color(0.12, 0.33, 0.42)
	var bk := Color(0.12, 0.12, 0.13)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var sv: float = 1.1 if sd == "Left" else 2.4
		K._pant(k, le, bk, 0.012, 0.014, 0.97, sv)
		AV._shaft(k, le, 0.9, func(_s, _a): return bk.lightened(0.05), bk.lightened(0.1), 0.02, sv)
	var hem: float = lerpf(KN, F, 0.5)
	var keys := [P._kp(nk, N + 0.012, 0.028), [N - 0.055, ch.x * 1.0, ch.y * 0.95, ch.z * 1.05], P._kp(ch, C - 0.03, 0.03), P._kp(wa, H + 0.12, 0.04), P._kp(hp, H - 0.04, 0.045),
		[KN + 0.05, hp.x + 0.07, hp.y + 0.06, hp.z - 0.08], [hem, hp.x + 0.1, hp.y + 0.08, hp.z - 0.12]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H + 0.03 - y) / (H + 0.03 - hem), 0.0, 1.0)
		return pow(t, 0.9) * (0.02 * sin(a * 7.0 + 0.6) + 0.01 * sin(a * 13.0 + 1.9)) + (1.0 - t) * 0.005 * sin(a * 5.0 + y * 9.0) * smoothstep(N - 0.03, C - 0.05, y)
	var csk := func(p): return Q._csk(k, p, hem)
	var slit := func(v: float) -> float:
		var y: float = lerpf(N + 0.012, hem, v)
		return 0.004 + 0.3 * smoothstep(H + 0.02, H - 0.2, y)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 52, "na": 110, "rng": func(v): var gg: float = slit.call(float(v)); return Vector2(-PI * 0.5 + gg, PI * 1.5 - gg),
		"top": func(_a): return N + 0.012, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(te, ff.call(float(a), float(y)), 5.0), "gain": 5.0, "th": 0.006, "inner": te.darkened(0.3), "skin": csk})
	for ed in [g["ea"], g["eb"], g["hem"]]:
		P._bd(k, ed, 0.004, 0.002, te.lightened(0.15), false, csk, 0.0)
	Q._run(k, keys, ff, [Vector2(0.0, N + 0.0), Vector2(-0.4, N - 0.04), Vector2(-1.2, C + 0.02), Vector2(-1.5, H + 0.12)], 0.0035, 0.004, 0.0016, te.darkened(0.3), csk, 10)
	var tsk := func(p): return k.torso_skin(p.y)
	for e in [[-0.4, N - 0.04], [-1.05, C + 0.04], [-1.4, H + 0.16]]:
		var bt: Array = Q._spt(keys, ff, float(e[0]), float(e[1]), 0.01)
		P._boxr(k, bt[0], Vector3(0.012, 0, 0), Vector3(0, 0.004, 0), (bt[1] as Vector3) * 0.004, bk, tsk.call(bt[0]), 0.5)
	X._neck(k, b, te, 0.045, true)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, te, 0.95, 0.018, 0.012, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk.lightened(0.08), 0.86, 0.95, 5, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Kon Ōsode (ref 3.png): dizine inen lacivert cübbe (dik yüksek yaka, belden aşağı önü açık), gri
## obi üstünde mavi-gri ince kuşak, bileği aşan çok geniş yenler, koyu mor pantolon, baldırdan bileğe beyaz sargı, sandalet
static func _osode(k) -> void:
	var nv := Color(0.2, 0.24, 0.34)
	var ob := Color(0.3, 0.27, 0.25)
	var bl := Color(0.5, 0.56, 0.66)
	var pn := Color(0.24, 0.2, 0.26)
	var wh := Color(0.88, 0.87, 0.84)
	var KN: float = k.K
	var H: float = k.H
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, pn, 0.014, 0.02, kn + 0.24, 1.2 if sd == "Left" else 2.5)
		P._wraps(k, le, kn + 0.2, 0.95, 10, 0.008, 0.0125, wh, 0.016)
	var hem: float = KN - 0.04
	var j: Dictionary = BE._jacket(k, b, nv, hem, 0.07, H + 0.0)
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.002, nv.darkened(0.25), false, csk, 0.0)
	X._neck(k, b, nv, 0.09, false)
	var obk := [P._kp(wa, H + 0.12, 0.05), P._kp(wa, H + 0.0, 0.056)]
	P._sash(k, obk, H + 0.06, 0.05, 0.008, ob, 0.12)
	P._sash(k, obk, H + 0.06, 0.016, 0.014, bl, 0.0)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh := func(s: float, a: float) -> float:
			return 0.024 + 0.055 * smoothstep(0.1, 0.95, s) + 0.005 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return nv.darkened(0.35) if ins else P._fs(nv, 0.005 * P._lf(float(s), float(a), sv), 12.0), 0.0, 0.97, 30, 26, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.008, nv.darkened(0.35), 0.7, 0.97, 10, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Murasaki Kaji (ref 4.png): kalçaya inen önü açık koyu mor kısa kollu ceket (dik kalkık yaka),
## içte siyah tişört, zeytin yeşili pantolon, koyu konçlu sandalet
static func _kaji(k) -> void:
	var pu := Color(0.22, 0.18, 0.26)
	var bk := Color(0.1, 0.1, 0.11)
	var ol := Color(0.33, 0.37, 0.27)
	var bt := Color(0.18, 0.2, 0.28)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	K._seat(k, b, ol)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, ol, 0.016, 0.022, 0.9, sv)
		AV._shaft(k, le, 0.86, func(_s, _a): return bt, bt.lightened(0.1), 0.024, sv)
	# siyah tişört
	var ik := [P._kp(nk, N - 0.01, 0.012), [N - 0.055, ch.x * 0.98, ch.y * 0.97, ch.z * 1.04], P._kp(ch, C - 0.03, 0.016), P._kp(wa, H + 0.12, 0.02), P._kp(k.M(H - 0.04, 0.3), H - 0.04, 0.026)]
	P._cl(k, {"keys": ik, "ny": 26, "na": 72, "top": func(a): return lerpf(N - 0.05, N - 0.012, smoothstep(0.0, 1.0, absf(float(a)))), "hem": func(_a): return H - 0.04,
		"fold": func(a, y, _v): return 0.004 * sin(float(a) * 5.0 + float(y) * 12.0), "col": func(_a, _y, _v): return bk, "gain": 5.0, "th": 0.004, "skin": func(p): return k.cloth_skin(p, H - 0.04)})
	var hem: float = H - 0.06
	var j: Dictionary = BE._jacket(k, b, pu, hem, 0.02, N - 0.03)
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.009, 0.003, pu.lightened(0.06), false, csk, 0.0)
	var cg: Dictionary = X._neck(k, b, pu, 0.08, true)
	var _c = cg
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.4
		var sh: Callable = BE._sleeve(k, ar, pu, s1, 0.022, 0.016, sv)
		R._arm_skin(k, ar, s1 - 0.05)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return pu.darkened(0.3) if ins else pu.lightened(0.05), s1 - 0.04, s1 + 0.002, 3, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Fuji Obi (ref 5.png): kalçaya inen mor kolsuz üst (dik yaka, sağa kapanış), belde büyük lila bağ
## (önde düğüm + sarkan uçlar), lacivert diz altı pantolon, üst koldan ele lacivert kolluk, baldırda beyaz sargı, sağ uylukta kılıf. Kadın
static func _fuji_obi(k) -> void:
	var pu := Color(0.44, 0.38, 0.66)
	var li := Color(0.84, 0.76, 0.88)
	var nv := Color(0.2, 0.22, 0.36)
	var wh := Color(0.92, 0.91, 0.88)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, nv)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, nv, 0.012, 0.016, kn + 0.18, 1.0 if sd == "Left" else 2.3)
		P._wraps(k, le, kn + 0.16, 0.95, 10, 0.006, 0.0125, wh, 0.014)
		if sd == "Right":
			BH._holster(k, le, 0.03, wh, nv.darkened(0.2))
	var t: Dictionary = _sleeveless(k, b, pu, H - 0.05)
	var tsk := func(p): return k.torso_skin(p.y)
	Q._run(k, t["keys"], t["ff"], [Vector2(0.0, N + 0.0), Vector2(-0.35, N - 0.045), Vector2(-0.9, C - 0.02)], 0.003, 0.003, 0.0016, pu.darkened(0.35), tsk, 8)
	X._neck(k, b, pu, 0.05, true)
	# bel bağı
	var obk := [P._kp(wa, H + 0.13, 0.04), P._kp(wa, H - 0.02, 0.05)]
	P._sash(k, obk, H + 0.055, 0.075, 0.01, li, 0.2)
	var kc: Array = Q._spt(obk, Callable(), 0.25, H + 0.06, 0.03)
	var kx: Vector3 = Vector3(-(kc[1] as Vector3).z, 0, (kc[1] as Vector3).x).normalized()
	P._boxr(k, kc[0], kx * 0.026, Vector3(0, 0.028, 0), (kc[1] as Vector3) * 0.016, li.darkened(0.06), [["Hips", 1.0]], 0.5)
	B._tail(k, obk, 0.15, H + 0.04, H - 0.16, 0.02, 0.03, 0.006, 0.05, li, func(p): return k.cloth_skin(p, H - 0.16))
	B._tail(k, obk, 0.42, H + 0.04, H - 0.12, 0.03, 0.028, 0.006, 0.05, li.darkened(0.05), func(p): return k.cloth_skin(p, H - 0.12))
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		R._arm_skin(k, ar, 0.0)
		P._lt(k, ar, func(s, a): return 0.007 + 0.002 * P._lf(float(s), float(a), sv), func(_s, _a, ins): return nv.darkened(0.3) if ins else nv, 0.2, 0.97, 22, 22)
		P._lt(k, ar, func(_s, _a): return 0.01, func(_s, _a, ins): return nv.darkened(0.3) if ins else nv.lightened(0.08), 0.2, 0.23, 3, 22)
	P._cur_hem = H - 0.05
	var _u = [KN]


# ------------------------------------------------------------------ Hai Kunoichi (ref 6.png): kalçaya inen gri-pembe kısa kollu üst (dik yaka, önde koyu çapraz dikiş),
## belde gri sargı bant, diz üstü lacivert etek (sol yanda yırtmaç), ön kolda oluklu gri kolluk, siyah dizüstü çorap, koyu sandalet. Kadın
static func _hai_ku(k) -> void:
	var pk := Color(0.64, 0.56, 0.58)
	var gy := Color(0.72, 0.72, 0.74)
	var nv := Color(0.24, 0.24, 0.36)
	var bk := Color(0.16, 0.16, 0.18)
	var rb := Color(0.66, 0.68, 0.72)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var skc: Color = Q._skc(k)
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, 0.0, kn - 0.06, 14, 22)
		P._lt(k, le, func(_s, _a): return 0.006, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, kn - 0.08, 0.97, 22, 22)
		P._lt(k, le, func(_s, _a): return 0.0085, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk.lightened(0.06), kn - 0.08, kn - 0.06, 2, 22)
	var hem: float = H - 0.04
	var j: Dictionary = BE._jacket(k, b, pk, hem, 0.0)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.5, N - 0.02), Vector2(-0.2, C - 0.04)], 0.004, 0.004, 0.0016, pk.darkened(0.3), csk, 8)
	X._neck(k, b, pk, 0.05, true)
	var obk := [P._kp(wa, H + 0.1, 0.03), P._kp(wa, H + 0.0, 0.034)]
	P._sash(k, obk, H + 0.05, 0.03, 0.01, gy, 0.1)
	var fh: float = KN + 0.08
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	Z._iskirt(k, b, {"y0": H + 0.03, "hem": fh, "flare": 0.03, "amp": 0.01, "col": nv, "skin": esk, "belt": false, "ny": 26, "na": 90,
		"gap": func(v): var gg: float = 0.004 + 0.12 * smoothstep(0.35, 1.0, float(v)); return Vector2(PI * 0.5 + gg, PI * 2.5 - gg)})
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.4
		var sh: Callable = BE._sleeve(k, ar, pk, s1, 0.02, 0.01, sv)
		R._arm_skin(k, ar, s1 - 0.05)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return pk.darkened(0.3) if ins else pk.darkened(0.1), s1 - 0.03, s1 + 0.002, 3, 22)
		G._ribbed(k, ar, 0.6, 0.93, rb, 0.012, 12)
	P._cur_hem = fh
