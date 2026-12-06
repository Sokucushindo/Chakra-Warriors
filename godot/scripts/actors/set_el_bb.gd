extends RefCounted
## Elle modellenmiş setler, parti bb (parti ba = köy sivil kıyafetleri, ayrı): ss_tabi_manto (Discord 2026-12-06: Cottos'un attığı Boruto dönemi gezgin pelerini), ss_makimono_tsukai.
## Kumaş / uzuv yardımcıları parti e (P), k (K), i (I), aj (AJ), z (Z), o (O), m (M) dosyalarından; burada yalnız bu setlere özgü parçalar.
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const I = preload("res://scripts/actors/set_el_i.gd")
const AJ = preload("res://scripts/actors/set_el_aj.gd")
const Z = preload("res://scripts/actors/set_el_z.gd")
const O = preload("res://scripts/actors/set_el_o.gd")
const M = preload("res://scripts/actors/set_el_m.gd")
const Q = preload("res://scripts/actors/set_el_q.gd")
const R = preload("res://scripts/actors/set_el_r.gd")
const AA = preload("res://scripts/actors/set_el_aa.gd")
const NN = preload("res://scripts/actors/set_el_n.gd")

const DONE := ["ss_tabi_manto", "ss_makimono_tsukai", "ss_kage_hoi"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_tabi_manto": _tabi(k)
		"ss_makimono_tsukai": _makimono(k)
		"ss_kage_hoi": _kage_hoi(k)
	P._cur_leg = 0.58
	P._cur_long = false


# ------------------------------------------------------------------ Tabi no Manto (ref kiyafet/laqzimdir.png, Boruto dönemi gezgin): boyundan baldıra koyu lacivert
## pelerin, dik yaka; iki omzu ve kolları örter, önü açık (sağ yanda daha geniş); içi açık lila astar. Altında açık lila
## uzun kollu düz üst (uyluğa iner, sol yanda yırtmaç, sağ omuzdan sol kalçaya ince kılıç kayışı), koyu gri bol pantolon, dizin altından bileğe koyu baldırlık, koyu eldiven.
static func _tabi(k) -> void:
	var nv := Color(0.17, 0.18, 0.25)
	var lv := Color(0.58, 0.55, 0.72)
	var li := Color(0.74, 0.73, 0.84)
	var pn := Color(0.24, 0.24, 0.26)
	var dk := Color(0.13, 0.13, 0.16)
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
	# iç: lila üst (kalçaya), bol koyu pantolon
	P._inner(k, b, func(_i, _j, _p): return pn.darkened(0.1), 0.006)
	K._seat(k, b, pn)
	I._seat(k, b, pn)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		K._pant(k, le, pn, 0.018, 0.026, 0.66, 1.4 if sd == "Left" else 2.5)
		# baldırlık: dizin altından bileğe, üst ağzı katlı
		P._lt(k, le, func(s, a): return 0.02 + 0.012 * smoothstep(0.7, 0.62, float(s)) + 0.0015 * sin(float(a) * 3.0 + float(s) * 40.0), func(_s, _a, ins): return dk.darkened(0.3) if ins else dk, 0.6, 0.975, 18, 18, 0.02)
	# lila üst: düz kesim, uyluk üstüne iner; yalnız sol yanda kalçadan eteğe yırtmaç (içinden koyu iç katman görünür)
	var th: float = H - 0.19
	var sy: float = H - 0.03      # yırtmaç üst ucu
	var sa: float = 1.05          # yırtmaç açısı (sol ön-yan)
	var tk := [P._kp(nk, N + 0.0, 0.03), [N - 0.055, ch.x * 0.98, ch.y * 0.97 + 0.012, ch.z * 1.04 - 0.012], P._kp(ch, C - 0.03, 0.028), P._kp(wa, H + 0.12, 0.03), P._kp(hp, H - 0.04, 0.036), P._kp(hp, th, 0.05)]
	var tf := func(a: float, y: float, _v: float) -> float:
		var t: float = clampf((H + 0.05 - y) / (H + 0.05 - th), 0.0, 1.0)
		var dg: float = 0.006 * sin(a * 6.0 + y * 26.0) * smoothstep(C + 0.02, C - 0.1, y) * smoothstep(H - 0.04, H + 0.08, y)
		var lo: float = t * (0.012 * sin(a * 7.0 + 0.4) + 0.005 * sin(a * 15.0 + 1.3))
		var op: float = 0.02 * t * exp(-pow((a - sa) / 0.35, 2.0))   # yırtmaçta kanatlar hafif açılır
		return 0.004 * sin(a * 5.0 + y * 11.0) + dg + lo + op
	var tsk := func(p): return k.torso_skin(maxf(p.y, H - 0.02)) if p.y >= H - 0.02 else k.cloth_skin(p, th)
	var tcol := func(_a, _y, _v): return li
	var tu: Dictionary = P._cl(k, {"keys": tk, "ny": 22, "na": 84, "top": func(_a): return N - 0.0, "hem": func(_a): return sy, "fold": tf,
		"col": tcol, "gain": 6.0, "th": 0.006, "inner": li.darkened(0.3), "skin": tsk})
	var tl: Dictionary = P._cl(k, {"keys": tk, "ny": 14, "na": 84, "rng": func(_v: float) -> Vector2: return Vector2(sa + 0.03, sa + TAU - 0.03), "top": func(_a): return sy, "hem": func(_a): return th, "fold": tf,
		"col": tcol, "gain": 6.0, "th": 0.006, "inner": li.darkened(0.3), "skin": tsk})
	P._cord(k, tl["hem"], 0.0055, li.darkened(0.1), false, tsk)
	var tff := func(a, y): return tf.call(float(a), float(y), 0.0)
	for sg in [1.0, -1.0]:   # yan dikişler, omuz dikişi
		Q._run(k, tk, tff, [Vector2(sg * 1.6, C - 0.05), Vector2(sg * 1.6, (sy + 0.01) if sg > 0.0 else th + 0.01)], 0.002, 0.0035, 0.0012, li.darkened(0.16), tsk, 10)
	# yırtmaç kenarları (kalın katlı kenar) + üstte dikiş durdurma
	# kılıç kayışı: sağ omuzdan sol kalçaya, önde ve sırtta ince koyu kayış
	var stc := Color(0.15, 0.15, 0.2)
	var bsk := func(p): return k.torso_skin(maxf(float(p.y), H + 0.005))
	P._over(k, tk, -0.085, N - 0.06, N - 0.06, 0.006, 0.008, 0.0025, stc)
	P._strap(k, tk, [Vector2(-0.085, N - 0.06), Vector2(-0.02, C - 0.03), Vector2(0.07, C - 0.14), Vector2(0.13, H + 0.02)], true, 0.0055, 0.009, 0.0025, stc, 10, bsk)
	P._strap(k, tk, [Vector2(-0.085, N - 0.06), Vector2(0.0, C - 0.06), Vector2(0.13, H + 0.02)], false, 0.0055, 0.008, 0.0025, stc, 10, bsk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = I._limb(k, sd, false)
		AJ._sleeve(k, ar, li, 0.9, 0.7 if sd == "Left" else 2.0, 0.019, 0.009, li.darkened(0.3))
		I._cap(k, ar, li, 0.019)
		I._cuff(k, ar, 0.86, 0.905, 0.024, li.darkened(0.08))
		Z._glove_full(k, sd, dk)
	# pelerin: iki omzu örter, önden açık
	var hb: float = lerpf(KN, F, 0.45)
	var wd: float = float(k.UA) + 0.075
	var aw: float = float(k.UA) + 0.145   # kolları içine alan genişlik: UA omuz EKLEMİ; +0.1 kolun dış yüzüne denk geliyordu (beklerken kol yanda pelerini deliyordu) (kaynak laqzimdir.png: kollar pelerinin altında)
	# omuzlardan DÜZ aşağı sarkar (2026-12-06 yarov.png: "cübbe gibi değil" — arkaya şişen etek kalktı), genişlik kol hizasında kalır
	# kaynakta (laqzimdir.png) omuzdan eteğe A biçiminde açılır; eskiden kol hizasında düz tüp -> "çuval" + sarkan el pelerini deliyordu
	var ks := [P._kp(nk, N + 0.02, 0.055), [N - 0.012, aw - 0.035, ch.y * 1.12, ch.z * 1.3], [N - 0.045, maxf(ch.x * 1.16, aw + 0.005), ch.y * 1.22, ch.z * 1.55], [C - 0.03, aw + 0.035, ch.y + 0.13, ch.z - 0.18], [H + 0.12, aw + 0.05, wa.y + 0.15, wa.z - 0.17],
		[H - 0.02, aw + 0.075, hp.y + 0.17, hp.z - 0.17], [hb, aw + 0.15, hp.y + 0.22, hp.z - 0.27]]
	var csk := func(p: Vector3) -> Array:
		if p.y < H:
			return M._rear_skin(k, p, hb, wd)
		# göğüsten bele inerken kalçaya kayar: gövde dönünce pelerin belde basamak yapmasın, dönüş sırta yayılır
		var tw: float = smoothstep(C - 0.02, H, p.y) * 0.85
		var r0: Array = O._upper_skin(k, p, wd)
		# yan paneller kolla birlikte gider: kol pelerinin içinde kalır (göğüsten bele, dışa doğru artar)
		var sxa: float = smoothstep(0.55, 1.0, absf(p.x) / aw) * smoothstep(N - 0.02, C - 0.02, p.y) * 0.5   # az kol + köprücük: kola çok bağlıyken (0.6) kol inince yüzey kendi üstüne katlanıp üst kolda delik açıyordu (2026-12-06 kırmızı astar teşhisi)
		if sxa > 0.0:
			var ra := []
			for e: Array in r0:
				ra.append([e[0], float(e[1]) * (1.0 - sxa)])
			ra.append([("Left" if p.x > 0.0 else "Right") + "UpperArm", sxa * 0.45])
			ra.append([("Left" if p.x > 0.0 else "Right") + "Shoulder", sxa * 0.55])   # köprücük: kolla az döner, yüzey katlanmaz
			r0 = ra
		if tw <= 0.0:
			return r0
		var rr := []
		for e: Array in r0:
			rr.append([e[0], float(e[1]) * (1.0 - tw)])
		rr.append(["Hips", tw])
		return rr
	var cf := func(a: float, y: float, _v: float) -> float:
		var t2: float = clampf((N - 0.06 - y) / maxf(0.05, N - 0.06 - hb), 0.0, 1.0)
		return t2 * (0.045 * sin(a * 6.0 + 0.3) + 0.02 * sin(a * 11.0 + 1.2))
	var a0 := 0.32           # sol ön kenar
	var a1 := TAU - 0.5      # sağ ön kenar (iki omuz da örtülü, önü açık)
	var dv0: int = (k.m._sk["ov"] as PackedVector3Array).size()
	var g: Dictionary = P._cl(k, {"keys": ks, "ny": 34, "na": 84, "rng": func(_v: float) -> Vector2: return Vector2(a0, a1), "top": func(_a: float) -> float: return N + 0.014,
		"hem": func(a: float) -> float: return hb + 0.05 * smoothstep(1.4, 0.3, absf(a)) + 0.02 * sin(a * 3.0), "fold": cf,
		"col": func(_a, y, _v): return nv.darkened(0.06 if y < H - 0.25 else 0.0), "inner": lv, "skin": csk, "th": 0.007, "gain": 5.5})
	P._cord(k, g["hem"], 0.0045, nv.darkened(0.2), false, func(p: Vector3) -> Array: return csk.call(p), 0.0, 6)
	k.c["dyn"] = (k.c.get("dyn", []) as Array) + [[dv0, (k.m._sk["ov"] as PackedVector3Array).size(), 0.28]]   # pelerin + etek kenarı sallanır (0.7 çok sertti: "alt tarafı sabit")
	# dik yaka (pelerinin)
	var cg: Dictionary = AJ._stand(k, nk, 0.07, 0.04, nv, lv, 0.05, 0.008)
	for e2 in [cg["ea"], cg["eb"]]:
		P._cord(k, e2, 0.003, nv.lightened(0.05), false, func(p): return k.torso_skin(minf(p.y, N)))


# ------------------------------------------------------------------ Makimono Tsukai (ref kiyafet/1002272298-photo-u1.png, Discord 2026-12-06): koyu mor uzun kollu üst + bol pantolon,
## üstünde boğazı saran dik yakalı turuncu fermuarlı yelek, göğüste iki siyah kayış çantası, belde gri kemer; önde kalçadan uyluğa gri önlük ve üstünde
## üç sıra yatay parşömen tüpü (beyaz bantlı), sağ uylukta beyaz bant, baldırda siyah sargı, siyah eldiven.
static func _makimono(k) -> void:
	var pu := Color(0.2, 0.18, 0.27)
	var orn := Color(0.9, 0.48, 0.16)
	var gy := Color(0.7, 0.68, 0.62)
	var bk := Color(0.1, 0.1, 0.11)
	var wh := Color(0.9, 0.9, 0.86)
	var sc := Color(0.55, 0.62, 0.52)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i, _j, _p): return pu, 0.006)
	K._seat(k, b, pu)
	I._seat(k, b, pu)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		K._pant(k, le, pu, 0.016, 0.02, 0.76, 1.4 if sd == "Left" else 2.5)
		for i in 9:   # baldır sargısı
			var s: float = lerpf(0.75, 0.97, float(i) / 8.0)
			k.wrap_turn(P._lp(le, s), P._ld(le, s), P._lr(le, s) + 0.012, 0.014, 0.008, bk.lightened(0.05 * float(i % 2)), P._lskin(le, s))
		if sd == "Right":   # uylukta beyaz bant
			for i in 2:
				var s2: float = 0.4 + 0.035 * i
				k.wrap_turn(P._lp(le, s2), P._ld(le, s2), P._lr(le, s2) + 0.024, 0.013, 0.006, wh, P._lskin(le, s2))
		var ar: Dictionary = I._limb(k, sd, false)
		AJ._sleeve(k, ar, pu, 0.925, 0.7 if sd == "Left" else 2.0, 0.016, 0.006, pu.darkened(0.3))
		I._cap(k, ar, pu, 0.016)
		Z._glove_full(k, sd, bk)
	# yelek: dik yakadan bele, kolsuz, önü fermuarlı
	var hem: float = H + 0.02
	var vk := [P._kp(nk, N + 0.0, 0.034), [N - 0.055, ch.x * 0.95, ch.y * 0.98 + 0.016, ch.z * 1.04 - 0.012], P._kp(ch, C - 0.03, 0.03), P._kp(wa, H + 0.12, 0.032), P._kp(wa, hem, 0.036)]
	var vf := func(a: float, y: float, _v: float) -> float:
		var aa: float = absf(a)
		return smoothstep(0.08, 0.3, aa) * (0.005 * sin(a * 5.0 + y * 9.0) + 0.003 * sin(a * 11.0 + 0.6))
	var vtop := func(a: float) -> float: return N - 0.03 + 0.03 * smoothstep(0.35, 1.25, absf(a)) - 0.005 * smoothstep(2.0, 2.8, absf(a))
	var tsk := func(p): return k.torso_skin(maxf(p.y, H + 0.005))
	var vg: Dictionary = P._cl(k, {"keys": vk, "ny": 30, "na": 88, "top": func(a): return vtop.call(float(a)), "hem": func(_a): return hem, "fold": vf,
		"col": func(_a, _y, _v): return orn, "gain": 6.0, "th": 0.007, "inner": orn.darkened(0.35), "skin": tsk})
	P._cord(k, vg["top"], 0.0042, orn.darkened(0.06), true, tsk)
	P._cord(k, vg["hem"], 0.0048, orn.darkened(0.1), true, tsk)
	var vff := func(a, y): return vf.call(float(a), float(y), 0.0)
	AJ._zip(k, vk, vff, N - 0.035, hem + 0.01, orn.darkened(0.18), Color(0.75, 0.75, 0.78), tsk)
	var cg: Dictionary = AJ._stand(k, nk, 0.055, 0.012, orn, orn.darkened(0.3), 0.04, 0.006)
	for e2 in [cg["ea"], cg["eb"]]:
		P._cord(k, e2, 0.003, orn.lightened(0.05), false, func(p): return k.torso_skin(minf(p.y, N)))
	# göğüs kayışı + iki siyah çanta (omuzdan inen dikey kayışlar üstünde)
	P._sash(k, vk, C - 0.045, 0.013, 0.012, gy.darkened(0.15), 0.05)
	for sg in [1.0, -1.0]:
		P._strap(k, vk, [Vector2(sg * 0.12, N - 0.04), Vector2(sg * 0.13, C - 0.05)], true, 0.009, 0.011, 0.003, bk)
		var cp: Array = P._fp(vk, sg * 0.13, C - 0.02, true, 0.024)
		P._boxr(k, cp[0], Vector3(0.014, 0, 0), Vector3(0, 0.026, 0), (cp[1] as Vector3) * 0.012, bk, k.torso_skin(C), 0.35)
		P._boxr(k, (cp[0] as Vector3) + (cp[1] as Vector3) * 0.012 + Vector3(0, 0.018, 0), Vector3(0.015, 0, 0), Vector3(0, 0.008, 0), (cp[1] as Vector3) * 0.004, bk.lightened(0.08), k.torso_skin(C), 0.3)
	# gri kemer + toka
	var by: float = H + 0.0
	var bkeys := [P._kp(wa, H + 0.12, 0.03), P._kp(hp, H - 0.06, 0.03)]
	P._sash(k, bkeys, by, 0.02, 0.016, gy.darkened(0.25), 0.06)
	var bx: Array = P._fp(bkeys, 0.0, by, true, 0.03)
	P._boxr(k, bx[0], Vector3(0.016, 0, 0), Vector3(0, 0.014, 0), (bx[1] as Vector3) * 0.004, Color(0.6, 0.6, 0.64), k.torso_skin(H), 0.3)
	# önlük: kemerin altından uyluk ortasına, önde; bacakla açılır
	var ah: float = H - 0.33
	var ak := [P._kp(wa, H + 0.02, 0.04), P._kp(hp, H - 0.06, 0.045), P._kp(hp, ah, 0.07)]
	var ask := func(p: Vector3) -> Array: return k.cloth_skin(p, ah)
	var ag: Dictionary = P._cl(k, {"keys": ak, "ny": 22, "na": 40, "rng": func(_v: float) -> Vector2: return Vector2(-0.75, 0.75), "top": func(_a: float) -> float: return H - 0.005,
		"hem": func(a: float) -> float: return ah + 0.02 * absf(a), "fold": func(a: float, y: float, _v: float) -> float: return 0.008 * sin(a * 7.0 + y * 6.0),
		"col": func(_a, _y, _v): return gy, "inner": gy.darkened(0.3), "skin": ask, "th": 0.006, "gain": 4.0})
	P._cord(k, ag["hem"], 0.004, gy.darkened(0.12), false, ask)
	# üç sıra parşömen tüpü: önlüğe yatay, iki uçta beyaz bant
	for row in 3:
		var yy: float = H - 0.075 - 0.08 * row
		for sg in [1.0, -1.0]:
			var pts := []
			for i in 6:
				var x: float = sg * lerpf(0.015, 0.1, float(i) / 5.0)
				var fp: Array = P._fp(ak, x, yy, true, 0.032)
				pts.append(fp[0])
			P._cord(k, pts, 0.019, sc, false, ask, 0.0, 10)
			for e in [0, 5]:
				var fp2: Array = P._fp(ak, sg * lerpf(0.015, 0.1, float(e) / 5.0 * 0.9 + 0.05), yy, true, 0.032)
				var bp := [(fp2[0] as Vector3) + Vector3(-0.004, 0, 0), (fp2[0] as Vector3) + Vector3(0.004, 0, 0)]
				P._cord(k, bp, 0.0205, wh, false, ask, 0.0, 10)


# ------------------------------------------------------------------ Kage no Hōi (ref kiyafet/images_25.jpg, Discord 2026-12-06): önü baştan sona açık, baldıra inen koyu gri-mor
## geniş kollu cübbe (kalın dönük yaka, içi koyu astar; etek sallanır), çıplak göğüs, belde kat kat sarılı kalın koyu teal kuşak ve sol yandan dize sarkan ucu,
## koyu mor bol pantolon bilekte toplanır, koyu baldırlık. Kadın bedende göğüs sargılı.
static func _kage_hoi(k) -> void:
	var cb := Color(0.33, 0.31, 0.38)
	var ln := Color(0.2, 0.19, 0.23)
	var tl := Color(0.13, 0.3, 0.34)
	var pu := Color(0.2, 0.15, 0.24)
	var dk := Color(0.15, 0.13, 0.17)
	var fem: bool = String(k.m.look.get("gender", "m")) == "f"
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
	# çıplak gövde (kadında göğüs sargısı)
	R._bare_torso(k, b, H - 0.03, not fem)
	if fem:
		var wk := []
		for y in [C + 0.06, C + 0.0, C - 0.06, C - 0.11]:
			wk.append(P._kp(k.M(y, k.UA), y, 0.007))
		var wc := Color(0.86, 0.84, 0.78)
		SE.body_layer(k, wk, 10, 52, func(_i, j, _p): return wc.darkened(0.08) if j in [0, 10] else wc, func(a, y): return 0.01 * sin(a * 9.0 + y * 40.0))
	# pantolon: bol, bilekte toplanır; baldırlık
	K._seat(k, b, pu)
	I._seat(k, b, pu)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		K._pant(k, le, pu, 0.022, 0.034, 0.74, 1.4 if sd == "Left" else 2.7)
		P._lt(k, le, func(s, a): return 0.03 + 0.012 * smoothstep(0.74, 0.7, float(s)) + 0.0015 * sin(float(a) * 3.0 + float(s) * 40.0), func(_s, _a, ins): return dk.darkened(0.3) if ins else dk, 0.7, 0.975, 16, 18, 0.02)   # pantolon ucuyla bindirir (0.745'te arada ten halkası görünüyordu, bacak.png)
	# kuşak: belde dört kat sarılı kalın bant (her tur hafif farklı), solda düğüm ve dize inen uç
	var bk0 := [P._kp(wa, H + 0.12, 0.03), P._kp(hp, H - 0.06, 0.03)]
	for i in 4:
		var y: float = H + 0.075 - 0.032 * i
		var lift: float = 0.014 + 0.004 * float(i % 2)
		P._sash(k, bk0, y, 0.03, lift, tl.darkened(0.06 * float(i % 2)), 0.1)
	var kn0: Array = P._fp(bk0, 0.13, H + 0.03, true, 0.04)
	var kp0: Vector3 = kn0[0]
	var ko: Vector3 = kn0[1]
	P._boxr(k, kp0, Vector3(0.028, 0, 0), Vector3(0, 0.03, 0), ko * 0.018, tl.darkened(0.1), k.torso_skin(H), 0.6)
	# sarkan uç: düğümün altından dize inen geniş yassı kumaş (bacağın önünde, bacakla açılır)
	# kaynakta uç geniş (gövde genişliğinin ~yarısı) ve dize iner
	var tk2 := [P._kp(hp, H + 0.02, 0.05), P._kp(hp, H - 0.1, 0.065), P._kp(hp, H - 0.44, 0.09)]
	var tsk2 := func(p: Vector3) -> Array: return k.cloth_skin(p, H - 0.46, 0.85)
	var tg: Dictionary = P._cl(k, {"keys": tk2, "ny": 18, "na": 16, "rng": func(v: float) -> Vector2: return Vector2(0.18 + 0.04 * v, 0.78 + 0.14 * v), "top": func(_a): return H + 0.01,
		"hem": func(a: float) -> float: return H - 0.46 + 0.05 * (a - 0.2), "fold": func(a: float, y: float, _v: float) -> float: return 0.012 * sin(a * 18.0 + y * 8.0),
		"col": func(_a, _y, _v): return tl.darkened(0.03), "gain": 3.0, "th": 0.006, "inner": tl.darkened(0.3), "skin": tsk2})
	P._cord(k, tg["hem"], 0.004, tl.darkened(0.15), false, tsk2)
	# cübbe: önü açık, baldıra iner; kalçadan aşağı açıklık büyür
	var hem: float = lerpf(KN, F, 0.62)
	# kaynakta (images_25) etek A biçiminde açılır: diz altında kalçanın ~2 katı genişlik, arkası daha bol (eskiden düz tüp gibi sarkıyordu)
	var keys := [P._kp(nk, N + 0.012, 0.03), [N - 0.055, ch.x * 1.04, ch.y * 0.98, ch.z * 1.06], P._kp(ch, C - 0.03, 0.04), [H + 0.12, wa.x + 0.08, wa.y + 0.08, wa.z - 0.1], [H - 0.04, hp.x + 0.1, hp.y + 0.1, hp.z - 0.15],
		[KN + 0.08, hp.x + 0.2, hp.y + 0.17, hp.z - 0.27], [hem, hp.x + 0.29, hp.y + 0.22, hp.z - 0.38]]
	var gap := func(y: float) -> float: return lerpf(0.62, 0.55, smoothstep(N, C, y)) + 0.3 * smoothstep(H + 0.05, hem, y)
	var rf := func(v: float) -> Vector2:
		var y: float = lerpf(N + 0.012, hem, v)
		return Vector2(gap.call(y), TAU - float(gap.call(y)))
	var kf := func(a: float, y: float, _v: float) -> float:
		var t: float = clampf((H - y) / (H - hem), 0.0, 1.0)
		var up: float = clampf((y - H) / (N - H), 0.0, 1.0)
		return t * (0.03 * sin(a * 5.0 + 0.4) + 0.014 * sin(a * 9.0 + 1.7)) + (1.0 - up) * 0.007 * sin(a * 7.0 + y * 10.0)
	var fam := func(p): return AA._fam(k, p, hem)
	var dv0: int = (k.m._sk["ov"] as PackedVector3Array).size()
	# üst kenar: önde (ön kenarlara doğru) boyundan omuz-göğüs hizasına iner; eskiden ön uçlar boynun yanından çeneye dik çıkıyordu (bacak.png)
	var topf := func(a: float) -> float:
		var fr: float = absf(wrapf(a, -PI, PI))   # önden açı (0 ön, ±π sırt)
		return N + 0.012 - 0.07 * smoothstep(1.7, 0.7, fr)
	var g: Dictionary = P._cl(k, {"keys": keys, "ny": 56, "na": 96, "rng": rf, "top": topf, "hem": func(_a): return hem, "fold": kf,
		"col": func(_a, y, _v): return cb.darkened(0.05 if y < H - 0.2 else 0.0), "gain": 5.0, "th": 0.007, "inner": ln, "skin": fam})
	P._cord(k, g["hem"], 0.005, cb.darkened(0.15), false, fam)
	# ön kenarlar: içe dönük astar bandı (kalın yaka gibi boyundan eteğe); cübbeyle birlikte sallanır
	AA._edge_band(k, g["ea"], 0.03, 0.006, ln.lightened(0.04), fam, 1.0)
	AA._edge_band(k, g["eb"], 0.03, 0.006, ln.lightened(0.04), fam, -1.0)
	k.c["dyn"] = (k.c.get("dyn", []) as Array) + [[dv0, (k.m._sk["ov"] as PackedVector3Array).size(), 0.6]]
	# ensede kalın dönük yaka
	var cg: Dictionary = AJ._stand(k, nk, 0.05, 0.85, cb.lightened(0.04), ln, 0.05, 0.02)   # yalnız ense + yanlar (0.2'de çeneye kadar sarıyordu, bacak.png)
	for e2 in [cg["ea"], cg["eb"]]:
		P._cord(k, e2, 0.006, cb.lightened(0.06), false, func(p): return k.torso_skin(minf(p.y, N)))
	# geniş kollar: bileğe iner
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		NN._bell(k, ar, cb, ln, 0.12, 0.95, cb.darkened(0.08), 0.03, 1.4 if sd == "Left" else 2.9)   # kaynakta bilekte çok geniş ağız
