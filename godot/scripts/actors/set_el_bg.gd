extends RefCounted
## Elle modellenmiş setler, parti bg: Desktop/kiyafet yeni nesil / iennidesign görselleri (2026-12-10).
## ss_midori_hanten (kagura_hiramekarei: dik yakalı yeşil kısa ceket + mor-beyaz çizgili iç gömlek), ss_akanawa_munaate (toroi: koyu üst,
## açık gri göğüslük, kırmızı ip atkı, kırmızı çizgili beyaz çizme), ss_fuji_zukin (yodo: lila kapüşonlu fermuarlı ceket + bordo tayt, kadın),
## ss_naname_munaate (yurui: göğüslük + belde verev koyu sargı bez + krem bol pantolon), ss_uzu_haori (isshiki_hyuuga: yakası ve eteği
## beyaz girdaplı uzun yeşil haori, beyaz kimono, lacivert obi, siyah çizme).
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const X = preload("res://scripts/actors/set_el_x.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const B = preload("res://scripts/actors/set_el_b.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const AV = preload("res://scripts/actors/set_el_av.gd")
const BE = preload("res://scripts/actors/set_el_be.gd")
const BF = preload("res://scripts/actors/set_el_bf.gd")

const DONE := ["ss_midori_hanten", "ss_akanawa_munaate", "ss_fuji_zukin", "ss_naname_munaate", "ss_uzu_haori"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_midori_hanten": _hanten(k)
		"ss_akanawa_munaate": _akanawa(k)
		"ss_fuji_zukin": _fuji(k)
		"ss_naname_munaate": _naname(k)
		"ss_uzu_haori": _uzu(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Göğüslük: üstün üstüne binen kolsuz kısa yelek (omuzda geniş askı, karında biter) + önde iki verev dikiş
static func _plate(k, b: Dictionary, col: Color, pad: float) -> void:
	var N: float = k.N
	var C: float = k.C
	var H: float = k.H
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var hem: float = lerpf(C, H, 0.55)
	var tk := [P._kp(nk, N + 0.0, pad), [N - 0.055, ch.x * 0.98 + pad, ch.y * 0.94 + pad, ch.z * 1.03 - pad], P._kp(ch, C - 0.03, pad + 0.004), P._kp(wa, hem, pad + 0.006)]
	var g: Dictionary = P._cl(k, {"keys": tk, "ny": 20, "na": 80, "top": func(a):
		var s: float = absf(sin(float(a)))
		return lerpf(N - 0.035 + 0.02 * smoothstep(1.6, 2.6, absf(float(a))), C + 0.0, smoothstep(0.72, 0.96, s)), "hem": func(_a): return hem,
		"fold": func(a, y, _v): return 0.002 * sin(float(a) * 5.0 + float(y) * 10.0), "col": func(_a, _y, _v): return col, "gain": 4.0, "th": 0.008, "inner": col.darkened(0.3),
		"skin": func(p): return k.torso_skin(p.y)})
	var tsk := func(p): return k.torso_skin(p.y)
	P._bd(k, g["top"], 0.004, 0.003, col.darkened(0.22), true, tsk)
	P._bd(k, g["hem"], 0.004, 0.003, col.darkened(0.22), true, tsk)
	Q._run(k, tk, Callable(), [Vector2(0.75, N - 0.05), Vector2(-0.2, hem + 0.01)], 0.0022, 0.009, 0.0014, col.darkened(0.3), tsk, 8)
	Q._run(k, tk, Callable(), [Vector2(-0.75, N - 0.05), Vector2(0.05, lerpf(N, hem, 0.62))], 0.0022, 0.009, 0.0014, col.darkened(0.3), tsk, 8)


## Kumaş üstüne sarmal girdap (Isshiki haori arması)
static func _swirl(k, keys: Array, ff: Callable, a: float, y: float, r: float, col: Color, skinf: Callable) -> void:
	var mp: Callable = Q._local(keys, ff, a, y)
	var pts := []
	var ou := []
	for i in 30:
		var t := float(i) / 29.0
		var th: float = t * TAU * 1.6
		var rr: float = r * (0.2 + 0.8 * t)
		var p: Vector3 = mp.call(cos(th) * rr, sin(th) * rr, 0.006)
		var p0: Vector3 = mp.call(cos(th) * rr, sin(th) * rr, -0.004)
		pts.append(p)
		ou.append((p - p0).normalized())
	k.strip(pts, ou, 0.0032, 0.0014, col, false, skinf)


# ------------------------------------------------------------------ Midori Hanten (ref kagura_hiramekarei): bele inen dik yakalı yeşil kısa ceket (önü açık),
## altında kalçaya inen mor-beyaz dikey çizgili gömlek, bileğe inen kollar; koyu zeytin bol pantolon, dizin altında sargı, sandalet
static func _hanten(k) -> void:
	var gn := Color(0.4, 0.52, 0.3)
	var st := Color(0.82, 0.8, 0.88)
	var pu := Color(0.5, 0.42, 0.6)
	var ol := Color(0.27, 0.27, 0.22)
	var wh := Color(0.88, 0.87, 0.84)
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
		var kn: float = le["kn"]
		K._pant(k, le, ol, 0.016, 0.028, 0.93, 1.3 if sd == "Left" else 2.4)
		P._wraps(k, le, kn + 0.04, kn + 0.16, 4, 0.034, 0.012, wh, 0.012)
	# çizgili iç gömlek
	var ik := [P._kp(nk, N - 0.01, 0.012), [N - 0.055, ch.x * 0.98, ch.y * 0.97, ch.z * 1.04], P._kp(ch, C - 0.03, 0.016), P._kp(wa, H + 0.12, 0.02), P._kp(k.M(H - 0.04, 0.3), H - 0.04, 0.026)]
	P._cl(k, {"keys": ik, "ny": 26, "na": 96, "top": func(_a): return N - 0.01, "hem": func(_a): return H - 0.04,
		"fold": func(a, y, _v): return 0.004 * sin(float(a) * 5.0 + float(y) * 12.0), "col": func(a, _y, _v): return pu if sin(float(a) * 16.0) > 0.45 else st,
		"gain": 5.0, "th": 0.004, "skin": func(p): return k.cloth_skin(p, H - 0.04)})
	# kısa ceket: önü açık, bele iner
	var hem: float = H + 0.03
	var j: Dictionary = BE._jacket(k, b, gn, hem, 0.0, N - 0.04)
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"], g["hem"]]:
		P._bd(k, ed, 0.005, 0.0025, gn.darkened(0.2), false, csk, 0.0)
	X._neck(k, b, gn, 0.07, false)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, gn, 0.9, 0.02, 0.014, sv)
		R._arm_skin(k, ar, 0.86)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return gn.darkened(0.3) if ins else gn.darkened(0.2), 0.87, 0.902, 3, 22)
	P._cur_hem = H - 0.04


# ------------------------------------------------------------------ Akanawa Muneate (ref toroi): kalçaya inen koyu gri uzun kollu üst, açık gri göğüslük,
## boyunda kırmızı ip atkı (önden sarkan iki uç), baldırda toplanan koyu bol pantolon, önünde üç kırmızı çizgili beyaz konçlu çizme
static func _akanawa(k) -> void:
	var dk := Color(0.22, 0.23, 0.25)
	var gy := Color(0.84, 0.84, 0.82)
	var rd := Color(0.6, 0.12, 0.12)
	var wh := Color(0.9, 0.9, 0.88)
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	K._seat(k, b, dk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		var s1: float = kn + 0.22
		var ad := func(s: float, a: float) -> float:
			return 0.02 + 0.02 * smoothstep(0.15, kn, s) * (1.0 - smoothstep(s1 - 0.06, s1, s)) + 0.006 * P._lf(s, a, sv)
		P._lt(k, le, ad, func(s, a, ins): return dk.darkened(0.35) if ins else P._fs(dk, 0.006 * P._lf(float(s), float(a), sv), 12.0), 0.0, s1, 30, 22, 0.03)
		AV._shaft(k, le, kn + 0.2, func(_s, a): return rd if absf(float(a)) < 0.5 and sin(float(a) * 19.0) > 0.2 else wh, wh.darkened(0.08), 0.02, sv)
	var j: Dictionary = BE._jacket(k, b, dk, H - 0.04, 0.02)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	_plate(k, b, gy, 0.05)
	BF._neck_roll(k, b, rd, 0.0, 0.05, 0.022, 9.0)
	for e in [[0.32, 0.03], [0.2, 0.0]]:
		B._tail(k, keys, float(e[0]), N - 0.03, lerpf(N, k.C, 0.6) + float(e[1]), 0.03, 0.016, 0.014, 0.05, rd, csk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		BE._sleeve(k, ar, dk, 0.93, 0.02, 0.01, sv)
	P._cur_hem = H - 0.04


# ------------------------------------------------------------------ Fuji Zukin (ref yodo): kalçaya inen lila fermuarlı ceket (göğüsten aşağı açık), sırta
## düşmüş kapüşon, dirseği geçen kollar; içte bordo dik yakalı üst, bordo tayt, baldırda beyaz sargı, sandalet. Kadın
static func _fuji(k) -> void:
	var li := Color(0.72, 0.68, 0.82)
	var bo := Color(0.42, 0.14, 0.17)
	var wh := Color(0.9, 0.9, 0.88)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	P._inner(k, b, func(_i, _j, _p): return bo, 0.006)
	K._seat(k, b, bo)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bo, 0.007, 0.003, 0.97, 1.0 if sd == "Left" else 2.2)
		P._wraps(k, le, kn + 0.12, kn + 0.34, 7, 0.012, 0.012, wh, 0.014)
	var hem: float = H - 0.07
	var j: Dictionary = BE._jacket(k, b, li, hem, 0.01, C + 0.04)
	var g: Dictionary = j["g"]
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.0025, li.darkened(0.3), false, csk, 0.0)
		P._bd(k, ed, 0.0018, 0.003, Color(0.25, 0.25, 0.28), false, csk, 0.0)
	P._bd(k, g["hem"], 0.006, 0.003, li.darkened(0.12), false, csk, 0.0)
	X._neck(k, b, bo, 0.035, false)
	AV._hood(k, b, keys, li, li.darkened(0.35))
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = float(ar["kn"]) + 0.1
		var sh: Callable = BE._sleeve(k, ar, li, s1, 0.018, 0.012, sv)
		R._arm_skin(k, ar, s1 - 0.05)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return li.darkened(0.3) if ins else li.darkened(0.12), s1 - 0.03, s1 + 0.002, 3, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Naname Muneate (ref yurui): koyu gri kısa kollu üst, açık gri göğüslük, belden dize inen
## önü verev açık koyu sargı bez, ön kolda beyaz sargı, bileğe inen krem bol pantolon, sandalet
static func _naname(k) -> void:
	var dk := Color(0.23, 0.24, 0.26)
	var gy := Color(0.82, 0.83, 0.82)
	var cr := Color(0.86, 0.85, 0.8)
	var wr := Color(0.9, 0.9, 0.87)
	var KN: float = k.K
	var H: float = k.H
	var b: Dictionary = P._base(k)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		K._pant(k, le, cr, 0.012, 0.03, 0.95, 1.2 if sd == "Left" else 2.6)
	var j: Dictionary = BE._jacket(k, b, dk, H - 0.03, 0.02)
	var csk: Callable = j["csk"]
	_plate(k, b, gy, 0.05)
	# verev sargı bez: önü sol yanda açık
	var fh: float = KN + 0.06
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.05, "hem": fh, "flare": 0.1, "amp": 0.02, "col": dk.darkened(0.15), "skin": esk, "belt": false, "ny": 30, "na": 100, "ease": 0.02,
		"gap": func(v): var gg: float = lerpf(0.05, 0.45, smoothstep(0.0, 1.0, float(v))); return Vector2(0.5 + gg, TAU + 0.5 - gg)})
	var eg: Dictionary = ek["g"]
	for ed in [eg["ea"], eg["eb"]]:
		P._cord(k, ed, 0.003, dk.darkened(0.3), false, esk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.4
		var sh: Callable = BE._sleeve(k, ar, dk, s1, 0.02, 0.012, sv)
		R._arm_skin(k, ar, s1 - 0.05)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return dk.darkened(0.3) if ins else dk.lightened(0.06), s1 - 0.03, s1 + 0.002, 3, 22)
		P._wraps(k, ar, 0.6, 0.93, 9, 0.004, 0.012, wr, 0.014)
	P._cur_hem = H - 0.03
	var _u = [csk]


# ------------------------------------------------------------------ Uzu Haori (ref isshiki_hyuuga): baldıra inen önü açık zeytin yeşili haori (koyu yaka bandı,
## yakada ve etekte beyaz girdap), içte sola bindirmeli beyaz kimono, lacivert obi, siyah bol pantolon, siyah konçlu çizme
static func _uzu(k) -> void:
	var ol := Color(0.33, 0.35, 0.24)
	var wh := Color(0.9, 0.9, 0.87)
	var nv := Color(0.16, 0.18, 0.27)
	var bk := Color(0.13, 0.13, 0.14)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.1 if sd == "Left" else 2.4
		K._pant(k, le, bk, 0.016, 0.03, kn + 0.24, sv)
		AV._shaft(k, le, kn + 0.18, func(_s, _a): return bk.lightened(0.05), bk.lightened(0.12), 0.024, sv)
	# beyaz kimono: sola bindirmeli yaka
	var kj: Dictionary = BE._jacket(k, b, wh, H - 0.06, 0.02)
	Q._run(k, kj["keys"], kj["ff"], [Vector2(0.4, N - 0.01), Vector2(0.12, C - 0.02), Vector2(-0.1, H + 0.1)], 0.012, 0.004, 0.003, wh.darkened(0.12), kj["csk"], 10)
	var obk := [P._kp(wa, H + 0.13, 0.05), P._kp(wa, H + 0.0, 0.056)]
	P._sash(k, obk, H + 0.07, 0.05, 0.008, nv, 0.12)
	# haori: yakadan önü açık, baldıra iner
	var hem: float = lerpf(KN, F, 0.35)
	var hp: Vector3 = b["hp"]
	var ch: Vector3 = b["ch"]
	var nk: Vector3 = b["nk"]
	var keys := [P._kp(nk, N + 0.012, 0.048), [N - 0.055, ch.x * 1.07, ch.y * 1.03, ch.z * 1.13], P._kp(ch, C - 0.03, 0.05), P._kp(wa, H + 0.12, 0.07), P._kp(hp, H - 0.04, 0.07),
		[KN + 0.05, hp.x + 0.09, hp.y + 0.075, hp.z - 0.1], [hem, hp.x + 0.12, hp.y + 0.09, hp.z - 0.13]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H + 0.03 - y) / (H + 0.03 - hem), 0.0, 1.0)
		return pow(t, 0.9) * (0.022 * sin(a * 7.0 + 0.6) + 0.011 * sin(a * 13.0 + 1.9)) + (1.0 - t) * 0.005 * sin(a * 5.0 + y * 9.0) * smoothstep(N - 0.03, C - 0.05, y)
	var csk := func(p): return Q._csk(k, p, hem)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 50, "na": 110, "rng": func(v): var e: float = lerpf(0.42, 0.62, float(v)); return Vector2(e, TAU - e),
		"top": func(_a): return N + 0.012, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(ol, ff.call(float(a), float(y)), 5.0), "gain": 5.0, "th": 0.006, "inner": ol.darkened(0.3), "skin": csk})
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.014, 0.003, ol.darkened(0.25), false, csk, 0.0)
	var hm := []
	for p in g["hem"]:
		hm.append((p as Vector3) + Vector3(0, 0.012, 0))
	P._bd(k, hm, 0.003, 0.0016, ol.darkened(0.2), false, csk)
	# girdaplar: göğüste ikişer, etek önünde üçer
	for sg in [1.0, -1.0]:
		for e in [[0.56, N - 0.075], [0.56, C - 0.0]]:
			_swirl(k, keys, ff, sg * float(e[0]), float(e[1]), 0.016, wh, csk)
		for e2 in [[0.78, hem + 0.07], [0.98, hem + 0.07], [1.18, hem + 0.07]]:
			_swirl(k, keys, ff, sg * float(e2[0]), float(e2[1]), 0.018, wh, csk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh := func(s: float, a: float) -> float:
			return 0.024 + 0.04 * smoothstep(0.1, 0.95, s) + 0.005 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return ol.darkened(0.35) if ins else P._fs(ol, 0.005 * P._lf(float(s), float(a), sv), 12.0), 0.0, 0.95, 30, 26, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.008, wh.darkened(0.05), 0.7, 0.95, 10, 22)
	P._cur_hem = hem
