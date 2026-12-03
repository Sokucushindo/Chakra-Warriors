extends RefCounted
## Elle modellenmiş setler, parti ax (2026-12-02): küçük köylerin jōnin + köy lideri (Kage olmayan) kıyafetleri.
## Yardımcılar parti b'den (kumaş kabuğu, ip, kuşak, sargı, file). Örnek kalite: set_el.gd _shugonin, set_el_b.gd _kusa.
const SE = preload("res://scripts/actors/set_el.gd")
const B = preload("res://scripts/actors/set_el_b.gd")

const DONE := ["set_kusa_jonin", "set_kusa_osa", "set_ame_jonin", "set_ame_osa", "set_taki_jonin", "set_taki_osa", "set_oto_jonin", "set_oto_osa", "set_yu_jonin", "set_yu_osa", "set_shimo_jonin", "set_shimo_osa", "set_tani_jonin", "set_tani_osa"]


static func recipe(k, sid: String) -> void:
	match sid:
		"set_kusa_jonin": _kusa_jonin(k)
		"set_kusa_osa": _kusa_osa(k)
		"set_ame_jonin": _ame_jonin(k)
		"set_ame_osa": _ame_osa(k)
		"set_taki_jonin": _taki_jonin(k)
		"set_taki_osa": _taki_osa(k)
		"set_oto_jonin": _oto_jonin(k)
		"set_oto_osa": _oto_osa(k)
		"set_yu_jonin": _yu_jonin(k)
		"set_yu_osa": _yu_osa(k)
		"set_shimo_jonin": _shimo_jonin(k)
		"set_shimo_osa": _shimo_osa(k)
		"set_tani_jonin": _tani_jonin(k)
		"set_tani_osa": _tani_osa(k)


## Kalın burgulu halat kuşak (Kusa: ref ep 431 Zōsui): belin çevresinde kapalı ip + yanda düğüm + sarkan iki uç
static func _rope_belt(k: SE.El, keys: Array, y: float, r: float, col: Color, side: float, tails: float) -> void:
	var skt := B._sk_t(k)
	var rp := []
	for i in 72:
		var a := TAU * i / 72.0 - PI
		rp.append(B._sp(keys, a, y + 0.006 * sin(a * 2.0), r * 0.9))
	B._cord(k, rp, r, col, skt, true, 0.35, 10)
	var kn := B._sp(keys, side * 1.15, y, r * 1.6)
	B._cord(k, [kn + Vector3(-0.026, 0.02, 0.0), kn + Vector3(0.0, 0.0, 0.014) * signf(kn.z + 0.001), kn + Vector3(0.026, -0.018, 0.0)], r * 1.15, col.darkened(0.06), skt, false, 0.3, 10)
	var skc := B._sk_cloth(k, k.K - 0.05)
	for q in 2:
		var pts := []
		for j in 8:
			var t := float(j) / 7.0
			var p := B._sp(keys, side * (1.12 + q * 0.12) + t * 0.05 * side, y - 0.02 - t * tails, r * 1.3 + 0.012 * t)
			pts.append(p)
		B._cord(k, pts, r * 0.8, col.darkened(0.04 * q), skc, false, 0.3, 8)
		var e: Vector3 = pts[pts.size() - 1]
		B._cord(k, [e, e + Vector3(0, -0.035, 0.004)], r * 1.05, col.lightened(0.05), skc, false, 0.0, 8, 1.0)   # püskül ucu


# ------------------------------------------------------------------ Kusa jōnin (ref anime ep 431: Zōsui — Kusagakure'nin yetkilisi):
# koyu zeytin-gri kimono ceket (önü bindirmeli, kısa etekli), koyu iç giysi, ön kollarda file, belde kalın beyaz halat kuşak
# (sol yanda düğüm, iki sarkan uç), koyu pantolon + baldırda sargı, omuzda koyu dikiş şeridi.
static func _kusa_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var jk := B._hx("4c5340")
	var dk := B._hx("23261f")
	var ms := B._hx("0f120d")
	var ro := B._hx("e8e4d6")
	var wr := B._hx("bdb7a2")
	var N := k.N
	var H := k.H
	var C := k.C
	var skt := B._sk_t(k)
	B._inner(k, B._keys(k, f, 0.008, 0.03), 20, 36, dk)
	B._pelvis(k, f, dk)
	var lp := [[0.0, 0.09], [0.3, 0.085], [0.5, 0.071], [0.7, 0.06], [1.0, 0.047]]
	var ap := [[0.0, 0.064], [0.45, 0.054], [0.6, 0.048], [1.0, 0.041]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.07 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 15.0) + 0.04 * B._gw(t, 0.2, 0.1) * sin(a * 2.0), func(_t, _a, ins, v): return dk.darkened(0.4) if ins else B._sh(dk.lightened(0.05), v, 1.5, 1.0))
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 10.0), func(_t, _a, ins, v): return dk.darkened(0.4) if ins else B._sh(jk.darkened(0.05), v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		var apt := B._arm_path(k, sd)
		var lpt := B._leg_path(k, sd)
		var abn := [sd + "UpperArm", sd + "LowerArm"]
		var lbn := [sd + "UpperLeg", sd + "LowerLeg"]
		B._lattice(k, apt, abn, ap, 0.55, 0.9, 7, 0.75, 0.0019, ms)                 # ön kolda file (ref)
		B._wrap_limb(k, apt, abn, ap, 0.9, 0.985, 0.0105, 0.004, wr)
		B._wrap_limb(k, lpt, lbn, lp, 0.7, 0.99, 0.0155, 0.006, wr)                 # baldır sargısı
		B._wrap_limb(k, apt, abn, ap, 0.1, 0.12, 0.012, 0.0, jk.darkened(0.35), 0.005, 1)   # omuz dikiş şeridi
	# kimono ceket: önü bindirmeli (sağ üstte), kalçanın altına kadar, kısa yırtmaçlı etek
	var hem := H - 0.16
	var keys := B._keys(k, f, 0.022, 0.006, [[H - 0.1, 0.02, 0.018], [hem, 0.05, 0.04]])
	var op := func(y: float) -> float: return lerpf(-0.35, 0.55, smoothstep(C - 0.12, N - 0.02, y))
	var op2 := func(y: float) -> float: return TAU + lerpf(0.2, -0.46, smoothstep(C - 0.12, N - 0.02, y))
	var uf := func(a: float, y: float) -> float:
		return 0.011 * sin(a * 3.0 + y * 8.0) + B._gw(y, H + 0.05, 0.08) * 0.02 * sin(a * 9.0 + 1.0) + B._gw(y, hem + 0.04, 0.05) * 0.015 * sin(a * 7.0)
	var sks := B._sk_cloth(k, hem)
	var up := B._shell(k, keys, {"hem": hem, "a0": op, "a1": op2, "ny": 36, "na": 64, "fold": uf, "col": jk, "lining": jk.darkened(0.45), "skin": sks,
		"uf": func(u: float) -> float: return 0.03 * (1.0 - smoothstep(0.0, 0.2, u))})
	B._collar(k, up, 0.02, 0.007, jk.darkened(0.4), 30, 15)
	B._cord(k, up["rows"][36], 0.006, jk.darkened(0.4), sks)
	# kalın beyaz halat kuşak (ref: Zōsui'nin belinde sol yanda düğümlü)
	_rope_belt(k, keys, H + 0.03, 0.022, ro, 1.0, 0.22)


# ------------------------------------------------------------------ Kusa no Osa (köy lideri; kanonda gösterilmedi: Kusa'nın kıyafet
# dili — zeytin / koyu yeşil, kalın beyaz halat, sade kesim — büyütülmüş tören kıyafeti): beyaz iç kimono (V yaka), dize inen koyu
# yeşil haori (önü açık, geniş kollu), gri çizgili hakama (pileli, geniş paça), püsküllü kalın beyaz halat kuşak, sırtta kabartma
# Kusa arması (zikzak çimen: köyün alın bandı sembolü) yuvarlak madalyon içinde.
static func _kusa_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var ha := B._hx("2f4a2c")
	var hd := ha.darkened(0.4)
	var wh := B._hx("ece8dc")
	var hk := B._hx("5a5d5a")
	var ro := B._hx("efebdf")
	var N := k.N
	var H := k.H
	var C := k.C
	var skt := B._sk_t(k)
	# beyaz iç kimono + V yaka
	var ik := B._keys(k, f, 0.01, 0.02)
	B._inner(k, ik, 22, 40, wh)
	B._v_collar(k, ik, 0.13, 0.012, 0.012, wh.darkened(0.08))
	B._pelvis(k, f, hk)
	# hakama: geniş paça, dikey pileler (bacak tüpü geniş profil + kıvrım)
	var lp := [[0.0, 0.11], [0.3, 0.115], [0.6, 0.12], [0.85, 0.125], [1.0, 0.12]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.05 * sin(a * 8.0) * smoothstep(0.1, 0.5, t) + 0.03 * B._gw(t, 0.5, 0.15) * sin(a * 3.0), func(_t, a, ins, v): return hk.darkened(0.4) if ins else B._sh(hk.darkened(0.08 * float(int(a * 3.0) % 2)), v, 1.8, 1.0))
	# haori kolları: geniş, bileğe doğru açılan
	var ap := [[0.0, 0.075], [0.4, 0.085], [0.7, 0.1], [1.0, 0.11]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.06 * sin(a * 4.0 + t * 6.0) * smoothstep(0.2, 0.8, t), func(_t, _a, ins, v): return hd if ins else B._sh(ha, v, 1.6, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.97, 0.995, 0.012, 0.0, hd, 0.006, 1)   # kol ağzı şeridi
	# haori gövdesi: önü açık, dize iner
	var hem := k.K + 0.02
	var keys := B._keys(k, f, 0.03, 0.01, [[H - 0.12, 0.03, 0.03], [hem, 0.08, 0.07]])
	var sks := B._sk_cloth(k, hem)
	var hf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.012 * sin(a * 3.0 + y * 6.0) + t * t * (0.05 * sin(a * 6.0 + 0.4) + 0.02 * sin(a * 13.0))
	var hr := B._shell(k, keys, {"hem": hem, "a0": 0.42, "a1": TAU - 0.42, "ny": 44, "na": 72, "fold": hf, "col": ha, "lining": hd, "skin": sks})
	B._cord(k, hr["ea"], 0.009, hd, sks)
	B._cord(k, hr["eb"], 0.009, hd, sks)
	B._cord(k, hr["rows"][44], 0.008, hd, sks)
	# sırtta Kusa arması: madalyon + zikzak çimen (alın bandı sembolü ile aynı biçim) — kabartma şeritler
	B._patch(k, keys, PI, C - 0.08, 0.42, 0.085, 0.006, wh.darkened(0.05), skt, 0.0, 16, 14)
	var zz := []
	for i in 7:
		var ang := PI + lerpf(-0.3, 0.3, float(i) / 6.0)
		var yy := C - 0.08 + (0.045 if i % 2 == 1 else -0.045)
		zz.append(B._sp(keys, ang, yy, 0.012))
	k.strip(zz, B._outs_of(zz), 0.008, 0.004, hd, false, skt)
	# püsküllü kalın beyaz halat kuşak (önde düğüm)
	_rope_belt(k, keys, H + 0.04, 0.026, ro, 0.0, 0.3)


# ------------------------------------------------------------------ Ame jōnin (ref anime ep 133/Kakashi Shinden: Amegakure muhafızları —
# uzun gri-yeşil pelerin, boyunda kalın atkı; köyün dinmeyen yağmuru): koyu iç takım, önü açık baldıra inen pelerin (kıvrımlı, astarlı),
# boyunda iki tur bej atkı + sarkan uç, ön kolda ve baldırda sargı.
static func _ame_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var cl := B._hx("5d6658")
	var dk := B._hx("22252a")
	var sc := B._hx("b8aa8a")
	var wr := B._hx("aeb2b4")
	var H := k.H
	var N := k.N
	var skt := B._sk_t(k)
	B._inner(k, B._keys(k, f, 0.008, 0.03), 20, 36, dk)
	B._pelvis(k, f, dk)
	var lp := [[0.0, 0.088], [0.3, 0.083], [0.5, 0.07], [0.7, 0.058], [1.0, 0.046]]
	var ap := [[0.0, 0.062], [0.45, 0.052], [0.6, 0.047], [1.0, 0.04]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.06 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return dk.darkened(0.4) if ins else B._sh(dk.lightened(0.05), v, 1.5, 1.0))
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 10.0), func(_t, _a, ins, v): return dk.darkened(0.4) if ins else B._sh(dk.lightened(0.06), v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.6, 0.97, 0.0105, 0.004, wr)
		B._wrap_limb(k, B._leg_path(k, sd), [sd + "UpperLeg", sd + "LowerLeg"], lp, 0.68, 0.99, 0.0155, 0.006, wr)
	# uzun pelerin: önü açık, baldıra iner
	var hem := k.K - 0.12
	var keys := B._keys(k, f, 0.04, 0.012, [[H - 0.1, 0.035, 0.03], [hem, 0.1, 0.09]])
	var sks := B._sk_cloth(k, hem)
	var cf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.01 * sin(a * 3.0 + y * 6.0) + t * t * (0.06 * sin(a * 5.0 + 0.7) + 0.025 * sin(a * 11.0))
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.3, "a1": TAU - 0.3, "ny": 44, "na": 72, "fold": cf, "col": cl, "lining": cl.darkened(0.45), "skin": sks})
	B._cord(k, cr["rows"][44], 0.007, cl.darkened(0.4), sks)
	B._cord(k, cr["ea"], 0.0075, cl.darkened(0.35), sks)
	B._cord(k, cr["eb"], 0.0075, cl.darkened(0.35), sks)
	# kalın atkı: boyunda iki tur + önde sarkan uç
	for q in 2:
		var rp := []
		for i in 60:
			var a := TAU * i / 60.0 - PI
			rp.append(B._sp(keys, a, N - 0.02 - q * 0.04 - 0.02 * maxf(0.0, cos(a)), 0.02 + q * 0.004))
		B._cord(k, rp, 0.028, sc.darkened(0.06 * q), B._sk_up(k), true, 0.15, 10, 0.7)
	B._tail(k, keys, 0.35, N - 0.08, k.C - 0.22, 0.06, 0.05, 0.006, 0.035, sc, skt)


# ------------------------------------------------------------------ Ame no Osa (köy lideri; kanonda Ame lideri Hanzō: önü çapraz bağcıklı
# açık gri dar giysi — kanon karakter kopyalanmaz, köyün lider dili): açık gri, önü çapraz bağcıklı dar giysi; üstünde dik yakalı, dize inen
# koyu arduvaz palto (önü açık), belde koyu kemer, sırtta kabartma Ame arması (dört dikey çizgi).
static func _ame_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var lg := B._hx("c9ccd0")
	var co := B._hx("2c3138")
	var dk := B._hx("1b1d21")
	var H := k.H
	var N := k.N
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.008, 0.035)
	B._inner(k, ik, 24, 40, lg)
	# çapraz bağcık (önde, göğüsten bele): iki şerit X + düğüm noktaları
	for i in 5:
		var y0 := C + 0.06 - i * 0.065
		var y1 := y0 - 0.065
		for sgn in [-1.0, 1.0]:
			var pa := B._sp(ik, -0.16 * sgn, y0, 0.004)
			var pb := B._sp(ik, 0.16 * sgn, y1, 0.004)
			B._cord(k, [pa, pa.lerp(pb, 0.5) + B._out(pa) * 0.004, pb], 0.0045, dk, skt, false, 0.0, 6)
	B._pelvis(k, f, lg.darkened(0.12))
	var lp := [[0.0, 0.088], [0.3, 0.083], [0.5, 0.07], [0.7, 0.058], [1.0, 0.046]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return lg.darkened(0.5) if ins else B._sh(lg.darkened(0.12), v, 1.5, 1.0))
	var ap := [[0.0, 0.07], [0.45, 0.06], [0.7, 0.056], [1.0, 0.05]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.04 * sin(a * 3.0 + t * 8.0), func(_t, _a, ins, v): return co.darkened(0.3) if ins else B._sh(co, v, 1.5, 1.0))
	# palto: dik yaka, önü açık, dize iner
	var hem := k.K + 0.0
	var keys := B._keys(k, f, 0.034, 0.05, [[H - 0.12, 0.03, 0.03], [hem, 0.07, 0.06]])
	var sks := B._sk_cloth(k, hem)
	var pf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.008 * sin(a * 3.0 + y * 6.0) + t * t * (0.045 * sin(a * 6.0 + 0.3) + 0.02 * sin(a * 13.0))
	var pr := B._shell(k, keys, {"hem": hem, "a0": 0.36, "a1": TAU - 0.36, "ny": 46, "na": 72, "fold": pf, "col": co, "lining": dk, "skin": sks})
	B._cord(k, pr["ea"], 0.008, dk, sks)
	B._cord(k, pr["eb"], 0.008, dk, sks)
	B._cord(k, pr["rows"][46], 0.008, dk, sks)
	# dik yaka (boyunu saran kalın halka, önü açık)
	var ck := []
	for i in 40:
		var a := lerpf(0.5, TAU - 0.5, float(i) / 39.0)
		ck.append(B._sp(keys, a, N + 0.03, 0.012))
	B._cord(k, ck, 0.022, co.darkened(0.15), B._sk_up(k), false, 0.0, 10, 0.5)
	# sırtta Ame arması: dört dikey kabartma çizgi
	for i in 4:
		var ang := PI + lerpf(-0.22, 0.22, float(i) / 3.0)
		var pts := []
		for j in 6:
			pts.append(B._sp(keys, ang, C - 0.02 - j * 0.03, 0.006))
		k.strip(pts, B._outs_of(pts), 0.007, 0.004, lg.darkened(0.25), false, skt)
	B._belt(k, keys, H + 0.04, 0.03, 0.01, dk, 0.0)


# ------------------------------------------------------------------ Taki jōnin (ref refs/taki/Team_Fu.png + Kegon.png: Fū'nun takımındaki
# Taki ninjaları): koyu kömür rengi boğazlı iç giysi; önü açık, kalçaya inen gri-zeytin ceket (dik yaka, göğüste cep kapağı);
# koyu zeytin pantolon, baldırlarda beyaz sargı; üst kolda koyu kol bandı.
static func _taki_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var jk := B._hx("6f7465")
	var jd := jk.darkened(0.35)
	var dk := B._hx("26282a")
	var pn := B._hx("454a3a")
	var wr := B._hx("d9d6cc")
	var H := k.H
	var N := k.N
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.008, 0.035)
	B._inner(k, ik, 20, 36, dk)
	B._pelvis(k, f, pn)
	var lp := [[0.0, 0.088], [0.3, 0.083], [0.5, 0.07], [0.7, 0.058], [1.0, 0.048]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.06 * B._gw(t, 0.42, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return pn.darkened(0.4) if ins else B._sh(pn, v, 1.5, 1.0))
	var ap := [[0.0, 0.066], [0.45, 0.056], [0.7, 0.05], [1.0, 0.045]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 10.0), func(_t, _a, ins, v): return jd if ins else B._sh(jk, v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._leg_path(k, sd), [sd + "UpperLeg", sd + "LowerLeg"], lp, 0.7, 0.99, 0.0155, 0.006, wr)
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.97, 0.995, 0.012, 0.0, jd, 0.006, 1)   # manşet
	B._wrap_limb(k, B._arm_path(k, "Left"), ["LeftUpperArm", "LeftLowerArm"], ap, 0.22, 0.3, 0.02, 0.0, dk, 0.006, 1)   # kol bandı
	# ceket: önü açık, kalçaya iner
	var hem := H - 0.1
	var keys := B._keys(k, f, 0.03, 0.012, [[hem, 0.045, 0.04]])
	var sks := B._sk_cloth(k, hem)
	var cf := func(a: float, y: float) -> float:
		return 0.008 * sin(a * 3.0 + y * 6.0) + 0.012 * sin(a * 7.0) * smoothstep(C, hem, y)
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.34, "a1": TAU - 0.34, "ny": 34, "na": 72, "fold": cf, "col": jk, "lining": jd, "skin": sks})
	B._cord(k, cr["ea"], 0.007, jd, sks)
	B._cord(k, cr["eb"], 0.007, jd, sks)
	B._cord(k, cr["rows"][34], 0.008, jd, sks)
	B._collar(k, cr, 0.022, 0.006, jk.darkened(0.12), 10, 10)
	for sgn in [-1.0, 1.0]:   # göğüs cep kapakları
		B._patch(k, keys, sgn * 0.55, C - 0.01, 0.18, 0.04, 0.006, jd.lightened(0.1), skt, 0.0, 8, 6)
	B._belt(k, keys, H + 0.02, 0.022, 0.008, dk, 0.0)


# ------------------------------------------------------------------ Taki no Osa (köy lideri; ref Shibuki.png: koyu kırmızı kapüşonlu üst,
# açık sarı iç yaka — kanon karakter kopyalanmaz, köyün lider dili): bordo, dize inen haori (önü açık, ensede katlı kapüşon), açık
# sarı-yeşil iç kimono + V yaka, koyu gri dar hakama, turkuaz kuşak, sırtta şelale motifi (üç dökülen su çizgisi).
static func _taki_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var ha := B._hx("7a2622")
	var hd := ha.darkened(0.4)
	var iy := B._hx("d8d6a0")
	var hk := B._hx("3a3c3e")
	var tq := B._hx("2f7a78")
	var H := k.H
	var N := k.N
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.01, 0.02)
	B._inner(k, ik, 22, 40, iy)
	B._v_collar(k, ik, 0.12, 0.012, 0.012, iy.darkened(0.12))
	B._pelvis(k, f, hk)
	var lp := [[0.0, 0.1], [0.3, 0.1], [0.6, 0.095], [0.85, 0.09], [1.0, 0.085]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.04 * sin(a * 8.0) * smoothstep(0.1, 0.5, t) + 0.03 * B._gw(t, 0.5, 0.15) * sin(a * 3.0), func(_t, a, ins, v): return hk.darkened(0.4) if ins else B._sh(hk.darkened(0.06 * float(int(a * 3.0) % 2)), v, 1.8, 1.0))
	var ap := [[0.0, 0.074], [0.4, 0.08], [0.7, 0.09], [1.0, 0.095]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * sin(a * 4.0 + t * 6.0) * smoothstep(0.2, 0.8, t), func(_t, _a, ins, v): return hd if ins else B._sh(ha, v, 1.6, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.97, 0.995, 0.012, 0.0, hd, 0.006, 1)
	var hem := k.K + 0.02
	var keys := B._keys(k, f, 0.03, 0.01, [[H - 0.12, 0.03, 0.03], [hem, 0.07, 0.06]])
	var sks := B._sk_cloth(k, hem)
	var hf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.012 * sin(a * 3.0 + y * 6.0) + t * t * (0.045 * sin(a * 6.0 + 0.4) + 0.02 * sin(a * 13.0))
	var hr := B._shell(k, keys, {"hem": hem, "a0": 0.42, "a1": TAU - 0.42, "ny": 44, "na": 72, "fold": hf, "col": ha, "lining": hd, "skin": sks})
	B._cord(k, hr["ea"], 0.009, hd, sks)
	B._cord(k, hr["eb"], 0.009, hd, sks)
	B._cord(k, hr["rows"][44], 0.008, hd, sks)
	# ensede katlı kapüşon: sırtta yarım ay biçimli kalın kumaş + kenar şeridi
	B._patch(k, keys, PI, N - 0.06, 0.62, 0.07, 0.02, ha.darkened(0.08), B._sk_up(k), 0.01, 16, 10)
	var hood := []
	for i in 30:
		var a := lerpf(PI - 1.0, PI + 1.0, float(i) / 29.0)
		hood.append(B._sp(keys, a, N - 0.12 + 0.05 * cos((a - PI) * 1.5), 0.03))
	B._cord(k, hood, 0.012, hd, B._sk_up(k))
	# turkuaz kuşak
	B._belt(k, keys, H + 0.05, 0.04, 0.012, tq, 0.0)
	# sırtta şelale motifi: üç dikey dökülen su çizgisi (ortadaki uzun)
	for i in 3:
		var ang := PI + (float(i) - 1.0) * 0.16
		var ln := 0.2 if i == 1 else 0.14
		var pts := []
		for j in 7:
			var y := C - 0.02 - j * ln / 6.0
			pts.append(B._sp(keys, ang + 0.02 * sin(j * 1.3), y, 0.008))
		k.strip(pts, B._outs_of(pts), 0.01, 0.004, tq.lightened(0.15), false, skt)


# ------------------------------------------------------------------ Oto jōnin (ref refs/oto/Kabuto_begins_attack.png: Konoha Darbesi'ndeki Oto
# ninjaları): siyah uzun kollu dar iç takım + siyah pantolon; üstünde dize inen, yanları açık gri-leylak önlük (ön ve arka panel),
# belde kahve halat kuşak (iki tur), boyunda gri, koyu benekli kalın atkı.
static func _oto_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var tb := B._hx("9e98a8")
	var td := tb.darkened(0.35)
	var bk := B._hx("1c1b20")
	var rp := B._hx("6a5038")
	var sc := B._hx("8f8c92")
	var H := k.H
	var N := k.N
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.008, 0.03)
	B._inner(k, ik, 20, 36, bk)
	B._pelvis(k, f, bk)
	var lp := [[0.0, 0.086], [0.3, 0.08], [0.5, 0.068], [0.7, 0.056], [1.0, 0.046]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return bk.darkened(0.3) if ins else B._sh(bk.lightened(0.06), v, 1.5, 1.0))
	var ap := [[0.0, 0.06], [0.45, 0.05], [0.7, 0.046], [1.0, 0.042]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.04 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 10.0), func(_t, _a, ins, v): return bk.darkened(0.3) if ins else B._sh(bk.lightened(0.08), v, 1.5, 1.0))
	# önlük: ön ve arka panel (yanlar açık), dize iner
	var hem := k.K + 0.04
	var keys := B._keys(k, f, 0.03, 0.006, [[H - 0.1, 0.025, 0.02], [hem, 0.05, 0.04]])
	var sks := B._sk_cloth(k, hem)
	var pf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.006 * sin(a * 3.0 + y * 6.0) + t * t * 0.03 * sin(a * 7.0 + 0.5)
	for ctr in [0.0, PI]:
		var pr := B._shell(k, keys, {"hem": hem, "a0": ctr - 1.1, "a1": ctr + 1.1, "ny": 36, "na": 36, "fold": pf, "col": tb, "lining": td, "skin": sks})
		B._cord(k, pr["ea"], 0.006, td, sks)
		B._cord(k, pr["eb"], 0.006, td, sks)
		B._cord(k, pr["rows"][36], 0.006, td, sks)
	# halat kuşak (iki tur)
	for q in 2:
		var rp2 := []
		for i in 64:
			var a := TAU * i / 64.0
			rp2.append(B._sp(keys, a, H + 0.06 - q * 0.035, 0.012))
		B._cord(k, rp2, 0.014, rp.darkened(0.08 * q), skt, true, 0.2, 8, 0.85)
	# benekli kalın atkı
	var scp: Array = []
	for q in 2:
		var pts := []
		for i in 60:
			var a := TAU * i / 60.0 - PI
			var p := B._sp(keys, a, N - 0.025 - q * 0.04, 0.02 + q * 0.006)
			pts.append(p)
			scp.append(p)
		B._cord(k, pts, 0.03, sc.darkened(0.05 * q), B._sk_up(k), true, 0.1, 10, 0.75)
	var rr := RandomNumberGenerator.new()
	rr.seed = 77
	for i in 26:   # koyu benekler
		var p0: Vector3 = scp[rr.randi() % scp.size()]
		var o := Vector3(p0.x, 0, p0.z).normalized()
		var c := p0 + o * 0.028 + Vector3(0, rr.randf_range(-0.015, 0.015), 0)
		B._cord(k, [c, c + Vector3(rr.randf_range(-0.01, 0.01), 0.008, rr.randf_range(-0.01, 0.01))], 0.007, B._hx("2a282c"), B._sk_up(k), false, 0.0, 6)


# ------------------------------------------------------------------ Oto no Osa (köy lideri; ref Kabuto_begins_attack.png ortadaki kapüşonlu
# lider pelerini + Ses Dörtlüsü'nün mor burgu ipi — kanon karakter kopyalanmaz): ayak bileğine inen koyu mor-siyah kapüşonlu cüppe
# (önü açık, kapüşon sırtta katlı), açık leylak iç kimono + V yaka, belde kalın mor burgu ip (arkada fiyonk), koyu pantolon.
static func _oto_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var rb := B._hx("2a2230")
	var rl := rb.darkened(0.35)
	var li := B._hx("c4bccf")
	var pu := B._hx("8a72b0")
	var H := k.H
	var N := k.N
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.01, 0.02)
	B._inner(k, ik, 22, 40, li)
	B._v_collar(k, ik, 0.12, 0.012, 0.012, li.darkened(0.15))
	B._pelvis(k, f, rb)
	var lp := [[0.0, 0.09], [0.3, 0.085], [0.6, 0.075], [0.85, 0.065], [1.0, 0.055]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.03 * B._gw(t, 0.45, 0.1) * sin(a * 3.0), func(_t, _a, ins, v): return rl if ins else B._sh(rb.lightened(0.05), v, 1.5, 1.0))
	var ap := [[0.0, 0.072], [0.4, 0.08], [0.7, 0.088], [1.0, 0.094]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * sin(a * 4.0 + t * 6.0) * smoothstep(0.2, 0.8, t), func(_t, _a, ins, v): return rl if ins else B._sh(rb, v, 1.6, 1.0))
	var hem := 0.12
	var keys := B._keys(k, f, 0.03, 0.012, [[H - 0.12, 0.04, 0.03], [k.K, 0.1, 0.09], [hem, 0.14, 0.12]])
	var sks := B._sk_cloth(k, hem)
	var cf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.01 * sin(a * 3.0 + y * 6.0) + t * t * (0.06 * sin(a * 5.0 + 0.4) + 0.025 * sin(a * 11.0))
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.38, "a1": TAU - 0.38, "ny": 52, "na": 72, "fold": cf, "col": rb, "lining": rl, "skin": sks})
	B._cord(k, cr["ea"], 0.008, rl, sks)
	B._cord(k, cr["eb"], 0.008, rl, sks)
	B._cord(k, cr["rows"][52], 0.008, rl, sks)
	# sırtta katlı kapüşon
	B._patch(k, keys, PI, N - 0.07, 0.66, 0.08, 0.024, rb.lightened(0.04), B._sk_up(k), 0.012, 16, 10)
	var hood := []
	for i in 30:
		var a := lerpf(PI - 1.05, PI + 1.05, float(i) / 29.0)
		hood.append(B._sp(keys, a, N - 0.14 + 0.06 * cos((a - PI) * 1.5), 0.034))
	B._cord(k, hood, 0.013, rl, B._sk_up(k))
	# kalın mor burgu ip kuşak + arkada fiyonk
	_rope_belt(k, keys, H + 0.05, 0.03, pu, PI, 0.3)


## Sırtta kaplıca işareti (♨): yarım çanak + üç dalgalı buhar çizgisi (kabartma şerit)
static func _onsen_mark(k: SE.El, keys: Array, cy: float, sz: float, col: Color, skt: Callable) -> void:
	var bowl := []
	for i in 12:
		var t := float(i) / 11.0
		var ang := PI + lerpf(-0.32, 0.32, t) * sz
		bowl.append(B._sp(keys, ang, cy - 0.05 * sz - sin(t * PI) * 0.04 * sz, 0.008))
	k.strip(bowl, B._outs_of(bowl), 0.008 * sz, 0.004, col, false, skt)
	for w in 3:
		var pts := []
		for j in 8:
			var t2 := float(j) / 7.0
			pts.append(B._sp(keys, PI + (float(w) - 1.0) * 0.14 * sz + sin(t2 * TAU) * 0.035 * sz, cy - 0.02 * sz + t2 * 0.12 * sz, 0.008))
		k.strip(pts, B._outs_of(pts), 0.007 * sz, 0.004, col, false, skt)


# ------------------------------------------------------------------ Yu jōnin (kaynak yok: kanonda Yu jōnin görseli yok; köyün işi
# "turist yollarını korumak", kültürü kaplıca — Narutopedia): koyu iç giysi; üstünde uyluğa inen lacivert happi ceket (dirseğe inen
# geniş yen, önü açık, boydan boya beyaz yaka şeridi), kırmızı-beyaz kuşak, sırtında beyaz ♨; gri pantolon, beyaz baldır sargısı.
static func _yu_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var nv := B._hx("26304e")
	var nd := nv.darkened(0.35)
	var dk := B._hx("22242a")
	var pn := B._hx("55575c")
	var wh := B._hx("ece8dc")
	var rd := B._hx("a8322a")
	var H := k.H
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.008, 0.03)
	B._inner(k, ik, 20, 36, dk)
	B._pelvis(k, f, pn)
	var lp := [[0.0, 0.088], [0.3, 0.083], [0.5, 0.07], [0.7, 0.058], [1.0, 0.048]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.42, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return pn.darkened(0.4) if ins else B._sh(pn, v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._leg_path(k, sd), [sd + "UpperLeg", sd + "LowerLeg"], lp, 0.7, 0.99, 0.0155, 0.006, wh)
	var ap := [[0.0, 0.072], [0.3, 0.085], [0.55, 0.095], [0.62, 0.05], [1.0, 0.042]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.06 * sin(a * 3.0 + t * 8.0) * smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(0.55, 0.62, t)), func(t, _a, ins, v): return (nd if ins else B._sh(nv, v, 1.5, 1.0)) if t < 0.6 else B._sh(dk.lightened(0.06), v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.54, 0.58, 0.012, 0.0, wh, 0.006, 1)   # yen ağzı beyaz şerit
	var hem := H - 0.24
	var keys := B._keys(k, f, 0.032, 0.012, [[H - 0.1, 0.04, 0.035], [hem, 0.06, 0.05]])
	var sks := B._sk_cloth(k, hem)
	var cf := func(a: float, y: float) -> float:
		return 0.008 * sin(a * 3.0 + y * 6.0) + 0.02 * sin(a * 6.0) * smoothstep(H, hem, y)
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.3, "a1": TAU - 0.3, "ny": 36, "na": 72, "fold": cf, "col": nv, "lining": nd, "skin": sks})
	B._cord(k, cr["rows"][36], 0.007, nd, sks)
	B._collar(k, cr, 0.026, 0.006, wh, 36, 36)
	B._belt(k, keys, H + 0.04, 0.03, 0.01, rd, 0.0)
	B._belt(k, keys, H + 0.04, 0.008, 0.013, wh, 0.0)
	_onsen_mark(k, keys, k.C - 0.04, 1.0, wh, skt)


# ------------------------------------------------------------------ Yu no Osa (köy lideri; kaynak yok — kaplıca köyünün ağırbaşlı ev sahibi
# dili): beyaz dalga çizgili lacivert yukata (bileğe iner, V yaka), üstünde dize inen kahve-çay rengi haori, koyu kahve obi, sırtta ♨.
static func _yu_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var yk := B._hx("223258")
	var wh := B._hx("e6e2d6")
	var ha := B._hx("6a4a30")
	var hd := ha.darkened(0.4)
	var ob := B._hx("3a2a1e")
	var H := k.H
	var N := k.N
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.01, 0.02)
	B._inner(k, ik, 22, 40, yk)
	B._v_collar(k, ik, 0.13, 0.012, 0.012, wh.darkened(0.1))
	B._pelvis(k, f, yk)
	# yukata eteği: bileğe inen düz tüp (bacaklar geniş profil) + beyaz dalga çizgileri
	var lp := [[0.0, 0.11], [0.3, 0.115], [0.6, 0.12], [0.85, 0.12], [1.0, 0.115]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.03 * sin(a * 6.0) * smoothstep(0.1, 0.5, t), func(t, a, ins, v): return yk.darkened(0.4) if ins else (wh if absf(sin(a * 4.0 + t * 22.0)) > 0.93 else B._sh(yk, v, 1.6, 1.0)))
	var ap := [[0.0, 0.075], [0.4, 0.085], [0.7, 0.1], [1.0, 0.11]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * sin(a * 4.0 + t * 6.0) * smoothstep(0.2, 0.8, t), func(_t, _a, ins, v): return hd if ins else B._sh(ha, v, 1.6, 1.0))
	var hem := k.K + 0.02
	var keys := B._keys(k, f, 0.03, 0.01, [[H - 0.12, 0.03, 0.03], [hem, 0.08, 0.07]])
	var sks := B._sk_cloth(k, hem)
	var hf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.012 * sin(a * 3.0 + y * 6.0) + t * t * (0.05 * sin(a * 6.0 + 0.4) + 0.02 * sin(a * 13.0))
	var hr := B._shell(k, keys, {"hem": hem, "a0": 0.42, "a1": TAU - 0.42, "ny": 44, "na": 72, "fold": hf, "col": ha, "lining": hd, "skin": sks})
	B._cord(k, hr["ea"], 0.009, hd, sks)
	B._cord(k, hr["eb"], 0.009, hd, sks)
	B._cord(k, hr["rows"][44], 0.008, hd, sks)
	B._belt(k, keys, H + 0.05, 0.045, 0.012, ob, 0.0)
	_onsen_mark(k, keys, k.C - 0.06, 1.3, wh, skt)


## Kalın kürk yaka (boyunu saran, kabarık): üç kat halka
static func _fur_collar(k: SE.El, keys: Array, col: Color, rad := 0.03) -> void:
	for q in 3:
		var pts := []
		for i in 56:
			var a := TAU * i / 56.0 - PI
			pts.append(B._sp(keys, a, k.N - 0.02 - q * 0.025, 0.025 + q * 0.01 + 0.006 * sin(a * 11.0 + q)))
		B._cord(k, pts, rad - q * 0.004, col.darkened(0.06 * q), B._sk_up(k), true, 0.0, 10, 0.8)


## Sırtta kırağı kristali (altı kollu: üç çapraz çizgi + uçlarda çatal)
static func _frost_mark(k: SE.El, keys: Array, cy: float, sz: float, col: Color, skt: Callable) -> void:
	for i in 3:
		var ang := PI / 3.0 * i
		var pts := []
		for j in 9:
			var t := (float(j) / 8.0 - 0.5) * 2.0
			pts.append(B._sp(keys, PI + cos(ang) * t * 0.22 * sz, cy + sin(ang) * t * 0.09 * sz, 0.008))
		k.strip(pts, B._outs_of(pts), 0.007 * sz, 0.004, col, false, skt)


# ------------------------------------------------------------------ Shimo jōnin (kaynak yok — soğuk ülkenin ninjası): gri-mavi kapitone
# kalın ceket (kalçaya iner, önü kapalı, yatay dikiş çizgileri), beyaz kürk yaka, koyu kemer; koyu lacivert pantolon, baldıra kadar
# sarılı kalın koyu bez sargı; sırtta beyaz kırağı kristali.
static func _shimo_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var cb := B._hx("5a6a7c")
	var cd := cb.darkened(0.35)
	var dk := B._hx("1e2430")
	var fur := B._hx("e8e6e0")
	var wr := B._hx("3a3e46")
	var H := k.H
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.008, 0.03)
	B._inner(k, ik, 20, 36, dk)
	B._pelvis(k, f, dk)
	var lp := [[0.0, 0.09], [0.3, 0.085], [0.5, 0.072], [0.7, 0.06], [1.0, 0.05]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.42, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return dk.darkened(0.3) if ins else B._sh(dk.lightened(0.08), v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._leg_path(k, sd), [sd + "UpperLeg", sd + "LowerLeg"], lp, 0.62, 0.99, 0.017, 0.008, wr)
	var ap := [[0.0, 0.075], [0.45, 0.066], [0.75, 0.06], [1.0, 0.056]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.03 * sin(t * 40.0) + 0.02 * sin(a * 3.0), func(t, _a, ins, v): return cd if ins else B._sh(cb.darkened(0.12 * float(int(t * 14.0) % 2)), v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.95, 0.995, 0.016, 0.0, fur, 0.008, 1)   # kürk manşet
	var hem := H - 0.14
	var keys := B._keys(k, f, 0.04, 0.012, [[hem, 0.06, 0.05]])
	var sks := B._sk_cloth(k, hem)
	var qf := func(a: float, y: float) -> float:
		return 0.012 * absf(sin(y * 70.0)) + 0.006 * sin(a * 5.0)
	var cr := B._shell(k, keys, {"hem": hem, "closed": true, "ny": 40, "na": 72, "fold": qf, "col": cb, "lining": cd, "skin": sks})
	B._cord(k, cr["rows"][40], 0.01, cd, sks, true)
	B._belt(k, keys, H + 0.05, 0.026, 0.012, dk, 0.0)
	_fur_collar(k, keys, fur)
	_frost_mark(k, keys, C - 0.04, 1.0, fur, skt)


# ------------------------------------------------------------------ Shimo no Osa (kaynak yok): ayak bileğine inen gümüş-beyaz uzun kaftan
# (önü kapalı, kenarı lacivert şeritli), üstünde omuzlara atılmış koyu lacivert kalın pelerin, boynu ve pelerin kenarı beyaz kürk;
# gümüş kuşak; sırtta büyük kırağı kristali.
static func _shimo_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var sv := B._hx("d4dae0")
	var nv := B._hx("1f2c44")
	var nd := nv.darkened(0.35)
	var fur := B._hx("f0eee8")
	var H := k.H
	var N := k.N
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.01, 0.02)
	B._inner(k, ik, 22, 40, sv)
	B._pelvis(k, f, sv)
	var lp := [[0.0, 0.1], [0.3, 0.095], [0.6, 0.085], [0.85, 0.075], [1.0, 0.065]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.03 * sin(a * 6.0) * smoothstep(0.1, 0.5, t), func(_t, _a, ins, v): return nd if ins else B._sh(nv.darkened(0.15), v, 1.6, 1.0))
	var ap := [[0.0, 0.074], [0.4, 0.078], [0.7, 0.082], [1.0, 0.086]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.03 * sin(a * 4.0 + t * 6.0), func(_t, _a, ins, v): return sv.darkened(0.3) if ins else B._sh(sv, v, 1.6, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.94, 0.995, 0.014, 0.0, nv, 0.006, 1)
	var hem := 0.14
	var keys := B._keys(k, f, 0.04, 0.014, [[H - 0.12, 0.04, 0.035], [k.K, 0.1, 0.09], [hem, 0.15, 0.13]])
	var sks := B._sk_cloth(k, hem)
	var cf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.01 * sin(a * 3.0 + y * 6.0) + t * t * (0.06 * sin(a * 5.0 + 0.4) + 0.025 * sin(a * 11.0))
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.5, "a1": TAU - 0.5, "ny": 52, "na": 72, "fold": cf, "col": nv, "lining": nd, "skin": sks})
	B._cord(k, cr["ea"], 0.02, fur, sks)
	B._cord(k, cr["eb"], 0.02, fur, sks)
	B._cord(k, cr["rows"][52], 0.018, fur, sks)
	B._belt(k, ik, H + 0.05, 0.03, 0.01, B._hx("9aa4ae"), 0.0)
	_fur_collar(k, keys, fur, 0.036)
	_frost_mark(k, keys, C - 0.08, 1.5, fur, skt)


## Sırtta nehir işareti (川): üç dikey, hafif kıvrık çizgi (ortadaki kısa)
static func _river_mark(k: SE.El, keys: Array, cy: float, sz: float, col: Color, skt: Callable) -> void:
	for i in 3:
		var pts := []
		var ln := (0.16 if i != 1 else 0.11) * sz
		var top := cy + 0.07 * sz - (0.02 * sz if i == 1 else 0.0)
		for j in 8:
			var t := float(j) / 7.0
			pts.append(B._sp(keys, PI + (float(i) - 1.0) * 0.17 * sz + (0.03 * sz * t if i == 0 else 0.0), top - t * ln, 0.008))
		k.strip(pts, B._outs_of(pts), 0.008 * sz, 0.004, col, false, skt)


# ------------------------------------------------------------------ Tani jōnin (kaynak yok — kanyon ve nehir ülkesi; toz rengi, hareket
# kolaylığı): koyu kahve iç takım; dize inen, yanları yırtmaçlı oker uzun yelek (kolsuz), geniş koyu kırmızı-kahve kuşak, ön kollarda
# ve baldırlarda kahve sargı, boyunda toz atkısı; sırtta 川 nehir işareti.
static func _tani_jonin(k: SE.El) -> void:
	var f := B._fit(k)
	var oc := B._hx("a8834e")
	var od := oc.darkened(0.35)
	var dk := B._hx("3a2a1e")
	var sa := B._hx("6e2e1e")
	var wr := B._hx("6a5038")
	var sc := B._hx("c8b088")
	var H := k.H
	var N := k.N
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.008, 0.03)
	B._inner(k, ik, 20, 36, dk)
	B._pelvis(k, f, dk)
	var lp := [[0.0, 0.088], [0.3, 0.083], [0.5, 0.07], [0.7, 0.058], [1.0, 0.048]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.05 * B._gw(t, 0.42, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return dk.darkened(0.3) if ins else B._sh(dk.lightened(0.06), v, 1.5, 1.0))
	var ap := [[0.0, 0.06], [0.45, 0.05], [0.7, 0.046], [1.0, 0.042]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.04 * B._gw(t, 0.45, 0.1) * sin(a * 3.0 + t * 10.0), func(_t, _a, ins, v): return dk.darkened(0.3) if ins else B._sh(dk.lightened(0.08), v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.58, 0.97, 0.0105, 0.004, wr)
		B._wrap_limb(k, B._leg_path(k, sd), [sd + "UpperLeg", sd + "LowerLeg"], lp, 0.68, 0.99, 0.0155, 0.006, wr)
	var hem := k.K + 0.02
	var keys := B._keys(k, f, 0.03, 0.006, [[H - 0.1, 0.03, 0.025], [hem, 0.06, 0.05]])
	var sks := B._sk_cloth(k, hem)
	var pf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.006 * sin(a * 3.0 + y * 6.0) + t * t * 0.035 * sin(a * 7.0 + 0.5)
	for ctr in [0.0, PI]:   # ön ve arka panel (yanlar yırtmaçlı), önde ortası açık
		var a0: float = ctr - 1.35 if ctr > 0.1 else 0.18
		var a1: float = ctr + 1.35 if ctr > 0.1 else 1.35
		var pr := B._shell(k, keys, {"hem": hem, "a0": a0, "a1": a1, "ny": 36, "na": 30, "fold": pf, "col": oc, "lining": od, "skin": sks})
		B._cord(k, pr["ea"], 0.006, od, sks)
		B._cord(k, pr["eb"], 0.006, od, sks)
		B._cord(k, pr["rows"][36], 0.006, od, sks)
		if ctr < 0.1:
			var pr2 := B._shell(k, keys, {"hem": hem, "a0": -1.35, "a1": -0.18, "ny": 36, "na": 30, "fold": pf, "col": oc, "lining": od, "skin": sks})
			B._cord(k, pr2["ea"], 0.006, od, sks)
			B._cord(k, pr2["eb"], 0.006, od, sks)
			B._cord(k, pr2["rows"][36], 0.006, od, sks)
	B._belt(k, keys, H + 0.05, 0.04, 0.012, sa, 0.0)
	for q in 2:   # toz atkısı
		var pts := []
		for i in 56:
			var a := TAU * i / 56.0 - PI
			pts.append(B._sp(keys, a, N - 0.025 - q * 0.035, 0.016 + q * 0.005))
		B._cord(k, pts, 0.024, sc.darkened(0.05 * q), B._sk_up(k), true, 0.1, 10, 0.75)
	_river_mark(k, keys, C - 0.02, 1.0, sa.darkened(0.1), skt)


# ------------------------------------------------------------------ Tani no Osa (kaynak yok): koyu kahve, ayak bileğine inen ağır
# kaftan (önü açık, oker kenar şeridi), üstünde omuzları saran kalın oker deri pelerin parçası (omuzluk), kırmızı-kahve geniş kuşak;
# sırtta büyük 川.
static func _tani_osa(k: SE.El) -> void:
	var f := B._fit(k)
	var br := B._hx("4a3022")
	var bd := br.darkened(0.35)
	var oc := B._hx("b08a52")
	var sa := B._hx("6e2e1e")
	var dk := B._hx("2a1e16")
	var H := k.H
	var N := k.N
	var C := k.C
	var skt := B._sk_t(k)
	var ik := B._keys(k, f, 0.01, 0.02)
	B._inner(k, ik, 22, 40, dk)
	B._v_collar(k, ik, 0.12, 0.012, 0.012, oc.darkened(0.1))
	B._pelvis(k, f, dk)
	var lp := [[0.0, 0.095], [0.3, 0.09], [0.6, 0.08], [0.85, 0.07], [1.0, 0.06]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.03 * B._gw(t, 0.45, 0.1) * sin(a * 3.0), func(_t, _a, ins, v): return dk if ins else B._sh(dk.lightened(0.06), v, 1.5, 1.0))
	var ap := [[0.0, 0.074], [0.4, 0.08], [0.7, 0.086], [1.0, 0.09]]
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * sin(a * 4.0 + t * 6.0) * smoothstep(0.2, 0.8, t), func(_t, _a, ins, v): return bd if ins else B._sh(br, v, 1.6, 1.0))
	for sd in ["Left", "Right"]:
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, 0.95, 0.995, 0.014, 0.0, oc, 0.006, 1)
	var hem := 0.14
	var keys := B._keys(k, f, 0.035, 0.012, [[H - 0.12, 0.04, 0.035], [k.K, 0.1, 0.09], [hem, 0.14, 0.12]])
	var sks := B._sk_cloth(k, hem)
	var cf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.01 * sin(a * 3.0 + y * 6.0) + t * t * (0.055 * sin(a * 5.0 + 0.4) + 0.02 * sin(a * 11.0))
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.42, "a1": TAU - 0.42, "ny": 52, "na": 72, "fold": cf, "col": br, "lining": bd, "skin": sks})
	B._cord(k, cr["ea"], 0.012, oc, sks)
	B._cord(k, cr["eb"], 0.012, oc, sks)
	B._cord(k, cr["rows"][52], 0.012, oc, sks)
	# deri omuzluk: omuzları saran kalın oker yarım pelerin (göğüs altına iner)
	var sh_hem := C - 0.1
	var skeys := B._keys(k, f, 0.055, 0.02, [[sh_hem, 0.06, 0.05]])
	var spr := B._shell(k, skeys, {"hem": sh_hem, "a0": 0.55, "a1": TAU - 0.55, "ny": 18, "na": 64, "col": oc, "lining": oc.darkened(0.3), "skin": B._sk_up(k)})
	B._cord(k, spr["rows"][18], 0.01, oc.darkened(0.3), B._sk_up(k))
	B._belt(k, keys, H + 0.05, 0.045, 0.012, sa, 0.0)
	_river_mark(k, keys, C - 0.16, 1.4, oc, skt)
