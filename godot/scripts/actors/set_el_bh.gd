extends RefCounted
## Elle modellenmiş setler, parti bh: Desktop/kiyafet iennidesign + "12 years later" sayfaları (2026-12-10).
## ss_kuro_akamaki (naruto_uzumaki_red_hair: siyah fermuarlı ceket, uzun kırmızı atkı + kuşak), ss_kochu_paka (shibi_aburame: bej yüksek yakalı
## parka, mor etek bandı, zeytin pantolon), ss_hai_jaketto (kira_hatake: koyu gri ceket + siyah boğazlı üst + lavanta kot + diz çizmesi, kadın),
## ss_fuji_hansode (noe_uchiha: lila kısa kollu gömlek siyah uzun kollunun üstünde + çapraz çanta), ss_sumire_koshimaki (inori_yamanaka:
## kısa mor ceket + kırmızı kayışlar + önü açık uzun etek, kadın), ss_aburame_naga (urume_aburame: katlı dev yakalı uzun yeşil palto, kadın).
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

const DONE := ["ss_kuro_akamaki", "ss_kochu_paka", "ss_hai_jaketto", "ss_fuji_hansode", "ss_sumire_koshimaki", "ss_aburame_naga"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_kuro_akamaki": _akamaki(k)
		"ss_kochu_paka": _kochu(k)
		"ss_hai_jaketto": _hai(k)
		"ss_fuji_hansode": _hansode(k)
		"ss_sumire_koshimaki": _sumire(k)
		"ss_aburame_naga": _naga(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Sağ uylukta kunai kılıfı: iki açık bant + dış yanda kutu kılıf
static func _holster(k, le: Dictionary, add: float, band: Color, box: Color) -> void:
	var kn: float = le["kn"]
	for s2: float in [kn * 0.42, kn * 0.56]:
		k.wrap_turn(P._lp(le, s2), P._ld(le, s2), P._lr(le, s2) + add, 0.012, 0.0, band, P._lskin(le, s2))
	var c: Vector3 = P._lp(le, kn * 0.52)
	var ox: Vector3 = Vector3(signf(c.x), 0, 0)
	var r: float = P._lr(le, kn * 0.52) + add + 0.016
	P._boxr(k, c + ox * r, Vector3(0, 0, 0.02), Vector3(0, 0.05, 0), ox * 0.014, box, P._lskin(le, kn * 0.52), 0.3)


## Soldan sağa gövdeyi çaprazlayan kayış (önde ve arkada) + sağ kalçada çanta
static func _sling(k, keys: Array, ff: Callable, csk: Callable, col: Color, bag: Color) -> void:
	var N: float = k.N
	var C: float = k.C
	var H: float = k.H
	Q._run(k, keys, ff, [Vector2(0.95, N - 0.01), Vector2(-0.3, lerpf(C, H, 0.5)), Vector2(-1.45, H - 0.01)], 0.016, 0.01, 0.004, col, csk, 10)
	Q._run(k, keys, ff, [Vector2(2.2, N - 0.01), Vector2(-2.8, lerpf(C, H, 0.5)), Vector2(-1.65, H - 0.01)], 0.016, 0.01, 0.004, col, csk, 10)
	var e: Array = Q._spt(keys, ff, -1.55, H - 0.06, 0.05)
	var o: Vector3 = e[1]
	var ux: Vector3 = Vector3(-o.z, 0, o.x).normalized()
	P._boxr(k, e[0], ux * 0.06, Vector3(0, 0.06, 0), o * 0.025, bag, [["Hips", 1.0]], 0.3)
	P._boxr(k, (e[0] as Vector3) + Vector3(0, 0.035, 0) + o * 0.012, ux * 0.062, Vector3(0, 0.03, 0), o * 0.02, bag.darkened(0.1), [["Hips", 1.0]], 0.3)


# ------------------------------------------------------------------ Kuro Akamaki (ref naruto_uzumaki_red_hair): kalçaya inen siyah fermuarlı ceket (dik boyun),
## belde geniş kırmızı kuşak, boynu saran uzun kırmızı atkı (önden dizine, arkadan sarkan uç), siyah pantolon, sağ uylukta kılıf + beyaz bantlar,
## konçlu siyah sandalet-çizme
static func _akamaki(k) -> void:
	var bk := Color(0.13, 0.12, 0.12)
	var rd := Color(0.55, 0.12, 0.12)
	var wh := Color(0.88, 0.88, 0.86)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, bk, 0.014, 0.022, 0.9, sv)
		AV._shaft(k, le, kn + 0.28, func(_s, _a): return bk.lightened(0.04), bk.lightened(0.1), 0.022, sv)
		if sd == "Right":
			_holster(k, le, 0.03, wh, bk.lightened(0.06))
	var hem: float = H - 0.06
	var j: Dictionary = BE._jacket(k, b, bk, hem, 0.02)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.02)], 0.003, 0.003, 0.0016, Color(0.55, 0.55, 0.55), csk, 12)
	X._neck(k, b, bk, 0.05, true)
	var obk := [P._kp(wa, H + 0.13, 0.04), P._kp(wa, H + 0.0, 0.046)]
	P._sash(k, obk, H + 0.065, 0.05, 0.006, rd, 0.1)
	BF._neck_roll(k, b, rd, 0.01, 0.06, 0.03, 4.0)
	B._tail(k, keys, 0.42, N - 0.03, KN - 0.04, 0.03, 0.026, 0.006, 0.04, rd, csk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, bk, 0.94, 0.02, 0.01, sv)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.005, bk.darkened(0.3), 0.75, 0.94, 8, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Kōchū Pāka (ref shibi_aburame beetle style): uyluğa inen bej parka (çeneyi örten yüksek fermuarlı
## yaka, önde fermuar + iki kayış tokası, etekte koyu mor bant), sol omuzdan çapraz kahve kayış, zeytin bol pantolon, sağ uylukta kılıf + beyaz
## bantlar, bilekte beyaz sargı
static func _kochu(k) -> void:
	var bj := Color(0.78, 0.71, 0.6)
	var pu := Color(0.36, 0.3, 0.36)
	var ol := Color(0.4, 0.4, 0.25)
	var br := Color(0.42, 0.32, 0.22)
	var wh := Color(0.9, 0.9, 0.87)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	K._seat(k, b, ol)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, ol, 0.018, 0.03, 0.86, sv)
		P._wraps(k, le, 0.84, 0.95, 5, 0.006, 0.012, wh, 0.012)
		if sd == "Right":
			_holster(k, le, 0.04, wh, Color(0.25, 0.25, 0.27))
	var hem: float = lerpf(H, KN, 0.38)
	var j: Dictionary = BE._jacket(k, b, bj, hem, 0.04)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.03)], 0.003, 0.003, 0.0016, bj.darkened(0.3), csk, 14)
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.022, 0))
	P._bd(k, hm, 0.02, 0.004, pu, false, csk)
	for sg in [1.0, -1.0]:
		var e: Array = Q._spt(keys, j["ff"], sg * 0.22, H + 0.02, 0.012)
		P._boxr(k, e[0], Vector3(0.008, 0, 0), Vector3(0, 0.03, 0), (e[1] as Vector3) * 0.006, bj.darkened(0.25), [["Hips", 1.0]], 0.3)
	X._neck(k, b, bj, 0.12, true)
	Q._run(k, keys, j["ff"], [Vector2(0.95, N - 0.01), Vector2(0.3, C + 0.0), Vector2(-0.7, H + 0.08)], 0.012, 0.008, 0.003, br, csk, 10)
	Q._run(k, keys, j["ff"], [Vector2(2.2, N - 0.01), Vector2(2.9, C + 0.0), Vector2(-2.4, H + 0.08)], 0.012, 0.008, 0.003, br, csk, 10)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, bj, 0.93, 0.022, 0.014, sv)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.005, bj.darkened(0.3), 0.75, 0.93, 8, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Hai Jaketto (ref kira_hatake 12 years later): kalçaya inen koyu gri ceket (dik yaka, önü
## açık, iki cep), içte siyah boğazlı üst, mor kemer + toka, lavanta kot (dikiş çizgileri), sağ uylukta kılıf + beyaz bantlar, siyah diz çizmesi. Kadın
static func _hai(k) -> void:
	var gy := Color(0.24, 0.24, 0.26)
	var bk := Color(0.1, 0.1, 0.11)
	var jn := Color(0.66, 0.67, 0.84)
	var pu := Color(0.32, 0.27, 0.38)
	var wh := Color(0.9, 0.9, 0.88)
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	P._inner(k, b, func(_i, _j, _p): return bk, 0.006)
	K._seat(k, b, jn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.0 if sd == "Left" else 2.2
		K._pant(k, le, jn, 0.01, 0.008, kn + 0.08, sv)
		AV._shaft(k, le, kn - 0.04, func(_s, _a): return bk.lightened(0.03), bk.lightened(0.1), 0.02, sv)
		if sd == "Right":
			_holster(k, le, 0.022, wh, Color(0.2, 0.24, 0.36))
	X._neck(k, b, bk, 0.07, false)
	var obk := [P._kp(wa, H + 0.08, 0.026), P._kp(wa, H - 0.0, 0.03)]
	P._sash(k, obk, H + 0.04, 0.02, 0.004, pu, 0.0)
	var bc: Array = Q._spt(obk, Callable(), 0.0, H + 0.04, 0.02)
	Q._buckle(k, bc[0], bc[1], 0.016, 0.012, Color(0.7, 0.7, 0.72), [["Hips", 1.0]])
	var hem: float = H + 0.0
	var j: Dictionary = BE._jacket(k, b, gy, hem, 0.02, N - 0.02)
	var keys: Array = j["keys"]
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.0025, gy.darkened(0.25), false, csk, 0.0)
	for sg in [1.0, -1.0]:
		Q._run(k, keys, j["ff"], [Vector2(sg * 0.42, H + 0.08), Vector2(sg * 0.62, H - 0.01)], 0.0018, 0.006, 0.001, gy.darkened(0.35), csk, 6)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, gy, 0.92, 0.018, 0.01, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return gy.darkened(0.3) if ins else gy.darkened(0.15), 0.89, 0.922, 3, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Fuji Hansode (ref noe_uchiha 12 years later): bele inen lila kısa kollu fermuarlı gömlek,
## altında kalçaya inen siyah uzun kollu üst (dik boyun), soldan sağa çapraz lila kayışlı çanta, gri diz altı pantolon, siyah tayt ucu, mavi-gri
## konçlu sandalet
static func _hansode(k) -> void:
	var li := Color(0.82, 0.78, 0.9)
	var bk := Color(0.15, 0.14, 0.16)
	var gy := Color(0.66, 0.65, 0.67)
	var bl := Color(0.62, 0.64, 0.88)
	var bt := Color(0.36, 0.4, 0.52)
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	P._inner(k, b, func(_i, _j, _p): return bk, 0.006, H - 0.08)
	K._seat(k, b, gy)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, gy, 0.016, 0.026, kn + 0.24, sv)
		P._lt(k, le, func(_s, _a): return 0.006, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, kn + 0.2, kn + 0.34, 6, 22)
		AV._shaft(k, le, kn + 0.32, func(_s, _a): return bt, bt.lightened(0.1), 0.024, sv)
	var hem: float = H - 0.05
	var j: Dictionary = BE._jacket(k, b, li, hem, 0.02)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.02)], 0.003, 0.003, 0.0016, li.darkened(0.3), csk, 12)
	P._bd(k, j["g"]["hem"], 0.005, 0.0025, li.darkened(0.12), false, csk, 0.0)
	X._neck(k, b, bk, 0.06, false)
	_sling(k, keys, j["ff"], csk, bl, bl)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		P._lt(k, ar, func(s, a): return 0.008 + 0.003 * P._lf(float(s), float(a), sv), func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.3, 0.94, 22, 22)
		var sh: Callable = BE._sleeve(k, ar, li, 0.42, 0.024, 0.016, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return li.darkened(0.3) if ins else li.darkened(0.1), 0.39, 0.422, 3, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Sumire Koshimaki (ref inori_yamanaka 12 years later): göğüs altında biten koyu mor fermuarlı
## ceket (dik yaka, bileğe inen kollar, çıplak karın), omuzlardan inen iki kırmızı kayış + göğüs altı kırmızı kemer, belden baldıra inen önü
## açık mor etek (içi lavanta) + önde gri kısa peş, siyah tayt, diz çizmesi. Kadın
static func _sumire(k) -> void:
	var pu := Color(0.3, 0.26, 0.36)
	var rd := Color(0.82, 0.36, 0.33)
	var la := Color(0.6, 0.54, 0.72)
	var gy := Color(0.48, 0.45, 0.52)
	var bk := Color(0.13, 0.13, 0.15)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var F: float = k.F
	var b: Dictionary = P._base(k)
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.0 if sd == "Left" else 2.2
		K._pant(k, le, bk, 0.006, 0.003, kn + 0.05, sv)
		AV._shaft(k, le, kn - 0.02, func(_s, _a): return bk.lightened(0.08), bk.lightened(0.14), 0.02, sv)
	var hem: float = C - 0.08
	var j: Dictionary = BE._jacket(k, b, pu, hem, 0.0)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	var tsk := func(p): return k.torso_skin(p.y)
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.01)], 0.003, 0.003, 0.0016, pu.darkened(0.35), tsk, 10)
	P._bd(k, j["g"]["hem"], 0.012, 0.005, rd, true, tsk, 0.0)
	for sg in [1.0, -1.0]:
		Q._run(k, keys, j["ff"], [Vector2(sg * 0.42, N - 0.03), Vector2(sg * 0.4, hem + 0.01)], 0.008, 0.006, 0.003, rd, tsk, 8)
		Q._run(k, keys, j["ff"], [Vector2(sg * 2.6, N - 0.03), Vector2(sg * 2.7, hem + 0.01)], 0.008, 0.006, 0.003, rd, tsk, 8)
	X._neck(k, b, pu, 0.05, true)
	R._bare_torso(k, b, H + 0.02, false)
	# etek: önü sağda açık; önde gri kısa peş
	var fh: float = lerpf(KN, F, 0.62)
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	Z._iskirt(k, b, {"y0": H + 0.04, "hem": H - 0.2, "flare": 0.02, "amp": 0.008, "col": gy, "skin": esk, "belt": false, "ny": 14, "na": 40, "inset": 0.004,
		"gap": func(_v): return Vector2(-0.45, 0.45)})
	Z._iskirt(k, b, {"y0": H + 0.04, "hem": fh, "flare": 0.08, "amp": 0.02, "col": pu, "skin": esk, "belt": true, "ny": 40, "na": 110,
		"colf": func(_a, _y, _v): return pu,
		"gap": func(v): var gg: float = lerpf(0.5, 0.75, smoothstep(0.0, 1.0, float(v))); return Vector2(-0.2 + gg, TAU - 0.2 - gg * 0.4)})
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, pu, 0.93, 0.016, 0.01, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return pu.darkened(0.3) if ins else pu.darkened(0.15), 0.9, 0.932, 3, 22)
	P._cur_hem = fh
	var _u = [la]


# ------------------------------------------------------------------ Aburame Naga (ref urume_aburame): baldıra inen yeşil uzun palto (belden aşağı önü açık,
## iki yan cep kapağı), başın yarısını saran katlı çok yüksek yaka, omuzlarda kahve deri tutamak, geniş koyu kemer, bilekte tokalı kahve
## kayış; içte bordo uzun entari, koyu konçlu sandalet. Kadın
static func _naga(k) -> void:
	var gn := Color(0.26, 0.55, 0.36)
	var mr := Color(0.4, 0.22, 0.25)
	var dk := Color(0.22, 0.22, 0.24)
	var br := Color(0.36, 0.26, 0.2)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	P._inner(k, b, func(_i, _j, _p): return mr, 0.006)
	K._seat(k, b, mr)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var sv: float = 1.0 if sd == "Left" else 2.2
		K._pant(k, le, mr, 0.008, 0.006, 0.9, sv)
		AV._shaft(k, le, 0.84, func(_s, _a): return dk, dk.lightened(0.08), 0.024, sv)
	var hem: float = lerpf(KN, F, 0.58)
	var esk := func(p): return Z._gsk(k, p, hem - 0.03, 0.1, 0.9)
	Z._iskirt(k, b, {"y0": H + 0.04, "hem": hem - 0.03, "flare": 0.05, "amp": 0.012, "col": mr, "skin": esk, "belt": false, "ny": 34, "na": 90, "inset": 0.01})
	var j: Dictionary = BE._jacket(k, b, gn, hem, 0.09, H + 0.02)
	var keys: Array = j["keys"]
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.0025, gn.darkened(0.25), false, csk, 0.0)
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, H + 0.1)], 0.003, 0.003, 0.0016, gn.darkened(0.3), csk, 10)
	for sg in [1.0, -1.0]:
		var e: Array = Q._spt(keys, j["ff"], sg * 0.75, H - 0.12, 0.01)
		var o: Vector3 = e[1]
		var ux: Vector3 = Vector3(-o.z, 0, o.x).normalized()
		P._boxr(k, e[0], ux * 0.035, Vector3(0, 0.012, 0), o * 0.005, gn.darkened(0.12), csk.call(e[0]), 0.3)
		var e2: Array = Q._spt(keys, j["ff"], sg * 0.9, N - 0.035, 0.01)
		var o2: Vector3 = e2[1]
		P._boxr(k, e2[0], Vector3(-o2.z, 0, o2.x).normalized() * 0.016, Vector3(0, 0.03, 0), o2 * 0.006, br, k.torso_skin(N - 0.035), 0.3)
	var obk := [P._kp(wa, H + 0.13, 0.05), P._kp(wa, H + 0.0, 0.056)]
	P._sash(k, obk, H + 0.065, 0.055, 0.008, dk, 0.1)
	X._neck(k, b, gn, 0.17, true, 0.004)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, gn, 0.94, 0.02, 0.016, sv)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.005, gn.darkened(0.3), 0.75, 0.94, 8, 22)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.004, func(_s, _a, ins): return br.darkened(0.3) if ins else br, 0.8, 0.84, 3, 22)
	P._cur_hem = hem
