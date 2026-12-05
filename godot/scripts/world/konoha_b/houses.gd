extends RefCounted
## Konoha konut evleri — elle 3B (2026-12-03). Builder._house_body'nin "konoha" dalı buraya yönlenir (OLDB / OLDH = eski yol).
##
## TEMEL = ESKİ HouseKit ŞABLONLARI (2026-12-03, kullanıcı: "kendi yaptıklarına bak, onları geliştir"): 70 şablonun her biri eski
## kodun birebir kopyasıyla (aynı tohum / rng sırası) üretilir -> aynı silüet, kat, cephe düzeni, renkli şerit, tabela, balkon, klima,
## çatı. Değişen yalnız 3B işçilik (aşağıda "şablon üretimi" başlığı). Sivri uç yok (anten / dikme / sivri koni kaldırıldı).
##
## PERFORMANS YOLU AYNI: şablon + MultiMesh (HouseKit.Placer.finish ile aynı düğüm yapısı: detay 260 m, uzakta hücre başına
## birleşik kabuk). HouseKit.templates listesine EKLENMEZ; yerleşim (_pick_template, house_ti) eski şablonların w / d'siyle aynı.
## Paylaşılan köy rng'si eski yoldaki sırayla tüketilir (renk + şablon seçimi) -> aynı ev aynı yerde aynı renkte.
## Kapı: eski DoorKit.jp_template, aynı yerde (ön cephe -Z ortası).

const WOOD := Color(0.42, 0.28, 0.18)      # eski house_variety / HouseKit renkleri (birebir)
const WOOD_D := Color(0.3, 0.2, 0.13)
const WOOD_L := Color(0.6, 0.44, 0.28)
const DARK := Color(0.2, 0.15, 0.12)
const STONE := Color(0.55, 0.53, 0.5)
const STONE_L := Color(0.68, 0.66, 0.62)
const BRICK := Color(0.62, 0.32, 0.24)
const GLASS := Color(0.55, 0.72, 0.85)
const SHOJI := Color(0.95, 0.92, 0.82)
const HV = preload("res://scripts/world/house_variety.gd")
const SILL := Color(0.74, 0.71, 0.66)
const CLOTHES := [Color(0.9, 0.9, 0.95), Color(0.3, 0.45, 0.75), Color(0.85, 0.35, 0.3), Color(0.95, 0.8, 0.4), Color(0.45, 0.7, 0.45)]
const VCLOTHES := CLOTHES
const KCLOTHES := [Color(0.85, 0.3, 0.25), Color(0.95, 0.95, 0.92), Color(0.3, 0.45, 0.75), Color(0.95, 0.8, 0.3), Color(0.4, 0.62, 0.4)]

## Eski yoldaki Konoha mahalle paletleri (builder.gd, 2026-11-24) — aynı renkler, aynı rng sırası
const PAL_R := [
	[Color(0.93, 0.56, 0.2), Color(0.95, 0.62, 0.25), Color(0.88, 0.48, 0.18), Color(0.82, 0.32, 0.2)],
	[Color(0.4, 0.6, 0.85), Color(0.33, 0.52, 0.78), Color(0.35, 0.62, 0.58), Color(0.93, 0.56, 0.2)],
	[Color(0.42, 0.66, 0.42), Color(0.36, 0.58, 0.4), Color(0.95, 0.62, 0.25), Color(0.35, 0.62, 0.58)],
	[Color(0.82, 0.3, 0.22), Color(0.72, 0.22, 0.2), Color(0.93, 0.56, 0.2), Color(0.4, 0.6, 0.85)],
	[Color(0.95, 0.62, 0.25), Color(0.4, 0.6, 0.85), Color(0.42, 0.66, 0.42), Color(0.82, 0.32, 0.2), Color(0.3, 0.58, 0.62)],
]
const PAL_W := [
	[Color(0.9, 0.84, 0.72), Color(0.92, 0.8, 0.68), Color(0.88, 0.78, 0.64)],
	[Color(0.84, 0.86, 0.86), Color(0.8, 0.85, 0.9), Color(0.88, 0.86, 0.8)],
	[Color(0.84, 0.88, 0.76), Color(0.88, 0.86, 0.72), Color(0.8, 0.84, 0.74)],
	[Color(0.9, 0.8, 0.76), Color(0.88, 0.84, 0.76), Color(0.86, 0.76, 0.72)],
	[Color(0.9, 0.86, 0.74), Color(0.85, 0.82, 0.86), Color(0.86, 0.88, 0.8)],
]

static var templates: Array = []
static var _mx := Mutex.new()
static var max_tri := 0


# ------------------------------------------------------------------ köy girişi
## Builder._house_body'den: Konoha evi kur. Eski yolun rng tüketimi birebir korunur. true = kuruldu.
static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	rng.randi()   # eski: walls[] varsayılanı
	rng.randi()   # eski: roofs[] varsayılanı
	var dist = absi(hash(Vector2i(floori(x / 150.0), floori(n / 150.0)))) % 5
	var own = rng.randf() < 0.75
	var pr: Array = PAL_R[dist] if own else PAL_R[rng.randi() % PAL_R.size()]
	var pw: Array = PAL_W[dist] if own else PAL_W[rng.randi() % PAL_W.size()]
	var rcol: Color = pr[rng.randi() % pr.size()]
	var wcol: Color = pw[rng.randi() % pw.size()]
	var kp = _placer(b)
	# eski Placer.add: arsaya sığan şablonlardan biri (seçim, şablon zorlanmış olsa da rng'yi tüketir)
	var fit: Array = []
	var small = 0
	for k in HouseKit.templates.size():
		var tk: Dictionary = HouseKit.templates[k]
		if float(tk["w"]) <= wdt and float(tk["d"]) <= dep:
			fit.append(k)
		if float(tk["w"]) < float(HouseKit.templates[small]["w"]):
			small = k
	var ti: int = fit[rng.randi() % fit.size()] if not fit.is_empty() else small
	if b.house_ti >= 0:
		ti = b.house_ti
	b.house_ti = -1
	kp.kadd(b.w(Vector3(x, 0, n)), yaw, wcol, rcol, ti)
	b.last_house = HouseKit.templates[ti]   # yerleşim / peyzaj (ayak izi, "cols" doluluğu) eski şablonun verisiyle: köy dizilimi birebir aynı kalır
	return true


static func _placer(b):
	if b.placer != null and b.placer.has_method("kadd"):
		return b.placer
	var kp = KPlacer.new(b.root, b.key)
	kp.view = b.view_dist
	kp.pack_chance = 0.0
	kp.tpl = templates
	if b.placer != null:
		kp.inner = b.placer   # aynı köyde önce kurulmuş başka stil evler: onların yerleştiricisi de bitirilir
	b.placer = kp
	return kp


static func ensure() -> void:
	if not templates.is_empty():
		return
	_mx.lock()
	if templates.is_empty():
		HouseKit.ensure()
		templates = _make_all()
		for t in templates:
			max_tri = maxi(max_tri, int(t["tris"]))
	_mx.unlock()


# ------------------------------------------------------------------ önizleme
## 12 ev, farklı türler ve renkler yan yana (iki sıra, ön cephe dn yönünde). Önizleme / denetim araçları yalnız MeshInstance3D
## gördüğü için burada her ev renkleri gömülü tek mesh olarak konur; çarpışma köydekiyle aynı işlevden (kadd).
static func build(b, x: float, n: float, dn: float) -> void:
	var t0 = Time.get_ticks_msec()
	templates.clear()
	ensure()
	print("BP houses sablon %d adet, %d ms, en cok %d ucgen/ev" % [templates.size(), Time.get_ticks_msec() - t0, max_tri])
	var tot_o = 0
	var tot_n = 0
	for i in templates.size():
		var to = 0
		for part in ["walls", "roof", "detail"]:
			var m: ArrayMesh = HouseKit.templates[i][part]
			for si in m.get_surface_count():
				to += m.surface_get_array_index_len(si) / 3
		tot_o += to
		tot_n += int(templates[i]["tris"])
	print("BP ucgen ortalama eski %d yeni %d" % [tot_o / templates.size(), tot_n / templates.size()])
	# eski türlerden 12 ayrı örnek: şeritli / tabelalı / balkonlu / kuleli / su depolu / apartman / dükkân / kule / kubbe
	var pick: Array = [2, 3, 15, 26, 29, 31, 34, 40, 51, 53, 54, 60]
	var kp = KPlacer.new(b.root, b.key)
	kp.tpl = templates
	var rng = RandomNumberGenerator.new()
	for k in pick.size():
		rng.seed = 100 + k
		var dist = k % 5
		var rcol: Color = PAL_R[dist][rng.randi() % PAL_R[dist].size()]
		var wcol: Color = PAL_W[dist][rng.randi() % PAL_W[dist].size()]
		var lx = x + (k % 6 - 2.5) * 32.0
		var ln = n + (k / 6) * 30.0 * -dn
		kp.kadd(b.w(Vector3(lx, 0, ln)), 0.0 if dn < 0.0 else 180.0, wcol, rcol, int(pick[k]))
		print("BP ev %d sablon %d %s kat %d ucgen %d" % [k, pick[k], templates[pick[k]]["kind"], templates[pick[k]]["floors"], templates[pick[k]]["tris"]])
	kp.preview_meshes()


# ------------------------------------------------------------------ şablon üretimi
## 2026-12-03 (kullanıcı: "kendi yaptıklarına bak, onları geliştir", "Disney şatosu gibi sipsivri yapma"): şablonlar ESKİ
## HouseKit şablonlarının BİREBİR kodundan üretilir (house_variety.make + HouseKit._make / _make_round kopyası, aynı tohum 4242,
## aynı rng sırası) -> aynı plan, kat, cephe düzeni, şerit, tabela, balkon, klima, çatı biçimi. Değişen yalnız işçilik:
## yumuşak kenarlı kütleler (UMB), duvardan taşan kasa + denizlikli derin pencere, gerçek balkon (yan korkuluk, konsol),
## ayrık levha tabela + kollar, kalın başlıklı parapet, kuşaklı su deposu, kelepçeli boru, merdiven taşıyıcısı.
## Sivri uçlar kaldırıldı: anten, kule tepe dikmeleri, kubbe dikmesi; kule üst konileri aynı eğimde KESİK koni.

## Yumuşak kenarlı MB: büyük kutular add_soft'a gider; her add / add_xf parçasının köşe aralığı kaydedilir (dışbükey çarpışma).
class UMB extends MB:
	var soft := 0.0
	var min_big := 1.0
	var cheap := false   # true: 44 üçgenlik pah + yumuşak normal (detay parçaları; add_soft 108 üçgen)
	var parts: Array = []
	var _in := false

	func add(kind: String, pos: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, seg := 8) -> void:
		if _in:
			super.add(kind, pos, size, col, rot, seg)
			return
		_in = true
		var st := verts.size()
		var mn := minf(absf(size.x), minf(absf(size.y), absf(size.z)))
		var mx := maxf(absf(size.x), maxf(absf(size.y), absf(size.z)))
		if kind == "box" and soft > 0.0 and mx >= min_big and mn >= 0.08:
			var bas := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
			var r := minf(soft, mn * 0.3)
			if cheap:
				add_bevel(pos, size, r, col, bas)
				var inner := size * 0.5 - Vector3(r, r, r)
				var inv := bas.inverse()
				for k in range(st, verts.size()):   # pah yüzlerinde yumuşak geçiş: normal köşenin iç kutuya uzaklık yönü
					var q: Vector3 = inv * (verts[k] - pos)
					var dd := q - q.clamp(-inner, inner)
					if dd.length() > 0.0001:
						normals[k] = (bas * dd.normalized()).normalized()
			else:
				add_soft(pos, size, r, col, bas, 1)
		else:
			super.add(kind, pos, size, col, rot, seg)
		parts.append([st, verts.size()])
		_in = false

	func add_xf(kind: String, xf: Transform3D, col: Color, seg := 8) -> void:
		if _in:
			super.add_xf(kind, xf, col, seg)
			return
		_in = true
		var st := verts.size()
		super.add_xf(kind, xf, col, seg)
		parts.append([st, verts.size()])
		_in = false

	func hull(rg: Array) -> ConvexPolygonShape3D:
		var seen := {}
		var pts := PackedVector3Array()
		for k in range(int(rg[0]), int(rg[1])):
			var v: Vector3 = verts[k]
			var key = Vector3i(roundi(v.x * 50.0), roundi(v.y * 50.0), roundi(v.z * 50.0))
			if not seen.has(key):
				seen[key] = true
				pts.append(v)
		var sh = ConvexPolygonShape3D.new()
		sh.points = pts
		return sh


static var _xcols: Array = []   # yardımcıların ek kutu çarpışmaları [merkez, boyut, x eğimi] (şablon başına sıfırlanır)
static var _xhull: Array = []   # yardımcıların görünen parçadan dışbükey çarpışmaları


## 70 şablon, HouseKit ile dizin dizine aynı tür (aynı tohum, aynı rng sırası)
static func _make_all() -> Array:
	var out: Array = []
	var rng = RandomNumberGenerator.new()
	rng.seed = 4242
	var bad = 0
	for i in HouseKit.templates.size():
		_xcols = []
		_xhull = []
		var t: Dictionary = _v_make(rng, i) if i < 50 else _k_make(rng, i)
		var o: Dictionary = HouseKit.templates[i]
		if absf(float(t["h"]) - float(o["h"])) > 0.01 or (i >= 50 and absf(float(t["w"]) - float(o["w"])) > 0.01):
			bad += 1
		out.append(_conv(i, t, o))
	if bad > 0:
		push_warning("konoha houses: %d sablon eski ile ayni olcude degil" % bad)
	return out


## Eski biçimli şablon sözlüğünü KPlacer biçimine çevir: köşe dizileri (uzak kabuk birleştirme), çarpışma şekilleri
static func _conv(i: int, t: Dictionary, o: Dictionary) -> Dictionary:
	var walls: UMB = t["mbs"][0]
	var roof: UMB = t["mbs"][1]
	var det: UMB = t["mbs"][2]
	var shapes: Array = []
	for rg in walls.parts:   # her duvar kütlesi kendi görünen köşelerinden (yumuşak köşe / silindir: teğet görünmez duvar yok)
		shapes.append([walls.hull(rg), Transform3D.IDENTITY])
	if i >= 50:   # HouseKit türleri: çatı parçaları kendi köşelerinden
		for rg in roof.parts:
			shapes.append([roof.hull(rg), Transform3D.IDENTITY])
	else:         # house_variety: çatı parça şekilleri (eski kod)
		shapes.append([t["roof_shape"], Transform3D.IDENTITY])
		for es in t.get("extra_shapes", []):
			shapes.append([es, Transform3D.IDENTITY])
	for c in t["cols"] + _xcols:
		var sh = BoxShape3D.new()
		sh.size = c[1]
		shapes.append([sh, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(c[2]))), c[0])])
	for hp in _xhull:
		var sh2 = ConvexPolygonShape3D.new()
		sh2.points = hp
		shapes.append([sh2, Transform3D.IDENTITY])
	var tris = 0
	var arrs := {}
	for k in [[walls, "walls"], [roof, "roof"], [det, "detail"]]:
		var mb: MB = k[0]
		tris += mb.idx.size() / 3
		arrs[k[1]] = [mb.verts, mb.normals, mb.colors, mb.idx]
	arrs["win"] = HouseKit.win_arr(det)
	var kind: String = str(t.get("plan", ""))
	if i >= 50:
		kind = ["kasaba", "kasaba3", "apartman", "dukkan", "dar", "kule", "kubbe"][clampi(int(t["arch"]), 0, 6)]
	return {"arr": arrs, "walls": t["walls"], "roof": t["roof"], "detail": t["detail"],
		"w": float(o["w"]), "d": float(o["d"]), "h": float(t["h"]), "roof_top": float(t["roof_top"]), "shapes": shapes, "cols": [],
		"arch": int(t.get("arch", 0)), "kind": kind, "floors": roundi((float(t["h"]) - 0.5) / 3.5), "tris": tris}


# ------------------------------------------------------------------ işçilik yardımcıları (şablon uzayı, ön -Z)
static func _rod(mb: MB, a: Vector3, e: Vector3, dia: float, col: Color, seg := 6) -> void:
	var y = e - a
	var L = y.length()
	if L < 0.01:
		return
	y /= L
	var ref = Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT
	var xx = ref.cross(y).normalized()
	var zz = xx.cross(y).normalized()
	mb.add_xf("cyl", Transform3D(Basis(xx * dia, y * L, zz * dia), (a + e) * 0.5), col, seg)


## Yatay boru halka (silindir gövde kuşağı / koni kiremit sırası): merkez, halka yarıçapı R, boru yarıçapı rt
static func _ring(mb: MB, c: Vector3, R: float, rt: float, col: Color, seg := 18, rs := 5) -> void:
	var base = mb.verts.size()
	for i in seg + 1:
		var a = TAU * i / seg
		var dirv = Vector3(sin(a), 0, cos(a))
		for j in rs + 1:
			var b2 = TAU * j / rs
			var nrm = dirv * cos(b2) + Vector3.UP * sin(b2)
			mb.verts.append(c + dirv * R + nrm * rt)
			mb.normals.append(nrm)
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
	for i in seg:
		for j in rs:
			var v0 = base + i * (rs + 1) + j
			var v1 = v0 + rs + 1
			mb.idx.append_array([v0, v0 + 1, v1, v0 + 1, v1 + 1, v1])


## Pencere (HouseKit._window ile AYNI rng tüketimi ve aynı yer / boy): cam duvar yüzünde, çevresinde 22 cm taşan kasa,
## üstte lento, altta taşan denizlik -> derin pencere boşluğu. Shoji kayıtları, küçük saçak / kepenk eskisi gibi.
static func _window(b: MB, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var r = Basis(Vector3.UP, deg_to_rad(yaw))
	var fwd = r * Vector3(0, 0, -1)
	var right = r * Vector3(1, 0, 0)
	if absf(absf(yaw) - 90.0) < 1.0:   # eski kod yan pencereleri içe bakan yönle verir (eski kasa simetrikti, fark edilmiyordu)
		r = Basis(Vector3.UP, deg_to_rad(yaw + 180.0))
		fwd = -fwd
		right = -right
	var shoji = rng.randf() < 0.5
	HouseKit.win_quad(b, p, fwd, 0.045, SHOJI if shoji else GLASS)
	b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(1.3, 1.15, 0.04)), p + fwd * 0.03), SHOJI if shoji else GLASS)
	for sx in [-1.0, 1.0]:   # yan kasalar
		b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(0.14, 1.39, 0.22)), p + right * sx * 0.72 + fwd * 0.11), WOOD)
	b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(1.72, 0.16, 0.26)), p + Vector3(0, 0.655, 0) + fwd * 0.13), WOOD)   # lento
	b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(1.82, 0.1, 0.36)), p + Vector3(0, -0.63, 0) + fwd * 0.18), SILL)   # denizlik
	b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(0.05, 1.15, 0.04)), p + fwd * 0.07), DARK)
	if shoji:
		for k in [-1.0, 1.0]:
			b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(1.3, 0.03, 0.04)), p + fwd * 0.07 + Vector3(0, k * 0.3, 0)), DARK)
	if rng.randf() < 0.35:  # küçük saçak (kasanın önüne)
		b.add_xf("box", Transform3D(Basis(right, deg_to_rad(18)) * r * Basis.from_scale(Vector3(1.9, 0.1, 0.75)), p + Vector3(0, 0.9, 0) + fwd * 0.45), Color(0.35, 0.3, 0.28))
	elif rng.randf() < 0.3:  # kepenkler (kasanın iki yanında)
		for sx in [-1.0, 1.0]:
			b.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(0.35, 1.3, 0.06)), p + right * sx * 1.0 + fwd * 0.06), WOOD.lightened(0.1))


## Balkon (eski: döşeme + ön dikmeler + küpeşte): kalın yumuşak döşeme, ön + YAN korkuluk, alt kayıt, iki konsol.
## base: balkonun duvar yüzündeki orta noktası (y = döşeme ortası), dışarı -Z
static func _balcony(det: MB, _cols: Array, base: Vector3, bw: float, dp: float, slab: Color, post: Color, rail: Color) -> void:
	var fz = base.z - dp + 0.05
	det.add("box", base + Vector3(0, 0, -dp * 0.5), Vector3(bw, 0.22, dp), slab)
	var nr = maxi(2, int(bw / 0.9))
	for k in nr + 1:
		det.add("box", Vector3(base.x - bw * 0.5 + 0.05 + k * (bw - 0.1) / nr, base.y + 0.55, fz), Vector3(0.08, 0.9, 0.08), post)
	det.add("box", Vector3(base.x, base.y + 0.98, fz), Vector3(bw + 0.04, 0.12, 0.14), rail)    # küpeşte
	det.add("box", Vector3(base.x, base.y + 0.25, fz), Vector3(bw, 0.06, 0.06), rail)          # alt kayıt
	for sx in [-1.0, 1.0]:
		var xx = base.x + sx * (bw * 0.5 - 0.02)
		det.add("box", Vector3(xx, base.y + 0.98, base.z - dp * 0.5), Vector3(0.12, 0.12, dp), rail)   # yan küpeşte
		det.add("box", Vector3(xx, base.y + 0.55, base.z - dp * 0.5), Vector3(0.07, 0.9, 0.07), post)
		det.add("box", Vector3(base.x + sx * bw * 0.32, base.y - 0.34, base.z - dp * 0.3), Vector3(0.14, 0.46, dp * 0.6), slab.darkened(0.15))   # konsol
		_xcols.append([Vector3(xx, base.y + 0.6, base.z - dp * 0.5), Vector3(0.12, 1.0, dp), 0.0])
	_xcols.append([Vector3(base.x, base.y + 0.6, fz), Vector3(bw + 0.04, 1.0, 0.14), 0.0])


## Su deposu (eski: 4 ayak + silindir + kapak): ayaklar, ayak bağı platformu, depo, iki çember kuşak, basık kapak.
## base: çatı üst yüzü (y)
static func _tank(det: MB, _cols: Array, base: Vector3) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			det.add("box", base + Vector3(sx * 0.8, 0.6, sz * 0.8), Vector3(0.15, 1.2, 0.15), DARK)
			_xcols.append([base + Vector3(sx * 0.8, 0.6, sz * 0.8), Vector3(0.15, 1.2, 0.15), 0.0])
	det.add("box", base + Vector3(0, 1.16, 0), Vector3(2.3, 0.12, 2.3), DARK)
	_xcols.append([base + Vector3(0, 1.16, 0), Vector3(2.3, 0.12, 2.3), 0.0])
	var st = det.verts.size()
	det.add_grad("cyl", base + Vector3(0, 2.3, 0), Vector3(2.6, 2.2, 2.6), Color(0.7, 0.74, 0.78), Color(0.5, 0.53, 0.58), Vector3.ZERO, 14)
	det.add("frustum", base + Vector3(0, 3.55, 0), Vector3(2.75, 0.3, 2.75), Color(0.45, 0.47, 0.5), Vector3.ZERO, 14)
	var pts := PackedVector3Array()
	for k in range(st, det.verts.size()):
		pts.append(det.verts[k])
	_xhull.append(pts)
	for yy in [1.75, 2.85]:
		_ring(det, base + Vector3(0, yy, 0), 1.3, 0.06, Color(0.42, 0.44, 0.47), 14, 3)


## Yağmur borusu (eski: tek silindir): boru + kelepçeler + üstte çatıya dirsek + altta ağız
static func _pipe(det: MB, base: Vector3, h: float, inw: Vector3) -> void:
	var pc = Color(0.55, 0.57, 0.6)
	det.add("cyl", base + Vector3(0, h * 0.5, 0), Vector3(0.22, h, 0.22), pc, Vector3.ZERO, 6)
	var n = maxi(2, int(h / 3.0))
	for k in n:
		det.add("box", base + Vector3(0, 1.5 + k * (h - 2.0) / maxf(1.0, n - 1.0), 0) + inw * 0.08, Vector3(0.3, 0.08, 0.3), pc.darkened(0.25))
	det.add("box", base + Vector3(0, h - 0.05, 0) + inw * 0.12, Vector3(0.24 + absf(inw.x) * 0.24, 0.2, 0.24 + absf(inw.z) * 0.24), pc)
	det.add("box", base + Vector3(0, 0.12, 0) - inw * 0.12, Vector3(0.24 + absf(inw.x) * 0.24, 0.14, 0.24 + absf(inw.z) * 0.24), pc)


## Dikey tabela (eski: duvara yapışık 20 cm levha): duvardan ayrık levha, çerçeve, iki kol, koyu yazı işaretleri
## wall: duvar yüzü noktası (x = duvar düzlemi), sx: hangi yan (+1 sağ / -1 sol), H: levha boyu, ytop/step: işaret dizisi
static func _vsign(det: MB, _cols: Array, wall: Vector3, sx: float, H: float, col: Color, ytop: float, step: float) -> void:
	var px = wall.x + sx * 0.62
	det.add("box", Vector3(px, wall.y, wall.z), Vector3(0.16, H, 1.1), col)
	det.add("box", Vector3(px - sx * 0.02, wall.y, wall.z), Vector3(0.12, H + 0.14, 1.22), col.darkened(0.35))   # çerçeve
	for yy in [wall.y + H * 0.5 - 0.3, wall.y - H * 0.5 + 0.3]:
		det.add("box", Vector3(wall.x + sx * 0.28, yy, wall.z), Vector3(0.56, 0.09, 0.09), DARK)   # kol
	for k in 4:
		det.add("box", Vector3(px + sx * 0.09, ytop - k * step, wall.z), Vector3(0.03, 0.5, 0.6), DARK)
	_xcols.append([Vector3(px - sx * 0.02, wall.y, wall.z), Vector3(0.18, H + 0.14, 1.22), 0.0])


## Dış merdiven taşıyıcı levhası (eski kodun eğik çarpışma kutusunun görünen karşılığı)
static func _stringer(det: MB, c: Vector3, L: float, ang: float) -> void:
	det.add_xf("box", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(ang)) * Basis.from_scale(Vector3(1.3, 0.25, L)), c), DARK.lightened(0.1))   # eğik çarpışma kutusuyla birebir (pahsız: pah alt ucu kesip görünmez sivri bırakıyordu)


## Kapı basamakları (DoorKit.jp_template): üstü zemin üstünde kalan iki basamak katı
static func _door_cols(fz: float) -> void:
	_xcols.append([Vector3(0, 0.25, fz - 0.8), Vector3(2.8, 0.5, 1.3), 0.0])
	_xcols.append([Vector3(0, 0.14, fz - 1.6), Vector3(2.4, 0.28, 0.7), 0.0])


static func _cyl_pts(c: Vector3, r: float, h: float, seg: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in seg:
		var a = TAU * k / seg
		for yy in [0.0, h]:
			pts.append(c + Vector3(sin(a) * r, yy, cos(a) * r))
	return pts


## Kalın parapet + taşan başlık; görünen kütle kadar çarpışma
static func _parapet(det: MB, p: Vector3, s: Vector3, col: Color) -> void:
	det.add("box", p, s, col)
	var cap = Vector3(s.x + 0.12, 0.1, s.z + 0.12)
	det.add("box", p + Vector3(0, s.y * 0.5 + 0.05, 0), cap, col.lightened(0.12))
	_xcols.append([p, s, 0.0])
	_xcols.append([p + Vector3(0, s.y * 0.5 + 0.05, 0), cap, 0.0])


# ------------------------------------------------------------------ ESKİ ŞABLON KODU (house_variety.gd kopyası, işçilik yamalı)

static func _v_wall(walls: MB, cols: Array, p: Vector3, s: Vector3) -> void:
	walls.add("box", p, s, Color(1, 1, 1))   # çarpışma: görünen yumuşak kutunun kendi köşelerinden (walls.hulls)


static func _v_make(rng: RandomNumberGenerator, i: int) -> Dictionary:
	var sp: Array = HV.SPECS[i % HV.SPECS.size()]
	var plan: String = sp[0]
	var roof_t: String = sp[1]
	var face: String = sp[2]
	var floors: int = sp[3]
	var ext: String = sp[4]
	var fh = 3.5 if face != "lattice" else 3.3
	var walls = UMB.new()
	walls.soft = 0.22
	var roof = UMB.new()
	roof.soft = 0.12
	var det = UMB.new()
	det.soft = 0.1
	det.cheap = true
	det.min_big = 2.0   # yalnız uzun parçalar (kiriş, kuşak, döşeme, parapet) pahlı: üçgen bütçesi
	var cols: Array = []
	roof_prims.clear()
	roof_fill.clear()
	var white = Color(1, 1, 1)
	# ana kütle ölçüleri plana göre
	var w: float; var d: float
	match plan:
		"narrow": w = rng.randf_range(8.0, 10.0); d = rng.randf_range(9.0, 11.0)
		"row": w = rng.randf_range(20.0, 26.0); d = rng.randf_range(8.5, 10.0)
		"court": w = rng.randf_range(11.0, 13.0); d = rng.randf_range(7.5, 8.5)
		"porch": w = rng.randf_range(11.0, 14.0); d = rng.randf_range(8.5, 9.5)
		"twin": w = rng.randf_range(8.0, 10.0); d = rng.randf_range(9.0, 10.5)
		"T": w = rng.randf_range(11.0, 14.0); d = rng.randf_range(8.0, 9.0)
		"terrace": w = rng.randf_range(11.0, 14.0); d = rng.randf_range(6.5, 7.5)
		_: w = rng.randf_range(11.0, 15.0); d = rng.randf_range(9.0, 11.0)
	var h = 0.5 + floors * fh
	# kanatlar: [merkez x, merkez z, gen, der, kat] (ana kütlenin dışında)
	var wings: Array = []
	match plan:
		"L": wings.append([w * 0.5 + 3.0, d * 0.2, 6.0, d * 0.6 + 2.0, maxi(1, floors - 1)])
		"T": wings.append([0.0, -d * 0.5 - 1.75, w * 0.5, 3.5, maxi(1, floors - 1)])
		"twin": wings.append([w + 3.0, 0.0, w, d, floors])
		"tower_corner": pass
		"terrace": wings.append([0.0, -d * 0.5 - 1.75, w, 3.5, maxi(1, floors - 1)]); wings.append([0.0, -d * 0.5 - 5.0, w, 3.0, maxi(1, floors - 2)])
	# --- gövde
	det.add("box", Vector3(0, 0.25, 0), Vector3(w + 0.4, 0.5, d + 0.4), STONE)
	cols.append([Vector3(0, 0.25, 0), Vector3(w + 0.4, 0.5, d + 0.4), 0.0])
	match plan:
		"setback":   # üst kat(lar) geri çekilir (önde teras)
			_v_wall(walls, cols, Vector3(0, 0.5 + fh * 0.5, 0), Vector3(w, fh, d))
			var uh = (floors - 1) * fh
			_v_wall(walls, cols, Vector3(0, 0.5 + fh + uh * 0.5, d * 0.15), Vector3(w * 0.85, uh, d * 0.7))
			det.add("box", Vector3(0, 0.5 + fh + 0.5, -d * 0.5 + 0.1), Vector3(w, 0.9, 0.15), WOOD_L)   # teras korkuluğu
			det.add("box", Vector3(0, 0.5 + fh + 0.04, -d * 0.5 + d * 0.15 * 0.5 + 0.02), Vector3(w - 0.1, 0.08, d * 0.15 + 0.1), WOOD)   # teras ahşap döşeme
			for sx in [-1.0, 1.0]:
				det.add("box", Vector3(sx * (w * 0.5 - 0.08), 0.5 + fh + 0.5, -d * 0.5 + d * 0.15 * 0.5), Vector3(0.15, 0.9, d * 0.15), WOOD_L)
				cols.append([Vector3(sx * (w * 0.5 - 0.08), 0.5 + fh + 0.5, -d * 0.5 + d * 0.15 * 0.5), Vector3(0.15, 0.9, d * 0.15), 0.0])
			cols.append([Vector3(0, 0.5 + fh + 0.5, -d * 0.5 + 0.1), Vector3(w, 0.9, 0.15), 0.0])
		"overhang":  # üst kat öne taşar, altında dikmeler
			_v_wall(walls, cols, Vector3(0, 0.5 + fh * 0.5, d * 0.1), Vector3(w, fh, d * 0.8))
			var uh2 = (floors - 1) * fh
			_v_wall(walls, cols, Vector3(0, 0.5 + fh + uh2 * 0.5, -0.4), Vector3(w + 0.6, uh2, d + 0.8))
			for sx in [-1.0, 1.0]:
				det.add("box", Vector3(sx * (w * 0.5 - 0.2), 0.5 + fh * 0.5, -d * 0.5 - 0.6), Vector3(0.3, fh, 0.3), WOOD_D)
		_:
			_v_wall(walls, cols, Vector3(0, 0.5 + (h - 0.5) * 0.5, 0), Vector3(w, h - 0.5, d))
	for wg in wings:
		var wh = 0.5 + int(wg[4]) * fh
		_v_wall(walls, cols, Vector3(wg[0], wh * 0.5 + 0.25, wg[1]), Vector3(wg[2], wh - 0.5, wg[3]))
		det.add("box", Vector3(wg[0], 0.25, wg[1]), Vector3(wg[2] + 0.3, 0.5, wg[3] + 0.3), STONE)
		cols.append([Vector3(wg[0], 0.25, wg[1]), Vector3(wg[2] + 0.3, 0.5, wg[3] + 0.3), 0.0])
		_v_roof(roof, det, true, roof_t if roof_t not in ["saw", "tiered"] else "flat", wg[0], wg[1], wg[2], wg[3], wh, rng)
		_v_facade(det, face, wg[0], wg[1], wg[2], wg[3], int(wg[4]), fh, rng, false)
	if plan == "twin":   # iki blok arası kapalı köprü
		var by = 0.5 + (floors - 1) * fh
		_v_wall(walls, cols, Vector3(w * 0.5 + 1.5, by + fh * 0.5, 0), Vector3(3.2, fh, d * 0.45))
	if plan == "tower_corner":   # sağ ön köşede yuvarlak kule, gövdeden bir kat yüksek
		var tr = 2.6
		var th = h + fh
		walls.add("cyl", Vector3(w * 0.5, th * 0.5, -d * 0.5), Vector3(tr * 2.0, th, tr * 2.0), white, Vector3.ZERO, 16)
		# kule çatısı: eski koninin eğiminde KESİK koni + yassı kapak (sivri uç yok)
		roof.add("frustum", Vector3(w * 0.5, th + 0.83, -d * 0.5), Vector3(tr * 2.0 + 1.2, 1.66, tr * 2.0 + 1.2), white, Vector3.ZERO, 16)
		roof_prims.append(["frustum", Vector3(w * 0.5, th + 0.83, -d * 0.5), Vector3(tr * 2.0 + 1.2, 1.66, tr * 2.0 + 1.2), Vector3.ZERO, 12])
		roof.add("cyl", Vector3(w * 0.5, th + 1.72, -d * 0.5), Vector3((tr * 2.0 + 1.2) * 0.36 + 0.2, 0.14, (tr * 2.0 + 1.2) * 0.36 + 0.2), white, Vector3.ZERO, 12)
		_ring(det, Vector3(w * 0.5, th + 0.05, -d * 0.5), tr + 0.55, 0.09, DARK, 16, 4)
		for f in floors + 1:
			_window(det, Vector3(w * 0.5 + 0.2, 0.5 + f * fh + fh * 0.55, -d * 0.5 - tr - 0.02), 0.0, rng)
		roof_prims.append(["cyl", Vector3(w * 0.5, th * 0.5, -d * 0.5), Vector3(tr * 2.0, th, tr * 2.0), Vector3.ZERO, 12])   # kule: kendi silindiri
	if plan == "court":   # önde avlu duvarı + kapı (yarı açık)
		# duvarlar toprağın içine iner (eğimde havada kalmasın); üstleri 2.2 m
		for sx in [-1.0, 1.0]:
			det.add("box", Vector3(sx * (w * 0.5 + 0.1), 0.6, -d * 0.5 - 1.8), Vector3(0.4, 3.2, 3.6), STONE_L)
			det.add("box", Vector3(sx * (w * 0.3 + 1.0), 0.6, -d * 0.5 - 3.6), Vector3(w * 0.4 - 1.6, 3.2, 0.4), STONE_L)
			det.add("box", Vector3(sx * (w * 0.3 + 1.0), 2.25, -d * 0.5 - 3.6), Vector3(w * 0.4 - 1.5, 0.12, 0.6), DARK)   # duvar başlığı
			cols.append([Vector3(sx * (w * 0.5 + 0.1), 1.1, -d * 0.5 - 1.8), Vector3(0.4, 2.2, 3.6), 0.0])
			cols.append([Vector3(sx * (w * 0.3 + 1.0), 1.1, -d * 0.5 - 3.6), Vector3(w * 0.4 - 1.6, 2.2, 0.4), 0.0])
		# avlu kapısı (2026-11-25, kullanıcı: "bina girişi uçuyor" — saçak 6 m'lik boşluğun ortasında direksiz asılıydı):
		# boşluğun iki ucunda direk, üstte kiriş + kiremit kapı çatısı; duvar uçlarına oturur
		var gh = w * 0.1 + 1.8
		var gz = -d * 0.5 - 3.6
		for sx in [-1.0, 1.0]:
			det.add("box", Vector3(sx * (gh - 0.15), 1.0, gz), Vector3(0.36, 3.6, 0.36), WOOD)
			cols.append([Vector3(sx * (gh - 0.15), 1.4, gz), Vector3(0.36, 2.8, 0.36), 0.0])
		det.add("box", Vector3(0, 2.75, gz), Vector3(gh * 2.0 + 0.3, 0.28, 0.3), WOOD)
		det.add("box", Vector3(0, 2.35, gz), Vector3(gh * 2.0 - 0.3, 0.14, 0.2), WOOD)
		roof.add("prism", Vector3(0, 3.24, gz), Vector3(1.8, 0.7, gh * 2.0 + 1.2), Color(1, 1, 1), Vector3(0, 90, 0), 4)   # sırt kapı boyunca
		roof_prims.append(["prism", Vector3(0, 3.24, gz), Vector3(1.8, 0.7, gh * 2.0 + 1.2), Vector3(0, 90, 0), 4])
		det.add("box", Vector3(0, 3.62, gz), Vector3(gh * 2.0 + 1.3, 0.16, 0.24), DARK)   # mahya
	# --- ana çatı + cephe
	var top = h if plan != "setback" else h
	var tz = d * 0.15 if plan == "setback" else (-0.4 if plan == "overhang" else 0.0)
	var tw = w * 0.85 if plan == "setback" else (w + 0.6 if plan == "overhang" else w)
	var td = d * 0.7 if plan == "setback" else (d + 0.8 if plan == "overhang" else d)
	var roof_top = _v_roof(roof, det, true, roof_t, 0.0, tz, tw, td, top, rng)
	for rf in roof_fill:
		_v_wall(walls, cols, rf[0], rf[1])
	roof_fill.clear()
	match plan:   # üst katlar kendi (geri çekilmiş / taşan) kütlesinin yüzünde
		"setback", "overhang":
			var gz = d * 0.1 if plan == "overhang" else 0.0
			var gd = d * 0.8 if plan == "overhang" else d
			_v_facade(det, face, 0.0, gz, w, gd, 1, fh, rng, true)
			_v_facade(det, face, 0.0, tz, tw, td, floors - 1, fh, rng, false, fh)
		_:
			_v_facade(det, face, 0.0, 0.0, w, d, floors, fh, rng, true)
	# kapı
	var drng = RandomNumberGenerator.new()
	drng.seed = 7000 + i
	var fz = -d * 0.5   # gerçek ön yüz (kapı buraya)
	match plan:
		"T": fz = -d * 0.5 - 3.5
		"terrace": fz = -d * 0.5 - 6.5
		"overhang": fz = -d * 0.3
	DoorKit.jp_template(det, fz, 0.5, "a" in ext or "k" in ext, drng)
	_door_cols(fz)
	var front_wing = plan in ["T", "terrace"]
	# --- ekler
	if "b" in ext and floors >= 2 and not front_wing and plan != "setback":
		var by2 = 0.5 + fh
		var bz = -0.8 if plan == "overhang" else 0.0
		_balcony(det, cols, Vector3(0, by2, bz - d * 0.5), w * 0.6, 1.4, WOOD, WOOD_L, WOOD)
		cols.append([Vector3(0, by2, bz - d * 0.5 - 0.7), Vector3(w * 0.6, 0.25, 1.4), 0.0])
	if "w" in ext and floors >= 2 and not front_wing and plan not in ["setback", "overhang"]:   # cumba (çıkma pencere)
		var wy = 0.5 + fh * 1.5
		cols.append([Vector3(-w * 0.22, wy, -d * 0.5 - 0.6), Vector3(3.0, fh * 0.75, 1.2), 0.0])
		det.add("box", Vector3(-w * 0.22, wy, -d * 0.5 - 0.6), Vector3(3.0, fh * 0.75, 1.2), Color(0.85, 0.83, 0.78))
		det.add("box", Vector3(-w * 0.22, wy, -d * 0.5 - 1.22), Vector3(2.4, fh * 0.5, 0.06), GLASS)
		det.add("box", Vector3(-w * 0.22, wy + fh * 0.42, -d * 0.5 - 0.6), Vector3(3.3, 0.18, 1.5), DARK)
	if "e" in ext:   # engawa veranda: önde ahşap döşeme + saçak + dikmeler
		var vw = w * 0.5 if plan == "T" else w   # T: önündeki kanadın genişliği
		det.add("box", Vector3(0, 0.6, fz - 1.0), Vector3(vw - 0.4, 0.2, 2.0), WOOD_L)
		det.add("box", Vector3(0, 3.1, fz - 1.1), Vector3(vw + 0.4, 0.16, 2.4), Color(0.3, 0.3, 0.32), Vector3(-12, 0, 0))
		for k in 4:
			det.add("box", Vector3(-vw * 0.45 + k * vw * 0.3, 1.8, fz - 1.9), Vector3(0.18, 2.6, 0.18), WOOD)
		cols.append([Vector3(0, 0.6, fz - 1.0), Vector3(vw - 0.4, 0.25, 2.0), 0.0])
		cols.append([Vector3(0, 3.1, fz - 1.1), Vector3(vw + 0.4, 0.2, 2.4), -12.0])
	if "a" in ext:   # dükkân tentesi + tezgâh
		var ac = [Color(0.85, 0.3, 0.25), Color(0.25, 0.5, 0.75), Color(0.95, 0.7, 0.3), Color(0.35, 0.6, 0.35)][i % 4]
		det.add("box", Vector3(0, 0.5 + 2.9, fz - 0.9), Vector3(w * 0.85, 0.12, 1.8), ac, Vector3(-14, 0, 0))
		det.add("box", Vector3(-w * 0.25, 0.5 + 0.5, fz - 0.5), Vector3(w * 0.35, 1.0, 0.7), WOOD_L)
		cols.append([Vector3(-w * 0.25, 0.5 + 0.5, fz - 0.5), Vector3(w * 0.35, 1.0, 0.7), 0.0])
		cols.append([Vector3(0, 0.5 + 2.9, fz - 0.9), Vector3(w * 0.85, 0.16, 1.8), -14.0])
	if "k" in ext:   # kepenkli dükkân cephesi (zemin katı sürgülü kepenk çizgileri)
		for k in 8:
			det.add("box", Vector3(w * 0.2, 0.7 + k * 0.28, fz - 0.06), Vector3(w * 0.35, 0.05, 0.05), Color(0.55, 0.56, 0.58))
	if "v" in ext:   # dikey tabela
		var vc = [Color(0.85, 0.2, 0.15), Color(0.95, 0.92, 0.8), Color(0.2, 0.3, 0.55), Color(0.95, 0.75, 0.2)][i % 4]
		_vsign(det, cols, Vector3(w * 0.5, 0.5 + fh * 1.5, -d * 0.5 + 1.0), 1.0, fh * 1.8, vc, 0.5 + fh * 2.1, fh * 0.38)
	if "s" in ext and floors >= 2:   # yan dış merdiven (kat başına düz kol)
		for fl in floors - 1:
			var dirz = 1.0 if fl % 2 == 0 else -1.0
			for k in 10:
				det.add("box", Vector3(w * 0.5 + 0.7, 0.5 + fl * fh + k * fh / 10.0, dirz * (-d * 0.3 + k * d * 0.06)), Vector3(1.3, 0.16, 0.7), DARK.lightened(0.15))
			var run = d * 0.54; var rise = fh * 0.9
			_stringer(det, Vector3(w * 0.5 + 0.7, 0.5 + fl * fh + rise * 0.5, -d * 0.03 * dirz), sqrt(run * run + rise * rise), -rad_to_deg(atan2(rise, run)) * dirz)
			cols.append([Vector3(w * 0.5 + 0.7, 0.5 + fl * fh + rise * 0.5, -d * 0.03 * dirz), Vector3(1.3, 0.25, sqrt(run * run + rise * rise)), -rad_to_deg(atan2(rise, run)) * dirz])
	if "l" in ext and floors >= 2:   # çamaşır ipi (yan cephe)
		var ly = 0.5 + fh * 1.6
		det.add("box", Vector3(-w * 0.5 - 0.9, ly, 0), Vector3(0.03, 0.03, d * 0.6), DARK)
		for k in 4:
			det.add("box", Vector3(-w * 0.5 - 0.9, ly - 0.4, -d * 0.24 + k * d * 0.16), Vector3(0.03, 0.75, 0.9), VCLOTHES[(i + k) % CLOTHES.size()])
		for sz in [-1.0, 1.0]:
			det.add("box", Vector3(-w * 0.5 - 0.5, ly, sz * d * 0.3), Vector3(0.9, 0.06, 0.06), DARK)
	var roof_occ := []   # çatıda yer kaplayanlar [x, z, yarıçap]: çatı bahçesi bunların içine saksı / bank koymaz (ağaç su deposunun içinden çıkıyordu)
	if "c" in ext:   # baca
		roof_occ.append([w * 0.28, d * 0.2, 0.75])
		det.add("box", Vector3(w * 0.28, roof_top - 0.4, d * 0.2), Vector3(0.9, 2.4, 0.9), BRICK)
		det.add("box", Vector3(w * 0.28, roof_top + 0.85, d * 0.2), Vector3(1.15, 0.2, 1.15), DARK)
		cols.append([Vector3(w * 0.28, roof_top - 0.3, d * 0.2), Vector3(0.9, 2.6, 0.9), 0.0])
	if "t" in ext and roof_t in ["flat", "saw"]:   # su tankı
		var txp = rng.randf_range(-w * 0.2, w * 0.2)
		roof_occ.append([txp, d * 0.15, 1.55])
		_tank(det, cols, Vector3(txp, h + 0.4, d * 0.15))
	if "g" in ext and roof_t == "flat":   # çatı bahçesi: saksı ağaçları + çit
		# 2026-11-25 (kullanıcı: "süsler çok basic"): kutu + tek top yerine kenar başlıklı ahşap saksı, toprak, farklı tonlarda
		# yaprak kümeleri / gövdeli küçük ağaç / çiçek öbeği, saksıların arasında taş fener ve alçak bank
		var leaf = [Color(0.3, 0.55, 0.28), Color(0.24, 0.47, 0.25), Color(0.38, 0.62, 0.3)]
		var fl_c = [Color(0.95, 0.55, 0.65), Color(0.98, 0.95, 0.85), Color(0.95, 0.8, 0.3), Color(0.75, 0.45, 0.8)]
		for k in 4:
			var gx = -w * 0.35 + k * w * 0.23
			var gz = d * 0.3
			var py = h + 0.5
			var blocked = false
			for oc in roof_occ:
				if Vector2(gx - oc[0], gz - oc[1]).length() < float(oc[2]) + 1.25:
					blocked = true
			if blocked:
				continue
			det.add("box", Vector3(gx, py + 0.3, gz), Vector3(1.5, 0.6, 1.5), Color(0.46, 0.31, 0.2))
			for e in 3:   # yatay tahta derzleri
				det.add("box", Vector3(gx, py + 0.12 + e * 0.2, gz - 0.76), Vector3(1.5, 0.03, 0.03), Color(0.32, 0.21, 0.13))
			det.add("box", Vector3(gx, py + 0.63, gz), Vector3(1.66, 0.08, 1.66), Color(0.36, 0.24, 0.15))   # kenar başlığı
			det.add("box", Vector3(gx, py + 0.6, gz), Vector3(1.3, 0.04, 1.3), Color(0.3, 0.22, 0.15))   # toprak
			for sx in [-1.0, 1.0]:   # ayaklar
				for sz in [-1.0, 1.0]:
					det.add("box", Vector3(gx + sx * 0.62, py + 0.04, gz + sz * 0.62), Vector3(0.2, 0.1, 0.2), Color(0.3, 0.2, 0.12))
			var kind = (i + k) % 3
			if kind == 0:   # yuvarlak budanmış çalı: farklı boy ve tonda 4 küme
				for q in 4:
					var a = q * 1.7 + float(i)
					var r = 0.0 if q == 0 else 0.38
					var sc = 1.0 if q == 0 else 0.7
					det.add("sphere", Vector3(gx + cos(a) * r, py + 1.15 + (0.2 if q == 0 else -0.05), gz + sin(a) * r), Vector3(1.0, 0.85, 1.0) * sc, leaf[(q + k) % 3], Vector3.ZERO, 8)
			elif kind == 1:   # gövdeli küçük ağaç (taç 3 küme)
				det.add("cyl", Vector3(gx, py + 1.2, gz), Vector3(0.14, 1.2, 0.14), Color(0.4, 0.28, 0.18), Vector3.ZERO, 6)
				for q in 3:
					var a2 = q * 2.1 + float(k)
					det.add("sphere", Vector3(gx + cos(a2) * 0.32, py + 2.0 + q * 0.12, gz + sin(a2) * 0.32), Vector3(0.95, 0.75, 0.95), leaf[q], Vector3.ZERO, 8)
			else:   # çiçek öbeği: alçak yeşillik + renkli çiçek başları
				# 2026-11-28 (kullanıcı: "çatının çiçeklerini güzelleştir"): yeşil kubbe + düz boncuk yerine alçak yaprak öbekleri,
				# boyu farklı saplar ve her sapın ucunda sarı göbekli beş taç yapraklı çiçek
				for q in 5:
					var al = q * 1.26 + float(i)
					det.add("sphere", Vector3(gx + cos(al) * 0.36, py + 0.74, gz + sin(al) * 0.36), Vector3(0.62, 0.3, 0.62), leaf[q % 3], Vector3.ZERO, 6)
				for q in 7:
					var a3 = q * 0.9 + float(i)
					var r3 = 0.12 + (q % 3) * 0.19
					var fx = gx + cos(a3) * r3
					var fz2 = gz + sin(a3) * r3
					var fh2 = 0.42 + (q * 37 % 5) * 0.09
					var fc: Color = fl_c[(q + k) % 4]
					det.add("cyl", Vector3(fx, py + 0.62 + fh2 * 0.5, fz2), Vector3(0.035, fh2, 0.035), Color(0.25, 0.48, 0.22), Vector3.ZERO, 5)
					var hy = py + 0.62 + fh2
					for pt in 5:
						var ap = pt * TAU / 5.0 + q
						det.add("sphere", Vector3(fx + cos(ap) * 0.085, hy, fz2 + sin(ap) * 0.085), Vector3(0.13, 0.05, 0.13), fc if pt % 2 == 0 else fc.lightened(0.18), Vector3.ZERO, 5)
					det.add("sphere", Vector3(fx, hy + 0.025, fz2), Vector3(0.09, 0.07, 0.09), Color(0.98, 0.82, 0.25), Vector3.ZERO, 5)
		# taş fener (ortadaki iki saksının arası) + alçak bank (önde)
		var lx = -w * 0.35 + 1.5 * w * 0.23
		for oc in roof_occ:   # fener depoya / bacaya denk geliyorsa karşı uca
			if Vector2(lx - oc[0], d * 0.3 - oc[1]).length() < float(oc[2]) + 0.5:
				lx = -w * 0.235 if oc[0] > 0.0 else w * 0.225   # iki saksının arası
		var bz = -d * 0.05
		for oc in roof_occ:   # bank depo ayaklarının altında kalmasın: çatının öbür yarısına
			if absf(oc[0]) < float(oc[2]) + 1.3 and absf(bz - oc[1]) < float(oc[2]) + 0.4:
				bz = -d * 0.3
		det.add("box", Vector3(lx, h + 0.6, d * 0.3), Vector3(0.5, 0.2, 0.5), Color(0.6, 0.6, 0.58))
		det.add("box", Vector3(lx, h + 0.95, d * 0.3), Vector3(0.2, 0.5, 0.2), Color(0.62, 0.62, 0.6))
		det.add("box", Vector3(lx, h + 1.32, d * 0.3), Vector3(0.42, 0.3, 0.42), Color(0.95, 0.88, 0.62))
		det.add("cone", Vector3(lx, h + 1.6, d * 0.3), Vector3(0.75, 0.28, 0.75), Color(0.58, 0.58, 0.56), Vector3.ZERO, 6)
		det.add("box", Vector3(0, h + 0.95, bz), Vector3(2.4, 0.1, 0.5), Color(0.5, 0.35, 0.22))
		for sx in [-1.0, 1.0]:
			det.add("box", Vector3(sx * 1.0, h + 0.72, bz), Vector3(0.12, 0.45, 0.45), Color(0.36, 0.24, 0.15))
	if plan not in ["T", "terrace", "overhang", "court"]:
		HouseKit._front_decor(det, w, d, 0, rng)
	# yerleşim ayak izi: bütün görünen parçaların gerçek kapladığı alan (kanat, veranda, avlu duvarı, saçak, merdiven);
	# ev bu alanın ortasına kaydırılır -> Placer'ın w/d dikdörtgeni evi tam sarar, hiçbir parça yola / komşuya taşmaz
	var lo = Vector3(1e9, 0, 1e9); var hi = Vector3(-1e9, 0, -1e9)
	for mb in [walls, roof, det]:
		for v in mb.verts:
			lo.x = minf(lo.x, v.x); lo.z = minf(lo.z, v.z); hi.x = maxf(hi.x, v.x); hi.z = maxf(hi.z, v.z)
	var off = Vector3(-(lo.x + hi.x) * 0.5, 0, -(lo.z + hi.z) * 0.5)
	for mb in [walls, roof, det]:
		for k in mb.verts.size():
			mb.verts[k] += off
	for c in cols:
		c[0] = c[0] + off
	for c in _xcols:   # işçilik yardımcılarının çarpışmaları da aynı kaydırmayla
		c[0] = c[0] + off
	for hk in _xhull.size():
		var hp: PackedVector3Array = _xhull[hk]
		for q in hp.size():
			hp[q] += off
		_xhull[hk] = hp
	var fw = hi.x - lo.x + 0.4
	var fdp = hi.z - lo.z + 0.4
	var hulls: Array = []
	for rp in roof_prims:
		var hm = UMB.new()
		if rp[0] == "hip":
			_hip(hm, rp[1] + off, rp[2].x, rp[2].z, rp[2].y, Color(1, 1, 1))
		else:
			hm.add(rp[0], rp[1] + off, rp[2], Color(1, 1, 1), rp[3], rp[4])
		hulls.append(HouseKit._hull(hm))
	roof_prims.clear()
	var arch = 0
	if floors >= 4:
		arch = 4
	elif "a" in ext or "k" in ext or "v" in ext:
		arch = 3
	elif floors == 3:
		arch = 1
	# gövde çarpışması "cols" içinde (her duvar kütlesi kendi kutusu); Placer'ın zorunlu gövde şekli yalnız küçük iç çekirdek
	var body = BoxShape3D.new()
	body.size = Vector3(0.3, 0.3, 0.3)
	return {"mbs": [walls, roof, det], "walls": walls.build(), "roof": roof.build(), "detail": det.build(), "w": fw, "d": fdp, "h": h, "roof_top": roof_top, "cols": cols,
		"arch": arch, "roof_shape": hulls[0], "body_shape": body, "extra_shapes": hulls.slice(1), "variety": i % HV.SPECS.size(), "plan": plan, "roof_t": roof_t}


## Gerçek kırma çatı: dikdörtgen taban (w x d, taban merkezi b), uzun kenar boyunca mahya, kapalı alt yüz.
## (eski yol 4 dilimli koniyi ölçekleyip 45° döndürüyordu: kare olmayan evde çatı eğik eşkenar dörtgen oluyordu)
static func _hip(mb: MB, b: Vector3, w: float, d: float, h: float, col: Color) -> void:
	var hw = w * 0.5; var hd = d * 0.5
	var A = b + Vector3(-hw, 0, -hd); var B = b + Vector3(hw, 0, -hd); var C = b + Vector3(hw, 0, hd); var D = b + Vector3(-hw, 0, hd)
	var r0: Vector3; var r1: Vector3
	if w >= d:
		r0 = b + Vector3(-(hw - hd), h, 0); r1 = b + Vector3(hw - hd, h, 0)
	else:
		r0 = b + Vector3(0, h, -(hd - hw)); r1 = b + Vector3(0, h, hd - hw)
	var tris: Array
	if w >= d:
		tris = [[A, B, r1], [A, r1, r0], [C, D, r0], [C, r0, r1], [B, C, r1], [D, A, r0]]
	else:
		tris = [[A, B, r0], [B, C, r1], [B, r1, r0], [C, D, r1], [D, A, r0], [D, r0, r1]]
	tris.append_array([[A, C, B], [A, D, C]])   # alt yüz
	for t in tris:
		var a: Vector3 = t[0]; var bb: Vector3 = t[1]; var c: Vector3 = t[2]
		var nrm = (bb - a).cross(c - a)
		if nrm.length() < 1e-6:
			continue
		nrm = nrm.normalized()
		var cen = (a + bb + c) / 3.0
		var out = (cen - (b + Vector3(0, h * 0.3, 0))).normalized()
		if nrm.dot(out) < 0.0:   # dışa baksın
			var tmp = bb; bb = c; c = tmp
			nrm = -nrm
		var base = mb.verts.size()
		for v in [a, c, bb]:   # Godot ön yüz: dışarıdan saat yönü
			mb.verts.append(v)
			mb.normals.append(nrm)
			mb.colors.append(col)
			mb.uvs.append(Vector2(v.x, v.z) * 0.25)
		mb.idx.append_array([base, base + 1, base + 2])


## Çatı: türüne göre ana çatı (rcm verilirse çarpışma şekli de) + saçak / mahya ayrıntısı. Çatının en üst yüksekliğini döndürür.
static var roof_fill: Array = []   # _roof'un gövde rengiyle doldurulacak kutuları (tek eğimli çatının altı)
static var roof_prims: Array = []  # her çatı parçası ayrı dışbükey çarpışma (birleşik gövde vadileri doldurup görünmez duvar yapıyordu)
static func _v_roof(roof: MB, det: MB, collide: bool, t: String, cx: float, cz: float, w: float, d: float, y: float, rng: RandomNumberGenerator) -> float:
	var white = Color(1, 1, 1)
	var add = func(kind: String, p: Vector3, s: Vector3, rot := Vector3.ZERO, seg := 16) -> void:
		if kind == "hip":   # p: taban merkezi, s: (gen, yükseklik, der)
			_hip(roof, p, s.x, s.z, s.y, white)
		else:
			roof.add(kind, p, s, white, rot, seg)
		if collide:
			roof_prims.append([kind, p, s, rot, mini(seg, 12)])
	match t:
		"gable":
			var rh = 2.2 + d * 0.12
			add.call("prism", Vector3(cx, y + rh * 0.5, cz), Vector3(w + 1.8, rh, d + 1.8))
			det.add("box", Vector3(cx, y + rh + 0.1, cz), Vector3(0.45, 0.3, d + 2.0), DARK)
			det.add("box", Vector3(cx, y + 0.06, cz), Vector3(w + 2.0, 0.14, d + 2.0), DARK)
			return y + rh
		"hip":
			var rh2 = 2.0 + minf(w, d) * 0.14
			add.call("hip", Vector3(cx, y, cz), Vector3(w + 1.8, rh2, d + 1.8))
			det.add("box", Vector3(cx, y + 0.06, cz), Vector3(w + 2.0, 0.14, d + 2.0), DARK)
			return y + rh2
		"barrel":
			var rise = clampf(d * 0.16, 1.1, 1.9)
			add.call("halfcyl", Vector3(cx, y + 0.1, cz), Vector3(w + 0.8, rise * 2.0, d + 1.2))
			det.add("box", Vector3(cx, y + 0.05, cz), Vector3(w + 1.0, 0.2, d + 1.3), DARK)
			return y + 0.1 + rise
		"flat":
			add.call("box", Vector3(cx, y + 0.2, cz), Vector3(w + 0.5, 0.4, d + 0.5))
			# kalın parapet + taşan başlık (eski 18 cm levha); görünen kütle kadar çarpışma
			for sx in [-1.0, 1.0]:
				_parapet(det, Vector3(cx + sx * (w * 0.5 + 0.12), y + 0.75, cz), Vector3(0.34, 0.7, d + 0.58), STONE_L)
			for sz in [-1.0, 1.0]:
				_parapet(det, Vector3(cx, y + 0.75, cz + sz * (d * 0.5 + 0.12)), Vector3(w + 0.58, 0.7, 0.34), STONE_L)
			return y + 0.4
		"shed":   # tek eğimli (arkaya yükselir)
			var ang = 14.0
			var rise2 = tan(deg_to_rad(ang)) * (d + 1.6)
			var sl = (d + 0.9) / cos(deg_to_rad(ang))
			add.call("box", Vector3(cx, y + rise2 * 0.5 + 0.35, cz), Vector3(w + 0.9, 0.55, sl), Vector3(-ang, 0, 0))
			# alın tahtası yalnız kenarlarda (eskiden çatının tamamını koyu levha örtüyordu)
			for sx in [-1.0, 1.0]:
				det.add("box", Vector3(cx + sx * (w * 0.5 + 0.47), y + rise2 * 0.5 + 0.35, cz), Vector3(0.12, 0.7, sl + 0.1), DARK, Vector3(-ang, 0, 0))
			det.add("box", Vector3(cx, y + 0.12, cz - (d + 0.9) * 0.5), Vector3(w + 1.0, 0.3, 0.14), DARK)
			det.add("box", Vector3(cx, y + rise2 + 0.55, cz + (d + 0.9) * 0.5), Vector3(w + 1.0, 0.3, 0.14), DARK)
			# çatının altı: eğimi izleyen basamaklı dolgu duvar (gövde rengiyle) — boşluk kalmasın, içine girilmesin
			# (kullanıcı 2026-11-25: çatı havada duruyordu, duvar tepesiyle çatı arasına girilebiliyordu)
			for k in 6:
				var zk = cz - d * 0.5 + (k + 0.5) * d / 6.0
				var hk = rise2 * (k + 1.0) / 6.0 + 0.3
				roof_fill.append([Vector3(cx, y + hk * 0.5, zk), Vector3(w, hk, d / 6.0 + 0.02)])
			return y + rise2 + 0.6
		"irimoya":   # alt kırma etek + üstte küçük beşik (kalkan duvarlı)
			var rh3 = 1.6 + d * 0.06
			add.call("hip", Vector3(cx, y, cz), Vector3(w + 2.4, rh3, d + 2.4))
			var gh = 1.8 + d * 0.05
			add.call("prism", Vector3(cx, y + rh3 * 0.75 + gh * 0.5, cz), Vector3(w * 0.55, gh, d * 0.75))
			det.add("box", Vector3(cx, y + rh3 * 0.75 + gh + 0.08, cz), Vector3(0.45, 0.3, d * 0.8), DARK)
			return y + rh3 * 0.75 + gh
		"tiered":   # kat kat saçak: gövde üstünde iki kademe kırma çatı
			var r1 = 1.4
			add.call("hip", Vector3(cx, y, cz), Vector3(w + 2.6, r1, d + 2.6))
			roof_fill.append([Vector3(cx, y + r1 * 0.7 + 1.0, cz), Vector3(w * 0.55, 2.0, d * 0.55)])   # üst kat: duvar rengi
			var r2 = 1.6
			add.call("hip", Vector3(cx, y + r1 * 0.7 + 2.0, cz), Vector3(w * 0.55 + 2.0, r2, d * 0.55 + 2.0))
			det.add("box", Vector3(cx, y + r1 * 0.7 + 2.0 + r2 + 0.05, cz), Vector3(0.5, 0.22, 0.5), DARK)   # tepe başlığı (eski 0.8 m dikme kısaltıldı)
			return y + r1 * 0.7 + 2.0 + r2
		"saw":   # çoklu beşik: cepheye paralel üç kapalı beşik çatı yan yana (sıra ev / atölye çatısı)
			var rh4 = 1.9
			for k in 3:
				var zz = cz - d * 0.5 + (k + 0.5) * d / 3.0
				add.call("prism", Vector3(cx, y + rh4 * 0.5, zz), Vector3(d / 3.0 + 0.5, rh4, w + 1.0), Vector3(0, 90, 0), 4)
				det.add("box", Vector3(cx, y + rh4 + 0.06, zz), Vector3(w + 1.1, 0.22, 0.3), DARK)
			det.add("box", Vector3(cx, y + 0.06, cz), Vector3(w + 1.1, 0.14, d + 0.6), DARK)
			return y + rh4
	return y


## Cephe kaplaması (detay katmanı, sabit renk): pencereler + malzeme. main: ana kütle mi (kapı açıklığı bırakılır)
static func _v_facade(det: MB, face: String, cx: float, cz: float, w: float, d: float, floors: int, fh: float, rng: RandomNumberGenerator, main: bool, yb := 0.0) -> void:
	if floors <= 0:
		return
	for f in floors:
		var y0 = 0.5 + yb + f * fh
		# kat kirişi
		det.add("box", Vector3(cx, y0 + fh - 0.1, cz), Vector3(w + 0.2, 0.22, d + 0.2), WOOD if face != "brick" else BRICK.darkened(0.2))
		var nw = maxi(1, int(w / 3.2))
		for k in nw:
			var x = cx - w * 0.5 + (k + 0.5) * w / nw
			if main and f == 0 and absf(x - cx) < 1.8:
				continue
			_window(det, Vector3(x, y0 + fh * 0.55, cz - d * 0.5), 0.0, rng)
			if rng.randf() < 2.0:   # arka cephe hep pencereli (2026-11-25: arkası düz kutu kalan evler "bu ne?")
				_window(det, Vector3(x, y0 + fh * 0.55, cz + d * 0.5), 180.0, rng)
		for sx in [-1.0, 1.0]:
			if rng.randf() < 0.7:
				_window(det, Vector3(cx + sx * w * 0.5, y0 + fh * 0.55, cz + rng.randf_range(-d * 0.2, d * 0.2)), 90.0 * sx, rng)
	var H = floors * fh
	var B = 0.5 + yb   # bu kütlenin taban yüksekliği
	match face:
		"timber":   # köşe ve ara dikmeler (yarı ahşap)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					det.add("box", Vector3(cx + sx * w * 0.5, B + H * 0.5, cz + sz * d * 0.5), Vector3(0.26, H, 0.26), WOOD)
			for k in int(w / 4.0):
				det.add("box", Vector3(cx - w * 0.5 + (k + 1) * w / (int(w / 4.0) + 1), B + H * 0.5, cz - d * 0.5 - 0.03), Vector3(0.18, H, 0.08), WOOD)
		"lattice" when yb == 0.0:   # zemin katı koyu ahşap kafes (koshi), üstü sıva
			det.add("box", Vector3(cx, B + fh * 0.5, cz - d * 0.5 - 0.04), Vector3(w, fh, 0.06), WOOD_D)
			for k in int(w / 0.3):
				var lx = cx - w * 0.5 + (k + 0.5) * 0.3
				if main and absf(lx - cx) < 1.4:
					continue
				det.add("box", Vector3(lx, B + fh * 0.45, cz - d * 0.5 - 0.1), Vector3(0.08, fh * 0.8, 0.08), WOOD)
		"siding":   # yatay ahşap kaplama (bütün yüzler, ön cephe ağırlıklı)
			for k in int(H / 0.55):
				var yy = B + 0.3 + k * 0.55
				det.add("box", Vector3(cx, yy, cz - d * 0.5 - 0.03), Vector3(w + 0.04, 0.06, 0.05), WOOD_D)
				det.add("box", Vector3(cx, yy, cz + d * 0.5 + 0.03), Vector3(w + 0.04, 0.06, 0.05), WOOD_D)
			det.add("box", Vector3(cx, B + H * 0.5, cz - d * 0.5 - 0.015), Vector3(w, H, 0.02), WOOD_L)
		"stone" when yb == 0.0:   # taş kaide (zemin katın alt yarısı) + köşe taşları
			det.add("box", Vector3(cx, 0.5 + 0.9, cz), Vector3(w + 0.16, 1.8, d + 0.16), STONE)
			for k in int(w / 1.2):
				det.add("box", Vector3(cx - w * 0.5 + (k + 0.5) * 1.2, 0.5 + 0.9, cz - d * 0.5 - 0.1), Vector3(0.05, 1.8, 0.04), STONE.darkened(0.25))
			for sx in [-1.0, 1.0]:
				for k in int(H / 0.9):
					det.add("box", Vector3(cx + sx * (w * 0.5 + 0.02), B + 0.45 + k * 0.9, cz - d * 0.5 + 0.4), Vector3(0.12, 0.6, 0.9), STONE_L)
		"brick":   # tuğla bantlar (her kat ortasında ve altında)
			for f in floors:
				for k in 3:
					det.add("box", Vector3(cx, B + f * fh + 0.2 + k * 0.22, cz - d * 0.5 - 0.04), Vector3(w + 0.04, 0.14, 0.06), BRICK)
			for sx in [-1.0, 1.0]:
				det.add("box", Vector3(cx + sx * w * 0.5, B + H * 0.5, cz - d * 0.5), Vector3(0.6, H, 0.3), BRICK)
		"band":   # renkli kat bandı (Konoha apartman şeridi)
			var bc = [Color(0.85, 0.35, 0.25), Color(0.3, 0.5, 0.75), Color(0.35, 0.6, 0.4), Color(0.9, 0.65, 0.25)][rng.randi() % 4]
			for f in floors:
				det.add("box", Vector3(cx, B + f * fh + 0.25, cz), Vector3(w + 0.32, 0.42, d + 0.32), bc)   # duvardan 16 cm taşan kuşak


# ------------------------------------------------------------------ ESKİ ŞABLON KODU (HouseKit._make / _make_round kopyası, işçilik yamalı)
static func _k_make(rng: RandomNumberGenerator, i: int) -> Dictionary:
	var arch = [0, 0, 1, 2, 3, 2, 4, 3, 1, 2, 5, 5, 6, 5][i % 14]
	if arch >= 5:
		return _k_round(rng, i, arch == 6)
	var w: float
	var d: float
	var floors: int
	match arch:
		0, 1:
			w = rng.randf_range(13.0, 20.0); d = rng.randf_range(11.0, 14.5); floors = [2, 2, 3, 3, 4][rng.randi() % 5]
		2:
			w = rng.randf_range(20.0, 30.0); d = rng.randf_range(13.0, 15.0); floors = [3, 4, 5, 5][rng.randi() % 4]
		3:
			w = rng.randf_range(15.0, 22.0); d = rng.randf_range(12.0, 15.0); floors = [2, 2, 3, 3][rng.randi() % 4]
		_:
			w = rng.randf_range(11.0, 14.0); d = rng.randf_range(11.0, 14.0); floors = [3, 4, 5][rng.randi() % 3]
	var fh = 3.6
	var h = floors * fh + 0.5
	var walls = UMB.new()
	walls.soft = 0.22
	var roof = UMB.new()
	roof.soft = 0.12
	var det = UMB.new()
	det.soft = 0.1
	det.cheap = true
	det.min_big = 2.0   # yalnız uzun parçalar (kiriş, kuşak, döşeme, parapet) pahlı: üçgen bütçesi
	var cols = []  # ek çarpışmalar: [merkez, boyut, x ekseni eğimi (derece)]
	var white = Color(1, 1, 1)
	var apt = arch == 2
	# temel
	det.add("box", Vector3(0, 0.25, 0), Vector3(w + 0.4, 0.5, d + 0.4), STONE)
	_xcols.append([Vector3(0, 0.25, 0), Vector3(w + 0.4, 0.5, d + 0.4), 0.0])   # taş kaide
	# kat kat duvarlar (kasaba evinde üst katlar hafif içeride) + kat kirişleri
	for f in floors:
		var inset = 0.0 if (f == 0 or apt or arch == 4) else 0.25 * mini(f, 2)
		var y0 = 0.5 + f * fh
		walls.add("box", Vector3(0, y0 + fh * 0.5, 0), Vector3(w - inset, fh, d - inset), white)
		det.add("box", Vector3(0, y0 + fh - 0.12, 0), Vector3(w - inset + 0.22, 0.26, d - inset + 0.22), WOOD if not apt else Color(0.62, 0.6, 0.56))
		if not apt:
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					det.add("box", Vector3(sx * (w - inset) * 0.5, y0 + fh * 0.5, sz * (d - inset) * 0.5), Vector3(0.24, fh, 0.24), WOOD)
		# pencereler: ön ve yanlar (apartmanda her katta düzenli sıra)
		var nwin = maxi(1, int((w - inset) / (2.6 if apt else 3.2)))
		for k in nwin:
			var x = -(w - inset) * 0.5 + (k + 0.5) * (w - inset) / nwin
			if f == 0 and absf(x) < (3.0 if arch == 3 else 1.6):
				continue  # kapı / vitrin alanı
			if f == 0 and arch == 3:
				continue  # dükkânın zemin katı vitrin
			_window(det, Vector3(x, y0 + fh * 0.55, -(d - inset) * 0.5), 0.0, rng)
			if apt or rng.randf() < 0.6:
				_window(det, Vector3(x, y0 + fh * 0.55, (d - inset) * 0.5), 180.0, rng)
		for sx in [-1.0, 1.0]:
			var nside = maxi(1, int(d / 4.0)) if (apt or arch == 4) else 1
			for k in nside:
				if apt or arch == 4 or rng.randf() < 0.7:
					var z = -d * 0.5 + (k + 0.5) * d / nside if nside > 1 else rng.randf_range(-d * 0.2, d * 0.2)
					_window(det, Vector3(sx * (w - inset) * 0.5, y0 + fh * 0.55, z), 90.0 * sx, rng)
	# kapı: sürgülü shoji + noren ya da ahşap kapı
	var shop = arch == 3 or (arch != 2 and rng.randf() < 0.3)
	var drng = RandomNumberGenerator.new()  # ayrı tohum: şablonların geri kalanı değişmesin
	drng.seed = 9000 + i
	LazyFx.g("DoorKit").jp_template(det, -d * 0.5, 0.5, shop, drng)
	_door_cols(-d * 0.5)
	var nc = [Color(0.15, 0.25, 0.55), Color(0.75, 0.15, 0.12), Color(0.2, 0.35, 0.25), Color(0.5, 0.2, 0.45), Color(0.85, 0.55, 0.15)][rng.randi() % 5]
	if shop:
		var span = w * 0.8 if arch == 3 else 2.2
		var nk = maxi(3, int(span / 0.72))
		for k in nk:
			det.add("box", Vector3(-span * 0.5 + (k + 0.5) * span / nk, 0.5 + 2.25, -d * 0.5 - 0.22), Vector3(span / nk - 0.06, 0.8, 0.03), nc)
		if arch == 3:
			# geniş vitrin: tezgâh, raflar, yatay tabela (kanji benzeri koyu işaretler)
			det.add("box", Vector3(0, 0.5 + 0.55, -d * 0.5 - 0.35), Vector3(w * 0.7, 1.1, 0.6), WOOD.lightened(0.1))
			_xcols.append([Vector3(0, 0.5 + 0.55, -d * 0.5 - 0.35), Vector3(w * 0.7, 1.1, 0.6), 0.0])   # tezgâh katı
			for k in 4:
				det.add("box", Vector3(-w * 0.3 + k * w * 0.2, 0.5 + 1.25, -d * 0.5 - 0.35), Vector3(0.7, 0.3, 0.4), [Color(0.85, 0.3, 0.2), Color(0.9, 0.8, 0.3), Color(0.4, 0.65, 0.3), Color(0.92, 0.9, 0.85)][k])
			var sy = 0.5 + fh + 0.3
			det.add("box", Vector3(0, sy, -d * 0.5 - 0.25), Vector3(w * 0.62, 1.1, 0.16), Color(0.94, 0.9, 0.78))
			det.add("box", Vector3(0, sy, -d * 0.5 - 0.2), Vector3(w * 0.66, 1.3, 0.1), nc.darkened(0.2))
			for k in 4:
				det.add("box", Vector3(-w * 0.21 + k * w * 0.14, sy, -d * 0.5 - 0.35), Vector3(0.6, 0.62, 0.03), DARK)
		else:
			det.add("box", Vector3(w * 0.5 - 0.5, 0.5 + 2.6, -d * 0.5 - 0.3), Vector3(0.7, 2.2, 0.12), Color(0.92, 0.88, 0.75))
			for k in 3:
				det.add("box", Vector3(w * 0.5 - 0.5, 0.5 + 3.3 - k * 0.6, -d * 0.5 - 0.38), Vector3(0.36, 0.3, 0.03), DARK)
		for sx in [-1.0, 1.0]:
			det.add("sphere", Vector3(sx * (w * 0.38 if arch == 3 else 1.6), 0.5 + 2.5, -d * 0.5 - 0.45), Vector3(0.45, 0.6, 0.45), Color(0.9, 0.2, 0.15), Vector3.ZERO, 8)
		# ön tente
		det.add("box", Vector3(0, 0.5 + 3.05, -d * 0.5 - 0.8), Vector3(w * (0.9 if arch == 3 else 0.75), 0.12, 1.6), nc.darkened(0.1), Vector3(-14, 0, 0))
	# dikey tabela (apartman / dar ev cephesinde)
	if (apt or arch == 4) and rng.randf() < 0.6:
		var sx2 = [-1.0, 1.0][rng.randi() % 2]
		_vsign(det, cols, Vector3(sx2 * w * 0.5, 0.5 + fh * 1.6, -d * 0.5 + 1.0), sx2, fh * 1.6, [Color(0.85, 0.2, 0.15), Color(0.95, 0.92, 0.8), Color(0.2, 0.3, 0.55)][rng.randi() % 3], 0.5 + fh * 2.2, fh * 0.36)
	# balkonlar: apartmanda her üst katta sürekli balkon, diğerlerinde bazen tek balkon
	var bfloors = range(1, floors) if apt else ([1] if floors >= 2 and rng.randf() < 0.45 else [])
	for bf in bfloors:
		var by = 0.5 + bf * fh
		var bw = w * (0.92 if apt else 0.6)
		_balcony(det, cols, Vector3(0, by, -d * 0.5), bw, 1.4, WOOD if not apt else Color(0.66, 0.64, 0.6), WOOD.lightened(0.1) if not apt else Color(0.5, 0.52, 0.55), WOOD if not apt else Color(0.45, 0.47, 0.5))
		if apt and rng.randf() < 0.5:   # balkonda çamaşır / saksı
			var lx = rng.randf_range(-bw * 0.35, bw * 0.35)
			det.add("box", Vector3(lx, by + 1.5, -d * 0.5 - 1.0), Vector3(2.4, 0.03, 0.03), DARK)
			for k in 3:
				det.add("box", Vector3(lx - 0.8 + k * 0.8, by + 1.15, -d * 0.5 - 1.0), Vector3(0.6, 0.7, 0.03), KCLOTHES[(i + k + bf) % CLOTHES.size()])
		cols.append([Vector3(0, by, -d * 0.5 - 0.7), Vector3(bw, 0.25, 1.4), 0.0])
	# dış merdiven (yan cephe): apartmanda her kata zikzak
	if (apt and rng.randf() < 0.7) or (not apt and floors >= 2 and rng.randf() < 0.3):
		var nfl = (floors - 1) if apt else 1
		for fl in nfl:
			var dir = 1.0 if fl % 2 == 0 else -1.0
			for k in 10:
				det.add("box", Vector3(w * 0.5 + 0.7, 0.5 + fl * fh + k * fh / 10.0, dir * (-d * 0.3 + k * d * 0.06)), Vector3(1.3, 0.16, 0.7), DARK.lightened(0.15))
			var run = d * 0.54; var rise = fh * 0.9
			var ang = rad_to_deg(atan2(rise, run))
			_stringer(det, Vector3(w * 0.5 + 0.7, 0.5 + fl * fh + rise * 0.5, -d * 0.03 * dir), sqrt(run * run + rise * rise), -ang * dir)
			# ince tırabzan: eğimli küpeşte + üç dikme (kalın levha gibi durmasın)
			det.add("box", Vector3(w * 0.5 + 1.33, 0.5 + fl * fh + rise * 0.5 + 0.95, -d * 0.03 * dir), Vector3(0.07, 0.07, sqrt(run * run + rise * rise)), DARK, Vector3(-ang * dir, 0, 0))
			for j in 3:
				var tz = -0.3 + j * 0.27
				det.add("box", Vector3(w * 0.5 + 1.33, 0.5 + fl * fh + (tz + 0.3) / 0.54 * rise + 0.5, dir * d * tz), Vector3(0.06, 0.95, 0.06), DARK)
			cols.append([Vector3(w * 0.5 + 0.7, 0.5 + fl * fh + rise * 0.5, -d * 0.03 * dir), Vector3(1.3, 0.25, sqrt(run * run + rise * rise)), -ang * dir])
			# merdivenin çıktığı yer: sahanlık + yan duvarda o katın kapısı (merdiven bir yere bağlansın)
			var ly = 0.5 + (fl + 1) * fh
			var lz = dir * (d * 0.3 + 0.8)
			det.add("box", Vector3(w * 0.5 + 0.75, ly - 0.09, lz), Vector3(1.5, 0.18, 2.2), DARK.lightened(0.2))
			det.add("box", Vector3(w * 0.5 + 1.45, ly + 0.5, lz + dir * 0.6), Vector3(0.06, 1.0, 1.0), DARK)
			det.add("box", Vector3(w * 0.5 + 0.06, ly + 1.05, dir * (d * 0.3 + 1.1)), Vector3(0.1, 2.15, 1.05), WOOD.darkened(0.15))   # kapı
			det.add("box", Vector3(w * 0.5 + 0.04, ly + 1.05, dir * (d * 0.3 + 1.1)), Vector3(0.1, 2.35, 1.3), WOOD)                  # kasa
			det.add("box", Vector3(w * 0.5 + 0.13, ly + 1.0, dir * (d * 0.3 + 1.1) + 0.3), Vector3(0.05, 0.25, 0.05), Color(0.8, 0.65, 0.3))
			det.add("box", Vector3(w * 0.5 + 0.5, ly + 2.45, dir * (d * 0.3 + 1.1)), Vector3(1.0, 0.08, 1.6), Color(0.3, 0.26, 0.24), Vector3(0, 0, -12))   # kapı saçağı
			cols.append([Vector3(w * 0.5 + 0.75, ly - 0.09, lz), Vector3(1.5, 0.2, 2.2), 0.0])
	# boru
	if apt or rng.randf() < 0.35:
		_pipe(det, Vector3(-w * 0.5 - 0.15, 0, d * 0.25), h, Vector3(1, 0, 0))
	# klima üniteleri: yan / arka duvarlarda rastgele (kasaba evi ve apartmanlarda)
	if rng.randf() < 0.55:
		for k in rng.randi_range(1, 3 if apt else 2):
			var fl = rng.randi_range(0, floors - 1)
			var cy = 0.5 + fl * fh + rng.randf_range(0.6, 1.1)
			var side = rng.randi() % 3   # 0 sol, 1 sağ, 2 arka
			var p: Vector3
			var yw = 0.0
			if side == 2:
				p = Vector3(rng.randf_range(-w * 0.35, w * 0.35), cy, d * 0.5 + 0.3)
			else:
				var sx = -1.0 if side == 0 else 1.0
				p = Vector3(sx * (w * 0.5 + 0.3), cy, rng.randf_range(-d * 0.3, d * 0.3))
				yw = 90.0
			var r = Basis(Vector3.UP, deg_to_rad(yw))
			det.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(0.95, 0.65, 0.55)), p), Color(0.86, 0.87, 0.85))
			var fwd = r * Vector3(0, 0, 1) * (0.28 if side == 2 else 1.0)
			if side != 2:
				fwd = Vector3(signf(p.x) * 0.28, 0, 0)
			det.add_xf("cyl", Transform3D(r * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.46, 0.04, 0.46)), p + fwd + (r * Vector3(0.15, 0, 0))), Color(0.32, 0.33, 0.35), 12)   # fan ızgarası
			det.add_xf("box", Transform3D(r * Basis.from_scale(Vector3(0.06, 0.06, 0.45)), p + Vector3(0, -0.3, 0) + fwd * 0.5), Color(0.5, 0.5, 0.52))   # ayak
	# kapı önü: her evde aynı üç saksı yerine evine göre farklı küçük ayrıntılar (bazen hiç)
	HouseKit._front_decor(det, w, d, arch, rng)
	# çatı
	var top_w = w - (0.0 if (apt or arch == 4) else 0.25 * mini(floors - 1, 2))
	var top_d = d - (0.0 if (apt or arch == 4) else 0.25 * mini(floors - 1, 2))
	var rtype = 2 if apt else (1 if arch == 4 else rng.randi() % 3)
	var roof_top = h
	var rcm = UMB.new()   # yalnız ana çatı: çarpışma şekli (içinden geçilmesin, eğiminde yürünsün)
	match rtype:
		0:  # Japon beşik çatı, geniş saçak
			var rh = 2.4 + top_d * 0.12
			roof.add("prism", Vector3(0, h + rh * 0.5, 0), Vector3(top_w + 2.0, rh, top_d + 2.0), white)
			rcm.add("prism", Vector3(0, h + rh * 0.5, 0), Vector3(top_w + 2.0, rh, top_d + 2.0), white)
			det.add("box", Vector3(0, h + 0.06, 0), Vector3(top_w + 2.2, 0.16, top_d + 2.2), DARK)
			det.add("box", Vector3(0, h + rh + 0.12, 0), Vector3(0.45, 0.32, top_d + 2.2), DARK)
			for sz in [-1.0, 1.0]:  # mahya uçları
				det.add("box", Vector3(0, h + rh + 0.3, sz * (top_d * 0.5 + 1.0)), Vector3(0.6, 0.5, 0.4), DARK)
			roof_top = h + rh
		1:  # Konoha yuvarlak çatı (yarım silindir)
			var rise = clampf(top_d * 0.16, 1.1, 1.9)
			roof.add_xf("halfcyl", Transform3D(Basis.from_scale(Vector3(top_w + 0.8, rise * 2.0, top_d + 1.2)), Vector3(0, h + 0.1, 0)), white, 16)
			rcm.add_xf("halfcyl", Transform3D(Basis.from_scale(Vector3(top_w + 0.8, rise * 2.0, top_d + 1.2)), Vector3(0, h + 0.1, 0)), white, 10)
			det.add("box", Vector3(0, h + 0.05, 0), Vector3(top_w + 1.0, 0.2, top_d + 1.3), DARK)  # saçak bandı
			roof_top = h + 0.1 + rise
		2:  # düz çatı: korkuluk + su tankı (apartmanda bazen iki tank + anten)
			roof.add("box", Vector3(0, h + 0.2, 0), Vector3(top_w + 0.6, 0.4, top_d + 0.6), white)
			rcm.add("box", Vector3(0, h + 0.2, 0), Vector3(top_w + 0.6, 0.4, top_d + 0.6), white)
			for sx in [-1.0, 1.0]:
				_parapet(det, Vector3(sx * (top_w * 0.5 + 0.17), h + 0.75, 0), Vector3(0.32, 0.7, top_d + 0.66), WOOD.lightened(0.2))
			for sz in [-1.0, 1.0]:
				_parapet(det, Vector3(0, h + 0.75, sz * (top_d * 0.5 + 0.17)), Vector3(top_w + 0.66, 0.7, 0.32), WOOD.lightened(0.2))
			var ntank = 1 if rng.randf() < 0.3 else 0   # su deposu seyrek: her çatıda olunca şehir depo tarlasına dönüyordu
			for tk in ntank:
				var tx = rng.randf_range(-top_w * 0.25, top_w * 0.25) if ntank == 1 else (tk - 0.5) * top_w * 0.5
				_tank(det, cols, Vector3(tx, h + 0.4, 0))
			if apt and rng.randf() < 0.6:
				pass   # eski anten: kuşbakışında kazık gibi duruyordu (2026-12-03 kullanıcı) — rng sırası korunur
			roof_top = h + 0.4
	# yan ek bina
	var annex_w = 0.0
	if not apt and arch != 4 and rng.randf() < 0.3:
		var aw = w * 0.4; var ad = d * 0.55; var ah = 3.2
		annex_w = aw
		walls.add("box", Vector3(-w * 0.5 - aw * 0.5 + 0.1, 0.5 + ah * 0.5, d * 0.1), Vector3(aw, ah, ad), white)
		roof.add("prism", Vector3(-w * 0.5 - aw * 0.5 + 0.1, 0.5 + ah + 0.6, d * 0.1), Vector3(aw + 1.0, 1.2, ad + 1.0), white)
		_window(det, Vector3(-w * 0.5 - aw * 0.5, 0.5 + ah * 0.55, d * 0.1 - ad * 0.5), 0.0, rng)
	return {"mbs": [walls, roof, det], "walls": walls.build(), "roof": roof.build(), "detail": det.build(), "w": w + annex_w * 2.0, "d": d, "h": h, "roof_top": roof_top, "cols": cols,
		"annex_w": annex_w * 2.0, "arch": arch,   # yerleşim ayak izi tek yandaki ek binayı da simetrik kapsasın
		"roof_shape": null}


static func _k_round(rng: RandomNumberGenerator, i: int, dome: bool) -> Dictionary:
	var D = rng.randf_range(11.0, 15.0)
	var r = D * 0.5
	var floors = [2, 3, 3, 4, 5][rng.randi() % 5] if not dome else [1, 2, 2][rng.randi() % 3]
	var fh = 3.6
	var h = floors * fh + 0.5
	var walls = UMB.new()
	walls.soft = 0.22
	var roof = UMB.new()
	roof.soft = 0.12
	var det = UMB.new()
	det.soft = 0.1
	det.cheap = true
	det.min_big = 2.0   # yalnız uzun parçalar (kiriş, kuşak, döşeme, parapet) pahlı: üçgen bütçesi
	var white = Color(1, 1, 1)
	det.add("cyl", Vector3(0, 0.25, 0), Vector3(D + 0.6, 0.5, D + 0.6), STONE, Vector3.ZERO, 20)
	_xhull.append(_cyl_pts(Vector3(0, 0, 0), (D + 0.6) * 0.5, 0.5, 20))   # taş kaide (eskiden gövde silindiri kapsamıyordu)
	walls.add("cyl", Vector3(0, 0.5 + (h - 0.5) * 0.5, 0), Vector3(D, h - 0.5, D), white, Vector3.ZERO, 24)
	for f in floors:
		var y0 = 0.5 + f * fh
		_ring(det, Vector3(0, y0 + fh - 0.1, 0), r + 0.06, 0.17, WOOD, 24, 5)   # kat bandı: duvardan taşan yuvarlak kuşak
		var nw = maxi(5, int(PI * D / 3.0))
		for k in nw:
			if f == 0 and k == 0:
				continue   # giriş
			var a = TAU * k / nw
			var p = Vector3(sin(a) * -r, y0 + fh * 0.55, cos(a) * -r)
			_window(det, p, rad_to_deg(a), rng)
	# giriş: ön (-z) kapı + saçak
	var drng = RandomNumberGenerator.new()
	drng.seed = 9000 + i
	LazyFx.g("DoorKit").jp_template(det, -r, 0.5, rng.randf() < 0.3, drng)
	_door_cols(-r)
	det.add("box", Vector3(0, 0.5 + 3.05, -r - 0.8), Vector3(4.0, 0.12, 1.8), Color(0.3, 0.26, 0.24), Vector3(-14, 0, 0))
	var roof_top: float
	var rcm = UMB.new()
	if dome:
		roof.add("hemi", Vector3(0, h, 0), Vector3(D + 0.6, D * 0.85, D + 0.6), white, Vector3.ZERO, 20)
		rcm.add("hemi", Vector3(0, h, 0), Vector3(D + 0.6, D * 0.85, D + 0.6), white, Vector3.ZERO, 12)
		det.add("cyl", Vector3(0, h + 0.05, 0), Vector3(D + 0.9, 0.3, D + 0.9), DARK, Vector3.ZERO, 24)
		det.add("sphere", Vector3(0, h + D * 0.425 + 0.05, 0), Vector3(0.9, 0.45, 0.9), Color(0.9, 0.75, 0.3), Vector3.ZERO, 10)   # basık tepe topuzu (eski dikme + top: kazık gibiydi)
		roof_top = h + D * 0.42
	else:
		# geniş saçaklı alçak koni çatı + çizgiler, üstte küçük ikinci gövde + ikinci koni + tepe
		var rh = D * 0.22
		roof.add("cone", Vector3(0, h + rh * 0.5, 0), Vector3(D + 2.6, rh, D + 2.6), white, Vector3.ZERO, 24)
		rcm.add("cone", Vector3(0, h + rh * 0.5, 0), Vector3(D + 2.6, rh, D + 2.6), white, Vector3.ZERO, 12)
		for k in 3:   # kiremit sıraları (koyu halkalar)
			var t = (k + 1) / 4.0
			var rr = (D + 2.6) * (1.0 - t) * 0.5 + 0.06
			_ring(det, Vector3(0, h + rh * t, 0), rr - 0.04, 0.08, Color(0.45, 0.25, 0.12), 24, 4)
		det.add("cyl", Vector3(0, h + 0.05, 0), Vector3(D + 2.7, 0.22, D + 2.7), DARK, Vector3.ZERO, 24)
		var D2 = D * 0.5
		walls.add("cyl", Vector3(0, h + rh * 0.6 + 1.4, 0), Vector3(D2, 2.8, D2), white, Vector3.ZERO, 16)
		for k in 6:
			var a = TAU * k / 6.0
			_window(det, Vector3(sin(a) * -D2 * 0.5, h + rh * 0.6 + 1.5, cos(a) * -D2 * 0.5), rad_to_deg(a), rng)
		var y2 = h + rh * 0.6 + 2.8
		# üst çatı: aynı eğimde KESİK koni + yassı kapak (eski sivri koni + dikme "Disney şatosu" gibiydi)
		var H2 = D2 * 0.4 * 0.64
		roof.add("frustum", Vector3(0, y2 + H2 * 0.5, 0), Vector3(D2 + 1.6, H2, D2 + 1.6), white, Vector3.ZERO, 18)
		roof.add("cyl", Vector3(0, y2 + H2 + 0.08, 0), Vector3((D2 + 1.6) * 0.36 + 0.2, 0.16, (D2 + 1.6) * 0.36 + 0.2), white, Vector3.ZERO, 14)   # kapak çatı renginde (koyu kapak tepeden delik gibi görünüyordu)
		_ring(det, Vector3(0, y2 + 0.06, 0), (D2 + 1.6) * 0.5 - 0.05, 0.1, DARK, 18, 4)
		roof_top = y2 + H2 + 0.16
	var cyl = CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h - 0.5
	var extra: Array = []
	if not dome:   # üst küçük gövde + ikinci koni ayrı şekil (koninin üstünde)
		var c2 = UMB.new()
		c2.add("cyl", Vector3(0, h + D * 0.22 * 0.6 + 1.4, 0), Vector3(D * 0.5, 2.8, D * 0.5), white, Vector3.ZERO, 10)
		c2.add("cone", Vector3(0, h + D * 0.22 * 0.6 + 2.8 + D * 0.1, 0), Vector3(D * 0.5 + 1.6, D * 0.2, D * 0.5 + 1.6), white, Vector3.ZERO, 10)
		extra.append(HouseKit._hull(c2))
	return {"mbs": [walls, roof, det], "walls": walls.build(), "roof": roof.build(), "detail": det.build(), "w": D, "d": D, "h": h, "roof_top": roof_top, "cols": [],
		"roof_shape": HouseKit._hull(rcm), "body_shape": cyl, "extra_shapes": extra, "arch": 6 if dome else 5}


# ------------------------------------------------------------------ yerleştirici (HouseKit.Placer ile aynı düğüm yapısı)
class KPlacer extends HouseKit.Placer:
	var tpl: Array = []
	var inner = null
	var kw := {}
	var kr := {}
	var kd := {}
	var krecs: Array = []
	var roof_plain := false   # true: çatı da düz sıva malzemesi (Suna kubbeleri; kiremit dokusu yok)

	## pos: Godot dünya (taban merkezi), yaw: derece (Builder yerel yaw). ti: HouseKit şablon dizini (aynı dizindeki Konoha karşılığı)
	func kadd(pos: Vector3, yaw: float, wall_col: Color, roof_col: Color, ti: int) -> Dictionary:
		var t: Dictionary = tpl[ti]
		var xf = Transform3D(Basis(Vector3.UP, deg_to_rad(-yaw) + PI), pos)
		_rot()
		# WorldDamage: dizin HouseKit şablonununki (aynı w / d / h); yıkılma anındaki geçici görüntü eski şablonun meshidir
		var rec = {"pos": pos, "basis": xf.basis, "ti": ti, "scale": 1.0, "wall": wall_col, "roof": roof_col, "body": body, "mm": [], "shapes": []}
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

	func finish() -> void:
		if inner != null:
			inner.finish()
			inner = null
		super.finish()
		var vm = float(Game.settings["view"])
		var near_mm := {}   # hücre+parça -> yakın MultiMesh'ler (uzak kabuk görünürken gizlenir)
		var far := {}
		for pair in [[kw, "walls"], [kr, "roof"], [kd, "detail"]]:
			var dict: Dictionary = pair[0]
			var det = pair[1] == "detail"
			var csz: float = HouseKit.DET_CELL if det else 160.0
			for ti in dict:
				var items: Array = dict[ti]
				var cells = {}
				for it in items:
					var c = Vector2i(int(floor(it[0].origin.x / csz)), int(floor(it[0].origin.z / csz)))
					if not det:
						if not far.has(c):
							far[c] = []
						far[c].append([it[0], it[1], ti, pair[1]])
					if pair[1] == "walls":
						far[c].append([it[0], Color.WHITE, ti, "win"])
					if not cells.has(c):
						cells[c] = []
					cells[c].append(it)
				for c in cells:
					var arr: Array = cells[c]
					var mm = MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.use_colors = true
					mm.mesh = tpl[ti][pair[1]]
					mm.instance_count = arr.size()
					for i in arr.size():
						mm.set_instance_transform(i, arr[i][0])
						mm.set_instance_color(i, arr[i][1])
						arr[i][2]["mm"].append([mm, i, pair[1], arr[i][0]])
					var mmi = MultiMeshInstance3D.new()
					mmi.layers = 2
					mmi.multimesh = mm
					mmi.material_override = LazyFx.g("Props").roof_toon() if pair[1] == "roof" and not roof_plain else LazyFx.g("Props").toon()
					if det:
						mmi.visibility_range_end = HouseKit.DET_VIEW * vm
						mmi.visibility_range_end_margin = 40.0
						mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
					else:
						mmi.visibility_range_end = view * vm   # yakın/uzak geçişini kabuk yönetir (visibility_parent)
						var nk: Vector2i = c
						if not near_mm.has(nk):
							near_mm[nk] = []
						near_mm[nk].append(mmi)
					parent.add_child(mmi)
		for c in far:   # hücre başına tek kabuk: duvar + çatı aynı ağda, tek yüzey
			var mi = MeshInstance3D.new()
			mi.layers = 2
			mi.mesh = merge(far[c], "walls")
			mi.material_override = LazyFx.g("Props").toon() if roof_plain else LazyFx.g("Props").shell_toon()
			mi.visibility_range_begin = HouseKit.SHELL_NEAR * vm
			mi.visibility_range_begin_margin = 20.0
			mi.visibility_range_end = view * vm
			mi.visibility_range_end_margin = 60.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi, true)
			for n in near_mm.get(c, []):
				n.visibility_parent = n.get_path_to(mi)
		kw.clear(); kr.clear(); kd.clear()
		if not krecs.is_empty():
			WorldDamage.register_houses(krecs)
			krecs = []

	## Önizleme: her ev renkleri gömülü tek mesh (parça başına), gövde sahneye
	func preview_meshes() -> void:
		var per := {}
		for pair in [[kw, "walls"], [kr, "roof"], [kd, "detail"]]:
			for ti in pair[0]:
				for it in pair[0][ti]:
					var key2 = (it[0] as Transform3D).origin
					if not per.has(key2):
						per[key2] = {}
					per[key2][pair[1]] = [[it[0], it[1], ti]]
		for k in per:
			for part in per[k]:
				var mi = MeshInstance3D.new()
				mi.layers = 2
				mi.mesh = merge(per[k][part], part)
				mi.material_override = LazyFx.g("Props").roof_toon() if part == "roof" and not roof_plain else LazyFx.g("Props").toon()
				parent.add_child(mi)
		if is_instance_valid(body) and body.get_parent() == null:
			parent.add_child(body)
		for ob in old_bodies:
			if ob.get_parent() == null:
				parent.add_child(ob)

	## [xf, renk, şablon] listesini tek meshte birleştir (renk köşe rengine çarpılır) — HouseKit._merge'in bu şablonlarla olanı
	func merge(items: Array, part: String) -> ArrayMesh:
		var V = PackedVector3Array()
		var N = PackedVector3Array()
		var C = PackedColorArray()
		var U = PackedVector2Array()
		var I = PackedInt32Array()
		for it in items:
			var pt: String = it[3] if it.size() > 3 else part
			var tuv := Vector2(1, 0) if pt == "roof" else Vector2.ZERO
			var a: Array = tpl[it[2]]["arr"].get(pt, [])   # şablonda saklı köşe dizileri (iş parçacığında mesh okunmaz)
			if a.is_empty():
				continue   # penceresi olmayan şablon (diğer köy stilleri)
			var xf: Transform3D = it[0]
			var col: Color = it[1]
			var nb = xf.basis.inverse().transposed()
			var base = V.size()
			var v: PackedVector3Array = a[0]
			var nn: PackedVector3Array = a[1]
			var cc: PackedColorArray = a[2]
			for i in v.size():
				V.append(xf * v[i])
				N.append((nb * nn[i]).normalized())
				C.append(cc[i] * col)
				U.append(tuv)
			for i in (a[3] as PackedInt32Array):
				I.append(base + i)
		var out = ArrayMesh.new()
		if V.is_empty():
			return out
		var arrs = []
		arrs.resize(Mesh.ARRAY_MAX)
		arrs[Mesh.ARRAY_VERTEX] = V
		arrs[Mesh.ARRAY_NORMAL] = N
		arrs[Mesh.ARRAY_COLOR] = C
		arrs[Mesh.ARRAY_TEX_UV] = U
		arrs[Mesh.ARRAY_INDEX] = I
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
		return out
