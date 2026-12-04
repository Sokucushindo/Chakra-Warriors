extends RefCounted
## Suna konut evleri — elle 3B, 20 YENİ tür (2026-12-04). Builder._house_body'nin "suna" dalı buraya yönlenir (OLDB / OLDS = eski yol).
## Kullanıcı: "Suna'daki binalara 20 farklı çeşit ekle, şimdikilerin hepsini değiştir, aynısını yapma, yaratıcı ol". Konoha'daki gibi
## elle 3B (yumuşak kütle, gerçek pencere / kapı / ayrıntı, görünen şekilden çarpışma, şablon + MultiMesh örnekleme).
## Kaynak (refs/suna/): anime Sunagakure — kumtaşı / kerpiç, şişkin "su kabağı" gövdeler, gövdeyi saran taşkın kuşaklar ve içlerinde
## yuvarlak köşeli yarık pencere sıraları, kat kat daralan kovan kuleler, basık kubbe + küçük topuz başlıklar, çatlak sıva.
## Yaratıcı ekler (çöl mimarisi): kerpiç blok + dışa taşan ahşap kirişler (vigas) ve merdivenli teras, kademeli kerpiç, rüzgâr kulesi
## (badgir), avlulu halka ev, tonozlu ev, su sarnıçlı ev, dükkânlı ev, kumaş tenteler, toprak küpler.
## Sivri uç YOK (topuzlar basık küre). Ön cephe -Z, taban y = 0.
##
## Şehir planı (mahalleler): house_body köy merkezine uzaklığa göre tür seçer — çekirdek çarşı (dükkân, fener ev, avlu, ikiz kule),
## orta konut halkası (su kabağı, kubbe, kerpiç, sarnıç, yonca), dış halka yar dibine yaslanan yüksek kuleler (kovan, silo, rüzgâr
## kulesi, kademeli kerpiç, gözetleme). Mahalle (açı dilimi) kendi renk paletini ve tür ağırlığını taşır.

const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.13, 0.1, 0.08)        # pencere / kapı boşluğu
const WOOD := Color(0.46, 0.31, 0.19)
const WOOD_D := Color(0.32, 0.21, 0.13)
const CLAY := Color(0.7, 0.4, 0.24)
const CLAY_D := Color(0.55, 0.3, 0.18)
const METAL := Color(0.5, 0.5, 0.48)
const PLANT := Color(0.36, 0.5, 0.26)
const CLOTH := [Color(0.18, 0.46, 0.4), Color(0.7, 0.22, 0.17), Color(0.24, 0.38, 0.6), Color(0.85, 0.64, 0.28), Color(0.9, 0.86, 0.76), Color(0.5, 0.3, 0.5)]
const W := Color(0.92, 0.92, 0.92)          # duvar (örnek rengiyle çarpılır)
const WB := Color(0.76, 0.75, 0.74)         # kuşak / alt etek (koyu)
const WL := Color(1.0, 1.0, 1.0)            # açık sıva
const R := Color(1, 1, 1)                   # çatı / kubbe (örnek çatı rengiyle çarpılır)

## Mahalle paletleri: duvar (kumtaşı tonları) / kubbe (çoğu kum; seyrek boyalı)
const PAL_W := [
	[Color(0.84, 0.68, 0.46), Color(0.8, 0.63, 0.42), Color(0.86, 0.72, 0.5)],
	[Color(0.78, 0.58, 0.38), Color(0.74, 0.55, 0.37), Color(0.82, 0.64, 0.44)],
	[Color(0.88, 0.78, 0.6), Color(0.84, 0.73, 0.55), Color(0.86, 0.75, 0.6)],
	[Color(0.76, 0.62, 0.48), Color(0.8, 0.66, 0.5), Color(0.72, 0.58, 0.44)],
	[Color(0.86, 0.7, 0.5), Color(0.82, 0.64, 0.44), Color(0.88, 0.74, 0.54)],
]
const PAL_R := [
	[Color(0.94, 0.82, 0.62), Color(0.9, 0.76, 0.56), Color(0.72, 0.46, 0.3)],
	[Color(0.86, 0.68, 0.48), Color(0.8, 0.62, 0.44), Color(0.46, 0.6, 0.56)],
	[Color(0.96, 0.9, 0.78), Color(0.92, 0.86, 0.72), Color(0.74, 0.5, 0.34)],
	[Color(0.84, 0.72, 0.58), Color(0.78, 0.66, 0.52), Color(0.5, 0.56, 0.62)],
	[Color(0.94, 0.8, 0.6), Color(0.9, 0.74, 0.54), Color(0.7, 0.42, 0.28)],
]
## Türler: ad, bölge (0 çekirdek, 1 orta, 2 dış), en az kat (yüksek türler yüksek arsaya)
const TYPES := [
	["su_kabagi", 1, 2], ["ikiz_kabak", 1, 3], ["kovan", 2, 4], ["kubbe_kulube", 1, 2], ["teras_davul", 0, 2],
	["kerpic_blok", 1, 2], ["kademeli_kerpic", 2, 3], ["ruzgar_kulesi", 2, 3], ["silo_kule", 2, 4], ["sogan_kule", 0, 3],
	["mantar", 1, 3], ["avlu_halka", 0, 2], ["fener_ev", 0, 3], ["ikiz_davul", 0, 3], ["firin", 1, 3],
	["dukkan", 0, 2], ["sarnic", 1, 2], ["gozetleme", 2, 3], ["yonca", 1, 2], ["tonoz", 1, 2],
]

static var templates: Array = []
static var _mx := Mutex.new()
static var _solid: Array = []   # şablon başına: ayrıntı parçalarının dışbükey çarpışma noktaları (teras duvarı, tente değil)


# ------------------------------------------------------------------ köy girişi
static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	# mahalle: köy merkezine uzaklık (bölge) + açı dilimi (palet / tür ağırlığı)
	var R0 := 300.0
	var v: Dictionary = Game.village("suna") if String(b.key) == "suna" else {}
	if not v.is_empty():
		R0 = float(v.get("r", 300.0))
	var rr := Vector2(x, n).length() / maxf(R0, 1.0)
	var zone := 0 if rr < 0.42 else (1 if rr < 0.72 else 2)
	if v.is_empty():
		zone = 1   # mezra / yol kenarı: konut türleri
	var sector := absi(hash(Vector2i(int(floor(atan2(x, n) / (TAU / 9.0))), zone))) % 5
	var cand: Array = []
	var wsum := 0.0
	for i in templates.size():
		var t: Dictionary = templates[i]
		if float(t["w"]) > wdt + 1.5 or float(t["d"]) > dep + 1.5:
			continue
		var ty: Array = TYPES[i]
		var wgt := 1.0
		if int(ty[1]) == zone:
			wgt = 6.0
		elif absi(int(ty[1]) - zone) == 1:
			wgt = 1.2
		else:
			wgt = 0.25
		if int(ty[2]) > floors + 1:
			wgt *= 0.25   # yüksek tür alçak arsada seyrek
		elif floors >= 4 and int(ty[2]) >= 4:
			wgt *= 2.5
		if (i + sector) % 5 == 0:
			wgt *= 2.0    # mahallenin sevdiği tür (dilim kimliği)
		cand.append([i, wgt])
		wsum += wgt
	var ti := 0
	if cand.is_empty():
		var best := 1e9
		for i in templates.size():
			var a := float(templates[i]["w"]) * float(templates[i]["d"])
			if a < best:
				best = a
				ti = i
	else:
		var r := rng.randf() * wsum
		for c in cand:
			r -= float(c[1])
			if r <= 0.0:
				ti = int(c[0])
				break
			ti = int(c[0])
	var pw: Array = PAL_W[sector]
	var pr: Array = PAL_R[sector]
	var wcol: Color = pw[rng.randi() % pw.size()].darkened(rng.randf_range(0.0, 0.06))
	var rcol: Color = pr[rng.randi() % pr.size()] if rng.randf() < 0.85 else pr[0]
	var kp = _placer(b)
	var t2: Dictionary = templates[ti]
	kp.sadd(b.w(Vector3(x, 0, n)), yaw, wcol, rcol, ti, int(t2["dti"]))
	b.last_house = {"w": t2["w"], "d": t2["d"], "h": t2["h"], "cols": []}
	return true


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


# ------------------------------------------------------------------ önizleme (20 tür, 4 sıra)
static func build(b, x: float, n: float, dn: float) -> void:
	var t0 = Time.get_ticks_msec()
	templates.clear()
	ensure()
	var mx := 0
	var tot := 0
	for t in templates:
		mx = maxi(mx, int(t["tris"]))
		tot += int(t["tris"])
	print("BP suna evleri %d tur, %d ms, ortalama %d en cok %d ucgen" % [templates.size(), Time.get_ticks_msec() - t0, tot / templates.size(), mx])
	var kp = SPlacer.new(b.root, b.key)
	kp.tpl = templates
	var rng = RandomNumberGenerator.new()
	var only := OS.get_environment("SUNA_T")
	for k in templates.size():
		if only != "" and str(k) != only:
			continue
		rng.seed = 300 + k
		var s := k % 5
		var lx = x + (k % 5 - 2) * 27.0 if only == "" else x
		var ln = n + (k / 5 - 1.5) * 27.0 * -dn if only == "" else n
		kp.sadd(b.w(Vector3(lx, 0, ln)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][rng.randi() % 3], PAL_R[s][rng.randi() % 3], k, int(templates[k]["dti"]))
		print("BP tur %d %s  w %.1f d %.1f h %.1f ucgen %d sekil %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"], templates[k]["shapes"].size()])
	kp.preview_meshes()


# ------------------------------------------------------------------ şablon üretimi
static func _make_all() -> Array:
	var out: Array = []
	for i in TYPES.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 7100 + i * 31
		var T := _new_t(rng)
		var dims: Array = _call(i, T)
		out.append(_conv(T, dims))
	return out


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_su_kabagi(T)
		1: return _t_ikiz_kabak(T)
		2: return _t_kovan(T)
		3: return _t_kubbe_kulube(T)
		4: return _t_teras_davul(T)
		5: return _t_kerpic_blok(T)
		6: return _t_kademeli_kerpic(T)
		7: return _t_ruzgar_kulesi(T)
		8: return _t_silo_kule(T)
		9: return _t_sogan_kule(T)
		10: return _t_mantar(T)
		11: return _t_avlu_halka(T)
		12: return _t_fener_ev(T)
		13: return _t_ikiz_davul(T)
		14: return _t_firin(T)
		15: return _t_dukkan(T)
		16: return _t_sarnic(T)
		17: return _t_gozetleme(T)
		18: return _t_yonca(T)
	return _t_tonoz(T)


static func _new_t(rng: RandomNumberGenerator) -> Dictionary:
	var walls = KH.UMB.new()
	walls.soft = 0.35
	walls.min_big = 1.5
	var roof = KH.UMB.new()
	roof.soft = 0.2
	var det = KH.UMB.new()
	det.soft = 0.07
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
		shapes.append([walls.hull(rg), Transform3D.IDENTITY])
	for rg in roof.parts:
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
	# yıkım (WorldDamage) için ölçüce en yakın eski şablon: çökme görüntüsü / boyu ondan
	var dti := 0
	var best := 1e18
	for k in HouseKit.templates.size():
		var o: Dictionary = HouseKit.templates[k]
		var e := absf(float(o["w"]) - w) + absf(float(o["d"]) - d) + absf(float(o["h"]) - h) * 0.6
		if e < best:
			best = e
			dti = k
	return {"arr": arrs, "walls": walls.build(), "roof": roof.build(), "detail": det.build(), "w": w, "d": d, "h": h,
		"roof_top": float(dims[3]) if dims.size() > 3 else h, "shapes": shapes, "cols": [], "arch": 6, "kind": "suna",
		"floors": maxi(1, roundi(h / 3.6)), "tris": tris, "dti": dti}


# ------------------------------------------------------------------ yardımcılar (şablon uzayı: ön -Z)
## a = 0 ön (-Z), saat yönünde artar: dışa bakan yön
static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, -cos(a))


## Profil (r, y) dönel yüzey: yumuşak normaller, mb'ye bir parça olarak eklenir (çarpışma o parçanın köşelerinden)
static func _lathe(mb, c: Vector3, prof: Array, col: Color, seg := 20, sx := 1.0, sz := 1.0) -> void:
	var st: int = mb.verts.size()
	var n := prof.size()
	for i in n:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n - 1)]
		var tg := (pb - pa).normalized()
		var nr := Vector2(tg.y, -tg.x)   # profil teğetinin dışa dik yönü (r+, y)
		for k in seg + 1:
			var a := TAU * k / seg
			mb.verts.append(c + Vector3(sin(a) * p.x * sx, p.y, cos(a) * p.x * sz))
			mb.normals.append(Vector3(sin(a) * nr.x / sx, nr.y, cos(a) * nr.x / sz).normalized())
			mb.colors.append(col)
			mb.uvs.append(Vector2(float(k) / seg, float(i) / maxf(1.0, n - 1)))
	for i in n - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	mb.parts.append([st, mb.verts.size()])


## Üçgeni köşe normaline göre doğru yönde ekle (Godot: ön yüz saat yönünde)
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


static func _r_at(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if (y >= a.y and y <= b.y) or (y <= a.y and y >= b.y):
			var t := 0.0 if absf(b.y - a.y) < 0.001 else (y - a.y) / (b.y - a.y)
			return lerpf(a.x, b.x, t)
	return prof[0].x


## Gövdeyi saran taşkın kuşak + içinde yuvarlak köşeli yarık pencereler (anime Suna)
static func _band(T: Dictionary, c: Vector3, y: float, r: float, bh := 1.15, wins := -1, skip_front := false, sx := 1.0, sz := 1.0) -> void:
	T["w"].add("cyl", c + Vector3(0, y, 0), Vector3((r + 0.28) * 2.0 * sx, bh, (r + 0.28) * 2.0 * sz), WB, Vector3.ZERO, 22)
	if wins == 0:
		return
	var cnt := wins if wins > 0 else maxi(6, int(TAU * r / 2.1))
	for k in cnt:
		var a := TAU * (k + 0.5) / cnt
		if skip_front and absf(wrapf(a, -PI, PI)) < 0.45:
			continue
		var d := _dir(a)
		var p := c + Vector3(d.x * (r + 0.3) * sx, y, d.z * (r + 0.3) * sz)
		T["d"].add("box", p, Vector3(0.95, bh * 0.52, 0.16), DARK, Vector3(0, rad_to_deg(PI - a), 0))


## Gövde yüzeyinde tek pencere (dikdörtgen yarık ya da yuvarlak lomboz); r: o yükseklikteki yüzey yarıçapı
static func _win(T: Dictionary, c: Vector3, y: float, r: float, a: float, w := 0.8, h := 1.2, round := false, sill := true) -> void:
	var d := _dir(a)
	var p := c + d * (r + 0.02) + Vector3(0, y, 0)
	var ry := rad_to_deg(PI - a)
	if round:
		T["d"].add("cyl", p, Vector3(w, 0.18, w), DARK, Vector3(90, ry, 0), 12)
		T["d"].add("cyl", p - d * 0.03, Vector3(w + 0.24, 0.12, w + 0.24), WOOD_D, Vector3(90, ry, 0), 12)
		return
	T["d"].add("box", p, Vector3(w, h, 0.18), DARK, Vector3(0, ry, 0))
	T["d"].add("box", p + Vector3(0, h * 0.5 + 0.08, 0) + d * 0.04, Vector3(w + 0.3, 0.16, 0.3), WOOD_D, Vector3(0, ry, 0))   # lento
	if sill:
		T["d"].add("box", p - Vector3(0, h * 0.5 + 0.06, 0) + d * 0.06, Vector3(w + 0.2, 0.12, 0.34), WOOD, Vector3(0, ry, 0))


## Kemerli kapı: koyu boşluk + yarım daire üst + kumaş perde + ahşap eşik; p: duvar yüzeyindeki taban noktası
static func _door(T: Dictionary, p: Vector3, a: float, w := 1.6, h := 2.3) -> void:
	var d := _dir(a)
	var ry := rad_to_deg(PI - a)
	var q := p + d * 0.03
	T["d"].add("box", q + Vector3(0, (h - w * 0.5) * 0.5, 0), Vector3(w, h - w * 0.5, 0.22), DARK, Vector3(0, ry, 0))
	T["d"].add("cyl", q + Vector3(0, h - w * 0.5, 0), Vector3(w, 0.22, w), DARK, Vector3(90, ry, 0), 14)
	# kemer çerçevesi (taşkın sıva) + perde (üst yarı) + eşik
	T["w"].add("box", q + Vector3(0, 0.08, 0) + d * 0.05, Vector3(w + 0.7, 0.16, 0.5), WB, Vector3(0, ry, 0))
	T["d"].add("box", q + Vector3(0, h - w * 0.5 - 0.35, 0) + d * 0.07, Vector3(w - 0.1, 1.2, 0.05), T["cloth"], Vector3(0, ry, 0))
	T["d"].add("box", q + Vector3(0, h - w * 0.5 + 0.28, 0) + d * 0.08, Vector3(w + 0.2, 0.1, 0.12), WOOD_D, Vector3(0, ry, 0))


## Basık topuz (sivri yok)
static func _knob(T: Dictionary, p: Vector3, s := 0.9) -> void:
	T["r"].add("cyl", p + Vector3(0, 0.12, 0), Vector3(s * 1.5, 0.24, s * 1.5), R, Vector3.ZERO, 12)
	T["r"].add("sphere", p + Vector3(0, 0.24 + s * 0.3, 0), Vector3(s, s * 0.6, s), R, Vector3.ZERO, 10)


## Kumaş tente (eğik bez + iki ahşap direk); p: duvar dibi orta, a: dışa yön
static func _awning(T: Dictionary, p: Vector3, a: float, w := 3.4, dep := 2.0, y := 2.7) -> void:
	var d := _dir(a)
	var ry := rad_to_deg(PI - a)
	var side := Vector3(cos(a), 0, sin(a))
	T["d"].add("box", p + d * (dep * 0.5) + Vector3(0, y, 0), Vector3(w, 0.06, dep + 0.1), T["cloth"], Vector3(-12, ry, 0))
	for s in [-1.0, 1.0]:
		var pp: Vector3 = p + d * dep + side * s * (w * 0.5 - 0.15)
		T["d"].add("cyl", pp + Vector3(0, (y - 0.25) * 0.5, 0), Vector3(0.14, y - 0.25, 0.14), WOOD, Vector3.ZERO, 6)


## Toprak küp (kil kap)
static func _jar(T: Dictionary, p: Vector3, s := 1.0) -> void:
	T["d"].add("sphere", p + Vector3(0, 0.42 * s, 0), Vector3(0.8, 0.85, 0.8) * s, CLAY, Vector3.ZERO, 10)
	T["d"].add("cyl", p + Vector3(0, 0.88 * s, 0), Vector3(0.42, 0.16, 0.42) * s, CLAY_D, Vector3.ZERO, 10)


## Dışa taşan ahşap kiriş uçları (vigas): cephe boyunca bir sıra
static func _vigas(T: Dictionary, p0: Vector3, p1: Vector3, a: float, cnt: int, out := 0.65) -> void:
	var d := _dir(a)
	for k in cnt:
		var p := p0.lerp(p1, (k + 0.5) / cnt) + d * (out * 0.5)
		T["d"].add("cyl", p, Vector3(0.24, out + 0.1, 0.24), WOOD, Vector3(90, rad_to_deg(PI - a), 0), 6)


## Merdiven (iki dikme + basamaklar), duvara yaslı; p: dip orta, a: dışa yön
static func _ladder(T: Dictionary, p: Vector3, a: float, h: float) -> void:
	var d := _dir(a)
	var side := Vector3(cos(a), 0, sin(a))
	var lean := d * 0.35
	for s in [-1.0, 1.0]:
		var b: Vector3 = p + side * s * 0.3 + lean
		T["d"].add("box", b + Vector3(0, h * 0.5, 0) - lean * 0.5, Vector3(0.09, h, 0.09), WOOD, Vector3(-4, rad_to_deg(PI - a), 0))
	var k := 0.35
	while k < h - 0.1:
		T["d"].add("box", p + lean * (1.0 - k / h) + Vector3(0, k, 0), Vector3(0.62, 0.06, 0.07), WOOD_D, Vector3(0, rad_to_deg(PI - a), 0))
		k += 0.4


## Katı yumuşak kutu (duvar parçası; çarpışma kendi köşelerinden)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W, ry := 0.0) -> void:
	T["w"].add("box", p, s, col, Vector3(0, ry, 0))


## Ayrıntıdaki katı parça (teras duvarı, basamak): çarpışma görünen kutudan
static func _dsolid(T: Dictionary, p: Vector3, s: Vector3, col: Color, ry := 0.0) -> void:
	T["d"].add("box", p, s, col, Vector3(0, ry, 0))
	var b := Basis(Vector3.UP, deg_to_rad(ry))
	var h := s * 0.5
	var pts := PackedVector3Array()
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				pts.append(p + b * Vector3(h.x * x, h.y * y, h.z * z))
	T["solid"].append(pts)


## Yuvarlak çatı terası korkuluğu: halka boyunca parçalı alçak duvar (dışbükey parçalar; görünmez halka yok)
static func _parapet_ring(T: Dictionary, c: Vector3, y: float, r: float, h := 0.9, seg := 12, gap_a := -1.0) -> void:
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if gap_a >= 0.0 and absf(wrapf(a - gap_a, -PI, PI)) < PI / seg:
			continue
		var d := _dir(a)
		var L := TAU * r / seg + 0.06
		_dsolid(T, c + d * (r - 0.2) + Vector3(0, y + h * 0.5, 0), Vector3(L, h, 0.4), WB * Color(1.18, 1.16, 1.12), rad_to_deg(PI - a))


## Çatlak sıva izi: gövdede ince koyu çizgiler (anime çatlakları), az sayıda
static func _cracks(T: Dictionary, c: Vector3, r_fn: Callable, y0: float, y1: float, n: int) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	for k in n:
		var a := rng.randf() * TAU
		var y := rng.randf_range(y0, y1)
		var r := float(r_fn.call(y))
		var d := _dir(a)
		T["d"].add("box", c + d * (r + 0.02) + Vector3(0, y, 0), Vector3(0.05, rng.randf_range(0.6, 1.4), 0.04), Color(0.45, 0.36, 0.26), Vector3(0, rad_to_deg(PI - a), rng.randf_range(-35, 35)))


# ------------------------------------------------------------------ 20 tür
## 1) Su kabağı: kısa taban + şişkin gövde, iki pencereli kuşak, basık kubbe + topuz
static func _t_su_kabagi(T: Dictionary) -> Array:
	var c := Vector3.ZERO
	T["w"].add("cyl", Vector3(0, 0.75, 0), Vector3(8.6, 1.5, 8.6), WB, Vector3.ZERO, 22)
	var prof := [Vector2(4.2, 1.2), Vector2(5.4, 2.6), Vector2(6.0, 4.6), Vector2(5.8, 6.8), Vector2(4.9, 8.6), Vector2(3.4, 9.8), Vector2(1.6, 10.5), Vector2(0.0, 10.7)]
	_lathe(T["w"], c, prof, W, 24)
	_band(T, c, 4.4, _r_at(prof, 4.4), 1.1, -1, true)
	_band(T, c, 7.2, _r_at(prof, 7.2), 1.0, 12)
	_knob(T, Vector3(0, 10.6, 0), 1.0)
	_door(T, Vector3(0, 0, -4.3), 0.0)
	_awning(T, Vector3(0, 0, -4.3), 0.0, 3.0, 1.6, 2.9)
	_jar(T, Vector3(2.4, 0, -4.4), 0.9)
	_jar(T, Vector3(3.1, 0, -3.9), 0.7)
	_cracks(T, c, func(y): return _r_at(prof, y), 2.0, 9.0, 5)
	return [12.4, 12.4, 10.7, 11.2]


## 2) İkiz kabak: alt büyük, bel, üst küçük kabak; her birinde kuşak
static func _t_ikiz_kabak(T: Dictionary) -> Array:
	var p1 := [Vector2(4.4, 0.0), Vector2(5.4, 1.6), Vector2(5.7, 3.6), Vector2(5.2, 5.6), Vector2(3.6, 7.2), Vector2(3.0, 7.6)]
	var p2 := [Vector2(3.0, 7.4), Vector2(4.0, 8.6), Vector2(4.4, 10.2), Vector2(3.9, 11.8), Vector2(2.4, 13.0), Vector2(0.0, 13.5)]
	_lathe(T["w"], Vector3.ZERO, p1, W, 24)
	_lathe(T["w"], Vector3.ZERO, p2, WL, 22)
	T["w"].add("cyl", Vector3(0, 7.5, 0), Vector3(6.9, 0.7, 6.9), WB, Vector3.ZERO, 22)   # bel kuşağı
	_band(T, Vector3.ZERO, 3.4, _r_at(p1, 3.4), 1.1, -1, true)
	_band(T, Vector3.ZERO, 10.2, _r_at(p2, 10.2), 0.95, 9)
	_knob(T, Vector3(0, 13.4, 0), 0.8)
	_door(T, Vector3(0, 0, -4.45), 0.0)
	for a in [1.3, -1.3]:
		_win(T, Vector3.ZERO, 5.6, _r_at(p1, 5.6) - 0.1, a, 0.7, 1.0, true)
	_jar(T, Vector3(-2.6, 0, -4.2), 1.0)
	return [11.6, 11.6, 13.5, 13.8]


## 3) Kovan: kat kat daralan şişkin halkalar, her katta yarıklı kuşak, tepede kubbe
static func _t_kovan(T: Dictionary) -> Array:
	var y := 0.0
	var r := 5.6
	var tiers := 4
	for k in tiers:
		var h := 4.0 - k * 0.25
		var prof := [Vector2(r * 0.95, y), Vector2(r * 1.04, y + h * 0.45), Vector2(r * 0.92, y + h)]
		_lathe(T["w"], Vector3.ZERO, prof, W if k % 2 == 0 else WL, 22)
		_band(T, Vector3.ZERO, y + h * 0.5, r * 1.02, 1.0, -1, k == 0)
		T["w"].add("cyl", Vector3(0, y + h, 0), Vector3(r * 2.05, 0.35, r * 2.05), WB, Vector3.ZERO, 22)   # kat çıkıntısı
		y += h
		r *= 0.8
	T["r"].add("hemi", Vector3(0, y, 0), Vector3(r * 2.2, r * 1.3, r * 2.2), R, Vector3.ZERO, 18)
	_knob(T, Vector3(0, y + r * 0.62, 0), 0.7)
	_door(T, Vector3(0, 0, -5.3), 0.0)
	_awning(T, Vector3(0, 0, -5.3), 0.0, 2.8, 1.4, 2.7)
	return [12.0, 12.0, y + r * 0.65, y + r * 0.9]


## 4) Kubbe kulübe: alçak dairesel duvar + büyük basık kubbe, lombozlar, havalandırma bacaları, kapı önünde sundurma
static func _t_kubbe_kulube(T: Dictionary) -> Array:
	T["w"].add("cyl", Vector3(0, 1.4, 0), Vector3(12.0, 2.8, 12.0), W, Vector3.ZERO, 26)
	T["w"].add("cyl", Vector3(0, 0.3, 0), Vector3(12.5, 0.6, 12.5), WB, Vector3.ZERO, 26)
	T["r"].add("hemi", Vector3(0, 2.7, 0), Vector3(12.8, 7.6, 12.8), R, Vector3.ZERO, 24)
	T["w"].add("cyl", Vector3(0, 2.85, 0), Vector3(12.9, 0.45, 12.9), WB, Vector3.ZERO, 26)
	for k in 7:
		var a := TAU * (k + 0.5) / 7.0
		if absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		_win(T, Vector3.ZERO, 1.7, 6.0, a, 0.85, 0.85, true)
	for s in [-1.0, 1.0]:   # kubbede havalandırma bacası (kısa kil boru + şapka)
		T["d"].add("cyl", Vector3(s * 2.2, 6.4, 1.6), Vector3(0.6, 1.4, 0.6), CLAY, Vector3.ZERO, 8)
		T["d"].add("cyl", Vector3(s * 2.2, 7.15, 1.6), Vector3(0.95, 0.14, 0.95), CLAY_D, Vector3.ZERO, 8)
	# kapı: önde sıva çerçeveli giriş kütlesi
	_blk(T, Vector3(0, 1.5, -6.1), Vector3(3.2, 3.0, 1.4), W)
	T["r"].add("halfcyl", Vector3(0, 3.0, -6.1), Vector3(1.4, 1.6, 3.2), R, Vector3(0, 90, 0), 10)
	_door(T, Vector3(0, 0, -6.8), 0.0, 1.5, 2.3)
	_jar(T, Vector3(2.4, 0, -6.6), 0.8)
	_jar(T, Vector3(-2.5, 0, -6.4), 1.1)
	return [13.0, 14.2, 6.5, 7.4]


## 5) Teras davul: alçak geniş silindir, çatıda korkuluk, gölgelik tente, küpler, merdiven kulübesi
static func _t_teras_davul(T: Dictionary) -> Array:
	var r := 5.8
	var h := 6.6
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 26)
	T["w"].add("cyl", Vector3(0, 0.4, 0), Vector3(r * 2 + 0.4, 0.8, r * 2 + 0.4), WB, Vector3.ZERO, 26)
	_band(T, Vector3.ZERO, 4.6, r, 1.0, -1, false)
	_parapet_ring(T, Vector3.ZERO, h, r, 0.95, 14)
	T["w"].add("cyl", Vector3(0, h + 0.02, 0), Vector3(r * 2 + 0.3, 0.2, r * 2 + 0.3), WB, Vector3.ZERO, 26)
	# çatı: merdiven kulübesi (küçük kubbeli) + gölgelik (4 direk, bez) + küpler
	T["w"].add("cyl", Vector3(-2.6, h + 1.3, 1.8), Vector3(2.6, 2.6, 2.6), WL, Vector3.ZERO, 14)
	T["r"].add("hemi", Vector3(-2.6, h + 2.6, 1.8), Vector3(2.8, 1.5, 2.8), R, Vector3.ZERO, 14)
	_win(T, Vector3(-2.6, 0, 1.8), h + 1.0, 1.3, PI * 0.25, 0.6, 1.4)
	for px in [0.6, 3.6]:
		for pz in [-2.6, 0.4]:
			T["d"].add("cyl", Vector3(px, h + 1.2, pz), Vector3(0.14, 2.4, 0.14), WOOD, Vector3.ZERO, 6)
	T["d"].add("box", Vector3(2.1, h + 2.45, -1.1), Vector3(3.6, 0.06, 3.6), T["cloth"], Vector3(0, 0, 4))
	_jar(T, Vector3(1.2, h, 2.8), 0.8)
	_jar(T, Vector3(2.2, h, 3.0), 0.6)
	_door(T, Vector3(0, 0, -r), 0.0)
	for a in [0.6, -0.6]:
		_win(T, Vector3.ZERO, 1.8, r, a, 0.8, 1.2)
	return [12.4, 12.4, h + 2.6, h + 3.4]


## 6) Kerpiç blok: yuvarlak köşeli kutu, dışa taşan ahşap kirişler, teras + merdiven, üstte küçük oda
static func _t_kerpic_blok(T: Dictionary) -> Array:
	var w := 10.6
	var d := 8.6
	var h := 6.2
	T["w"].soft = 0.75
	_blk(T, Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	T["w"].soft = 0.35
	_blk(T, Vector3(0, 0.35, 0), Vector3(w + 0.4, 0.7, d + 0.4), WB)
	_vigas(T, Vector3(-w * 0.5, h - 0.6, -d * 0.5), Vector3(w * 0.5, h - 0.6, -d * 0.5), 0.0, 7)
	_vigas(T, Vector3(-w * 0.5, h - 0.6, d * 0.5), Vector3(w * 0.5, h - 0.6, d * 0.5), PI, 7)
	# teras korkuluğu (ön ve yanlar alçak duvar)
	_dsolid(T, Vector3(0, h + 0.45, -d * 0.5 + 0.2), Vector3(w, 0.9, 0.4), W * Color(1.05, 1.05, 1.05))
	for s in [-1.0, 1.0]:
		_dsolid(T, Vector3(s * (w * 0.5 - 0.2), h + 0.45, 0), Vector3(0.4, 0.9, d), W * Color(1.05, 1.05, 1.05))
	# üst oda (arkada)
	T["w"].soft = 0.5
	_blk(T, Vector3(1.4, h + 1.6, 1.8), Vector3(5.6, 3.2, 4.4), WL)
	T["w"].soft = 0.35
	_vigas(T, Vector3(-1.4, h + 2.8, -0.4), Vector3(4.2, h + 2.8, -0.4), 0.0, 4, 0.5)
	_door(T, Vector3(0.2, h, -0.42), 0.0, 1.2, 2.1)
	_win(T, Vector3(1.4, 0, 1.8), h + 1.8, 2.8, PI * 0.5, 0.8, 0.9)
	_ladder(T, Vector3(-3.6, 0, -d * 0.5), 0.0, h + 0.5)
	_door(T, Vector3(1.4, 0, -d * 0.5), 0.0, 1.5, 2.3)
	for x in [-1.6, 3.8]:
		_win(T, Vector3(x, 0, 0), 3.6, d * 0.5, 0.0, 1.0, 1.0)
	_win(T, Vector3(0, 0, -1.0), 3.4, w * 0.5, PI * 0.5, 0.9, 1.1)
	_win(T, Vector3(0, 0, 1.0), 3.4, w * 0.5, -PI * 0.5, 0.9, 1.1)
	_jar(T, Vector3(-1.6, h, -2.6), 0.9)
	return [w + 1.4, d + 1.4, h + 3.2, h + 3.4]


## 7) Kademeli kerpiç: üç geri çekilen kat, merdivenler, tenteler, kirişler (pueblo)
static func _t_kademeli_kerpic(T: Dictionary) -> Array:
	var y := 0.0
	var blocks := [[Vector3(0, 0, 0), Vector3(11.0, 4.0, 9.4)], [Vector3(0.8, 0, 1.6), Vector3(8.0, 3.6, 6.0)], [Vector3(1.6, 0, 2.6), Vector3(4.8, 3.2, 3.8)]]
	for k in blocks.size():
		var o: Vector3 = blocks[k][0]
		var s: Vector3 = blocks[k][1]
		T["w"].soft = 0.6
		_blk(T, Vector3(o.x, y + s.y * 0.5, o.z), s, W if k != 1 else WL)
		T["w"].soft = 0.35
		_vigas(T, Vector3(o.x - s.x * 0.5, y + s.y - 0.5, o.z - s.z * 0.5), Vector3(o.x + s.x * 0.5, y + s.y - 0.5, o.z - s.z * 0.5), 0.0, int(s.x / 1.6))
		var front := o.z - s.z * 0.5
		_door(T, Vector3(o.x - s.x * 0.22, y, front), 0.0, 1.3, 2.2)
		_win(T, Vector3(o.x + s.x * 0.25, 0, front + 0.0), y + s.y * 0.55, 0.0, 0.0, 0.9, 0.9)
		if k < blocks.size() - 1:
			_ladder(T, Vector3(o.x + s.x * 0.36, y + s.y, float(blocks[k + 1][0].z) - float(blocks[k + 1][1].z) * 0.5), 0.0, float(blocks[k + 1][1].y) + 0.3)
			_awning(T, Vector3(o.x - s.x * 0.22, y, front), 0.0, 2.4, 1.2, 2.5)
		y += s.y
	_jar(T, Vector3(-3.6, 4.0, -2.4), 0.8)
	_jar(T, Vector3(-2.7, 4.0, -2.0), 0.6)
	return [12.4, 10.8, y, y + 0.3]


## 8) Rüzgâr kulesi (badgir): kerpiç gövde, köşede yükselen kare kule, dört yanda dikey hava yarıkları, başlık
static func _t_ruzgar_kulesi(T: Dictionary) -> Array:
	var w := 9.6
	var d := 8.8
	var h := 6.6
	T["w"].soft = 0.6
	_blk(T, Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	T["w"].soft = 0.35
	_blk(T, Vector3(0, h - 0.2, 0), Vector3(w + 0.5, 0.4, d + 0.5), WB)
	var tx := 2.4
	var tz := 2.2
	var th := 7.2
	_blk(T, Vector3(tx, h + th * 0.5, tz), Vector3(3.2, th, 3.2), WL)
	_blk(T, Vector3(tx, h + th + 0.25, tz), Vector3(4.0, 0.5, 4.0), WB)
	T["r"].add("box", Vector3(tx, h + th + 0.7, tz), Vector3(3.2, 0.4, 3.2), R)
	for k in 4:
		var a := k * PI * 0.5
		var dd := _dir(a)
		var side := Vector3(cos(a), 0, sin(a))
		for s in [-0.9, 0.0, 0.9]:
			T["d"].add("box", Vector3(tx, h + th - 1.9, tz) + dd * 1.62 + side * s, Vector3(0.45, 2.6, 0.1), DARK, Vector3(0, rad_to_deg(PI - a), 0))
	_blk(T, Vector3(0, 4.3, 0), Vector3(w + 0.4, 0.9, d + 0.4), WB)
	for x in [-3.0, -1.0, 1.0, 3.0]:
		_win(T, Vector3(x, 0, 0), 4.3, d * 0.5 + 0.2, 0.0, 0.8, 0.5)
	_door(T, Vector3(-1.8, 0, -d * 0.5), 0.0)
	_awning(T, Vector3(-1.8, 0, -d * 0.5), 0.0, 3.0, 1.6, 2.8)
	_dsolid(T, Vector3(-2.0, h + 0.4, -d * 0.5 + 0.2), Vector3(w - 4.0, 0.8, 0.4), W)
	_jar(T, Vector3(-3.0, h, 0.0), 0.9)
	return [w + 1.0, d + 1.0, h + th + 0.9, h + th + 0.9]


## 9) Silo kule: ince uzun hafif daralan gövde, dikey lomboz sütunları, kat halkaları, taşkın başlık + basık kubbe
static func _t_silo_kule(T: Dictionary) -> Array:
	var h := 17.0
	var prof := [Vector2(3.9, 0.0), Vector2(3.8, h * 0.5), Vector2(3.45, h)]
	_lathe(T["w"], Vector3.ZERO, prof, W, 22)
	var y := 4.2
	while y < h - 1.0:
		T["w"].add("cyl", Vector3(0, y, 0), Vector3(_r_at(prof, y) * 2 + 0.45, 0.35, _r_at(prof, y) * 2 + 0.45), WB, Vector3.ZERO, 22)
		y += 4.2
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var yy := 2.2
		while yy < h - 1.2:
			if yy > 2.0:
				_win(T, Vector3.ZERO, yy + 0.4, _r_at(prof, yy), a, 0.75, 0.75, true)
			yy += 4.2
	T["w"].add("cyl", Vector3(0, h + 0.35, 0), Vector3(8.6, 0.7, 8.6), WB, Vector3.ZERO, 22)   # taşkın başlık
	_band(T, Vector3.ZERO, h - 0.9, _r_at(prof, h - 0.9), 1.0, 10)
	T["r"].add("hemi", Vector3(0, h + 0.7, 0), Vector3(7.6, 3.6, 7.6), R, Vector3.ZERO, 18)
	_knob(T, Vector3(0, h + 2.45, 0), 0.7)
	_door(T, Vector3(0, 0, -3.9), 0.0)
	return [8.8, 8.8, h + 2.6, h + 3.0]


## 10) Soğan kule: silindir gövde + şişkin kubbe (ucu basık tablalı, sivri değil), kuşaklar
static func _t_sogan_kule(T: Dictionary) -> Array:
	var r := 4.4
	var h := 10.5
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 24)
	_band(T, Vector3.ZERO, 3.6, r, 1.0, -1, true)
	_band(T, Vector3.ZERO, 7.6, r, 1.0, -1)
	T["w"].add("cyl", Vector3(0, h, 0), Vector3(r * 2 + 0.7, 0.5, r * 2 + 0.7), WB, Vector3.ZERO, 24)
	var prof := [Vector2(r + 0.1, h), Vector2(r + 1.0, h + 1.6), Vector2(r + 0.8, h + 3.2), Vector2(3.0, h + 4.8), Vector2(1.4, h + 5.9), Vector2(0.0, h + 6.2)]
	_lathe(T["r"], Vector3.ZERO, prof, R, 24)
	_knob(T, Vector3(0, h + 6.05, 0), 0.9)
	_door(T, Vector3(0, 0, -r), 0.0)
	_awning(T, Vector3(0, 0, -r), 0.0, 3.0, 1.5, 2.8)
	return [10.8, 10.8, h + 6.5, h + 6.8]


## 11) Mantar: dar gövde (sap) üstünde taşan şişkin üst kat; üst katta pencere kuşağı, altında ahşap payandalar
static func _t_mantar(T: Dictionary) -> Array:
	var stem := [Vector2(3.6, 0.0), Vector2(3.3, 2.5), Vector2(3.4, 4.6)]
	_lathe(T["w"], Vector3.ZERO, stem, W, 20)
	var cap := [Vector2(3.4, 4.4), Vector2(5.4, 5.4), Vector2(6.2, 7.2), Vector2(5.8, 9.2), Vector2(4.2, 10.8), Vector2(2.0, 11.7), Vector2(0.0, 11.9)]
	_lathe(T["w"], Vector3.ZERO, cap, WL, 24)
	_band(T, Vector3.ZERO, 7.4, _r_at(cap, 7.4), 1.1, -1)
	for k in 6:   # payandalar (sap -> taşkın)
		var a := TAU * (k + 0.5) / 6.0
		var d := _dir(a)
		T["d"].add("box", d * 4.2 + Vector3(0, 4.3, 0), Vector3(0.28, 2.0, 0.28), WOOD, Vector3(38, rad_to_deg(PI - a), 0))
	_knob(T, Vector3(0, 11.8, 0), 0.9)
	_door(T, Vector3(0, 0, -3.55), 0.0)
	_win(T, Vector3.ZERO, 2.6, 3.32, PI * 0.5, 0.6, 1.0)
	_win(T, Vector3.ZERO, 2.6, 3.32, -PI * 0.5, 0.6, 1.0)
	_jar(T, Vector3(2.3, 0, -3.4), 0.8)
	return [12.4, 12.4, 11.9, 12.4]


## 12) Avlu halka: dairesel avlu duvarı (önde kemerli giriş), içinde küçük kubbeli ev, kuyu, gölgelik
static func _t_avlu_halka(T: Dictionary) -> Array:
	var r := 6.3
	var seg := 14
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if absf(wrapf(a, -PI, PI)) < PI / seg:
			continue   # giriş
		var d := _dir(a)
		var L := TAU * r / seg + 0.1
		_blk(T, d * r + Vector3(0, 1.7, 0), Vector3(L, 3.4, 0.9), W, rad_to_deg(PI - a))
		_dsolid(T, d * r + Vector3(0, 3.55, 0), Vector3(L + 0.05, 0.3, 1.2), WB * Color(1.2, 1.18, 1.14), rad_to_deg(PI - a))
	# giriş kemeri (iki ayak + kemer)
	for s in [-1.0, 1.0]:
		_blk(T, Vector3(s * 1.55, 2.0, -r), Vector3(0.9, 4.0, 1.2), WL)
	T["r"].add("halfcyl", Vector3(0, 4.0, -r), Vector3(1.2, 3.2, 4.0), R, Vector3(0, 90, 0), 12)
	# iç ev
	T["w"].add("cyl", Vector3(0, 2.3, 2.0), Vector3(5.2, 4.6, 5.2), WL, Vector3.ZERO, 18)
	T["r"].add("hemi", Vector3(0, 4.6, 2.0), Vector3(5.6, 3.0, 5.6), R, Vector3.ZERO, 18)
	_band(T, Vector3(0, 0, 2.0), 3.2, 2.6, 0.8, 7)
	_knob(T, Vector3(0, 6.05, 2.0), 0.6)
	_door(T, Vector3(0, 0, 2.0 - 2.6), 0.0, 1.3, 2.2)
	# kuyu + gölgelik
	T["d"].add("cyl", Vector3(-2.8, 0.45, -2.4), Vector3(1.5, 0.9, 1.5), WB, Vector3.ZERO, 12)
	T["d"].add("cyl", Vector3(-2.8, 0.92, -2.4), Vector3(1.1, 0.06, 1.1), Color(0.2, 0.3, 0.34), Vector3.ZERO, 12)
	_awning(T, Vector3(2.6, 0, -2.4), PI * 0.5, 2.6, 1.6, 2.6)
	_jar(T, Vector3(3.6, 0, 0.6), 0.9)
	return [13.6, 13.6, 6.4, 6.6]


## 13) Fener ev: silindir gövde, en üst katta taşkın balkon halkası + geniş pencere sırası, alçak geniş kubbe
static func _t_fener_ev(T: Dictionary) -> Array:
	var r := 4.8
	var h := 8.8
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 24)
	_band(T, Vector3.ZERO, 4.0, r, 1.0, -1, true)
	T["w"].add("cyl", Vector3(0, h + 0.2, 0), Vector3(r * 2 + 2.2, 0.4, r * 2 + 2.2), WB, Vector3.ZERO, 24)   # balkon tabanı
	_parapet_ring(T, Vector3.ZERO, h + 0.4, r + 1.0, 0.8, 16)
	var r2 := r - 0.4
	T["w"].add("cyl", Vector3(0, h + 1.9, 0), Vector3(r2 * 2, 3.0, r2 * 2), WL, Vector3.ZERO, 24)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		_win(T, Vector3.ZERO, h + 2.0, r2, a, 1.1, 1.5)
	T["r"].add("hemi", Vector3(0, h + 3.4, 0), Vector3(r * 2 + 1.4, 3.0, r * 2 + 1.4), R, Vector3.ZERO, 22)
	_knob(T, Vector3(0, h + 4.85, 0), 0.8)
	_door(T, Vector3(0, 0, -r), 0.0)
	return [12.0, 12.0, h + 4.9, h + 5.2]


## 14) İkiz davul: farklı boyda iki silindir, aralarında kapalı köprü
static func _t_ikiz_davul(T: Dictionary) -> Array:
	var A := Vector3(-5.2, 0, 0.4)
	var B := Vector3(4.4, 0, -0.2)
	var ra := 3.8
	var rb := 3.2
	var ha := 8.4
	var hb := 12.6
	T["w"].add("cyl", A + Vector3(0, ha * 0.5, 0), Vector3(ra * 2, ha, ra * 2), W, Vector3.ZERO, 22)
	T["w"].add("cyl", B + Vector3(0, hb * 0.5, 0), Vector3(rb * 2, hb, rb * 2), WL, Vector3.ZERO, 22)
	_band(T, A, 3.4, ra, 1.0, -1, true)
	_band(T, B, 4.6, rb, 1.0, 8)
	_band(T, B, 9.6, rb, 1.0, 8)
	T["r"].add("hemi", A + Vector3(0, ha, 0), Vector3(ra * 2 + 0.6, 3.2, ra * 2 + 0.6), R, Vector3.ZERO, 18)
	T["r"].add("hemi", B + Vector3(0, hb, 0), Vector3(rb * 2 + 0.6, 2.8, rb * 2 + 0.6), R, Vector3.ZERO, 18)
	_knob(T, A + Vector3(0, ha + 1.55, 0), 0.7)
	_knob(T, B + Vector3(0, hb + 1.35, 0), 0.6)
	# kapalı köprü (6 m yükseklikte)
	_blk(T, Vector3(-0.3, 6.6, 0.1), Vector3(3.6, 2.4, 2.0), WL)
	T["r"].add("halfcyl", Vector3(-0.3, 7.8, 0.1), Vector3(3.6, 1.4, 2.2), R, Vector3.ZERO, 10)
	_win(T, Vector3(-0.3, 0, 0.1), 6.7, 1.0, 0.0, 0.8, 0.8)
	_door(T, A + Vector3(0, 0, -ra), 0.0)
	_door(T, B + Vector3(0, 0, -rb), 0.0, 1.3, 2.2)
	_awning(T, A + Vector3(0, 0, -ra), 0.0, 2.8, 1.4, 2.7)
	return [17.0, 8.4, hb + 1.4, hb + 1.6]


## 15) Fırın (yumurta): yüksek katener kubbe gövde, dikey yarık sıraları, üç yanında yarım kubbe payanda, baca
static func _t_firin(T: Dictionary) -> Array:
	var prof := [Vector2(5.0, 0.0), Vector2(5.3, 2.2), Vector2(5.0, 5.0), Vector2(4.0, 8.0), Vector2(2.4, 10.6), Vector2(0.9, 11.9), Vector2(0.0, 12.1)]
	_lathe(T["w"], Vector3.ZERO, prof, W, 26)
	for a in [PI * 0.5, PI, PI * 1.5]:
		var d := _dir(a)
		T["w"].add("hemi", d * 4.7, Vector3(4.4, 5.2, 4.4), WB * Color(1.15, 1.14, 1.12), Vector3.ZERO, 14)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		for yy in [3.4, 6.4]:
			if absf(wrapf(a, -PI, PI)) < 0.5 and yy < 4.0:
				continue
			_win(T, Vector3.ZERO, yy, _r_at(prof, yy), a, 0.45, 1.6)
	T["w"].add("cyl", Vector3(0, 8.6, 0), Vector3(7.6, 0.6, 7.6), WB, Vector3.ZERO, 22)
	T["d"].add("cyl", Vector3(1.0, 12.0, 0.6), Vector3(0.7, 1.6, 0.7), CLAY, Vector3.ZERO, 8)
	T["d"].add("cyl", Vector3(1.0, 12.85, 0.6), Vector3(1.1, 0.16, 1.1), CLAY_D, Vector3.ZERO, 8)
	_door(T, Vector3(0, 0, -5.25), 0.0, 1.7, 2.5)
	_jar(T, Vector3(2.6, 0, -5.0), 1.0)
	_jar(T, Vector3(-2.8, 0, -4.8), 0.8)
	return [14.4, 14.4, 12.2, 13.0]


## 16) Dükkânlı ev: altta geniş kemerli dükkân (tezgâh, mallar, geniş tente, renkli levha), üstte şişkin konut katı
static func _t_dukkan(T: Dictionary) -> Array:
	var w := 11.0
	var d := 8.4
	var h := 4.6
	T["w"].soft = 0.6
	_blk(T, Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	T["w"].soft = 0.35
	# dükkân ağzı: geniş koyu kemer + tezgâh
	T["d"].add("box", Vector3(0, 1.6, -d * 0.5 + 0.03), Vector3(6.4, 3.2, 0.2), DARK)
	T["d"].add("cyl", Vector3(0, 3.2, -d * 0.5 + 0.03), Vector3(6.4, 0.2, 2.4), DARK, Vector3(90, 0, 0), 16)
	_dsolid(T, Vector3(0, 0.55, -d * 0.5 - 0.5), Vector3(6.0, 1.1, 0.8), WOOD)
	for k in 4:
		_jar(T, Vector3(-2.2 + k * 1.45, 1.1, -d * 0.5 - 0.5), 0.55)
	_awning(T, Vector3(0, 0, -d * 0.5), 0.0, 8.0, 2.6, 3.7)
	# levha: kumaş renk şeritli tahta
	T["d"].add("box", Vector3(0, 4.15, -d * 0.5 - 0.12), Vector3(4.0, 0.7, 0.12), WOOD_D)
	T["d"].add("box", Vector3(0, 4.15, -d * 0.5 - 0.2), Vector3(3.4, 0.4, 0.05), T["cloth"])
	# üst konut katı (şişkin)
	var prof := [Vector2(3.6, h), Vector2(4.6, h + 1.6), Vector2(4.8, h + 3.2), Vector2(4.0, h + 5.0), Vector2(2.2, h + 6.2), Vector2(0.0, h + 6.5)]
	_lathe(T["w"], Vector3(0.6, 0, 0.8), prof, WL, 22)
	_band(T, Vector3(0.6, 0, 0.8), h + 2.6, _r_at(prof, h + 2.6), 1.0, 10)
	_knob(T, Vector3(0.6, h + 6.4, 0.8), 0.8)
	_ladder(T, Vector3(-w * 0.5, 0, 1.8), -PI * 0.5, h + 0.2)
	for x in [-4.2, 4.2]:
		_win(T, Vector3(x, 0, 0), 2.6, d * 0.5, 0.0, 0.8, 1.0)
	return [w + 0.6, d + 2.6, h + 6.5, h + 6.9]


## 17) Sarnıçlı ev: alçak geniş davul + çatıda ayaklı büyük kil su sarnıcı, inen borular, küçük kubbe
static func _t_sarnic(T: Dictionary) -> Array:
	var r := 6.2
	var h := 4.6
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 26)
	_band(T, Vector3.ZERO, 2.6, r, 1.0, -1, true)
	_parapet_ring(T, Vector3.ZERO, h, r, 0.7, 14)
	T["w"].add("cyl", Vector3(0, h + 0.02, 0), Vector3(r * 2 + 0.3, 0.2, r * 2 + 0.3), WB, Vector3.ZERO, 26)
	# sarnıç: dört ayak + kil gövde + kapak + kuşak
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		T["d"].add("box", Vector3(1.4 + s.x * 1.3, h + 0.8, 1.2 + s.y * 1.3), Vector3(0.3, 1.6, 0.3), WOOD_D)
	T["d"].add("cyl", Vector3(1.4, h + 3.0, 1.2), Vector3(3.8, 2.8, 3.8), CLAY, Vector3.ZERO, 16)
	T["d"].add("hemi", Vector3(1.4, h + 4.4, 1.2), Vector3(3.9, 1.0, 3.9), CLAY_D, Vector3.ZERO, 16)
	T["d"].add("cyl", Vector3(1.4, h + 2.2, 1.2), Vector3(3.95, 0.25, 3.95), WOOD_D, Vector3.ZERO, 16)
	var tp := PackedVector3Array()
	for k in 12:
		var a := TAU * k / 12.0
		for yy in [h + 1.6, h + 4.9]:
			tp.append(Vector3(1.4 + sin(a) * 1.9, yy, 1.2 + cos(a) * 1.9))
	T["solid"].append(tp)
	T["d"].add("cyl", Vector3(3.3, h + 0.2, 1.2), Vector3(0.22, 3.6, 0.22), METAL, Vector3(0, 0, 0), 6)
	T["d"].add("cyl", Vector3(6.25, h * 0.5, 0.0), Vector3(0.22, h, 0.22), METAL, Vector3.ZERO, 6)   # dış boru
	T["w"].add("cyl", Vector3(-2.4, h + 1.2, -1.0), Vector3(2.4, 2.4, 2.4), WL, Vector3.ZERO, 14)
	T["r"].add("hemi", Vector3(-2.4, h + 2.4, -1.0), Vector3(2.6, 1.4, 2.6), R, Vector3.ZERO, 14)
	_door(T, Vector3(0, 0, -r), 0.0)
	_awning(T, Vector3(0, 0, -r), 0.0, 3.2, 1.6, 2.9)
	return [12.8, 12.8, h + 4.9, h + 5.0]


## 18) Gözetleme evi: kerpiç taban, arka köşeden yükselen gözetleme silindiri (tepede pencere halkası, bez sancak)
static func _t_gozetleme(T: Dictionary) -> Array:
	var w := 10.0
	var d := 8.0
	var h := 5.0
	T["w"].soft = 0.6
	_blk(T, Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	T["w"].soft = 0.35
	_blk(T, Vector3(0, h - 0.2, 0), Vector3(w + 0.4, 0.4, d + 0.4), WB)
	_vigas(T, Vector3(-w * 0.5, h - 0.9, -d * 0.5), Vector3(w * 0.5, h - 0.9, -d * 0.5), 0.0, 6)
	var tc := Vector3(2.6, 0, 1.8)
	var tr := 2.5
	var th := 12.0
	T["w"].add("cyl", tc + Vector3(0, th * 0.5, 0), Vector3(tr * 2, th, tr * 2), WL, Vector3.ZERO, 18)
	T["w"].add("cyl", tc + Vector3(0, th - 0.8, 0), Vector3(tr * 2 + 1.2, 1.6, tr * 2 + 1.2), W, Vector3.ZERO, 18)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		_win(T, tc, th - 0.8, tr + 0.6, a, 0.9, 0.8, false, false)
	T["r"].add("hemi", tc + Vector3(0, th, 0), Vector3(tr * 2 + 1.4, 2.0, tr * 2 + 1.4), R, Vector3.ZERO, 18)
	# sancak: kısa direk + bez (sivri yok: direk ucu top)
	T["d"].add("cyl", tc + Vector3(0, th + 1.6, 0), Vector3(0.14, 2.4, 0.14), WOOD, Vector3.ZERO, 6)
	T["d"].add("sphere", tc + Vector3(0, th + 2.85, 0), Vector3(0.3, 0.3, 0.3), WOOD_D, Vector3.ZERO, 8)
	T["d"].add("box", tc + Vector3(0.75, th + 2.2, 0), Vector3(1.4, 0.9, 0.04), T["cloth"])
	_dsolid(T, Vector3(-1.6, h + 0.4, -d * 0.5 + 0.2), Vector3(w - 3.2, 0.8, 0.4), W)
	_ladder(T, Vector3(-3.8, 0, -d * 0.5), 0.0, h + 0.4)
	_door(T, Vector3(0.6, 0, -d * 0.5), 0.0)
	_win(T, Vector3(-2.4, 0, 0), 2.6, d * 0.5, 0.0, 0.9, 1.0)
	_win(T, Vector3(3.4, 0, 0), 2.6, d * 0.5, 0.0, 0.9, 1.0)
	return [w + 0.6, d + 0.6, th + 1.0, th + 3.0]


## 19) Yonca: üç şişkin kubbeli gövde üçgen dizilimde, ortada daha yüksek dördüncü; birleşik çok loblu ev
static func _t_yonca(T: Dictionary) -> Array:
	var lobes := [Vector3(-3.0, 0, -1.4), Vector3(3.0, 0, -1.4), Vector3(0, 0, 2.6)]
	for k in lobes.size():
		var c: Vector3 = lobes[k]
		var prof := [Vector2(3.4, 0.0), Vector2(3.8, 1.8), Vector2(3.6, 3.8), Vector2(2.7, 5.6), Vector2(1.3, 6.6), Vector2(0.0, 6.8)]
		_lathe(T["w"], c, prof, W if k != 2 else WL, 20)
		_band(T, c, 2.6, _r_at(prof, 2.6), 0.9, 6)
		_knob(T, c + Vector3(0, 6.7, 0), 0.55)
	var mid := [Vector2(2.8, 3.0), Vector2(3.0, 5.4), Vector2(2.4, 7.8), Vector2(1.2, 9.0), Vector2(0.0, 9.2)]
	_lathe(T["w"], Vector3(0, 0, 0), mid, WL, 18)
	_knob(T, Vector3(0, 9.1, 0), 0.7)
	_door(T, Vector3(0, 0, -2.2), 0.0, 1.5, 2.3)
	T["w"].add("box", Vector3(0, 1.6, -2.0), Vector3(3.0, 3.2, 1.6), W)
	_awning(T, Vector3(0, 0, -2.8), 0.0, 3.0, 1.5, 2.8)
	_jar(T, Vector3(-1.6, 0, -4.6), 0.8)
	return [13.0, 12.4, 9.2, 9.6]


## 20) Tonoz: uzun beşik tonoz çatılı kerpiç ev, yuvarlak uçlar, sıra pencereler, kil bacalar
static func _t_tonoz(T: Dictionary) -> Array:
	var L := 11.0
	var w := 7.4
	var h := 3.0
	T["w"].soft = 0.5
	_blk(T, Vector3(0, h * 0.5, 0), Vector3(L, h, w))
	T["w"].soft = 0.35
	T["r"].add("halfcyl", Vector3(0, h, 0), Vector3(L, w + 0.6, w + 0.6), R, Vector3.ZERO, 18)
	for s in [-1.0, 1.0]:   # yuvarlak uçlar (yarım kubbe)
		T["w"].add("cyl", Vector3(s * L * 0.5, h * 0.5, 0), Vector3(w, h, w), W, Vector3.ZERO, 18)
		T["r"].add("hemi", Vector3(s * L * 0.5, h, 0), Vector3(w + 0.6, w * 0.5 + 0.3, w + 0.6), R, Vector3.ZERO, 18)
	T["w"].add("box", Vector3(0, h + 0.05, 0), Vector3(L + w, 0.3, w + 0.8), WB)
	for x in [-3.6, -1.2, 3.6]:
		_win(T, Vector3(x, 0, 0), 1.8, w * 0.5, 0.0, 0.8, 1.1)
		_win(T, Vector3(x, 0, 0), 1.8, w * 0.5, PI, 0.8, 1.1)
	_door(T, Vector3(1.2, 0, -w * 0.5), 0.0, 1.5, 2.3)
	_awning(T, Vector3(1.2, 0, -w * 0.5), 0.0, 3.0, 1.5, 2.8)
	for x in [-2.0, 3.0]:
		T["d"].add("cyl", Vector3(x, h + w * 0.5 + 0.2, 0.6), Vector3(0.6, 1.4, 0.6), CLAY, Vector3.ZERO, 8)
		T["d"].add("cyl", Vector3(x, h + w * 0.5 + 0.95, 0.6), Vector3(0.95, 0.14, 0.95), CLAY_D, Vector3.ZERO, 8)
	_jar(T, Vector3(-3.0, 0, -4.2), 0.9)
	return [L + w + 0.6, w + 3.0, h + w * 0.5 + 0.3, h + w * 0.5 + 1.0]


# ------------------------------------------------------------------ yerleştirici
## KPlacer: yıkım kaydına (WorldDamage) eski HouseKit şablonunun dizini yazılır (çökme görüntüsü / boyu), mesh bu şablondan
class SPlacer extends KH.KPlacer:
	func _init(r, k := "") -> void:
		super(r, k)
		roof_plain = true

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
