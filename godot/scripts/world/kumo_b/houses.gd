extends RefCounted
## Kumo konut evleri — elle 3B, 20 YENİ tür (2026-12-05). Köy kurulumu (kumo_b/village.gd) evleri doğrudan buradan kurar
## (Builder.house / VillageStyles.kumo_house yolu kullanılmaz; OLDB=1 eski köy).
## Kaynak (_tmp/kref/kumo_*.jpg, köyler/Kumogakure.webp): anime Kumogakure — kaya iğnelerinin arasında ve üstünde silindir / kase
## biçimli "kupa" yapılar (dar taban, genişleyen gövde, üstte korkuluklu yuvarlak teras), mavi çatı / kuşak, beyaz-yeşilimsi gri sıva,
## Raikage binasındaki cam kuşak + sarı dikmeler; pazar sokağında mavi saçaklı alçak dükkânlar ve kanvas çadırlar; kayaya oyulmuş
## pencere ızgaralı evler. Ön cephe -Z, taban y = 0. Sivri uç yok.
## Tür seçimi bölgeye göre (pick): çarşı, demirhane, çekirdek konut, dış mahalle / tarla, sütun tepesi.

const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.12, 0.14, 0.18)
const GLASS := Color(0.55, 0.72, 0.85)   # MB.WIN_KEY: gece yanan pencere
const FRAME := Color(0.88, 0.89, 0.88)
const BLUE := Color(0.24, 0.44, 0.7)
const YEL := Color(0.9, 0.74, 0.22)
const WOOD := Color(0.45, 0.32, 0.22)
const WOOD_D := Color(0.32, 0.22, 0.15)
const METAL := Color(0.42, 0.44, 0.47)
const ROCK := Color(0.66, 0.62, 0.55)
const STONE := Color(0.8, 0.78, 0.74)
const BRICK := Color(0.56, 0.34, 0.26)
const PLANT := Color(0.3, 0.5, 0.27)
const CANVAS := Color(0.86, 0.82, 0.7)
const CLOTH := [Color(0.24, 0.44, 0.7), Color(0.92, 0.92, 0.9), Color(0.9, 0.74, 0.22), Color(0.2, 0.36, 0.5), Color(0.7, 0.28, 0.22)]
const W := Color(0.95, 0.95, 0.95)    # duvar (örnek rengiyle çarpılır)
const WB := Color(0.76, 0.78, 0.79)   # kaide / etek
const WL := Color(1, 1, 1)
const R := Color(1, 1, 1)             # çatı / kuşak (örnek çatı rengiyle: mavi)

## Mahalle paletleri: duvar (beyaz / yeşilimsi gri / krem / mavimsi), çatı (maviler, camgöbeği, arduvaz)
const PAL_W := [
	[Color(0.92, 0.93, 0.91), Color(0.88, 0.9, 0.88), Color(0.95, 0.95, 0.93)],
	[Color(0.8, 0.84, 0.8), Color(0.76, 0.8, 0.76), Color(0.84, 0.87, 0.83)],
	[Color(0.92, 0.9, 0.84), Color(0.9, 0.87, 0.8), Color(0.94, 0.92, 0.86)],
	[Color(0.84, 0.87, 0.9), Color(0.8, 0.84, 0.88), Color(0.88, 0.9, 0.92)],
	[Color(0.86, 0.86, 0.84), Color(0.82, 0.82, 0.8), Color(0.9, 0.9, 0.88)],
]
const PAL_R := [
	[Color(0.24, 0.45, 0.72), Color(0.2, 0.39, 0.64), Color(0.3, 0.52, 0.76)],
	[Color(0.22, 0.5, 0.56), Color(0.26, 0.45, 0.66), Color(0.2, 0.42, 0.5)],
	[Color(0.24, 0.45, 0.72), Color(0.36, 0.42, 0.5), Color(0.28, 0.48, 0.7)],
	[Color(0.18, 0.36, 0.6), Color(0.24, 0.45, 0.72), Color(0.4, 0.46, 0.54)],
	[Color(0.3, 0.52, 0.76), Color(0.24, 0.45, 0.72), Color(0.5, 0.32, 0.26)],
]
const TYPES := ["kase_kule", "davul_teras", "kupa", "kubbe_ev", "ikiz_silindir", "su_kulesi", "kaya_oyma", "konsol", "kademeli_halka",
	"fener_kule", "uzun_dukkan", "cadir", "cam_kusak", "disk_ev", "kapsul", "uclu_kule", "sarmal_kule", "halka_kisla", "yamac_teras", "demirci"]
## Bölge -> tür havuzu (aynı tür birden çok kez = ağırlık)
const POOL := {
	"market": [10, 10, 10, 11, 11, 12, 3, 4, 13, 18],
	"forge": [19, 19, 19, 19, 7, 10, 4, 11, 18],
	"core": [0, 1, 2, 4, 5, 8, 12, 13, 15, 16, 17, 3, 6, 9, 14, 18],
	"outer": [3, 6, 7, 8, 11, 14, 18, 0, 1, 5, 17, 19],
	"farm": [3, 7, 11, 14, 18, 6],
	"mesa": [0, 1, 2, 8, 9, 12, 13, 15, 16],
}

static var templates: Array = []
static var _mx := Mutex.new()


# ------------------------------------------------------------------ köy girişi
## Bölge havuzundan arsaya (en çok mw x md) sığan bir tür seç
static func pick(district: String, mw: float, md: float, rng: RandomNumberGenerator) -> int:
	ensure()
	var pool: Array = POOL.get(district, POOL["core"])
	for tries in 8:
		var ti := int(pool[rng.randi() % pool.size()])
		var t: Dictionary = templates[ti]
		if float(t["w"]) <= mw and float(t["d"]) <= md:
			return ti
	var best := -1
	var ba := 1e9
	for ti2 in pool:
		var t2: Dictionary = templates[int(ti2)]
		if float(t2["w"]) <= mw and float(t2["d"]) <= md and float(t2["w"]) * float(t2["d"]) < ba:
			ba = float(t2["w"]) * float(t2["d"])
			best = int(ti2)
	return best


## Builder._house_body kancası (b.house(..., "kumo", ...)): b.yoff zemine ayarlı. Bölge village.gd'nin ayarladığı district'ten,
## force_ti >= 0 ise o tür (bir kez). Sığan tür yoksa false (eski yol).
static var district := "core"
static var force_ti := -1
static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var ti := force_ti
	force_ti = -1
	if ti < 0:
		ti = pick(district, wdt + 1.5, dep + 1.5, rng)
	if ti < 0:
		ti = pick("farm", wdt + 3.0, dep + 3.0, rng)
	if ti < 0:
		return false
	var t := place(b, x, 0.0, n, yaw, ti, rng)
	b.last_house = {"w": t["w"], "d": t["d"], "h": t["h"], "cols": []}
	return true


## Evi kur: yerel (x, y, n), yaw (Builder: ön cephe yaw+180 yönüne bakar), ti tür. Yerleşim kaydı (peyzaj / kapatıcı) village.gd'de.
static func place(b, x: float, y: float, n: float, yaw: float, ti: int, rng: RandomNumberGenerator) -> Dictionary:
	ensure()
	var sector := absi(hash(Vector2i(floori(x / 180.0), floori(n / 180.0)))) % 5
	var pw: Array = PAL_W[sector]
	var pr: Array = PAL_R[sector]
	var wcol: Color = pw[rng.randi() % pw.size()].darkened(rng.randf_range(0.0, 0.05))
	var rcol: Color = pr[rng.randi() % pr.size()]
	var kp = _placer(b)
	var t: Dictionary = templates[ti]
	kp.kmadd(b.w(Vector3(x, y, n)), yaw, wcol, rcol, ti, int(t["dti"]))
	return t


static func _placer(b):
	if b.placer != null and b.placer.has_method("kmadd"):
		return b.placer
	var kp = MPlacer.new(b.root, b.key)
	kp.view = b.view_dist
	kp.pack_chance = 0.0
	kp.tpl = templates
	if "roof_plain" in kp:
		kp.set("roof_plain", true)   # çatı / kuşak düz boya (kiremit dokusu yok)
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
	print("BP kumo evleri %d tur, %d ms, ortalama %d en cok %d ucgen" % [templates.size(), Time.get_ticks_msec() - t0, tot / templates.size(), mx])
	var kp = MPlacer.new(b.root, b.key)
	kp.tpl = templates
	if "roof_plain" in kp:
		kp.set("roof_plain", true)
	var rng = RandomNumberGenerator.new()
	var only := OS.get_environment("KUMO_T")
	for k in templates.size():
		if only != "" and str(k) != only:
			continue
		rng.seed = 300 + k
		var s := k % 5
		var lx = x + (k % 5 - 2) * 27.0 if only == "" else x
		var ln = n + (k / 5 - 1.5) * 27.0 * -dn if only == "" else n
		kp.kmadd(b.w(Vector3(lx, 0, ln)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][rng.randi() % 3], PAL_R[s][rng.randi() % 3], k, int(templates[k]["dti"]))
		print("BP tur %d %s  w %.1f d %.1f h %.1f ucgen %d sekil %d" % [k, TYPES[k], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"], templates[k]["shapes"].size()])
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
		0: return _t_kase_kule(T)
		1: return _t_davul_teras(T)
		2: return _t_kupa(T)
		3: return _t_kubbe_ev(T)
		4: return _t_ikiz_silindir(T)
		5: return _t_su_kulesi(T)
		6: return _t_kaya_oyma(T)
		7: return _t_konsol(T)
		8: return _t_kademeli_halka(T)
		9: return _t_fener_kule(T)
		10: return _t_uzun_dukkan(T)
		11: return _t_cadir(T)
		12: return _t_cam_kusak(T)
		13: return _t_disk_ev(T)
		14: return _t_kapsul(T)
		15: return _t_uclu_kule(T)
		16: return _t_sarmal_kule(T)
		17: return _t_halka_kisla(T)
		18: return _t_yamac_teras(T)
	return _t_demirci(T)


static func _new_t(rng: RandomNumberGenerator) -> Dictionary:
	var walls = KH.UMB.new()
	walls.soft = 0.3
	walls.min_big = 1.5
	var roof = KH.UMB.new()
	roof.soft = 0.15
	var det = KH.UMB.new()
	det.soft = 0.05
	det.cheap = true
	det.min_big = 2.6   # küçük ayrıntı düz kutu (üçgen bütçesi)
	return {"w": walls, "r": roof, "d": det, "rng": rng, "solid": [], "cloth": CLOTH[rng.randi() % CLOTH.size()]}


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
	var dti := 0
	var best := 1e18
	for k in HouseKit.templates.size():
		var o: Dictionary = HouseKit.templates[k]
		var e := absf(float(o["w"]) - w) + absf(float(o["d"]) - d) + absf(float(o["h"]) - h) * 0.6
		if e < best:
			best = e
			dti = k
	return {"arr": arrs, "walls": walls.build(), "roof": roof.build(), "detail": det.build(), "w": w, "d": d, "h": h,
		"roof_top": float(dims[3]) if dims.size() > 3 else h, "shapes": shapes, "cols": [], "arch": 6, "kind": "kumo",
		"floors": maxi(1, roundi(h / 3.6)), "tris": tris, "dti": dti}


# ------------------------------------------------------------------ yardımcılar (şablon uzayı: ön -Z)
static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, -cos(a))


static func _ry(a: float) -> float:
	return rad_to_deg(PI - a)


## Profil (r, y) dönel yüzey, tek parça (çarpışma o parçanın köşelerinden: profil dışbükey ya da genişleyen olmalı)
static func _lathe(mb, c: Vector3, prof: Array, col: Color, seg := 20, sx := 1.0, sz := 1.0) -> void:
	var st: int = mb.verts.size()
	var n := prof.size()
	for i in n:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n - 1)]
		var tg := (pb - pa).normalized()
		var nr := Vector2(tg.y, -tg.x)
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


## Pencere: koyu mavi cam + beyaz kasa (üst / alt / yan) + mavi denizlik; round = lomboz
static func _win(T: Dictionary, c: Vector3, y: float, r: float, a: float, w := 1.0, h := 1.3, round := false) -> void:
	var d := _dir(a)
	var p := c + d * (r + 0.02) + Vector3(0, y, 0)
	var ry := _ry(a)
	if round:
		T["d"].add("cyl", p, Vector3(w, 0.16, w), GLASS, Vector3(90, ry, 0), 12)
		T["d"].add("cyl", p - d * 0.04, Vector3(w + 0.3, 0.12, w + 0.3), FRAME, Vector3(90, ry, 0), 12)
		return
	T["d"].add("box", p, Vector3(w, h, 0.16), GLASS, Vector3(0, ry, 0))
	T["d"].add("box", p + Vector3(0, h * 0.5 + 0.07, 0) + d * 0.04, Vector3(w + 0.26, 0.14, 0.24), FRAME, Vector3(0, ry, 0))
	T["d"].add("box", p - Vector3(0, h * 0.5 + 0.07, 0) + d * 0.08, Vector3(w + 0.34, 0.12, 0.34), BLUE, Vector3(0, ry, 0))


## Kapı: koyu boşluk + beyaz kasa + mavi saçak (eğik); p: duvar yüzü taban
static func _door(T: Dictionary, p: Vector3, a: float, w := 1.5, h := 2.4) -> void:
	var d := _dir(a)
	var ry := _ry(a)
	var q := p + d * 0.03
	T["d"].add("box", q + Vector3(0, h * 0.5, 0), Vector3(w, h, 0.2), DARK, Vector3(0, ry, 0))
	for s in [-1.0, 1.0]:
		var side: Vector3 = Vector3(cos(a), 0, sin(a)) * s * (w * 0.5 + 0.1)
		T["d"].add("box", q + side + Vector3(0, h * 0.5, 0) + d * 0.05, Vector3(0.18, h, 0.26), FRAME, Vector3(0, ry, 0))
	T["d"].add("box", q + Vector3(0, h + 0.4, 0) + d * 0.45, Vector3(w + 1.0, 0.12, 1.0), BLUE, Vector3(-14, ry, 0))
	T["d"].add("box", q + Vector3(0, 0.06, 0) + d * 0.35, Vector3(w + 0.6, 0.12, 0.7), WB, Vector3(0, ry, 0))


## Korkuluk halkası: dikmeler + üst boru (görsel; alçak, çarpışmasız)
static func _rail(T: Dictionary, c: Vector3, y: float, r: float, posts := 16, h := 1.0) -> void:
	for k in posts:
		var a := TAU * k / posts
		T["d"].add("box", c + _dir(a) * r + Vector3(0, y + h * 0.5, 0), Vector3(0.1, h, 0.1), METAL, Vector3(0, _ry(a), 0))
	KH._ring(T["d"], c + Vector3(0, y + h, 0), r, 0.06, METAL, maxi(16, posts + 4), 3)


## Düz korkuluk (iki uç arası)
static func _rail_line(T: Dictionary, a: Vector3, e: Vector3, h := 1.0) -> void:
	var L := a.distance_to(e)
	var cnt := maxi(2, int(L / 1.4) + 1)
	for k in cnt:
		var p := a.lerp(e, float(k) / (cnt - 1))
		T["d"].add("box", p + Vector3(0, h * 0.5, 0), Vector3(0.1, h, 0.1), METAL)
	KH._rod(T["d"], a + Vector3(0, h, 0), e + Vector3(0, h, 0), 0.12, METAL, 4)


static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W, ry := 0.0) -> void:
	T["w"].add("box", p, s, col, Vector3(0, ry, 0))


## Ayrıntıdaki katı kutu (basamak, alçak duvar): çarpışma görünen kutudan
static func _dsolid(T: Dictionary, p: Vector3, s: Vector3, col: Color, ry := 0.0, rx := 0.0) -> void:
	T["d"].add("box", p, s, col, Vector3(rx, ry, 0))
	var b := Basis.from_euler(Vector3(deg_to_rad(rx), deg_to_rad(ry), 0))
	var h := s * 0.5
	var pts := PackedVector3Array()
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				pts.append(p + b * Vector3(h.x * x, h.y * y, h.z * z))
	T["solid"].append(pts)


## Ayrıntıdaki katı silindir (su deposu, baca)
static func _dcyl(T: Dictionary, p: Vector3, dia: float, h: float, col: Color, seg := 12) -> void:
	T["d"].add("cyl", p, Vector3(dia, h, dia), col, Vector3.ZERO, seg)
	var pts := PackedVector3Array()
	for k in 12:
		var a := TAU * k / 12.0
		for y in [-0.5, 0.5]:
			pts.append(p + Vector3(cos(a) * dia * 0.5, h * y, sin(a) * dia * 0.5))
	T["solid"].append(pts)


## Saksı / çiçeklik: taş kutu + yuvarlak çalılar
static func _planter(T: Dictionary, p: Vector3, w: float, d: float) -> void:
	T["d"].add("box", p + Vector3(0, 0.3, 0), Vector3(w, 0.6, d), WB, Vector3.ZERO)
	var rng: RandomNumberGenerator = T["rng"]
	var cnt := maxi(1, int(w / 1.1))
	for k in cnt:
		var x := lerpf(-w * 0.5 + 0.5, w * 0.5 - 0.5, (k + 0.5) / cnt)
		T["d"].add("sphere", p + Vector3(x, 0.8, rng.randf_range(-0.15, 0.15)), Vector3(0.9, 0.75, 0.9) * rng.randf_range(0.8, 1.2), PLANT.darkened(rng.randf() * 0.2), Vector3.ZERO, 7)


## Gövdeyi saran mavi kuşak (çatı rengi)
static func _band(T: Dictionary, c: Vector3, y: float, r: float, h := 0.5, seg := 22) -> void:
	T["r"].add("cyl", c + Vector3(0, y, 0), Vector3((r + 0.18) * 2.0, h, (r + 0.18) * 2.0), R, Vector3.ZERO, seg)


## Pencere halkası (silindir gövde): cnt pencere, ön (a=0) çevresi skip_front ise boş
static func _win_ring(T: Dictionary, c: Vector3, y: float, r: float, cnt: int, skip_front := false, w := 1.0, h := 1.3, round := false, a0 := 0.0) -> void:
	for k in cnt:
		var a := TAU * (k + 0.5) / cnt + a0
		if skip_front and absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		_win(T, c, y, r, a, w, h, round)


## Basık mavi kubbe (çatı): taban y, yarıçap r, yükseklik h
static func _dome(T: Dictionary, c: Vector3, y: float, r: float, h: float, seg := 20) -> void:
	T["r"].add("hemi", c + Vector3(0, y, 0), Vector3(r * 2.0, h * 2.0, r * 2.0), R, Vector3.ZERO, seg)


# ------------------------------------------------------------------ 20 tür
## 1) Kase kule (ref: sahnenin önündeki üst üste kase gövdeler): kaide + üç genişleyen kase, her kasenin kenarında korkuluklu teras
static func _t_kase_kule(T: Dictionary) -> Array:
	T["w"].add("cyl", Vector3(0, 1.5, 0), Vector3(5.6, 3.0, 5.6), WB, Vector3.ZERO, 18)
	_door(T, Vector3(0, 0, -2.8), 0.0, 1.3, 2.3)
	var y := 3.0
	var rt := 0.0
	for k in 3:
		var rb := 2.9 + k * 0.5
		rt = rb + 2.1
		var h := 3.3
		_lathe(T["w"], Vector3.ZERO, [Vector2(rb, y), Vector2(rt, y + h)], W if k % 2 == 0 else WL, 22)
		T["r"].add("cyl", Vector3(0, y + h + 0.17, 0), Vector3(rt * 2.0 + 0.3, 0.34, rt * 2.0 + 0.3), R, Vector3.ZERO, 22)
		_win_ring(T, Vector3.ZERO, y + h * 0.55, (rb + rt) * 0.5 + 0.05, 6 + k, false, 0.8, 1.0, false, k * 0.3)
		_rail(T, Vector3.ZERO, y + h + 0.34, rt - 0.05, 14 + k * 2, 0.9)
		y += h + 0.34
	_dome(T, Vector3.ZERO, y, rt - 0.6, 2.0)
	return [rt * 2.0 + 0.6, rt * 2.0 + 0.6, y + 2.0, y + 2.0]


## 2) Davul teras: geniş alçak silindir, iki pencere sırası, korkuluklu çatı terası, kubbeli merdiven köşkü, saksılar
static func _t_davul_teras(T: Dictionary) -> Array:
	var r := 6.4
	var h := 6.4
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 26)
	T["w"].add("cyl", Vector3(0, 0.4, 0), Vector3(r * 2 + 0.4, 0.8, r * 2 + 0.4), WB, Vector3.ZERO, 26)
	_band(T, Vector3.ZERO, 3.3, r, 0.4, 26)
	T["r"].add("cyl", Vector3(0, h + 0.2, 0), Vector3(r * 2 + 0.5, 0.4, r * 2 + 0.5), R, Vector3.ZERO, 26)
	_win_ring(T, Vector3.ZERO, 1.9, r, 9, true, 1.0, 1.2)
	_win_ring(T, Vector3.ZERO, 4.8, r, 10, false, 1.0, 1.2, false, 0.2)
	_rail(T, Vector3.ZERO, h + 0.4, r + 0.05, 20, 1.0)
	T["w"].add("cyl", Vector3(-2.6, h + 1.7, 2.2), Vector3(3.4, 2.6, 3.4), WL, Vector3.ZERO, 14)
	_dome(T, Vector3(-2.6, 0, 2.2), h + 3.0, 1.9, 1.2, 14)
	_door(T, Vector3(-2.6, h + 0.4, 2.2 - 1.7), 0.0, 1.0, 1.9)
	_planter(T, Vector3(2.4, h + 0.4, -1.4), 3.0, 1.0)
	_planter(T, Vector3(1.6, h + 0.4, 3.2), 2.2, 1.0)
	_door(T, Vector3(0, 0, -r), 0.0)
	return [r * 2 + 0.6, r * 2 + 0.6, h + 0.4, h + 4.2]


## 3) Kupa (ref: dar ayak üstünde genişleyen kupa gövdeler): ayak, açılan boyun, pencereli kupa, korkuluklu düz çatı + ışıklık
static func _t_kupa(T: Dictionary) -> Array:
	_lathe(T["w"], Vector3.ZERO, [Vector2(2.5, 0.0), Vector2(2.2, 3.2)], WB, 18)
	T["w"].add("cyl", Vector3(0, 0.15, 0), Vector3(5.6, 0.3, 5.6), WB, Vector3.ZERO, 18)
	_lathe(T["w"], Vector3.ZERO, [Vector2(2.2, 3.2), Vector2(6.2, 5.4)], WL, 24)
	T["w"].add("cyl", Vector3(0, 7.4, 0), Vector3(12.4, 4.0, 12.4), W, Vector3.ZERO, 24)
	_band(T, Vector3.ZERO, 5.6, 6.2, 0.4, 24)
	T["r"].add("cyl", Vector3(0, 9.65, 0), Vector3(13.0, 0.5, 13.0), R, Vector3.ZERO, 24)
	_dome(T, Vector3.ZERO, 9.9, 2.0, 0.9, 14)
	_win_ring(T, Vector3.ZERO, 7.5, 6.2, 11, false, 1.1, 1.6)
	_rail(T, Vector3.ZERO, 9.9, 6.3, 20, 0.9)
	_door(T, Vector3(0, 0, -2.45), 0.0, 1.2, 2.2)
	for k in 6:   # boyun altında payandalar
		var a := TAU * (k + 0.5) / 6.0
		KH._rod(T["d"], _dir(a) * 2.4 + Vector3(0, 1.4, 0), _dir(a) * 5.0 + Vector3(0, 4.9, 0), 0.24, METAL, 6)
	return [13.2, 13.2, 9.9, 10.8]


## 4) Kubbe ev: alçak silindir + büyük mavi kubbe, çatılı giriş köşkü, lombozlar
static func _t_kubbe_ev(T: Dictionary) -> Array:
	T["w"].add("cyl", Vector3(0, 2.1, 0), Vector3(10.0, 4.2, 10.0), W, Vector3.ZERO, 24)
	T["w"].add("cyl", Vector3(0, 0.3, 0), Vector3(10.4, 0.6, 10.4), WB, Vector3.ZERO, 24)
	T["r"].add("cyl", Vector3(0, 4.3, 0), Vector3(10.7, 0.35, 10.7), R, Vector3.ZERO, 24)
	_dome(T, Vector3.ZERO, 4.4, 5.1, 3.6, 24)
	_win_ring(T, Vector3.ZERO, 2.3, 5.0, 7, true, 0.9, 0.9, true)
	_blk(T, Vector3(0, 1.5, -5.4), Vector3(3.4, 3.0, 1.8), W)
	T["r"].add("halfcyl", Vector3(0, 3.0, -5.5), Vector3(2.0, 1.6, 3.6), R, Vector3(0, 90, 0), 10)
	_door(T, Vector3(0, 0, -6.3), 0.0, 1.4, 2.3)
	T["d"].add("cyl", Vector3(1.8, 7.2, 1.2), Vector3(0.6, 1.2, 0.6), METAL, Vector3.ZERO, 8)   # baca
	return [11.0, 13.0, 8.0, 8.0]


## 5) İkiz silindir: farklı boyda iki silindir gövde, aradaki geçiş bloğu, düz mavi kapaklar
static func _t_ikiz_silindir(T: Dictionary) -> Array:
	var A := Vector3(-2.7, 0, 0.6)
	var B := Vector3(3.5, 0, -0.4)
	T["w"].add("cyl", A + Vector3(0, 4.6, 0), Vector3(8.0, 9.2, 8.0), W, Vector3.ZERO, 22)
	T["w"].add("cyl", B + Vector3(0, 3.0, 0), Vector3(6.6, 6.0, 6.6), WL, Vector3.ZERO, 20)
	_blk(T, Vector3(0.6, 2.6, 0.1), Vector3(3.6, 5.2, 4.4), W)
	T["r"].add("cyl", A + Vector3(0, 9.4, 0), Vector3(8.6, 0.45, 8.6), R, Vector3.ZERO, 22)
	T["r"].add("cyl", B + Vector3(0, 6.2, 0), Vector3(7.2, 0.45, 7.2), R, Vector3.ZERO, 20)
	_band(T, A, 4.6, 4.0, 0.4)
	_dome(T, A, 9.6, 2.4, 1.0, 14)
	_win_ring(T, A, 2.4, 4.0, 6, false, 0.9, 1.2, false, 1.2)
	_win_ring(T, A, 6.8, 4.0, 7, false, 0.9, 1.2)
	_win_ring(T, B, 3.8, 3.3, 6, false, 0.8, 1.1, false, 0.4)
	_rail(T, B, 6.4, 3.4, 14, 0.9)
	_door(T, B + Vector3(0, 0, -3.3), 0.0, 1.3, 2.3)
	return [15.2, 9.4, 9.6, 10.6]


## 6) Su kuleli ev: silindir gövde, kat kuşakları, çatıda dört ayaklı kuşaklı su deposu (Kumo depoları)
static func _t_su_kulesi(T: Dictionary) -> Array:
	var r := 4.8
	var h := 7.4
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 22)
	_band(T, Vector3.ZERO, 3.7, r, 0.45)
	T["r"].add("cyl", Vector3(0, h + 0.2, 0), Vector3(r * 2 + 0.5, 0.4, r * 2 + 0.5), R, Vector3.ZERO, 22)
	_win_ring(T, Vector3.ZERO, 1.9, r, 6, true)
	_win_ring(T, Vector3.ZERO, 5.6, r, 7, false, 1.0, 1.2, false, 0.3)
	var ty := h + 0.4
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		KH._rod(T["d"], _dir(a) * 2.2 + Vector3(0, ty, 0), _dir(a) * 1.6 + Vector3(0, ty + 2.4, 0), 0.22, METAL, 6)
	_dcyl(T, Vector3(0, ty + 2.4 + 1.6, 0), 4.0, 3.2, Color(0.58, 0.5, 0.42), 14)
	for yy in [0.7, 2.0, 3.0]:
		KH._ring(T["d"], Vector3(0, ty + 2.4 + yy, 0), 2.04, 0.07, METAL, 18, 4)
	T["r"].add("cyl", Vector3(0, ty + 5.75, 0), Vector3(4.4, 0.3, 4.4), R, Vector3.ZERO, 14)
	_rail(T, Vector3.ZERO, h + 0.4, r + 0.05, 16, 0.9)
	_door(T, Vector3(0, 0, -r), 0.0)
	return [r * 2 + 0.6, r * 2 + 0.6, h + 0.4, ty + 5.9]


## 7) Kayaya oyma ev (ref: kayanın içine açılmış pencere ızgarası): kaya kütlesi, düz sıva cephe, pencere ızgarası, balkon, tepede yeşillik
static func _t_kaya_oyma(T: Dictionary) -> Array:
	T["w"].add("boulder", Vector3(0, 4.4, 1.6), Vector3(13.0, 10.0, 10.0), ROCK, Vector3(0, 25, 0), 5)
	_blk(T, Vector3(0, 3.6, -3.5), Vector3(9.0, 7.2, 1.2), W)
	T["r"].add("box", Vector3(0, 7.35, -3.6), Vector3(9.6, 0.3, 1.8), R)
	for row in 2:
		for col in 3:
			var x := -2.8 + col * 2.8
			if row == 0 and col == 1:
				continue
			var p := Vector3(x, 1.9 + row * 3.2, -4.12)
			T["d"].add("box", p, Vector3(1.8, 1.6, 0.16), GLASS)
			for gx in [-0.45, 0.45]:
				T["d"].add("box", p + Vector3(gx, 0, -0.06), Vector3(0.06, 1.6, 0.06), FRAME)
			T["d"].add("box", p + Vector3(0, 0, -0.06), Vector3(1.8, 0.06, 0.06), FRAME)
			T["d"].add("box", p + Vector3(0, 0.88, -0.05), Vector3(2.1, 0.16, 0.2), BLUE)
	_dsolid(T, Vector3(0, 3.6, -4.7), Vector3(4.0, 0.3, 1.8), WB)   # balkon
	_rail_line(T, Vector3(-2.0, 3.75, -5.5), Vector3(2.0, 3.75, -5.5), 0.9)
	_door(T, Vector3(0, 0, -4.1), 0.0, 1.5, 2.4)
	var rng: RandomNumberGenerator = T["rng"]
	for k in 5:
		T["d"].add("sphere", Vector3(rng.randf_range(-3.5, 3.5), 8.8 + rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, 3.5)), Vector3(2.6, 1.4, 2.6), PLANT.darkened(rng.randf() * 0.2), Vector3.ZERO, 8)
	return [13.6, 12.0, 9.2, 9.6]


## 8) Konsol ev: taş alt kat, payandalarla taşan üst kat, eğik mavi çatı, yandan üst kata dış merdiven
static func _t_konsol(T: Dictionary) -> Array:
	_blk(T, Vector3(0, 1.6, 0.4), Vector3(6.4, 3.2, 6.4), WB)
	T["w"].soft = 0.5
	_blk(T, Vector3(0, 5.3, 0), Vector3(10.4, 4.2, 9.0), W)
	T["w"].soft = 0.3
	T["r"].add("box", Vector3(0, 7.75, 0.2), Vector3(11.6, 0.35, 10.6), R, Vector3(-7, 0, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			KH._rod(T["d"], Vector3(sx * 3.0, 0.8, 0.4 + sz * 3.0), Vector3(sx * 4.6, 3.2, sz * 4.2), 0.3, WOOD, 6)
	for x in [-3.2, 0.0, 3.2]:
		_win(T, Vector3(x, 0, 0), 5.4, 4.5, 0.0, 1.3, 1.5)
		_win(T, Vector3(x, 0, 0), 5.4, 4.5, PI, 1.3, 1.5)
	_win(T, Vector3(0, 0, -1.5), 5.4, 5.2, -PI * 0.5, 1.2, 1.4)
	_door(T, Vector3(0, 0, -2.8), 0.0, 1.4, 2.3)
	_door(T, Vector3(5.2, 3.2, 1.6), PI * 0.5, 1.2, 2.1)
	for k in 8:   # dış merdiven (sağ yan, arkadan öne yükselir)
		var t := float(k) / 8.0
		_dsolid(T, Vector3(6.3, 0.2 + t * 3.0, -2.2 + t * 3.5), Vector3(1.6, 0.4, 0.55), STONE)
	_dsolid(T, Vector3(6.3, 3.0, 2.0), Vector3(1.6, 0.4, 1.6), STONE)
	return [14.4, 11.2, 7.9, 8.6]


## 9) Kademeli halka: üç geri çekilen silindir kat, her kademede saksılı teras + korkuluk
static func _t_kademeli_halka(T: Dictionary) -> Array:
	var y := 0.0
	var rs := [6.8, 5.0, 3.3]
	var hs := [3.4, 3.2, 3.0]
	for k in 3:
		var r: float = rs[k]
		var h: float = hs[k]
		T["w"].add("cyl", Vector3(0, y + h * 0.5, 0), Vector3(r * 2, h, r * 2), W if k != 1 else WL, Vector3.ZERO, 24)
		T["r"].add("cyl", Vector3(0, y + h + 0.15, 0), Vector3(r * 2 + 0.4, 0.3, r * 2 + 0.4), R, Vector3.ZERO, 24)
		_win_ring(T, Vector3.ZERO, y + h * 0.5, r, 8 - k * 2, k == 0, 0.9, 1.1)
		if k < 2:
			var rn: float = rs[k + 1]
			var pr := (r + rn) * 0.5
			for j in 6:
				var a := TAU * (j + 0.25) / 6.0
				T["d"].add("sphere", _dir(a) * pr + Vector3(0, y + h + 0.7, 0), Vector3(1.4, 0.9, 1.4), PLANT, Vector3.ZERO, 7)
			_rail(T, Vector3.ZERO, y + h + 0.3, r - 0.1, 16, 0.8)
		y += h + 0.3
	_dome(T, Vector3.ZERO, y, 3.0, 1.4, 16)
	_door(T, Vector3(0, 0, -6.8), 0.0)
	return [14.2, 14.2, y + 1.4, y + 1.4]


## 10) Fener kule (gözcü evi): kaide, ince gövde, balkon, cam fener odası, basık mavi başlık
static func _t_fener_kule(T: Dictionary) -> Array:
	T["w"].add("cyl", Vector3(0, 1.6, 0), Vector3(8.0, 3.2, 8.0), WB, Vector3.ZERO, 20)
	T["r"].add("cyl", Vector3(0, 3.35, 0), Vector3(8.4, 0.3, 8.4), R, Vector3.ZERO, 20)
	T["w"].add("cyl", Vector3(0, 9.4, 0), Vector3(5.0, 12.0, 5.0), W, Vector3.ZERO, 18)
	_band(T, Vector3.ZERO, 9.4, 2.5, 0.35, 18)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_win(T, Vector3.ZERO, 6.4, 2.5, a, 0.6, 1.6)
		_win(T, Vector3.ZERO, 12.0, 2.5, a + 0.4, 0.6, 1.6)
	T["r"].add("cyl", Vector3(0, 15.6, 0), Vector3(8.4, 0.5, 8.4), R, Vector3.ZERO, 20)
	_rail(T, Vector3.ZERO, 15.85, 4.1, 16, 1.0)
	T["d"].add("cyl", Vector3(0, 17.15, 0), Vector3(5.4, 2.6, 5.4), GLASS, Vector3.ZERO, 16)
	for k in 8:
		var a := TAU * k / 8.0
		T["d"].add("box", _dir(a) * 2.72 + Vector3(0, 17.15, 0), Vector3(0.2, 2.6, 0.2), FRAME, Vector3(0, _ry(a), 0))
	T["r"].add("frustum", Vector3(0, 19.25, 0), Vector3(6.6, 1.6, 6.6), R, Vector3.ZERO, 18)
	T["r"].add("cyl", Vector3(0, 20.25, 0), Vector3(1.4, 0.4, 1.4), R, Vector3.ZERO, 10)
	_door(T, Vector3(0, 0, -4.0), 0.0, 1.4, 2.4)
	return [8.6, 8.6, 20.4, 20.4]


## 11) Uzun dükkân (ref pazar sokağı: alçak, mavi saçaklı): açık dükkân önü, tezgâh, noren, kasalar, tabela
static func _t_uzun_dukkan(T: Dictionary) -> Array:
	T["w"].soft = 0.45
	_blk(T, Vector3(0, 2.1, 0.4), Vector3(14.0, 4.2, 7.2), W)
	T["w"].soft = 0.3
	_blk(T, Vector3(0, 0.25, 0.4), Vector3(14.4, 0.5, 7.6), WB)
	T["r"].add("box", Vector3(0, 4.55, -0.4), Vector3(15.2, 0.32, 9.8), R, Vector3(-6, 0, 0))
	T["d"].add("box", Vector3(0, 1.75, -3.22), Vector3(10.0, 2.7, 0.14), DARK)
	_dsolid(T, Vector3(0, 0.55, -3.9), Vector3(10.0, 1.1, 0.8), WOOD)
	for k in 6:
		var x := -4.2 + k * 1.68
		T["d"].add("box", Vector3(x, 2.75, -3.36), Vector3(1.5, 0.9, 0.04), CLOTH[k % 2] if k % 2 == 0 else FRAME)
	T["d"].add("box", Vector3(0, 3.6, -3.4), Vector3(6.0, 0.7, 0.14), WOOD_D)
	T["d"].add("box", Vector3(0, 3.6, -3.48), Vector3(5.4, 0.5, 0.04), YEL)
	var rng: RandomNumberGenerator = T["rng"]
	for k in 4:   # tezgâh üstü mallar + yanda kasalar
		T["d"].add("box", Vector3(-3.6 + k * 2.4, 1.3, -3.9), Vector3(1.4, 0.4, 0.6), [Color(0.8, 0.5, 0.25), Color(0.5, 0.62, 0.3), METAL, Color(0.7, 0.66, 0.55)][k], Vector3(0, rng.randf_range(-8, 8), 0))
	_dsolid(T, Vector3(6.2, 0.45, -4.4), Vector3(1.0, 0.9, 1.0), WOOD)
	_dsolid(T, Vector3(6.4, 1.3, -4.3), Vector3(0.8, 0.8, 0.8), WOOD_D, 20.0)
	for x in [-5.0, -1.6, 1.8, 5.2]:
		_win(T, Vector3(x, 0, 0.4), 2.6, 3.6, PI, 1.2, 1.2)
	_win(T, Vector3(0, 0, 0.4), 2.6, 7.0, PI * 0.5, 1.2, 1.2)
	_win(T, Vector3(0, 0, 0.4), 2.6, 7.0, -PI * 0.5, 1.2, 1.2)
	return [15.4, 10.0, 4.6, 5.2]


## 12) Kanvas çadır ev (ref: pazar / ordugâh çadırları): ahşap döşek, alçak kanvas duvar, beşik kanvas çatı, açık kapı kanadı, ip kazıklar
static func _t_cadir(T: Dictionary) -> Array:
	_dsolid(T, Vector3(0, 0.25, 0), Vector3(9.6, 0.5, 11.4), WOOD)
	_blk(T, Vector3(0, 1.1, 0), Vector3(7.6, 1.2, 9.4), CANVAS)
	T["w"].add("prism", Vector3(0, 3.35, 0), Vector3(8.0, 3.3, 9.8), CANVAS * Color(1.04, 1.04, 1.04), Vector3.ZERO)
	T["d"].add("box", Vector3(0, 1.8, -4.73), Vector3(2.0, 2.6, 0.06), DARK)
	T["d"].add("box", Vector3(1.3, 1.9, -5.0), Vector3(0.9, 2.4, 0.06), CANVAS.darkened(0.15), Vector3(0, -35, 0))
	KH._rod(T["d"], Vector3(0, 5.0, -5.1), Vector3(0, 5.0, 5.1), 0.18, WOOD, 6)
	for sz in [-1.0, 1.0]:
		KH._rod(T["d"], Vector3(0, 0.5, sz * 4.9), Vector3(0, 5.1, sz * 4.9), 0.2, WOOD, 6)
		for sx in [-1.0, 1.0]:
			KH._rod(T["d"], Vector3(sx * 2.2, 3.9, sz * 4.9), Vector3(sx * 4.6, 0.5, sz * 5.6), 0.04, CANVAS.darkened(0.4), 4)
	T["d"].add("box", Vector3(0, 4.0, -4.95), Vector3(1.4, 0.9, 0.04), BLUE)
	_dsolid(T, Vector3(-3.0, 0.9, -5.2), Vector3(1.0, 0.8, 1.0), WOOD_D)
	return [9.8, 11.8, 5.0, 5.2]


## 13) Cam kuşaklı davul (Raikage binasının küçük kardeşi): iki mavi kuşak arasında sürekli cam bant + sarı dikmeler, basık kubbe
static func _t_cam_kusak(T: Dictionary) -> Array:
	var r := 5.5
	T["w"].add("cyl", Vector3(0, 3.8, 0), Vector3(r * 2, 7.6, r * 2), W, Vector3.ZERO, 24)
	_band(T, Vector3.ZERO, 2.9, r, 0.6, 24)
	T["d"].add("cyl", Vector3(0, 4.6, 0), Vector3(r * 2 + 0.16, 2.4, r * 2 + 0.16), GLASS, Vector3.ZERO, 24)
	for k in 16:
		var a := TAU * k / 16.0
		T["d"].add("box", _dir(a) * (r + 0.12) + Vector3(0, 4.6, 0), Vector3(0.22, 2.4, 0.12), YEL, Vector3(0, _ry(a), 0))
	T["d"].add("cyl", Vector3(0, 5.95, 0), Vector3(r * 2 + 0.5, 0.36, r * 2 + 0.5), YEL, Vector3.ZERO, 24)
	T["r"].add("cyl", Vector3(0, 7.75, 0), Vector3(r * 2 + 0.5, 0.3, r * 2 + 0.5), R, Vector3.ZERO, 24)
	_dome(T, Vector3.ZERO, 7.9, r - 0.4, 2.2, 22)
	_win_ring(T, Vector3.ZERO, 1.4, r, 6, true, 0.9, 1.0)
	_door(T, Vector3(0, 0, -r), 0.0, 1.6, 2.2)
	return [r * 2 + 0.8, r * 2 + 0.8, 10.1, 10.1]


## 14) Disk ev: tek ayak üstünde geniş disk kat, pencere kuşağı, dört çelik destek, küçük kubbe
static func _t_disk_ev(T: Dictionary) -> Array:
	_lathe(T["w"], Vector3.ZERO, [Vector2(2.5, 0.0), Vector2(2.2, 4.6)], WB, 18)
	T["w"].add("cyl", Vector3(0, 0.15, 0), Vector3(5.8, 0.3, 5.8), WB, Vector3.ZERO, 18)
	_lathe(T["w"], Vector3.ZERO, [Vector2(2.2, 4.4), Vector2(7.2, 5.6), Vector2(7.4, 6.8), Vector2(6.4, 8.0), Vector2(0.0, 8.4)], WL, 26)
	for k in 18:
		var a := TAU * (k + 0.5) / 18.0
		var d := _dir(a)
		T["d"].add("box", d * 7.36 + Vector3(0, 6.2, 0), Vector3(1.3, 0.75, 0.14), GLASS, Vector3(0, _ry(a), 0))
	_band(T, Vector3.ZERO, 6.85, 7.2, 0.25, 26)
	_dome(T, Vector3.ZERO, 8.2, 2.4, 1.3, 16)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		KH._rod(T["d"], _dir(a) * 5.0 + Vector3(0, 0.0, 0), _dir(a) * 5.6 + Vector3(0, 5.4, 0), 0.26, METAL, 6)
		T["d"].add("cyl", _dir(a) * 5.0 + Vector3(0, 0.15, 0), Vector3(0.8, 0.3, 0.8), WB, Vector3.ZERO, 8)
	_door(T, Vector3(0, 0, -2.45), 0.0, 1.2, 2.2)
	return [15.2, 15.2, 9.5, 9.5]


## 15) Kapsül ev: yatık silindir gövde + yuvarlak uçlar, taş ayaklar, lomboz sırası, mavi halkalar
static func _t_kapsul(T: Dictionary) -> Array:
	for x in [-3.0, 3.0]:
		_blk(T, Vector3(x, 0.8, 0), Vector3(2.0, 1.6, 5.0), WB)
	T["w"].add("cyl", Vector3(0, 3.6, 0), Vector3(6.4, 10.0, 6.4), W, Vector3(0, 0, 90), 22)
	for sx in [-1.0, 1.0]:
		T["w"].add("sphere", Vector3(sx * 5.0, 3.6, 0), Vector3(6.4, 6.4, 6.4), W, Vector3.ZERO, 18)
		T["r"].add("cyl", Vector3(sx * 3.4, 3.6, 0), Vector3(6.7, 0.4, 6.7), R, Vector3(0, 0, 90), 22)
	for x in [-4.6, -1.6, 1.6, 4.6]:
		_win(T, Vector3(x, 3.6, 0), 0.4, 3.2, 0.0, 1.0, 1.0, true)
		_win(T, Vector3(x, 3.6, 0), 0.4, 3.2, PI, 1.0, 1.0, true)
	T["d"].add("box", Vector3(0, 2.25, -3.05), Vector3(1.4, 2.3, 0.3), DARK)
	T["d"].add("box", Vector3(0, 3.6, -3.2), Vector3(2.0, 0.12, 0.8), BLUE, Vector3(-14, 0, 0))
	for k in 2:
		_dsolid(T, Vector3(0, 0.25 + k * 0.5, -4.2 + k * 0.6), Vector3(2.0, 0.5 + k * 0.0, 0.7), STONE)
	T["d"].add("cyl", Vector3(2.0, 7.2, 0.0), Vector3(0.7, 0.9, 0.7), METAL, Vector3.ZERO, 8)
	return [16.6, 9.0, 6.9, 7.6]


## 16) Üçlü kule: üçgen dizilmiş farklı boyda üç ince silindir, aralarında korkuluklu köprüler
static func _t_uclu_kule(T: Dictionary) -> Array:
	var P := [Vector3(0, 0, -2.8), Vector3(-3.4, 0, 2.0), Vector3(3.4, 0, 2.0)]
	var H := [6.4, 11.4, 8.8]
	for k in 3:
		var p: Vector3 = P[k]
		var h: float = H[k]
		T["w"].add("cyl", p + Vector3(0, h * 0.5, 0), Vector3(5.2, h, 5.2), W if k != 1 else WL, Vector3.ZERO, 18)
		T["r"].add("cyl", p + Vector3(0, h + 0.2, 0), Vector3(5.8, 0.4, 5.8), R, Vector3.ZERO, 18)
		_dome(T, p, h + 0.4, 2.2, 1.2, 14)
		var y := 2.0
		while y < h - 1.0:
			_win_ring(T, p, y, 2.6, 4, k == 0 and y < 3.0, 0.7, 1.1, false, k * 0.6 + y * 0.2)
			y += 3.0
	for pr in [[1, 2, 5.8], [0, 1, 4.8], [0, 2, 4.8]]:
		var a: Vector3 = P[int(pr[0])]
		var e: Vector3 = P[int(pr[1])]
		var y2: float = pr[2]
		var mid := (a + e) * 0.5
		var L := a.distance_to(e)
		var ry := rad_to_deg(atan2(e.x - a.x, e.z - a.z))
		_dsolid(T, mid + Vector3(0, y2, 0), Vector3(1.6, 0.35, L), WB, ry)
		var side := Vector3(cos(deg_to_rad(ry)), 0, -sin(deg_to_rad(ry))) * 0.75
		_rail_line(T, a + side + Vector3(0, y2, 0), e + side + Vector3(0, y2, 0), 0.9)
		_rail_line(T, a - side + Vector3(0, y2, 0), e - side + Vector3(0, y2, 0), 0.9)
	_door(T, P[0] + Vector3(0, 0, -2.6), 0.0, 1.2, 2.3)
	return [12.4, 11.4, 11.8, 12.8]


## 17) Sarmal merdivenli kule: silindir gövde, dışında çatı terasına tırmanan taş sarmal merdiven, çatı köşkü
static func _t_sarmal_kule(T: Dictionary) -> Array:
	var r := 3.8
	var h := 12.0
	T["w"].add("cyl", Vector3(0, h * 0.5, 0), Vector3(r * 2, h, r * 2), W, Vector3.ZERO, 22)
	_band(T, Vector3.ZERO, 4.0, r, 0.35)
	_band(T, Vector3.ZERO, 8.0, r, 0.35)
	T["r"].add("cyl", Vector3(0, h + 0.2, 0), Vector3(r * 2 + 0.6, 0.4, r * 2 + 0.6), R, Vector3.ZERO, 22)
	var steps := 40
	for k in steps:
		var t := float(k) / steps
		var a := PI * 0.6 + t * TAU * 1.25
		var d := _dir(a)
		_dsolid(T, d * (r + 0.9) + Vector3(0, 0.2 + t * (h - 0.2), 0), Vector3(1.0, 0.3, 1.7), STONE, _ry(a) + 90.0)
		if k % 3 == 0:
			T["d"].add("cyl", d * (r + 1.75) + Vector3(0, 0.75 + t * (h - 0.2), 0), Vector3(0.1, 1.0, 0.1), METAL, Vector3.ZERO, 5)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		_win(T, Vector3.ZERO, 2.2, r, a + 0.3, 0.8, 1.2)
		_win(T, Vector3.ZERO, 6.2, r, a, 0.8, 1.2)
		_win(T, Vector3.ZERO, 10.0, r, a + 0.5, 0.8, 1.2)
	_rail(T, Vector3.ZERO, h + 0.4, r + 0.05, 14, 1.0)
	T["w"].add("cyl", Vector3(1.2, h + 1.5, 1.0), Vector3(2.6, 2.2, 2.6), WL, Vector3.ZERO, 12)
	_dome(T, Vector3(1.2, 0, 1.0), h + 2.6, 1.5, 0.9, 12)
	_door(T, Vector3(0, 0, -r), 0.0, 1.2, 2.3)
	return [r * 2 + 4.0, r * 2 + 4.0, h + 0.4, h + 3.5]


## 18) Halka kışla: avlulu yuvarlak blok (önde geçit), düz mavi çatı kenarı, avluda ağaç + kuyu
static func _t_halka_kisla(T: Dictionary) -> Array:
	var r := 6.6
	var seg := 12
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if absf(wrapf(a, -PI, PI)) < PI / seg + 0.01:
			continue
		var d := _dir(a)
		var L := TAU * r / seg + 1.1
		_blk(T, d * r + Vector3(0, 2.6, 0), Vector3(L, 5.2, 2.6), W, _ry(a))
		T["r"].add("box", d * r + Vector3(0, 5.35, 0), Vector3(L + 0.1, 0.3, 3.0), R, Vector3(0, _ry(a), 0))
		_win(T, Vector3.ZERO, 3.0, r + 1.3, a, 1.0, 1.3)
	for s in [-1.0, 1.0]:   # geçit ayakları + kemer
		_blk(T, Vector3(s * 1.7, 2.6, -r), Vector3(0.9, 5.2, 2.6), WB)
	T["r"].add("box", Vector3(0, 5.35, -r), Vector3(4.4, 0.3, 3.0), R)
	_blk(T, Vector3(0, 4.6, -r), Vector3(2.6, 1.2, 2.6), W)
	T["d"].add("cyl", Vector3(-1.8, 0.45, 1.0), Vector3(1.6, 0.9, 1.6), WB, Vector3.ZERO, 12)
	T["d"].add("cyl", Vector3(-1.8, 0.92, 1.0), Vector3(1.2, 0.06, 1.2), GLASS, Vector3.ZERO, 12)
	T["d"].add("cyl", Vector3(1.6, 1.2, 1.4), Vector3(0.4, 2.4, 0.4), WOOD, Vector3.ZERO, 6)
	T["d"].add("sphere", Vector3(1.6, 3.2, 1.4), Vector3(3.0, 2.4, 3.0), PLANT, Vector3.ZERO, 9)
	return [r * 2 + 3.0, r * 2 + 3.0, 5.5, 5.5]


## 19) Yamaç teras: önde alçak blok (çatısı korkuluklu teras), arkada yüksek blok, yan dış merdiven, saksılar
static func _t_yamac_teras(T: Dictionary) -> Array:
	T["w"].soft = 0.5
	_blk(T, Vector3(0, 1.8, -2.4), Vector3(10.0, 3.6, 6.0), W)
	_blk(T, Vector3(0.6, 3.6, 3.3), Vector3(8.8, 7.2, 5.4), WL)
	T["w"].soft = 0.3
	T["r"].add("box", Vector3(0, 3.75, -2.4), Vector3(10.3, 0.3, 6.3), R)
	T["r"].add("box", Vector3(0.6, 7.35, 3.3), Vector3(9.4, 0.3, 6.0), R)
	_rail_line(T, Vector3(-4.9, 3.9, -5.3), Vector3(4.9, 3.9, -5.3), 0.9)
	_rail_line(T, Vector3(4.9, 3.9, -5.3), Vector3(4.9, 3.9, 0.4), 0.9)
	_planter(T, Vector3(-1.5, 3.9, -4.6), 3.6, 0.9)
	for x in [-2.6, 2.6]:
		_win(T, Vector3(x, 0, 0), 1.9, 5.4, 0.0, 1.3, 1.3)
	for x in [-2.0, 1.2, 3.8]:
		_win(T, Vector3(x, 0, 3.3), 5.5, 2.7, 0.0, 1.1, 1.3)
		_win(T, Vector3(x, 0, 3.3), 2.0, 2.7, PI, 1.1, 1.3)
	_door(T, Vector3(0, 0, -5.4), 0.0)
	_door(T, Vector3(-1.4, 3.6, 0.6), 0.0, 1.2, 2.2)
	for k in 8:   # sol yan merdiven: önden terasa
		var t := float(k) / 8.0
		_dsolid(T, Vector3(-5.9, 0.22 + t * 3.4, -5.0 + t * 4.2), Vector3(1.5, 0.44, 0.6), STONE)
	return [13.4, 12.2, 7.5, 7.5]


## 20) Demirci (Kumo kılıç / zırh atölyesi): taş duvar, geniş mavi beşik çatı, iki tuğla baca, açık ön ocak, örs, su teknesi, kılıç rafı
static func _t_demirci(T: Dictionary) -> Array:
	_blk(T, Vector3(0, 2.1, 0.6), Vector3(11.0, 4.2, 8.0), STONE)
	for s in [-1.0, 1.0]:   # beşik çatı (iki eğik levha)
		T["r"].add("box", Vector3(0, 5.15, 0.6 + s * 2.3), Vector3(12.2, 0.35, 5.4), R, Vector3(-s * 24.0, 0, 0))
	T["w"].add("prism", Vector3(0, 5.05, 0.6), Vector3(11.0, 2.0, 8.0) * Vector3(1, 1, 1), STONE, Vector3(0, 90, 0))
	for x in [-3.6, 3.6]:
		_dcyl(T, Vector3(x, 6.0, 3.4), 1.3, 6.0, BRICK, 10)
		T["d"].add("cyl", Vector3(x, 9.1, 3.4), Vector3(1.6, 0.3, 1.6), BRICK.darkened(0.25), Vector3.ZERO, 10)
	T["d"].add("box", Vector3(-1.6, 1.6, -3.42), Vector3(5.0, 3.2, 0.14), DARK)
	T["d"].add("box", Vector3(-1.6, 0.6, -3.3), Vector3(2.0, 1.0, 0.3), Color(0.95, 0.5, 0.15))   # ocak kızıllığı
	T["r"].add("box", Vector3(-1.6, 3.6, -4.3), Vector3(6.0, 0.2, 2.2), R, Vector3(-12, 0, 0))
	for sx in [-1.0, 1.0]:
		T["d"].add("cyl", Vector3(-1.6 + sx * 2.8, 1.7, -5.2), Vector3(0.22, 3.4, 0.22), WOOD, Vector3.ZERO, 6)
	_dsolid(T, Vector3(1.4, 0.4, -5.0), Vector3(0.8, 0.8, 0.6), WOOD_D)
	T["d"].add("box", Vector3(1.4, 0.95, -5.0), Vector3(1.2, 0.3, 0.5), METAL)
	T["d"].add("box", Vector3(1.9, 1.15, -5.0), Vector3(0.5, 0.12, 0.3), METAL)
	_dsolid(T, Vector3(3.8, 0.4, -4.6), Vector3(2.0, 0.8, 1.0), WOOD)
	T["d"].add("box", Vector3(3.8, 0.78, -4.6), Vector3(1.7, 0.06, 0.7), GLASS)
	T["d"].add("box", Vector3(-5.6, 1.4, -2.0), Vector3(0.3, 2.6, 2.4), WOOD_D)   # kılıç rafı
	for k in 4:
		T["d"].add("box", Vector3(-5.85, 1.5, -2.9 + k * 0.6), Vector3(0.05, 2.0, 0.14), Color(0.78, 0.8, 0.84))
	for k in 5:
		T["d"].add("sphere", Vector3(-4.6 + k * 0.35, 0.25, -4.6 + (k % 2) * 0.3), Vector3(0.6, 0.45, 0.6), Color(0.15, 0.14, 0.14), Vector3.ZERO, 6)
	for x in [2.8]:
		_win(T, Vector3(x, 0, 0.6), 2.4, 4.0, 0.0, 1.2, 1.2)
	_win(T, Vector3(0, 0, 0.6), 2.4, 5.5, PI * 0.5, 1.2, 1.2)
	return [12.6, 11.2, 6.4, 9.3]


# ------------------------------------------------------------------ yerleştirici
class MPlacer extends KH.KPlacer:
	func kmadd(pos: Vector3, yaw: float, wall_col: Color, roof_col: Color, ti: int, dti: int) -> Dictionary:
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
