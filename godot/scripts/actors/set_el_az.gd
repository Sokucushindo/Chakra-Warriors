extends RefCounted
## Elle modellenmiş setler, parti az: köylerin kendi ANBU takımları (2026-12-05 kullanıcı: "her ülkenin ANBU kıyafeti farklı olacak").
## set_anbu_suna: Suna ANBU (ref refs/kiyafet/suna_anbu/Suna_Assassin_Captain.png + kullanıcının sunaanbu.png, Kazekage kurtarma bölümü).
## Kumaş / uzuv yardımcıları parti e'den (P), eldiven / pantolon / kabuk parti k'den (K), kalın levha parti j'den (J).
const SE = preload("res://scripts/actors/set_el.gd")
const P = preload("res://scripts/actors/set_el_e.gd")
const K = preload("res://scripts/actors/set_el_k.gd")
const J = preload("res://scripts/actors/set_el_j.gd")
const O = preload("res://scripts/actors/set_el_o.gd")
const M = preload("res://scripts/actors/set_el_m.gd")

const DONE := ["set_anbu_suna", "set_anbu_suna_2", "set_anbu_suna_3", "set_anbu_kiri", "set_anbu_kiri_2", "set_anbu_kiri_3", "set_anbu_kumo", "set_anbu_kumo_2", "set_anbu_kumo_3", "set_anbu_iwa", "set_anbu_iwa_2", "set_anbu_iwa_3", "set_anbu_kusa", "set_anbu_kusa_2", "set_anbu_kusa_3", "set_anbu_ame", "set_anbu_ame_2", "set_anbu_ame_3", "set_anbu_oto", "set_anbu_oto_2", "set_anbu_oto_3", "set_anbu_taki", "set_anbu_taki_2", "set_anbu_taki_3", "set_anbu_yu", "set_anbu_yu_2", "set_anbu_yu_3", "set_anbu_shimo", "set_anbu_shimo_2", "set_anbu_shimo_3", "set_anbu_tani", "set_anbu_tani_2", "set_anbu_tani_3"]


static func recipe(k, sid: String) -> void:
	P._cur_long = false
	P._cur_leg = 0.58
	var v := 1   # çeşit: set_anbu_<köy>_2 / _3 aynı köyün başka takımları (2026-12-05 kullanıcı: "kıyafetleri de en az 3")
	if sid.ends_with("_2") or sid.ends_with("_3"):
		v = int(sid.right(1))
		sid = sid.left(-2)
	match sid:
		"set_anbu_suna": _suna(k, v)
		"set_anbu_kiri": _kiri(k, v)
		"set_anbu_kumo": _kumo(k, v)
		"set_anbu_iwa": _iwa(k, v)
		"set_anbu_kusa": _kusa(k, v)
		"set_anbu_ame": _ame(k, v)
		"set_anbu_oto": _oto(k, v)
		"set_anbu_taki": _taki(k, v)
		"set_anbu_yu": _yu_(k, v)
		"set_anbu_shimo": _shimo(k, v)
		"set_anbu_tani": _tani(k, v)


# ------------------------------------------------------------------ Suna ANBU: kolsuz dik boğaz koyu üst, çıplak kol, zeytin-kahve kalın yelek (kalçaya iner, önde iki cep kapağı,
# göğüste gri tokalar), omuz başından dışa ve aşağı eğilen iri köşeli omuz levhaları (kolun üstünden taşar, kalın kenarlı), dirsek altından siyah eldiven,
# bol siyah pantolon, dizden bileğe açık bej sargı
static func _suna(k, v := 1) -> void:
	var dk := Color(0.09, 0.09, 0.1)
	var ve := Color(0.4, 0.36, 0.24)
	var st := Color(0.24, 0.21, 0.15)
	var gr := Color(0.66, 0.67, 0.68)
	var wr := Color(0.86, 0.84, 0.78)
	var sk := O._skin_c(k)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var UA: float = k.UA
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i: int, _j: int, _p: Vector3) -> Color: return dk)
	K._seat(k, b, dk)
	O._turtle(k, nk, dk, 0.06)
	for sd: String in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var le: Dictionary = P._limb(k, sd, true)
		var en: float = ar["kn"]
		var kn: float = le["kn"]
		var g0: float = en + 0.1
		P._bare(k, ar, sk, 0.0, g0 + 0.02)
		P._armhole(k, ar, 0.075, 0.008, 0.007, dk)
		# dirsek altından bileğe siyah kol kılıfı (eldivene bağlanır), ağızda kıvrık kenar
		P._lt(k, ar, func(_s: float, _a: float) -> float: return 0.0045, func(_s: float, _a: float, ins: bool) -> Color: return dk.darkened(0.4) if ins else dk.lightened(0.03), g0, 0.97, 20, 18)
		k.wrap_turn(P._lp(ar, g0 + 0.008), P._ld(ar, g0), P._lr(ar, g0) + 0.009, 0.009, 0.0, dk.lightened(0.08), P._lskin(ar, g0 + 0.01))
		K._glove(k, sd, ar, dk, gr.darkened(0.2))
		# bol siyah pantolon; dizden bileğe bej sargı
		var pa: Callable = K._pant(k, le, dk.lightened(0.03), 0.013, 0.022, 0.8, 1.3 if sd == "Left" else 3.9)
		P._lt(k, le, func(_s: float, _a: float) -> float: return 0.006, func(_s: float, _a: float, ins: bool) -> Color: return dk.darkened(0.4) if ins else dk, kn + 0.04, 0.985, 18, 18)
		for i in 19:
			var s3: float = lerpf(kn + 0.1, 0.975, float(i) / 18.0)
			var ad: float = maxf(0.012, float(pa.call(s3, 0.0)) + 0.006) if s3 < 0.8 else 0.012
			k.wrap_turn(P._lp(le, s3), P._ld(le, s3), P._lr(le, s3) + ad, 0.0145, 0.006, wr.darkened(0.03 + 0.06 * float(i % 2)), P._lskin(le, s3))
	# yelek: boyundan kalçaya, kol ağzı derin, önde dik yaka
	var pk := [P._kp(nk, N + 0.005, 0.034), [N - 0.055, ch.x * 0.98, ch.y * 1.0, ch.z * 1.06], P._kp(ch, C - 0.03, 0.036), P._kp(wa, H + 0.12, 0.036), P._kp(hp, H - 0.06, 0.044)]
	var tsk := func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, H + 0.005))
	var top_f := func(a: float) -> float:
		var aw: float = absf(a)
		return N - 0.02 - (N - C + 0.06) * exp(-pow((aw - 1.57) / 0.44, 2.0)) - 0.03 * exp(-pow(aw / 0.32, 2.0))
	var pf := func(a: float, y: float, _v: float) -> float:
		var aw: float = absf(a)
		var g: float = -0.03 * exp(-pow((aw - 1.57) / 0.05, 2.0)) - 0.012 * exp(-pow(a / 0.03, 2.0))
		g += 0.004 * sin(a * 7.0 + y * 25.0) * smoothstep(C, H, y)
		g -= 0.014 * exp(-pow((y - (H + 0.02)) / 0.006, 2.0))
		return g
	var gp: Dictionary = P._cl(k, {"keys": pk, "ny": 28, "na": 84, "top": top_f, "hem": func(a: float) -> float: return H - 0.055 + 0.01 * cos(a * 2.0), "fold": pf,
		"col": func(a: float, y: float, _v: float) -> Color: return P._fs(ve, float(pf.call(a, y, 0.0)), 8.0).darkened(0.05 if y < H + 0.02 else 0.0), "inner": ve.darkened(0.45), "skin": tsk, "th": 0.009, "gain": 3.0})
	O._rims(k, gp, 0.0065, ve.darkened(0.22), func(p: Vector3) -> Array: return tsk.call(p))
	# önde iki cep kapağı + çıtçıt, göğüste omuz levhasının altında gri toka
	for sg: float in [1.0, -1.0]:
		P._patch(k, pk, sg * wa.x * 0.22, sg * wa.x * 0.78, H + 0.1, H + 0.035, true, 0.013, ve.lightened(0.03), 0.2, 8, 6, tsk)
		var ep: Array = P._fp(pk, sg * wa.x * 0.5, H + 0.085, true, 0.017)
		P._stud(k, ep[0], ep[1], 0.006, st, k.torso_skin(H + 0.085))
		var eb: Array = P._fp(pk, sg * ch.x * 0.62, N - 0.09, true, 0.012)
		P._boxr(k, eb[0], Vector3(0.014, 0, 0), Vector3(0, 0.022, 0), (eb[1] as Vector3) * 0.005, gr, k.torso_skin(N - 0.09))
		for yb: float in [C - 0.08, H + 0.06]:   # yanda kayış: ön ve arka yeleği bağlar
			P._line(k, pk, [Vector2(sg * 1.3, yb), Vector2(sg * 1.57, yb), Vector2(sg * 1.84, yb)], 0.01, 0.013, 0.004, st, 4)
	# önde ortadan inen kapanma şeridi
	P._line(k, pk, [Vector2(0.0, N - 0.06), Vector2(0.0, C), Vector2(0.0, H - 0.04)], 0.008, 0.012, 0.003, ve.darkened(0.18), 10)
	# omuz levhaları: yakanın yanından başlar, omuzdan dışa / aşağı eğilir, kolun üstünden taşar; köşeli, kalın
	var cc := Vector3(0.0, C, 0.0)
	var zc: float = (ch.y + ch.z) * 0.5
	for sd: String in ["Left", "Right"]:
		var sg := 1.0 if sd == "Left" else -1.0
		var S: Vector3 = k.m._bp(sd + "UpperArm")
		var x0: float = nk.x + 0.03
		var x1: float = UA + 0.14
		var surf := func(u: float, v: float) -> Vector3:
			var q := v * 2.0 - 1.0
			var hw: float = lerpf(0.11, 0.15, u)
			var y: float = lerpf(N + 0.01, S.y - 0.035, pow(u, 1.25)) - 0.012 * q * q
			return Vector3(sg * lerpf(x0, x1, u), y, zc + 0.006 + q * hw)
		var ssk: Callable = J._ssk(k, sd, ch.x * 0.75, UA + 0.12, 0.2)
		J._slab(k, surf, 18, 12, 0.024, 0.008, ve.lightened(0.04), cc + Vector3(0, -0.2, 0), ssk, func(u: float, v: float) -> Color:
			var e: bool = u > 0.94 or absf(v - 0.5) > 0.44
			return ve.lightened(0.07).darkened(0.25 if e else 0.0))
		# levhanın alt dış kenarı boyunca kalın kıvrık kenar
		var ed := []
		for i in 13:
			var vq := float(i) / 12.0
			ed.append((surf.call(1.0, vq) as Vector3) + Vector3(0, -0.004, 0))
		J._pipe(k, ed, 0.0085, ve.darkened(0.16), ssk)
		# levhayı yeleğe bağlayan ön / arka kayış
		for fz: float in [0.82, 0.18]:
			var pa: Vector3 = surf.call(0.35, fz)
			var pb: Vector3 = P._fp(pk, sg * ch.x * 0.78, C + 0.0, fz > 0.5, 0.004)[0]
			var sp := []
			for i in 7:
				sp.append(pa.lerp(pb, float(i) / 6.0) + Vector3(0, 0, 0.006 * signf(pa.z - zc)))
			J._pipe(k, sp, 0.0045, st, ssk)
	if v > 1:
		_var_suna(k, v)


# ------------------------------------------------------------------ Kiri ANBU (ref refs/kiyafet/anbu/Kirigakure_Anbu.png, Shippuden 90): koyu kömür rengi uzun cübbe, başlık
# indirilmiş halde boynu ve omuzları saran kalın kukulete; gri göğüs zırhı (geniş ön levha + altında iki karın lamı), omuz başında düz köşeli gri
# omuz levhaları, tam koyu kollar, önkolda koyu sargılı kolluk + eldiven, bol koyu pantolon, incikte sargı. Cübbe arkada ve yanlarda dize iner.
static func _kiri(k, v := 1) -> void:
	var dk := Color(0.15, 0.15, 0.16)
	var rb := Color(0.21, 0.21, 0.23)
	var ar_c := Color(0.5, 0.5, 0.52)
	var wr := Color(0.26, 0.26, 0.28)
	var st := Color(0.1, 0.1, 0.11)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var UA: float = k.UA
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i: int, _j: int, _p: Vector3) -> Color: return dk)
	K._seat(k, b, dk)
	O._turtle(k, nk, dk, 0.07)
	for sd: String in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var le: Dictionary = P._limb(k, sd, true)
		var en: float = ar["kn"]
		var sl := func(s: float, a: float) -> float:
			return 0.009 + 0.005 * P._lf(s, a, 2.0) * sin(s * PI) + 0.006 * exp(-pow((s - 0.12) / 0.1, 2.0))
		P._lt(k, ar, sl, func(s: float, a: float, ins: bool) -> Color: return rb.darkened(0.4) if ins else P._fs(rb, float(sl.call(s, a)) - 0.01, 20.0), 0.0, en + 0.08, 26, 18)
		# önkol kolluğu: dirsekten bileğe sıkı sarılı koyu sargı (ref: eldivene kadar kalın sargı)
		for i in 14:
			var s2: float = lerpf(en + 0.06, 0.93, float(i) / 13.0)
			k.wrap_turn(P._lp(ar, s2), P._ld(ar, s2), P._lr(ar, s2) + 0.011, 0.0135, 0.008, wr.darkened(0.06 * float(i % 2)), P._lskin(ar, s2))
		K._glove(k, sd, ar, st, ar_c.darkened(0.3))
		var pa: Callable = K._pant(k, le, dk.lightened(0.02), 0.014, 0.024, 0.84, 1.3 if sd == "Left" else 3.9)
		P._lt(k, le, func(_s: float, _a: float) -> float: return 0.006, func(_s: float, _a: float, ins: bool) -> Color: return dk.darkened(0.4) if ins else dk, 0.78, 0.985, 10, 18)
		for i in 8:
			var s3: float = lerpf(0.8, 0.975, float(i) / 7.0)
			var ad: float = maxf(0.012, float(pa.call(s3, 0.0)) + 0.006) if s3 < 0.84 else 0.012
			k.wrap_turn(P._lp(le, s3), P._ld(le, s3), P._lr(le, s3) + ad, 0.0135, 0.008, wr.darkened(0.06 * float(i % 2)), P._lskin(le, s3))
	# uzun cübbe: omuzdan arkaya ve yanlara, dize iner; önü açık (zırhın iki yanından görünür)
	var hb: float = H - 0.36
	var wd: float = ch.x + 0.07
	var ck := [P._kp(nk, N + 0.02, 0.05), [N - 0.045, ch.x * 1.14, ch.y * 1.06, ch.z * 1.28], P._kp(ch, C - 0.03, 0.095), P._kp(wa, H + 0.12, 0.1), P._kp(hp, H - 0.02, 0.12), P._kp(hp, hb, 0.16)]
	var csk := func(p: Vector3) -> Array: return O._upper_skin(k, p, wd) if p.y >= H else M._rear_skin(k, p, hb, wd)
	var a_e: float = 0.62
	var cf := func(a: float, y: float, _v: float) -> float:
		var t2: float = clampf((N - 0.06 - y) / (N - 0.06 - hb), 0.0, 1.0)
		return t2 * (0.05 * sin(a * 6.0 + 0.3) + 0.02 * sin(a * 11.0 + 1.2))
	if v != 2:   # 2. çeşit (Oinin keşif): cübbe ve kukulete yok
		var gc: Dictionary = P._cl(k, {"keys": ck, "ny": 40, "na": 72, "rng": func(_v: float) -> Vector2: return Vector2(a_e, TAU - a_e), "top": func(_a: float) -> float: return N + 0.012,
			"hem": func(a: float) -> float: return hb + 0.03 * sin(a * 3.0), "fold": cf, "col": func(_a: float, y: float, _v: float) -> Color: return rb.darkened(0.06 if y < H - 0.2 else 0.0), "inner": rb.darkened(0.35), "skin": csk, "th": 0.006, "gain": 5.5})
		P._cord(k, gc["hem"], 0.005, rb.darkened(0.2), false, func(p: Vector3) -> Array: return csk.call(p), 0.0, 6)
		# kukulete: indirilmiş başlık, boynu saran kalın kumaş halkası, arkada sırta yatan torba
		var nsk := func(p: Vector3) -> Array: return k.torso_skin(minf(p.y, N))
		var kc := [[N + 0.1, nk.x + 0.075, nk.y + 0.07, nk.z - 0.095], [N + 0.03, nk.x + 0.085, nk.y + 0.075, nk.z - 0.1], [N - 0.04, nk.x + 0.11, nk.y + 0.09, nk.z - 0.12], [N - 0.1, nk.x + 0.12, nk.y + 0.1, nk.z - 0.16]]
		P._cl(k, {"keys": kc, "ny": 12, "na": 56, "rng": func(_v: float) -> Vector2: return Vector2(0.42, TAU - 0.42),
			"top": func(a: float) -> float: return lerpf(N + 0.035, N + 0.1, smoothstep(0.5, 2.2, absf(a))),
			"hem": func(a: float) -> float: return lerpf(N - 0.04, N - 0.1, smoothstep(1.2, 2.8, absf(wrapf(a, -PI, PI)))),
			"fold": func(a: float, y: float, _v: float) -> float: return 0.06 * sin(a * 5.0 + y * 20.0) + 0.04 * exp(-pow((absf(wrapf(a, -PI, PI)) - PI) / 0.6, 2.0)),
			"col": func(_a: float, _y: float, _v: float) -> Color: return rb.lightened(0.03), "inner": rb.darkened(0.4), "skin": nsk, "th": 0.007, "gain": 6.0})
	# göğüs zırhı: geniş ön levha (boyundan karın üstüne), arkada eş levha
	var tsk := func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, H + 0.005))
	var pk := [P._kp(nk, N - 0.01, 0.036), [N - 0.055, ch.x * 0.98, ch.y * 1.0, ch.z * 1.07], P._kp(ch, C - 0.03, 0.038), P._kp(wa, H + 0.12, 0.036), P._kp(hp, H - 0.04, 0.042)]
	var top_f := func(a: float) -> float:
		var aw: float = absf(a)
		return N - 0.05 - (N - C + 0.03) * exp(-pow((aw - 1.57) / 0.42, 2.0)) - 0.03 * exp(-pow(aw / 0.3, 2.0))
	var y_l: float = C - 0.13
	var gp: Dictionary = P._cl(k, {"keys": pk, "ny": 16, "na": 84, "top": top_f, "hem": func(_a: float) -> float: return y_l,
		"fold": func(a: float, y: float, _v: float) -> float: return -0.03 * exp(-pow((absf(a) - 1.57) / 0.05, 2.0)) + 0.012 * exp(-pow((absf(a) - 0.5) / 0.3, 2.0)) * exp(-pow((y - (C - 0.04)) / 0.06, 2.0)),
		"col": func(a: float, y: float, _v: float) -> Color: return ar_c.darkened(0.04 * sin(a * 3.0 + y * 9.0)), "inner": ar_c.darkened(0.45), "skin": tsk, "th": 0.008, "gain": 3.0})
	O._rims(k, gp, 0.006, ar_c.darkened(0.22), func(p: Vector3) -> Array: return tsk.call(p))
	# iki karın lamı (ref: ön levhanın altında iki yatay şerit, aşağı doğru hafif genişler)
	var nl: int = 2
	var lh: float = (y_l - (H - 0.02)) / float(nl)
	for i in nl:
		var y0: float = y_l + 0.012 - lh * float(i)
		var y1: float = y_l - lh * float(i + 1)
		var add: float = 0.004 + 0.005 * float(i)
		var lk := []
		for e: Array in pk:
			lk.append([e[0], float(e[1]) + add, float(e[2]) + add, float(e[3]) - add])
		var gl: Dictionary = P._cl(k, {"keys": lk, "ny": 5, "na": 76, "top": func(_a: float) -> float: return y0, "hem": func(_a: float) -> float: return y1,
			"fold": func(a: float, y: float, _v: float) -> float: return -0.026 * exp(-pow((absf(a) - 1.57) / 0.05, 2.0)) + 0.01 * (1.0 - smoothstep(y1, y0, y)),
			"col": func(_a: float, _y: float, v: float) -> Color: return ar_c.darkened(0.05 + 0.04 * float(i) + (0.12 if v > 0.8 else 0.0)), "inner": ar_c.darkened(0.45), "skin": tsk, "th": 0.007, "gain": 3.0})
		P._cord(k, gl["hem"], 0.005, ar_c.darkened(0.3), true, func(p: Vector3) -> Array: return tsk.call(p), 0.0, 6)
	# yanda kayışlar: ön ve arka levhayı bağlar
	for sg: float in [1.0, -1.0]:
		for yb: float in [C - 0.06, y_l + 0.02]:
			P._line(k, pk, [Vector2(sg * 1.3, yb), Vector2(sg * 1.57, yb), Vector2(sg * 1.84, yb)], 0.01, 0.014, 0.004, st, 4)
	# omuz levhaları: omuz başında düz, köşeli, hafif dışa eğik (ref: geniş dikdörtgen, kenarı kalın)
	var cc := Vector3(0.0, C, 0.0)
	var zc: float = (ch.y + ch.z) * 0.5
	for sd: String in ["Left", "Right"]:
		var sg := 1.0 if sd == "Left" else -1.0
		var S: Vector3 = k.m._bp(sd + "UpperArm")
		var x0: float = nk.x + 0.05
		var x1: float = UA + 0.1
		var surf := func(u: float, v: float) -> Vector3:
			var q := v * 2.0 - 1.0
			var hw: float = lerpf(0.12, 0.13, u)
			var y: float = lerpf(N + 0.02, S.y - 0.005, pow(u, 1.4)) - 0.008 * q * q
			return Vector3(sg * lerpf(x0, x1, u), y, zc + 0.004 + q * hw)
		var ssk: Callable = J._ssk(k, sd, ch.x * 0.75, UA + 0.1, 0.2)
		J._slab(k, surf, 16, 12, 0.03, 0.01, ar_c.lightened(0.04), cc + Vector3(0, -0.2, 0), ssk, func(u: float, v: float) -> Color:
			var e: bool = u > 0.93 or absf(v - 0.5) > 0.44
			return ar_c.lightened(0.05).darkened(0.25 if e else 0.0))
		var ed := []
		for i in 13:
			ed.append((surf.call(1.0, float(i) / 12.0) as Vector3) + Vector3(0, -0.005, 0))
		J._pipe(k, ed, 0.009, ar_c.darkened(0.2), ssk)
	if v > 1:
		_var_kiri(k, v)


## Ortak: koyu tam kollu üst + eldiven + pantolon (kol / bacak kabuğu türe göre ayrıca)
static func _dark_body(k, dk: Color, gl: Color, sleeve_to := 0.97) -> Array:
	var out := []
	for sd: String in ["Left", "Right"]:
		var ar: Dictionary = P._limb(k, sd, false)
		var le: Dictionary = P._limb(k, sd, true)
		var sl := func(s: float, a: float) -> float:
			return 0.006 + 0.003 * P._lf(s, a, 3.0) * sin(s * PI)
		P._lt(k, ar, sl, func(s: float, a: float, ins: bool) -> Color: return dk.darkened(0.4) if ins else P._fs(dk, float(sl.call(s, a)) - 0.006, 20.0), 0.0, sleeve_to, 26, 18)
		K._glove(k, sd, ar, gl, gl.lightened(0.2))
		var pa: Callable = K._pant(k, le, dk.lightened(0.02), 0.011, 0.016, 0.84, 1.3 if sd == "Left" else 3.9)
		P._lt(k, le, func(_s: float, _a: float) -> float: return 0.006, func(_s: float, _a: float, ins: bool) -> Color: return dk.darkened(0.4) if ins else dk, 0.78, 0.985, 10, 18)
		out.append([sd, ar, le, pa])
	return out


# ------------------------------------------------------------------ Kumo ANBU (Raiun Butai) — animede gösterilmedi: Kumo jōnin kıyafetinden türetildi (refs/kiyafet/k_kumo: beyaz
# tek omuzluklu yelek, koyu dar giysi). Koyu lacivert-siyah dar takım; beyaz göğüs zırhı ortada dikey sırt + iki sarı şimşek şeridi; YALNIZ SOL omuzda iri
# yuvarlak beyaz omuzluk (sağ kol serbest: Kumo yeleğinin tek omuzluğu), göğüsten sağ koltuğa çapraz kayış; önkolda dış yüzde beyaz kolluk, incikte beyaz
# tozluk; belde kısa koyu önlük + sarı kuşak düğümü.
static func _kumo(k, v := 1) -> void:
	var dk := Color(0.1, 0.11, 0.15)
	var wh := Color(0.9, 0.9, 0.87)
	var yl := Color(0.92, 0.74, 0.16)
	var st := Color(0.2, 0.2, 0.24)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var UA: float = k.UA
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i: int, _j: int, _p: Vector3) -> Color: return dk)
	K._seat(k, b, dk)
	O._turtle(k, nk, dk, 0.08)
	for e: Array in _dark_body(k, dk, st):
		var sd: String = e[0]
		var ar: Dictionary = e[1]
		var le: Dictionary = e[2]
		var sg := 1.0 if sd == "Left" else -1.0
		var en: float = ar["kn"]
		var kn: float = le["kn"]
		# önkol dış yüzü: beyaz kolluk, ağzında sarı şerit
		K._shell(k, ar, en + 0.06, 0.9, sg * PI * 0.5 - 0.95, sg * PI * 0.5 + 0.95, func(s, _a): return 0.011 + 0.004 * smoothstep(0.8, 0.9, float(s)), 0.007,
			func(_u, v, ed): return wh.darkened(0.25) if ed else (yl if v > 0.86 else wh), 10, 12)
		# incik: beyaz tozluk (dizin altından bileğe)
		K._shell(k, le, kn + 0.05, 0.93, -1.25, 1.25, func(s, a): return 0.016 + 0.006 * cos(float(a)) - 0.004 * smoothstep(0.85, 0.93, float(s)), 0.008,
			func(_u, v, ed): return wh.darkened(0.25) if ed else (yl if v < 0.08 else wh), 12, 14)
	# göğüs zırhı: beyaz, ortada dikey sırt, iki sarı şimşek şeridi (sol göğüsten sağ karına kırık çizgi)
	var tsk := func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, H + 0.005))
	var pk := [P._kp(nk, N - 0.01, 0.03), [N - 0.055, ch.x * 0.97, ch.y * 0.99, ch.z * 1.05], P._kp(ch, C - 0.03, 0.03), P._kp(wa, H + 0.12, 0.03), P._kp(hp, H - 0.02, 0.034)]
	var top_f := func(a: float) -> float:
		var aw: float = absf(a)
		return N - 0.045 - (N - C + 0.04) * exp(-pow((aw - 1.57) / 0.4, 2.0)) - 0.025 * exp(-pow(aw / 0.28, 2.0))
	var pf := func(a: float, y: float, _v: float) -> float:
		return -0.028 * exp(-pow((absf(a) - 1.57) / 0.05, 2.0)) + 0.012 * exp(-pow(a / 0.06, 2.0)) * smoothstep(H, C, y)
	var gp: Dictionary = P._cl(k, {"keys": pk, "ny": 20, "na": 84, "top": top_f, "hem": func(a: float) -> float: return H + 0.02 - 0.015 * cos(a), "fold": pf,
		"col": func(a: float, y: float, _v: float) -> Color: return P._fs(wh, float(pf.call(a, y, 0.0)), 4.0), "inner": wh.darkened(0.45), "skin": tsk, "th": 0.008, "gain": 3.0})
	O._rims(k, gp, 0.006, wh.darkened(0.25), func(p: Vector3) -> Array: return tsk.call(p))
	# tek kalın kırık şimşek: sol göğüsten sağ karına (üç kırılma)
	for sh: float in [0.0, 0.05]:
		P._line(k, pk, [Vector2(0.55, C + 0.03 - sh), Vector2(0.15, C - 0.04 - sh), Vector2(0.32, C - 0.07 - sh), Vector2(-0.35, H + 0.12 - sh)], 0.013, 0.0105, 0.003, yl, 5)
	# belde kısa koyu önlük (ön + arka panel) ve sarı kuşak
	P._sash(k, pk, H + 0.005, 0.035, 0.012, yl.darkened(0.08))
	for fr: bool in [true, false]:
		P._patch(k, pk, -wa.x * 0.42, wa.x * 0.42, H - 0.01, H - 0.17, fr, 0.016, dk.lightened(0.05), 0.15, 8, 6, func(p: Vector3) -> Array: return k.torso_skin(p.y))
	# sol omuz: iri yuvarlak beyaz omuzluk (kolun üstüne kubbe gibi oturur), kalın kenar; göğüsten sağ koltuğa çapraz kayış
	var cc := Vector3(0.0, C, 0.0)
	var zc: float = (ch.y + ch.z) * 0.5
	var S: Vector3 = k.m._bp("LeftUpperArm")
	var surf := func(u: float, v: float) -> Vector3:
		var q := v * 2.0 - 1.0
		var hw: float = lerpf(0.11, 0.135, u) * sqrt(maxf(0.0, 1.0 - 0.25 * q * q))
		var y: float = lerpf(N + 0.025, S.y - 0.06, pow(u, 1.1)) + 0.03 * (1.0 - q * q) * sin(u * PI)
		return Vector3(lerpf(nk.x + 0.02, UA + 0.15, u), y, zc + 0.004 + q * hw)
	var ssk: Callable = J._ssk(k, "Left", ch.x * 0.7, UA + 0.14, 0.2)
	J._slab(k, surf, 18, 14, 0.03, 0.02, wh, cc + Vector3(0, -0.2, 0), ssk, func(u: float, v: float) -> Color:
		var ed: bool = u > 0.92 or absf(v - 0.5) > 0.45
		return (yl if u > 0.86 and not absf(v - 0.5) > 0.45 else wh).darkened(0.2 if ed else 0.0))
	var ed2 := []
	for i in 15:
		ed2.append((surf.call(1.0, float(i) / 14.0) as Vector3) + Vector3(0, -0.005, 0))
	J._pipe(k, ed2, 0.009, wh.darkened(0.2), ssk)
	P._line(k, pk, [Vector2(0.4, N - 0.07), Vector2(-0.3, C - 0.02), Vector2(-1.2, C - 0.08), Vector2(-1.57, C - 0.1)], 0.012, 0.014, 0.004, st, 6)
	P._line(k, pk, [Vector2(PI - 0.4, N - 0.07), Vector2(PI + 0.3, C - 0.02), Vector2(PI + 1.2, C - 0.08), Vector2(PI + 1.57, C - 0.1)], 0.012, 0.014, 0.004, st, 6)
	if v > 1:
		_var_kumo(k, v)


# ------------------------------------------------------------------ Iwa ANBU (Ganpeki Butai) — animede gösterilmedi: Iwa jōnin / chūnin kıyafetinden türetildi (refs/kiyafet/k_iwa: kızıl-kahve
# yelek, tek kol, belde etek parçaları). Koyu kahve tam kollu takım; kaya katmanı gibi dört kalın yatay lamlı kızıl-kahve göğüs zırhı (her lam alttakinin
# üstüne biner, kenarları yontuk), iki omuzda kaba kalın taş-kahve omuz blokları, belde ip kuşak (shimenawa düğümü önde), önde iki ağır kalça levhası,
# sağ kolda üst kola kadar sarılı bej sargı (Iwa'nın tek kol geleneği), incikte kalın sargı.
static func _iwa(k, v := 1) -> void:
	var dk := Color(0.2, 0.15, 0.12)
	var rd := Color(0.36, 0.17, 0.13)
	var rk := Color(0.46, 0.42, 0.37)
	var rope := Color(0.78, 0.7, 0.52)
	var wr := Color(0.72, 0.66, 0.54)
	var st := Color(0.16, 0.12, 0.1)
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var UA: float = k.UA
	var b: Dictionary = P._base(k)
	var ch: Vector3 = b["ch"]
	var wa: Vector3 = b["wa"]
	var hp: Vector3 = b["hp"]
	var nk: Vector3 = b["nk"]
	P._inner(k, b, func(_i: int, _j: int, _p: Vector3) -> Color: return dk)
	K._seat(k, b, dk)
	O._turtle(k, nk, dk, 0.06)
	for e: Array in _dark_body(k, dk, st):
		var sd: String = e[0]
		var ar: Dictionary = e[1]
		var le: Dictionary = e[2]
		var pa: Callable = e[3]
		var en: float = ar["kn"]
		var kn: float = le["kn"]
		var s_a: float = 0.12 if sd == "Right" else en + 0.1
		for i in int((0.92 - s_a) / 0.035):
			var s2: float = s_a + i * 0.035
			k.wrap_turn(P._lp(ar, s2), P._ld(ar, s2), P._lr(ar, s2) + 0.01, 0.014, 0.01, wr.darkened(0.06 * float(i % 3)), P._lskin(ar, s2))
		for i in 9:
			var s3: float = lerpf(kn + 0.08, 0.97, float(i) / 8.0)
			var ad: float = maxf(0.012, float(pa.call(s3, 0.0)) + 0.006) if s3 < 0.84 else 0.012
			k.wrap_turn(P._lp(le, s3), P._ld(le, s3), P._lr(le, s3) + ad, 0.014, 0.01, wr.darkened(0.06 * float(i % 3)), P._lskin(le, s3))
	# göğüs zırhı: dört kalın lam (yukarıdan aşağı), her biri alttakinin üstüne biner, kenarı yontuk (kaya katmanı)
	var tsk := func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, H + 0.005))
	var pk := [P._kp(nk, N - 0.01, 0.036), [N - 0.055, ch.x * 0.98, ch.y * 1.0, ch.z * 1.07], P._kp(ch, C - 0.03, 0.04), P._kp(wa, H + 0.12, 0.04), P._kp(hp, H - 0.02, 0.046)]
	var top_f := func(a: float) -> float:
		var aw: float = absf(a)
		return N - 0.045 - (N - C + 0.035) * exp(-pow((aw - 1.57) / 0.42, 2.0)) - 0.028 * exp(-pow(aw / 0.3, 2.0))
	var y_top: float = N - 0.04
	var y_bot: float = H - 0.01
	var nl: int = 4
	var lh: float = (y_top - y_bot) / float(nl)
	for i in nl:
		var y0: float = y_top - lh * float(i) + (0.0 if i == 0 else 0.012)
		var y1: float = y_top - lh * float(i + 1) - 0.004
		var add: float = 0.002 + 0.004 * float(i)
		var lk := []
		for q: Array in pk:
			lk.append([q[0], float(q[1]) + add, float(q[2]) + add, float(q[3]) - add])
		var ii := i
		var gl: Dictionary = P._cl(k, {"keys": lk, "ny": 6 if i > 0 else 12, "na": 80, "top": (top_f if i == 0 else func(_a: float) -> float: return y0),
			"hem": func(a: float) -> float: return y1 + 0.006 * sin(a * 9.0 + float(ii) * 2.0) + 0.004 * sin(a * 23.0),
			"fold": func(a: float, y: float, _v: float) -> float: return -0.03 * exp(-pow((absf(a) - 1.57) / 0.05, 2.0)) + 0.014 * (1.0 - smoothstep(y1, y0, y)) + 0.004 * sin(a * 13.0 + float(ii)),
			"col": func(a: float, _y: float, v: float) -> Color: return rd.darkened(0.03 * float(ii) + 0.05 * sin(a * 7.0 + float(ii)) + (0.18 if v > 0.82 else 0.0)), "inner": rd.darkened(0.45), "skin": tsk, "th": 0.011, "gain": 3.0})
		P._cord(k, gl["hem"], 0.006, rd.darkened(0.3), true, func(p: Vector3) -> Array: return tsk.call(p), 0.0, 6)
	# omuz blokları: kaba, kalın taş-kahve (kenarı yontuk, üst yüz pürüzlü)
	var cc := Vector3(0.0, C, 0.0)
	var zc: float = (ch.y + ch.z) * 0.5
	for sd: String in ["Left", "Right"]:
		var sg := 1.0 if sd == "Left" else -1.0
		var S: Vector3 = k.m._bp(sd + "UpperArm")
		var surf := func(u: float, v: float) -> Vector3:
			var q := v * 2.0 - 1.0
			var hw: float = lerpf(0.115, 0.13, u)
			var y: float = lerpf(N + 0.03, S.y - 0.015, pow(u, 1.3)) + 0.004 * sin(u * 7.0 + q * 3.0) - 0.006 * q * q
			return Vector3(sg * lerpf(nk.x + 0.04, UA + 0.11, u), y, zc + 0.004 + q * hw)
		var ssk: Callable = J._ssk(k, sd, ch.x * 0.75, UA + 0.11, 0.2)
		J._slab(k, surf, 16, 12, 0.042, 0.012, rk, cc + Vector3(0, -0.2, 0), ssk, func(u: float, v: float) -> Color:
			var ed: bool = u > 0.92 or absf(v - 0.5) > 0.44
			return rk.darkened((0.25 if ed else 0.0) + 0.05 * sin(u * 13.0 + v * 9.0)))
	# ip kuşak (iki tur, önde düğüm + sarkan iki uç)
	for r in 2:
		var ring: Array = P._ring_pts(pk, H + 0.03 + r * 0.022, 0.022, 72)
		P._cord(k, ring, 0.011, rope.darkened(0.05 * r), true, func(p: Vector3) -> Array: return k.torso_skin(p.y), 2.4, 8)
	var kp0: Vector3 = P._fp(pk, 0.0, H + 0.04, true, 0.03)[0]
	for sg: float in [1.0, -1.0]:
		var tl := []
		for i in 7:
			tl.append(kp0 + Vector3(sg * 0.012 * i, -0.022 * i, 0.012 + 0.003 * i))
		P._cord(k, tl, 0.009, rope, false, func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, H - 0.1)), 2.4, 8)
	# önde iki ağır kalça levhası (kuşağın altından sarkar)
	for sg: float in [1.0, -1.0]:
		P._patch(k, pk, sg * wa.x * 0.12, sg * wa.x * 0.82, H, H - 0.17, true, 0.02, rd.darkened(0.08), 0.25, 8, 6, func(p: Vector3) -> Array: return k.torso_skin(p.y))
	if v > 1:
		_var_iwa(k, v)


# ================================================================== küçük köy ANBU takımları (animede hiçbiri gösterilmedi: her biri köyün kendi
# kıyafet kaynağından (refs/kiyafet/<köy>) ve kültüründen türetildi; ortak parçalar yalnız yapım aracı, her takımın kendi imza parçası var)

## Pelerin / cübbe: omuzdan hb yüksekliğine, önü a_e açık; dalga = kumaş kıvrımı, strand > 0 ise sık dikey lif (hasır)
static func _cape(k, b: Dictionary, col: Color, hb: float, a_e: float, wave := 0.05, strand := 0.0, colf := Callable()) -> Dictionary:
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var ch: Vector3 = b["ch"]
	var wd: float = ch.x + 0.07
	var ks := [P._kp(b["nk"], N + 0.02, 0.05), [N - 0.045, ch.x * 1.14, ch.y * 1.06, ch.z * 1.28], P._kp(ch, C - 0.03, 0.095)]
	if hb < H + 0.1:
		ks.append(P._kp(b["wa"], H + 0.12, 0.1))
	if hb < H - 0.05:
		ks.append(P._kp(b["hp"], H - 0.02, 0.12))
	if hb < H - 0.15:
		ks.append(P._kp(b["hp"], hb, 0.16))
	var csk := func(p: Vector3) -> Array: return O._upper_skin(k, p, wd) if p.y >= H else M._rear_skin(k, p, minf(hb, H - 0.05), wd)
	var cf := func(a: float, y: float, _v: float) -> float:
		var t2: float = clampf((N - 0.06 - y) / maxf(0.05, N - 0.06 - hb), 0.0, 1.0)
		return t2 * (wave * sin(a * 6.0 + 0.3) + wave * 0.4 * sin(a * 11.0 + 1.2)) + strand * t2 * sin(a * 70.0)
	var cc: Callable = colf if colf.is_valid() else func(a: float, y: float, _v: float) -> Color: return col.darkened(0.06 if y < H - 0.2 else 0.0) if strand == 0.0 else col.darkened(0.12 * (0.5 + 0.5 * sin(a * 70.0)))
	var g: Dictionary = P._cl(k, {"keys": ks, "ny": 30, "na": 96 if strand > 0.0 else 72, "rng": func(_v: float) -> Vector2: return Vector2(a_e, TAU - a_e), "top": func(_a: float) -> float: return N + 0.012,
		"hem": func(a: float) -> float: return hb + (0.03 * sin(a * 3.0) if strand == 0.0 else 0.025 * sin(a * 37.0) + 0.015 * sin(a * 13.0)), "fold": cf, "col": cc, "inner": col.darkened(0.35), "skin": csk, "th": 0.006, "gain": 5.5})
	if strand == 0.0:
		P._cord(k, g["hem"], 0.005, col.darkened(0.2), false, func(p: Vector3) -> Array: return csk.call(p), 0.0, 6)
	return g


## Göğüs levhası: boyundan y_l'ye, köşeleri kumaşa oturur; dönen sözlüğün "keys"i çizgi / yama yerleştirmek için
static func _plate(k, b: Dictionary, col: Color, y_l: float, add := 0.036, colf := Callable()) -> Array:
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var ch: Vector3 = b["ch"]
	var tsk := func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, H + 0.005))
	var pk := [P._kp(b["nk"], N - 0.01, add), [N - 0.055, ch.x * 0.98, ch.y * 1.0, ch.z * 1.07], P._kp(ch, C - 0.03, add + 0.002), P._kp(b["wa"], H + 0.12, add), P._kp(b["hp"], H - 0.04, add + 0.006)]
	var top_f := func(a: float) -> float:
		var aw: float = absf(a)
		return N - 0.05 - (N - C + 0.03) * exp(-pow((aw - 1.57) / 0.42, 2.0)) - 0.03 * exp(-pow(aw / 0.3, 2.0))
	var cc: Callable = colf if colf.is_valid() else func(a: float, y: float, _v: float) -> Color: return col.darkened(0.04 * sin(a * 3.0 + y * 9.0))
	var gp: Dictionary = P._cl(k, {"keys": pk, "ny": 16, "na": 84, "top": top_f, "hem": func(_a: float) -> float: return y_l,
		"fold": func(a: float, _y: float, _v: float) -> float: return -0.03 * exp(-pow((absf(a) - 1.57) / 0.05, 2.0)),
		"col": cc, "inner": col.darkened(0.45), "skin": tsk, "th": 0.008, "gain": 3.0})
	O._rims(k, gp, 0.006, col.darkened(0.25), func(p: Vector3) -> Array: return tsk.call(p))
	return pk


## Omuz levhası (u: boyundan kola, v: önden arkaya); shape(u, v) -> yükseklik eki; colf(u, v) -> renk
static func _pad(k, b: Dictionary, sd: String, col: Color, th: float, hw0: float, hw1: float, shape: Callable, colf: Callable, reach := 0.1) -> void:
	var N: float = k.N
	var C: float = k.C
	var UA: float = k.UA
	var ch: Vector3 = b["ch"]
	var nk: Vector3 = b["nk"]
	var sg := 1.0 if sd == "Left" else -1.0
	var S: Vector3 = k.m._bp(sd + "UpperArm")
	var zc: float = (ch.y + ch.z) * 0.5
	var surf := func(u: float, v: float) -> Vector3:
		var q := v * 2.0 - 1.0
		var y: float = lerpf(N + 0.02, S.y - 0.01, pow(u, 1.35)) - 0.008 * q * q + float(shape.call(u, v))
		return Vector3(sg * lerpf(nk.x + 0.05, UA + reach, u), y, zc + 0.004 + q * lerpf(hw0, hw1, u))
	var ssk: Callable = J._ssk(k, sd, ch.x * 0.75, UA + reach, 0.2)
	J._slab(k, surf, 16, 12, th, 0.01, col, Vector3(0.0, C - 0.2, 0.0), ssk, colf)


static func _wraps(k, l: Dictionary, s0: float, s1: float, n: int, col: Color, pa := Callable()) -> void:
	for i in n:
		var s: float = lerpf(s0, s1, float(i) / maxf(1.0, float(n - 1)))
		var ad: float = 0.011
		if pa.is_valid() and s < 0.84:
			ad = maxf(0.012, float(pa.call(s, 0.0)) + 0.006)
		k.wrap_turn(P._lp(l, s), P._ld(l, s), P._lr(l, s) + ad, 0.0135, 0.008, col.darkened(0.06 * float(i % 2)), P._lskin(l, s))


static func _start(k, dk: Color, gl: Color, turtle := 0.07) -> Array:
	var b: Dictionary = P._base(k)
	P._inner(k, b, func(_i: int, _j: int, _p: Vector3) -> Color: return dk)
	K._seat(k, b, dk)
	O._turtle(k, b["nk"], dk, turtle)
	return [b, _dark_body(k, dk, gl)]


# ------------------------------------------------------------------ Kusa ANBU (Tenrō-shū) — Kusa kaynağı (Shiore, Kazami: koyu yeşil-kahve giysi, çimen ülkesi):
# koyu zeytin takım; omuzları ve sırtı örten kısa HASIR PELERİN (mino: sık dikey lif, saçaklı alt kenar, beline kadar), altında yeşil kısa göğüs levhası,
# belde iki tur ot ipi, önkol ve incikte yeşil sargı.
static func _kusa(k, v := 1) -> void:
	var dk := Color(0.16, 0.19, 0.13)
	var gr := Color(0.32, 0.4, 0.24)
	var straw := Color(0.62, 0.55, 0.32)
	var r: Array = _start(k, dk, Color(0.12, 0.12, 0.09))
	var b: Dictionary = r[0]
	var pk: Array = _plate(k, b, gr, k.C - 0.1)
	for e: Array in r[1]:
		_wraps(k, e[1], float(e[1]["kn"]) + 0.08, 0.93, 11, gr.darkened(0.15))
		_wraps(k, e[2], 0.8, 0.975, 7, gr.darkened(0.15), e[3])
	if v != 2:   # 3. çeşit: hasır dize iner
		_cape(k, b, straw, k.H + 0.02 if v == 1 else k.H - 0.3, 0.9 if v == 1 else 0.7, 0.012, 0.006)
	for i in 2:
		P._cord(k, P._ring_pts(pk, k.H + 0.03 + i * 0.022, 0.02, 72), 0.009, straw.darkened(0.2 + 0.08 * i), true, func(p: Vector3) -> Array: return k.torso_skin(p.y), 2.4, 8)
	if v > 1:
		_var_kusa(k, v)


# ------------------------------------------------------------------ Ame ANBU (Kirisame Butai) — Ame kaynağı (Hanzō dönemi Ame ninjaları: solunum aygıtı,
# koyu yağmurluk; Pain dönemi gri-mor): uzun kapüşonlu yağmur pançosu (önü dar açık, dize iner, kalın kıvrımlar), dik yüksek yaka; altında mor-gri dikey
# oluklu göğüs levhası; göğüsten sırta uzanan solunum hortumu (sağ omuzdan arkaya), kollar bileğe kadar koyu, eldiven.
static func _ame(k, v := 1) -> void:
	var dk := Color(0.16, 0.16, 0.19)
	var cl := Color(0.3, 0.31, 0.36)
	var pl := Color(0.4, 0.37, 0.5)
	var r: Array = _start(k, dk, Color(0.1, 0.1, 0.12), 0.1)
	var b: Dictionary = r[0]
	var N: float = k.N
	var C: float = k.C
	var pk: Array = _plate(k, b, pl, k.H + 0.04, 0.036, func(a: float, _y: float, _v: float) -> Color: return pl.darkened(0.12 if fmod(absf(a) + 0.07, 0.28) < 0.04 else 0.0))
	for sg: float in [1.0, -1.0]:
		for i in 4:
			var aa: float = sg * (0.1 + 0.14 * i)
			P._line(k, pk, [Vector2(aa, N - 0.08), Vector2(aa, k.H + 0.06)], 0.004, 0.006, 0.003, pl.darkened(0.25), 4)
	if v != 2:   # 2. çeşit (Kirisame keşif): panço ve kapüşon yok, yerine kısa omuz pelerini
		_cape(k, b, cl, k.H - 0.33, 0.42, 0.06)
		# kapüşon (indirilmiş, ensede kalın kumaş yığını) + dik yaka
		var nk: Vector3 = b["nk"]
		var nsk := func(p: Vector3) -> Array: return k.torso_skin(minf(p.y, N))
		var kc := [[N + 0.12, nk.x + 0.07, nk.y + 0.065, nk.z - 0.09], [N + 0.04, nk.x + 0.085, nk.y + 0.075, nk.z - 0.1], [N - 0.04, nk.x + 0.11, nk.y + 0.09, nk.z - 0.13], [N - 0.1, nk.x + 0.12, nk.y + 0.1, nk.z - 0.18]]
		P._cl(k, {"keys": kc, "ny": 12, "na": 56, "rng": func(_v: float) -> Vector2: return Vector2(0.3, TAU - 0.3),
			"top": func(a: float) -> float: return lerpf(N + 0.07, N + 0.12, smoothstep(0.5, 2.2, absf(a))),
			"hem": func(a: float) -> float: return lerpf(N - 0.04, N - 0.1, smoothstep(1.2, 2.8, absf(wrapf(a, -PI, PI)))),
			"fold": func(a: float, y: float, _v: float) -> float: return 0.05 * sin(a * 5.0 + y * 20.0) + 0.05 * exp(-pow((absf(wrapf(a, -PI, PI)) - PI) / 0.6, 2.0)),
			"col": func(_a: float, _y: float, _v: float) -> Color: return cl.lightened(0.03), "inner": cl.darkened(0.4), "skin": nsk, "th": 0.007, "gain": 6.0})
	# solunum hortumu: sol göğüsten sağ omuz üstüne, sırtta tüpe
	var hp := []
	for i in 9:
		var u := float(i) / 8.0
		hp.append(Vector2(lerpf(0.35, -2.4, u), lerpf(C + 0.02, N - 0.02, sin(u * PI * 0.5)) + 0.03 * sin(u * PI)))
	P._line(k, pk, hp, 0.009, 0.03, 0.006, Color(0.12, 0.12, 0.13), 8)
	for i in 10:
		var u2 := float(i) / 9.0
		P._line(k, pk, [Vector2(lerpf(0.35, -2.4, u2) + 0.015, lerpf(C + 0.02, N - 0.02, sin(u2 * PI * 0.5)) + 0.03 * sin(u2 * PI)), Vector2(lerpf(0.35, -2.4, u2) - 0.015, lerpf(C + 0.02, N - 0.02, sin(u2 * PI * 0.5)) + 0.03 * sin(u2 * PI))], 0.0105, 0.032, 0.003, Color(0.2, 0.2, 0.22), 2)
	for e: Array in r[1]:
		_wraps(k, e[2], 0.8, 0.975, 7, cl.darkened(0.1), e[3])
	if v > 1:
		_var_ame(k, v)


# ------------------------------------------------------------------ Oto ANBU — Oto kaynağı (Dosu / Zaku / Ses Dörtlüsü: kamuflaj üst, kalın mor İP KUŞAK ve
# arkada iri ip fiyonk): açık gri-lila tunik levha kalçaya iner, belde iki tur kalın mor ip, arkada iki büyük ilmekli fiyonk; önkolda Zaku gibi kalın sargı,
# sol omuzda küçük yuvarlak levha (üzerinde ses dalgası çizgileri).
static func _oto(k, v := 1) -> void:
	var dk := Color(0.17, 0.16, 0.2)
	var tu := Color(0.62, 0.6, 0.66)
	var pu := Color(0.38, 0.22, 0.5)
	var r: Array = _start(k, dk, Color(0.12, 0.11, 0.14))
	var b: Dictionary = r[0]
	var H: float = k.H
	var pk: Array = _plate(k, b, tu, H - 0.12, 0.03, func(a: float, y: float, _v: float) -> Color:
		var cam: float = sin(a * 5.0 + y * 31.0) * sin(a * 9.0 - y * 17.0)
		return tu.darkened(0.14 if cam > 0.35 else 0.0))
	for e: Array in r[1]:
		_wraps(k, e[1], float(e[1]["kn"]) + 0.04, 0.93, 13, Color(0.75, 0.72, 0.66))
		_wraps(k, e[2], 0.8, 0.975, 7, dk.lightened(0.1), e[3])
	for i in 2:
		P._cord(k, P._ring_pts(pk, H + 0.02 + i * 0.026, 0.022, 72), 0.013, pu.darkened(0.08 * i), true, func(p: Vector3) -> Array: return k.torso_skin(p.y), 2.0, 8)
	var bk: Vector3 = P._fp(pk, 0.0, H + 0.035, false, 0.04)[0]
	for sg: float in [1.0, -1.0]:
		var lp := []
		for i in 13:
			var a2 := float(i) / 12.0 * TAU
			lp.append(bk + Vector3(sg * (0.07 - 0.07 * cos(a2)), 0.045 * sin(a2), 0.02 + 0.015 * sin(a2 * 0.5)))
		P._cord(k, lp, 0.012, pu, false, func(p: Vector3) -> Array: return k.torso_skin(clampf(p.y, H - 0.1, k.C)), 2.0, 8)
		var tl := []
		for i in 7:
			tl.append(bk + Vector3(sg * 0.015 * i, -0.03 * i, 0.02 + 0.004 * i))
		P._cord(k, tl, 0.011, pu.darkened(0.1), false, func(p: Vector3) -> Array: return k.torso_skin(clampf(p.y, H - 0.2, k.C)), 2.0, 8)
	_pad(k, b, "Left", tu.darkened(0.1), 0.024, 0.1, 0.115, func(u: float, v: float) -> float: return 0.015 * sin(u * PI) * sin(v * PI),
		func(u: float, v: float) -> Color: return pu if absf(fmod(u * 5.0, 1.0) - 0.5) < 0.08 and u > 0.3 else tu.darkened(0.1 + (0.2 if u > 0.93 or absf(v - 0.5) > 0.44 else 0.0)))
	if v > 1:
		_var_oto(k, v)


# ------------------------------------------------------------------ Taki ANBU — Taki kaynağı (Shibuki, Taki ninjaları: koyu turkuaz-mavi, boyunda atkı,
# su teması): koyu deniz mavisi takım; turkuaz göğüs levhası üstünde üç dikey şelale şeridi, boynu saran uzun turkuaz atkı (iki ucu sırtta dalgalanır),
# yalnız sağ omuzda katmanlı üç pul levha, belde açık mavi kuşak.
static func _taki(k, v := 1) -> void:
	var dk := Color(0.1, 0.15, 0.2)
	var tq := Color(0.2, 0.5, 0.52)
	var lb := Color(0.6, 0.78, 0.84)
	var r: Array = _start(k, dk, Color(0.08, 0.1, 0.13), 0.04)
	var b: Dictionary = r[0]
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var pk: Array = _plate(k, b, tq, H + 0.03)
	for aa: float in [-0.28, 0.0, 0.28]:
		P._line(k, pk, [Vector2(aa, N - 0.07), Vector2(aa + 0.03, C - 0.05), Vector2(aa - 0.02, C - 0.14), Vector2(aa, H + 0.06)], 0.009, 0.006, 0.003, lb, 6)
	P._sash(k, pk, H + 0.01, 0.04, 0.012, lb.darkened(0.1))
	# atkı: boynu saran kalın halka + sırtta iki sarkan uç
	var nk: Vector3 = b["nk"]
	for i in 2:
		var ring := []
		for j in 25:
			var a3 := float(j) / 24.0 * TAU
			ring.append(Vector3(sin(a3) * (nk.x + 0.06), N - 0.03 - 0.02 * i + 0.012 * cos(a3), cos(a3) * (nk.y + 0.055) if cos(a3) > 0.0 else cos(a3) * absf(nk.z - 0.06)))
		P._cord(k, ring, 0.022, tq.darkened(0.06 * i), true, func(p: Vector3) -> Array: return k.torso_skin(minf(p.y, N)), 1.5, 8)
	for sg: float in [1.0, -1.0]:
		P._line(k, pk, [Vector2(PI + sg * 0.12, N - 0.06), Vector2(PI + sg * 0.2, C), Vector2(PI + sg * 0.14, C - 0.12), Vector2(PI + sg * 0.24, H + 0.06)], 0.03, 0.02, 0.006, tq.darkened(0.05), 8)
	for i in 3:
		var sh := float(i)
		_pad(k, b, "Right", tq.darkened(0.08 * sh), 0.018, 0.1 - 0.01 * sh, 0.118 - 0.008 * sh, func(u: float, _v: float) -> float: return -0.04 * sh * u,
			func(u: float, v: float) -> Color: return tq.darkened(0.08 * sh + (0.22 if u > 0.92 or absf(v - 0.5) > 0.44 else 0.0)), 0.06 + 0.03 * sh)
	for e: Array in r[1]:
		_wraps(k, e[1], float(e[1]["kn"]) + 0.1, 0.93, 9, dk.lightened(0.12))
		_wraps(k, e[2], 0.8, 0.975, 7, dk.lightened(0.12), e[3])
	if v > 1:
		_var_taki(k, v)


# ------------------------------------------------------------------ Yu ANBU — Yu kaynağı (Iwato, Shinbu: bej-kahve giysi, kaplıca köyü): koyu kahve takım; bej
# KAPİTONE yelek (eşkenar dörtgen dikiş ağı, kalçaya iner), boynu saran beyaz havlu (önde düğüm), geniş kırmızı-kahve obi, iki omuzda yastıklı yuvarlak bej levha.
static func _yu_(k, v := 1) -> void:
	var dk := Color(0.22, 0.17, 0.14)
	var bj := Color(0.72, 0.62, 0.46)
	var ob := Color(0.5, 0.2, 0.16)
	var r: Array = _start(k, dk, Color(0.15, 0.12, 0.1), 0.03)
	var b: Dictionary = r[0]
	var N: float = k.N
	var H: float = k.H
	var pk: Array = _plate(k, b, bj, H - 0.1, 0.03, func(a: float, y: float, _v: float) -> Color:
		var q1: float = absf(fmod(a * 4.0 + y * 18.0 + 100.0, 1.0) - 0.5)
		var q2: float = absf(fmod(a * 4.0 - y * 18.0 + 100.0, 1.0) - 0.5)
		return bj.darkened(0.2 if minf(q1, q2) > 0.45 else 0.03 * sin(a * 3.0)))
	P._sash(k, pk, H + 0.02, 0.075, 0.016, ob)
	var nk: Vector3 = b["nk"]
	var ring := []
	for j in 25:
		var a3 := float(j) / 24.0 * TAU
		ring.append(Vector3(sin(a3) * (nk.x + 0.05), N - 0.035 + 0.01 * cos(a3), cos(a3) * (nk.y + 0.05) if cos(a3) > 0.0 else cos(a3) * absf(nk.z - 0.05)))
	P._cord(k, ring, 0.02, Color(0.92, 0.91, 0.87), true, func(p: Vector3) -> Array: return k.torso_skin(minf(p.y, N)), 1.2, 8)
	var kn: Vector3 = P._fp(pk, 0.0, N - 0.06, true, 0.03)[0]
	for sg: float in [1.0, -1.0]:
		P._cord(k, [kn, kn + Vector3(sg * 0.02, -0.05, 0.015), kn + Vector3(sg * 0.03, -0.11, 0.012)], 0.012, Color(0.9, 0.89, 0.85), false, func(p: Vector3) -> Array: return k.torso_skin(maxf(p.y, k.C - 0.1)), 1.0, 8)
	for sd: String in ["Left", "Right"]:
		_pad(k, b, sd, bj.darkened(0.06), 0.026, 0.1, 0.11, func(u: float, v: float) -> float: return 0.02 * sin(u * PI) * sin(v * PI),
			func(u: float, v: float) -> Color: return bj.darkened(0.06 + (0.2 if u > 0.92 or absf(v - 0.5) > 0.44 else (0.12 if absf(fmod(v * 4.0, 1.0) - 0.5) > 0.46 else 0.0))), 0.06)
	for e: Array in r[1]:
		_wraps(k, e[2], 0.8, 0.975, 7, bj.darkened(0.15), e[3])
	if v > 1:
		_var_yu(k, v)


# ------------------------------------------------------------------ Shimo ANBU — Shimo kaynağı (Fuki, Shimo ninjaları: kalın kışlık giysi, kar ülkesi):
# gri-mavi dolgulu uzun kaban (yatay dikişli, diz üstü, önü açık), kalın beyaz KÜRK yaka omuzları sarar, kürk manşetler, mavi-gri göğüs levhası.
static func _shimo(k, v := 1) -> void:
	var dk := Color(0.18, 0.21, 0.26)
	var cb := Color(0.42, 0.5, 0.58)
	var fur := Color(0.9, 0.9, 0.88)
	var r: Array = _start(k, dk, Color(0.12, 0.14, 0.17), 0.1)
	var b: Dictionary = r[0]
	var N: float = k.N
	var H: float = k.H
	_plate(k, b, Color(0.55, 0.6, 0.66), k.C - 0.12)
	if v != 2:
		_cape(k, b, cb, H - 0.26 if v == 1 else H - 0.42, 0.5, 0.03, 0.0, func(a: float, y: float, _v: float) -> Color: return cb.darkened(0.18 if absf(fmod(y * 14.0 + 50.0, 1.0) - 0.5) > 0.44 else 0.02 * sin(a * 7.0)))
	var nk: Vector3 = b["nk"]
	for i in 3:
		var ring := []
		for j in 33:
			var a3 := float(j) / 32.0 * TAU
			var rr: float = 0.07 + 0.025 * i
			ring.append(Vector3(sin(a3) * (nk.x + rr), N - 0.02 - 0.03 * i + 0.006 * sin(a3 * 9.0), cos(a3) * (nk.y + rr) if cos(a3) > 0.0 else cos(a3) * absf(nk.z - rr)))
		P._cord(k, ring, 0.028 - 0.004 * i, fur.darkened(0.04 * i), true, func(p: Vector3) -> Array: return k.torso_skin(minf(p.y, N)), 3.0, 8)
	for e: Array in r[1]:
		var ar: Dictionary = e[1]
		k.wrap_turn(P._lp(ar, 0.9), P._ld(ar, 0.9), P._lr(ar, 0.9) + 0.016, 0.05, 0.02, fur, P._lskin(ar, 0.9))
		_wraps(k, e[2], 0.8, 0.975, 7, cb.darkened(0.2), e[3])
	if v > 1:
		_var_shimo(k, v)


# ------------------------------------------------------------------ Tani ANBU — Tani (kanyon köyü, kaynakta giysi yok: köyün kumtaşı / toprak kültürü):
# toprak-kahve takım; göğsü çapraz saran geniş aşı boyası sargı bantları (Suna'dan farklı: X değil, tek yönde sarmal), iki omuzda üst üste dört küçük
# KAYA PULU levha (yeşil-gri değil, kanyon kızılı), kısa kapüşonlu omuz pelerini (göğüs üstüne), belde deri kemer.
static func _tani(k, v := 1) -> void:
	var dk := Color(0.28, 0.2, 0.14)
	var oc := Color(0.7, 0.5, 0.3)
	var rk := Color(0.55, 0.32, 0.22)
	var r: Array = _start(k, dk, Color(0.16, 0.12, 0.09), 0.05)
	var b: Dictionary = r[0]
	var N: float = k.N
	var H: float = k.H
	var C: float = k.C
	var pk: Array = _plate(k, b, dk.lightened(0.08), H - 0.02, 0.022)
	for i in 6:
		var y0: float = N - 0.08 - i * 0.055
		P._line(k, pk, [Vector2(-1.6, y0 - 0.06), Vector2(0.0, y0), Vector2(1.6, y0 + 0.06)], 0.02, 0.012, 0.005, oc.darkened(0.08 * float(i % 2)), 8)
	P._sash(k, pk, H + 0.01, 0.03, 0.03, Color(0.22, 0.14, 0.1))
	if v == 1:
		_cape(k, b, oc.darkened(0.15), C - 0.06, 1.1, 0.02)
	for sd: String in ["Left", "Right"]:
		for i in 4:
			var sh := float(i)
			_pad(k, b, sd, rk, 0.016, 0.07, 0.09, func(u: float, _v: float) -> float: return 0.012 - 0.03 * sh * u,
				func(u: float, v: float) -> Color: return rk.darkened(0.07 * sh + (0.25 if u > 0.9 or absf(v - 0.5) > 0.42 else 0.0)), 0.02 + 0.03 * sh)
	for e: Array in r[1]:
		_wraps(k, e[1], float(e[1]["kn"]) + 0.06, 0.93, 11, oc)
		_wraps(k, e[2], 0.8, 0.975, 7, oc, e[3])
	if v > 1:
		_var_tani(k, v)


# ================================================================== çeşitler (2. = hafif / keşif, 3. = ağır / kaptan): her köyde parça farkı, renk kalıbı değil
static func _var_suna(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	var tan := Color(0.78, 0.7, 0.52)
	if v == 2:   # kum gözcüsü: kısa kapüşonlu kum pelerini (göğüs üstüne) + çıplak kollarda tam sargı
		_cape(k, b, tan, k.C - 0.08, 0.95, 0.02)
		for sd: String in ["Left", "Right"]:
			_wraps(k, P._limb(k, sd, false), 0.05, 0.5, 12, Color(0.86, 0.84, 0.78))
	else:   # kaptan: dize inen bej çöl cübbesi, göğüste çapraz kayış
		_cape(k, b, tan.darkened(0.08), k.H - 0.38, 0.55, 0.05)


static func _var_kiri(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	var pk: Array = [P._kp(b["nk"], k.N - 0.01, 0.05), [k.N - 0.055, b["ch"].x * 0.98, b["ch"].y * 1.04, b["ch"].z * 1.1], P._kp(b["ch"], k.C - 0.03, 0.052), P._kp(b["wa"], k.H + 0.12, 0.05), P._kp(b["hp"], k.H - 0.04, 0.056)]
	if v == 2:   # Oinin keşif: cübbesiz; zırhın üstünden çapraz iki kayış, belde kısa koyu önlük
		for sg: float in [1.0, -1.0]:
			P._line(k, pk, [Vector2(sg * 0.6, k.N - 0.06), Vector2(0.0, k.C - 0.08), Vector2(-sg * 0.9, k.H + 0.06)], 0.012, 0.012, 0.004, Color(0.1, 0.1, 0.11), 6)
		for fr: bool in [true, false]:
			P._patch(k, pk, -b["wa"].x * 0.5, b["wa"].x * 0.5, k.H - 0.02, k.H - 0.22, fr, 0.02, Color(0.2, 0.2, 0.22), 0.1, 8, 6, func(p: Vector3) -> Array: return k.torso_skin(p.y))
	else:   # kaptan: cübbenin üstüne omuzları örten ikinci kısa pelerin
		_cape(k, b, Color(0.26, 0.26, 0.28), k.C - 0.04, 0.75, 0.025)


static func _var_kumo(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	var wh := Color(0.9, 0.9, 0.87)
	var yl := Color(0.92, 0.74, 0.16)
	if v == 2:   # şimşek akıncısı: sağ omuza da küçük sarı kenarlı omuzluk + kollarda sarı şerit
		_pad(k, b, "Right", wh, 0.022, 0.09, 0.105, func(u: float, vv: float) -> float: return 0.012 * sin(u * PI) * sin(vv * PI),
			func(u: float, vv: float) -> Color: return yl if u > 0.86 else wh.darkened(0.2 if absf(vv - 0.5) > 0.44 else 0.0), 0.06)
		for sd: String in ["Left", "Right"]:
			_wraps(k, P._limb(k, sd, false), 0.3, 0.42, 3, yl)
	else:   # kaptan: diz üstüne inen kolsuz beyaz uzun yelek-cübbe, sarı alt kenar
		_cape(k, b, wh, k.H - 0.3, 0.5, 0.035, 0.0, func(_a: float, y: float, _v: float) -> Color: return yl if y < k.H - 0.26 else wh.darkened(0.04))


static func _var_iwa(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	var rk := Color(0.46, 0.42, 0.37)
	if v == 2:   # kaya kalkanı: sol omuzda iki kat iri kaya levhası (kola taşar)
		_pad(k, b, "Left", rk.darkened(0.1), 0.05, 0.13, 0.15, func(u: float, vv: float) -> float: return 0.03 + 0.01 * sin(u * 9.0 + vv * 5.0),
			func(u: float, vv: float) -> Color: return rk.darkened(0.1 + 0.06 * sin(u * 13.0 + vv * 9.0) + (0.2 if u > 0.9 or absf(vv - 0.5) > 0.42 else 0.0)), 0.18)
	else:   # kaptan: kapüşonlu uzun toprak-kahve cübbe (Iwa ninjalarının yolculuk pelerini)
		_cape(k, b, Color(0.34, 0.26, 0.2), k.H - 0.36, 0.6, 0.05)


static func _var_kusa(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	if v == 2:   # ot gözcüsü: hasırsız; göğüste çapraz yeşil kuşak + iki omuzda küçük yaprak levha
		var gr := Color(0.32, 0.4, 0.24)
		var pk: Array = [P._kp(b["nk"], k.N - 0.01, 0.05), [k.N - 0.055, b["ch"].x, b["ch"].y * 1.04, b["ch"].z * 1.1], P._kp(b["ch"], k.C - 0.03, 0.052), P._kp(b["wa"], k.H + 0.12, 0.05), P._kp(b["hp"], k.H - 0.04, 0.056)]
		P._line(k, pk, [Vector2(0.7, k.N - 0.06), Vector2(0.0, k.C - 0.06), Vector2(-0.9, k.H + 0.04)], 0.03, 0.012, 0.005, gr.lightened(0.15), 8)
		for sd: String in ["Left", "Right"]:
			_pad(k, b, sd, gr.darkened(0.1), 0.016, 0.08, 0.1, func(u: float, vv: float) -> float: return 0.02 * sin(u * PI) * (1.0 - absf(vv * 2.0 - 1.0)),
				func(u: float, vv: float) -> Color: return gr.darkened(0.1 + (0.25 if absf(vv - 0.5) < 0.03 or u > 0.92 else 0.0)), 0.06)


static func _var_ame(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	if v == 2:   # keşif: kısa kapüşonsuz omuz pelerini
		_cape(k, b, Color(0.3, 0.31, 0.36), k.C - 0.06, 0.8, 0.03)
	else:   # kaptan: panço üstüne iki omuzda metal levha
		for sd: String in ["Left", "Right"]:
			_pad(k, b, sd, Color(0.46, 0.47, 0.5), 0.022, 0.1, 0.115, func(_u: float, _vv: float) -> float: return 0.02,
				func(u: float, vv: float) -> Color: return Color(0.46, 0.47, 0.5).darkened(0.25 if u > 0.92 or absf(vv - 0.5) > 0.44 else 0.0), 0.1)


static func _var_oto(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	if v == 2:   # Kin tarzı: boynu saran uzun mor atkı (iki ucu göğse sarkar)
		var pk: Array = [P._kp(b["nk"], k.N - 0.01, 0.05), [k.N - 0.055, b["ch"].x, b["ch"].y * 1.04, b["ch"].z * 1.1], P._kp(b["ch"], k.C - 0.03, 0.052), P._kp(b["wa"], k.H + 0.12, 0.05), P._kp(b["hp"], k.H - 0.04, 0.056)]
		var nk: Vector3 = b["nk"]
		var ring := []
		for j in 25:
			var a3 := float(j) / 24.0 * TAU
			ring.append(Vector3(sin(a3) * (nk.x + 0.06), k.N - 0.03 + 0.012 * cos(a3), cos(a3) * (nk.y + 0.055) if cos(a3) > 0.0 else cos(a3) * absf(nk.z - 0.06)))
		P._cord(k, ring, 0.024, Color(0.38, 0.22, 0.5), true, func(p: Vector3) -> Array: return k.torso_skin(minf(p.y, k.N)), 1.5, 8)
		for sg: float in [1.0, -1.0]:
			P._line(k, pk, [Vector2(sg * 0.2, k.N - 0.06), Vector2(sg * 0.26, k.C - 0.04), Vector2(sg * 0.22, k.C - 0.16)], 0.03, 0.02, 0.006, Color(0.36, 0.2, 0.48), 6)
	else:   # kaptan: diz boyu koyu açık palto
		_cape(k, b, Color(0.2, 0.19, 0.24), k.H - 0.34, 0.5, 0.045)


static func _var_taki(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	if v == 2:   # akıntı koşucusu: sol omuza da pul, belde geniş açık mavi bel bağı
		var tq := Color(0.2, 0.5, 0.52)
		for i in 2:
			var sh := float(i)
			_pad(k, b, "Left", tq.darkened(0.08 * sh), 0.018, 0.1 - 0.01 * sh, 0.118 - 0.008 * sh, func(u: float, _vv: float) -> float: return -0.04 * sh * u,
				func(u: float, vv: float) -> Color: return tq.darkened(0.08 * sh + (0.22 if u > 0.92 or absf(vv - 0.5) > 0.44 else 0.0)), 0.06 + 0.03 * sh)
	else:   # kaptan: dize inen turkuaz uzun cübbe, açık mavi alt kenar
		_cape(k, b, Color(0.14, 0.34, 0.38), k.H - 0.34, 0.55, 0.05, 0.0, func(_a: float, y: float, _v: float) -> Color: return Color(0.6, 0.78, 0.84) if y < k.H - 0.3 else Color(0.14, 0.34, 0.38))


static func _var_yu(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	if v == 2:   # kaplıca bekçisi: kalçaya inen açık kahve kısa haori
		_cape(k, b, Color(0.42, 0.3, 0.22), k.H - 0.12, 0.6, 0.025)
	else:   # kaptan: dize inen koyu kahve cübbe, kızıl alt kenar
		_cape(k, b, Color(0.26, 0.19, 0.15), k.H - 0.36, 0.55, 0.05, 0.0, func(_a: float, y: float, _v: float) -> Color: return Color(0.5, 0.2, 0.16) if y < k.H - 0.31 else Color(0.26, 0.19, 0.15))


static func _var_shimo(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	var fur := Color(0.9, 0.9, 0.88)
	if v == 2:   # buz izcisi: kabansız; iki omuzda kürk kaplı levha
		for sd: String in ["Left", "Right"]:
			_pad(k, b, sd, fur, 0.03, 0.1, 0.12, func(u: float, vv: float) -> float: return 0.015 * sin(u * PI) + 0.005 * sin(vv * 31.0 + u * 23.0),
				func(u: float, vv: float) -> Color: return fur.darkened(0.06 * (0.5 + 0.5 * sin(vv * 31.0 + u * 23.0))), 0.08)


static func _var_tani(k, v: int) -> void:
	var b: Dictionary = P._base(k)
	if v == 2:   # kaya tırmanıcısı: pelerinsiz; omuzdan bele çapraz iple sarılı tırmanış halatı
		var pk: Array = [P._kp(b["nk"], k.N - 0.01, 0.05), [k.N - 0.055, b["ch"].x, b["ch"].y * 1.04, b["ch"].z * 1.1], P._kp(b["ch"], k.C - 0.03, 0.06), P._kp(b["wa"], k.H + 0.12, 0.06), P._kp(b["hp"], k.H - 0.04, 0.066)]
		for i in 3:
			P._line(k, pk, [Vector2(0.75 + i * 0.05, k.N - 0.06), Vector2(0.0, k.C - 0.06 - i * 0.02), Vector2(-1.0, k.H + 0.04 - i * 0.02), Vector2(-1.57, k.H + 0.02)], 0.009, 0.02 + 0.008 * i, 0.006, Color(0.78, 0.7, 0.52).darkened(0.06 * i), 8)
	else:   # kaptan: kapüşonlu uzun aşı boyası cübbe
		_cape(k, b, Color(0.6, 0.42, 0.26), k.H - 0.36, 0.55, 0.05)

