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

const DONE := ["ss_tabi_manto", "ss_makimono_tsukai", "ss_kage_hoi", "ss_akaeri_jaji"]


static func recipe(k, sid: String) -> void:
	P._cur_leg = 0.58
	P._cur_long = false
	match sid:
		"ss_tabi_manto": _tabi(k)
		"ss_makimono_tsukai": _makimono(k)
		"ss_kage_hoi": _kage_hoi(k)
		"ss_akaeri_jaji": _akaeri(k)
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
		# pantolon baldırlığın üstünde bol toplanır (ref): katlanan kumaş halkası
		P._lt(k, le, func(s, a): return 0.034 + 0.012 * sin(PI * clampf((float(s) - 0.55) / 0.08, 0.0, 1.0)) + 0.005 * sin(float(a) * 5.0 + float(s) * 60.0), func(_s, _a, ins): return pn.darkened(0.3) if ins else pn.darkened(0.04), 0.55, 0.63, 8, 20, 0.02)
		P._wraps(k, le, 0.62, 0.635, 2, 0.034, 0.008, dk.lightened(0.06), 0.0)   # baldırlığın kalın üst ağzı
		P._wraps(k, le, 0.93, 0.95, 2, 0.022, 0.006, dk.lightened(0.05), 0.0)   # bilekte kıvrım
	# lila üst: düz kesim, uyluk üstüne iner; yalnız sol yanda kalçadan eteğe yırtmaç (içinden koyu iç katman görünür)
	var th: float = H - 0.19
	var sy: float = H - 0.07      # yırtmaç üst ucu
	var sa: float = 0.16          # yırtmaç açısı: ön patın altından iner (ref)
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
	# ön pat (ref): yakadan yırtmaca inen, bir kat kalkık açık lila şerit; iç kenarı dikişli, yırtmaçta kenar olarak devam eder
	var px0: float = 0.012
	var px1: float = 0.048
	P._patch(k, tk, px0, px1, sy + 0.005, N - 0.03, true, 0.004, li.lightened(0.07), 0.15, 6, 18, tsk)
	Q._run(k, tk, tff, [Vector2(0.07, N - 0.035), Vector2(0.06, C - 0.05), Vector2(0.045, sy + 0.01)], 0.0018, 0.008, 0.0015, li.darkened(0.2), tsk, 12)
	Q._run(k, tk, tff, [Vector2(0.255, N - 0.035), Vector2(0.24, C - 0.05), Vector2(0.21, sy + 0.01)], 0.0018, 0.008, 0.0015, li.darkened(0.12), tsk, 12)
	for ed in [tl["ea"], tl["eb"]]:   # yırtmaç kenarları: katlı kalın kenar
		P._cord(k, ed, 0.004, li.darkened(0.12), false, tsk)
	for sd in ["Left", "Right"]:
		var ar: Dictionary = I._limb(k, sd, false)
		AJ._sleeve(k, ar, li, 0.9, 0.7 if sd == "Left" else 2.0, 0.019, 0.009, li.darkened(0.3))
		I._cap(k, ar, li, 0.019)
		I._cuff(k, ar, 0.86, 0.905, 0.024, li.darkened(0.08))
		Z._glove_full(k, sd, dk)
	# pelerin (baştan, 2026-12-06; ref laqzimdir.png Boruto Sasuke): iki omzu ve yakayı örter, KOLLARIN ARKASINDAN baldıra iner, önü açık.
	# Eski pelerin kolları içine alan kapalı tüptü: kol inince / kalkınca yüzey katlanıp delik açıyor, savaşta yırtılmış gibi görünüyordu.
	# Omuz başı (koltuk altının üstü) üst kolu izler (kol kalkınca pelerin omuzla kalkar); koltuk altından aşağısı sırtta, etek bacakları
	# izler (k.cloth_skin: kombolarda perde gibi asılı kalmaz). Kumaş fiziği yok (zincirler bacak bağını siliyordu).
	var hb: float = lerpf(KN, F, 0.72)   # ref: bileğin biraz üstü
	var UA: float = float(k.UA)
	var sw: float = UA + 0.115    # omuz başında yarı genişlik (kol başının üstünü örter)
	var bw: float = UA + 0.13     # koltuk altından aşağı: kolun hemen arkasında
	var ks := [P._kp(nk, N + 0.02, 0.05), [N - 0.005, sw - 0.04, ch.y * 1.25 + 0.02, ch.z * 1.3], [N - 0.045, sw, ch.y * 1.3 + 0.03, ch.z * 1.45], [C + 0.07, sw + 0.01, ch.y * 1.15 + 0.03, ch.z - 0.08], [C - 0.01, sw - 0.005, ch.y * 0.95, ch.z - 0.12],
		[C - 0.06, bw, wa.y + 0.05, ch.z - 0.15], [H + 0.1, bw + 0.01, wa.y + 0.06, wa.z - 0.16], [H - 0.04, bw + 0.03, hp.y + 0.06, hp.z - 0.16], [KN + 0.06, bw + 0.06, hp.y + 0.08, hp.z - 0.18],
		[hb, bw + 0.08, hp.y + 0.08, hp.z - 0.2]]   # kolların ARKASINDA ama arkadan kolları örtecek kadar geniş + derin (koşuda geri giden kol sırttan ~17 cm)
	# kapsama: omuz hizasında önden omuz başına kadar, koltuk altından aşağı yalnız kolların arkası (önü ve yanları açık)
	var cov := func(y: float) -> float:
		var u: float = smoothstep(C + 0.07, C - 0.05, y)    # 0 omuz, 1 koltuk altı ve aşağısı
		return lerpf(0.5, 2.0, u) - 0.12 * smoothstep(H, hb, y)   # aşağıda etek biraz öne sarar (adımda yanlardan görünür)
	var csk := func(p: Vector3) -> Array:
		if p.y < H + 0.02:
			return k.cloth_skin(p, hb)
		var r0: Array = O._upper_skin(k, p, sw)
		# omuz başı: üst kolu izler (yalnız omuz ekleminin dışında ve koltuk altının üstünde) + köprücük
		var ax: float = smoothstep(UA * 0.55, UA + 0.05, absf(p.x)) * smoothstep(C - 0.05, C + 0.05, p.y)
		if ax > 0.0:
			var ra := []
			for e: Array in r0:
				ra.append([e[0], float(e[1]) * (1.0 - ax * 0.5)])
			var sd: String = "Left" if p.x > 0.0 else "Right"
			ra.append([sd + "UpperArm", ax * 0.18])
			ra.append([sd + "Shoulder", ax * 0.32])
			r0 = ra
		# belden kalçaya geçiş: gövde dönünce basamak olmasın
		var tw: float = smoothstep(C - 0.04, H + 0.02, p.y) * 0.5
		if tw <= 0.0:
			return r0
		var rr := []
		for e: Array in r0:
			rr.append([e[0], float(e[1]) * (1.0 - tw)])
		rr.append(["Hips", tw])
		return rr
	var cf := func(a: float, y: float, _v: float) -> float:
		var t2: float = clampf((C - y) / maxf(0.05, C - hb), 0.0, 1.0)
		var bk: float = smoothstep(2.2, 3.0, absf(wrapf(a, -PI, PI)))
		# omuzdan aşağı derinleşen dikey kıvrımlar (sırtta düz ortalı), omuz başında hafif dalga
		return t2 * ((0.035 + 0.01 * bk) * sin(a * 6.0 + 0.3) + 0.015 * sin(a * 13.0 + 1.2)) + (1.0 - t2) * 0.004 * sin(a * 8.0 + y * 20.0)
	var g: Dictionary = P._cl(k, {"keys": ks, "ny": 40, "na": 90, "rng": func(v: float) -> Vector2: return Vector2(cov.call(lerpf(N + 0.014, hb, v)), TAU - float(cov.call(lerpf(N + 0.014, hb, v)))), "top": func(_a: float) -> float: return N + 0.014,
		"hem": func(a: float) -> float: return hb + 0.035 * sin(a * 2.0 + 0.7) + 0.02 * smoothstep(2.6, 3.1, absf(wrapf(a, -PI, PI))), "fold": cf,
		"col": func(_a, y, _v): return nv.darkened(0.05 if y < H - 0.25 else 0.0), "inner": lv, "skin": csk, "th": 0.008, "gain": 5.5})
	P._cord(k, g["hem"], 0.0045, nv.darkened(0.2), false, csk, 0.0, 6)
	# ön kenarlar: içe kıvrık kalın kenar (lila astar görünür), omuz başında kapanır
	AA._edge_band(k, g["ea"], 0.022, 0.006, lv.darkened(0.08), csk, 1.0)
	AA._edge_band(k, g["eb"], 0.022, 0.006, lv.darkened(0.08), csk, -1.0)
	var cff := func(a2, y2): return cf.call(float(a2), float(y2), 0.0)
	# sırt orta dikişi + omuz dikişleri (pelerin üç parça kesim)
	Q._run(k, ks, cff, [Vector2(3.1, N - 0.03), Vector2(3.1, C - 0.1), Vector2(3.1, H), Vector2(3.1, hb + 0.05)], 0.002, 0.009, 0.0015, nv.darkened(0.3), csk, 16)
	for sg in [1.0, -1.0]:
		Q._run(k, ks, cff, [Vector2(sg * 0.9, N - 0.01), Vector2(sg * 1.5, N - 0.05), Vector2(sg * 2.2, C + 0.02)], 0.0018, 0.009, 0.0015, nv.darkened(0.25), csk, 10)
	# dik yaka (pelerinin)
	var cg: Dictionary = AJ._stand(k, nk, 0.1, 0.3, nv, lv, 0.06, 0.03)   # ref: çeneye kadar kalkan büyük yaka, önde açık, dışa açılır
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
		var pa: Callable = K._pant(k, le, pu, 0.016, 0.02, 0.76, 1.4 if sd == "Left" else 2.5)
		# baldır sargısı: altta bacağa oturan koyu kat (turlar arasından ve sandalet ağzından ten görünmesin), üstünde sık, yassı, eğik turlar
		P._lt(k, le, func(_s, _a): return 0.006, func(_s, _a, ins): return bk.darkened(0.3) if ins else bk, 0.73, 1.0, 14, 18)
		for i in 13:
			var s: float = lerpf(0.75, 0.985, float(i) / 12.0)
			k.wrap_turn(P._lp(le, s), P._ld(le, s), P._lr(le, s) + 0.0085, 0.011, 0.012 * (1.0 if i % 2 == 0 else -1.0), bk.lightened(0.06 * float(i % 2)), P._lskin(le, s))
		if sd == "Right":   # uylukta beyaz bant
			for i in 2:
				var s2: float = 0.56 + 0.035 * i   # önlüğün ucunun hemen altı (ref)
				var po := 0.0   # pantolonun bu yükseklikteki en kalın yeri: bant kumaşın dışına oturur (sabit +2.4 cm bacağın içine giriyordu)
				for q in 24:
					po = maxf(po, float(pa.call(s2, TAU * q / 24.0 - PI)))
				k.wrap_turn(P._lp(le, s2), P._ld(le, s2), P._lr(le, s2) + po + 0.0045, 0.013, 0.006, wh, P._lskin(le, s2))
		var ar: Dictionary = I._limb(k, sd, false)
		AJ._sleeve(k, ar, pu, 0.925, 0.7 if sd == "Left" else 2.0, 0.016, 0.006, pu.darkened(0.3))
		I._cap(k, ar, pu, 0.016)
		Z._glove_full(k, sd, bk)
	# yelek: dik yakadan bele, kolsuz, önü fermuarlı
	var hem: float = H + 0.02
	var vk := [P._kp(nk, N + 0.0, 0.034), [N - 0.055, ch.x * 0.95, ch.y * 0.96 + 0.01, ch.z * 1.02 - 0.008], [C - 0.03, ch.x + 0.022, ch.y + 0.022, ch.z - 0.036], [H + 0.12, wa.x + 0.024, wa.y + 0.024, wa.z - 0.04], [hem, wa.x + 0.03, wa.y + 0.03, wa.z - 0.046]]   # arkada daha pay: mor üst sırtta turuncunun içinden çıkıyordu   # oturan yelek (eskisi kutu gibi boldu)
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
	# omuz koşum kayışları: önde göğüs çantalarına iner, omzun üstünden sırta geçip kürek kemiği altında biter (ref: siyah dikey kayışlar)
	for sg in [1.0, -1.0]:
		P._strap(k, vk, [Vector2(sg * 0.115, N - 0.035), Vector2(sg * 0.125, C + 0.01)], true, 0.011, 0.012, 0.003, bk)
		P._strap(k, vk, [Vector2(sg * 0.115, N - 0.035), Vector2(sg * 0.1, C - 0.06)], false, 0.011, 0.012, 0.003, bk)
		# çanta: kapaklı dikdörtgen kese (gövde + kapak + toka), kayışın ucunda göğsün üst yanında
		var cp: Array = P._fp(vk, sg * 0.125, C - 0.005, true, 0.02)
		var c0: Vector3 = cp[0]
		var cn: Vector3 = cp[1]
		P._boxr(k, c0 + cn * 0.016, Vector3(0.024, 0, 0), Vector3(0, 0.036, 0), cn * 0.016, bk, k.torso_skin(C), 0.4)
		P._boxr(k, c0 + cn * 0.034 + Vector3(0, 0.026, 0), Vector3(0.026, 0, 0), Vector3(0, 0.012, 0), cn * 0.004, bk.lightened(0.07), k.torso_skin(C), 0.3)   # kapak
		P._boxr(k, c0 + cn * 0.039 + Vector3(0, 0.016, 0), Vector3(0.006, 0, 0), Vector3(0, 0.006, 0), cn * 0.002, Color(0.55, 0.55, 0.58), k.torso_skin(C), 0.2)   # çıtçıt
	# göğüs kayışı: çantaların arasından gövdeyi saran açık gri bant, ortada siyah toka (ref)
	P._sash(k, vk, C - 0.02, 0.014, 0.014, gy.darkened(0.12), 0.05)
	var tb: Array = P._fp(vk, 0.0, C - 0.02, true, 0.03)
	P._boxr(k, (tb[0] as Vector3) + (tb[1] as Vector3) * 0.006, Vector3(0.02, 0, 0), Vector3(0, 0.013, 0), (tb[1] as Vector3) * 0.006, bk, k.torso_skin(C), 0.3)
	P._boxr(k, (tb[0] as Vector3) + (tb[1] as Vector3) * 0.0125, Vector3(0.012, 0, 0), Vector3(0, 0.005, 0), (tb[1] as Vector3) * 0.002, Color(0.6, 0.6, 0.63), k.torso_skin(C), 0.2)
	# gri kemer + toka
	var by: float = H + 0.0
	var bkeys := [P._kp(wa, H + 0.12, 0.03), P._kp(hp, H - 0.06, 0.03)]
	P._sash(k, bkeys, by, 0.02, 0.016, gy.darkened(0.25), 0.06)
	var bx: Array = P._fp(bkeys, 0.0, by, true, 0.03)
	P._boxr(k, bx[0], Vector3(0.016, 0, 0), Vector3(0, 0.014, 0), (bx[1] as Vector3) * 0.004, Color(0.6, 0.6, 0.64), k.torso_skin(H), 0.3)
	# önlük (ref: Hotaka): kemerden SAĞ uyluğun ön-yanına inen gri önlük, kalçada geniş, uyluk ortasında daralır; koyu biyeli.
	# Bacağı izler (k.cloth_skin), adımda uylukla kalkar.
	var ah: float = H - 0.36
	var a0: float = -1.62    # dış yan (sağ kalça yanı)
	var a1: float = -0.12    # ön orta çizginin hemen sağı
	var ak := [P._kp(wa, H + 0.02, 0.036), P._kp(hp, H - 0.06, 0.04), P._kp(hp, H - 0.2, 0.05), P._kp(hp, ah, 0.06)]
	var ask := func(p: Vector3) -> Array: return k.cloth_skin(p, ah)
	var arng := func(v: float) -> Vector2:   # aşağıda iç kenar dışa doğru çekilir (önlük uyluğa doğru daralır)
		return Vector2(a0 + 0.08 * v, a1 - 0.34 * v * v)
	var afold := func(a: float, y: float, _v: float) -> float:
		var t: float = clampf((H - 0.06 - y) / 0.3, 0.0, 1.0)
		return 0.004 * sin(a * 9.0 + y * 5.0) + t * 0.006 * sin(a * 5.0 + 1.1)
	var ag: Dictionary = P._cl(k, {"keys": ak, "ny": 26, "na": 44, "rng": arng, "top": func(_a: float) -> float: return H - 0.005,
		"hem": func(a: float) -> float: return ah + 0.035 * smoothstep(a1, a0, a), "fold": afold,
		"col": func(_a, y, _v): return gy.darkened(0.04 * smoothstep(H - 0.25, ah, y)), "inner": gy.darkened(0.3), "skin": ask, "th": 0.007, "gain": 4.0})
	for ed in [ag["ea"], ag["eb"], ag["hem"]]:   # koyu biye (üç kenar)
		P._cord(k, ed, 0.0045, gy.darkened(0.42), false, ask)
	P._cord(k, ag["top"], 0.006, gy.darkened(0.3), false, ask)   # üstte kemere dikili kalın kenar
	# parşömen tüpleri (ref: önlükte üç sıra, her sırada TEK yatay rulo; dış ucunda koyu makara başı + topuz, gövdede iki açık yeşil
	# bant, önlüğe dikili iki gri tutma halkası). Her rulo düz silindir: gövde krem kâğıt, uçlarda biraz daha geniş koyu makara diski.
	var pap := Color(0.86, 0.84, 0.76)
	var grn := Color(0.48, 0.7, 0.44)
	var rod := Color(0.34, 0.33, 0.33)
	var R0: float = 0.019     # kâğıt yarıçapı
	var L0: float = 0.145     # rulo boyu
	for row in 3:
		var yy: float = H - 0.085 - 0.082 * float(row)
		var ai: float = -0.3 + 0.03 * float(row)                     # iç uç açısı
		var ao: float = -1.38 + 0.02 * float(row)                    # dış uç açısı (sağ yan)
		var pi0: Array = P._sa(ak, ai, yy, 0.0)
		var po0: Array = P._sa(ak, ao, yy, 0.0)
		var ax: Vector3 = ((po0[0] as Vector3) - (pi0[0] as Vector3))
		ax.y = 0.0
		ax = ax.normalized()
		var mid: Vector3 = ((pi0[0] as Vector3) + (po0[0] as Vector3)) * 0.5
		var nm: Vector3 = ((pi0[1] as Vector3) + (po0[1] as Vector3)).normalized()
		# kirişin ortası yüzeyin içinde kalmasın: orta noktadaki yüzey derinliğine göre dışa it
		var pm: Array = P._sa(ak, (ai + ao) * 0.5, yy, 0.0)
		var sink: float = maxf(0.0, ((pm[0] as Vector3) - mid).dot(nm))
		var cen: Vector3 = mid + nm * (sink + R0 + 0.008)
		var e0: Vector3 = cen - ax * L0 * 0.5
		var pts := []
		var ns := 34
		for q in ns + 1:
			pts.append(e0 + ax * (L0 + 0.016) * float(q) / ns - ax * 0.0)
		var prof := func(sv: float, _a: float) -> float:
			var x: float = sv * (L0 + 0.016)    # 0 iç uç .. dış uç (topuz)
			if x < 0.003: return 0.0
			if x < 0.009: return R0 + 0.0025           # iç makara diski
			if x < L0 - 0.004: return R0               # kâğıt
			if x < L0 + 0.003: return R0 + 0.003       # dış makara diski
			if x < L0 + 0.012: return 0.0075            # topuz
			if x < L0 + 0.016: return 0.005
			return 0.0
		var pcol := func(sv: float, _a: float, _p) -> Color:
			var x: float = sv * (L0 + 0.016)
			if x < 0.009 or x >= L0 - 0.004: return rod.lightened(0.08 if x > L0 + 0.003 else 0.0)
			var u: float = (x - 0.009) / (L0 - 0.013)
			if absf(u - 0.2) < 0.075 or absf(u - 0.8) < 0.075: return grn
			if absf(u - 0.2) < 0.09 or absf(u - 0.8) < 0.09: return grn.darkened(0.25)
			if absf(u - 0.5) < 0.012: return pap.darkened(0.18)   # kâğıdın kat ucu
			return pap
		var rsk := func(_sv, p): return k.cloth_skin(p, ah)
		P._tb(k, pts, prof, pcol, rsk, 16)
		# tutma halkaları: önlükten çıkıp rulonun üstünden geçen gri bez bant
		for u in [0.36, 0.64]:
			var c2: Vector3 = e0 + ax * (0.009 + (L0 - 0.013) * u)
			var up2: Vector3 = Vector3.UP
			var out2: Vector3 = nm
			var lp := []
			for q in 9:
				var th: float = lerpf(-PI * 0.62, PI * 0.62, float(q) / 8.0)
				lp.append(c2 + (out2 * cos(th) + up2 * sin(th)) * (R0 + 0.003) - out2 * 0.002)
			lp.push_front(c2 - out2 * (R0 + 0.006) + up2 * (R0 * 0.75))
			lp.append(c2 - out2 * (R0 + 0.006) - up2 * (R0 * 0.75))
			P._bd(k, lp, 0.0065, 0.0025, gy.darkened(0.12), false, ask)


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
		var wc := Color(0.16, 0.14, 0.2)   # koyu sargı: beyazı cübbenin açık önünde parlıyor, sırtta cübbeden taşıyordu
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
	var keys := [P._kp(nk, N + 0.012, 0.03), [N - 0.055, ch.x * 1.04, ch.y * 0.98, ch.z * 1.06 - 0.012], [C - 0.03, ch.x + 0.04, ch.y + 0.04, ch.z - 0.054], [H + 0.12, wa.x + 0.08, wa.y + 0.08, wa.z - 0.1], [H - 0.04, hp.x + 0.08, hp.y + 0.08, hp.z - 0.1],
		[KN + 0.08, hp.x + 0.12, hp.y + 0.07, hp.z - 0.15], [hem, hp.x + 0.16, hp.y + 0.08, hp.z - 0.2]]   # onaylı uzun cübbe ölçüsü (aa): eski +0.29/-0.38 balon gibi şişiyordu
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
	# kumaş fiziği YOK: zincirler eteği yalnız kalçaya asıp bacak bağını siliyordu (kombolarda "abiye perde gibi asılı", bacaklar içinden çıkıyordu);
	# etek bacakları izler (_fam), ikincil hareket kuşak ucunda
	# ensede kalın dönük yaka
	var cg: Dictionary = AJ._stand(k, nk, 0.05, 0.85, cb.lightened(0.04), ln, 0.05, 0.02)   # yalnız ense + yanlar (0.2'de çeneye kadar sarıyordu, bacak.png)
	for e2 in [cg["ea"], cg["eb"]]:
		P._cord(k, e2, 0.006, cb.lightened(0.06), false, func(p): return k.torso_skin(minf(p.y, N)))
	# geniş kollar: bileğe iner
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		NN._bell(k, ar, cb, ln, 0.075, 0.95, cb.darkened(0.08), 0.03, 1.4 if sd == "Left" else 2.9)   # kaynakta bilekte çok geniş ağız


# ------------------------------------------------------------------ Akaeri Jāji (kullanıcı 2026-12-07 zzo.png + ref Shinobi Striker "Boruto Outfit" 8 renk, anime çizimi): fermuarı açık siyah eşofman ceketi
## (içi pembe dik yaka, kolun dış yanından manşete ve gövdenin yanından eteğe inen pembe şerit, iki kenarda gümüş fermuar), siyah ribanalı yakası olan beyaz tişört,
## ince zincirli kolye, belde siyah bant, bol siyah pantolon baldır botuna toplanır, sağ uylukta beyaz-gri-beyaz sargı ve dış yanda kunai kılıfı
static func _akaeri(k) -> void:
	var bk := Color(0.12, 0.12, 0.13)
	var pk := Color(0.88, 0.3, 0.5)
	var pc := Color(0.15, 0.15, 0.16)
	var wh := Color(0.93, 0.93, 0.92)
	var gy := Color(0.5, 0.5, 0.53)
	var sv_c := Color(0.76, 0.77, 0.8)
	var skc: Color = Q._skc(k)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var b: Dictionary = P._base(k)
	var nk: Vector3 = b["nk"]
	var nsk := func(p): return Q._nsk(k, p)
	# tişört: boyun açık ten, siyah riba yaka, beyaz gövde belin biraz altına
	var ny: float = N + 0.012
	var ik: Array = P._inner(k, b, func(_i, _j, p): return skc if float(p.y) > ny + 0.012 else (bk if float(p.y) > ny - 0.004 else wh), 0.006, H - 0.035)
	var nr := []
	for i in 40:
		nr.append(Q._spt(ik, Callable(), TAU * i / 40.0 - PI, ny + 0.004, 0.003)[0])
	P._cord(k, nr, 0.0042, bk.lightened(0.05), true, nsk)
	# kolye: iki yandan göğüse inen ince zincir + küçük uç
	var nl_pts := []
	for i in 25:
		var t := float(i) / 24.0
		var a: float = lerpf(-1.25, 1.25, t)
		var y: float = ny + 0.006 - 0.085 * (1.0 - pow(absf(2.0 * t - 1.0), 1.6))
		nl_pts.append(Q._spt(ik, Callable(), a, y, 0.0035)[0])
	P._cord(k, nl_pts, 0.0011, sv_c, false, func(p): return k.torso_skin(p.y), 0.0, 4)
	var pe: Array = Q._spt(ik, Callable(), 0.0, ny + 0.006 - 0.085 - 0.012, 0.005)
	P._boxr(k, pe[0], Vector3(0.006, 0, 0), Vector3(0, 0.011, 0), (pe[1] as Vector3) * 0.0025, sv_c.darkened(0.15), k.torso_skin(N - 0.07), 0.45)
	# pantolon: kalça + belde siyah bant, bol bacak baldır botuna toplanır
	K._seat(k, b, pc)
	I._seat(k, b, pc)
	var sk: Array = R._seat_keys(k, b)
	P._sash(k, sk, H + 0.012, 0.024, 0.012, bk, 0.1)
	for sd in ["Left", "Right"]:
		var le: Dictionary = P._limb(k, sd, true)
		var kn: float = le["kn"]
		var s1: float = kn + 0.2
		var sv: float = 1.6 if sd == "Left" else 0.5
		AJ._boot(k, le, kn + 0.13, bk, bk.lightened(0.1))
		var pa: Callable = AJ._pleg(k, le, pc, s1, 0.022, 0.026, sv, 0.45)
		P._lt(k, le, func(s, a): return float(pa.call(float(s), float(a))) * 0.6 + 0.003, func(_s, _a, ins): return pc.darkened(0.3) if ins else pc.darkened(0.1), s1 - 0.025, s1 + 0.006, 3, 22)
		if sd == "Right":
			var s0: float = kn * 0.6
			var po := 0.0
			for q in 24:
				po = maxf(po, float(pa.call(s0, TAU * q / 24.0 - PI)))
			var ad := func(s, a): return float(pa.call(float(s), float(a))) * 0.5 + po * 0.5 + 0.004
			Q._ring_on(k, le, s0 - 0.018, ad, 0.009, wh, 0.0035)
			Q._ring_on(k, le, s0, ad, 0.0075, gy, 0.0025)
			Q._ring_on(k, le, s0 + 0.018, ad, 0.009, wh, 0.0035)
			# kunai kılıfı: sargının altından sarkan, dış yanda
			var sg: float = le["sg"]
			var s2: float = s0 + 0.075
			var c0: Vector3 = P._lp(le, s2)
			var rr: float = P._lr(le, s2) + maxf(float(pa.call(s2, sg * PI * 0.5)), po * 0.8)
			var o := Vector3(sg, 0, 0)
			var bo := [[sd + "UpperLeg", 1.0]]
			var ce: Vector3 = c0 + o * (rr + 0.017) + Vector3(0, 0, 0.008)
			P._boxr(k, ce, Vector3(0, 0, 0.034), Vector3(0, 0.07, 0), o * 0.016, bk, bo, 0.26)
			P._boxr(k, ce + Vector3(0, 0.05, 0) + o * 0.004, Vector3(0, 0, 0.037), Vector3(0, 0.02, 0), o * 0.018, bk.lightened(0.08), bo, 0.3)
			P._boxr(k, ce + Vector3(0, 0.05, 0) + o * 0.0235, Vector3(0, 0, 0.006), Vector3(0, 0.006, 0), o * 0.002, sv_c, bo, 0.5)
			Q._ring_on(k, le, s2 + 0.03, ad, 0.005, bk.lightened(0.05), 0.002)
	# ceket: kalçaya iner, önü açık, hafif bol
	var hem: float = H - 0.075
	var top: float = N + 0.012
	var jk: Array = AJ._jkeys(k, b, top, hem, 0.042, 0.05)
	var jf := func(a: float, y: float) -> float:
		var aw: float = absf(a)
		var t: float = clampf((C - y) / (C - hem), 0.0, 1.0)
		return smoothstep(0.35, 0.8, aw) * (t * (0.014 * sin(a * 5.0 + 0.8) + 0.006 * sin(a * 11.0 + 2.0)) + (1.0 - t) * 0.006 * sin(a * 4.0 + y * 12.0)) + 0.008 * exp(-pow((y - H - 0.02) / 0.05, 2.0)) * smoothstep(0.6, 1.4, aw)
	var e_at := func(y: float) -> float:
		return lerpf(0.3, 0.46, smoothstep(N - 0.02, C - 0.06, y)) + 0.06 * smoothstep(H + 0.12, hem, y)
	var jsk: Callable = AJ._jsk(k, hem)
	var jg: Dictionary = P._cl(k, {"keys": jk, "ny": 46, "na": 92, "rng": func(v):
		var e: float = e_at.call(lerpf(top, hem, float(v)))
		return Vector2(e, TAU - e),
		"top": func(_a): return top, "hem": func(_a): return hem, "fold": func(a, y, _v): return jf.call(float(a), float(y)),
		"col": func(_a, _y, _v): return bk, "gain": 7.0, "th": 0.007, "inner": bk.darkened(0.35), "skin": jsk})
	var jff := func(a, y): return jf.call(float(a), float(y))
	# iki kenarda gümüş fermuar (bant + diş)
	for ed in [jg["ea"], jg["eb"]]:
		P._bd(k, ed, 0.0045, 0.0018, bk.lightened(0.12), false, jsk)
		P._cord(k, ed, 0.0017, sv_c, false, jsk, 0.0, 5)
	var zt: Array = jg["ea"]
	if zt.size() > 2:
		var zb: Vector3 = zt[zt.size() - 1]
		P._boxr(k, zb + Vector3(0, 0.008, 0) + P._out(zb) * 0.004, Vector3(0.004, 0, 0), Vector3(0, 0.011, 0), P._out(zb) * 0.0022, sv_c, jsk.call(zb), 0.3)
	# etek biyesi
	var hm := []
	for p in jg["hem"]:
		hm.append((p as Vector3) + Vector3(0, 0.01, 0))
	P._bd(k, hm, 0.0055, 0.0018, bk.lightened(0.06), false, jsk)
	# gövde yanlarında koltuk altından eteğe pembe şerit
	for sg in [1.0, -1.0]:
		Q._run(k, jk, jff, [Vector2(sg * PI * 0.5, C - 0.06), Vector2(sg * PI * 0.5, H), Vector2(sg * PI * 0.5, hem + 0.004)], 0.0065, 0.0022, 0.0018, pk, jsk, 12)
	# dik yaka: dışı siyah, içi pembe; önde açık
	var cg: Dictionary = AJ._stand(k, nk, 0.082, 0.42, bk, pk, 0.036, 0.012)
	P._cord(k, cg["top"], 0.0034, pk.darkened(0.05), false, nsk)
	for e2 in [cg["ea"], cg["eb"]]:
		P._cord(k, e2, 0.0026, sv_c, false, nsk)
	# kollar: bilekte toplanan uzun kol, dış yanda omuzdan manşete pembe şerit
	for sd in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var sv: float = 2.3 if sd == "Left" else 0.9
		var sf: Callable = AJ._sleeve(k, ar, bk, 0.92, sv, 0.022, 0.012)
		AJ._rib(k, ar, 0.905, 0.985, 0.0115, bk.lightened(0.03))
		R._arm_skin(k, ar, 0.93)
		var aa: float = float(ar["sg"]) * PI * 0.5
		var rows := []
		var bos := []
		var n := 40
		for j in n + 1:
			var s: float = lerpf(0.015, 0.905, float(j) / n)
			var lf: float = float(sf.call(s, aa))
			var w := 0.13
			rows.append([Q._ls(ar, s, aa - w, lf - 0.0012)[0], Q._ls(ar, s, aa - w * 0.8, lf + 0.0022)[0], Q._ls(ar, s, aa + w * 0.8, lf + 0.0022)[0], Q._ls(ar, s, aa + w, lf - 0.0012)[0]])
			bos.append(P._lskin(ar, s))
		Q._mesh(k, rows, false, func(_i, _j, _p): return pk, func(_i, j, _p): return bos[j], Q._ls(ar, 0.4, aa, 0.0)[1])
