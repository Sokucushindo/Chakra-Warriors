extends RefCounted
## Elle modellenmiş setler, parti bm: yeni deneme bedeni için BAŞTAN chūnin (ref refs/kiyafet/i_chunin Iruka, i_flak Konoha Flak Jacket).
## Bedenin kolsuz gövde kesitinden ölçülür (kollar aşağıda sarkan bedende eski ölçü eli / dirseği gövdeye katıp beli şişiriyordu).
## Parçalar: dar lacivert boğazlı iç giysi, uzun kol + manşet + omuz girdabı; sert yeşil yelek (göğüsten düz düşer, belde dikiş,
## kalın rulo etek), iki yastık lobu dik yaka (önü açık), omuz kapakları + çıtçıt, iki parşömen cebi, fermuar, sırtta girdap;
## düz paçalı pantolon baldırda sargının içine girer, sağ uylukta iki beyaz bant + kılıf, belin arkasında kese.
const SE = preload("res://scripts/actors/set_el.gd")
const A = preload("res://scripts/actors/set_v2_a.gd")
const I = preload("res://scripts/actors/set_el_i.gd")

const DONE := ["set_chunin_y"]


static func recipe(k, sid: String) -> void:
	I._cur_leg = 0.58
	match sid:
		"set_chunin_y": _chunin(k)


# ------------------------------------------------------------------ ölçü: kolsuz gövde kesiti
static func _segd(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-8), 0.0, 1.0)
	return (p - a - ab * t).length()


## y'de gövdenin yarı genişliği, önü, arkası (kol / el köşeleri sayılmaz)
static func _tw(k, y: float, xl := 9.0) -> Vector3:
	var m = k.m
	var segs := []
	for sd in ["Left", "Right"]:
		var p0: Vector3 = m._bp(sd + "UpperArm")
		var p1: Vector3 = m._bp(sd + "LowerArm")
		var p2: Vector3 = m._bp(sd + "Hand")
		var p3: Vector3 = p2 + (p2 - p1).normalized() * 0.13
		segs.append([p0.lerp(p1, 0.12), p1])
		segs.append([p1, p2])
		segs.append([p2, p3])
	var V: PackedVector3Array = k.c["V"]
	var nb := int(k.c.get("nbody", V.size()))
	var rows: Dictionary = k.c["rows"]
	var ry := floori(y / A.ROW)
	var w := 0.0
	var f := -9.0
	var b := 9.0
	for r in [ry - 1, ry, ry + 1]:
		var l = rows.get(r)
		if l == null:
			continue
		for i in l:
			if int(i) >= nb:
				continue
			var q: Vector3 = V[i]
			if absf(q.y - y) > 0.014 or absf(q.x) > xl:
				continue
			var arm := false
			if absf(q.x) > 0.05:
				for sg in segs:
					if _segd(q, sg[0], sg[1]) < 0.058:
						arm = true
						break
			if arm:
				continue
			w = maxf(w, absf(q.x))
			f = maxf(f, q.z)
			b = minf(b, q.z)
	return Vector3(w, f, b) if w > 0.0 else Vector3(0.1, 0.08, -0.08)


## Yumuşatılmış gövde ölçüsü (komşu kesitlerin ortalaması: tek satırdaki sıçrama kumaşı dalgalandırmasın)
static func _tws(k, y: float, xl := 9.0) -> Vector3:
	return (_tw(k, y - 0.014, xl) + _tw(k, y, xl) * 2.0 + _tw(k, y + 0.014, xl)) * 0.25


static func _key(y: float, t: Vector3, px: float, pf: float, pb: float) -> Array:
	return [y, t.x + px, t.y + pf, t.z - pb]


# ------------------------------------------------------------------ set
static func _chunin(k) -> void:
	var m = k.m
	var nv := Color(0.14, 0.16, 0.28)          # lacivert üniforma
	var ve := Color(0.47, 0.54, 0.4)           # yelek yeşili (zeytin, ref Flak Jacket)
	var red := Color(0.74, 0.16, 0.13)
	var wr := Color(0.9, 0.89, 0.84)
	var N: float = k.N
	var C: float = k.C
	var H: float = k.H
	var UA: float = k.UA
	var hq: float = I._hq(k)
	var tn := _tws(k, N + 0.05, 0.07)   # boyun: omuz tepesi sayılmaz
	var tc := _tws(k, C)
	var tw := _tws(k, H + 0.13)
	var th := _tws(k, H - 0.03)
	if OS.get_environment("CHDBG") != "":
		print("CHY neck ", tn, " chest ", tc, " waist ", tw, " hip ", th, " UA ", UA, " hq ", hq)

	# ---- iç giysi: dar gövde (boyundan kalçaya), boğaz
	var ik := []
	for yy in [N - 0.01, N - 0.06, C + 0.04, C, C - 0.08, H + 0.13, H + 0.05, H - 0.04]:
		var t: Vector3 = _tws(k, yy)
		if yy > C + 0.02:   # omuz yamacı: kol kökü dahil genişlik, kol kemiğinin iç kenarına dek
			t.x = maxf(t.x, lerpf(tn.x, UA, clampf(inverse_lerp(N - 0.01, C + 0.04, yy), 0.0, 1.0)))
		ik.append(_key(yy, t, 0.006, 0.006, 0.006))
	SE.body_layer(k, ik, 30, 48, func(_i, _j, p): return nv.darkened(0.06 * float(p.y < H)))
	# boğaz (dik, dar, üstte kıvrık)
	var nk2 := [_key(N + 0.088 * hq, tn, 0.006, 0.004, 0.006), _key(N + 0.045, tn, 0.009, 0.006, 0.008), _key(N + 0.005, tn, 0.02, 0.016, 0.02)]
	var turt: Array = I._sheet(k, nk2, 8, 40, Callable(), func(a, y, _u): return 0.03 * sin(a * 6.0 + y * 40.0) * smoothstep(N + 0.075, N + 0.02, y), func(_a, _y, _u, v, _p): return nv.lightened(0.03) if v < 0.15 else nv, 0.004)
	I._rim(k, turt[0], 0.005, nv.lightened(0.05), 8)

	# ---- kollar: uzun kol, dirsek kırışığı, bilekte manşet, omuz girdabı
	for sd in ["Left", "Right"]:
		var ar: Dictionary = I._limb(k, sd, false)
		I._sleeve(k, ar, nv, 0.007, 0.905, 1.3 if sd == "Left" else 2.1)
		I._cuff(k, ar, 0.875, 0.935, 0.0115, nv.darkened(0.06))
		I._arm_spiral(k, ar, 0.17, 0.03, 0.009, red)

	# ---- pantolon: uyluk rahat, diz altı daralır, baldırda sargının içine toplanır
	var hip_keys := [_key(H + 0.07, _tws(k, H + 0.07), 0.009, 0.009, 0.009), _key(H - 0.03, th, 0.012, 0.01, 0.014), [H - 0.1, th.x * 0.97 + 0.012, th.y * 0.95 + 0.01, th.z * 0.97 - 0.012], [H - 0.15, th.x * 0.66, th.y * 0.7, th.z * 0.7], [H - 0.185, 0.02, 0.02, -0.02]]
	SE.body_layer(k, hip_keys, 14, 44, func(_i, _j, p): return nv.darkened(0.1 if p.y < H - 0.11 else 0.04), func(a, y): return 0.03 * sin(a * 5.0 + y * 31.0) * smoothstep(H, H - 0.08, y))
	# kalça payı: uyluk tüpü bedenin ORTALAMA kesitinden; kalça / kaba et arkada bundan taşar (kadın bedende koşuda ten deliyordu)
	var seat: float = clampf((th.x - 0.13) * 0.9 + 0.012, 0.008, 0.03)
	var holster_ad: Callable
	var legs := {}
	for sd in ["Left", "Right"]:
		var le: Dictionary = I._limb(k, sd, true)
		legs[sd] = le
		var ad: Callable = _pant(k, le, nv, 0.01, 0.013, 0.765, 0.011, 0.9 if sd == "Left" else 3.4, seat)
		if sd == "Right":
			holster_ad = ad
		I._shin(k, le, 0.735, 9, wr)
	_holster(k, legs["Right"], holster_ad, wr, nv.darkened(0.25))

	# ---- yelek gövdesi: omuzdan sert, göğüsten düz düşer (bel içeri girmez), kalça üstünde biter
	var hem: float = H + 0.012
	var zf_ch: float = tc.y + 0.036
	var vk := []
	# omuz: bu bedenin omuz tepesi boyun kemiğinin üstünde; yelek omzu bedenin gerçek omuz yüzeyinden (kol kökü dahil) + pay
	vk.append([N + 0.05, tn.x + 0.034, tn.y + 0.03, tn.z - 0.03])
	var shw := 0.0
	for yy in [N + 0.025, N, N - 0.04]:
		var s3: Vector3 = k.M(yy, 0.3)
		shw = maxf(shw, s3.x)
		vk.append([yy, s3.x + 0.012, maxf(s3.y, tn.y) + 0.028, minf(s3.z, tn.z) - 0.028])   # omuz kası tam örtülür (dar kesitte kol omzu deliyordu)
	var tu := _tws(k, k.UAy - 0.07)
	vk.append([k.UAy - 0.07, maxf(tu.x + 0.03, UA * 0.96), lerpf(tn.y, tc.y, 0.85) + 0.036, tu.z - 0.033])
	vk.append([C, tc.x + 0.033, zf_ch, tc.z - 0.032])
	for yy in [C - 0.09, H + 0.13, H + 0.065, hem]:
		var t: Vector3 = _tws(k, yy)
		var pad: float = lerpf(0.032, 0.03, inverse_lerp(C, hem, yy))
		vk.append([yy, maxf(t.x + pad, tw.x + 0.034), maxf(t.y + pad, zf_ch - 0.022 * inverse_lerp(C, hem, yy)), minf(t.z - pad, tw.z - 0.036)])
	var seam_y: float = H + 0.085
	var quilt := func(a: float, y: float, _u: float) -> float:
		var aa: float = absf(wrapf(a, -PI, PI))
		var g: float = -0.022 * exp(-pow((y - seam_y) / 0.007, 2.0))          # bel dikişi
		g += -0.012 * exp(-pow((aa - 1.62) / 0.045, 2.0))   # yan dikiş
		g += 0.006 * sin(a * 5.0 + y * 9.0) * smoothstep(C + 0.02, C - 0.12, y) * smoothstep(seam_y - 0.01, seam_y + 0.03, y)   # göğüs altı hafif kırışık
		return g
	I._sheet(k, vk, 44, 96, Callable(), quilt, func(a, y, _u, v, _p):
		var c0: Color = I._fs(ve, quilt.call(a, y, 0.0), 6.5)
		return c0.darkened(0.08) if y < seam_y else c0, 0.009, 0.2)
	I._cur_hem = hem
	# rulo etek: yeleğin kalın yastık alt kenarı (önde ve yanlarda tam, ön ortada fermuarla kesik görünür)
	var hr: Array = I._ring_pts(vk, hem + 0.008, 0.006, 96)
	I._tb(k, hr, func(_s, a): return 0.019 * (0.82 + 0.18 * absf(sin(a))), func(s, a, _p):
		var c1: Color = ve.darkened(0.03 if cos(a) > -0.4 else 0.18)
		return c1.darkened(0.25 * float(absf(wrapf(s, -0.5, 0.5)) < 0.006)), func(_s, p): return k.torso_skin(maxf(p.y, H + 0.001)), 12, true)

	# ---- yaka: iki yastık lobu, önü açık V, ense ortasında dikiş çukuru, dışa hafif açılır
	var ck := [[N + 0.1 * hq, tn.x + 0.052, tn.y + 0.044, tn.z - 0.05], [N + 0.07 * hq, tn.x + 0.05, tn.y + 0.05, tn.z - 0.052],
		[N + 0.035, tn.x + 0.047, tn.y + 0.055, tn.z - 0.054], [N + 0.0, tn.x + 0.07, tn.y + 0.06, tn.z - 0.066]]
	var cfold := func(a: float, y: float, _u: float) -> float:
		return -0.09 * exp(-pow((a - PI) / 0.09, 2.0)) * smoothstep(N + 0.01, N + 0.06, y) + 0.04 * smoothstep(N + 0.045, N + 0.1 * hq, y) * (1.0 - exp(-pow((a - PI) / 0.5, 2.0)))
	var cr: Array = I._sheet(k, ck, 12, 60, func(_y): return Vector2(0.62, TAU - 0.62), cfold, func(a, y, _u, v, _p):
		return I._fs(ve, cfold.call(a, y, 0.0) * 0.5, 4.0).lightened(0.04 if v < 0.12 else 0.0), 0.012)
	I._cur_hem = hem
	I._rim(k, cr[0], 0.012, ve.lightened(0.04), 10)
	var ee: Array = I._edges(cr)
	I._rim(k, ee[0], 0.0105, ve.darkened(0.02), 8)
	I._rim(k, ee[1], 0.0105, ve.darkened(0.02), 8)

	# ---- omuz kapakları + çıtçıt
	for sg in [1.0, -1.0]:
		var px: float = sg * lerpf(tn.x + 0.03, UA + 0.03, 0.55)
		I._pad(k, vk, px, N - 0.1, N - 0.105, 0.036, 0.0085, 0.007, ve.lightened(0.02))
		var e: Array = I._fp(vk, px + sg * 0.004, N - 0.1, true, 0.022)
		I._fan(k, e[0], e[1], Vector3.UP, 0.0072, Callable(), func(u, v): return Color(0.66, 0.68, 0.66).darkened(0.32 if sqrt(float(u) * float(u) + float(v) * float(v)) > 0.7 else 0.0), k.torso_skin(N - 0.1), 3, 14)

	# ---- göğüs parşömen cepleri (3 yassı uçlu bölme, üstte çıtçıtlı kapak, ortada kayış)
	for sg in [1.0, -1.0]:
		var x0: float = sg * 0.026
		var x1: float = sg * minf(0.13, tc.x * 0.98)
		_pocket(k, vk, minf(x0, x1), maxf(x0, x1), C + 0.045, C - 0.115, ve.darkened(0.03))

	# ---- fermuar + çekme dili
	I._strap(k, vk, [Vector2(0.0, N - 0.05), Vector2(0.0, hem + 0.004)], true, 0.0058, 0.0022, 0.002, ve.darkened(0.3), 30)
	I._strap(k, vk, [Vector2(0.0, N - 0.05), Vector2(0.0, hem + 0.004)], true, 0.0022, 0.0046, 0.002, Color(0.8, 0.82, 0.8), 30)
	var ez: Array = I._fp(vk, 0.0, N - 0.065, true, 0.006)
	I._boxr(k, ez[0], Vector3(0.0045, 0, 0), Vector3(0, 0.011, 0), (ez[1] as Vector3) * 0.0025, Color(0.78, 0.8, 0.78), k.torso_skin(N - 0.065))

	# ---- sırt: kırmızı girdap
	I._spiral_on(k, vk, 0.0, C - 0.07, 0.072, false, 0.0062, 0.006, red)

	# ---- belin arkasında kese (yeleğin altından sarkar, kalçaya oturur)
	var hb: Vector3 = _tws(k, H - 0.04)
	var bc := Vector3(0.035, H - 0.035, hb.z - 0.026)
	I._boxr(k, bc, Vector3(0.052, 0, 0), Vector3(0, 0.034, 0), Vector3(0, 0, -0.02), Color(0.34, 0.28, 0.2), [["Hips", 1.0]])
	I._boxr(k, bc + Vector3(0, 0.026, -0.006), Vector3(0.055, 0, 0), Vector3(0, 0.012, 0), Vector3(0, 0, -0.021), Color(0.39, 0.32, 0.23), [["Hips", 1.0]])


## Sağ uyluk: iki geniş beyaz bant (Iruka ref) + dış yanda koyu kılıf
static func _holster(k, le: Dictionary, ad: Callable, band: Color, body: Color) -> void:
	var sd: String = le["sd"]
	var sg: float = le["sg"]
	var kn: float = le["kn"]
	var s0: float = kn * 0.5
	for i in 2:
		I._ring_on(k, le, s0 + float(i) * 0.05, ad, 0.0125, band.darkened(0.04 * float(i)))
	var s1: float = s0 + 0.05
	var bo := [[sd + "UpperLeg", 1.0]]
	var c0: Vector3 = I._lp(le, s1)
	var rr: float = I._lr(le, s1) + float(ad.call(s1, sg * PI * 0.5))
	var o := Vector3(sg, 0, 0)
	var ce: Vector3 = c0 + o * (rr + 0.019) + Vector3(0, -0.01, 0.01)
	I._boxr(k, ce, Vector3(0, 0, 0.034), Vector3(0, 0.062, 0), o * 0.017, body, bo, 0.24)
	I._boxr(k, ce + Vector3(0, 0.046, 0) + o * 0.004, Vector3(0, 0, 0.037), Vector3(0, 0.018, 0), o * 0.019, body.lightened(0.08), bo, 0.3)
	I._fan(k, ce + Vector3(0, 0.042, 0) + o * 0.024, o, Vector3.UP, 0.0065, Callable(), func(_u, _v): return Color(0.7, 0.71, 0.72), bo, 2, 12)


## Parşömen cebi (Flak Jacket ref): taban yastık, yan yana 3 dik bölme (uçları yassı yuvarlak), üstte bölmelerin ağzını örten
## kapak + iki çıtçıt, ortadan geçen ince kayış
static func _pocket(k, keys: Array, x0: float, x1: float, y0: float, y1: float, col: Color) -> void:
	I._patch(k, keys, x0 - 0.004, x1 + 0.004, y0 - 0.004, y1 - 0.004, true, 0.008, col.darkened(0.08), 0.05)
	var n := 3
	var r: float = absf(x1 - x0) / (n * 2.0) * 0.96
	for i in n:
		var x: float = lerpf(x0, x1, (float(i) + 0.5) / n)
		var pts := []
		for j in 13:
			pts.append(I._fp(keys, x, lerpf(y0 - 0.012, y1 + 0.002, float(j) / 12.0), true, 0.007)[0])
		I._tb(k, pts, func(s, _a): return r * pow(clampf(sin(s * PI) * 3.2, 0.05, 1.0), 0.35), func(_s, a, _p): return I._fs(col, cos(a) * 0.012, 6.0), func(_s, p): return k.torso_skin(p.y), 12)
	# kapak: bölmelerin üstünü örter, alt kenarı hafif kalkık
	I._patch(k, keys, x0 - 0.007, x1 + 0.007, y0 + 0.006, y0 - 0.026, true, 0.009 + r, col.lightened(0.05), 0.18, 12, 6)
	for sx in [0.22, 0.78]:
		var e: Array = I._fp(keys, lerpf(x0, x1, sx), y0 - 0.016, true, 0.0105 + r)
		I._fan(k, e[0], e[1], Vector3.UP, 0.0058, Callable(), func(u, v): return Color(0.62, 0.64, 0.62).darkened(0.3 if sqrt(float(u) * float(u) + float(v) * float(v)) > 0.7 else 0.0), k.torso_skin(y0), 2, 12)
	var ym: float = lerpf(y0, y1, 0.62)
	I._strap(k, keys, [Vector2(x0 + 0.002, ym), Vector2(x1 - 0.002, ym)], true, 0.0075, 0.0075 + r, 0.003, col.lightened(0.07), 8)


## Pantolon (set_el_i._pant düzeni) + arka-üst uylukta kalça payı: a = PI arka
static func _pant(k, le: Dictionary, col: Color, add0: float, bag: float, tuck: float, blouse: float, sv: float, seat: float) -> Callable:
	var kn: float = le["kn"]
	var fo := func(s: float, a: float) -> float:
		var u := 1.0 - smoothstep(tuck - 0.03, tuck + 0.01, s)
		var cr := 0.008 * exp(-pow((s - kn) / 0.04, 2.0)) * sin(a * 3.0 + s * 30.0 + sv)
		var gat := 0.006 * exp(-pow((s - tuck + 0.05) / 0.05, 2.0)) * sin(a * 7.0 + sv)
		return ((0.0045 + bag * 0.14) * I._lf(s, a, sv) * smoothstep(0.02, 0.12, s) + cr + gat) * u
	var ad := func(s: float, a: float) -> float:
		var u := smoothstep(tuck - 0.02, tuck + 0.02, s)
		var v := add0 + bag * exp(-pow((s - kn + 0.1) / 0.24, 2.0)) + blouse * exp(-pow((s - tuck + 0.055) / 0.06, 2.0))
		v += seat * (1.0 - smoothstep(0.04, 0.32, s)) * (0.5 - 0.5 * cos(a)) * (0.5 - 0.5 * cos(a))
		return lerpf(v, 0.003, u) + float(fo.call(s, a))
	I._lt(k, le, ad, func(s, a, ins):
		if ins:
			return col.darkened(0.4)
		return I._fs(col, fo.call(s, a), 15.0).darkened(0.16 if s > tuck else 0.0), 0.0, 1.0, 40, 20)
	return ad
