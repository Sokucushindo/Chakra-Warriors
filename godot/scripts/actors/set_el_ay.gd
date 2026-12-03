extends RefCounted
## Elle modellenmiş setler, parti ay (2026-12-02 kullanıcı: "eski sistemden kalma kıyafetleri de yenile: köylülerin vs kıyafetleri,
## eski chūnin kıyafeti, cutscene'de çıkanlar; her şeyi yeni sisteme geçiriyoruz"): SİVİL HALK giysileri. Kaynak: animedeki köylü
## giyimi (Edo dönemi halk giysisi — kosode, obi, momohiki, kyahan, maekake, happi, haori); Konoha / Dalga kasabası sivilleri.
## Renkler set_dye ile kişiye göre boyanır (Outfits.roll): aynı set giyen köylüler aynı renkte değil.
const SE = preload("res://scripts/actors/set_el.gd")
const B = preload("res://scripts/actors/set_el_b.gd")

const DONE := ["set_heimin_m", "set_heimin_f", "set_shonin", "set_hyakusho", "set_rodosha", "set_kodomo", "set_rojin", "set_kizoku"]


static func recipe(k, sid: String) -> void:
	match sid:
		"set_heimin_m": _civ(k, {"top": "4f6178", "col": "d9d2c0", "len": "hip", "obi": "3a3128", "obi_w": 0.022, "pants": "39352f", "wraps": "c8c0aa"})
		"set_heimin_f": _civ(k, {"top": "8a4a5a", "col": "ece4d2", "len": "ankle", "obi": "d9b25a", "obi_w": 0.055, "bow": true, "pants": "8a4a5a"})
		"set_shonin": _civ(k, {"top": "5a5040", "col": "e6dfcc", "len": "knee", "obi": "2e2620", "obi_w": 0.024, "pants": "3a352c", "apron": "2a3550", "haori": "short", "haori_c": "3a3e46"})
		"set_hyakusho": _civ(k, {"top": "6a7458", "col": "c9c0a8", "len": "hip", "obi": "8a7a58", "obi_w": 0.018, "rope": true, "pants": "4a4438", "wraps": "d6cfba", "sleeve": "short"})
		"set_rodosha": _civ(k, {"top": "2f3a5c", "col": "e8e2d2", "len": "hip", "open": true, "obi": "a8322a", "obi_w": 0.026, "pants": "26262a", "inner": "1e1e22", "back": "e8e2d2"})
		"set_kodomo": _civ(k, {"top": "c26a3a", "col": "efe7d6", "len": "hip", "obi": "3a5a8a", "obi_w": 0.02, "pants": "3e4250", "sleeve": "short"})
		"set_rojin": _civ(k, {"top": "4a4440", "col": "cfc8b8", "len": "ankle", "obi": "26221e", "obi_w": 0.03, "pants": "4a4440", "haori": "short", "haori_c": "2a2826"})
		"set_kizoku": _civ(k, {"top": "4a2a5a", "col": "f0e8d6", "len": "ankle", "obi": "c8a050", "obi_w": 0.05, "pants": "4a2a5a", "haori": "long", "haori_c": "1e2436", "back": "c8a050"})


## Ortak halk giysisi kurucusu. o:
##  top/col: giysi + yaka rengi; len: hip / knee / ankle (kosode boyu); open: önü açık happi (altında inner rengi göğüs önlüğü)
##  obi/obi_w: kuşak rengi + yarı genişliği; bow: arkada fiyonk (kadın kimonosu); rope: ip kuşak (çiftçi)
##  pants/wraps: pantolon (momohiki) + baldır sargısı (kyahan); apron: önde bel önlüğü (maekake, tüccar)
##  haori: short / long (önü açık üst giysi) + haori_c; back: sırtta yuvarlak arma (mon); sleeve: short = dirsekte biten sıvalı yen
static func _civ(k: SE.El, o: Dictionary) -> void:
	var f := B._fit(k)
	var tc := B._hx(String(o["top"]))
	var td := tc.darkened(0.38)
	var cc := B._hx(String(o["col"]))
	var oc := B._hx(String(o["obi"]))
	var pc := B._hx(String(o.get("pants", "39352f")))
	var H := k.H
	var C := k.C
	var skt := B._sk_t(k)
	var ln := String(o.get("len", "hip"))
	var hem: float = H - 0.2 if ln == "hip" else (k.K + 0.02 if ln == "knee" else 0.13)
	var open: bool = bool(o.get("open", false))
	# iç: açık happi altında koyu göğüs önlüğü / boğaz, kapalı kosodede aynı renk iç
	var ik := B._keys(k, f, 0.008, 0.03)
	B._inner(k, ik, 20, 36, B._hx(String(o.get("inner", o["top"]))).darkened(0.1 if not open else 0.0))
	B._pelvis(k, f, pc)
	# pantolon (momohiki) — kimono boyu bileğe iniyorsa bacak da aynı renkte (etek altından görünmez)
	var lp := [[0.0, 0.088], [0.3, 0.082], [0.5, 0.068], [0.7, 0.056], [1.0, 0.048]]
	if ln == "ankle":
		lp = [[0.0, 0.1], [0.3, 0.098], [0.6, 0.092], [0.85, 0.086], [1.0, 0.08]]
	B._legs(k, lp, func(t: float, a: float, _s: float) -> float:
		return 0.04 * B._gw(t, 0.42, 0.1) * sin(a * 3.0 + t * 15.0), func(_t, _a, ins, v): return pc.darkened(0.4) if ins else B._sh(pc, v, 1.5, 1.0))
	if o.has("wraps"):
		for sd in ["Left", "Right"]:
			B._wrap_limb(k, B._leg_path(k, sd), [sd + "UpperLeg", sd + "LowerLeg"], lp, 0.7, 0.99, 0.0155, 0.006, B._hx(String(o["wraps"])))
	# kollar: geniş kimono yeni; "short" = dirsekte biten sıvalı yen (ön kol çıplak görünmez: iç giysi kolu)
	var short: bool = String(o.get("sleeve", "")) == "short"
	var ap := [[0.0, 0.072], [0.35, 0.082], [0.55, 0.09], [0.62, 0.05], [1.0, 0.044]] if short else [[0.0, 0.074], [0.4, 0.084], [0.7, 0.096], [1.0, 0.104]]
	var inner_c: Color = B._hx(String(o.get("inner", o["top"]))).darkened(0.12)
	B._arms(k, ap, func(t: float, a: float, _s: float) -> float:
		return 0.05 * sin(a * 4.0 + t * 6.0) * smoothstep(0.2, 0.7, t) * (1.0 - (smoothstep(0.55, 0.62, t) if short else 0.0)), func(t, _a, ins, v): return (td if ins else B._sh(tc, v, 1.6, 1.0)) if (not short or t < 0.6) else B._sh(inner_c, v, 1.5, 1.0))
	for sd in ["Left", "Right"]:
		var t0: float = 0.54 if short else 0.95
		B._wrap_limb(k, B._arm_path(k, sd), [sd + "UpperArm", sd + "LowerArm"], ap, t0, t0 + 0.04, 0.012, 0.0, td, 0.006, 1)   # yen ağzı
	# gövde: kosode (kapalı, V yaka) ya da happi (önü açık, boydan yaka şeridi)
	var keys := B._keys(k, f, 0.03, 0.012, [[H - 0.1, 0.035, 0.03], [hem, 0.05 + (0.06 if ln == "ankle" else 0.0), 0.045 + (0.05 if ln == "ankle" else 0.0)]])
	var sks := B._sk_cloth(k, hem)
	var gf := func(a: float, y: float) -> float:
		var t := clampf((H - y) / maxf(0.05, H - hem), 0.0, 1.0)
		return 0.008 * sin(a * 3.0 + y * 6.0) + t * t * (0.03 * sin(a * 6.0 + 0.4) + 0.012 * sin(a * 13.0))
	var ny := 30 if ln == "hip" else 44
	var cr := B._shell(k, keys, {"hem": hem, "a0": 0.3 if open else 0.06, "a1": TAU - 0.3 if open else TAU - 0.06, "ny": ny, "na": 72, "fold": gf, "col": tc, "lining": td, "skin": sks})
	B._cord(k, cr["rows"][ny], 0.006, td, sks)
	if open:
		B._collar(k, cr, 0.024, 0.006, cc, ny, ny)
	else:
		B._cord(k, cr["ea"], 0.007, td, sks)
		B._cord(k, cr["eb"], 0.007, td, sks)
		_kimono_collar(k, keys, cc)
	# kuşak: obi (geniş / dar) ya da ip; kadın kimonosunda arkada fiyonk
	if bool(o.get("rope", false)):
		var rp := []
		for i in 64:
			var a := TAU * i / 64.0
			rp.append(B._sp(keys, a, H + 0.04, 0.012))
		B._cord(k, rp, 0.011, oc, skt, true, 0.3, 8, 0.9)
	else:
		B._belt(k, keys, H + 0.05, float(o.get("obi_w", 0.025)), 0.012, oc, 0.0)
	if bool(o.get("bow", false)):
		B._patch(k, keys, PI, H + 0.06, 0.34, 0.06, 0.03, oc.darkened(0.06), skt, 0.016, 12, 8)
		B._patch(k, keys, PI, H + 0.06, 0.1, 0.07, 0.04, oc.lightened(0.08), skt, 0.03, 8, 8)
	# tüccar önlüğü (maekake): belden dize, önde
	if o.has("apron"):
		var ac := B._hx(String(o["apron"]))
		var apk := B._keys(k, f, 0.05, 0.0, [[k.K - 0.02, 0.07, 0.06]])
		var apr := B._shell(k, apk, {"top": H + 0.03, "hem": k.K - 0.02, "a0": -0.85, "a1": 0.85, "ny": 18, "na": 20, "col": ac, "lining": ac.darkened(0.3), "skin": B._sk_cloth(k, k.K - 0.02)})
		B._cord(k, apr["rows"][18], 0.005, ac.darkened(0.3), B._sk_cloth(k, k.K - 0.02))
	# haori: önü açık üst giysi (kısa: kalça, uzun: diz)
	if o.has("haori"):
		var hc := B._hx(String(o.get("haori_c", "2a2826")))
		var hh: float = H - 0.12 if String(o["haori"]) == "short" else k.K + 0.04
		var hk := B._keys(k, f, 0.05, 0.016, [[hh, 0.08, 0.07]])
		var hs := B._sk_cloth(k, hh)
		var hr := B._shell(k, hk, {"hem": hh, "a0": 0.5, "a1": TAU - 0.5, "ny": 32, "na": 64, "fold": gf, "col": hc, "lining": hc.darkened(0.3), "skin": hs})
		B._cord(k, hr["ea"], 0.008, hc.darkened(0.3), hs)
		B._cord(k, hr["eb"], 0.008, hc.darkened(0.3), hs)
		B._cord(k, hr["rows"][32], 0.008, hc.darkened(0.3), hs)
		if o.has("back"):   # sırtta mon: daire + iç halka
			var mc := B._hx(String(o["back"]))
			var ring := []
			for i in 24:
				var a := TAU * i / 24.0
				ring.append(B._sp(hk, PI + 0.13 * cos(a), C - 0.02 + 0.05 * sin(a), 0.01))
			B._cord(k, ring, 0.006, mc, skt, true)
			B._patch(k, hk, PI, C - 0.02, 0.06, 0.022, 0.004, mc, skt, 0.012, 8, 6)
	elif o.has("back"):   # happi sırtı: kalın yuvarlak mon
		var mc2 := B._hx(String(o["back"]))
		var ring2 := []
		for i in 24:
			var a2 := TAU * i / 24.0
			ring2.append(B._sp(keys, PI + 0.14 * cos(a2), C - 0.03 + 0.055 * sin(a2), 0.01))
		B._cord(k, ring2, 0.008, mc2, skt, true)


## Kimono yakası (eri): ensede boynu saran yassı şerit, iki yandan önde çaprazlanıp obiye iner (sol yaka üstte, sağın üstünden)
static func _kimono_collar(k: SE.El, keys: Array, col: Color) -> void:
	var skt := B._sk_up(k)
	var top := k.N + 0.005
	var pts := []
	for i in 13:   # ense yayı: sol boyun yanından arkadan sağ boyun yanına
		var a := lerpf(0.95, TAU - 0.95, float(i) / 12.0)
		pts.append(B._sp(keys, a, top - 0.012 * absf(cos(a * 0.5)), 0.012))
	k.strip(pts, B._outs_of(pts, 0.2), 0.016, 0.005, col, false, skt)
	for side in [1.0, -1.0]:   # iki ön yaka: boyun yanından göğüs ortasına çapraz (üstteki sol yaka obiye kadar)
		var lap := []
		var end_y: float = k.H + 0.08 if side > 0.0 else k.C - 0.04
		for j in 10:
			var t := float(j) / 9.0
			var a2: float = lerpf(side * 0.95, -side * 0.12, t)
			lap.append(B._sp(keys, a2, lerpf(top - 0.012, end_y, t), 0.012 + 0.004 * t))
		k.strip(lap, B._outs_of(lap, 0.1), 0.017, 0.005, col.darkened(0.04 if side < 0.0 else 0.0), false, B._sk_t(k))
