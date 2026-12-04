extends RefCounted
## Elle modellenmiş setler, parti ba (2026-12-05 kullanıcı: "her köy için 10 ar tane köyün temasına uygun köylü kıyafeti"):
## KÖY SİVİL KIYAFETLERİ. Gövde set_el_ay halk giysisi kurucusu (kosode / happi / haori / önlük / sargı), üstüne köyün iklimine ve
## işine göre katmanlar: hasır yağmur pelerini (mino), omuz şalı, kapitone yelek (hanten), kürk yaka, çapraz çanta kayışı,
## kemer çantaları, boyun havlusu (tenugui), sırtta çapraz kol bağı (tasuki). Set verisi core/village_wear.gd.
const SE = preload("res://scripts/actors/set_el.gd")
const B = preload("res://scripts/actors/set_el_b.gd")
const AY = preload("res://scripts/actors/set_el_ay.gd")
const AX = preload("res://scripts/actors/set_el_ax.gd")
const G = preload("res://scripts/actors/set_el_g.gd")
const VW = preload("res://scripts/core/village_wear.gd")

const DONE := []


static func recipe(k, sid: String) -> void:
	var it: Dictionary = VW.SETS.get(sid, {})
	if it.is_empty():
		return
	var o: Dictionary = it["o"]
	AY._civ(k, o)
	var f := B._fit(k)
	# katman sırası içten dışa: yelek -> çanta / kuşak -> havlu -> şal / pelerin -> kayışlar
	var vk := B._keys(k, f, 0.046, 0.016)
	if o.has("vest") or o.has("quilt"):
		_vest(k, vk, B._hx(String(o.get("vest", o.get("quilt", "4a3a30")))), String(o.get("quilt", "")))
	if bool(o.get("open", false)) and o.has("back") and not o.has("haori"):
		_crest(k, B._keys(k, f, 0.03, 0.012), B._hx(String(o["back"])))
	if o.has("pouches"):
		var pc := B._hx(String(o["pouches"]))
		var pk := B._keys(k, f, 0.05, 0.016)
		for sx in [-1.0, 1.0]:
			G._pouch(k, pk, sx * 0.1, k.H - 0.005, 0.028, 0.05, 0.026, pc, pc.darkened(0.25))
	if o.has("fur"):
		AX._fur_collar(k, B._keys(k, f, 0.05, 0.03), B._hx(String(o["fur"])), 0.028)
	if o.has("tenugui"):
		_tenugui(k, B._keys(k, f, 0.04, 0.03), B._hx(String(o["tenugui"])))
	if o.has("shawl"):
		_shawl(k, B._keys(k, f, 0.064, 0.024), B._hx(String(o["shawl"])))
	if o.has("mino"):
		_mino(k, B._keys(k, f, 0.07, 0.026), B._hx(String(o["mino"])))
	if o.has("sash"):
		_sash_strap(k, B._keys(k, f, 0.075, 0.02), B._hx(String(o["sash"])))
	if o.has("tasuki"):
		_tasuki(k, B._keys(k, f, 0.06, 0.02), B._hx(String(o["tasuki"])))


## Önü açık kolsuz yelek; quilt verilmişse kapitone (yatay dikiş kabartmaları + kalın kenar)
static func _vest(k: SE.El, keys: Array, col: Color, quilt: String) -> void:
	var hem := k.H - 0.1
	var sk := B._sk_cloth(k, hem)
	var thick := quilt != ""
	var qc := B._hx(quilt) if thick else col
	var gf := func(a: float, y: float) -> float:
		return 0.006 * sin(a * 5.0 + y * 9.0) + (0.012 * absf(sin((y - hem) * 52.0)) if thick else 0.0)
	var r := B._shell(k, keys, {"hem": hem, "a0": 0.34, "a1": TAU - 0.34, "ny": 34, "na": 60, "fold": gf, "col": col, "lining": col.darkened(0.3), "skin": sk})
	var ed := col.darkened(0.25) if not thick else qc
	B._cord(k, r["ea"], 0.011 if thick else 0.007, ed, sk)
	B._cord(k, r["eb"], 0.011 if thick else 0.007, ed, sk)
	B._cord(k, r["rows"][34], 0.01 if thick else 0.006, ed, sk)
	B._cord(k, r["rows"][0], 0.012 if thick else 0.007, ed, B._sk_up(k))
	if thick:   # dikiş sıraları: kabarık bölmelerin arasındaki çukurlarda koyu iplik
		for j in range(4, 34, 6):
			var row: Array = r["rows"][j]
			B._cord(k, row, 0.0035, col.darkened(0.4), sk)


## Boyun havlusu: ensede dolanan yassı bez, iki ucu göğse sarkar
static func _tenugui(k: SE.El, keys: Array, col: Color) -> void:
	var skt := B._sk_up(k)
	var ring := []
	for i in 40:
		var a := TAU * i / 40.0
		ring.append(B._sp(keys, a, k.N - 0.012 - 0.022 * (0.5 + 0.5 * cos(a)), 0.006))
	B._cord(k, ring, 0.017, col, skt, true, 0.0, 10, 0.55)
	for sd in [-1.0, 1.0]:
		var pts := []
		for j in 9:
			var t := float(j) / 8.0
			pts.append(B._sp(keys, sd * lerpf(0.62, 0.52, t), lerpf(k.N - 0.03, k.C - 0.09, t), 0.014 + 0.004 * t))
		k.strip(pts, B._outs_of(pts), 0.03, 0.006, col.darkened(0.05), false, skt)
		B._cord(k, [pts[8] + Vector3(-0.02, 0, 0), pts[8] + Vector3(0.02, 0, 0)], 0.004, col.darkened(0.25), skt)


## Omuz şalı: boynu sarıp omuzlara dökülen kalın bez; arkada önden daha uzun, önde çapraz kapanır
static func _shawl(k: SE.El, keys: Array, col: Color) -> void:
	var lo_f := k.C - 0.01
	var lo_b := k.C - 0.17
	var hemf := func(a: float) -> float:
		return lerpf(lo_f, lo_b, 0.5 - 0.5 * cos(a)) + 0.012 * sin(a * 7.0)
	var gf := func(a: float, y: float) -> float:
		var t := clampf((k.N - y) / 0.2, 0.0, 1.0)
		return 0.01 + t * (0.035 * absf(sin(a * 6.0 + 0.5)) + 0.01 * sin(a * 15.0))
	var sk := B._sk_up(k)
	var r := B._shell(k, keys, {"top": k.N + 0.02, "hemf": hemf, "a0": 0.12, "a1": TAU - 0.12, "ny": 26, "na": 72, "fold": gf,
		"col": func(a, _y, fv): return B._sh(col, fv * 0.6) if sin(a * 6.0 + 0.5) > -0.6 else col.darkened(0.12), "lining": col.darkened(0.25), "skin": sk})
	B._cord(k, r["rows"][0], 0.014, col.darkened(0.08), sk, true)
	B._cord(k, r["rows"][26], 0.007, col.darkened(0.3), sk)
	# önde çaprazlanan iki kanat
	for sd in [1.0, -1.0]:
		var pts := []
		for j in 10:
			var t := float(j) / 9.0
			pts.append(B._sp(keys, lerpf(sd * 0.55, -sd * 0.18, t), lerpf(k.N - 0.01, k.C - 0.05 - (0.03 if sd > 0.0 else 0.0), t), 0.016 + (0.006 if sd > 0.0 else 0.0)))
		k.strip(pts, B._outs_of(pts, 0.1), 0.05, 0.008, col.darkened(0.04 if sd > 0.0 else 0.1), false, sk)


## Hasır yağmur pelerini (mino): omuzlara oturan kısa yaka katı + sırttan kalçaya inen saçaklı saman katmanları
static func _mino(k: SE.El, keys: Array, col: Color) -> void:
	var sk := B._sk_cloth(k, k.H - 0.18)
	var skt := B._sk_up(k)
	var straw := func(a, y, fv):   # saman lifleri: açıya göre açık-koyu çizgi
		var s := 0.5 + 0.5 * sin(a * 47.0 + sin(a * 13.0) * 2.0)
		return col.darkened(0.25 * s - 0.05 + fv * 2.0)
	# arka saçaklı kat (iki sıra: üst kat alttakinin yarısına biner)
	for layer in 2:
		var top: float = k.N - 0.03 if layer == 0 else k.C - 0.12
		var hem: float = k.C - 0.16 if layer == 0 else k.H - 0.18
		var ext := 0.018 * (1 - layer)
		var hemf := func(a: float) -> float:
			return hem + 0.035 * absf(sin(a * 23.0 + layer)) + 0.012 * sin(a * 61.0)
		var gf := func(a: float, y: float) -> float:
			var t := clampf((top - y) / maxf(0.05, top - hem), 0.0, 1.0)
			return ext + 0.012 + t * (0.03 + 0.016 * absf(sin(a * 31.0)))
		B._shell(k, keys, {"top": top, "hemf": hemf, "a0": PI - 1.75, "a1": PI + 1.75, "ny": 22, "na": 70, "fold": gf, "col": straw, "lining": col.darkened(0.45), "skin": sk if layer == 1 else skt})
	# omuz yakası: boynu çevreleyen kısa saman kat (önü açık), bağ ipi
	var hemf2 := func(a: float) -> float:
		return k.N - 0.12 + 0.025 * absf(sin(a * 19.0)) - 0.03 * (0.5 - 0.5 * cos(a))
	var r := B._shell(k, keys, {"top": k.N + 0.015, "hemf": hemf2, "a0": 0.4, "a1": TAU - 0.4, "ny": 12, "na": 64,
		"fold": func(a: float, y: float) -> float: return 0.03 + clampf((k.N - y) / 0.12, 0.0, 1.0) * 0.05, "col": straw, "lining": col.darkened(0.45), "skin": skt})
	B._cord(k, r["rows"][0], 0.008, col.darkened(0.45), skt, false, 0.3, 8, 0.9)
	B._cord(k, [r["ea"][0], r["ea"][0].lerp(r["eb"][0], 0.5) + Vector3(0, -0.04, 0.02), r["eb"][0]], 0.005, col.darkened(0.5), skt)


## Çapraz çanta kayışı: sol omuzdan sağ kalçaya önde, arkadan geri; kalçada bez torba
static func _sash_strap(k: SE.El, keys: Array, col: Color) -> void:
	var skt := B._sk_up(k)
	var ls: float = k.LS
	var pts := []
	var n := 48
	for i in n + 1:
		var u := float(i) / n
		var a := lerpf(-0.95, PI + 0.95, u) * ls
		var y := lerpf(k.H + 0.02, k.N - 0.035, 1.0 - absf(2.0 * u - 1.0))
		pts.append(B._sp(keys, a, y, 0.004))
	k.strip(pts, B._outs_of(pts), 0.016, 0.005, col, false, skt)
	# bez torba: kayışın ucunda kalça yanında
	var e: Vector3 = pts[0]
	var o := Vector3(e.x, 0.0, e.z).normalized()
	var bag := []
	for j in 7:
		var t := float(j) / 6.0
		var ro := []
		for i in 17:
			var a2 := TAU * i / 16.0
			var rr := 0.05 * sin(PI * clampf(t * 1.1 + 0.05, 0.0, 1.0)) + 0.012
			ro.append(e + o * (0.045 + rr * 0.6 * cos(a2)) + o.cross(Vector3.UP).normalized() * rr * sin(a2) + Vector3.UP * (-0.03 - t * 0.13))
		bag.append(ro)
	k.grid(bag, true, func(i, j, _p): return col.lightened(0.15).darkened(0.12 * float(j % 2)), func(_i, _j, p): return k.cloth_skin(p, k.H - 0.2))


## Sırtta çapraz kol bağı (tasuki): iki omuzdan karşı koltuk altına X
static func _tasuki(k: SE.El, keys: Array, col: Color) -> void:
	var skt := B._sk_up(k)
	for sd in [-1.0, 1.0]:
		var pts := []
		for j in 12:
			var t := float(j) / 11.0
			pts.append(B._sp(keys, PI + sd * lerpf(-1.05, 1.25, t), lerpf(k.N - 0.03, k.C - 0.11, t), 0.004 + 0.003 * sd))
		B._cord(k, pts, 0.0075, col, skt, false, 0.4, 8, 0.85)


## Happi sırt arması: kürek kemikleri arasında büyük çift halka + ortada dolu yuvarlak (köy esnafının işareti)
static func _crest(k: SE.El, keys: Array, col: Color) -> void:
	var skt := B._sk_up(k)
	var cy := k.C - 0.06
	for q in 2:
		var rr := 0.5 - q * 0.14
		var ring := []
		for i in 40:
			var a := TAU * i / 40.0
			ring.append(B._sp(keys, PI + rr * cos(a), cy + rr * 0.21 * sin(a), 0.016))
		B._cord(k, ring, 0.009 - q * 0.002, col, skt, true, 0.0, 8, 0.6)
	B._patch(k, keys, PI, cy, 0.16, 0.035, 0.006, col, skt, 0.014, 10, 8)
