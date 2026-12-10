extends RefCounted
## Elle modellenmiş setler, parti bk: Desktop/kiyafet numaralı görseller (2026-12-10).
## ss_sumire_seifuku (7.png: lavanta denizci elbisesi, beyaz denizci yaka + mor fular, mor kuşak, siyah kolluk ve dizüstü çorap, kadın),
## ss_lila_kapusonlu (8.png: lila kısa kollu kapüşonlu üst + beyaz uzun kol + somon iç tişört + haki şort + koyu çizme, kadın),
## ss_kiiro_kegawa (9.png: kapüşon yakalı bol sarı ceket + siyah boğazlı + kıvrık beyaz şort + uyluk bandı + pembe dolgulu çizme, kadın).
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

const AO = preload("res://scripts/actors/set_el_ao.gd")
const BJ = preload("res://scripts/actors/set_el_bj.gd")

const DONE := ["ss_sumire_seifuku", "ss_lila_kapusonlu", "ss_kiiro_kegawa", "ss_midori_dogubukuro", "ss_kuro_udewa", "ss_uchiha_tabibito", "ss_cha_kunoichi", "ss_midori_hirosode", "ss_aka_kappa"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_sumire_seifuku": _seifuku(k)
		"ss_lila_kapusonlu": _lila(k)
		"ss_kiiro_kegawa": _kiiro(k)
		"ss_midori_dogubukuro": _dogu(k)
		"ss_kuro_udewa": _udewa(k)
		"ss_uchiha_tabibito": _tabibito(k)
		"ss_cha_kunoichi": _cha(k)
		"ss_midori_hirosode": _hirosode(k)
		"ss_aka_kappa": _kappa(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Sırta düşmüş kapüşon rulosu (boyun arkasında kabarık yarım halka)
static func _hood_roll(k, b: Dictionary, col: Color, fat: float, low: float) -> Array:
	var N: float = k.N
	var nk: Vector3 = b["nk"]
	var hd := []
	for i in 28:
		var a := lerpf(-1.75, 1.75, i / 27.0) + PI
		var q: Vector2 = SE.El.sup(a, nk.x + 0.07 + fat * 0.6, nk.y + 0.07, nk.z - 0.07 - fat * 0.5)
		hd.append(Vector3(q.x, N - 0.02 - low * cos(a - PI), q.y))
	P._tb(k, hd, func(s, _a): return fat * sin(float(s) * PI) + 0.012, func(_s, _a, _p): return col, func(_s, _p): return [["UpperChest", 0.8], ["Neck", 0.2]], 14, false)
	return hd


## Küçük top (kapüşon ipi ucu): kısa tüpün yarıçapı sinüsle -> yuvarlak
static func _ball(k, c: Vector3, r: float, col: Color, bones: Array) -> void:
	var pts := [c + Vector3(0, r, 0), c, c - Vector3(0, r, 0)]
	P._tb(k, pts, func(s, _a): return r * sin(clampf(float(s), 0.02, 0.98) * PI), func(_s, _a, _p): return col, func(_s, _p): return bones, 10, false)


# ------------------------------------------------------------------ Sumire Seifuku (ref 7.png): diz üstüne inen lavanta elbise (A kesim), arkada kare beyaz denizci
## yakası + önde V beyaz şerit, göğüste mor fular (beyaz halka), belde koyu mor kuşak, kabarık kısa kol (beyaz çift çizgili kol ağzı),
## siyah boğazlı iç giysi, dirsekten bileğe siyah kolluk, siyah dizüstü çorap, sol uylukta beyaz sargı. Kadın
static func _seifuku(k) -> void:
	var lv := Color(0.76, 0.68, 0.9)
	var wh := Color(0.93, 0.94, 0.95)
	var mg := Color(0.58, 0.22, 0.52)
	var ob := Color(0.47, 0.37, 0.66)
	var bk := Color(0.2, 0.19, 0.23)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	K._seat(k, b, bk)
	var skc: Color = Q._skc(k)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, 0.0, kn - 0.2, 12, 22)
		P._lt(k, le, func(_s, _a): return 0.0045, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, kn - 0.22, 0.97, 26, 22)
		if sd == "Left":
			P._wraps(k, le, 0.12, 0.2, 4, 0.008, 0.012, wh, 0.01)
	var hem_t: float = H + 0.02
	var j: Dictionary = BE._jacket(k, b, lv, hem_t, 0.0)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	var fh: float = KN + 0.07
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	Z._iskirt(k, b, {"y0": H + 0.05, "hem": fh, "flare": 0.04, "amp": 0.01, "col": lv, "skin": esk, "belt": false, "ny": 28, "na": 96})
	X._neck(k, b, bk, 0.05, false)
	# denizci yakası: önde omuzdan göğüs ortasına inen beyaz V (iki ince lavanta çizgili), arkada kare yaka
	for sg in [1.0, -1.0]:
		var vp := []
		for i in 10:
			var t: float = i / 9.0
			vp.append(Vector2(lerpf(sg * 1.05, sg * 0.04, t), lerpf(N - 0.012, C + 0.005, t)))
		Q._run(k, keys, j["ff"], vp, 0.024, 0.0065, 0.002, wh, csk, 10)
		Q._run(k, keys, j["ff"], vp, 0.003, 0.0085, 0.001, lv.darkened(0.08), csk, 10)
	var bp := []
	var bo := []
	for i in 8:
		var y: float = lerpf(N - 0.01, N - 0.15, i / 7.0)
		var sp: Array = Q._spt(keys, j["ff"], PI, y, 0.006)
		bp.append(sp[0])
		bo.append(sp[1])
	k.strip(bp, bo, 0.105, 0.004, wh, false, func(p): return k.torso_skin(p.y))
	var bp2 := []
	for i in bp.size():
		bp2.append((bp[i] as Vector3) + (bo[i] as Vector3) * 0.0045)
	var lo: Array = []
	for i in 2:
		lo.append((bp2[bp2.size() - 1] as Vector3) + Vector3(0, -0.002 + 0.004 * i, 0))
	k.strip(bp2.slice(bp2.size() - 2), (bo as Array).slice(bo.size() - 2), 0.1, 0.002, lv.darkened(0.05), false, func(p): return k.torso_skin(p.y))
	var _l = lo
	# fular: göğüs ortasında beyaz halka + iki sarkan mor uç
	var kc: Array = Q._spt(keys, j["ff"], 0.0, C + 0.0, 0.012)
	var kx: Vector3 = Vector3(-(kc[1] as Vector3).z, 0, (kc[1] as Vector3).x).normalized()
	P._boxr(k, kc[0], kx * 0.017, Vector3(0, 0.011, 0), (kc[1] as Vector3) * 0.01, wh, [["UpperChest", 0.6], ["Chest", 0.4]], 0.6)
	B._tail(k, keys, -0.08, C - 0.005, C - 0.13, 0.01, 0.026, 0.004, 0.016, mg, func(p): return k.torso_skin(p.y))
	B._tail(k, keys, 0.08, C - 0.005, C - 0.14, -0.01, 0.026, 0.004, 0.016, mg.darkened(0.06), func(p): return k.torso_skin(p.y))
	# kuşak
	var obk := [P._kp(wa, H + 0.13, 0.03), P._kp(wa, H + 0.02, 0.034)]
	P._sash(k, obk, H + 0.075, 0.05, 0.01, ob, 0.1)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.34
		var sh := func(s: float, a: float) -> float:
			return 0.018 + 0.03 * sin(clampf(s / s1, 0.0, 1.0) * PI * 0.8) + 0.003 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return lv.darkened(0.3) if ins else P._fs(lv, 0.003 * P._lf(float(s), float(a), sv), 12.0), 0.0, s1, 16, 24, 0.03)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) * 0.62 + 0.004, func(_s, _a, ins): return wh.darkened(0.3) if ins else wh, s1 - 0.035, s1 + 0.002, 3, 24)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) * 0.62 + 0.0055, func(_s, _a, ins): return lv.darkened(0.3) if ins else lv.darkened(0.05), s1 - 0.022, s1 - 0.016, 2, 24)
		R._arm_skin(k, ar, s1 - 0.05)
		P._lt(k, ar, func(s, a): return 0.006 + 0.002 * P._lf(float(s), float(a), sv), func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.46, 0.95, 18, 22)
	P._cur_hem = fh
	var _u = [nk]


# ------------------------------------------------------------------ Lila Kapüşonlu (ref 8.png): kalçaya inen lila kısa kollu kapüşonlu üst (önde kanguru cebi, beyaz
## kapüşon ipi + iki ponpon, sırta düşmüş kapüşon), altında beyaz uzun kollu + somon iç tişört (etekten görünür), haki diz üstü şort
## (kıvrık paça), dizin altından koyu gri açık burunlu çizme. Kadın
static func _lila(k) -> void:
	var li := Color(0.8, 0.74, 0.86)
	var wh := Color(0.93, 0.92, 0.9)
	var sa := Color(0.9, 0.62, 0.58)
	var kh := Color(0.78, 0.76, 0.56)
	var bt := Color(0.36, 0.34, 0.33)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var hp: Vector3 = b["hp"]
	K._seat(k, b, kh)
	var skc: Color = Q._skc(k)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		var s1: float = kn - 0.07
		var ad: Callable = R._short_leg(k, le, kh, s1, 0.016, 0.03, sv)
		R._hem_roll(k, le, ad, s1, kh.darkened(0.06), 0.03, 0.003)
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, s1 - 0.03, 0.99, 16, 22)
		AV._shaft(k, le, kn + 0.06, func(_s, _a): return bt, bt.lightened(0.1), 0.03, sv)
	# somon iç tişört (hoodie'nin altından görünür) + beyaz iç kat
	var ik := [P._kp(nk, N - 0.01, 0.014), [N - 0.055, ch.x * 0.98, ch.y * 0.97, ch.z * 1.04], P._kp(ch, C - 0.03, 0.018), P._kp(wa, H + 0.12, 0.022), P._kp(hp, H - 0.02, 0.03)]
	P._cl(k, {"keys": ik, "ny": 26, "na": 72, "top": func(_a): return N - 0.02, "hem": func(_a): return H - 0.02,
		"fold": func(a, y, _v): return 0.004 * sin(float(a) * 5.0 + float(y) * 12.0), "col": func(_a, y, _v): return wh if float(y) > H + 0.07 else sa, "gain": 5.0, "th": 0.004, "skin": func(p): return k.cloth_skin(p, H - 0.02)})
	var hem: float = H + 0.075
	var j: Dictionary = BE._jacket(k, b, li, hem, 0.0)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.012, 0))
	P._bd(k, hm, 0.012, 0.004, li.darkened(0.06), false, csk)
	# kanguru cebi: önde dikiş çizgisi (üst kenar + iki yan)
	Q._run(k, keys, j["ff"], [Vector2(-0.62, hem + 0.1), Vector2(0.62, hem + 0.1)], 0.003, 0.004, 0.0012, li.darkened(0.2), csk, 10)
	for sg in [1.0, -1.0]:
		Q._run(k, keys, j["ff"], [Vector2(sg * 0.62, hem + 0.1), Vector2(sg * 0.7, hem + 0.015)], 0.003, 0.004, 0.0012, li.darkened(0.2), csk, 6)
	for sg2 in [1.0, -1.0]:   # dikey dikişler (kumaş panelleri)
		Q._run(k, keys, j["ff"], [Vector2(sg2 * 0.3, N - 0.04), Vector2(sg2 * 0.3, hem + 0.1)], 0.0016, 0.004, 0.0008, li.darkened(0.15), csk, 8)
	var hd: Array = _hood_roll(k, b, li.darkened(0.04), 0.036, 0.04)
	var _h = hd
	X._neck(k, b, li, 0.03, false)
	# kapüşon ipi: yakanın iki yanından inen beyaz ip + ponpon
	for sg3 in [1.0, -1.0]:
		var top: Array = Q._spt(keys, j["ff"], sg3 * 0.22, N - 0.015, 0.012)
		var bot: Vector3 = (top[0] as Vector3) + Vector3(0, -0.1, 0) + (top[1] as Vector3) * 0.006
		P._tb(k, [top[0], (top[0] as Vector3).lerp(bot, 0.5) + (top[1] as Vector3) * 0.004, bot], func(_s, _a): return 0.0028, func(_s, _a, _p): return wh, func(_s, _p): return [["UpperChest", 0.7], ["Chest", 0.3]], 6, false)
		_ball(k, bot - Vector3(0, 0.012, 0) + (top[1] as Vector3) * 0.004, 0.013, wh, [["UpperChest", 0.6], ["Chest", 0.4]])
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		BE._sleeve(k, ar, wh, 0.95, 0.012, 0.012, sv)
		var s1: float = 0.42
		var sh: Callable = BE._sleeve(k, ar, li, s1, 0.024, 0.016, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return li.darkened(0.3) if ins else li.darkened(0.06), s1 - 0.03, s1 + 0.002, 3, 22)
	P._cur_hem = H - 0.02


# ------------------------------------------------------------------ Kiiro Kegawa (ref 9.png): kalçaya inen bol sarı ceket (kalın kapüşon yakası boynu sarar, önde ince
## altın fermuar, kıvrık kol ağzı), siyah boğazlı iç giysi, dizde biten bol beyaz şort (kıvrık paça), sağ uylukta gri-siyah bant + kese,
## koyu tayt, baldıra çıkan pembe dolgulu çizme. Kadın
static func _kiiro(k) -> void:
	var ye := Color(0.98, 0.88, 0.6)
	var gd := Color(0.86, 0.68, 0.22)
	var bk := Color(0.2, 0.2, 0.17)
	var wh := Color(0.9, 0.93, 0.93)
	var pk := Color(0.95, 0.58, 0.52)
	var gr := Color(0.56, 0.56, 0.56)
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	K._seat(k, b, wh)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		P._lt(k, le, func(_s, _a): return 0.0045, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, kn - 0.12, 0.97, 22, 22)
		var s1: float = kn - 0.02
		var ad: Callable = R._short_leg(k, le, wh, s1, 0.02, 0.04, sv)
		R._hem_roll(k, le, ad, s1, wh.darkened(0.04), 0.035, 0.004)
		if sd == "Right":
			P._lt(k, le, func(s, a): return float(ad.call(float(s), float(a))) + 0.004, func(_s, _a, ins): return gr.darkened(0.3) if ins else gr, 0.26, 0.29, 3, 24)
			P._lt(k, le, func(s, a): return float(ad.call(float(s), float(a))) + 0.0045, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.3, 0.34, 3, 24)
			BH._holster(k, le, 0.034, bk, bk.lightened(0.05))
		# pembe dolgulu çizme: baldır ortasından bileğe, üç dolgu halkası
		AV._shaft(k, le, kn + 0.1, func(_s, _a): return pk, pk.lightened(0.08), 0.03, sv)
		G._ribbed(k, le, kn + 0.1, 0.95, pk.darkened(0.05), 0.034, 4)
	var hem: float = H - 0.03
	var j: Dictionary = BE._jacket(k, b, ye, hem, 0.04)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N - 0.02), Vector2(0.0, hem + 0.01)], 0.0022, 0.0035, 0.0012, gd, csk, 14)
	var zp: Array = Q._spt(keys, j["ff"], 0.0, N - 0.035, 0.008)
	P._boxr(k, zp[0], Vector3(0.004, 0, 0), Vector3(0, 0.012, 0), (zp[1] as Vector3) * 0.003, gd, [["UpperChest", 1.0]], 0.5)
	X._neck(k, b, bk, 0.045, false)
	# kalın kapüşon yakası: boynu çepeçevre saran kabarık rulo (önde fermuarda açılır)
	var nk: Vector3 = b["nk"]
	var hd := []
	for i in 34:
		var a := lerpf(0.18, TAU - 0.18, i / 33.0)
		var q: Vector2 = SE.El.sup(a, nk.x + 0.085, nk.y + 0.085, nk.z + 0.075)
		hd.append(Vector3(q.x, N - 0.03 + 0.02 * cos(a), q.y))
	P._tb(k, hd, func(s, _a): return 0.034 * pow(sin(clampf(float(s), 0.0, 1.0) * PI), 0.4) + 0.008, func(_s, _a, _p): return ye.darkened(0.03),
		func(_s, _p): return [["UpperChest", 0.7], ["Neck", 0.3]], 14, false)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.82
		var sh: Callable = BE._sleeve(k, ar, ye, s1, 0.026, 0.026, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.003, func(_s, _a, ins): return ye.darkened(0.3) if ins else ye.darkened(0.05), s1 - 0.06, s1 + 0.002, 4, 22)
		P._lt(k, ar, func(_s, _a): return 0.006, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, s1 - 0.02, 0.92, 6, 22)
		R._arm_skin(k, ar, 0.9)
	P._cur_hem = hem

# ------------------------------------------------------------------ Midori Dōgubukuro (ref 1002272298 Hotaka): yüksek fermuarlı yakalı turuncu kolsuz yelek, altında
## koyu mor uzun kollu (dirseğe sıvalı), göğüste gri kayış + toka, omuz kayışlarında iki siyah kese, belde siyah kemer + bej alet önlüğü
## (üç sıra tomar kesesi), koyu mor pantolon, baldırda siyah sargı, uzun siyah eldiven. Erkek
static func _dogu(k) -> void:
	var orc := Color(0.93, 0.5, 0.18)
	var pu := Color(0.22, 0.2, 0.3)
	var gy := Color(0.66, 0.64, 0.6)
	var bk := Color(0.13, 0.13, 0.14)
	var be := Color(0.76, 0.72, 0.62)
	var sg := Color(0.56, 0.7, 0.52)
	var wh := Color(0.9, 0.9, 0.88)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, pu)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, pu, 0.014, 0.018, 0.92, sv)
		P._wraps(k, le, kn + 0.12, 0.92, 9, 0.02, 0.012, bk, 0.014)
		if sd == "Right":
			BH._holster(k, le, 0.03, wh, bk)
	var t: Dictionary = BJ._sleeveless(k, b, orc, H - 0.03)
	var keys: Array = t["keys"]
	var ff: Callable = t["ff"]
	var tsk := func(p): return k.torso_skin(p.y)
	Q._run(k, keys, ff, [Vector2(0.0, N + 0.0), Vector2(0.0, H - 0.02)], 0.0025, 0.004, 0.0014, gy, tsk, 14)
	X._neck(k, b, orc, 0.075, true)
	var zp: Array = Q._spt(keys, ff, 0.0, N - 0.02, 0.008)
	P._boxr(k, zp[0], Vector3(0.005, 0, 0), Vector3(0, 0.014, 0), (zp[1] as Vector3) * 0.003, gy, [["UpperChest", 1.0]], 0.5)
	# göğüs kayışı + toka, omuz kayışları + keseler
	Q._run(k, keys, ff, [Vector2(-1.5, C + 0.02), Vector2(0.0, C + 0.03), Vector2(1.5, C + 0.02)], 0.011, 0.007, 0.002, gy, tsk, 10)
	var bc: Array = Q._spt(keys, ff, 0.0, C + 0.03, 0.012)
	P._boxr(k, bc[0], Vector3(0.016, 0, 0), Vector3(0, 0.012, 0), (bc[1] as Vector3) * 0.004, bk, [["UpperChest", 0.6], ["Chest", 0.4]], 0.3)
	for s2 in [1.0, -1.0]:
		Q._run(k, keys, ff, [Vector2(s2 * 0.62, N - 0.005), Vector2(s2 * 0.62, C + 0.02)], 0.01, 0.007, 0.002, gy, tsk, 6)
		var pc: Array = Q._spt(keys, ff, s2 * 0.62, C + 0.075, 0.03)
		P._boxr(k, pc[0], Vector3(0.017, 0, 0), Vector3(0, 0.03, 0), (pc[1] as Vector3) * 0.014, bk, [["UpperChest", 1.0]], 0.3)
	# kemer + önlük + tomar keseleri
	var obk := [P._kp(wa, H + 0.12, 0.028), P._kp(wa, H - 0.02, 0.034)]
	P._sash(k, obk, H + 0.02, 0.028, 0.012, bk, 0.05)
	# 2026-12-10 kullanıcı: tomarlı önlükler kalçanın İKİ YANINDA (ortada değil) ve uçmasın: önlük uyluğu izleyen kumaş
	# (Makimono Tsukai'deki gibi k.cloth_skin), üstünde aynı büyük ayrıntılı rulolar (makara diski, topuz, yeşil bant, tutma halkası)
	var hp: Vector3 = b["hp"]
	var ah: float = H - 0.34
	var pap := Color(0.86, 0.84, 0.76)
	var grn := Color(0.48, 0.7, 0.44)
	var rod := Color(0.34, 0.33, 0.33)
	var R0: float = 0.019
	var L0: float = 0.13
	var ak := [P._kp(wa, H + 0.02, 0.036), P._kp(hp, H - 0.06, 0.04), P._kp(hp, H - 0.2, 0.05), P._kp(hp, ah, 0.06)]
	var ask := func(p: Vector3) -> Array: return k.cloth_skin(p, ah)
	for s in [1.0, -1.0]:   # s = 1 sağ yan (eksi açı), -1 sol yan
		var aout: float = -1.78 * s   # dış (arkaya yakın yan)
		var ain: float = -0.88 * s    # iç (öne yakın yan)
		var lo: float = minf(aout, ain)
		var hi: float = maxf(aout, ain)
		var ag: Dictionary = P._cl(k, {"keys": ak, "ny": 24, "na": 30, "rng": func(v: float) -> Vector2: return Vector2(lo + (0.05 * v if s < 0.0 else 0.0), hi - (0.05 * v if s > 0.0 else 0.0)),
			"top": func(_a: float) -> float: return H - 0.005, "hem": func(_a: float) -> float: return ah,
			"fold": func(a: float, y: float, _v: float) -> float: return 0.004 * sin(a * 9.0 + y * 5.0),
			"col": func(_a, y, _v): return be.darkened(0.05 * smoothstep(H - 0.2, ah, y)), "inner": be.darkened(0.3), "skin": ask, "th": 0.007, "gain": 4.0})
		for ed in [ag["ea"], ag["eb"], ag["hem"]]:
			P._cord(k, ed, 0.0045, be.darkened(0.4), false, ask)
		P._cord(k, ag["top"], 0.006, be.darkened(0.3), false, ask)
		for row in 3:
			var yy: float = H - 0.07 - 0.08 * float(row)
			var pi0: Array = P._sa(ak, ain - 0.06 * s, yy, 0.0)
			var po0: Array = P._sa(ak, aout + 0.06 * s, yy, 0.0)
			var ax: Vector3 = ((po0[0] as Vector3) - (pi0[0] as Vector3))
			ax.y = 0.0
			ax = ax.normalized()
			var mid: Vector3 = ((pi0[0] as Vector3) + (po0[0] as Vector3)) * 0.5
			var nm: Vector3 = ((pi0[1] as Vector3) + (po0[1] as Vector3)).normalized()
			var pm: Array = P._sa(ak, (ain + aout) * 0.5, yy, 0.0)
			var sink: float = maxf(0.0, ((pm[0] as Vector3) - mid).dot(nm))
			var cen: Vector3 = mid + nm * (sink + R0 + 0.008)
			var e0: Vector3 = cen - ax * L0 * 0.5
			var pts := []
			for q in 35:
				pts.append(e0 + ax * (L0 + 0.016) * float(q) / 34.0)
			var prof := func(sv: float, _a: float) -> float:
				var x: float = sv * (L0 + 0.016)
				if x < 0.003: return 0.0
				if x < 0.009: return R0 + 0.0025
				if x < L0 - 0.004: return R0
				if x < L0 + 0.003: return R0 + 0.003
				if x < L0 + 0.012: return 0.0075
				if x < L0 + 0.016: return 0.005
				return 0.0
			var pcol := func(sv: float, _a: float, _p) -> Color:
				var x: float = sv * (L0 + 0.016)
				if x < 0.009 or x >= L0 - 0.004: return rod.lightened(0.08 if x > L0 + 0.003 else 0.0)
				var u: float = (x - 0.009) / (L0 - 0.013)
				if absf(u - 0.2) < 0.075 or absf(u - 0.8) < 0.075: return grn
				if absf(u - 0.2) < 0.09 or absf(u - 0.8) < 0.09: return grn.darkened(0.25)
				if absf(u - 0.5) < 0.012: return pap.darkened(0.18)
				return pap
			var rsk := func(_sv, p): return k.cloth_skin(p, ah)
			P._tb(k, pts, prof, pcol, rsk, 16)
			for u in [0.36, 0.64]:
				var c2: Vector3 = e0 + ax * (0.009 + (L0 - 0.013) * u)
				var lp := []
				for q in 9:
					var th: float = lerpf(-PI * 0.62, PI * 0.62, float(q) / 8.0)
					lp.append(c2 + (nm * cos(th) + Vector3.UP * sin(th)) * (R0 + 0.003) - nm * 0.002)
				lp.push_front(c2 - nm * (R0 + 0.006) + Vector3.UP * (R0 * 0.75))
				lp.append(c2 - nm * (R0 + 0.006) - Vector3.UP * (R0 * 0.75))
				P._bd(k, lp, 0.0065, 0.0025, gy.darkened(0.12), false, ask)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.5
		var sh: Callable = BE._sleeve(k, ar, pu, s1, 0.02, 0.012, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.004, func(_s, _a, ins): return pu.darkened(0.3) if ins else pu.lightened(0.06), s1 - 0.06, s1 + 0.002, 4, 22)
		P._lt(k, ar, func(_s, _a): return 0.006, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, s1 - 0.02, 0.96, 14, 22)
		Z._glove_full(k, sd, bk)
	P._cur_hem = H - 0.03


# ------------------------------------------------------------------ Kuro Udewa (ref images.png): uyluğa inen siyah fermuarlı uzun ceket (dik yüksek yaka, belden aşağı
## önü açık), sol üst kolda kırmızı kol bandı (siyah daire arma), gri kıvrık kol ağzı, bileğin üstünde biten kıvrık turuncu pantolon,
## sağ uylukta beyaz sargı + lacivert kese, baldıra çıkan siyah açık burunlu çizme. Erkek
static func _udewa(k) -> void:
	var bk := Color(0.17, 0.17, 0.18)
	var orc := Color(0.86, 0.52, 0.32)
	var rd := Color(0.66, 0.14, 0.12)
	var gy := Color(0.52, 0.52, 0.58)
	var wh := Color(0.9, 0.89, 0.86)
	var nv := Color(0.18, 0.2, 0.3)
	var H: float = k.H
	var N: float = k.N
	var KN: float = k.K
	var b: Dictionary = P._base(k)
	K._seat(k, b, orc)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, orc, 0.016, 0.02, 0.86, sv)
		P._lt(k, le, func(_s, _a): return 0.034, func(_s, _a, ins): return orc.darkened(0.3) if ins else orc.darkened(0.06), 0.82, 0.86, 3, 24)
		AV._shaft(k, le, kn + 0.2, func(_s, _a): return bk, bk.lightened(0.1), 0.026, sv)
		if sd == "Right":
			BH._holster(k, le, 0.032, wh, nv)
	var hem: float = lerpf(H, KN, 0.3)
	var j: Dictionary = BE._jacket(k, b, bk, hem, 0.03, H + 0.06)
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	Q._run(k, j["keys"], j["ff"], [Vector2(0.0, N - 0.0), Vector2(0.0, H + 0.08)], 0.0022, 0.004, 0.0012, orc.darkened(0.3), csk, 12)
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.002, bk.lightened(0.06), false, csk, 0.0)
	X._neck(k, b, bk, 0.075, true)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = 0.9
		var sh: Callable = BE._sleeve(k, ar, bk, s1, 0.022, 0.016, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.005, func(_s, _a, ins): return gy.darkened(0.3) if ins else gy, s1 - 0.1, s1 + 0.002, 5, 22)
		R._arm_skin(k, ar, 0.88)
		if sd == "Left":
			P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.003, func(_s, _a, ins): return rd.darkened(0.3) if ins else rd, 0.22, 0.34, 4, 24)
			var mc: Vector3 = P._lp(ar, 0.28)
			var mo: Vector3 = Vector3(signf(mc.x), 0, 0)
			var mr: float = P._lr(ar, 0.28) + float(sh.call(0.28, 0.0)) + 0.004
			P._tb(k, [mc + mo * mr, mc + mo * (mr + 0.003)], func(_s, _a): return 0.02, func(_s, _a, _p): return bk, func(_s, _p): return P._lskin(ar, 0.28), 14, false)
			P._tb(k, [mc + mo * (mr + 0.0031), mc + mo * (mr + 0.0045)], func(_s, _a): return 0.012, func(_s, _a, _p): return rd, func(_s, _p): return P._lskin(ar, 0.28), 14, false)
	P._cur_hem = hem

## Örgü ağ deseni (file): a/y ızgarasında koyu tel, aralar ten
static func _net_col(k, a: float, y: float, net: Color) -> Color:
	var u: float = fposmod(a * 16.0 + y * 70.0, 1.0)
	var v: float = fposmod(a * 16.0 - y * 70.0, 1.0)
	return net if (u < 0.16 or v < 0.16) else Q._skc(k).lerp(net, 0.25)


# ------------------------------------------------------------------ Uchiha Tabibito (ref 1.jpg, Boruto dönemi gezgin): kalçaya inen açık lavanta kolsuz yelek (sağ
## omuzdan sol göğse inen çapraz kapanış dikişi, etek önünde yırtmaç, sırtta küçük yelpaze), altında yüksek boğazlı gri uzun kollu,
## parmaksız lacivert eldiven, baldır ortasında biten koyu gri pantolon, lacivert çizme. Erkek
static func _tabibito(k) -> void:
	var lv := Color(0.78, 0.78, 0.88)
	var gy := Color(0.46, 0.46, 0.53)
	var pn := Color(0.27, 0.27, 0.27)
	var nv := Color(0.18, 0.18, 0.26)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, pn, 0.016, 0.018, kn + 0.25, sv)
		P._lt(k, le, func(_s, _a): return 0.03, func(_s, _a, ins): return pn.darkened(0.3) if ins else pn.lightened(0.04), kn + 0.21, kn + 0.25, 3, 24)
		AV._shaft(k, le, kn + 0.15, func(_s, _a): return nv, nv.lightened(0.1), 0.022, sv)
	var hem: float = H - 0.07
	var t: Dictionary = BE._jacket(k, b, lv, hem, 0.0, H + 0.0)
	var keys: Array = t["keys"]
	var ff: Callable = t["ff"]
	var tsk := func(p): return k.torso_skin(p.y)
	var ln := [Vector2(-0.85, N - 0.02), Vector2(-0.3, N - 0.08), Vector2(0.55, C - 0.04), Vector2(0.95, C - 0.12)]
	Q._run(k, keys, ff, ln, 0.0035, 0.004, 0.0016, gy.darkened(0.3), tsk, 10)
	X._neck(k, b, gy, 0.09, true)
	AO._crest(k, keys, ff, N - 0.08, 0.03, lv.darkened(0.5), tsk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		BE._sleeve(k, ar, gy, 0.93, 0.016, 0.01, sv)
		k.fingerless(sd, nv)
	P._cur_hem = hem


# ------------------------------------------------------------------ Cha Kunoichi (ref 5fc4 taslak 1): göğse inen kahverengi halter üst (yandan beyaz fermuar şeridi,
## yakada file), file karın, alın koruyucu levhalı kahverengi kısa şort-etek, sol uylukta lacivert kılıf, sağ uylukta beyaz sargı,
## siyah dizüstü çorap, kahverengi diz altı çizme, kollarda beyaz sargı. Kadın
static func _cha(k) -> void:
	var br := Color(0.68, 0.48, 0.34)
	var dk := Color(0.42, 0.26, 0.15)
	var wh := Color(0.92, 0.91, 0.88)
	var bk := Color(0.15, 0.15, 0.16)
	var nv := Color(0.16, 0.2, 0.34)
	var bt := Color(0.3, 0.22, 0.18)
	var mt := Color(0.7, 0.72, 0.74)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	K._seat(k, b, dk)
	var skc: Color = Q._skc(k)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.2 if sd == "Left" else 2.5
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, 0.0, 0.2, 10, 22)
		P._lt(k, le, func(_s, _a): return 0.0045, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.18, 0.97, 24, 22)
		AV._shaft(k, le, kn + 0.04, func(_s, _a): return bt, bt.lightened(0.1), 0.024, sv)
		if sd == "Left":
			BH._holster(k, le, 0.012, nv, nv.darkened(0.1))
		else:
			P._wraps(k, le, 0.16, 0.26, 5, 0.008, 0.012, wh, 0.01)
	# file karın (göğüs altından bele) + yakada file
	var mk := [P._kp(ch, C - 0.03, 0.006), P._kp(wa, H + 0.12, 0.006), P._kp(wa, H + 0.03, 0.008)]
	P._cl(k, {"keys": mk, "ny": 18, "na": 72, "top": func(_a): return C - 0.03, "hem": func(_a): return H + 0.03, "fold": func(_a, _y, _v): return 0.0,
		"col": func(a, y, _v): return _net_col(k, float(a), float(y), bk), "gain": 2.0, "th": 0.002, "skin": func(p): return k.torso_skin(p.y)})
	# halter üst: boyundan göğüs altına, kolsuz derin oyuk
	var hk := [P._kp(b["nk"], N - 0.03, 0.01), [N - 0.06, ch.x * 0.98, ch.y * 0.97, ch.z * 1.03], P._kp(ch, C - 0.02, 0.012), P._kp(ch, C - 0.06, 0.012)]
	var hem_t: float = C - 0.06
	var tg: Dictionary = P._cl(k, {"keys": hk, "ny": 22, "na": 80, "top": func(a): return lerpf(N - 0.03, C + 0.02, smoothstep(0.45, 0.9, absf(sin(float(a))))), "hem": func(_a): return hem_t,
		"fold": func(a, y, _v): return 0.003 * sin(float(a) * 6.0 + float(y) * 14.0), "col": func(a, y, _v): return bk if (absf(float(a)) < 0.4 and float(y) > N - 0.08) else br, "gain": 6.0, "th": 0.004,
		"skin": func(p): return k.torso_skin(p.y)})
	var _t = tg
	Q._run(k, hk, func(_a, _y): return 0.0, [Vector2(0.3, N - 0.05), Vector2(0.32, hem_t + 0.004)], 0.007, 0.005, 0.0016, wh, func(p): return k.torso_skin(p.y), 8)
	# kısa şort-etek + levha
	var fh: float = H - 0.14
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	var sg: Dictionary = Z._iskirt(k, b, {"y0": H + 0.03, "hem": fh, "flare": 0.0, "amp": 0.004, "col": br.darkened(0.12), "skin": esk, "belt": false, "ny": 18, "na": 90})
	var _s = sg
	var obk := [P._kp(wa, H + 0.1, 0.02), P._kp(wa, H - 0.0, 0.026)]
	P._sash(k, obk, H + 0.035, 0.03, 0.01, dk, 0.05)
	var pc: Array = Q._spt(obk, Callable(), 0.55, H + 0.035, 0.018)
	var px: Vector3 = Vector3(-(pc[1] as Vector3).z, 0, (pc[1] as Vector3).x).normalized()
	P._boxr(k, pc[0], px * 0.04, Vector3(0, 0.016, 0), (pc[1] as Vector3) * 0.004, mt, [["Hips", 1.0]], 0.2)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		R._arm_skin(k, ar, 0.0)
		P._wraps(k, ar, 0.12, 0.36, 7, 0.006, 0.011, wh, 0.012)
		P._wraps(k, ar, 0.66, 0.92, 7, 0.006, 0.011, wh, 0.012)
	P._cur_hem = fh


# ------------------------------------------------------------------ Midori Hirosode (ref 5fc4 taslak 2): uyluğun üstüne inen koyu yeşil önü çapraz kısa kimono elbise
## (göğüste derin V, içte kahverengi), belde iki kahverengi kemer (biri tokalı), elden aşağı sarkan çok geniş yenler (koyu yeşil kenar),
## siyah dizüstü çorap + lacivert bant, sandalet. Kadın
static func _hirosode(k) -> void:
	var gr := Color(0.12, 0.36, 0.27)
	var dg := Color(0.06, 0.2, 0.15)
	var br := Color(0.42, 0.28, 0.2)
	var bl := Color(0.52, 0.32, 0.22)
	var bk := Color(0.15, 0.15, 0.16)
	var nv := Color(0.16, 0.2, 0.36)
	var mt := Color(0.62, 0.62, 0.64)
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, bk)
	var skc: Color = Q._skc(k)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, 0.0, 0.26, 10, 22)
		P._lt(k, le, func(_s, _a): return 0.0045, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.24, 0.97, 24, 22)
		P._lt(k, le, func(_s, _a): return 0.009, func(_s, _a, ins): return nv.darkened(0.3) if ins else nv, 0.24, 0.31, 4, 22)
	var hem: float = H - 0.15
	var j: Dictionary = BE._jacket(k, b, gr, hem, 0.04, -1.0, func(a, y, f): return br if (absf(float(a)) < 0.42 * smoothstep(C - 0.1, N, float(y)) and float(y) > C - 0.1) else P._fs(gr, float(f), 7.0))
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	for sg in [1.0, -1.0]:
		Q._run(k, keys, j["ff"], [Vector2(sg * 0.42, N + 0.0), Vector2(0.0, C - 0.1)], 0.006, 0.005, 0.002, dg, csk, 8)
	Q._run(k, keys, j["ff"], [Vector2(0.0, C - 0.1), Vector2(-0.35, H + 0.02), Vector2(-0.45, hem + 0.004)], 0.004, 0.005, 0.0016, dg, csk, 8)
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.01, 0))
	P._bd(k, hm, 0.01, 0.004, dg, false, csk)
	var obk := [P._kp(wa, H + 0.13, 0.03), P._kp(wa, H + 0.0, 0.04)]
	P._sash(k, obk, H + 0.1, 0.028, 0.012, br, 0.04)
	P._sash(k, obk, H + 0.045, 0.024, 0.014, bl, 0.04)
	var bc: Array = Q._spt(obk, Callable(), 0.05, H + 0.1, 0.03)
	var bx: Vector3 = Vector3(-(bc[1] as Vector3).z, 0, (bc[1] as Vector3).x).normalized()
	P._boxr(k, bc[0], bx * 0.02, Vector3(0, 0.017, 0), (bc[1] as Vector3) * 0.004, mt, [["Hips", 1.0]], 0.3)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var kn: float = ar["kn"]
		var sh := func(s: float, a: float) -> float:
			var dn: float = maxf(0.0, -cos(a))   # yenin alt yarısı sarkar
			return 0.016 + 0.03 * smoothstep(0.15, 0.6, s) + dn * 0.06 * smoothstep(kn - 0.15, 1.0, s) + 0.005 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return dg if ins else P._fs(gr, 0.005 * P._lf(float(s), float(a), sv), 12.0), 0.0, 1.0, 30, 26, 0.03)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return dg.darkened(0.2) if ins else dg, 0.93, 1.0, 3, 26)
		R._arm_skin(k, ar, 0.0)
	P._cur_hem = hem


# ------------------------------------------------------------------ Aka Kappa (ref 5fc4 taslak 3): omuzları saran beyaz çapraz şal (göğüste iki düğme, sırta düşmüş
## kapüşon), baldıra inen önü belden açık kırmızı uzun giysi, belde koyu kırmızı geniş kuşak, siyah tayt, kahverengi kıvrık bilek çizme. Kadın
static func _kappa(k) -> void:
	var rd := Color(0.56, 0.17, 0.17)
	var dr := Color(0.3, 0.08, 0.08)
	var wh := Color(0.9, 0.9, 0.9)
	var bk := Color(0.15, 0.15, 0.16)
	var bt := Color(0.3, 0.22, 0.2)
	var bu := Color(0.6, 0.7, 0.8)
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
		var sv: float = 1.2 if sd == "Left" else 2.5
		P._lt(k, le, func(_s, _a): return 0.0045, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.0, 0.97, 26, 22)
		AV._shaft(k, le, 0.84, func(_s, _a): return bt, bt.lightened(0.1), 0.026, sv)
	var hem: float = lerpf(KN, F, 0.55)
	var j: Dictionary = BE._jacket(k, b, rd, hem, 0.07, H + 0.06)
	var csk: Callable = j["csk"]
	var g: Dictionary = j["g"]
	for ed in [g["ea"], g["eb"], g["hem"]]:
		P._bd(k, ed, 0.004, 0.002, dr, false, csk, 0.0)
	X._neck(k, b, bk, 0.05, true)
	var obk := [P._kp(wa, H + 0.14, 0.03), P._kp(wa, H + 0.02, 0.036)]
	P._sash(k, obk, H + 0.08, 0.07, 0.012, dr, 0.12)
	# beyaz şal: omuzları saran kalın yaka kat (göğüste çapraz) + sırtta kapüşon rulosu
	var ch: Vector3 = b["ch"]
	var nk: Vector3 = b["nk"]
	var sk := [P._kp(nk, N + 0.0, 0.03), [N - 0.055, ch.x * 1.08, ch.y * 1.02, ch.z * 1.1], P._kp(ch, C + 0.0, 0.05)]
	var sh_hem := func(a: float) -> float:
		return C + 0.0 - 0.06 * smoothstep(0.6, 0.0, absf(a)) + 0.02 * smoothstep(1.2, 1.6, absf(a))
	P._cl(k, {"keys": sk, "ny": 22, "na": 96, "top": func(_a): return N + 0.0, "hem": func(a): return sh_hem.call(float(a)),
		"fold": func(a, y, _v): return 0.006 * sin(float(a) * 5.0 + float(y) * 10.0), "col": func(a, y, _v): return P._fs(wh, 0.006 * sin(float(a) * 5.0 + float(y) * 10.0), 6.0),
		"gain": 6.0, "th": 0.006, "inner": wh.darkened(0.2), "skin": func(p): return k.torso_skin(p.y)})
	Q._run(k, sk, func(_a, _y): return 0.006 * sin(0.0), [Vector2(-0.55, N - 0.02), Vector2(0.25, C - 0.03)], 0.004, 0.008, 0.002, wh.darkened(0.15), func(p): return k.torso_skin(p.y), 8)
	for e in [[-0.45, N - 0.05], [-0.4, N - 0.09]]:
		var bt2: Array = Q._spt(sk, Callable(), float(e[0]), float(e[1]), 0.012)
		var bo: Vector3 = bt2[1]
		P._tb(k, [bt2[0], (bt2[0] as Vector3) + bo * 0.004], func(_s, _a): return 0.009, func(_s, _a, _p): return bu, func(_s, _p): return [["UpperChest", 1.0]], 12, false)
	_hood_roll(k, b, wh, 0.04, 0.03)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		R._arm_skin(k, ar, 0.0)
		P._lt(k, ar, func(_s, _a): return 0.004, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.12, 0.95, 22, 22)
	P._cur_hem = hem
