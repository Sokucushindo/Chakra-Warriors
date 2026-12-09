extends RefCounted
## Elle modellenmiş setler, parti bd: kullanıcının attığı karakter görselleri (2026-12-09, Desktop/kiyafet; ref kopyaları refs/kiyafet2/).
## ss_raiko_ei (Cee.webp: Kumo algılayıcı jōnin takımı), ss_kiri_seta (Chojuro.webp: çizgili kazak + kamuflaj pantolon), ss_tenbin_ko (Jugo.webp: bol tişört + şort, yalınayak), ss_indra_koromo (Indra.webp: yüksek yakalı tomoeli beyaz cübbe),
## ss_ne_nagagi (Torune.webp: Kök birliği uzun paltosu), ss_iryo_maekake (Rin.webp: önlük etekli genç tıbbi ninja),
## ss_sango_haori (Nanashi.webp: mercan rengi kuyruklu ceket), ss_kinrin_yoroi (Lars.webp: kırmızı pullu zırh-cübbe, altın girdaplı zırh),
## ss_muhoko_hotai (Second_Tsuchi.webp: baştan ayağa sargı + bol haki şalvar), ss_bosha_koromo (Obito_Rampaging.webp: koyu kapüşonlu cübbe + beyaz gövde),
## ss_hyuga_maedare (Neji.webp: krem kruvaze üst + koyu önlük).
## Kumaş / uzuv yardımcıları parti e (P) dosyasından.
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const X = preload("res://scripts/actors/set_el_x.gd")
const BC = preload("res://scripts/actors/set_el_bc.gd")
const AK = preload("res://scripts/actors/set_el_ak.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const Y = preload("res://scripts/actors/set_el_y.gd")
const AJ = preload("res://scripts/actors/set_el_aj.gd")

const DONE := ["ss_raiko_ei", "ss_kiri_seta", "ss_tenbin_ko", "ss_indra_koromo", "ss_ne_nagagi", "ss_iryo_maekake", "ss_sango_haori", "ss_kinrin_yoroi", "ss_muhoko_hotai", "ss_bosha_koromo", "ss_hyuga_maedare"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_raiko_ei": _raiko(k)
		"ss_kiri_seta": _kiri_seta(k)
		"ss_tenbin_ko": _tenbin(k)
		"ss_indra_koromo": _indra(k)
		"ss_ne_nagagi": _ne_nagagi(k)
		"ss_iryo_maekake": _maekake(k)
		"ss_sango_haori": _sango(k)
		"ss_kinrin_yoroi": _kinrin(k)
		"ss_muhoko_hotai": _hotai(k)
		"ss_bosha_koromo": _bosha(k)
		"ss_hyuga_maedare": _maedare(k)
	P._cur_leg = 0.58
	P._cur_long = false


# ------------------------------------------------------------------ Raikō Ei (ref Cee.webp): dik boğazlı (önde fermuar) kolsuz koyu zeytin üst, sol omuzdan sağ bele verev
## inen beyaz göğüslük (gri biye, göğüste dört çizgi + verev dikişler), kalçaya sarılıp sol yana sarkan bez, uyluklarda çapraz beyaz bant,
## dar paçalı zeytin pantolon, beyaz diz başlıklı kızıl-beyaz çizgili kaval koruyucu, ön kolu örten parmaksız kolluk, sandalet
static func _raiko(k) -> void:
	var dk := Color(0.24, 0.25, 0.19)
	var wh := Color(0.88, 0.88, 0.86)
	var gr := Color(0.56, 0.56, 0.54)
	var pn := Color(0.22, 0.23, 0.18)
	var rd := Color(0.56, 0.13, 0.15)
	var skc: Color = k.m.look.get("skin", Color(0.9, 0.72, 0.58))
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var bl: Vector3 = k.M(H + 0.05, 0.3)
	var tsk := func(p): return k.torso_skin(p.y)
	SE.body_layer(k, [P._kp(bl, H + 0.09, 0.004), P._kp(hp, H - 0.05, 0.014), [H - 0.14, hp.x * 0.74, hp.y * 0.76, hp.z * 0.76]], 8, 32, func(_i, _j, _p): return pn.darkened(0.2))
	var tk := [P._kp(nk, N + 0.012, 0.03), [N - 0.055, ch.x * 1.0, ch.y * 0.94, ch.z * 1.04], P._kp(ch, C - 0.03, 0.02), P._kp(wa, H + 0.12, 0.026), P._kp(bl, H + 0.04, 0.026)]
	# kollar: çıplak üst kol, ön kolu örten parmaksız kolluk (ağızda kıvrım)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		P._bare(k, ar, skc)
		var en: float = ar["kn"]
		var s0: float = en + 0.06
		P._lt(k, ar, func(s, a): return 0.0045 + 0.0018 * sin(float(a) * 4.0 + float(s) * 24.0) * smoothstep(s0, s0 + 0.2, float(s)), func(s, _a, ins):
			return dk.darkened(0.35) if ins else (dk.lightened(0.08) if float(s) < s0 + 0.025 else dk), s0, 0.985, 18, 18)
		P._lt(k, ar, func(_s, _a): return 0.0075, func(_s, _a, ins): return dk.darkened(0.3) if ins else dk.lightened(0.1), s0, s0 + 0.022, 3, 18)
		k.fingerless(sd, dk)
	# bacaklar: dar paçalı pantolon, uylukta çapraz beyaz bant, kaval koruyucu
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.7 if sd == "Left" else 1.9
		var pf := func(s: float, a: float) -> float:
			return 0.0045 * sin(a * 3.0 + s * 5.0 + sv) + 0.0022 * sin(a * 7.0 - s * 8.0) + 0.003 * exp(-pow((s - kn) / 0.06, 2.0)) * sin(a * 3.0 + s * 30.0)
		P._lt(k, le, func(s, a): return lerpf(0.012, 0.02, smoothstep(0.1, 0.5, float(s))) - 0.012 * smoothstep(kn + 0.05, kn + 0.2, float(s)) + float(pf.call(float(s), float(a))), func(s, a, ins):
			return pn.darkened(0.45) if ins else P._fs(pn, float(pf.call(float(s), float(a))), 16.0), 0.0, kn + 0.2, 34, 24)
		# uylukta çapraz bant: iki eğik tur
		var us: float = kn * 0.62
		k.wrap_turn(P._lp(le, us), P._ld(le, us), P._lr(le, us) + 0.0175, 0.011, 0.05, wh, P._lskin(le, us))
		k.wrap_turn(P._lp(le, us), P._ld(le, us), P._lr(le, us) + 0.0185, 0.011, -0.05, wh.darkened(0.04), P._lskin(le, us))
		# kaval koruyucu: dizden bileğe, önde kızıl çizgiler, üstte beyaz diz başlığı
		var g0: float = kn + 0.16
		var g1: float = 0.99
		P._lt(k, le, func(s, _a): return 0.021 - 0.003 * smoothstep(g0, g0 + 0.2, float(s)) - 0.004 * smoothstep(g1 - 0.08, g1, float(s)), func(_s, a, ins):
			if ins:
				return wh.darkened(0.4)
			var fa: float = absf(wrapf(float(a), -PI, PI))
			var st: bool = fa < 0.75 and fmod(fa + 0.125, 0.5) < 0.25
			return rd if st else wh, g0, g1, 26, 36)
		P._lt(k, le, func(s, _a): return 0.027 - 0.006 * pow(absf(float(s) - (g0 + 0.015)) / 0.035, 2.0), func(_s, _a, ins): return wh.darkened(0.35) if ins else wh.lightened(0.04), g0 - 0.02, g0 + 0.05, 6, 24)
		P._lt(k, le, func(_s, _a): return 0.0165, func(_s, _a, ins): return gr.darkened(0.3) if ins else gr, g1 - 0.012, g1 + 0.006, 3, 24)
	# koyu üst: dik boğazlı kolsuz, önde fermuar
	var tg: Dictionary = P._cl(k, {"keys": tk, "ny": 30, "na": 92, "top": func(_a): return N + 0.012, "hem": func(_a): return H + 0.04,
		"fold": func(a, y, _v): return 0.005 * sin(float(a) * 5.0 + float(y) * 13.0) + 0.004 * sin(float(a) * 9.0 + 1.0) * smoothstep(C - 0.05, H + 0.1, float(y)),
		"col": func(_a, _y, _v): return dk})
	var ck := [[N + 0.06, nk.x + 0.026, nk.y + 0.026, nk.z - 0.03], [N - 0.0, nk.x + 0.034, nk.y + 0.03, nk.z - 0.036]]
	var cg: Dictionary = P._cl(k, {"keys": ck, "ny": 7, "na": 40, "top": func(_a): return N + 0.05, "hem": func(_a): return N - 0.006,
		"col": func(_a, _y, _v): return dk.lightened(0.05), "skin": tsk, "th": 0.006})
	P._bd(k, cg["top"], 0.0045, 0.003, dk.lightened(0.15), true)
	P._line(k, ck, [Vector2(0.0, N + 0.05), Vector2(0.0, N + 0.0)], 0.0022, 0.002, 0.0015, gr, 4)
	# beyaz göğüslük: sol omuzdan sağ bele verev
	var pk := []
	for e in tk:
		pk.append([e[0], float(e[1]) + 0.011, float(e[2]) + 0.012, float(e[3]) - 0.011])
	var a0 := -1.45
	var a1 := 1.0
	var a2 := PI - 0.25
	var pt := func(a: float) -> float:
		if a <= a1:
			return lerpf(H + 0.07, N - 0.015, clampf((a - a0) / (a1 - a0), 0.0, 1.0))
		return lerpf(N - 0.015, H + 0.1, clampf((a - a1) / (a2 - a1), 0.0, 1.0))
	var pg: Dictionary = P._cl(k, {"keys": pk, "ny": 26, "na": 84, "rng": func(_v): return Vector2(a0, a2), "top": func(a): return pt.call(float(a)), "hem": func(_a): return H + 0.045,
		"fold": func(a, y, _v): return 0.003 * sin(float(a) * 6.0 + float(y) * 11.0), "col": func(_a, _y, _v): return wh, "th": 0.004, "gain": 9.0})
	P._tr(k, pg["top"], 0.0075, 0.0034, gr)
	P._tr(k, pg["hem"], 0.0055, 0.003, gr)
	# göğüste dört dikey çizgi + verev dikişler (Kumo algılayıcı birliği)
	var yc: float = lerpf(C - 0.02, H + 0.12, 0.25)
	for i in 4:
		var x: float = 0.24 + 0.075 * i
		P._line(k, pk, [Vector2(x, yc + 0.035), Vector2(x, yc - 0.03)], 0.0042, 0.002, 0.0024, gr.darkened(0.12), 3)
	P._line(k, pk, [Vector2(0.15, yc - 0.05), Vector2(0.6, yc - 0.06), Vector2(1.35, H + 0.11)], 0.0045, 0.002, 0.0026, gr, 8)
	P._line(k, pk, [Vector2(-0.6, H + 0.06), Vector2(0.0, yc - 0.075), Vector2(0.5, yc - 0.05)], 0.0045, 0.002, 0.0026, gr, 8)
	P._hole(k, pk, 1.0, C + 0.0, 0.5, 0.095, 0.0065, 0.002, gr)
	P._hole(k, tk, -1.0, C + 0.0, 0.5, 0.095, 0.0055, 0.002, dk.lightened(0.12))
	# kalça bezi: bele sarılı, sol yana uyluğa sarkar
	var dr := [P._kp(bl, H + 0.055, 0.028), P._kp(hp, H - 0.04, 0.04), [H - 0.2, hp.x + 0.056, hp.y + 0.054, hp.z - 0.054], [H - 0.38, hp.x + 0.07, hp.y + 0.066, hp.z - 0.066]]
	var dh := func(a: float) -> float:
		return H - 0.11 - 0.22 * exp(-pow((a - 1.15) / 0.62, 2.0)) - 0.04 * exp(-pow(a / 0.5, 2.0))
	var df := func(a: float, y: float, v: float) -> float:
		return (0.3 + 0.7 * v) * (0.02 * sin(a * 3.2 + (y - H) * 17.0 + 0.5) + 0.01 * sin(a * 7.0 - y * 12.0))
	var dg: Dictionary = P._cl(k, {"keys": dr, "ny": 28, "na": 96, "top": func(a): return H + 0.05 + 0.003 * sin(float(a) * 2.0), "hem": dh, "fold": df,
		"col": func(_a, _y, _v): return dk.lightened(0.03), "gain": 5.5, "th": 0.006})
	var hm := []
	for p in dg["hem"]:
		hm.append(p + Vector3(0, 0.008, 0))
	P._tr(k, hm, 0.003, 0.0015, dk.darkened(0.25), true)
	P._sash(k, dr, H + 0.05, 0.016, 0.003, dk.darkened(0.15), 0.1)


## Kamuflaj lekesi: uzuv boyunca kopuk iri lekeler (kahve / krem)
static func _camo(s: float, a: float, sv: float) -> bool:
	var n: float = sin(s * 21.0 + a * 2.0 + sv) + 0.8 * sin(s * 37.0 - a * 3.0 + sv * 2.0) + 0.6 * sin(a * 5.0 + s * 9.0 - sv)
	return n > 0.35


# ------------------------------------------------------------------ Kiri Sētā (ref Chojuro.webp): kalçaya inen dikey örgü çizgili gri balıkçı yaka kazak (uzun kollar),
## üstünde göğüs altında biten kısa siyah yelek (önde Kiri plakası), kahve-krem kamuflaj pantolon (baldırda kıvrık paça), sağ uylukta
## siyah-beyaz çizgili bant + kılıf, iki uylukta bant, baldırdan bileğe siyah tozluk, sandalet
static func _kiri_seta(k) -> void:
	var gy := Color(0.55, 0.56, 0.6)
	var bk := Color(0.15, 0.15, 0.17)
	var br := Color(0.36, 0.27, 0.19)
	var cr := Color(0.86, 0.84, 0.78)
	var wh := Color(0.9, 0.9, 0.88)
	var mt := Color(0.7, 0.72, 0.75)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	var rib := func(a: float) -> float: return 0.0022 * sin(a * 38.0)
	var ribc := func(c: Color, a: float) -> Color: return c.darkened(0.12 * (0.5 + 0.5 * sin(a * 38.0 + 1.2)))
	SE.body_layer(k, [P._kp(hp, H + 0.02, 0.012), P._kp(hp, H - 0.05, 0.016), [H - 0.14, hp.x * 0.76, hp.y * 0.78, hp.z * 0.78]], 8, 32, func(_i, _j, p): return br if _camo(float(p.y) * 3.0, atan2(float(p.x), float(p.z)), 1.1) else cr)
	# pantolon: kamuflaj, baldırda kıvrık paça; uylukta bant; tozluk
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.7 if sd == "Left" else 2.3
		var c1: float = kn + 0.22
		var pf := func(s: float, a: float) -> float:
			return 0.005 * sin(a * 3.0 + s * 5.0 + sv) + 0.0025 * sin(a * 7.0 - s * 8.0) + 0.0035 * exp(-pow((s - kn) / 0.06, 2.0)) * sin(a * 3.0 + s * 30.0)
		var base := func(s: float, a: float) -> float: return lerpf(0.016, 0.024, smoothstep(0.1, 0.6, s)) + float(pf.call(s, a))
		P._lt(k, le, func(s, a): return base.call(float(s), float(a)), func(s, a, ins):
			if ins:
				return br.darkened(0.45)
			var c0: Color = br if _camo(float(s), float(a), sv) else cr
			return P._fs(c0, float(pf.call(float(s), float(a))), 14.0), 0.0, c1, 40, 26)
		X._roll(k, le, c1 - 0.04, c1 + 0.005, func(s, a): return base.call(float(s), float(a)), 0.006, cr.darkened(0.06), sv)
		P._lt(k, le, func(s, _a): return 0.006 - 0.002 * smoothstep(0.9, 0.99, float(s)), func(_s, a, ins): return bk.darkened(0.3) if ins else bk.lightened(0.04 * maxf(0.0, cos(float(a)))), c1 - 0.03, 0.99, 14, 20)
		# uyluk bandı: siyah-beyaz-siyah
		var us: float = kn * 0.72
		P._lt(k, le, func(s, a): return base.call(float(s), float(a)) + 0.004, func(s, _a, ins):
			if ins:
				return bk
			var t: float = (float(s) - us) / 0.05
			return wh if t > 0.33 and t < 0.66 else bk, us, us + 0.05, 4, 26)
		if sd == "Right":
			BC._holster(k, le, us + 0.06, 0.008, bk, mt)
	# kazak: kalçaya iner, dikey örgü
	var hem: float = H - 0.045
	var tk := [P._kp(nk, N + 0.0, 0.03), [N - 0.055, ch.x * 1.02, ch.y * 0.96, ch.z * 1.04], P._kp(ch, C - 0.03, 0.024), P._kp(wa, H + 0.12, 0.03), P._kp(hp, H - 0.02, 0.03), P._kp(hp, hem, 0.034)]
	var g: Dictionary = P._cl(k, {"keys": tk, "ny": 34, "na": 120, "top": func(_a): return N + 0.0, "hem": func(_a): return hem,
		"fold": func(a, y, _v): return rib.call(float(a)) + 0.005 * sin(float(a) * 4.0 + float(y) * 11.0) * smoothstep(C - 0.05, H, float(y)),
		"col": func(a, _y, _v): return ribc.call(gy, float(a)), "skin": func(p): return k.cloth_skin(p, hem)})
	P._roll(k, tk, hem + 0.012, 0.012, 60, 0.004, gy.darkened(0.06))
	X._neck(k, b, gy, 0.062, false, 0.0012)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		P._lt(k, ar, func(s, a): return 0.009 + 0.004 * smoothstep(0.2, 0.7, float(s)) + rib.call(float(a)) - 0.004 * smoothstep(0.9, 0.97, float(s)), func(_s, a, ins):
			return gy.darkened(0.4) if ins else ribc.call(gy, float(a)), 0.0, 0.975, 36, 28)
		P._lt(k, ar, func(_s, a): return 0.006 + rib.call(float(a)) * 0.6, func(_s, a, ins): return gy.darkened(0.4) if ins else ribc.call(gy.darkened(0.08), float(a)), 0.93, 0.98, 4, 28)
	# kısa siyah yelek: boyundan göğüs altına, önde Kiri plakası
	var vk := []
	for e in [tk[0], tk[1], tk[2]]:
		vk.append([e[0], float(e[1]) + 0.012, float(e[2]) + 0.014, float(e[3]) - 0.012])
	vk.append([C - 0.12, float(tk[2][1]) * 0.98 + 0.01, float(tk[2][2]) * 0.98 + 0.012, float(tk[2][3]) * 0.98 - 0.01])
	var vhem: float = C - 0.11
	var vg: Dictionary = P._cl(k, {"keys": vk, "ny": 18, "na": 80, "top": func(a): return lerpf(N - 0.02, N - 0.045, smoothstep(0.3, 1.0, absf(float(a)))), "hem": func(_a): return vhem,
		"fold": func(a, y, _v): return 0.002 * sin(float(a) * 5.0 + float(y) * 9.0), "col": func(_a, _y, _v): return bk, "th": 0.006, "skin": tsk})
	P._tr(k, vg["top"], 0.004, 0.0025, bk.lightened(0.12), true)
	P._tr(k, vg["hem"], 0.004, 0.0025, bk.lightened(0.12), true)
	P._hole(k, vk, 1.0, C + 0.0, 0.5, 0.095, 0.0055, 0.002, bk.lightened(0.1))
	P._hole(k, vk, -1.0, C + 0.0, 0.5, 0.095, 0.0055, 0.002, bk.lightened(0.1))
	var pe: Array = P._sa(vk, 0.0, lerpf(N - 0.03, vhem, 0.55), 0.006)
	var po: Vector3 = pe[1]
	var bo := [["UpperChest", 1.0]]
	P._boxr(k, pe[0], Vector3(0.048, 0, 0), Vector3(0, 0.026, 0), po * 0.004, bk.lightened(0.08), bo, 0.3)
	P._boxr(k, (pe[0] as Vector3) + po * 0.005, Vector3(0.034, 0, 0), Vector3(0, 0.017, 0), po * 0.0018, mt, bo, 0.4)
	for i in 4:
		var x: float = -0.018 + 0.012 * i
		P._boxr(k, (pe[0] as Vector3) + po * 0.0075 + Vector3(x, 0.004 * sin(i * 1.7), 0), Vector3(0.0016, 0, 0), Vector3(0, 0.006, 0), po * 0.0008, mt.darkened(0.35), bo, 0.5)
	P._cur_hem = hem


# ------------------------------------------------------------------ Tenbin Ko (ref Jugo.webp): geniş bisiklet yakalı bol açık gri tişört (dirseğe yakın kısa kol, kalçaya iner,
## karında kıvrımlar), dizin altına inen bol soluk yeşil şort (kenar kıvrık), çıplak baldırlarda koyu lanet izi lekeleri, yalınayak
static func _tenbin(k) -> void:
	var ts := Color(0.75, 0.76, 0.78)
	var gn := Color(0.66, 0.72, 0.62)
	var mk := Color(0.12, 0.1, 0.09)
	var skc: Color = Q._skc(k)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	K._seat(k, b, gn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.1 if sd == "Left" else 2.6
		var s1: float = kn + 0.1
		var ad: Callable = R._short_leg(k, le, gn, s1, 0.022, 0.022, sv)
		R._hem_roll(k, le, ad, s1, gn.darkened(0.06), 0.026, 0.0025)
		# çıplak baldır: dizin altından bileğe; dize yakın koyu lanet izi lekeleri
		P._lt(k, le, func(_s, _a): return 0.001, func(s, a, ins):
			if ins:
				return skc.darkened(0.3)
			var u: float = float(s) - s1
			var n: float = sin(float(a) * 6.0 + float(s) * 40.0 + sv) + 0.7 * sin(float(a) * 11.0 - float(s) * 25.0)
			var spot: bool = u < 0.14 and n > 1.35 - 5.0 * maxf(0.0, 0.14 - u) and absf(wrapf(float(a) - sv, -PI, PI)) < 1.6
			return mk if spot else skc, s1 - 0.04, s1 + 0.16, 40, 56)
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, s1 + 0.155, 0.99, 14, 22)
	# tişört: bol, geniş yaka, kalçaya iner
	var th: float = H - 0.03
	var tk := [P._kp(nk, N - 0.01, 0.03), [N - 0.055, ch.x * 0.98, ch.y * 0.98, ch.z * 1.06], P._kp(ch, C - 0.03, 0.038), P._kp(wa, H + 0.12, 0.048), P._kp(k.M(th, 0.3), th, 0.04)]
	var vt := func(a: float) -> float: return lerpf(N - 0.05, N - 0.012, smoothstep(0.0, 1.2, absf(a)))
	var tf := func(a: float, y: float, _v: float) -> float:
		return 0.01 * sin(a * 5.0 + y * 13.0) * smoothstep(N - 0.02, C - 0.04, y) + 0.012 * sin(a * 7.0 + 0.8) * smoothstep(C - 0.05, H + 0.06, y) + 0.005 * sin(a * 13.0 - y * 20.0)
	var tg: Dictionary = P._cl(k, {"keys": tk, "ny": 30, "na": 84, "top": func(a): return vt.call(float(a)), "hem": func(_a): return th, "fold": tf, "col": func(_a, _y, _v): return ts, "gain": 7.0, "th": 0.004, "skin": func(p): return k.cloth_skin(p, th)})
	AK._v_skin(k, b, N - 0.07)
	P._bd(k, tg["top"], 0.0055, 0.0028, ts.darkened(0.06), true, tsk, 0.35)
	P._bd(k, tg["hem"], 0.0045, 0.0025, ts.darkened(0.08), true, func(p): return k.cloth_skin(p, th), 0.0)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1 := 0.44
		R._arm_skin(k, ar, s1 - 0.05)
		var sh := func(s: float, a: float) -> float: return 0.022 + 0.012 * smoothstep(0.05, s1, s) + 0.004 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return ts.darkened(0.35) if ins else P._fs(ts, 0.004 * P._lf(float(s), float(a), sv), 16.0), 0.0, s1, 16, 22, 0.03)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0018, func(_s, _a, ins): return ts.darkened(0.3) if ins else ts.darkened(0.04), s1 - 0.024, s1 + 0.001, 3, 22)
	P._cur_hem = th


# ------------------------------------------------------------------ Ōtsutsuki Koromo (ref Indra.webp): baldıra inen beyaz cübbe (sağ yanda belden aşağı yırtmaç, içi siyah), çeneyi aşan
## önü V açık yüksek dik yaka, göğüste iki yanda üçer siyah tomoe, lacivert geniş obi, içi siyah çok geniş yenler, siyah pantolon + dize çıkan siyah konç, sandalet
static func _indra(k) -> void:
	var wh := Color(0.93, 0.93, 0.95)
	var sh := Color(0.78, 0.78, 0.84)
	var ob := Color(0.14, 0.16, 0.3)
	var bk := Color(0.09, 0.09, 0.11)
	var bt := Color(0.2, 0.2, 0.23)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i, _j, _p): return bk, 0.006)
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bk, 0.009, 0.01, 1.0, 1.8 if sd == "Left" else 0.7)
		P._lt(k, le, func(s, _a): return 0.017 - 0.004 * smoothstep(kn + 0.1, 0.95, float(s)), func(_s, a, ins): return bt.darkened(0.4) if ins else bt.lightened(0.05 * maxf(0.0, cos(float(a)))), kn - 0.04, 0.99, 22, 22)
		P._lt(k, le, func(_s, _a): return 0.021, func(_s, _a, ins): return bt.darkened(0.4) if ins else bt.lightened(0.06), kn - 0.045, kn - 0.02, 3, 22)
	var hem: float = lerpf(KN, F, 0.42)
	var keys := [P._kp(nk, N + 0.012, 0.03), [N - 0.055, ch.x * 1.0, ch.y * 0.95, ch.z * 1.05], P._kp(ch, C - 0.03, 0.032), P._kp(wa, H + 0.12, 0.045), P._kp(hp, H - 0.04, 0.05),
		[KN + 0.05, hp.x + 0.085, hp.y + 0.075, hp.z - 0.1], [hem, hp.x + 0.12, hp.y + 0.09, hp.z - 0.14]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H + 0.03 - y) / (H + 0.03 - hem), 0.0, 1.0)
		return pow(t, 0.9) * (0.026 * sin(a * 7.0 + 0.6) + 0.013 * sin(a * 13.0 + 1.9)) + (1.0 - t) * 0.005 * sin(a * 5.0 + y * 9.0) * smoothstep(N - 0.03, C - 0.05, y)
	var csk := func(p): return Q._csk(k, p, hem)
	# yırtmaç: sağ yanda (a = -PI/2) belin altından açılır
	var slit := func(v: float) -> float:
		var y: float = lerpf(N + 0.012, hem, v)
		return 0.004 + 0.32 * smoothstep(H - 0.02, H - 0.25, y)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 52, "na": 110, "rng": func(v): var gg: float = slit.call(float(v)); return Vector2(-PI * 0.5 + gg, PI * 1.5 - gg),
		"top": func(_a): return N + 0.012, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(wh, ff.call(float(a), float(y)), 4.0), "gain": 4.0, "th": 0.006, "inner": bk, "skin": csk})
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.0035, 0.002, wh.darkened(0.14), false, csk, 0.0)
	var hm := []
	for p in g["hem"]:
		hm.append((p as Vector3) + Vector3(0, 0.012, 0))
	P._bd(k, hm, 0.003, 0.0016, wh.darkened(0.16), false, csk)
	# önde kapanış: yakadan obiye sola kayan bindirme çizgisi, obinin altında dikey kenar
	Q._run(k, keys, ff, [Vector2(-0.3, N - 0.02), Vector2(-0.12, C + 0.0), Vector2(0.06, H + 0.12)], 0.003, 0.003, 0.002, wh.darkened(0.2), csk, 8)
	Q._run(k, keys, ff, [Vector2(0.06, H + 0.0), Vector2(0.08, hem + 0.02)], 0.003, 0.003, 0.002, wh.darkened(0.2), csk, 8)
	# obi
	var obk := [P._kp(wa, H + 0.12, 0.05), P._kp(wa, H + 0.0, 0.06)]
	var by: float = H + 0.07
	P._sash(k, obk, by, 0.048, 0.008, ob, 0.14)
	P._sash(k, obk, by + 0.004, 0.04, 0.014, ob.lightened(0.04), 0.0)
	# yüksek dik yaka
	var q: float = Q._hq(k)
	var ck := [[N + 0.15 * q, nk.x + 0.065, nk.y + 0.055, nk.z - 0.07], [N + 0.06 * q, nk.x + 0.042, nk.y + 0.036, nk.z - 0.048], [N - 0.0, nk.x + 0.042, nk.y + 0.036, nk.z - 0.044], [N - 0.05, nk.x + 0.07, nk.y + 0.06, nk.z - 0.055]]
	var cg: Dictionary = P._cl(k, {"keys": ck, "ny": 14, "na": 52, "rng": func(v): var e: float = lerpf(0.7, 0.22, float(v)); return Vector2(e, TAU - e),
		"top": func(a): return N + q * lerpf(0.1, 0.15, smoothstep(0.6, 2.2, absf(float(a)))), "hem": func(_a): return N - 0.045,
		"fold": func(a, _y, v): return 0.006 * (1.0 - float(v)) * sin(float(a) * 4.0), "col": func(_a, _y, _v): return wh, "inner": sh, "skin": func(p): return Q._nsk(k, p), "th": 0.007})
	P._cord(k, cg["top"], 0.004, wh.darkened(0.08), false, func(p): return Q._nsk(k, p))
	for e3 in [cg["ea"], cg["eb"]]:
		P._cord(k, e3, 0.0035, wh.darkened(0.1), false, func(p): return Q._nsk(k, p))
	# göğüste iki yanda üçer tomoe
	var tsk := func(p): return k.torso_skin(p.y)
	for sg in [1.0, -1.0]:
		for e4 in [[0.98, N - 0.035, 0.9], [0.78, N - 0.075, 1.3], [0.56, C + 0.025, 1.7]]:
			var a: float = sg * float(e4[0])
			var mp: Callable = Q._local(keys, ff, a, float(e4[1]))
			Q._tomoe(k, mp, Q._spt(keys, ff, a, float(e4[1]))[1], 0.0135, 0.2, 0.004, bk, tsk, wh)
	# çok geniş yenler: içi siyah, altta siyah iç kol
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sg: float = ar["sg"]
		var sv: float = 2.0 if sd == "Left" else 0.8
		var s1 := 0.93
		var sf := func(s: float, a: float) -> float:
			var fl: float = smoothstep(0.08, s1, s)
			var hang: float = maxf(0.0, -sin(a) * sg)
			var nar: float = smoothstep(s1 - 0.2, s1, s)
			return 0.018 + 0.06 * fl + 0.012 * nar + 0.045 * fl * hang * hang + (0.003 + 0.008 * fl) * P._lf(s, a, sv) + 0.006 * exp(-pow((s - en) / 0.08, 2.0)) * sin(a * 3.0 + s * 30.0)
		P._lt(k, ar, sf, func(s, a, ins):
			if ins:
				return bk
			var f: float = float(sf.call(float(s), float(a))) - 0.018 - 0.056 * smoothstep(0.08, s1, float(s))
			var under: float = smoothstep(0.2, 0.9, maxf(0.0, -sin(float(a)) * sg)) * smoothstep(0.15, 0.5, float(s))
			return P._fs(wh, f, 9.0).lerp(sh, under * 0.5), 0.0, s1, 32, 26, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sf.call(float(s), float(a))) - 0.006, bk.lightened(0.05), 0.45, s1, 12, 26)
		P._lt(k, ar, func(s, _a): return 0.006 + 0.004 * smoothstep(0.7, 0.95, float(s)), func(_s, _a, ins): return bk.darkened(0.3) if ins else bk.lightened(0.04), 0.4, 0.975, 16, 16)
	P._cur_hem = hem


# ------------------------------------------------------------------ Ne no Nagagi (ref Torune.webp): çeneyi örten dik yakalı, yakadan kemere fermuarlı uzun koyu gri-yeşil palto
## (kemerin altında önü açılır, baldıra iner), omuzdan inen kızıl sırt çantası kayışları, üç sıra kızıl kemer, iki kalçada büyük gri-yeşil çanta,
## uzun kollar + tam eldiven, koyu pantolon, baldırda sargılı çizme-sandalet
static func _ne_nagagi(k) -> void:
	var cg0 := Color(0.27, 0.29, 0.26)
	var pd := Color(0.5, 0.54, 0.46)
	var rd := Color(0.46, 0.11, 0.12)
	var bk := Color(0.16, 0.17, 0.16)
	var mt := Color(0.7, 0.72, 0.74)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	P._inner(k, b, func(_i, _j, _p): return bk, 0.006)
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bk, 0.01, 0.012, 1.0, 1.3 if sd == "Left" else 2.4)
		# çizme konçu: baldırdan bileğe, sargı turları
		P._lt(k, le, func(s, _a): return 0.016 - 0.003 * smoothstep(kn + 0.2, 0.95, float(s)), func(s, a, ins):
			if ins:
				return bk.darkened(0.4)
			var r: float = 0.5 + 0.5 * sin(float(s) * 160.0 + float(a) * 0.6)
			return bk.lightened(0.05 + 0.06 * r), kn + 0.18, 0.99, 30, 22)
	var hem: float = lerpf(KN, F, 0.35)
	var keys := [P._kp(nk, N + 0.006, 0.026), [N - 0.055, ch.x * 1.0, ch.y * 0.95, ch.z * 1.05], P._kp(ch, C - 0.03, 0.026), P._kp(wa, H + 0.12, 0.034), P._kp(hp, H - 0.04, 0.042),
		[KN + 0.05, hp.x + 0.07, hp.y + 0.06, hp.z - 0.08], [hem, hp.x + 0.1, hp.y + 0.075, hp.z - 0.11]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H - y) / (H - hem), 0.0, 1.0)
		return t * (0.02 * sin(a * 6.0 + 0.4) + 0.01 * sin(a * 11.0 + 1.3)) + (1.0 - t) * 0.004 * sin(a * 5.0 + y * 11.0)
	var csk := func(p): return Q._csk(k, p, hem)
	var opn := func(v: float) -> float:
		var y: float = lerpf(N + 0.006, hem, v)
		return 0.004 + 0.42 * smoothstep(H + 0.0, hem, y)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 50, "na": 100, "rng": func(v): var e: float = opn.call(float(v)); return Vector2(e, TAU - e),
		"top": func(_a): return N + 0.006, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(cg0, ff.call(float(a), float(y)), 6.0), "gain": 6.0, "th": 0.006, "inner": cg0.darkened(0.35), "skin": csk})
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.0035, 0.002, cg0.darkened(0.2), false, csk, 0.0)
	var hm := []
	for p in g["hem"]:
		hm.append((p as Vector3) + Vector3(0, 0.01, 0))
	P._bd(k, hm, 0.003, 0.0016, cg0.darkened(0.2), false, csk)
	# fermuar: yakadan kemere
	Q._run(k, keys, ff, [Vector2(0.0, N + 0.0), Vector2(0.0, H + 0.06)], 0.0042, 0.003, 0.0016, cg0.darkened(0.25), csk, 10)
	Q._run(k, keys, ff, [Vector2(0.0, N + 0.0), Vector2(0.0, H + 0.06)], 0.0014, 0.0048, 0.001, mt, csk, 10)
	# dik yaka: çeneyi örter, önde fermuar ağzı
	var cgl: Dictionary = X._neck(k, b, cg0, 0.1, true)
	# kızıl sırt kayışları: omuzdan göğse kısa, sırtta çapraz inen
	for sg in [1.0, -1.0]:
		Q._run(k, keys, ff, [Vector2(sg * 0.55, N - 0.015), Vector2(sg * 0.62, C + 0.02), Vector2(sg * 0.66, C - 0.035)], 0.007, 0.006, 0.003, rd, tsk, 6)
		Q._run(k, keys, ff, [Vector2(sg * 2.55, N - 0.02), Vector2(sg * 2.75, C - 0.04), Vector2(sg * 2.9, H + 0.14)], 0.007, 0.006, 0.003, rd, tsk, 6)
		var bk2: Array = Q._spt(keys, ff, sg * 0.66, C - 0.035, 0.009)
		P._boxr(k, bk2[0], Vector3(0.008, 0, 0), Vector3(0, 0.008, 0), (bk2[1] as Vector3) * 0.003, mt, k.torso_skin(C - 0.035), 0.4)
	# üç sıra kızıl kemer
	var obk := [P._kp(wa, H + 0.1, 0.044), P._kp(wa, H + 0.0, 0.05)]
	var by: float = H + 0.055
	P._sash(k, obk, by, 0.042, 0.009, rd, 0.0)
	for dy in [-0.014, 0.0, 0.014]:
		var rr := []
		for i in 80:
			rr.append(Q._spt(obk, Callable(), TAU * i / 80.0 - PI, by + dy, 0.011)[0])
		P._cord(k, rr, 0.0045, rd.lightened(0.06), true, tsk)
	# kalça çantaları: iki yanda, kemerden sarkan büyük kutu + kapak
	for sg in [1.0, -1.0]:
		var e: Array = Q._spt(keys, ff, sg * 1.2, H - 0.05, 0.05)
		var o: Vector3 = e[1]
		var ux: Vector3 = Vector3(-o.z, 0, o.x).normalized()
		var bo := [["Hips", 1.0]]
		P._boxr(k, e[0], ux * 0.065, Vector3(0, 0.08, 0), o * 0.04, pd, bo, 0.18)
		P._boxr(k, (e[0] as Vector3) + Vector3(0, 0.058, 0) + o * 0.004, ux * 0.068, Vector3(0, 0.028, 0), o * 0.043, pd.lightened(0.06), bo, 0.25)
		P._boxr(k, (e[0] as Vector3) + Vector3(0, 0.04, 0) + o * 0.047, ux * 0.008, Vector3(0, 0.008, 0), o * 0.003, mt, bo, 0.4)
	# kollar: palto kolu + tam eldiven
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sv: float = 1.6 if sd == "Left" else 0.5
		P._lt(k, ar, func(s, a): return 0.013 + 0.005 * smoothstep(0.1, 0.6, float(s)) + 0.003 * P._lf(float(s), float(a), sv) + 0.004 * exp(-pow((float(s) - en) / 0.07, 2.0)) * sin(float(a) * 3.0 + float(s) * 30.0) - 0.004 * smoothstep(0.9, 0.97, float(s)), func(s, a, ins):
			return cg0.darkened(0.4) if ins else P._fs(cg0, 0.003 * P._lf(float(s), float(a), sv), 14.0), 0.0, 0.97, 36, 24)
		Z._glove_full(k, sd, bk)
	P._cur_hem = hem


# ------------------------------------------------------------------ Iryō Maekake (ref Rin.webp): V yakalı dirsek boyu kollu koyu yeşil-siyah üst (kalçaya iner), belden bağlanıp
## önü solda açılan soluk pembe önlük-etek (sol belde fiyonk, sarkan iki bağ), uyluk ortasına inen koyu gri tayt şort, bordo uzun çorap,
## sağ uylukta beyaz sargı, bilekte kızıl bilezik, mavi sandalet. Kadın
static func _maekake(k) -> void:
	var tp := Color(0.17, 0.2, 0.17)
	var pk := Color(0.93, 0.85, 0.84)
	var sg := Color(0.2, 0.21, 0.22)
	var mr := Color(0.3, 0.14, 0.12)
	var wh := Color(0.92, 0.91, 0.89)
	var bl := Color(0.2, 0.32, 0.45)
	var rr := Color(0.6, 0.12, 0.13)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	K._seat(k, b, sg)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.9 if sd == "Left" else 2.1
		var s1: float = kn * 0.5
		Y._sock_leg(k, le, mr, kn * 0.62, sv, 0.0)
		var ad: Callable = R._short_leg(k, le, sg, s1, 0.009, 0.004, sv)
		R._hem_roll(k, le, ad, s1, sg.lightened(0.05), 0.014, 0.0015)
		AJ._boot(k, le, 0.9, bl, bl.darkened(0.25))
		if sd == "Right":
			BC._wrap(k, le, s1 + 0.04, kn * 0.6, 5, 0.006, wh)
	# üst: V yaka, kalçaya iner
	var th: float = H + 0.05
	var tk := [P._kp(nk, N + 0.005, 0.02), [N - 0.055, ch.x * 0.98, ch.y * 0.98, ch.z * 1.04], P._kp(ch, C - 0.03, 0.022), P._kp(wa, H + 0.12, 0.024), P._kp(k.M(th, 0.3), th, 0.024)]
	var vt := func(a: float) -> float: return lerpf(C + 0.05, N + 0.005, smoothstep(0.0, 0.7, absf(a)))
	var tf := func(a: float, y: float, _v: float) -> float:
		return 0.006 * sin(a * 5.0 + y * 13.0) * smoothstep(N - 0.02, C - 0.04, y) + 0.006 * sin(a * 7.0 + 0.8) * smoothstep(C - 0.05, H + 0.06, y)
	var tg: Dictionary = P._cl(k, {"keys": tk, "ny": 30, "na": 84, "top": func(a): return vt.call(float(a)), "hem": func(_a): return th, "fold": tf, "col": func(_a, _y, _v): return tp, "gain": 7.0, "th": 0.004, "skin": func(p): return k.cloth_skin(p, th)})
	AK._v_skin(k, b, C + 0.03)
	P._bd(k, tg["top"], 0.005, 0.0028, tp.lightened(0.08), true, tsk, 0.35)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1: float = en + 0.04
		R._arm_skin(k, ar, s1 - 0.05)
		var sh := func(s: float, a: float) -> float: return 0.012 + 0.006 * smoothstep(0.05, s1, s) + 0.003 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return tp.darkened(0.35) if ins else P._fs(tp, 0.003 * P._lf(float(s), float(a), sv), 16.0), 0.0, s1, 18, 22, 0.03)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0016, func(_s, _a, ins): return tp.darkened(0.3) if ins else tp.lightened(0.06), s1 - 0.022, s1 + 0.001, 3, 22)
		if sd == "Right":
			P._lt(k, ar, func(_s, _a): return 0.0055, func(_s, _a, ins): return rr.darkened(0.3) if ins else rr, 0.935, 0.955, 3, 18)
	# önlük-etek: belden diz üstüne, önü solda açık
	var fh: float = H - 0.27
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.06, "hem": fh, "flare": 0.1, "amp": 0.02, "col": pk, "skin": esk, "belt": false, "ny": 34, "na": 110,
		"gap": func(v): var gg: float = lerpf(0.12, 0.5, smoothstep(0.0, 1.0, float(v))); return Vector2(0.55 + gg, TAU + 0.55 - gg)})
	var eg: Dictionary = ek["g"]
	for ed in [eg["ea"], eg["eb"]]:
		P._cord(k, ed, 0.0025, pk.darkened(0.12), false, esk)
	P._cord(k, eg["hem"], 0.0025, pk.darkened(0.1), false, esk)
	# bel bandı + sol belde fiyonk ve sarkan iki bağ
	var bk0 := [P._kp(k.M(H + 0.09, 0.3), H + 0.09, 0.036), P._kp(k.M(H + 0.03, 0.3), H + 0.03, 0.04)]
	P._sash(k, bk0, H + 0.06, 0.034, 0.006, pk.lightened(0.03), 0.0)
	var kc: Array = Q._spt(bk0, Callable(), 0.75, H + 0.065, 0.02)
	var ko: Vector3 = kc[1]
	var kx: Vector3 = Vector3(-ko.z, 0, ko.x).normalized()
	var hb := [["Hips", 1.0]]
	P._boxr(k, kc[0], kx * 0.012, Vector3(0, 0.012, 0), ko * 0.01, pk.darkened(0.05), hb, 0.5)
	for sg2 in [1.0, -1.0]:
		P._boxr(k, (kc[0] as Vector3) + kx * sg2 * 0.022 + Vector3(0, 0.004, 0), kx * 0.016, Vector3(0, 0.01, 0), ko * 0.006, pk, hb, 0.55)
		var tl := []
		for i in 8:
			var t := float(i) / 7.0
			tl.append((kc[0] as Vector3) + kx * sg2 * lerpf(0.004, 0.02, t) + Vector3(0, -lerpf(0.01, 0.14, t), 0) + ko * (0.012 + 0.01 * t))
		P._tb(k, tl, func(_s, _a): return 0.004, func(_s, _a, _p): return pk.darkened(0.04), func(_s, p): return esk.call(p), 8)
	P._cur_hem = fh


# ------------------------------------------------------------------ Sango Haori (ref Nanashi.webp): yüksek dik yakalı kısa kollu mercan rengi ceket (yakadan göğse kapalı, karında açılıp
## arkada ve yanlarda dize inen kuyruk; krem biye, kol ağzında pul deseni), çıplak bel, siyah dirsek kolluğu, parmaksız eldiven, açık pembe şort,
## altında diz boyu siyah tayt, kahve diz çizmesi. Kadın
static func _sango(k) -> void:
	var co := Color(0.86, 0.47, 0.4)
	var cr := Color(0.93, 0.87, 0.76)
	var pk := Color(0.94, 0.8, 0.76)
	var bk := Color(0.15, 0.15, 0.17)
	var bt := Color(0.33, 0.21, 0.17)
	var skc: Color = Q._skc(k)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	R._bare_torso(k, b, H - 0.02, false)
	K._seat(k, b, pk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.8 if sd == "Left" else 2.0
		P._lt(k, le, func(s, a): return 0.0035 + 0.0012 * sin(float(a) * 3.0 + float(s) * 30.0 + sv) * exp(-pow((float(s) - kn) / 0.06, 2.0)), func(_s, a, ins):
			return bk.darkened(0.3) if ins else bk.lightened(0.05 * maxf(0.0, cos(float(a)))), 0.0, kn + 0.03, 30, 18)
		P._bare(k, le, skc, kn + 0.02, kn + 0.12)
		AJ._boot(k, le, kn + 0.09, bt, bt.darkened(0.25))
		var s1: float = kn * 0.36
		var ad: Callable = R._short_leg(k, le, pk, s1, 0.014, 0.01, sv)
		R._hem_roll(k, le, ad, s1, pk.darkened(0.05), 0.016, 0.0018)
	# ceket: göğüste kapalı, karında açılır, arkada dize iner
	var hem := func(a: float) -> float:
		var u: float = absf(a)
		return lerpf(C - 0.07, KN + 0.06, smoothstep(0.55, 1.6, u))
	var tl: float = KN + 0.06
	var keys := [P._kp(nk, N + 0.006, 0.024), [N - 0.055, ch.x * 1.0, ch.y * 0.96, ch.z * 1.05], P._kp(ch, C - 0.03, 0.026), P._kp(wa, H + 0.12, 0.034), P._kp(hp, H - 0.04, 0.05),
		[tl, hp.x + 0.09, hp.y + 0.07, hp.z - 0.11]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H - y) / (H - tl), 0.0, 1.0)
		return t * (0.02 * sin(a * 6.0 + 0.4) + 0.008 * sin(a * 11.0 + 1.3)) + (1.0 - t) * 0.004 * sin(a * 5.0 + y * 11.0)
	var csk := func(p): return Q._csk(k, p, tl)
	var opn := func(v: float) -> float:
		return 0.004 + 0.4 * smoothstep(0.72, 1.0, v)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 46, "na": 104, "rng": func(v): var e: float = opn.call(float(v)); return Vector2(e, TAU - e),
		"top": func(_a): return N + 0.006, "hem": func(a): return hem.call(float(wrapf(float(a), -PI, PI))), "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(co, ff.call(float(a), float(y)), 6.0), "gain": 6.0, "th": 0.005, "inner": co.darkened(0.3), "skin": csk})
	for ed in [g["ea"], g["eb"], g["hem"]]:
		P._bd(k, ed, 0.004, 0.0022, cr, false, csk, 0.0)
	# önde verev kapanış: yakanın solundan göğüs ortasına
	Q._run(k, keys, ff, [Vector2(0.4, N - 0.01), Vector2(0.18, C + 0.02), Vector2(0.02, C - 0.04)], 0.004, 0.003, 0.002, cr, csk, 8)
	AJ._stand(k, nk, 0.075, 0.25, co, co.darkened(0.2), 0.03, 0.01)
	# kollar: kısa kol (ağzında pul deseni), siyah dirsek kolluğu, parmaksız eldiven
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1 := 0.4
		R._arm_skin(k, ar, 0.0)
		P._lt(k, ar, func(_s, _a): return 0.004, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, s1 - 0.08, en + 0.04, 16, 18)
		var sh := func(s: float, a: float) -> float: return 0.02 + 0.012 * smoothstep(0.05, s1, s) + 0.003 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins):
			if ins:
				return co.darkened(0.35)
			var sc: bool = float(s) > s1 - 0.12 and sin(float(a) * 7.0 + float(s) * 90.0) > 0.6
			return (co.lightened(0.12) if sc else P._fs(co, 0.003 * P._lf(float(s), float(a), sv), 16.0)), 0.0, s1, 18, 26, 0.03)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0018, func(_s, _a, ins): return co.darkened(0.3) if ins else cr, s1 - 0.018, s1 + 0.001, 3, 26)
		k.fingerless(sd, bt)
	P._cur_hem = tl


## altın zırh deseni: koyu çizgili girdaplar (u, v yüzey koordinatı)
static func _swirl(u: float, v: float) -> float:
	var cu: float = fposmod(u, 0.5) - 0.25
	var cv: float = fposmod(v + 0.25 * floorf(u / 0.5), 0.5) - 0.25
	var r: float = sqrt(cu * cu + cv * cv)
	var ang: float = atan2(cv, cu)
	var w: float = 0.5 + 0.5 * sin(r * 75.0 - ang * 2.0)
	return smoothstep(0.8, 0.93, w) * (1.0 - smoothstep(0.2, 0.25, r))


# ------------------------------------------------------------------ Kinrin Yoroi (ref Lars.webp): yatay pullu (lamel) kırmızı uzun zırh-cübbe; boyuna dik yüksek yaka, göğüs V açık,
## sol yanda belden aşağı yırtmaç (içi koyu yeşil), gri-beyaz kuşak + yana sarkan uç, kollarda ve bacaklarda koyu yeşil üstüne altın girdaplı zırh,
## yeşil eldiven, kırmızı uçlu ayakkabı
static func _kinrin(k) -> void:
	var rd := Color(0.5, 0.09, 0.08)
	var gn := Color(0.2, 0.25, 0.17)
	var gd := Color(0.78, 0.63, 0.25)
	var sa := Color(0.78, 0.8, 0.74)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var gcol := func(u: float, v: float) -> Color: return gd.darkened(0.55 * _swirl(u, v)).darkened(0.08 * sin(v * 9.0))
	R._bare_torso(k, b, C - 0.06, true)
	K._seat(k, b, gn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, gn, 0.012, 0.014, 0.9, 1.2 if sd == "Left" else 2.3)
		# altın zırh: uyluk dış yüzü ve baldır
		P._lt(k, le, func(s, _a): return 0.022 + 0.004 * sin(float(s) * 9.0), func(s, a, ins): return gd.darkened(0.5) if ins else gcol.call(float(a) / TAU * 2.0, float(s) * 3.0), kn + 0.04, 0.93, 26, 26)
		P._lt(k, le, func(s, _a): return 0.024, func(s, a, ins): return gd.darkened(0.5) if ins else gcol.call(float(a) / TAU * 2.0 + 0.4, float(s) * 3.0), 0.2, kn - 0.06, 18, 26)
		# kırmızı ayakkabı konçu
		P._lt(k, le, func(s, _a): return 0.012 + 0.004 * smoothstep(0.9, 0.97, float(s)), func(_s, _a, ins): return rd.darkened(0.4) if ins else rd, 0.94, 0.995, 8, 20)
		Q._ring_on(k, le, 0.93, func(_s, _a): return 0.018, 0.006, gn.darkened(0.1), 0.003)
	var hem: float = lerpf(KN, F, 0.55)
	var keys := [P._kp(nk, N + 0.012, 0.03), [N - 0.055, ch.x * 1.0, ch.y * 0.95, ch.z * 1.05], P._kp(ch, C - 0.03, 0.034), P._kp(wa, H + 0.12, 0.045), P._kp(hp, H - 0.04, 0.05),
		[KN + 0.05, hp.x + 0.085, hp.y + 0.075, hp.z - 0.1], [hem, hp.x + 0.115, hp.y + 0.085, hp.z - 0.13]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H + 0.03 - y) / (H + 0.03 - hem), 0.0, 1.0)
		return pow(t, 0.9) * (0.02 * sin(a * 6.0 + 0.6) + 0.01 * sin(a * 11.0 + 1.9)) + 0.003 * smoothstep(0.6, 1.0, fposmod(y * 130.0, 1.0))
	var csk := func(p): return Q._csk(k, p, hem)
	# önde V açıklık, solda yırtmaç
	var opn := func(v: float) -> float:
		var y: float = lerpf(N + 0.012, hem, v)
		return 0.004 + 0.4 * smoothstep(C - 0.07, N - 0.02, y)
	var slit := func(v: float) -> float:
		var y: float = lerpf(N + 0.012, hem, v)
		return 0.004 + 0.3 * smoothstep(H - 0.05, H - 0.3, y)
	var lam := func(a: float, y: float) -> Color:
		var ln: float = smoothstep(0.8, 0.95, fposmod(y * 130.0, 1.0))
		var vs: float = smoothstep(0.92, 0.98, cos(a * 9.0)) * 0.6
		return P._fs(rd, ff.call(a, y), 5.0).darkened(0.45 * maxf(ln, vs * float(y > H)))
	var gs := []
	for pn in 2:
		gs.append(P._cl(k, {"keys": keys, "ny": 56, "na": 60, "rng": func(v): var e: float = opn.call(float(v)); var sl: float = slit.call(float(v)); return Vector2(e, PI * 0.5 - sl) if pn == 0 else Vector2(PI * 0.5 + sl, TAU - e),
			"top": func(_a): return N + 0.012, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
			"col": func(a, y, _v): return lam.call(float(a), float(y)), "gain": 5.0, "th": 0.007, "inner": gn, "skin": csk}))
	for ed in [gs[0]["ea"], gs[1]["eb"], gs[0]["hem"], gs[1]["hem"]]:
		P._bd(k, ed, 0.004, 0.0022, gd.darkened(0.15), false, csk, 0.0)
	# yüksek dik yaka (içi koyu yeşil)
	AJ._stand(k, nk, 0.1, 0.5, rd, gn, 0.034, 0.012)
	# kuşak + sağa sarkan uç
	var obk := [P._kp(wa, H + 0.12, 0.052), P._kp(wa, H + 0.0, 0.062)]
	var by: float = H + 0.06
	P._sash(k, obk, by, 0.034, 0.01, sa, 0.2)
	for du in [0.0, 0.1]:
		Q._run(k, keys, ff, [Vector2(-1.15 - du, by - 0.02), Vector2(-1.2 - du, H - 0.15), Vector2(-1.25 - du * 1.4, hem + 0.06)], 0.012, 0.006, 0.003, sa.darkened(0.05 + du * 0.4), csk, 18)
	# altın kolye
	var pc: Array = Q._spt(keys, ff, 0.0, C - 0.0, 0.0)
	P._boxr(k, pc[0], Vector3(0.022, 0, 0), Vector3(0, 0.022, 0), (pc[1] as Vector3) * 0.006, gd, k.torso_skin(C), 0.9)
	# kollar: kırmızı geniş kol dirseğe, ön kolda altın zırh, yeşil eldiven
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sv: float = 1.6 if sd == "Left" else 0.5
		var s1: float = en + 0.06
		var sh := func(s: float, a: float) -> float: return 0.016 + 0.018 * smoothstep(0.1, s1, s) + 0.004 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return gn if ins else lam.call(float(a), H + 0.4 - float(s) * 0.4), 0.0, s1, 26, 24, 0.03)
		P._lt(k, ar, func(_s, _a): return 0.006, func(_s, _a, ins): return gn.darkened(0.3) if ins else gn, 0.35, 0.96, 20, 18)
		P._lt(k, ar, func(s, _a): return 0.013 + 0.004 * smoothstep(en + 0.05, 0.9, float(s)), func(s, a, ins): return gd.darkened(0.5) if ins else gcol.call(float(a) / TAU * 2.0, float(s) * 4.0), en + 0.08, 0.93, 22, 24)
		Z._glove_full(k, sd, gn)
	P._cur_hem = hem


## sargı rengi: eğik turlar arasında koyu çizgi + tur başına hafif ton farkı
static func _band_col(col: Color, y: float, a: float, rate: float, tilt: float) -> Color:
	var t: float = y * rate + a * tilt
	var f: float = fposmod(t, 1.0)
	var tone: float = 0.035 * sin(floorf(t) * 2.7)
	var edge: float = smoothstep(0.88, 0.94, f) * (1.0 - smoothstep(0.97, 1.0, f))
	return col.darkened(maxf(0.0, tone) + 0.16 * edge + 0.14 * smoothstep(0.5, 0.9, f)).lightened(maxf(0.0, -tone))


## göğüste çapraz sargı: önde iki yandan merkeze inen (V), arkada ters V eğim
static func _xa(a: float) -> float:
	var aw: float = absf(a)
	return aw if aw < PI * 0.5 else PI - aw


# ------------------------------------------------------------------ Hōtai Shōzoku (ref Second_Tsuchi.webp): boyundan bileklere ve ellere kadar gövdeyi saran eğik gri-beyaz sargı turları,
## boğaz yüksek sargılı, bol haki şalvar (dizden aşağı sargıya sokulu), baldırdan ayak bileğine sargı
static func _hotai(k) -> void:
	var bw := Color(0.78, 0.79, 0.72)
	var kh := Color(0.25, 0.27, 0.2)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var nk: Vector3 = b["nk"]
	var ch: Vector3 = b["ch"]
	# gövde sargısı: bedenin kendi kesitinden, tur sınırında hafif sırt
	var keys := P._neck_keys(k, nk, 0.01) + [[N - 0.05, ch.x * 0.86, ch.y * 0.84, ch.z * 0.92], P._kp(ch, C - 0.03, 0.011)]
	for y in [C - 0.12, H + 0.12, H + 0.04, H - 0.06]:
		keys.append(P._kp(k.M(y, k.UA if y > H else 0.3), y, 0.011))
	var ff := func(a: float, y: float) -> float: return 0.0028 * smoothstep(0.55, 0.9, fposmod(y * 30.0 + _xa(a) * 0.9, 1.0))
	SE.body_layer(k, keys, 72, 72, func(i, _j, p): return _band_col(bw, float(p.y), _xa(TAU * float(i) / 56.0 - PI), 30.0, 0.9), ff)
	X._neck(k, b, bw, 0.09, false)
	K._seat(k, b, kh)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.1 if sd == "Left" else 2.4
		var s1: float = kn + 0.22
		# baldır sargısı
		P._lt(k, le, func(s, a): return 0.008 + 0.0022 * smoothstep(0.55, 0.9, fposmod(float(s) * 40.0 + float(a) * 0.3, 1.0)), func(s, a, ins):
			return bw.darkened(0.3) if ins else _band_col(bw, float(s), float(a), 40.0, 0.3), kn + 0.12, 0.995, 48, 20)
		# bol şalvar: dizin altında büzülüp sargıya girer
		var pa := func(s: float, a: float) -> float:
			var bag: float = 0.045 * exp(-pow((s - kn + 0.05) / 0.26, 2.0))
			return 0.012 + bag - 0.03 * smoothstep(s1 - 0.12, s1, s) * (0.5 + bag * 10.0) + 0.006 * P._lf(s, a, sv) + 0.005 * sin(a * 3.0 + s * 28.0 + sv) * smoothstep(kn - 0.1, kn + 0.1, s)
		P._lt(k, le, pa, func(s, a, ins): return kh.darkened(0.4) if ins else P._fs(kh, float(pa.call(float(s), float(a))) - 0.012, 8.0), 0.0, s1, 40, 22)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		P._lt(k, ar, func(s, a): return 0.005 + 0.0022 * smoothstep(0.55, 0.9, fposmod(float(s) * 30.0 + float(a) * 0.35, 1.0)), func(s, a, ins):
			return bw.darkened(0.3) if ins else _band_col(bw, float(s), float(a), 30.0, 0.35), 0.0, 0.985, 60, 22)
		AJ._hand_wrap(k, sd, bw)
	P._cur_hem = H - 0.06


# ------------------------------------------------------------------ Bōsha Koromo (ref Obito_Rampaging.webp): diz altına inen koyu kül-kahve geniş cübbe (içi açık gri), boyna düşmüş kapüşon,
## çok geniş yenler, altında boydan beyaz gövde (beyaz kollar ve eller, beyaz bol pantolon dizde büzülü, beyaz ayak); sırttan omuz üstüne kıvrılan beyaz boynuzlar
static func _bosha(k) -> void:
	var dk := Color(0.27, 0.24, 0.23)
	var lg := Color(0.74, 0.74, 0.72)
	var wh := Color(0.9, 0.9, 0.87)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i, _j, _p): return wh, 0.006)
	K._seat(k, b, wh)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, wh, 0.011, 0.016, kn + 0.08, 1.0 if sd == "Left" else 2.2)
		P._lt(k, le, func(s, a): return 0.003 + 0.004 * smoothstep(kn + 0.12, kn + 0.06, float(s)) + 0.001 * sin(float(a) * 3.0 + float(s) * 30.0), func(_s, _a, ins): return wh.darkened(0.3) if ins else wh.darkened(0.04), kn + 0.04, 0.995, 30, 18)
	var hem: float = lerpf(KN, F, 0.25)
	var keys := [P._kp(nk, N + 0.012, 0.03), [N - 0.055, ch.x * 1.02, ch.y * 0.97, ch.z * 1.06], P._kp(ch, C - 0.03, 0.036), P._kp(wa, H + 0.12, 0.05), P._kp(hp, H - 0.04, 0.056),
		[KN + 0.05, hp.x + 0.095, hp.y + 0.08, hp.z - 0.11], [hem, hp.x + 0.12, hp.y + 0.095, hp.z - 0.14]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((C - y) / (C - hem), 0.0, 1.0)
		return pow(t, 0.8) * (0.03 * sin(a * 5.0 + 0.6) + 0.012 * sin(a * 9.0 + 1.9)) + (1.0 - t) * 0.005 * sin(a * 5.0 + y * 9.0)
	var csk := func(p): return Q._csk(k, p, hem)
	var opn := func(v: float) -> float:
		var y: float = lerpf(N + 0.012, hem, v)
		return 0.06 + 0.1 * smoothstep(H, hem, y)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 50, "na": 100, "rng": func(v): var e: float = opn.call(float(v)); return Vector2(e, TAU - e),
		"top": func(_a): return N + 0.012, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(dk, ff.call(float(a), float(y)), 5.0), "gain": 5.0, "th": 0.007, "inner": lg, "skin": csk})
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.004, 0.0024, dk.lightened(0.06), false, csk, 0.0)
	var hm := []
	for p in g["hem"]:
		hm.append((p as Vector3) + Vector3(0, 0.012, 0))
	P._bd(k, hm, 0.0035, 0.002, lg, false, csk)
	# boyna düşmüş kapüşon
	Y._hood_down(k, b, keys, dk, 0.4, 0.075, lg)
	# çok geniş yenler (içi açık gri), altta beyaz kol ve el
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sg: float = ar["sg"]
		var sv: float = 2.0 if sd == "Left" else 0.8
		var s1 := 0.86
		var sf := func(s: float, a: float) -> float:
			var fl: float = smoothstep(0.08, s1, s)
			var hang: float = maxf(0.0, -sin(a) * sg)
			return 0.02 + 0.06 * fl + 0.04 * fl * hang * hang + (0.003 + 0.008 * fl) * P._lf(s, a, sv) + 0.006 * exp(-pow((s - en) / 0.08, 2.0)) * sin(a * 3.0 + s * 30.0)
		P._lt(k, ar, sf, func(s, a, ins): return lg if ins else P._fs(dk, float(sf.call(float(s), float(a))) - 0.02 - 0.06 * smoothstep(0.08, s1, float(s)), 9.0), 0.0, s1, 30, 26, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sf.call(float(s), float(a))) - 0.006, lg, 0.45, s1, 12, 26)
		P._lt(k, ar, func(_s, _a): return 0.003, func(_s, _a, ins): return wh.darkened(0.3) if ins else wh.darkened(0.03), 0.3, 0.985, 24, 16)
		Z._glove_full(k, sd, wh.darkened(0.03))
	# sırttan çıkan beyaz boynuzlar: kürek kemiği hizasından omuz üstüne kıvrılır
	var bsk: Array = k.torso_skin(N - 0.04)
	for e in [[-1.0, 0.34, 1.0], [-0.55, 0.44, 1.1], [0.0, 0.3, 1.0], [0.55, 0.44, 1.1], [1.0, 0.34, 1.0]]:
		var u: float = float(e[0])
		var root: Array = Q._spt(keys, ff, PI - u * 0.55, N - 0.06, 0.02)
		var o: Vector3 = root[1]
		var side: Vector3 = Vector3(-o.z, 0, o.x).normalized()
		var L: float = float(e[1]) * float(e[2])
		var pts := []
		for i in 14:
			var t := float(i) / 13.0
			var up: float = L * (0.55 * t + 0.1 * t * t)
			pts.append((root[0] as Vector3) + o * (0.02 + 0.06 * sin(t * PI * 0.8)) + Vector3(0, up, 0) + side * signf(u + 0.001) * L * 1.1 * t * t * (0.2 + absf(u)) * float(absf(u) > 0.01))
		P._tb(k, pts, func(s, _a): return lerpf(0.032, 0.003, pow(float(s), 0.8)), func(_s, _a, _p): return wh.darkened(0.02), func(_s, _p): return bsk, 10)
	P._cur_hem = hem


# ------------------------------------------------------------------ Hyūga Maedare (ref Neji.webp): kruvaze krem üst (sağ kanat sola biner, boyun V), bileğe inen geniş krem kollar,
## geniş koyu haki kuşak, kuşaktan diz altına inen önde ve arkada iki ayrı haki önlük (yanları açık), krem bol pantolon, koyu sandalet
static func _maedare(k) -> void:
	var cr := Color(0.86, 0.85, 0.79)
	var ol := Color(0.36, 0.35, 0.27)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	K._seat(k, b, cr)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		K._pant(k, le, cr, 0.011, 0.012, 0.93, 1.0 if sd == "Left" else 2.2)
	# üst: kalçaya iner, boyunda V
	var th: float = H - 0.05
	var tk := [P._kp(nk, N + 0.006, 0.022), [N - 0.055, ch.x * 1.0, ch.y * 0.98, ch.z * 1.05], P._kp(ch, C - 0.03, 0.026), P._kp(wa, H + 0.12, 0.03), P._kp(k.M(th, 0.3), th, 0.036)]
	var vt := func(a: float) -> float: return lerpf(C + 0.085, N + 0.006, smoothstep(0.0, 0.5, absf(a)))
	var tf := func(a: float, y: float, _v: float) -> float: return 0.007 * sin(a * 5.0 + y * 13.0) * smoothstep(N - 0.02, C - 0.04, y)
	var tg: Dictionary = P._cl(k, {"keys": tk, "ny": 32, "na": 90, "top": func(a): return vt.call(float(a)), "hem": func(_a): return th, "fold": tf, "col": func(_a, _y, _v): return cr, "gain": 7.0, "th": 0.005, "skin": func(p): return k.cloth_skin(p, th)})
	AK._v_skin(k, b, C + 0.075)
	P._bd(k, tg["top"], 0.006, 0.003, cr.darkened(0.06), true, tsk, 0.3)
	Q._run(k, tk, Callable(), [Vector2(-0.02, C + 0.085), Vector2(0.18, C - 0.0), Vector2(0.3, H + 0.13)], 0.003, 0.004, 0.002, cr.darkened(0.16), tsk, 8)
	# geniş kuşak
	var obk := [P._kp(wa, H + 0.14, 0.04), P._kp(k.M(H - 0.0, 0.3), H - 0.0, 0.046)]
	P._sash(k, obk, H + 0.07, 0.07, 0.009, ol, 0.0)
	# önde ve arkada önlük
	var ah: float = lerpf(KN, F, 0.2)
	var ak := [P._kp(k.M(H + 0.0, 0.3), H + 0.0, 0.05), P._kp(hp, H - 0.06, 0.056), [KN + 0.05, hp.x + 0.08, hp.y + 0.07, hp.z - 0.1], [ah, hp.x + 0.1, hp.y + 0.08, hp.z - 0.12]]
	var af := func(a: float, y: float, _v: float) -> float:
		var t: float = clampf((H - y) / (H - ah), 0.0, 1.0)
		return t * (0.012 * sin(a * 6.0 + 0.4) + 0.006 * sin(a * 11.0 + 1.3))
	var ask := func(p): return Q._csk(k, p, ah)
	for rg in [Vector2(-1.05, 1.05), Vector2(PI - 1.0, PI + 1.0)]:
		var ag: Dictionary = P._cl(k, {"keys": ak, "ny": 30, "na": 40, "rng": func(_v): return rg, "top": func(_a): return H + 0.01, "hem": func(_a): return ah, "fold": af,
			"col": func(a, y, v): return P._fs(ol, af.call(float(a), float(y), float(v)), 8.0), "gain": 8.0, "th": 0.006, "inner": ol.darkened(0.3), "skin": ask})
		for ed in [ag["ea"], ag["eb"], ag["hem"]]:
			P._bd(k, ed, 0.003, 0.0018, ol.darkened(0.12), false, ask, 0.0)
	# geniş uzun kollar
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		var sg: float = ar["sg"]
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1 := 0.95
		var sh := func(s: float, a: float) -> float:
			var fl: float = smoothstep(0.1, s1, s)
			return 0.014 + 0.026 * fl + 0.012 * fl * pow(maxf(0.0, -sin(a) * sg), 2.0) + 0.004 * P._lf(s, a, sv) + 0.004 * exp(-pow((s - en) / 0.08, 2.0)) * sin(a * 3.0 + s * 30.0)
		P._lt(k, ar, sh, func(s, a, ins): return cr.darkened(0.3) if ins else P._fs(cr, 0.004 * P._lf(float(s), float(a), sv), 14.0), 0.0, s1, 30, 24, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.005, cr.darkened(0.25), 0.6, s1, 10, 24)
		R._arm_skin(k, ar, 0.7)
	P._cur_hem = ah
