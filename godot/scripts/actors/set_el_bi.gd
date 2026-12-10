extends RefCounted
## Elle modellenmiş setler, parti bi: Desktop/kiyafet kalan görseller (2026-12-10).
## ss_gunpuku_kata (ORNEK.png, kullanıcının işaretlediği yarım pelerin: lavanta-beyaz çift sıra düğmeli askeri ceket, sol omuzdan dize
## inen kürk yakalı kahve yarım pelerin, çapraz çanta), ss_murasaki_tare (dda3: mor kolsuz dik boyunlu üst + önden baldıra inen uzun peş,
## file kolluk, siyah tayt, kadın), ss_kon_hakama (dd2akpf: yelpaze armalı lacivert haori, koyu kimono, beyaz himo düğümü, çizgili hakama).
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const X = preload("res://scripts/actors/set_el_x.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const M = preload("res://scripts/actors/set_el_m.gd")
const G = preload("res://scripts/actors/set_el_g.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const AV = preload("res://scripts/actors/set_el_av.gd")
const BE = preload("res://scripts/actors/set_el_be.gd")
const BH = preload("res://scripts/actors/set_el_bh.gd")

const DONE := ["ss_murasaki_tare", "ss_kon_hakama"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_murasaki_tare": _tare(k)
		"ss_kon_hakama": _hakama(k)
	P._cur_leg = 0.58
	P._cur_long = false


# ------------------------------------------------------------------ Gunpuku Kata (ref ORNEK.png): uyluğa inen lavanta-beyaz çift sıra düğmeli askeri ceket (yeşil
## dik yaka, kol ağzında yeşil + altın şerit), siyah kemer altın toka, soldan sağa kahve kayışlı çanta, sol omuzdan sırta ve dize inen kahve yarım
## pelerin (koyu kürk yaka), beyaz pantolon, kahve kısa çizme
static func _gunpuku(k) -> void:
	var wh := Color(0.86, 0.84, 0.92)
	var gn := Color(0.15, 0.45, 0.3)
	var au := Color(0.78, 0.62, 0.3)
	var br := Color(0.45, 0.3, 0.18)
	var cp := Color(0.55, 0.42, 0.26)
	var fu := Color(0.16, 0.18, 0.24)
	var bk := Color(0.1, 0.1, 0.11)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	K._seat(k, b, wh)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var sv: float = 1.2 if sd == "Left" else 2.5
		K._pant(k, le, wh, 0.012, 0.014, 0.9, sv)
		AV._shaft(k, le, 0.84, func(_s, _a): return br, br.darkened(0.2), 0.022, sv)
	var hem: float = lerpf(H, KN, 0.3)
	var j: Dictionary = BE._jacket(k, b, wh, hem, 0.03)
	var keys: Array = j["keys"]
	var ff: Callable = j["ff"]
	var csk: Callable = j["csk"]
	# bindirme çizgisi + iki sıra altın düğme
	Q._run(k, keys, ff, [Vector2(-0.18, N - 0.01), Vector2(-0.18, hem + 0.02)], 0.0024, 0.003, 0.0016, wh.darkened(0.25), csk, 12)
	for sg in [0.32, -0.02]:
		for i in 5:
			var y: float = lerpf(N - 0.05, H - 0.04, float(i) / 4.0)
			var e: Array = Q._spt(keys, ff, float(sg), y, 0.004)
			P._stud(k, e[0], e[1], 0.0065, au, csk.call(e[0]))
	X._neck(k, b, gn, 0.05, true)
	var obk := [P._kp(wa, H + 0.1, 0.034), P._kp(wa, H + 0.0, 0.04)]
	P._sash(k, obk, H + 0.05, 0.024, 0.005, bk, 0.0)
	var bc: Array = Q._spt(obk, Callable(), 0.0, H + 0.05, 0.02)
	Q._buckle(k, bc[0], bc[1], 0.02, 0.014, au, [["Hips", 1.0]])
	BH._sling(k, keys, ff, csk, br, br)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh: Callable = BE._sleeve(k, ar, wh, 0.94, 0.018, 0.008, sv)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.002, func(_s, _a, ins): return gn.darkened(0.3) if ins else gn, 0.85, 0.94, 6, 22)
		P._lt(k, ar, func(s, a): return float(sh.call(float(s), float(a))) + 0.003, func(_s, _a, ins): return au.darkened(0.3) if ins else au, 0.83, 0.845, 2, 22)
	# yarım pelerin: sol omuzdan sırta, dize iner
	var ck := [[N + 0.015, nk.x + 0.05, nk.y + 0.05, nk.z - 0.05], [N - 0.06, ch.x * 1.24, ch.y * 1.12, ch.z * 1.22], [C - 0.06, ch.x * 1.3, ch.y * 1.16, ch.z * 1.28],
		[H, hp.x + 0.15, hp.y + 0.12, hp.z - 0.17], [KN + 0.02, hp.x + 0.21, hp.y + 0.15, hp.z - 0.24]]
	var cf := func(a: float, y: float, _v: float) -> float:
		var t: float = clampf((N - y) / (N - KN), 0.0, 1.0)
		return t * (0.02 * sin(a * 6.0 + 0.4) + 0.01 * sin(a * 11.0 + 1.2))
	var cg: Dictionary = P._cl(k, {"keys": ck, "ny": 40, "na": 70, "rng": func(_v): return Vector2(0.35, 3.45), "top": func(_a): return N + 0.015,
		"hem": func(a): return KN + 0.02 + 0.06 * smoothstep(2.6, 3.45, float(a)), "fold": cf, "col": func(a, y, v): return P._fs(cp, cf.call(float(a), float(y), float(v)), 6.0),
		"gain": 6.0, "th": 0.006, "inner": cp.darkened(0.35), "skin": func(p): return G._cape_skin(k, p)})
	for ed in [cg["ea"], cg["eb"], cg["hem"]]:
		P._bd(k, ed, 0.004, 0.0025, cp.darkened(0.25), false, func(p): return G._cape_skin(k, p), 0.0)
	var fr := []
	for p in (cg["top"] as Array):
		fr.append((p as Vector3) + Vector3(0, -0.01, 0))
	M._fur(k, fr, 0.032, fu, func(p: Vector3) -> Array: return [["UpperChest", 0.6], ["Neck", 0.4]] if p.y > N - 0.03 else G._cape_skin(k, p), 2.1, false)
	P._cur_hem = hem


# ------------------------------------------------------------------ Murasaki Tare (ref dda3b689...): kalçaya inen mor kolsuz üst (dik boyun, önde koyu kapama), belden
## baldıra inen önde uzun peş (yanlar açık), siyah gerdanlık, üst kolda file kolluk + ön kolda siyah parmaksız kolluk, siyah tayt. Kadın
static func _tare(k) -> void:
	var pu := Color(0.36, 0.28, 0.42)
	var bk := Color(0.1, 0.1, 0.11)
	var nt := Color(0.2, 0.2, 0.22)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var nk: Vector3 = b["nk"]
	var hp: Vector3 = b["hp"]
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		K._pant(k, le, bk, 0.006, 0.003, 0.97, 1.0 if sd == "Left" else 2.2)
	var hem: float = H - 0.05
	var tk := [P._kp(nk, N + 0.01, 0.018), [N - 0.055, ch.x * 0.98, ch.y * 0.96, ch.z * 1.03], P._kp(ch, C - 0.03, 0.012), P._kp(wa, H + 0.12, 0.016), P._kp(hp, hem, 0.026)]
	var ff := func(a: float, y: float) -> float:
		return 0.005 * sin(a * 7.0 + y * 9.0) * smoothstep(C - 0.04, H + 0.08, y) + 0.003 * sin(a * 4.0 + y * 18.0)
	var g: Dictionary = P._cl(k, {"keys": tk, "ny": 30, "na": 88, "top": func(a): return lerpf(N + 0.01, N - 0.07, smoothstep(0.72, 0.95, absf(sin(float(a))))), "hem": func(_a): return hem,
		"fold": func(a, y, _v): return ff.call(float(a), float(y)), "col": func(a, y, _v): return P._fs(pu, ff.call(float(a), float(y)), 8.0), "gain": 8.0, "skin": func(p): return k.cloth_skin(p, hem)})
	var tsk := func(p): return k.torso_skin(p.y)
	P._bd(k, g["top"], 0.004, 0.002, pu.darkened(0.25), true, tsk)
	Q._run(k, tk, ff, [Vector2(0.0, N + 0.0), Vector2(-0.3, C - 0.02), Vector2(-0.3, H + 0.06)], 0.0035, 0.003, 0.0016, pu.darkened(0.4), tsk, 8)
	X._neck(k, b, pu, 0.05, false)
	X._neck(k, b, bk, 0.075, false)
	var fh: float = lerpf(KN, F, 0.45)
	var esk := func(p): return Z._gsk(k, p, fh, 0.1, 0.9)
	var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.04, "hem": fh, "flare": 0.05, "amp": 0.015, "col": pu, "skin": esk, "belt": false, "ny": 34, "na": 80,
		"gap": func(_v): return Vector2(-0.48, 0.48)})
	for ed in [ek["g"]["ea"], ek["g"]["eb"]]:
		P._cord(k, ed, 0.0025, pu.darkened(0.2), false, esk)
	var obk := [P._kp(wa, H + 0.08, 0.026), P._kp(wa, H + 0.0, 0.03)]
	P._sash(k, obk, H + 0.045, 0.018, 0.004, pu.darkened(0.3), 0.0)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var en: float = ar["kn"]
		R._arm_skin(k, ar, 0.0)
		P._net_limb(k, ar, 0.12, en - 0.02, 0.0026, 12, 0.026, 0.0012, nt)
		P._lt(k, ar, func(s, a): return 0.007 + 0.002 * P._lf(float(s), float(a), sv), func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, en + 0.08, 0.97, 16, 22)
	P._cur_hem = fh


# ------------------------------------------------------------------ Kon Hakama (ref dd2akpf...): uyluğa inen önü açık lacivert haori (göğsün iki yanında kırmızı-beyaz
## yelpaze arması, bileğe genişleyen yenler), sola bindirmeli koyu gri kimono, göğüste beyaz himo düğümü, krem ince obi, bileğe inen gri
## çizgili hakama, sandalet
static func _hakama(k) -> void:
	var nv := Color(0.2, 0.22, 0.36)
	var dk := Color(0.2, 0.2, 0.22)
	var gy := Color(0.36, 0.36, 0.4)
	var wh := Color(0.92, 0.91, 0.88)
	var rd := Color(0.75, 0.12, 0.12)
	var cr := Color(0.86, 0.82, 0.7)
	var KN: float = k.K
	var H: float = k.H
	var N: float = k.N
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var wa: Vector3 = b["wa"]
	K._seat(k, b, gy)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 1.1 if sd == "Left" else 2.4
		var ad := func(s: float, a: float) -> float:
			return 0.03 + 0.05 * smoothstep(0.05, kn + 0.2, s) + 0.008 * P._lf(s, a, sv)
		P._lt(k, le, ad, func(s, a, ins):
			if ins:
				return gy.darkened(0.4)
			var c: Color = P._fs(gy, 0.008 * P._lf(float(s), float(a), sv), 10.0)
			return c.darkened(0.25) if sin(float(a) * 10.0) > 0.7 else c, 0.0, 0.93, 34, 30, 0.03)
	# kimono
	var kj: Dictionary = BE._jacket(k, b, dk, H - 0.06, 0.02)
	Q._run(k, kj["keys"], kj["ff"], [Vector2(0.45, N - 0.005), Vector2(0.12, C - 0.02), Vector2(-0.1, H + 0.1)], 0.012, 0.004, 0.003, dk.lightened(0.15), kj["csk"], 10)
	var obk := [P._kp(wa, H + 0.12, 0.05), P._kp(wa, H + 0.0, 0.056)]
	P._sash(k, obk, H + 0.07, 0.03, 0.008, cr, 0.0)
	# haori: yakadan önü açık
	var hem: float = lerpf(H, KN, 0.4)
	var hp: Vector3 = b["hp"]
	var ch: Vector3 = b["ch"]
	var nk: Vector3 = b["nk"]
	var keys := [P._kp(nk, N + 0.012, 0.048), [N - 0.055, ch.x * 1.07, ch.y * 1.03, ch.z * 1.13], P._kp(ch, C - 0.03, 0.05), P._kp(wa, H + 0.12, 0.07), P._kp(hp, H - 0.04, 0.07),
		[hem, hp.x + 0.09, hp.y + 0.075, hp.z - 0.1]]
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H + 0.03 - y) / (H + 0.03 - hem), 0.0, 1.0)
		return t * (0.016 * sin(a * 7.0 + 0.6) + 0.008 * sin(a * 13.0 + 1.9)) + (1.0 - t) * 0.005 * sin(a * 5.0 + y * 9.0) * smoothstep(N - 0.03, C - 0.05, y)
	var csk := func(p): return Q._csk(k, p, hem)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 40, "na": 100, "rng": func(v): var e: float = lerpf(0.4, 0.55, float(v)); return Vector2(e, TAU - e),
		"top": func(_a): return N + 0.012, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(a, y, _v): return P._fs(nv, ff.call(float(a), float(y)), 5.0), "gain": 5.0, "th": 0.006, "inner": nv.darkened(0.3), "skin": csk})
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.012, 0.003, nv.darkened(0.3), false, csk, 0.0)
	# yelpaze arması: üst yarım daire kırmızı, alt beyaz, altında sap
	for sg in [1.0, -1.0]:
		var a0: float = sg * 0.62
		var y0: float = N - 0.06
		var mp: Callable = Q._local(keys, ff, a0, y0)
		var out: Vector3 = Q._spt(keys, ff, a0, y0)[1]
		Q._disc(k, mp, out, 0.018, 0.004, func(th): return 1.0 - 0.15 * maxf(0.0, -sin(float(th))), func(_u, v): return rd if float(v) > -0.15 else wh, csk, 4, 28)
		Q._run(k, keys, ff, [Vector2(a0, y0 - 0.016), Vector2(a0, y0 - 0.034)], 0.0026, 0.006, 0.0015, wh, csk, 3)
	# himo düğümü: göğüste beyaz kordon + top
	var hk: Array = Q._spt(kj["keys"], kj["ff"], 0.0, C - 0.04, 0.02)
	P._boxr(k, hk[0], Vector3(0.012, 0, 0), Vector3(0, 0.012, 0), (hk[1] as Vector3) * 0.012, wh, k.torso_skin(C - 0.04), 0.7)
	for sg in [1.0, -1.0]:
		Q._run(k, kj["keys"], kj["ff"], [Vector2(sg * 0.4, C - 0.02), Vector2(sg * 0.06, C - 0.04)], 0.003, 0.012, 0.002, wh, kj["csk"], 4)
		Q._run(k, kj["keys"], kj["ff"], [Vector2(sg * 0.02, C - 0.05), Vector2(sg * 0.035, C - 0.1)], 0.003, 0.014, 0.002, wh, kj["csk"], 4)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 1.4 if sd == "Left" else 2.5
		var sh := func(s: float, a: float) -> float:
			return 0.024 + 0.04 * smoothstep(0.1, 0.95, s) + 0.005 * P._lf(s, a, sv)
		P._lt(k, ar, sh, func(s, a, ins): return nv.darkened(0.35) if ins else P._fs(nv, 0.005 * P._lf(float(s), float(a), sv), 12.0), 0.0, 0.93, 30, 26, 0.03)
		K._lt_in(k, ar, func(s, a): return float(sh.call(float(s), float(a))) - 0.008, dk, 0.7, 0.93, 10, 22)
	P._cur_hem = hem
