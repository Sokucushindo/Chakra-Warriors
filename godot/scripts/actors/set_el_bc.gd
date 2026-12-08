extends RefCounted
## Elle modellenmiş setler, parti bc: kullanıcının attığı kadın kıyafeti çizimleri (2026-12-07, Desktop/kiyafet): ss_tsuchi_kunoichi (kahve file yelek),
## ss_midori_furisode (geniş yenli yeşil tunik), ss_shiro_zukin (beyaz şal + kırmızı yırtmaçlı elbise), ss_shion_nagagi (mor dik yakalı uzun panel tunik). Yalnız kadın.
## Kumaş / uzuv yardımcıları parti e (P), k (K), q (Q), r (R), y (Y), z (Z), aj (AJ), v (V) dosyalarından.
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const V = preload("res://scripts/actors/set_el_v.gd")
const Y = preload("res://scripts/actors/set_el_y.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const AJ = preload("res://scripts/actors/set_el_aj.gd")

const DONE := ["ss_tsuchi_kunoichi", "ss_midori_furisode", "ss_shiro_zukin", "ss_shion_nagagi"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_tsuchi_kunoichi": _tsuchi(k)
		"ss_midori_furisode": _midori(k)
		"ss_shiro_zukin": _shiro(k)
		"ss_shion_nagagi": _shion(k)
	P._cur_leg = 0.58
	P._cur_long = false


## Uyluk kılıfı (dış yanda, bandın altından sarkar)
static func _holster(k, le: Dictionary, s2: float, out_add: float, col: Color, metal: Color) -> void:
	var sd: String = le["sd"]
	var sg: float = le["sg"]
	var c0: Vector3 = P._lp(le, s2)
	var rr: float = P._lr(le, s2) + out_add
	var o := Vector3(sg, 0, 0)
	var bo := [[sd + "UpperLeg", 1.0]]
	var ce: Vector3 = c0 + o * (rr + 0.016) + Vector3(0, 0, 0.006)
	P._boxr(k, ce, Vector3(0, 0, 0.032), Vector3(0, 0.068, 0), o * 0.015, col, bo, 0.26)
	P._boxr(k, ce + Vector3(0, 0.048, 0) + o * 0.004, Vector3(0, 0, 0.035), Vector3(0, 0.02, 0), o * 0.017, col.lightened(0.08), bo, 0.3)
	P._boxr(k, ce + Vector3(0, 0.048, 0) + o * 0.022, Vector3(0, 0, 0.006), Vector3(0, 0.006, 0), o * 0.002, metal, bo, 0.5)


## Uzuv boyunca sargı turları (eğik, kat kat)
static func _wrap(k, l: Dictionary, s0: float, s1: float, n: int, add: float, col: Color) -> void:
	for i in n:
		var s: float = lerpf(s0, s1, float(i) / maxf(1.0, n - 1.0))
		k.wrap_turn(P._lp(l, s), P._ld(l, s), P._lr(l, s) + add, 0.0125, 0.01 * (1.0 if i % 2 == 0 else -1.0), col.darkened(0.06 * float(i % 3)), P._lskin(l, s))


# ------------------------------------------------------------------ Tsuchi Kunoichi (kullanıcı çizimi 1, soldaki): boyundan bağlı kolsuz açık kahve yelek (yanda beyaz fermuar şeridi, V yakada file),
## altında göğüsten şorta file iç, önde kapaklı koyu kahve şort (kapakta metal alın plakası), siyah tayt, sağ uylukta beyaz sargı + lacivert kılıf,
## dize çıkan kahve çizme, sağ ön kolda ve sol üst kolda beyaz sargı
static func _tsuchi(k) -> void:
	var tan := Color(0.72, 0.5, 0.34)
	var br := Color(0.42, 0.27, 0.16)
	var wh := Color(0.93, 0.92, 0.9)
	var nt := Color(0.16, 0.15, 0.15)
	var bk := Color(0.13, 0.13, 0.14)
	var bt := Color(0.3, 0.22, 0.17)
	var nv := Color(0.16, 0.2, 0.36)
	var mt := Color(0.74, 0.75, 0.78)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var tsk := func(p): return k.torso_skin(p.y)
	var nsk := func(p): return Q._nsk(k, p)
	var tk: Array = R._bare_torso(k, b, H - 0.02, false)
	# file iç: göğsün üstünden şort beline; üst kenarda koyu bant
	P._net_patch(k, tk, func(_a, _y): return true, -PI, PI, H - 0.01, N - 0.055, 0.016, 0.0012, 0.0042, nt)
	var nr := []
	for i in 72:
		nr.append(Q._spt(tk, Callable(), TAU * i / 72.0 - PI, N - 0.055, 0.0045)[0])
	P._bd(k, nr, 0.006, 0.002, nt, true, tsk)
	# yelek: göbek üstünde biter, V yaka
	var hem: float = H + 0.1
	var top: Dictionary = Z._halter(k, b, {"col": tan, "hem": hem, "cut": C - 0.02, "a0": 0.46, "a1": 1.05, "pad": 0.011, "hang": 0.6, "slit": 0.3, "slit_v": 0.32})
	var vk: Array = top["keys"]
	var vff: Callable = top["ff"]
	P._cord(k, top["top"], 0.003, tan.darkened(0.15), false, nsk)
	for ed in [top["ea"], top["eb"]]:
		P._cord(k, ed, 0.0028, tan.darkened(0.15), false, tsk)
	P._bd(k, K._yl(top["hem"], 0.007), 0.004, 0.0016, tan.darkened(0.18), true, tsk)
	# fermuar: göğüs sağında beyaz şerit, ortasında dişler
	Q._run(k, vk, vff, [Vector2(-0.2, N - 0.075), Vector2(-0.16, C - 0.06), Vector2(-0.14, hem + 0.008)], 0.0065, 0.0022, 0.0018, wh, tsk, 12)
	Q._run(k, vk, vff, [Vector2(-0.2, N - 0.075), Vector2(-0.16, C - 0.06), Vector2(-0.14, hem + 0.008)], 0.0018, 0.0042, 0.0012, mt, tsk, 12)
	var zt: Array = Q._spt(vk, vff, -0.2, N - 0.085, 0.006)
	P._boxr(k, zt[0], Vector3(0.004, 0, 0), Vector3(0, 0.01, 0), (zt[1] as Vector3) * 0.0022, mt, k.torso_skin(N - 0.085), 0.3)
	# şort + önde kapak, kapakta alın plakası
	var sk0: Array = R._seat_keys(k, b)
	R._seat(k, sk0, func(_i, _j, _p): return br)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.8 if sd == "Left" else 2.1
		var s1: float = kn * 0.2
		var ad: Callable = R._short_leg(k, le, br, s1, 0.012, 0.01, sv)
		R._hem_roll(k, le, ad, s1, br.darkened(0.08), 0.022, 0.002)
		# tayt: şortun altından bota
		P._lt(k, le, func(s, a): return 0.0032 + 0.0012 * sin(float(a) * 3.0 + float(s) * 30.0 + sv) * exp(-pow((float(s) - kn) / 0.06, 2.0)), func(_s, a, ins):
			return bk.darkened(0.3) if ins else bk.lightened(0.05 * maxf(0.0, cos(float(a)))), s1 - 0.04, 0.99, 30, 18)
		AJ._boot(k, le, kn + 0.02, bt, bt.darkened(0.2))
		if sd == "Right":
			_wrap(k, le, s1 + 0.015, s1 + 0.075, 4, 0.006, wh)
			_holster(k, le, s1 + 0.15, 0.006, nv, mt)
	var fh: float = H - 0.11
	var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.035, "hem": fh, "flare": 0.025, "amp": 0.0, "col": br.darkened(0.06), "skin": func(p): return Z._psk(k, p, fh),
		"gap": func(_v): return Vector2(-0.46, 0.46), "ny": 12, "na": 30})
	var pe: Array = Q._spt(ek["keys"], ek["ff"], 0.0, (H + fh) * 0.5 - 0.01, 0.007)
	var po: Vector3 = pe[1]
	P._boxr(k, pe[0], Vector3(0.042, 0, 0), Vector3(0, 0.024, 0), po * 0.0035, mt, [["Hips", 1.0]], 0.35)
	P._boxr(k, pe[0] + po * 0.0045, Vector3(0.036, 0, 0), Vector3(0, 0.018, 0), po * 0.0012, mt.lightened(0.08), [["Hips", 1.0]], 0.4)
	# kollar: ten; sağ ön kolda, sol üst kolda sargı
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		Z._arm_bare(k, ar)
		if sd == "Right":
			_wrap(k, ar, en + 0.06, 0.9, 8, 0.0045, wh)
		else:
			_wrap(k, ar, 0.22, en - 0.1, 6, 0.0045, wh)
	P._cur_hem = fh


# ------------------------------------------------------------------ Midori Furisode (kullanıcı çizimi 2, ortadaki): uyluk ortasına inen koyu yeşil kruvaze tunik (derin V yaka, etekte koyu bant),
## bileği aşıp sarkan geniş yenler (ağzında koyu bant), belde tokalı kahve kemer + altında verev ikinci kemer, lacivert bantlı uzun siyah çorap, sandalet
static func _midori(k) -> void:
	var gr := Color(0.1, 0.33, 0.25)
	var gd := Color(0.05, 0.19, 0.14)
	var br := Color(0.44, 0.26, 0.15)
	var bk := Color(0.13, 0.13, 0.14)
	var nv := Color(0.14, 0.18, 0.34)
	var mt := Color(0.55, 0.45, 0.32)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var tk: Array = R._bare_torso(k, b, H - 0.02, false)
	K._seat(k, b, gd)
	# bacaklar: uyluk üstüne çıkan çorap, ağzında lacivert bant
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.6 if sd == "Left" else 1.7
		var st: float = kn * 0.78
		Y._sock_leg(k, le, bk, st, sv, 0.015)
		Q._ring_on(k, le, st + 0.012, func(_s, _a): return 0.0068, 0.014, nv, 0.0025)
	# tunik
	var hem: float = H - 0.2
	var top: float = N + 0.01
	var jk: Array = AJ._jkeys(k, b, top, hem, 0.012, 0.05)
	var vb: float = H + 0.09
	var e_at := func(y: float) -> float:
		return 0.5 * (1.0 - smoothstep(N - 0.01, vb, y)) + 0.0004
	var ff := func(a: float, y: float) -> float:
		var t: float = clampf((H + 0.05 - y) / (H + 0.05 - hem), 0.0, 1.0)
		return t * (0.022 * sin(a * 6.0 + 0.5) + 0.009 * sin(a * 13.0 + 1.1)) + (1.0 - t) * 0.005 * sin(a * 5.0 + y * 14.0) * smoothstep(0.4, 1.0, absf(a))
	var jsk := func(p): return Y._msk(k, p, hem)
	var g: Dictionary = P._cl(k, {"keys": jk, "ny": 44, "na": 96, "rng": func(v):
		var e: float = e_at.call(lerpf(top, hem, float(v)))
		return Vector2(e, TAU - e),
		"top": func(_a): return top, "hem": func(_a): return hem, "fold": func(a, y, _v): return ff.call(float(a), float(y)),
		"col": func(_a, y, _v): return gd if float(y) < hem + 0.035 else gr, "gain": 6.0, "th": 0.006, "inner": gr.darkened(0.4), "skin": jsk})
	for ed in [g["ea"], g["eb"]]:
		P._bd(k, ed, 0.006, 0.002, gd, false, jsk)
	var hm := []
	for p in g["hem"]:
		hm.append((p as Vector3) + Vector3(0, 0.035, 0))
	var ffw := func(a, y): return ff.call(float(a), float(y))
	P._cord(k, hm, 0.0028, gd.lightened(0.05), false, jsk)
	# kruvaze bindirme: soldan sağa inen kenar çizgisi (V'nin altında)
	Q._run(k, jk, ffw, [Vector2(0.02, vb), Vector2(-0.2, (vb + hem) * 0.5), Vector2(-0.32, hem + 0.004)], 0.0035, 0.0018, 0.002, gd, jsk, 12)
	# kemerler: belde tokalı geniş kemer, altında verev ikinci kemer
	V._belt(k, jk, H + 0.1, 0.0, 0.017, 0.007, br, 0.0, 96)
	V._belt(k, jk, H + 0.02, 0.035, 0.013, 0.012, br.darkened(0.12), 0.6, 96)
	var bc: Array = Q._spt(jk, ffw, 0.06, H + 0.1, 0.013)
	var bo: Vector3 = bc[1]
	var bx := Vector3(-bo.z, 0, bo.x).normalized()
	P._boxr(k, (bc[0] as Vector3) + Vector3(0, 0.017, 0), bx * 0.02, Vector3(0, 0.003, 0), bo * 0.003, mt, k.torso_skin(H + 0.1), 0.3)
	P._boxr(k, (bc[0] as Vector3) - Vector3(0, 0.017, 0), bx * 0.02, Vector3(0, 0.003, 0), bo * 0.003, mt, k.torso_skin(H + 0.1), 0.3)
	P._boxr(k, (bc[0] as Vector3) + bx * 0.018, bx * 0.003, Vector3(0, 0.02, 0), bo * 0.003, mt, k.torso_skin(H + 0.1), 0.3)
	P._boxr(k, (bc[0] as Vector3) - bx * 0.018, bx * 0.003, Vector3(0, 0.02, 0), bo * 0.003, mt, k.torso_skin(H + 0.1), 0.3)
	# geniş yenler: omuzdan bileği aşan çan; ağızda koyu bant
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		Y._sleeve(k, ar, gr, 0.026, 0.034, 0.99, 0.8 if sd == "Left" else 2.0, 0.08, gd, 0.032)
		R._arm_skin(k, ar, 0.9)
	P._cur_hem = hem


# ------------------------------------------------------------------ Shiro Zukin (kullanıcı çizimi 3, sağdaki): omuzları ve üst kolları saran, göğüste çaprazlanıp iki düğmeyle tutturulan beyaz şal
## (sırtta yatık kukuleta), kolsuz kırmızı elbise: geniş koyu kırmızı kuşak, önü belden açılan bileğe inen bol etek, siyah tayt, kahve kısa çizme
static func _shiro(k) -> void:
	var rd := Color(0.58, 0.15, 0.16)
	var rdd := Color(0.34, 0.07, 0.08)
	var wh := Color(0.91, 0.91, 0.89)
	var bk := Color(0.12, 0.12, 0.13)
	var bt := Color(0.32, 0.23, 0.18)
	var gy := Color(0.62, 0.68, 0.74)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var nk: Vector3 = b["nk"]
	var ch: Vector3 = b["ch"]
	var tsk := func(p): return k.torso_skin(p.y)
	var nsk := func(p): return Q._nsk(k, p)
	R._bare_torso(k, b, H - 0.02, false)
	K._seat(k, b, bk)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var sv: float = 0.9 if sd == "Left" else 2.2
		P._lt(k, le, func(s, a): return 0.0035 + 0.0012 * sin(float(a) * 3.0 + float(s) * 30.0 + sv) * exp(-pow((float(s) - kn) / 0.06, 2.0)), func(_s, a, ins):
			return bk.darkened(0.3) if ins else bk.lightened(0.05 * maxf(0.0, cos(float(a)))), 0.0, 0.99, 34, 18)
		AJ._boot(k, le, 0.8, bt, bt.darkened(0.15))
		Z._arm_bare(k, P._limb(k, sd, false))
	# elbise üstü: çapraz V yaka
	var top: Dictionary = Z._halter(k, b, {"col": rd, "hem": H - 0.01, "cut": C - 0.025, "a0": 0.4, "a1": 1.0, "pad": 0.009, "hang": 0.6, "slit": 0.22, "slit_v": 0.42})
	var dk: Array = top["keys"]
	for ed in [top["ea"], top["eb"]]:
		P._cord(k, ed, 0.0028, rdd, false, tsk)
	# geniş kuşak
	P._sash(k, dk, H + 0.075, 0.055, 0.011, rdd, 0.12)
	var sb := []
	for dy in [0.03, -0.03]:
		sb.clear()
		for i in 80:
			sb.append(Q._spt(dk, Callable(), TAU * i / 80.0 - PI, H + 0.075 + dy, 0.013)[0])
		P._cord(k, sb, 0.0022, rdd.darkened(0.2), true, tsk)
	# etek: belden açılır, bileğe iner, geniş çan
	var hem: float = lerpf(KN, F, 0.86)
	var esk := func(p): return Z._gsk(k, p, hem, 0.11)
	var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.05, "hem": hem, "flare": 0.15, "amp": 0.03, "col": rd, "skin": esk, "belt": false, "ny": 48, "na": 132,
		"gap": func(v): var gg: float = lerpf(0.2, 0.95, smoothstep(0.0, 1.0, float(v))); return Vector2(gg, TAU - gg)})
	var eg: Dictionary = ek["g"]
	for ed in [eg["ea"], eg["eb"]]:
		P._cord(k, ed, 0.003, rdd, false, esk)
	# şal: omuzları ve üst kolları örter, önde çaprazlanır
	var shk := [P._kp(nk, N + 0.035, 0.022), [N - 0.015, ch.x * 1.55, ch.y * 1.12, ch.z * 1.2], [C - 0.03, ch.x * 1.75, ch.y * 1.22, ch.z * 1.28], [C - 0.12, ch.x * 1.82, ch.y * 1.26, ch.z * 1.32]]
	var shf := func(p: Vector3) -> Array:
		var w: float = smoothstep(ch.x * 0.9, ch.x * 1.5, absf(p.x)) * 0.8
		var out := []
		for e in k.torso_skin(p.y):
			out.append([e[0], float(e[1]) * (1.0 - w)])
		out.append([("Left" if p.x > 0.0 else "Right") + "UpperArm", w])
		return out
	var shem := func(a: float) -> float:
		var u: float = absf(a)
		return lerpf(C - 0.15, C - 0.11, smoothstep(0.3, 1.2, u)) - 0.01 * smoothstep(2.0, 3.0, u)
	var sg: Dictionary = P._cl(k, {"keys": shk, "ny": 24, "na": 100, "rng": func(v): var gg: float = 0.05 + 0.05 * float(v); return Vector2(gg, TAU - gg),
		"top": func(_a): return N + 0.035, "hem": func(a): return shem.call(float(a)), "fold": func(a, y, _v): return 0.012 * sin(float(a) * 7.0 + 0.6) * smoothstep(N - 0.02, C - 0.1, float(y)),
		"col": func(_a, _y, _v): return wh, "gain": 6.0, "th": 0.007, "inner": wh.darkened(0.25), "skin": shf})
	P._cord(k, sg["hem"], 0.0035, wh.darkened(0.08), false, shf)
	# çapraz kanat: sağ omuzdan sol göğse inen üst kat, iki düğme
	var cross := []
	var outs := []
	for i in 13:
		var t := float(i) / 12.0
		var e: Array = Q._spt(shk, Callable(), lerpf(-0.75, 0.42, t), lerpf(N - 0.01, C - 0.075, t), 0.012)
		cross.append(e[0])
		outs.append(e[1])
	Y._ribbon(k, cross, outs, func(t): return lerpf(0.022, 0.034, float(t)), 0.006, wh, shf)
	for bt2 in [[0.46, C - 0.04], [0.5, C - 0.075]]:
		var e2: Array = Q._spt(shk, Callable(), float(bt2[0]), float(bt2[1]), 0.022)
		P._stud(k, e2[0], e2[1], 0.0065, gy, shf.call(e2[0]))
	Y._hood_down(k, b, shk, wh, 0.42, 0.05, wh.darkened(0.2))
	P._cur_hem = hem


# ------------------------------------------------------------------ Shion Nagagi (kullanıcı çizimi 4): önü açık dik yakalı kolsuz mor tunik (V açıklıkta file), kalçadan baldıra inen ön ve arka panel
## (yanlar uyluğa kadar yırtmaçlı), file kollar, siyah parmaksız eldiven, uyluk üstüne çıkan siyah çorap, sandalet
static func _shion(k) -> void:
	var pu := Color(0.37, 0.27, 0.5)
	var pd := Color(0.23, 0.16, 0.33)
	var nt := Color(0.14, 0.13, 0.16)
	var bk := Color(0.12, 0.12, 0.13)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var KN: float = k.K
	var F: float = k.F
	var b: Dictionary = P._base(k)
	var nk: Vector3 = b["nk"]
	var tsk := func(p): return k.torso_skin(p.y)
	var nsk := func(p): return Q._nsk(k, p)
	var tk: Array = R._bare_torso(k, b, H - 0.02, false)
	K._seat(k, b, bk)
	# üst: dik yakadan kalçaya, önde göbeğe inen V açıklık
	var hem_t: float = H - 0.03
	var top_y: float = N + 0.006
	var sl := 0.34
	var slv := 0.86
	var gap_at := func(y: float) -> float:
		var v: float = clampf((top_y - y) / (top_y - hem_t), 0.0, 1.0)
		return sl * (1.0 - smoothstep(0.0, slv, v))
	# V açıklıkta file
	P._net_patch(k, tk, func(a, y): return absf(float(a)) < float(gap_at.call(float(y))) + 0.04, -0.42, 0.42, H + 0.02, N - 0.01, 0.015, 0.0012, 0.0045, nt)
	var top: Dictionary = Z._halter(k, b, {"col": pu, "hem": hem_t, "cut": C - 0.02, "a0": 0.5, "a1": 1.1, "pad": 0.01, "hang": 0.65, "slit": sl, "slit_v": slv, "ny": 34})
	for ed in [top["ea"], top["eb"]]:
		P._cord(k, ed, 0.0032, pd, false, tsk)
	P._cord(k, K._yl(top["hem"], 0.004), 0.003, pd, true, tsk)
	AJ._stand(k, nk, 0.06, 0.62, pu, pd, 0.03, 0.014)
	# paneller: önde ve arkada, kalçadan baldıra
	var hem: float = lerpf(KN, F, 0.45)
	var esk := func(p): return Z._gsk(k, p, hem, 0.11)
	for pc in [[0.0, 0.5], [PI, 0.56]]:
		var c0: float = pc[0]
		var w: float = pc[1]
		var ek: Dictionary = Z._iskirt(k, b, {"y0": H + 0.03, "hem": hem, "flare": 0.012, "amp": 0.01, "col": pu, "skin": esk, "belt": false, "ny": 40, "na": 40,
			"gap": func(v): var ww: float = lerpf(w * 0.85, w * 0.92, float(v)); return Vector2(c0 - ww, c0 + ww)})
		var eg: Dictionary = ek["g"]
		for ed in [eg["ea"], eg["eb"]]:
			P._cord(k, ed, 0.0028, pd, false, esk)
	# kollar: ten + omuzdan ön kola file kol (siyah ağızlar), parmaksız eldiven
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var en: float = ar["kn"]
		Z._arm_bare(k, ar)
		Z._net_pad(k, ar, 0.16, en + 0.3, nt, bk, bk, 0.5 if sd == "Left" else 1.4)
		k.fingerless(sd, bk)
		P._lt(k, ar, func(_s, _a): return 0.0036, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.9, 0.985, 4, 18)
	# bacaklar: uyluk üstüne çıkan siyah çorap
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		Y._sock_leg(k, le, bk, kn * 0.3, 0.7 if sd == "Left" else 1.9, 0.02)
	P._cur_hem = hem
