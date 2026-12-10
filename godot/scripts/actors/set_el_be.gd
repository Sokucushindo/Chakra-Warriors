extends RefCounted
## Elle modellenmiş setler, parti be: Desktop/kiyafet çocuk (genin, ilk seri) görselleri (2026-12-10).
## ss_kegawa_koto (Hinata_(Kid).webp: kürk etekli krem fermuarlı ceket), ss_shoku_haori (Choji_(Kid).webp: kısa kollu yeşil haori +
## 食 yazılı beyaz iç + uzun beyaz atkı + kahve şort), ss_takaeri_koto (Shino_(Kid).webp: ağzı örten çok yüksek yakalı açık yeşil-gri palto),
## ss_momo_tofuku (Tenten_(Kid).webp: kırmızı biyeli pembe kolsuz Çin yakalı üst + bol petrol pantolon), ss_hai_paka (Kiba_(Kid).webp:
## kürk manşetli gri kapüşonlu ceket), ss_kuro_kugutsu_ko (Kankuro_(Young).webp: siyah tulum, kulaklı başlık = alın bandı takılışı "kankuro").
## Kumaş / uzuv yardımcıları parti e (P) dosyasından; çizgi / kürk / sarkan şerit diğer partilerden.
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const X = preload("res://scripts/actors/set_el_x.gd")
const AK = preload("res://scripts/actors/set_el_ak.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const M = preload("res://scripts/actors/set_el_m.gd")
const B = preload("res://scripts/actors/set_el_b.gd")

const DONE := ["ss_kegawa_koto", "ss_shoku_haori", "ss_takaeri_koto", "ss_momo_tofuku", "ss_hai_paka", "ss_kuro_kugutsu_ko"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_kegawa_koto": _kegawa(k)
		"ss_shoku_haori": _shoku(k)
		"ss_takaeri_koto": _takaeri(k)
		"ss_momo_tofuku": _momo(k)
		"ss_hai_paka": _hai_paka(k)
		"ss_kuro_kugutsu_ko": _kugutsu_ko(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Uzuv çevresinde halka (kürk / manşet yolu)
static func _ring(l: Dictionary, s: float, pad: float, n := 26) -> Array:
	var out := []
	var d: Vector3 = P._ld(l, s)
	var fw: Vector3 = (Vector3.BACK - d * d.dot(Vector3.BACK)).normalized()
	var ri: Vector3 = (-d).cross(fw).normalized()
	for i in n:
		var t: float = TAU * i / float(n)
		out.append(P._lp(l, s) + (ri * sin(t) + fw * cos(t)) * (P._lr(l, s) + pad))
	return out


## Diz altında biten pantolon + çıplak baldır (çocuk genin kesimi)
static func _capri(k, le: Dictionary, col: Color, s1: float, sv: float) -> void:
	var skc: Color = Q._skc(k)
	var ad: Callable = R._short_leg(k, le, col, s1, 0.014, 0.016, sv)
	R._hem_roll(k, le, ad, s1, col.darkened(0.08), 0.02, 0.002)
	P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, s1 - 0.03, 0.99, 16, 22)


## Kalçaya / uyluğa inen fermuarlı ceket gövdesi; döner: {g, keys, ff, csk}
static func _jacket(k, b: Dictionary, col: Color, hem: float, flare: float, open_y := -1.0, colf := Callable()) -> Dictionary:
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	var keys := [P._kp(nk, N + 0.006, 0.03), [N - 0.055, ch.x * 1.02, ch.y * 0.98, ch.z * 1.07], P._kp(ch, C - 0.03, 0.034), P._kp(wa, H + 0.12, 0.04), P._kp(hp, H - 0.03, 0.05)]
	if hem < H - 0.08:
		keys.append([lerpf(H - 0.03, hem, 0.5), hp.x + 0.06 + flare * 0.5, hp.y + 0.06, hp.z - 0.07])
		keys.append([hem, hp.x + 0.07 + flare, hp.y + 0.07 + flare * 0.5, hp.z - 0.09])
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return t * (0.012 * sin(a * 6.0 + 0.4) + 0.006 * sin(a * 11.0 + 1.3)) + (1.0 - t) * 0.006 * sin(a * 5.0 + y * 12.0) * smoothstep(N - 0.02, C - 0.04, y)
	var csk := func(p): return Q._csk(k, p, hem) if hem < H - 0.08 else k.cloth_skin(p, hem)
	var o := {"keys": keys, "ny": 40, "na": 96, "top": func(_a): return N + 0.006, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return colf.call(float(a), float(y), float(ff.call(float(a), float(y)))) if colf.is_valid() else P._fs(col, ff.call(float(a), float(y)), 7.0), "gain": 7.0, "th": 0.006, "inner": col.darkened(0.3), "skin": csk}
	if open_y > -1.0:   # önü bu yükseklikten aşağı açık
		var y0: float = open_y
		o["rng"] = func(v):
			var y: float = lerpf(N + 0.006, hem, float(v))
			var e: float = 0.004 + 0.22 * smoothstep(y0, hem, y)
			return Vector2(e, TAU - e)
	var g: Dictionary = P._cl(k, o)
	return {"g": g, "keys": keys, "ff": ff, "csk": csk}


## Uzun kol (bileğe), hafif bol; s1 kol ağzı
static func _sleeve(k, ar: Dictionary, col: Color, s1: float, base: float, wide: float, sv: float) -> Callable:
	var en: float = ar["kn"]
	var sh := func(s: float, a: float) -> float:
		return base + wide * smoothstep(0.1, s1, s) + 0.004 * P._lf(s, a, sv) + 0.005 * exp(-pow((s - en) / 0.08, 2.0)) * sin(a * 3.0 + s * 30.0)
	P._lt(k, ar, sh, func(s, a, ins): return col.darkened(0.3) if ins else P._fs(col, 0.004 * P._lf(float(s), float(a), sv), 14.0), 0.0, s1, 28, 22, 0.03)
	return sh


# ------------------------------------------------------------------ Kegawa Kōto (ref Hinata_(Kid).webp): uyluğa inen bol krem ceket, önde fermuar,
## dik yuvarlak yaka, kollarda kırmızı halkalı sarı arma, etekte kalın beyaz kürk; lacivert-gri pantolon dizin altında biter, sağ uylukta
## sargılı kese bandı, lacivert sandalet
static func _kegawa(k) -> void:
	var cr := Color(0.84, 0.79, 0.7)
	var fu := Color(0.95, 0.94, 0.92)
	var pn := Color(0.27, 0.29, 0.36)
	var wr := Color(0.86, 0.86, 0.84)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		_capri(k, le, pn, kn + 0.26, 1.0 if sd == "Left" else 2.3)
		if sd == "Right":   # uylukta kese bandı: iki sargı turu
			P._wraps(k, le, kn * 0.5, kn * 0.78, 4, 0.02, 0.012, wr, 0.014)
	var hem: float = lerpf(H, KN, 0.3)
	var j: Dictionary = _jacket(k, b, cr, hem, 0.03)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.05)], 0.0036, 0.003, 0.0016, cr.darkened(0.22), csk, 12)
	X._neck(k, b, cr, 0.045, true)
	# etek kürkü
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.012, 0))
	M._fur(k, hm, 0.03, fu, func(p: Vector3) -> Array: return csk.call(p), 0.7)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = _sleeve(k, ar, cr, 0.95, 0.018, 0.012, sv)
		R._arm_skin(k, ar, 0.8)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.0015, func(_s, _a, ins): return cr.darkened(0.3) if ins else cr.darkened(0.08), 0.92, 0.955, 3, 22)
		# kol arması: dış yüzde kırmızı halka içinde sarı disk
		M._lpatch(k, ar, 0.18, 0.3, 1.0 if sd == "Left" else -2.1, 2.1 if sd == "Left" else -1.0, sh, Color(0.86, 0.62, 0.2), Color(0.62, 0.14, 0.12))
	P._cur_hem = hem


# ------------------------------------------------------------------ Shoku Haori (ref Choji_(Kid).webp): kalçayı geçen önü açık kısa kollu yeşil haori
## (koyu biye), içinde ortasında kırmızı 食 işaretli beyaz tişört, boynu bir kez dolanıp önden dize sarkan uzun beyaz atkı, diz altına inen kahve
## şort, baldırda beyaz sargı, sağ ön kolda sargı
static func _shoku(k) -> void:
	var gn := Color(0.27, 0.48, 0.32)
	var wh := Color(0.93, 0.92, 0.88)
	var rd := Color(0.66, 0.16, 0.14)
	var br := Color(0.42, 0.33, 0.22)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	K._seat(k, b, br)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		_capri(k, le, br, kn + 0.14, 1.2 if sd == "Left" else 2.6)
		P._wraps(k, le, kn + 0.24, 0.95, 9, 0.006, 0.0125, wh, 0.016)
	# iç tişört + 食 işareti (kare çerçeve, üç yatay çizgi, ortada dikey)
	var ik := [P._kp(nk, N - 0.01, 0.012), [N - 0.055, ch.x * 0.98, ch.y * 0.97, ch.z * 1.04], P._kp(ch, C - 0.03, 0.016), P._kp(wa, H + 0.12, 0.02), P._kp(k.M(H - 0.02, 0.3), H - 0.02, 0.024)]
	P._cl(k, {"keys": ik, "ny": 26, "na": 72, "top": func(a): return lerpf(N - 0.045, N - 0.012, smoothstep(0.0, 1.0, absf(float(a)))), "hem": func(_a): return H - 0.02,
		"fold": func(a, y, _v): return 0.004 * sin(float(a) * 5.0 + float(y) * 12.0), "col": func(_a, _y, _v): return wh, "gain": 5.0, "th": 0.004, "skin": func(p): return k.cloth_skin(p, H - 0.02)})
	AK._v_skin(k, b, N - 0.06)
	var cy: float = lerpf(C, H, 0.25)
	for e in [[-0.16, 0.16, cy + 0.07, cy + 0.07], [-0.16, 0.16, cy - 0.07, cy - 0.07], [-0.16, -0.16, cy + 0.07, cy - 0.07], [0.16, 0.16, cy + 0.07, cy - 0.07],
			[-0.11, 0.11, cy + 0.02, cy + 0.02], [-0.11, 0.11, cy - 0.025, cy - 0.025], [0.0, 0.0, cy + 0.07, cy - 0.07]]:
		Q._run(k, ik, Callable(), [Vector2(float(e[0]), float(e[2])), Vector2(float(e[1]), float(e[3]))], 0.0045, 0.0045, 0.0022, rd, tsk, 4)
	# haori: önü açık, kalçayı geçer
	var hem: float = lerpf(H, KN, 0.35)
	var j: Dictionary = _jacket(k, b, gn, hem, 0.04, N - 0.02)
	var g: Dictionary = j["g"]
	var csk: Callable = j["csk"]
	for ed in [g["ea"], g["eb"], g["hem"]]:
		P._bd(k, ed, 0.005, 0.0025, gn.darkened(0.22), false, csk, 0.0)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var s1 := 0.42
		var sh: Callable = _sleeve(k, ar, gn, s1, 0.022, 0.014, sv)
		R._arm_skin(k, ar, s1 - 0.05)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return gn.darkened(0.3) if ins else gn.darkened(0.22), s1 - 0.03, s1 + 0.002, 3, 22)
		if sd == "Right":
			P._wraps(k, ar, 0.62, 0.92, 8, 0.004, 0.012, wh, 0.014)
	# atkı: boyunda kalın tur + önden dize sarkan iki uç (biri uzun)
	var r1 := []
	for i in 48:
		var a := TAU * i / 48.0 - PI
		var q: Vector2 = SE.El.sup(a, nk.x + 0.05, nk.y + 0.045, nk.z - 0.05)
		r1.append(Vector3(q.x, N + 0.0 + 0.01 * cos(a), q.y))
	P._tb(k, r1, func(s, a): return 0.026 * (1.0 + 0.1 * sin(float(s) * TAU * 5.0 + float(a) * 2.0)), func(s, a, _p):
		return wh.darkened(0.14) if sin(float(s) * TAU * 5.0 + float(a) * 2.0) < -0.5 else wh, func(_s, _p): return [["UpperChest", 0.6], ["Neck", 0.4]], 14, true)
	var hk: Array = j["keys"]
	B._tail(k, hk, 0.34, N - 0.03, lerpf(hem, KN, 0.6), 0.08, 0.032, 0.006, 0.03, wh, csk)
	B._tail(k, hk, 0.2, N - 0.03, lerpf(H, hem, 0.6), 0.1, 0.03, 0.006, 0.036, wh.darkened(0.05), csk)
	P._cur_hem = hem


# ------------------------------------------------------------------ Takaeri Kōto (ref Shino_(Kid).webp): uyluk ortasına inen açık yeşil-gri palto,
## önde fermuar + ön kapama bandı, ağzı ve burnu örten çok yüksek dik yaka, bileği aşan bol kollar; dizin altına inen kahve pantolon, sağ
## uylukta sargı, lacivert sandalet
static func _takaeri(k) -> void:
	var co := Color(0.75, 0.81, 0.77)
	var pn := Color(0.38, 0.29, 0.23)
	var wr := Color(0.86, 0.86, 0.84)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		_capri(k, le, pn, kn + 0.22, 1.3 if sd == "Left" else 2.4)
		if sd == "Right":
			P._wraps(k, le, kn * 0.5, kn * 0.78, 4, 0.02, 0.012, wr, 0.014)
	var hem: float = lerpf(H, KN, 0.45)
	var j: Dictionary = _jacket(k, b, co, hem, 0.04)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.02)], 0.009, 0.0045, 0.0022, co.darkened(0.08), csk, 14)
	Q._run(k, keys, j["ff"], [Vector2(0.075, N - 0.01), Vector2(0.075, hem + 0.02)], 0.0016, 0.0052, 0.001, co.darkened(0.3), csk, 14)
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.008, 0))
	P._bd(k, hm, 0.003, 0.0016, co.darkened(0.2), false, csk)
	# cepler: iki yanda dikey cep ağzı
	for sg in [1.0, -1.0]:
		Q._run(k, keys, j["ff"], [Vector2(sg * 0.7, H - 0.02), Vector2(sg * 0.62, lerpf(H, hem, 0.6))], 0.0016, 0.0052, 0.001, co.darkened(0.3), csk, 6)
	# çok yüksek yaka: ağzı ve burnu örter
	X._neck(k, b, co, 0.16, true)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = _sleeve(k, ar, co, 1.0, 0.02, 0.016, sv)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.005, co.darkened(0.25), 0.7, 1.0, 10, 22)
	P._cur_hem = hem


# ------------------------------------------------------------------ Momo Tōfuku (ref Tenten_(Kid).webp): kalçaya inen pembe kolsuz üst, dik Çin
## yakası, sağ omuzdan koltuk altına inen düğmeli kapama, kol oyuklarında kalın kırmızı biye, yanlarda yırtmaç; bol koyu petrol pantolon
## baldırda büzgülü, belde bej bel çantası, lacivert sandalet
static func _momo(k) -> void:
	var pk := Color(0.93, 0.74, 0.76)
	var rd := Color(0.72, 0.16, 0.18)
	var pt := Color(0.18, 0.33, 0.35)
	var bg := Color(0.78, 0.71, 0.6)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var hp: Vector3 = b["hp"]
	var tsk := func(p): return k.torso_skin(p.y)
	K._seat(k, b, pt)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.1 if sd == "Left" else 2.4
		# bol pantolon: dizden sonra şişer, baldırın altında büzülür
		var s1: float = kn + 0.3
		var ad := func(s: float, a: float) -> float:
			return 0.02 + 0.016 * smoothstep(0.2, kn + 0.1, s) * (1.0 - smoothstep(s1 - 0.06, s1, s)) + 0.005 * P._lf(s, a, sv)
		P._lt(k, le, ad, func(s, a, ins): return pt.darkened(0.3) if ins else P._fs(pt, 0.005 * P._lf(float(s), float(a), sv), 12.0), 0.0, s1, 30, 22, 0.03)
		P._lt(k, le, func(s, a): return float(ad.call(float(s), float(a))) * 0.4, func(_s, _a, ins): return pt.darkened(0.3) if ins else pt.darkened(0.1), s1 - 0.02, s1 + 0.03, 4, 22)
		var skc: Color = Q._skc(k)
		P._lt(k, le, func(_s, _a): return 0.001, func(_s, _a, ins): return skc.darkened(0.3) if ins else skc, s1, 0.99, 12, 22)
	var hem: float = H - 0.06
	var j: Dictionary = _jacket(k, b, pk, hem, 0.0)
	var g: Dictionary = j["g"]
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	P._bd(k, g["hem"], 0.004, 0.002, rd, false, csk, 0.0)
	# Çin yakası + kapama (yakadan sağ koltuk altına) + düğmeler
	X._neck(k, b, pk, 0.04, true)
	Q._run(k, keys, j["ff"], [Vector2(0.0, N - 0.005), Vector2(-0.35, N - 0.045), Vector2(-1.15, C + 0.02), Vector2(-1.45, H + 0.12)], 0.0024, 0.0042, 0.0014, rd, tsk, 8)
	for e in [[-0.35, N - 0.045], [-1.0, C + 0.035], [-1.4, H + 0.16]]:
		var bk: Array = Q._spt(keys, j["ff"], float(e[0]), float(e[1]), 0.009)
		P._boxr(k, bk[0], Vector3(0.006, 0, 0), Vector3(0, 0.006, 0), (bk[1] as Vector3) * 0.004, rd.darkened(0.2), k.torso_skin(float(e[1])), 0.5)
	# kolsuz: kol oyuğu kırmızı biye (omuz başında), kollar çıplak
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		R._arm_skin(k, ar, 0.0)
		P._lt(k, ar, func(_s, _a): return 0.012, func(_s, _a, ins): return rd.darkened(0.3) if ins else rd, 0.0, 0.07, 4, 22)
	# 2026-12-10 kullanıcı: sağ arkadaki kare bel çantası kaldırıldı
	P._cur_hem = hem
	var _u = [hp, KN]


# ------------------------------------------------------------------ Hai Pāka (ref Kiba_(Kid).webp): kalçaya inen gri fermuarlı kapüşonlu ceket, kol
## ağızlarında kalın siyah kürk, kapüşon sırta düşmüş (kenarı kürk), iki cep; dizin altında biten koyu gri pantolon, lacivert sandalet
static func _hai_paka(k) -> void:
	var gy := Color(0.58, 0.59, 0.63)
	var fu := Color(0.16, 0.15, 0.15)
	var pn := Color(0.36, 0.35, 0.36)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var b: Dictionary = P._base(k)
	var nk: Vector3 = b["nk"]
	K._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		_capri(k, le, pn, kn + 0.24, 1.2 if sd == "Left" else 2.5)
	var hem: float = lerpf(H, KN, 0.18)
	var j: Dictionary = _jacket(k, b, gy, hem, 0.02)
	var keys: Array = j["keys"]
	var csk: Callable = j["csk"]
	Q._run(k, keys, j["ff"], [Vector2(0.0, N + 0.0), Vector2(0.0, hem + 0.02)], 0.0034, 0.003, 0.0016, gy.darkened(0.25), csk, 12)
	var hm := []
	for p in (j["g"]["hem"] as Array):
		hm.append((p as Vector3) + Vector3(0, 0.014, 0))
	P._bd(k, hm, 0.012, 0.004, gy.darkened(0.1), false, csk)
	for sg in [1.0, -1.0]:
		Q._run(k, keys, j["ff"], [Vector2(sg * 0.35, H + 0.1), Vector2(sg * 0.6, H - 0.03)], 0.0016, 0.006, 0.001, gy.darkened(0.3), csk, 6)
	# sırta düşmüş kapüşon: boyun arkasında kabarık rulo + kürk kenar
	var hd := []
	for i in 28:
		var a := lerpf(-1.6, 1.6, i / 27.0) + PI
		var q: Vector2 = SE.El.sup(a, nk.x + 0.075, nk.y + 0.07, nk.z - 0.07)
		hd.append(Vector3(q.x, N - 0.02 - 0.05 * cos(a - PI), q.y))
	P._tb(k, hd, func(s, _a): return 0.038 * sin(float(s) * PI) + 0.012, func(_s, _a, _p): return gy.darkened(0.06), func(_s, _p): return [["UpperChest", 0.8], ["Neck", 0.2]], 14, false)
	var hf := []
	for p in hd:
		hf.append((p as Vector3) + Vector3(0, 0.03, 0))
	M._fur(k, hf, 0.016, fu, func(_p: Vector3) -> Array: return [["UpperChest", 0.8], ["Neck", 0.2]], 0.4, false)
	X._neck(k, b, gy, 0.035, true)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		_sleeve(k, ar, gy, 0.86, 0.018, 0.012, sv)
		R._arm_skin(k, ar, 0.8)
		M._fur(k, _ring(ar, 0.86, 0.028), 0.03, fu, func(_p: Vector3) -> Array: return P._lskin(ar, 0.86), sv)
	P._cur_hem = hem


# ------------------------------------------------------------------ Kuro Kugutsu Ko (ref Kankuro_(Young).webp): bileklere inen siyah tek parça
## tulum (dik boyun), sağ uylukta açık gri iki bant + kese, belde ince kemer, baldırda gri sargı, kulaklı başlık (alın bandı takılışı)
static func _kugutsu_ko(k) -> void:
	var bk := Color(0.15, 0.16, 0.14)
	var gr := Color(0.62, 0.63, 0.6)
	var N: float = k.N
	var H: float = k.H
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	var tsk := func(p): return k.torso_skin(p.y)
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		K._pant(k, le, bk, 0.012, 0.014, 0.96, 1.0 if sd == "Left" else 2.2)
		P._wraps(k, le, kn + 0.3, 0.93, 7, 0.016, 0.012, gr.darkened(0.1), 0.016)
		if sd == "Right":
			for s2: float in [kn * 0.5, kn * 0.72]:
				k.wrap_turn(P._lp(le, s2), P._ld(le, s2), P._lr(le, s2) + 0.026, 0.009, 0.0, gr, P._lskin(le, s2))
	P._inner(k, b, func(_i, _j, _p): return bk, 0.007)
	var j: Dictionary = _jacket(k, b, bk, H - 0.04, 0.0)
	X._neck(k, b, bk, 0.05, true)
	var obk := [P._kp(wa, H + 0.1, 0.03), P._kp(wa, H + 0.04, 0.034)]
	P._sash(k, obk, H + 0.07, 0.022, 0.006, bk.lightened(0.08), 0.0)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		_sleeve(k, ar, bk, 0.96, 0.012, 0.006, sv)
	var _u = [j, N, tsk]
	P._cur_hem = H - 0.04
