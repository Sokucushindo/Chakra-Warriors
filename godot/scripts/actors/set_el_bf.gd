extends RefCounted
## Elle modellenmiş setler, parti bf: Desktop/kiyafet Edo Tensei kartları (2026-12-10).
## ss_kon_kosode (izuna_uchiha: lacivert kosode + ip kuşak + sargılı baldır), ss_kanazuchi_maedare (jinin_akebino: mor üst, kalın beyaz
## boyun sargısı, dizi geçen gri ön peş, oluklu kolluk + baldırlık), ss_shima_haori (jinpachi_munashi: dize inen çizgili bej haori),
## ss_kuro_sodenashi (kushimaru_kuriarare: siyah kolsuz dik boyunlu üst + beyaz boyunluk), ss_shiro_daikoto (fuguki_suikazan: dize
## inen bol beyaz kolsuz palto + kalın krem atkı).
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const X = preload("res://scripts/actors/set_el_x.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const B = preload("res://scripts/actors/set_el_b.gd")
const G = preload("res://scripts/actors/set_el_g.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const BE = preload("res://scripts/actors/set_el_be.gd")

const DONE := ["ss_kon_kosode", "ss_kanazuchi_maedare", "ss_shima_haori", "ss_kuro_sodenashi", "ss_shiro_daikoto"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_kon_kosode": _kosode(k)
		"ss_kanazuchi_maedare": _kanazuchi(k)
		"ss_shima_haori": _shima(k)
		"ss_kuro_sodenashi": _sodenashi(k)
		"ss_shiro_daikoto": _daikoto(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Boyunda kalın sargı halkası (atkı / boyunluk); dy yukarı kayma, R kalınlık
static func _neck_roll(k, b: Dictionary, col: Color, dy: float, pad: float, R: float, turns := 5.0) -> void:
	var nk: Vector3 = b["nk"]
	var N: float = k.N
	var r1 := []
	for i in 48:
		var a := TAU * i / 48.0 - PI
		var q: Vector2 = SE.El.sup(a, nk.x + pad, nk.y + pad * 0.9, nk.z - pad)
		r1.append(Vector3(q.x, N + dy + 0.008 * cos(a), q.y))
	P._tb(k, r1, func(s, a): return R * (1.0 + 0.1 * sin(float(s) * TAU * turns + float(a) * 2.0)), func(s, a, _p):
		return col.darkened(0.14) if sin(float(s) * TAU * turns + float(a) * 2.0) < -0.5 else col, func(_s, _p): return [["UpperChest", 0.55], ["Neck", 0.45]], 14, true)


## Kiri tipi oluklu baldırlık + üstünde sargı kenarı
static func _shin(k, le: Dictionary, col: Color, s0: float) -> void:
	G._ribbed(k, le, s0, 0.97, col, 0.024, 12)


# ------------------------------------------------------------------ Kon Kosode (ref izuna_uchiha): uyluk ortasına inen lacivert kosode, sola bindirmeli
## koyu yaka bandı, belden aşağı önü açılır; kahve obi üstünde açık gri ip kuşak (iki tur + düğüm), bileğe genişleyen uzun kollar; diz altında
## biten koyu mor-gri bol pantolon, baldırdan bileğe beyaz sargı, sandalet
static func _kosode(k) -> void:
	var nv := Color(0.16, 0.19, 0.3)
	var pn := Color(0.27, 0.23, 0.29)
	var ob := Color(0.33, 0.25, 0.2)
	var rp := Color(0.8, 0.78, 0.72)
	var wh := Color(0.88, 0.87, 0.84)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.6
		K._pant(k, le, pn, 0.014, 0.024, kn + 0.2, sv)
		P._wraps(k, le, kn + 0.16, 0.95, 11, 0.008, 0.0125, wh, 0.016)
	var hem: float = lerpf(H, KN, 0.5)
	var j: Dictionary = BE._jacket(k, b, nv, hem, 0.05, H + 0.02)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	var g: Dictionary = j["g"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.002, nv.darkened(0.25), false, csk, 0.0)
	# yaka bandı: boynun sağından sola bindirerek obiye iner
	Q._run(k, keys, j["ff"], [Vector2(0.55, N + 0.0), Vector2(0.2, C + 0.03), Vector2(-0.12, H + 0.1)], 0.012, 0.004, 0.003, nv.darkened(0.35), csk, 10)
	Q._run(k, keys, j["ff"], [Vector2(-0.55, N + 0.0), Vector2(-0.4, C + 0.06)], 0.012, 0.0035, 0.003, nv.darkened(0.35), csk, 6)
	# obi + ip kuşak
	var obk := [P._kp(wa, H + 0.12, 0.05), P._kp(wa, H + 0.0, 0.056)]
	P._sash(k, obk, H + 0.06, 0.04, 0.008, ob, 0.12)
	for e in [[H + 0.075, 0.068], [H + 0.045, 0.072]]:
		P._cord(k, P._ring_pts(obk, float(e[0]), float(e[1]) - 0.05, 60), 0.0055, rp, true, csk, 3.0, 6)
	var kc: Array = Q._spt(obk, Callable(), -0.5, H + 0.06, 0.03)
	var hb := [["Hips", 1.0]]
	P._boxr(k, kc[0], Vector3(0.012, 0, 0), Vector3(0, 0.012, 0), (kc[1] as Vector3) * 0.01, rp.darkened(0.05), hb, 0.6)
	for sg in [1.0, -1.0]:
		var tl := []
		for i in 7:
			var t := float(i) / 6.0
			tl.append((kc[0] as Vector3) + Vector3(sg * lerpf(0.004, 0.02, t), -lerpf(0.01, 0.11, t), 0) + (kc[1] as Vector3) * (0.012 + 0.012 * t))
		P._tb(k, tl, func(_s, _a): return 0.005, func(_s, _a, _p): return rp, func(_s, p): return csk.call(p), 8)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, nv, 0.95, 0.02, 0.03, sv)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.005, nv.darkened(0.3), 0.7, 0.95, 10, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Kanazuchi Maedare (ref jinin_akebino): kalçaya inen uzun kollu mor üst, boyunda kat kat
## kalın beyaz sargı, belden dizi geçen açık gri ön peş (koyu kuşak), ön kolda oluklu gri kolluk, siyah pantolon, oluklu gri baldırlık, sandalet
static func _kanazuchi(k) -> void:
	var pu := Color(0.3, 0.25, 0.36)
	var wh := Color(0.92, 0.91, 0.88)
	var gy := Color(0.66, 0.66, 0.68)
	var rb := Color(0.5, 0.52, 0.6)
	var bk := Color(0.12, 0.12, 0.13)
	var KN: float = k.K
	var H: float = k.H
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bk, 0.014, 0.02, kn + 0.2, 1.0 if sd == "Left" else 2.4)
		_shin(k, le, rb, kn + 0.14)
	var j: Dictionary = BE._jacket(k, b, pu, H - 0.04, 0.0)
	var csk: Callable = j["csk"]
	_neck_roll(k, b, wh, -0.01, 0.06, 0.03)
	_neck_roll(k, b, wh, 0.03, 0.035, 0.024, 4.0)
	# ön peş: yalnız önde, dizin altına iner
	var fh: float = KN - 0.12
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.06, "hem": fh, "flare": 0.05, "amp": 0.012, "col": gy, "skin": esk, "belt": false, "ny": 30, "na": 90,
		"gap": func(_v): return Vector2(-1.35, 1.35)})
	var eg: Dictionary = ek["g"]
	for ed in [eg["ea"], eg["eb"]]:
		P._cord(k, ed, 0.003, gy.darkened(0.15), false, esk)
	var obk := [P._kp(wa, H + 0.11, 0.05), P._kp(wa, H + 0.01, 0.054)]
	P._sash(k, obk, H + 0.06, 0.036, 0.008, pu.darkened(0.35), 0.12)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		BE._sleeve(k, ar, pu, 0.94, 0.016, 0.008, sv)
		G._ribbed(k, ar, 0.58, 0.95, rb, 0.03, 12)
	P._cur_hem = H - 0.04
	var _u = [csk]


# ------------------------------------------------------------------ Shima Haori (ref jinpachi_munashi): dize inen ince dikey çizgili bej-kahve haori, belden
## aşağı önü açık, bileği aşan bol kollar, boyunda beyaz dik boyunluk; siyah pantolon, oluklu gri baldırlık, sandalet
static func _shima(k) -> void:
	var be := Color(0.55, 0.5, 0.38)
	var wh := Color(0.9, 0.89, 0.86)
	var rb := Color(0.5, 0.52, 0.6)
	var bk := Color(0.13, 0.13, 0.14)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	P._inner(k, b, func(_i, _j, _p): return bk, 0.006)
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bk, 0.014, 0.024, kn + 0.2, 1.1 if sd == "Left" else 2.2)
		_shin(k, le, rb, kn + 0.12)
	var stripe := func(a: float, y: float, f: float) -> Color:
		var c: Color = P._fs(be, f, 6.0)
		var st: float = sin(a * 18.0)
		return c.darkened(0.22 * smoothstep(0.55, 0.8, st))
	var hem: float = KN - 0.01
	var j: Dictionary = BE._jacket(k, b, be, hem, 0.07, H + 0.04, stripe)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	var g: Dictionary = j["g"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.002, be.darkened(0.2), false, csk, 0.0)
	Q._run(k, keys, j["ff"], [Vector2(0.45, N + 0.0), Vector2(0.15, C + 0.03), Vector2(-0.05, H + 0.06)], 0.008, 0.004, 0.0025, be.darkened(0.12), csk, 10)
	X._neck(k, b, wh, 0.05, false)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh := func(s: float, a: float) -> float:
			return 0.02 + 0.04 * smoothstep(0.1, 1.0, s) + 0.005 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return be.darkened(0.35) if ins else stripe.call(float(a) * 0.5, float(s), 0.005 * P._lf(float(s), float(a), sv)), 0.0, 1.0, 30, 26, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.006, be.darkened(0.35), 0.7, 1.0, 10, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Kuro Sodenashi (ref kushimaru_kuriarare): kalçaya inen siyah kolsuz üst, dik boyun,
## boyunda beyaz sargı, ön kolda koyu gri parmaksız kolluk, diz altına inen siyah pantolon, oluklu gri baldırlık, sandalet
static func _sodenashi(k) -> void:
	var bk := Color(0.1, 0.1, 0.11)
	var wh := Color(0.92, 0.91, 0.88)
	var gy := Color(0.3, 0.31, 0.34)
	var rb := Color(0.5, 0.52, 0.6)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var hp: Vector3 = b["hp"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bk, 0.012, 0.018, kn + 0.18, 1.0 if sd == "Left" else 2.3)
		_shin(k, le, rb, kn + 0.12)
	# kolsuz üst: derin kol oyuğu, kalçaya iner
	var hem: float = H - 0.05
	var tk := [P._kp(nk, N + 0.01, 0.02), [N - 0.055, ch.x * 0.98, ch.y * 0.94, ch.z * 1.03], P._kp(ch, C - 0.03, 0.014), P._kp(wa, H + 0.12, 0.018), P._kp(hp, hem, 0.03)]
	var ff := func(a: float, y: float) -> float:
		return 0.006 * sin(a * 7.0 + y * 9.0) * smoothstep(C - 0.04, H + 0.08, y) + 0.003 * sin(a * 4.0 + y * 18.0)
	var g: Dictionary = P._cl(k, {"keys": tk, "ny": 30, "na": 88, "top": func(a): return lerpf(N + 0.01, N - 0.07, smoothstep(0.7, 0.95, absf(sin(float(a))))), "hem": func(_a): return hem,
		"fold": func(a, y, _v): return ff.call(float(a), float(y)), "col": func(a, y, _v): return P._fs(bk, ff.call(float(a), float(y)), 9.0), "gain": 9.0, "skin": func(p): return k.cloth_skin(p, hem)})
	P._bd(k, g["top"], 0.004, 0.002, bk.lightened(0.1), true)
	X._neck(k, b, bk, 0.06, false)
	_neck_roll(k, b, wh, 0.0, 0.05, 0.022, 3.0)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		R._arm_skin(k, ar, 0.0)
		var gf := func(s: float, a: float) -> float: return 0.008 + 0.003 * P._lf(s, a, sv)
		P._lt(k, ar, gf, func(s, a, ins): return gy.darkened(0.35) if ins else P._fs(gy, 0.003 * P._lf(float(s), float(a), sv), 14.0), 0.52, 0.97, 18, 22)
		P._lt(k, ar, func(s, a): return float(gf.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return gy.darkened(0.3) if ins else gy.darkened(0.15), 0.52, 0.55, 3, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Shiro Daikōto (ref fuguki_suikazan): dize inen bol beyaz kolsuz palto (önde dikiş, kenar
## biye), altında dirseğe inen siyah kısa kol, ön kolda oluklu gri kolluk, boynu saran kalın krem atkı + önden sarkan uç; çizgili koyu gri bol
## pantolon, bilekte beyaz sargı, sandalet
static func _daikoto(k) -> void:
	var wh := Color(0.9, 0.9, 0.88)
	var cr := Color(0.9, 0.87, 0.74)
	var bk := Color(0.12, 0.12, 0.13)
	var pn := Color(0.24, 0.24, 0.26)
	var rb := Color(0.5, 0.52, 0.6)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	P._inner(k, b, func(_i, _j, _p): return bk, 0.006)
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.1 if sd == "Left" else 2.5
		var s1: float = 0.88
		var ad := func(s: float, a: float) -> float:
			return 0.018 + 0.026 * smoothstep(0.15, kn + 0.1, s) * (1.0 - smoothstep(s1 - 0.1, s1, s)) + 0.006 * P._lf(s, a, sv)
		P._lt(k, le, ad, func(s, a, ins):
			if ins:
				return pn.darkened(0.35)
			var c: Color = P._fs(pn, 0.006 * P._lf(float(s), float(a), sv), 12.0)
			return c.darkened(0.25) if sin(float(a) * 9.0) > 0.75 else c, 0.0, s1, 30, 26, 0.03)
		P._wraps(k, le, s1 - 0.02, 0.96, 5, 0.006, 0.012, wh, 0.012)
	var hem: float = KN - 0.02
	var j: Dictionary = BE._jacket(k, b, wh, hem, 0.1)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N - 0.02), Vector2(0.0, hem + 0.02)], 0.003, 0.003, 0.0016, wh.darkened(0.2), csk, 14)
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.01, 0))
	P._bd(k, hm, 0.004, 0.002, wh.darkened(0.14), false, csk)
	_neck_roll(k, b, cr, -0.015, 0.075, 0.036)
	_neck_roll(k, b, cr, 0.035, 0.05, 0.03, 4.0)
	B._tail(k, keys, -0.25, N - 0.03, lerpf(N, k.C, 0.1) - 0.2, 0.06, 0.03, 0.006, 0.05, cr, csk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var en: float = ar["kn"]
		# kolsuz palto: kol oyuğu biyesi
		P._armhole(k, ar, 0.03, 0.03, 0.008, wh.darkened(0.08))
		BE._sleeve(k, ar, bk, en + 0.04, 0.016, 0.01, sv)
		R._arm_skin(k, ar, en)
		G._ribbed(k, ar, 0.56, 0.95, rb, 0.012, 12)
	P._cur_hem = hem
