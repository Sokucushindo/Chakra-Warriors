extends RefCounted
## Kirigakure konut / iş binaları — elle 3B, 20 YENİ tür (+ boy varyantları), 2026-12-05.
## Kaynak (köyler/Current_Kirigakure.webp, _tmp/kref/kiri_ref.jpg, _tmp/vs/v_kiri_00.jpg anime + renkli manga kareleri):
##  - pembe-gri / leylak / bej TUĞLA silindir kuleler, gövdede yatay derz çizgileri
##  - kat kat yatay yarık pencere sıraları (bazı kulelerde dikey sütun halinde küçük pencereler)
##  - kulelerin tepesinde dışa taşan mavi / mor kiremitli bilezik + üstünde çalı bahçesi; bazılarında kesik koni kiremit "şapka"
##  - perçinli metal kuşak (bir kule), kuleler arası köprü, alçak yuvarlak binaların çatısında renkli kenarlı havuz
##  - sis, göl, iskele; kullanıcının istediği boru + su deposu ayrıntıları
## Yaratıcı ekler (su köyü): kazıklı göl evi, lomboz pencereli balıkçı davulu, fener kulesi, tonozlu atölye, ikiz silo depo,
## dükkânlı kule (noren + tente), avlulu halka konak, hilal apartman.
## Sivri uç YOK. Ön cephe -Z, taban y = 0. Duvar / çatı rengi örnekten (MultiMesh rengi), ayrıntı (pencere, bahçe, boru) kendi renginde.
##
## Şehir planı bölgeleri (village.gd verir): "core" (yüksek kuleler), "res" (konut), "harbor" (göl / iskele), "work" (atölye),
## "farm" (tarla kuşağı). Her tür hangi bölgelerde sık görüldüğünü TYPES'ta taşır.

const KH = preload("res://scripts/world/konoha_b/houses.gd")
const HB = preload("res://scripts/world/kiri_b/harbor.gd")

const DARK := Color(0.16, 0.14, 0.17)        # pencere boşluğu
const GLASS := Color(0.55, 0.72, 0.85)       # MB.WIN_KEY: gece yanan cam
const WOOD := Color(0.44, 0.32, 0.22)
const WOOD_D := Color(0.3, 0.22, 0.16)
const METAL := Color(0.66, 0.69, 0.72)
const METAL_D := Color(0.42, 0.45, 0.5)
const PIPE := Color(0.5, 0.56, 0.58)
const TEAL := Color(0.24, 0.46, 0.46)
const LEAF := [Color(0.24, 0.42, 0.26), Color(0.3, 0.48, 0.28), Color(0.2, 0.36, 0.24), Color(0.34, 0.5, 0.32)]
const SOIL := Color(0.3, 0.26, 0.2)
const POOL := Color(0.62, 0.76, 0.8)
const STONE := Color(0.6, 0.6, 0.6)
const CLOTH := [Color(0.22, 0.4, 0.6), Color(0.26, 0.5, 0.48), Color(0.56, 0.3, 0.4), Color(0.86, 0.86, 0.82), Color(0.36, 0.3, 0.52)]
const W := Color(0.95, 0.95, 0.95)           # tuğla duvar (örnek rengiyle çarpılır)
const WD := Color(0.8, 0.79, 0.8)            # derz / kuşak
const WL := Color(1.0, 1.0, 1.0)
const R := Color(1, 1, 1)                    # kiremit (örnek çatı rengiyle)
const RD := Color(0.78, 0.78, 0.8)           # kiremit sıra çizgisi

## Duvar paletleri (anime: pembe-gri, leylak, bej, soluk gri, gül) / çatı paletleri (mavi, mor, leylak-pembe, deniz yeşili, arduvaz)
const PAL_W := [
	[Color(0.8, 0.72, 0.72), Color(0.84, 0.76, 0.74), Color(0.76, 0.69, 0.7)],
	[Color(0.75, 0.73, 0.79), Color(0.8, 0.78, 0.83), Color(0.72, 0.7, 0.76)],
	[Color(0.84, 0.78, 0.7), Color(0.8, 0.74, 0.67), Color(0.86, 0.81, 0.74)],
	[Color(0.8, 0.8, 0.8), Color(0.84, 0.84, 0.85), Color(0.76, 0.77, 0.78)],
	[Color(0.83, 0.7, 0.68), Color(0.78, 0.66, 0.66), Color(0.85, 0.74, 0.72)],
]
const PAL_R := [
	[Color(0.36, 0.44, 0.74), Color(0.42, 0.5, 0.78), Color(0.5, 0.4, 0.68)],
	[Color(0.5, 0.4, 0.66), Color(0.58, 0.44, 0.68), Color(0.36, 0.44, 0.74)],
	[Color(0.7, 0.46, 0.58), Color(0.62, 0.42, 0.56), Color(0.5, 0.4, 0.66)],
	[Color(0.3, 0.56, 0.55), Color(0.34, 0.5, 0.56), Color(0.36, 0.44, 0.74)],
	[Color(0.45, 0.5, 0.58), Color(0.4, 0.46, 0.56), Color(0.3, 0.56, 0.55)],
]
## Türler: ad, bölgeler (sık görüldüğü), boy sınıfı (0 alçak, 1 orta, 2 yüksek)
const TYPES := [
	["bahce_kule", ["core", "res"], 2], ["bahce_kule_b", ["core"], 2], ["sapka_kule", ["core"], 2], ["sapka_kule_b", ["core", "res"], 1],
	["percin_kule", ["core"], 2], ["sutun_kule", ["core", "res"], 2], ["havuz_davul", ["res", "harbor"], 0], ["kopru_ikiz", ["core"], 2],
	["basamak_kule", ["core", "res"], 2], ["boru_kule", ["work", "core"], 2], ["depo_ev", ["res", "work"], 1], ["kaide_kule", ["core"], 2],
	["hilal_apartman", ["res"], 1], ["oval_kule", ["core", "res"], 2], ["lomboz_davul", ["harbor", "res"], 0], ["kazik_ev", ["harbor", "farm"], 0],
	["tonoz_atolye", ["work", "farm"], 0], ["ikiz_silo", ["work", "farm"], 1], ["dukkan_kule", ["core", "res"], 1], ["yesil_davul", ["res", "farm"], 0],
	["fener_kule", ["harbor"], 1], ["halka_konak", ["res"], 0], ["oval_kule_b", ["res"], 1], ["sutun_kule_b", ["res"], 1],
	["boru_kule_b", ["work"], 1], ["bahce_kule_c", ["res", "harbor"], 1],
]

static var templates: Array = []
static var _mx := Mutex.new()


# ------------------------------------------------------------------ köy girişi
## village.gd yerleştirme sırasında bölge ipucu verir ("core", "res", "harbor", "work", "farm"); boşsa merkeze uzaklıktan
static var zone_hint := ""
static var tall_hint := 0.0
static var sector_hint := -1
static var force_ti := -1   # >= 0: bir sonraki ev bu tür (kazıklı göl evi, fener kulesi, tarla ambarı)


## Builder._house_body kancası (her b.house(..., "kiri", ...) çağrısı): arsaya sığan Kiri türü kur. true = kuruldu
static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var zone := zone_hint
	var sector := sector_hint
	if zone == "":
		var rr := Vector2(x, n).length()
		zone = "core" if rr < 330.0 else ("res" if rr < 760.0 else "farm")
		if String(b.key) != "kiri":
			zone = "res"   # yol kenarı mezraları
	if sector < 0:
		sector = absi(hash(Vector2i(floori(x / 140.0), floori(n / 140.0)))) % 5
	var ti := pick(zone, wdt + 1.5, dep + 1.5, rng, tall_hint + (0.6 if floors >= 4 else 0.0))
	if force_ti >= 0:
		ti = force_ti
		force_ti = -1
	elif String(b.key) == "kiri" and HB.in_lake(x, n, 6.0):
		ti = 15   # göle düşen ev (boşluk doldurma dahil): kazıklı su evi — Kiri'nin su üstü mahallesi
	var t: Dictionary = place(b, ti, x, n, yaw, sector, rng)
	b.last_house = {"w": t["w"], "d": t["d"], "h": t["h"], "cols": []}
	return true


## Bölgeye ve arsaya göre tür seç (yalnız seçim; yerleştirme place()). maxr: arsanın izin verdiği en büyük yarı ölçü
static func pick(zone: String, maxw: float, maxd: float, rng: RandomNumberGenerator, tall_bias := 0.0) -> int:
	ensure()
	var cand: Array = []
	var wsum := 0.0
	for i in templates.size():
		var t: Dictionary = templates[i]
		if float(t["w"]) > maxw or float(t["d"]) > maxd:
			continue
		var ty: Array = TYPES[i]
		var wgt := 0.12
		var zl: Array = ty[1]
		if zone in zl:
			wgt = 3.0 if zl[0] == zone else 1.6
		if int(ty[2]) == 2:
			wgt *= 1.0 + tall_bias
		elif int(ty[2]) == 0:
			wgt *= maxf(0.2, 1.0 - tall_bias * 0.5)
		cand.append([i, wgt])
		wsum += wgt
	if cand.is_empty():
		var best := 1e9
		var bi := 14
		for i in templates.size():
			var ar := float(templates[i]["w"]) * float(templates[i]["d"])
			if ar < best:
				best = ar
				bi = i
		return bi
	var r := rng.randf() * wsum
	for c in cand:
		r -= float(c[1])
		if r <= 0.0:
			return int(c[0])
	return int(cand[cand.size() - 1][0])


## Şablon evi kur (Builder yerel x, n; yaw derece). Duvar / çatı rengi mahalle paletinden (sector 0..4).
static func place(b, ti: int, x: float, n: float, yaw: float, sector: int, rng: RandomNumberGenerator) -> Dictionary:
	ensure()
	var pw: Array = PAL_W[sector % 5]
	var pr: Array = PAL_R[sector % 5]
	var wcol: Color = pw[rng.randi() % pw.size()].darkened(rng.randf_range(0.0, 0.05))
	var rcol: Color = pr[rng.randi() % pr.size()] if rng.randf() < 0.85 else PAL_R[rng.randi() % 5][0]
	var kp = _placer(b)
	var t: Dictionary = templates[ti]
	kp.sadd(b.w(Vector3(x, 0, n)), yaw, wcol, rcol, ti, int(t["dti"]))
	return t


static func _placer(b):
	if b.placer != null and b.placer.has_method("sadd"):
		return b.placer
	var kp = SPlacer.new(b.root, b.key)
	kp.view = b.view_dist
	kp.pack_chance = 0.0
	kp.tpl = templates
	if b.placer != null:
		kp.inner = b.placer
	b.placer = kp
	return kp


static func ensure() -> void:
	if not templates.is_empty():
		return
	_mx.lock()
	if templates.is_empty():
		HouseKit.ensure()
		templates = _make_all()
	_mx.unlock()


# ------------------------------------------------------------------ önizleme (tüm türler, 5'li sıralar)
static func build(b, x: float, n: float, dn: float) -> void:
	var t0 = Time.get_ticks_msec()
	templates.clear()
	ensure()
	var mx := 0
	var tot := 0
	for t in templates:
		mx = maxi(mx, int(t["tris"]))
		tot += int(t["tris"])
	print("BP kiri evleri %d tur, %d ms, ortalama %d en cok %d ucgen" % [templates.size(), Time.get_ticks_msec() - t0, tot / templates.size(), mx])
	var kp = SPlacer.new(b.root, b.key)
	kp.tpl = templates
	var rng = RandomNumberGenerator.new()
	var only := OS.get_environment("KIRI_T")
	var cnt := templates.size()
	for k in cnt:
		if only != "" and str(k) != only:
			continue
		rng.seed = 300 + k
		var s := k % 5
		var lx = x + (k % 6 - 2.5) * 24.0 if only == "" else x
		var ln = n + (k / 6 - 2.0) * 26.0 * -dn if only == "" else n
		kp.sadd(b.w(Vector3(lx, 0, ln)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][rng.randi() % 3], PAL_R[s][rng.randi() % 3], k, int(templates[k]["dti"]))
		print("BP tur %d %s  w %.1f d %.1f h %.1f ucgen %d sekil %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"], templates[k]["shapes"].size()])
	kp.preview_meshes()


# ------------------------------------------------------------------ şablon üretimi
static func _make_all() -> Array:
	var out: Array = []
	for i in TYPES.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 9100 + i * 37
		var T := _new_t(rng)
		var dims: Array = _call(i, T)
		out.append(_conv(T, dims))
	return out


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_bahce_kule(T, 4.6, 30.0)
		1: return _t_bahce_kule(T, 5.6, 22.0)
		2: return _t_sapka_kule(T, 5.0, 34.0)
		3: return _t_sapka_kule(T, 4.2, 18.0)
		4: return _t_percin_kule(T)
		5: return _t_sutun_kule(T, 5.2, 28.0)
		6: return _t_havuz_davul(T)
		7: return _t_kopru_ikiz(T)
		8: return _t_basamak_kule(T)
		9: return _t_boru_kule(T, 4.4, 26.0)
		10: return _t_depo_ev(T)
		11: return _t_kaide_kule(T)
		12: return _t_hilal(T)
		13: return _t_oval_kule(T, 30.0)
		14: return _t_lomboz_davul(T)
		15: return _t_kazik_ev(T)
		16: return _t_tonoz(T)
		17: return _t_ikiz_silo(T)
		18: return _t_dukkan_kule(T)
		19: return _t_yesil_davul(T)
		20: return _t_fener(T)
		21: return _t_halka_konak(T)
		22: return _t_oval_kule(T, 16.0)
		23: return _t_sutun_kule(T, 4.0, 15.0)
		24: return _t_boru_kule(T, 3.8, 14.0)
	return _t_bahce_kule(T, 3.9, 13.0)


static func _new_t(rng: RandomNumberGenerator) -> Dictionary:
	var walls = KH.UMB.new()
	walls.soft = 0.3
	walls.min_big = 1.5
	var roof = KH.UMB.new()
	roof.soft = 0.15
	var det = KH.UMB.new()
	det.soft = 0.06
	det.cheap = true
	det.min_big = 0.9
	return {"w": walls, "r": roof, "d": det, "rng": rng, "solid": [], "cloth": CLOTH[rng.randi() % CLOTH.size()]}


## Şablon sözlüğü (KPlacer biçimi): duvar + çatı parçaları kendi köşelerinden dışbükey çarpışma; ayrıntının katı parçaları ayrıca
static func _conv(T: Dictionary, dims: Array) -> Dictionary:
	var walls = T["w"]
	var roof = T["r"]
	var det = T["d"]
	var shapes: Array = []
	for rg in walls.parts:
		if int(rg[1]) - int(rg[0]) >= 4:
			shapes.append([walls.hull(rg), Transform3D.IDENTITY])
	for rg in roof.parts:
		if int(rg[1]) - int(rg[0]) >= 4:
			shapes.append([roof.hull(rg), Transform3D.IDENTITY])
	for pts in T["solid"]:
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		shapes.append([sh, Transform3D.IDENTITY])
	var tris := 0
	var arrs := {}
	for k in [[walls, "walls"], [roof, "roof"], [det, "detail"]]:
		var mb = k[0]
		tris += mb.idx.size() / 3
		arrs[k[1]] = [mb.verts, mb.normals, mb.colors, mb.idx]
	var w := float(dims[0])
	var d := float(dims[1])
	var h := float(dims[2])
	var dti := 0
	var best := 1e18
	for k in HouseKit.templates.size():
		var o: Dictionary = HouseKit.templates[k]
		var e := absf(float(o["w"]) - w) + absf(float(o["d"]) - d) + absf(float(o["h"]) - h) * 0.6
		if e < best:
			best = e
			dti = k
	return {"arr": arrs, "walls": walls.build(), "roof": roof.build(), "detail": det.build(), "w": w, "d": d, "h": h,
		"roof_top": float(dims[3]) if dims.size() > 3 else h, "shapes": shapes, "cols": [], "arch": 6, "kind": "kiri",
		"floors": maxi(1, roundi(h / 3.6)), "tris": tris, "dti": dti}


# ------------------------------------------------------------------ yardımcılar (şablon uzayı: ön -Z)
## a = 0 ön (-Z), saat yönünde artar: dışa bakan yön
static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, -cos(a))


static func _ry(a: float) -> float:
	return rad_to_deg(PI - a)


## Profil (r, y) dönel yüzey; cols verilirse satır rengi (aynı y'de iki satır = keskin renk geçişi: tuğla derzi)
static func _lathe(mb, c: Vector3, prof: Array, col: Color, seg := 20, sx := 1.0, sz := 1.0, cols := []) -> void:
	var st: int = mb.verts.size()
	var n := prof.size()
	for i in n:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n - 1)]
		var tg := pb - pa
		if tg.length() < 0.0001:
			tg = Vector2(0, 1)
		tg = tg.normalized()
		var nr := Vector2(tg.y, -tg.x)
		var rc: Color = cols[i] if i < cols.size() else col
		for k in seg + 1:
			var a := TAU * k / seg
			mb.verts.append(c + Vector3(sin(a) * p.x * sx, p.y, cos(a) * p.x * sz))
			mb.normals.append(Vector3(sin(a) * nr.x / sx, nr.y, cos(a) * nr.x / sz).normalized())
			mb.colors.append(rc)
			mb.uvs.append(Vector2.ZERO)
	for i in n - 1:
		if (prof[i] as Vector2).distance_to(prof[i + 1]) < 0.0001:
			continue
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	mb.parts.append([st, mb.verts.size()])


static func _tri(mb, i0: int, i1: int, i2: int) -> void:
	var p0: Vector3 = mb.verts[i0]
	var p1: Vector3 = mb.verts[i1]
	var p2: Vector3 = mb.verts[i2]
	var nn: Vector3 = mb.normals[i0] + mb.normals[i1] + mb.normals[i2]
	var cr := (p1 - p0).cross(p2 - p0)
	if cr.length_squared() < 1e-12:
		return
	if cr.dot(nn) > 0.0:
		mb.idx.append_array([i0, i2, i1])
	else:
		mb.idx.append_array([i0, i1, i2])


## Tuğla gövde: r0 (alt) -> r1 (üst) düz / hafif daralan silindir, her `step` m'de bir ince koyu derz kuşağı (keskin renk), kapalı tepe
static func _drum(T: Dictionary, c: Vector3, r0: float, r1: float, y0: float, y1: float, step := 2.4, seg := 20, col := W, sx := 1.0, sz := 1.0, lid := true) -> void:
	seg = mini(seg, 18)
	var prof: Array = []
	var cols: Array = []
	var dark := col * WD
	prof.append(Vector2(r0, y0)); cols.append(col)
	var y := y0 + step
	while y < y1 - 0.6:
		var r := lerpf(r0, r1, (y - y0) / (y1 - y0))
		prof.append(Vector2(r, y - 0.07)); cols.append(col)
		prof.append(Vector2(r, y - 0.07)); cols.append(dark)
		prof.append(Vector2(r + 0.03, y + 0.07)); cols.append(dark)
		prof.append(Vector2(r + 0.03, y + 0.07)); cols.append(col)
		y += step
	prof.append(Vector2(r1, y1)); cols.append(col)
	if lid:
		prof.append(Vector2(r1, y1)); cols.append(col * Color(0.85, 0.85, 0.85))
		prof.append(Vector2(0.0, y1)); cols.append(col * Color(0.85, 0.85, 0.85))
	_lathe(T["w"], c, prof, col, seg, sx, sz, cols)


## Gövde yüzeyinde tek pencere: yatay yarık / dik / kare; glass: gece yanan cam; r: o yükseklikteki yüzey yarıçapı
static func _win(T: Dictionary, c: Vector3, y: float, r: float, a: float, w := 1.3, h := 0.5, glass := false, sx := 1.0, sz := 1.0) -> void:
	var d := _dir(a)
	var p := c + Vector3(d.x * (r * sx + 0.02), y, d.z * (r * sz + 0.02))
	var yy := rad_to_deg(atan2(d.x / sx, d.z / sz))
	T["d"].add("box", p, Vector3(w, h, 0.06), GLASS if glass else DARK, Vector3(0, yy, 0))


## Pencere sıraları: y0..y1 arası her `step` m'de bir sıra, sıra başına cnt pencere (sıra başına yarım adım kaydırmalı), ön kapı payı
static func _win_rows(T: Dictionary, c: Vector3, rfn: Callable, y0: float, y1: float, step: float, cnt: int, w := 1.3, h := 0.5, stagger := true, skip_front := 0.0, glass_every := 0, sx := 1.0, sz := 1.0) -> void:
	var y := y0
	var row := 0
	while y <= y1:
		for k in cnt:
			var a := TAU * (k + (0.5 if stagger and row % 2 == 1 else 0.0)) / cnt
			if skip_front > 0.0 and absf(wrapf(a, -PI, PI)) < skip_front:
				continue
			var gl := glass_every > 0 and (k + row) % glass_every == 0
			_win(T, c, y, float(rfn.call(y)), a, w, h, gl, sx, sz)
		y += step
		row += 1


## Dikey pencere sütunları (ref sol kule: üst üste küçük kare pencereler): açılar listesi
static func _win_cols(T: Dictionary, c: Vector3, rfn: Callable, y0: float, y1: float, step: float, angs: Array, w := 0.7, h := 0.7) -> void:
	for a in angs:
		var y := y0
		while y <= y1:
			_win(T, c, y, float(rfn.call(y)), float(a), w, h)
			y += step


## Dışa taşan kiremitli bilezik (ref: mavi / mor taşkın başlık); üst yüz düz (çatı bahçesi), kenar kiremit sırası çizgili
static func _cap_ring(T: Dictionary, c: Vector3, r: float, y: float, h := 1.5, out := 0.9, seg := 22, ribs := true) -> float:
	var prof := [Vector2(r - 0.05, y - 0.15), Vector2(r + out, y), Vector2(r + out - 0.12, y + h * 0.5), Vector2(r + out - 0.3, y + h),
		Vector2(r + out - 0.55, y + h + 0.06), Vector2(r - 0.25, y + h + 0.06), Vector2(0.0, y + h - 0.05)]
	seg = mini(seg, 18)
	_lathe(T["r"], c, prof, R, seg)
	if ribs:   # kiremit sıra çizgileri (yatay iki çizgi) — ayrıntıda
		for f: float in [0.33, 0.68]:
			var yy := y + h * f
			var rr := r + out - 0.06 - f * 0.28
			T["d"].add("cyl", c + Vector3(0, yy, 0), Vector3(rr * 2.0 + 0.06, 0.07, rr * 2.0 + 0.06), Color(0.32, 0.32, 0.42), Vector3.ZERO, seg)
	return y + h + 0.06


## Kesik koni kiremit şapka (ref üst kuleler): alt ağız dışa taşkın, üstü düz küçük teras
static func _cap_hat(T: Dictionary, c: Vector3, r: float, y: float, h := 3.2, seg := 22) -> float:
	var prof := [Vector2(r - 0.1, y - 0.2), Vector2(r + 1.1, y), Vector2(r + 1.0, y + 0.35), Vector2(r * 0.86, y + h * 0.55),
		Vector2(r * 0.72, y + h), Vector2(r * 0.7, y + h + 0.05), Vector2(0.0, y + h + 0.05)]
	seg = mini(seg, 18)
	_lathe(T["r"], c, prof, R, seg)
	for f: float in [0.2, 0.45, 0.7]:
		var yy := y + 0.35 + (h - 0.35) * f
		var rr := lerpf(r + 1.0, r * 0.72, f) + 0.03
		T["d"].add("cyl", c + Vector3(0, yy, 0), Vector3(rr * 2.0, 0.07, rr * 2.0), Color(0.3, 0.3, 0.4), Vector3.ZERO, seg)
	return y + h + 0.05


## Çatı bahçesi: toprak + gür çalı kümeleri (ref: kule tepelerinden taşan yeşillik)
static func _garden(T: Dictionary, c: Vector3, r: float, y: float, cnt := 6) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	T["d"].add("cyl", c + Vector3(0, y + 0.1, 0), Vector3(r * 2.0 - 0.4, 0.2, r * 2.0 - 0.4), SOIL, Vector3.ZERO, 14)
	for k in cnt:
		var a := TAU * k / cnt + rng.randf_range(-0.3, 0.3)
		var rr := r * rng.randf_range(0.2, 0.62)
		var s := r * rng.randf_range(0.55, 0.8)
		var p := c + Vector3(sin(a) * rr, y + s * 0.3, cos(a) * rr)
		T["d"].add("sphere", p, Vector3(s, s * rng.randf_range(0.7, 1.0), s), LEAF[rng.randi() % LEAF.size()], Vector3(0, rng.randf() * 90.0, 0), 7)
	T["d"].add("sphere", c + Vector3(0, y + r * 0.42, 0), Vector3(r * 0.9, r * 0.75, r * 0.9), LEAF[1], Vector3.ZERO, 9)


## Kemerli kapı (koyu yeşil-mavi kanat + taş kasa); p: duvar yüzeyindeki taban noktası, a: dışa yön
static func _door(T: Dictionary, p: Vector3, a: float, w := 1.5, h := 2.4, with_step := true) -> void:
	var d := _dir(a)
	var ry := _ry(a)
	var q := p + d * 0.04
	T["d"].add("box", q + Vector3(0, (h - w * 0.5) * 0.5, 0), Vector3(w, h - w * 0.5, 0.08), TEAL.darkened(0.3), Vector3(0, ry, 0))
	T["d"].add("cyl", q + Vector3(0, h - w * 0.5, 0), Vector3(w, 0.08, w), TEAL.darkened(0.3), Vector3(90, ry, 0), 12)
	T["d"].add("cyl", q + Vector3(0, h - w * 0.5, 0) - d * 0.02, Vector3(w + 0.4, 0.06, w + 0.4), STONE.lightened(0.15), Vector3(90, ry, 0), 12)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(cos(a), 0, sin(a)) * s * (w * 0.5 + 0.12)
		T["d"].add("box", q + side + Vector3(0, (h - w * 0.5) * 0.5, 0), Vector3(0.24, h - w * 0.5, 0.1), STONE.lightened(0.15), Vector3(0, ry, 0))
	T["d"].add("box", q + Vector3(0, h * 0.42, 0) + d * 0.05, Vector3(0.12, 0.12, 0.08), METAL, Vector3(0, ry, 0))   # tokmak
	if with_step:
		_dsolid(T, p + d * 0.55 + Vector3(0, 0.12, 0), Vector3(w + 0.9, 0.24, 1.1), STONE, ry)


## Dikey boru (kelepçeli) + dirsek; p: dip, h: boy, out: duvardan dışa yön
static func _pipe(T: Dictionary, p: Vector3, h: float, out: Vector3, dia := 0.28) -> void:
	T["d"].add("cyl", p + Vector3(0, h * 0.5, 0), Vector3(dia, h, dia), PIPE, Vector3.ZERO, 6)
	var y := 1.6
	while y < h - 0.5:
		T["d"].add("box", p + Vector3(0, y, 0) - out * 0.12, Vector3(dia + 0.14, 0.1, dia + 0.3), METAL_D, Vector3(0, rad_to_deg(atan2(out.x, -out.z)), 0))
		y += 3.2
	T["d"].add("cyl", p + Vector3(0, h, 0) - out * 0.25, Vector3(dia, 0.55, dia), PIPE, Vector3(90, rad_to_deg(atan2(out.x, -out.z)) + 180.0, 0), 6)


## Su deposu (perçinli silindir + basık kapak + dört ayak + merdiven); p: ayakların oturduğu nokta
static func _tank(T: Dictionary, p: Vector3, r := 1.4, h := 2.2, legs := 1.2) -> void:
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_dsolid(T, p + Vector3(sin(a) * r * 0.7, legs * 0.5, cos(a) * r * 0.7), Vector3(0.22, legs, 0.22), METAL_D)
	T["d"].add("cyl", p + Vector3(0, legs + 0.08, 0), Vector3(r * 2.1, 0.16, r * 2.1), METAL_D, Vector3.ZERO, 10)
	T["d"].add("cyl", p + Vector3(0, legs + h * 0.5 + 0.16, 0), Vector3(r * 2.0, h, r * 2.0), METAL, Vector3.ZERO, 12)
	for f: float in [0.25, 0.75]:
		T["d"].add("cyl", p + Vector3(0, legs + 0.16 + h * f, 0), Vector3(r * 2.0 + 0.08, 0.1, r * 2.0 + 0.08), METAL_D, Vector3.ZERO, 12)
	T["d"].add("cone", p + Vector3(0, legs + h + 0.16 + 0.3, 0), Vector3(r * 2.1, 0.6, r * 2.1), METAL_D, Vector3.ZERO, 12)
	var hp := Vector3(0, legs + 0.16, 0) + p
	T["solid"].append(KH._cyl_pts(hp + Vector3(0, h * 0.5, 0), r, h, 10))


## Ayrıntıdaki katı parça (basamak, ayak, korkuluk): çarpışma görünen kutudan
static func _dsolid(T: Dictionary, p: Vector3, s: Vector3, col: Color, ry := 0.0) -> void:
	T["d"].add("box", p, s, col, Vector3(0, ry, 0))
	var bs := Basis(Vector3.UP, deg_to_rad(ry))
	var hs := s * 0.5
	var pts := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				pts.append(p + bs * Vector3(hs.x * x, hs.y * y, hs.z * z))
	T["solid"].append(pts)


## Katı yumuşak kutu duvar parçası
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W, ry := 0.0) -> void:
	T["w"].add("box", p, s, col, Vector3(0, ry, 0))


## Yuvarlak teras korkuluğu: parçalı alçak duvar (dışbükey parçalar)
static func _parapet_ring(T: Dictionary, c: Vector3, y: float, r: float, h := 0.9, seg := 12, col := WL, gap_a := -1.0) -> void:
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if gap_a >= 0.0 and absf(wrapf(a - gap_a, -PI, PI)) < PI / seg:
			continue
		var d := _dir(a)
		var L := TAU * r / seg + 0.08
		_dsolid(T, c + d * (r - 0.18) + Vector3(0, y + h * 0.5, 0), Vector3(L, h, 0.36), col, _ry(a))


## Perçinli metal kuşak (ref orta kule): gövdeyi saran açık metal bant + perçin sırası
static func _rivet_band(T: Dictionary, c: Vector3, r: float, y: float, h := 1.3, cnt := 16) -> void:
	T["d"].add("cyl", c + Vector3(0, y, 0), Vector3(r * 2.0 + 0.3, h, r * 2.0 + 0.3), METAL, Vector3.ZERO, 22)
	for k in cnt:
		var a := TAU * (k + 0.5) / cnt
		var d := _dir(a)
		T["d"].add("box", c + d * (r + 0.17) + Vector3(0, y, 0), Vector3(0.26, 0.26, 0.08), METAL_D, Vector3(0, _ry(a), 0))


## Balkon (yuvarlak gövdeye yaslı yay döşeme + korkuluk); a: yön, span: yay genişliği (rad)
static func _balcony(T: Dictionary, c: Vector3, r: float, y: float, a: float, span := 0.7, dep := 1.2) -> void:
	var n := 4
	for k in n:
		var aa := a - span * 0.5 + span * (k + 0.5) / n
		var d := _dir(aa)
		var L := (r + dep * 0.5) * span / n + 0.06
		_dsolid(T, c + d * (r + dep * 0.5) + Vector3(0, y, 0), Vector3(L, 0.2, dep), STONE.lightened(0.1), _ry(aa))
		T["d"].add("box", c + d * (r + dep - 0.05) + Vector3(0, y + 0.55, 0), Vector3(L, 0.08, 0.08), METAL_D, Vector3(0, _ry(aa), 0))
		T["d"].add("box", c + d * (r + dep - 0.05) + Vector3(0, y + 0.3, 0), Vector3(0.06, 0.55, 0.06), METAL_D, Vector3(0, _ry(aa), 0))


## Sarkan çamaşır ipi (iki duvar noktası arası) — su köyü sokak dokusu
static func _laundry(T: Dictionary, a: Vector3, e: Vector3) -> void:
	KH._rod(T["d"], a, e, 0.04, WOOD_D, 4)
	var rng: RandomNumberGenerator = T["rng"]
	for k in 3:
		var p := a.lerp(e, (k + 1) / 4.0) - Vector3(0, 0.45, 0)
		T["d"].add("box", p, Vector3(0.6, 0.8, 0.03), CLOTH[rng.randi() % CLOTH.size()], Vector3(0, rad_to_deg(atan2(e.x - a.x, e.z - a.z)) + 90.0, 0))


static func _const_r(r: float) -> Callable:
	return func(_y: float) -> float: return r


# ------------------------------------------------------------------ türler
## 1) Bahçeli kule (ref ön sol): yüksek tuğla silindir, kat kat yarık pencere sırası, mavi kiremit bilezik + taşan çalı bahçesi
static func _t_bahce_kule(T: Dictionary, r: float, H: float) -> Array:
	var c := Vector3.ZERO
	_drum(T, c, r, r - 0.15, 0.0, H, 2.4, 22)
	_win_rows(T, c, _const_r(r - 0.1), 3.2, H - 2.0, 2.4, maxi(5, int(r * 1.5)), 1.5, 0.5, true, 0.35, 5)
	var top := _cap_ring(T, c, r - 0.15, H, 1.5, 0.9)
	_garden(T, c, r - 0.4, top - 0.2, 7)
	_door(T, Vector3(0, 0, -r), 0.0)
	_pipe(T, c + _dir(2.2) * (r + 0.2), H - 0.5, _dir(2.2))
	return [r * 2.0 + 2.0, r * 2.0 + 2.0, H + 1.6, top + r * 0.8]


## 2) Şapkalı kule (ref arka kuleler): kesik koni kiremit şapka, yoğun yatay pencere bantları, tepede küçük teras
static func _t_sapka_kule(T: Dictionary, r: float, H: float) -> Array:
	var c := Vector3.ZERO
	_drum(T, c, r, r, 0.0, H, 1.8, 22)
	_win_rows(T, c, _const_r(r), 3.0, H - 1.8, 1.8, maxi(6, int(r * 1.8)), 1.7, 0.42, false, 0.3, 7)
	var top := _cap_hat(T, c, r, H, 3.4)
	_parapet_ring(T, c, top, r * 0.7, 0.6, 10, WL)
	_door(T, Vector3(0, 0, -r), 0.0)
	return [r * 2.0 + 2.4, r * 2.0 + 2.4, H + 3.4, top + 0.6]


## 3) Perçinli kule (ref orta): üst kısımda perçinli metal kuşak, mor bilezik + bahçe, ön yüzde yarım yuvarlak giriş sundurması
static func _t_percin_kule(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	var r := 5.4
	var H := 26.0
	_drum(T, c, r, r, 0.0, H, 2.2, 24)
	_win_rows(T, c, _const_r(r), 2.8, H - 4.5, 2.2, 7, 1.8, 0.55, true, 0.4, 6)
	_rivet_band(T, c, r, H - 2.2, 1.3, 18)
	var top := _cap_ring(T, c, r, H, 1.6, 0.8)
	_garden(T, c, r - 0.4, top - 0.2, 7)
	_blk(T, Vector3(0, 1.6, -r - 0.6), Vector3(3.6, 3.2, 2.4), W)
	T["r"].add("halfcyl", Vector3(0, 3.2, -r - 0.6), Vector3(2.8, 2.0, 4.0), R, Vector3(0, 90, 0), 10)
	_door(T, Vector3(0, 0, -r - 1.8), 0.0, 1.6, 2.5)
	_tank(T, c + Vector3(r * 0.35, top - 0.1, r * 0.3), 1.0, 1.6, 0.6)
	return [r * 2.0 + 1.8, r * 2.0 + 3.2, H + 1.7, top + 2.5]


## 4) Sütun pencereli kule (ref en sol): pencereler dikey sütun halinde üst üste, geniş taşkın başlık, kapı yanında boru
static func _t_sutun_kule(T: Dictionary, r: float, H: float) -> Array:
	var c := Vector3.ZERO
	_drum(T, c, r, r - 0.1, 0.0, H, 1.5, 22)
	var angs: Array = []
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		angs.append(a)
	_win_cols(T, c, _const_r(r - 0.05), 3.5, H - 2.0, 2.6, angs, 0.75, 0.8)
	var top := _cap_ring(T, c, r - 0.1, H, 1.2, 1.1)
	_garden(T, c, r - 0.5, top - 0.2, 6)
	_door(T, Vector3(0, 0, -r), 0.0)
	_pipe(T, c + _dir(0.55) * (r + 0.18), H * 0.6, _dir(0.55))
	return [r * 2.0 + 2.4, r * 2.0 + 2.4, H + 1.3, top + r * 0.8]


## 5) Havuzlu davul (ref sağ alt): alçak geniş tuğla davul, üstte renkli kalın kenar ve içinde su havuzu, kuşakta kare pencereler
static func _t_havuz_davul(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	var r := 6.4
	_drum(T, c, r, r, 0.0, 4.4, 1.1, 26)
	_win_rows(T, c, _const_r(r), 2.6, 2.6, 2.0, 9, 0.9, 0.8, false, 0.3)
	# kalın renkli kenar (çatı rengi) + iç havuz
	var prof := [Vector2(r - 0.1, 4.3), Vector2(r + 0.6, 4.45), Vector2(r + 0.65, 5.7), Vector2(r + 0.2, 6.0), Vector2(r - 0.8, 6.0), Vector2(r - 0.9, 5.4), Vector2(0.0, 5.4)]
	_lathe(T["r"], c, prof, R, 26)
	T["d"].add("cyl", c + Vector3(0, 5.55, 0), Vector3((r - 0.9) * 2.0, 0.1, (r - 0.9) * 2.0), POOL, Vector3.ZERO, 22)
	_door(T, Vector3(0, 0, -r), 0.0)
	_dsolid(T, Vector3(r * 0.7, 2.0, -r * 0.75), Vector3(0.1, 4.0, 0.1), METAL_D)
	for k in 9:   # çatıya çıkan dış merdiven (sağ arka)
		var a := 1.8 + k * 0.14
		var d := _dir(a)
		_dsolid(T, c + d * (r + 0.55) + Vector3(0, 0.3 + k * 0.6, 0), Vector3(1.1, 0.22, 1.0), STONE.lightened(0.08), _ry(a))
	return [r * 2.0 + 2.6, r * 2.0 + 2.6, 6.0, 6.2]


## 6) Köprülü ikiz kule: biri yüksek biri alçak iki silindir, aralarında kapalı köprü (ref: kule-Mizukage köprüsü)
static func _t_kopru_ikiz(T: Dictionary) -> Array:
	var ca := Vector3(-4.6, 0, 0.4)
	var cb := Vector3(5.0, 0, -0.4)
	_drum(T, ca, 3.8, 3.7, 0.0, 26.0, 2.0, 20)
	_drum(T, cb, 3.4, 3.3, 0.0, 18.0, 2.0, 20)
	_win_rows(T, ca, _const_r(3.75), 3.0, 24.0, 2.0, 5, 1.2, 0.45, true, 0.0, 6)
	_win_rows(T, cb, _const_r(3.35), 3.0, 16.0, 2.0, 5, 1.2, 0.45, true, 0.0, 6)
	var ta := _cap_ring(T, ca, 3.7, 26.0, 1.3, 0.8)
	var tb := _cap_hat(T, cb, 3.3, 18.0, 2.6)
	_garden(T, ca, 3.3, ta - 0.2, 5)
	# kapalı köprü (y 14): kutu gövde + yarık pencereler + kiremit sırtı
	_blk(T, Vector3(0.2, 14.6, 0), Vector3(3.2, 2.4, 1.8), W)
	T["r"].add("halfcyl", Vector3(0.2, 15.8, 0), Vector3(3.6, 1.4, 2.2), R, Vector3(0, 0, 0), 8)
	for s: float in [-1.0, 1.0]:
		T["d"].add("box", Vector3(0.2, 14.8, s * 0.93), Vector3(2.2, 0.5, 0.06), DARK)
	_door(T, ca + Vector3(0, 0, -3.8), 0.0)
	_door(T, cb + Vector3(0, 0, -3.4), 0.0)
	return [17.6, 8.8, 26.0, tb + 0.5]


## 7) Basamaklı kule: üç kademe daralan davul, her kademenin üstü bahçe terası + korkuluk
static func _t_basamak_kule(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	var rs := [6.0, 4.6, 3.3]
	var hs := [9.0, 8.0, 8.0]
	var y := 0.0
	for k in 3:
		var r: float = rs[k]
		var h: float = hs[k]
		_drum(T, c, r, r, y, y + h, 2.2, 22)
		_win_rows(T, c, _const_r(r), y + 2.4, y + h - 1.6, 2.2, maxi(5, int(r * 1.4)), 1.3, 0.5, true, 0.3 if k == 0 else 0.0, 6)
		var top := _cap_ring(T, c, r, y + h, 0.8, 0.5, 22, false)
		if k < 2:
			var rn: float = rs[k + 1]
			for j in 5:   # kademe terasında saksı çalılar (ara halka)
				var a := TAU * (j + 0.3) / 5.0
				T["d"].add("sphere", c + _dir(a) * ((r + rn) * 0.5) + Vector3(0, top + 0.45, 0), Vector3(1.4, 1.0, 1.4), LEAF[j % 4], Vector3.ZERO, 8)
			_parapet_ring(T, c, top, r + 0.3, 0.7, 14, WL)
		else:
			_garden(T, c, r - 0.2, top - 0.2, 5)
		y += h + 0.8
	_door(T, Vector3(0, 0, -6.0), 0.0)
	return [14.2, 14.2, y, y + 2.6]


## 8) Borulu kule: gövdeyi dolaşan dış borular, tepede büyük su deposu, yanda dış merdiven kafesi (kullanıcı: boru + su tankı)
static func _t_boru_kule(T: Dictionary, r: float, H: float) -> Array:
	var c := Vector3.ZERO
	_drum(T, c, r, r, 0.0, H, 2.0, 20)
	_win_rows(T, c, _const_r(r), 3.0, H - 1.6, 2.0, 6, 1.2, 0.5, true, 0.3, 5)
	for a: float in [1.0, 2.6, -1.9]:
		var d := _dir(a)
		_pipe(T, c + d * (r + 0.22), H + 0.6, d, 0.34)
	# yatay boru kuşağı (iki boru arası)
	for y: float in [H * 0.35, H * 0.7]:
		T["d"].add("cyl", c + Vector3(0, y, 0), Vector3(r * 2.0 + 0.8, 0.26, r * 2.0 + 0.8), PIPE, Vector3.ZERO, 16)
	var top := _cap_ring(T, c, r, H, 0.9, 0.5, 20, false)
	_parapet_ring(T, c, top, r + 0.2, 0.8, 12, WL)
	_tank(T, c + Vector3(0, top, 0), r * 0.55, 2.6, 1.4)
	_door(T, Vector3(0, 0, -r), 0.0)
	return [r * 2.0 + 1.6, r * 2.0 + 1.6, H + 1.0, top + 4.6]


## 9) Depolu ev: orta boy kare-yuvarlak köşeli tuğla blok, düz çatıda ayaklı büyük su deposu, yan duvarda boru, çamaşır ipi
static func _t_depo_ev(T: Dictionary) -> Array:
	T["w"].soft = 1.4
	_blk(T, Vector3(0, 4.5, 0), Vector3(9.6, 9.0, 8.4))
	T["w"].soft = 0.3
	for y: float in [3.0, 6.0]:
		_blk(T, Vector3(0, y, 0), Vector3(9.8, 0.16, 8.6), WD)
	for f in 3:
		for x: float in [-3.0, 0.0, 3.0]:
			if f == 0 and absf(x) < 0.1:
				continue
			T["d"].add("box", Vector3(x, 1.7 + f * 3.0, -4.24), Vector3(1.5, 0.55, 0.06), DARK if (f + int(x)) % 2 == 0 else GLASS)
			T["d"].add("box", Vector3(x, 1.7 + f * 3.0, 4.24), Vector3(1.5, 0.55, 0.06), DARK)
		for z: float in [-2.0, 2.0]:
			for s: float in [-1.0, 1.0]:
				T["d"].add("box", Vector3(s * 4.84, 1.7 + f * 3.0, z), Vector3(0.06, 0.55, 1.4), DARK)
	T["r"].add("box", Vector3(0, 9.15, 0), Vector3(10.2, 0.4, 9.0), R)
	_parapet_ring(T, Vector3(0, 0, 0), 9.3, 4.6, 0.7, 10, WL)
	_tank(T, Vector3(1.4, 9.35, 0.8), 1.7, 2.6, 1.6)
	_pipe(T, Vector3(4.95, 0, 2.6), 10.5, Vector3(1, 0, 0))
	_door(T, Vector3(0, 0, -4.2), 0.0)
	_laundry(T, Vector3(-4.8, 4.6, -4.3), Vector3(-1.2, 4.9, -4.3))
	return [10.6, 9.6, 9.5, 15.0]


## 10) Kaideli kule (ref Mizukage çevresi): kare tuğla kaide (kemerli tünel girişi) üstünde silindir kule + bilezik bahçe
static func _t_kaide_kule(T: Dictionary) -> Array:
	T["w"].soft = 0.6
	_blk(T, Vector3(0, 3.0, 0), Vector3(12.0, 6.0, 11.0))
	T["w"].soft = 0.3
	_blk(T, Vector3(0, 6.1, 0), Vector3(12.4, 0.3, 11.4), WD)
	for y: float in [1.5, 3.0, 4.5]:
		T["d"].add("box", Vector3(0, y, -5.52), Vector3(11.6, 0.05, 0.05), Color(0.6, 0.56, 0.56))
	# kemerli giriş (koyu tünel ağzı + taş kemer)
	T["d"].add("box", Vector3(0, 1.4, -5.52), Vector3(3.0, 2.8, 0.08), DARK)
	T["d"].add("cyl", Vector3(0, 2.8, -5.52), Vector3(3.0, 0.08, 3.0), DARK, Vector3(90, 0, 0), 14)
	T["d"].add("cyl", Vector3(0, 2.8, -5.56), Vector3(3.8, 0.06, 3.8), STONE.lightened(0.12), Vector3(90, 0, 0), 14)
	var c := Vector3(0, 6.2, 0.5)
	var r := 4.4
	_drum(T, c, r, r, 0.0, 20.0, 2.0, 22)
	_win_rows(T, c, _const_r(r), 2.4, 18.4, 2.0, 6, 1.3, 0.5, true, 0.0, 6)
	var top := _cap_ring(T, c, r, 20.0, 1.4, 0.9)
	_garden(T, c, r - 0.3, top - 0.2, 6)
	_parapet_ring(T, Vector3(0, 0, 0), 6.25, 5.6, 0.8, 14, WL, PI)
	return [12.4, 11.4, 26.2 + 1.4, 26.2 + top + 3.5]


## 11) Hilal apartman: yay biçimli tuğla blok (dışbükey yüz ön), kat kat uzun yarık pencereler, önde dış koridor balkonları
static func _t_hilal(T: Dictionary) -> Array:
	var Rr := 14.0
	var span := 1.0   # rad
	var cz := Rr - 2.0
	var n := 6
	var H := 13.0
	for k in n:
		var a0 := PI - span * 0.5 + span * k / n
		var am := a0 + span * 0.5 / n
		var d := _dir(am)
		var mid := Vector3(0, 0, cz) + d * (Rr - 2.4)
		var L := Rr * span / n + 0.12
		_blk(T, mid + Vector3(0, H * 0.5, 0), Vector3(L, H, 4.8), W, _ry(am))
		for f in 4:
			var wp := Vector3(0, 0, cz) + d * (Rr + 0.02) + Vector3(0, 2.0 + f * 3.0, 0)
			T["d"].add("box", wp, Vector3(L * 0.6, 0.55, 0.06), DARK if (k + f) % 3 != 0 else GLASS, Vector3(0, _ry(am), 0))
			if f > 0:   # dış koridor
				_dsolid(T, Vector3(0, 0, cz) + d * (Rr + 0.6) + Vector3(0, 0.6 + f * 3.0, 0), Vector3(L, 0.18, 1.2), STONE.lightened(0.1), _ry(am))
				T["d"].add("box", Vector3(0, 0, cz) + d * (Rr + 1.15) + Vector3(0, 1.15 + f * 3.0, 0), Vector3(L, 0.1, 0.08), METAL_D, Vector3(0, _ry(am), 0))
		T["r"].add("box", mid + Vector3(0, H + 0.25, 0), Vector3(L + 0.2, 0.5, 5.4), R, Vector3(0, _ry(am), 0))
		for b2: float in [3.0, 6.0, 9.0]:
			T["d"].add("box", Vector3(0, 0, cz) + d * (Rr + 0.03) + Vector3(0, b2 + 0.1, 0), Vector3(L, 0.1, 0.06), Color(0.62, 0.58, 0.6), Vector3(0, _ry(am), 0))
	_door(T, Vector3(0, 0, cz - Rr), 0.0)
	# merdiven kulesi (bir uçta silindir)
	var ce := Vector3(0, 0, cz) + _dir(PI + span * 0.5 + 0.02) * (Rr - 2.4)
	_drum(T, ce, 2.0, 2.0, 0.0, H + 2.0, 2.0, 16)
	_cap_hat(T, ce, 2.0, H + 2.0, 1.6, 16)
	return [Rr * 2.0 * sin(span * 0.5) + 6.0, 7.5, H, H + 3.8]


## 12) Oval kule: elips kesitli tuğla kule, bantlı pencere şeritleri, iki uçta dikey cam şerit, kubbe çatı
static func _t_oval_kule(T: Dictionary, H: float) -> Array:
	var c := Vector3.ZERO
	var r := 4.0
	var sx := 1.45
	_drum(T, c, r, r, 0.0, H, 3.0, 22, W, sx, 1.0)
	var y := 2.6
	while y < H - 1.5:   # sürekli bant pencere: yüzeye oturan kısa parçalar
		for k in 12:
			var a := TAU * (k + 0.5) / 12.0
			if y < 3.0 and absf(wrapf(a, -PI, PI)) < 0.4:
				continue
			_win(T, c, y, r, a, 1.5, 0.7, (k % 4) == 0, sx, 1.0)
		T["d"].add("cyl", c + Vector3(0, y - 0.75, 0), Vector3(r * 2.0 * sx + 0.3, 0.14, r * 2.0 + 0.3), Color(0.72, 0.7, 0.72), Vector3.ZERO, 20)
		y += 3.0
	var prof := [Vector2(r + 0.4, H - 0.1), Vector2(r + 0.5, H + 0.4), Vector2(r * 0.8, H + 2.0), Vector2(r * 0.4, H + 2.8), Vector2(0.0, H + 3.0)]
	_lathe(T["r"], c, prof, R, 20, sx, 1.0)
	_door(T, Vector3(0, 0, -r), 0.0)
	return [r * 2.0 * sx + 1.2, r * 2.0 + 1.2, H, H + 3.0]


## 13) Lombozlu balıkçı davulu: alçak davul, yuvarlak lomboz pencereler, basık kubbe, gemi havalandırma borusu, kapı önünde ağ + fıçı
static func _t_lomboz_davul(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	var r := 4.4
	_drum(T, c, r, r, 0.0, 3.8, 1.2, 22)
	for k in 7:
		var a := TAU * (k + 0.5) / 7.0
		if absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		var d := _dir(a)
		T["d"].add("cyl", c + d * (r + 0.02) + Vector3(0, 2.1, 0), Vector3(0.85, 0.08, 0.85), GLASS, Vector3(90, _ry(a), 0), 10)
		T["d"].add("cyl", c + d * (r + 0.01) + Vector3(0, 2.1, 0), Vector3(1.15, 0.06, 1.15), METAL, Vector3(90, _ry(a), 0), 10)
	T["r"].add("cyl", c + Vector3(0, 3.9, 0), Vector3(r * 2.0 + 0.8, 0.3, r * 2.0 + 0.8), R, Vector3.ZERO, 22)
	T["r"].add("hemi", c + Vector3(0, 4.0, 0), Vector3(r * 2.0 + 0.2, 3.2, r * 2.0 + 0.2), R, Vector3.ZERO, 20)
	# havalandırma borusu (kıvrık ağız)
	T["d"].add("cyl", Vector3(1.6, 5.6, 1.4), Vector3(0.5, 1.6, 0.5), METAL, Vector3.ZERO, 8)
	T["d"].add("cyl", Vector3(1.6, 6.5, 1.15), Vector3(0.75, 0.6, 0.75), METAL_D, Vector3(55, 0, 0), 8)
	_door(T, Vector3(0, 0, -r), 0.0, 1.3, 2.2)
	# ağ askısı + fıçılar
	for x: float in [-2.6, -1.4]:
		T["d"].add("cyl", Vector3(x, 0.55, -4.6), Vector3(0.8, 1.1, 0.8), WOOD, Vector3.ZERO, 8)
	KH._rod(T["d"], Vector3(2.0, 0.0, -4.9), Vector3(2.0, 2.2, -4.9), 0.12, WOOD_D)
	KH._rod(T["d"], Vector3(3.6, 0.0, -4.0), Vector3(3.6, 2.2, -4.0), 0.12, WOOD_D)
	T["d"].add("box", Vector3(2.8, 1.5, -4.45), Vector3(1.7, 1.3, 0.04), Color(0.5, 0.52, 0.42), Vector3(0, -30, 0))
	return [r * 2.0 + 1.6, r * 2.0 + 2.4, 5.6, 6.6]


## 14) Kazıklı göl evi: kalın kazıklar üstünde ahşap güverte, üzerinde küçük tuğla davul + basık kiremit külah, merdiven, tekne direği
static func _t_kazik_ev(T: Dictionary) -> Array:
	var deck := 2.4
	for x: float in [-3.6, 0.0, 3.6]:
		for z: float in [-3.2, 0.0, 3.2]:
			_dsolid(T, Vector3(x, deck * 0.5 - 0.2, z), Vector3(0.45, deck + 0.4, 0.45), WOOD_D)
	_dsolid(T, Vector3(0, deck + 0.15, 0), Vector3(8.6, 0.3, 7.8), WOOD)
	for k in 9:   # güverte tahta derzleri
		T["d"].add("box", Vector3(-3.8 + k * 0.95, deck + 0.31, 0), Vector3(0.05, 0.02, 7.8), WOOD_D)
	var c := Vector3(0.6, deck + 0.3, 0.6)
	var r := 2.9
	_drum(T, c, r, r, 0.0, 3.2, 1.0, 18)
	for a: float in [0.9, -0.9, 2.2]:
		_win(T, c, 1.9, r, a, 0.9, 0.8, a > 0.0)
	var prof := [Vector2(r + 1.0, 3.1), Vector2(r * 0.6, 4.6), Vector2(r * 0.35, 5.0), Vector2(0.0, 5.05)]
	_lathe(T["r"], c, prof, R, 18)
	_door(T, c + Vector3(0, 0, -r), 0.0, 1.2, 2.2, false)
	# korkuluk (güverte ön ve yanları)
	for s: float in [-1.0, 1.0]:
		_dsolid(T, Vector3(s * 4.2, deck + 0.75, 0), Vector3(0.12, 0.9, 7.6), WOOD_D)
	_dsolid(T, Vector3(2.4, deck + 0.75, -3.8), Vector3(3.6, 0.9, 0.12), WOOD_D)
	# iniş merdiveni (ön sol)
	for k in 6:
		_dsolid(T, Vector3(-2.4, deck - 0.2 - k * 0.42, -4.2 - k * 0.45), Vector3(2.0, 0.18, 0.5), WOOD)
	# kurutma ipinde balıklar
	KH._rod(T["d"], Vector3(-3.9, deck + 2.0, 3.6), Vector3(-0.4, deck + 2.0, 3.6), 0.05, WOOD_D, 4)
	for k in 5:
		T["d"].add("box", Vector3(-3.5 + k * 0.7, deck + 1.65, 3.6), Vector3(0.18, 0.6, 0.05), Color(0.62, 0.64, 0.66))
	return [9.0, 10.2, deck + 5.0, deck + 5.1]


## 15) Tonozlu atölye: uzun tuğla salon, beşik tonoz kiremit çatı, iki tuğla baca, önde geniş açık kapı + kızak / tezgâh
static func _t_tonoz(T: Dictionary) -> Array:
	var L := 13.0
	var w := 8.0
	var h := 4.2
	_blk(T, Vector3(0, h * 0.5, 0), Vector3(L, h, w))
	T["r"].add("halfcyl", Vector3(0, h, 0), Vector3(L + 0.6, w * 0.9, w + 0.8), R, Vector3(0, 0, 0), 16)
	for s in [-1.0, 1.0]:   # uç alınlıkları (yarım daire duvar)
		T["w"].add("cyl", Vector3(s * (L * 0.5 - 0.15), h, 0), Vector3(w, 0.3, w * 0.9), W, Vector3(0, 0, 90), 16)
	for x: float in [-4.2, -1.4, 1.4, 4.2]:
		T["d"].add("box", Vector3(x, 2.6, w * 0.5 + 0.03), Vector3(1.6, 1.2, 0.06), DARK)
	# geniş atölye kapısı (ön -Z yüzü uzun kenar)
	T["d"].add("box", Vector3(-2.0, 1.7, -w * 0.5 - 0.03), Vector3(4.2, 3.4, 0.08), Color(0.12, 0.1, 0.1))
	T["d"].add("box", Vector3(-2.0, 3.55, -w * 0.5 - 0.06), Vector3(4.8, 0.3, 0.14), WOOD_D)
	for x: float in [2.6, 4.8]:
		T["d"].add("box", Vector3(x, 2.4, -w * 0.5 - 0.03), Vector3(1.4, 1.1, 0.06), GLASS)
	for x: float in [-4.0, 3.5]:
		T["w"].add("box", Vector3(x, h + w * 0.35 + 1.0, 1.2), Vector3(1.0, 3.0, 1.0), W * Color(0.85, 0.75, 0.72))
		T["d"].add("box", Vector3(x, h + w * 0.35 + 2.6, 1.2), Vector3(1.3, 0.2, 1.3), METAL_D)
	# önde tezgâh + kereste yığını
	_dsolid(T, Vector3(2.4, 0.5, -5.4), Vector3(3.0, 1.0, 1.0), WOOD)
	for k in 3:
		T["d"].add("cyl", Vector3(-5.0, 0.25 + k * 0.4, -5.2), Vector3(0.4, 3.0, 0.4), WOOD.lightened(0.1), Vector3(0, 0, 90), 6)
	return [L + 1.0, w + 3.6, h + w * 0.45, h + w * 0.45 + 3.0]


## 16) İkiz silo depo: iki tuğla silo + kubbe başlık, aralarında yükleme sundurması, silolar arası yürüme köprüsü
static func _t_ikiz_silo(T: Dictionary) -> Array:
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 4.2, 0, 1.0)
		_drum(T, c, 3.2, 3.2, 0.0, 14.0, 1.4, 18)
		T["r"].add("hemi", c + Vector3(0, 14.0, 0), Vector3(6.8, 3.0, 6.8), R, Vector3.ZERO, 16)
		T["d"].add("box", c + Vector3(0, 7.0, -3.22), Vector3(0.8, 0.8, 0.06), DARK)
		T["d"].add("box", c + Vector3(0, 11.0, -3.22), Vector3(0.8, 0.8, 0.06), DARK)
		_rivet_band(T, c, 3.2, 4.0, 0.6, 12)
	_blk(T, Vector3(0, 2.0, -0.6), Vector3(5.2, 4.0, 5.0))
	T["r"].add("box", Vector3(0, 4.25, -1.8), Vector3(6.0, 0.25, 6.4), R, Vector3(-8, 0, 0))
	T["d"].add("box", Vector3(0, 1.6, -3.12), Vector3(3.2, 3.2, 0.06), Color(0.14, 0.12, 0.12))
	_dsolid(T, Vector3(0, 12.4, 1.0), Vector3(2.4, 0.2, 1.4), METAL_D)
	for k in 3:   # çuval yığını
		T["d"].add("sphere", Vector3(-1.8 + k * 0.6, 0.35, -4.6), Vector3(0.9, 0.6, 0.6), Color(0.78, 0.72, 0.58), Vector3.ZERO, 6)
	return [15.2, 9.6, 17.0, 17.0]


## 17) Dükkânlı kule: geniş alt kat (noren perdesi, kumaş tente, tabela), üstte daha ince kule + şapka
static func _t_dukkan_kule(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	_drum(T, c, 5.8, 5.8, 0.0, 4.2, 1.4, 24)
	T["r"].add("cyl", c + Vector3(0, 4.35, 0), Vector3(12.8, 0.3, 12.8), R, Vector3.ZERO, 24)
	_drum(T, c, 4.0, 3.9, 4.5, 15.0, 2.1, 20)
	_win_rows(T, c, _const_r(3.95), 6.4, 13.5, 2.1, 6, 1.2, 0.5, true, 0.0, 4)
	var top := _cap_hat(T, c, 3.9, 15.0, 2.4, 20)
	# ön: geniş dükkân açıklığı + noren + tente + tabela
	var cl: Color = T["cloth"]
	T["d"].add("box", Vector3(0, 1.5, -5.82), Vector3(4.4, 3.0, 0.08), Color(0.12, 0.1, 0.1))
	for k in 4:
		T["d"].add("box", Vector3(-1.65 + k * 1.1, 2.4, -5.9), Vector3(1.0, 1.1, 0.03), cl)
	T["d"].add("box", Vector3(0, 3.25, -6.6), Vector3(5.4, 0.06, 1.8), cl.lightened(0.15), Vector3(-14, 0, 0))
	for s: float in [-1.0, 1.0]:
		T["d"].add("cyl", Vector3(s * 2.55, 1.5, -7.35), Vector3(0.12, 3.0, 0.12), WOOD_D, Vector3.ZERO, 6)
	T["d"].add("box", Vector3(0, 3.8, -5.95), Vector3(2.6, 0.6, 0.06), Color(0.92, 0.9, 0.84))
	_dsolid(T, Vector3(-2.0, 0.45, -6.4), Vector3(1.8, 0.9, 0.8), WOOD)
	for k in 3:
		T["d"].add("cyl", Vector3(-2.6 + k * 0.6, 1.02, -6.4), Vector3(0.45, 0.25, 0.45), [Color(0.7, 0.4, 0.3), Color(0.5, 0.62, 0.4), Color(0.8, 0.72, 0.4)][k], Vector3.ZERO, 8)
	_pipe(T, c + _dir(2.4) * 6.0, 4.2, _dir(2.4))
	return [13.0, 13.6, 15.0, top + 0.5]


## 18) Yeşil davul: alçak geniş davul, çatısı tamamen gür bahçe, gövdeye sarmaşık perdeleri, çardak girişi
static func _t_yesil_davul(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	var r := 5.6
	_drum(T, c, r, r, 0.0, 5.2, 1.3, 24)
	_win_rows(T, c, _const_r(r), 2.4, 2.4, 2.0, 8, 1.4, 0.7, false, 0.35, 3)
	var top := _cap_ring(T, c, r, 5.2, 0.7, 0.4, 24, false)
	_garden(T, c, r - 0.2, top - 0.2, 9)
	var rng: RandomNumberGenerator = T["rng"]
	for k in 6:   # sarkan sarmaşık perdeleri
		var a := TAU * (k + 0.2) / 6.0 + 0.3
		var d := _dir(a)
		T["d"].add("box", c + d * (r + 0.08) + Vector3(0, 4.0, 0), Vector3(rng.randf_range(1.2, 2.2), rng.randf_range(1.6, 2.6), 0.12), LEAF[k % 4], Vector3(0, _ry(a), 0))
	# çardak giriş
	for s: float in [-1.0, 1.0]:
		_dsolid(T, Vector3(s * 1.2, 1.3, -r - 1.4), Vector3(0.22, 2.6, 0.22), WOOD)
	T["d"].add("box", Vector3(0, 2.7, -r - 0.9), Vector3(2.8, 0.15, 1.6), WOOD_D)
	T["d"].add("box", Vector3(0, 2.85, -r - 0.9), Vector3(2.6, 0.3, 1.4), LEAF[0])
	_door(T, Vector3(0, 0, -r), 0.0, 1.4, 2.3, false)
	return [r * 2.0 + 1.0, r * 2.0 + 3.0, 6.0, top + r * 0.8]


## 19) Fener kulesi (göl işareti): ince tuğla kule, üstte cam fener odası + galeri korkuluğu, basık metal külah; sis için ışık
static func _t_fener(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	_drum(T, c, 3.4, 2.6, 0.0, 17.0, 1.7, 18)
	for y: float in [4.5, 9.0, 13.5]:
		_win(T, c, y, lerpf(3.4, 2.6, y / 17.0), 0.6, 0.6, 1.0)
		_win(T, c, y, lerpf(3.4, 2.6, y / 17.0), -2.4, 0.6, 1.0)
	_dsolid(T, Vector3(0, 17.15, 0), Vector3(7.0, 0.3, 7.0), METAL_D, 45.0)
	_parapet_ring(T, c, 17.3, 3.3, 0.8, 12, METAL)
	T["w"].add("cyl", c + Vector3(0, 18.6, 0), Vector3(3.4, 2.6, 3.4), GLASS, Vector3.ZERO, 12)
	for k in 6:
		var a := TAU * k / 6.0
		T["d"].add("box", c + _dir(a) * 1.72 + Vector3(0, 18.6, 0), Vector3(0.14, 2.6, 0.14), METAL_D, Vector3(0, _ry(a), 0))
	T["d"].add("sphere", c + Vector3(0, 18.6, 0), Vector3(1.2, 1.4, 1.2), Color(1.0, 0.92, 0.7), Vector3.ZERO, 8)
	var prof := [Vector2(2.4, 19.85), Vector2(2.0, 20.6), Vector2(0.8, 21.4), Vector2(0.0, 21.5)]
	_lathe(T["r"], c, prof, R, 14)
	_door(T, Vector3(0, 0, -3.4), 0.0, 1.2, 2.2)
	return [7.6, 7.6, 17.4, 21.5]


## 20) Avlulu halka konak: halka biçimli alçak tuğla konak (ön kemer açıklığı), avluda tek ağaç + kuyu, halkanın üstü kiremit
static func _t_halka_konak(T: Dictionary) -> Array:
	var Ro := 8.4
	var Ri := 4.6
	var n := 12
	var h := 4.6
	for k in n:
		var a := TAU * (k + 0.5) / n
		if absf(wrapf(a, -PI, PI)) < 0.3:
			continue   # ön kemer açıklığı
		var d := _dir(a)
		var rm := (Ro + Ri) * 0.5
		var L := TAU * Ro / n + 0.1
		T["w"].add("box", d * rm + Vector3(0, h * 0.5, 0), Vector3(L, h, Ro - Ri), W, Vector3(0, _ry(a), 0))
		T["r"].add("box", d * rm + Vector3(0, h + 0.3, 0), Vector3(L + 0.2, 0.6, Ro - Ri + 1.0), R, Vector3(0, _ry(a), 0))
		if k % 2 == 0:
			T["d"].add("box", d * (Ro + 0.03) + Vector3(0, 2.6, 0), Vector3(1.3, 0.9, 0.06), DARK if k % 4 != 0 else GLASS, Vector3(0, _ry(a), 0))
			T["d"].add("box", d * (Ri - 0.03) + Vector3(0, 2.6, 0), Vector3(1.1, 1.4, 0.06), Color(0.95, 0.92, 0.82), Vector3(0, _ry(a), 0))
	# kemer üst bağlantısı (ön açıklığın üstü)
	_blk(T, Vector3(0, h - 0.6, -(Ro + Ri) * 0.5), Vector3(4.0, 1.2, Ro - Ri))
	T["r"].add("box", Vector3(0, h + 0.3, -(Ro + Ri) * 0.5), Vector3(4.2, 0.6, Ro - Ri + 1.0), R)
	# avlu ağacı + kuyu
	T["d"].add("cyl", Vector3(1.2, 1.6, 0.8), Vector3(0.6, 3.2, 0.6), WOOD_D, Vector3.ZERO, 6)
	T["d"].add("sphere", Vector3(1.2, 4.4, 0.8), Vector3(4.2, 3.4, 4.2), LEAF[2], Vector3.ZERO, 9)
	T["d"].add("sphere", Vector3(0.6, 5.4, 1.3), Vector3(2.6, 2.0, 2.6), LEAF[3], Vector3.ZERO, 8)
	T["d"].add("cyl", Vector3(-1.6, 0.4, -0.6), Vector3(1.6, 0.8, 1.6), STONE, Vector3.ZERO, 10)
	T["d"].add("cyl", Vector3(-1.6, 0.82, -0.6), Vector3(1.2, 0.04, 1.2), POOL, Vector3.ZERO, 10)
	return [Ro * 2.0 + 1.0, Ro * 2.0 + 1.0, h, h + 0.6]


# ------------------------------------------------------------------ yerleştirici
class SPlacer extends KH.KPlacer:
	func sadd(pos: Vector3, yaw: float, wall_col: Color, roof_col: Color, ti: int, dti: int) -> Dictionary:
		var t: Dictionary = tpl[ti]
		var xf = Transform3D(Basis(Vector3.UP, deg_to_rad(-yaw) + PI), pos)
		_rot()
		var rec = {"pos": pos, "basis": xf.basis, "ti": dti, "scale": 1.0, "wall": wall_col, "roof": roof_col, "body": body, "mm": [], "shapes": []}
		krecs.append(rec)
		for pair in [[kw, wall_col], [kr, roof_col], [kd, Color(1, 1, 1)]]:
			var dict: Dictionary = pair[0]
			if not dict.has(ti):
				dict[ti] = []
			dict[ti].append([xf, pair[1], rec])
		for s in t["shapes"]:
			var cs = CollisionShape3D.new()
			cs.shape = s[0]
			cs.transform = xf * (s[1] as Transform3D)
			body.add_child(cs)
			rec["shapes"].append(cs)
		if key != "" and not key.begins_with("yolkenari"):
			if not Builder.roof_points.has(key):
				Builder.roof_points[key] = []
			Builder.roof_points[key].append(pos + Vector3(0, t["roof_top"], 0))
		return t
