extends RefCounted
## Iwagakure konutları — elle 3B, 20 YENİ tür (2026-12-05). iwa_b/village.gd yerleştirir (Builder._house_body'ye dokunulmaz).
## Kaynak (köyler/Iwagakure_no_Sato.webp + renkli manga sayfası _tmp/iwaref): ılık gri-kahve taş; aşınmış kaya konilerden
## yükselen yuvarlak kuleler, sıra sıra küçük koyu pencere yarıkları, kat kat basamaklı taş koni çatılar, tepede küçük silindir
## başlık + renkli (mor / turuncu-kızıl) küçük koni çatı, damlarda tel direkleri, yer yer yosun. Sivri uç YOK (koniler küt, topuzlu).
## Yaratıcı ekler (kaya kanyonu şehri): ikiz kaya koni + köprü, mesa ev, kaya mantarı (hoodoo), uçurum oyma cephe, taş ambar,
## gözetleme kulesi, avlulu halka ev, şapkalı kule, demirci evi, teras ev, taşkın ev, dükkân, çayevi, sarnıç kulesi, sunak kulesi.
## Ön cephe -Z, taban y = 0. Duvar kütleleri örnek duvar rengiyle, küçük başlık çatıları örnek çatı rengiyle çarpılır.

const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.12, 0.1, 0.09)        # pencere / kapı boşluğu
const WOOD := Color(0.45, 0.32, 0.21)
const WOOD_D := Color(0.3, 0.21, 0.14)
const IRON := Color(0.26, 0.25, 0.24)
const MOSS := Color(0.36, 0.46, 0.24)
const CLOTH := [Color(0.62, 0.2, 0.16), Color(0.3, 0.36, 0.52), Color(0.74, 0.56, 0.3), Color(0.42, 0.3, 0.46), Color(0.82, 0.78, 0.68)]
const W := Color(1.0, 1.0, 1.0)             # taş (örnek duvar rengiyle çarpılır)
const WB := Color(0.8, 0.78, 0.76)          # kuşak / saçak (koyu taş)
const WL := Color(1.08, 1.06, 1.04)         # açık taş
const R := Color(1, 1, 1)                   # renkli başlık çatısı

## Mahalle paletleri: duvar (ılık gri-kahve taş) / başlık çatısı (ref: mor, turuncu-kızıl, pas, arduvaz, toprak sarısı)
const PAL_W := [
	[Color(0.56, 0.55, 0.53), Color(0.53, 0.52, 0.5), Color(0.59, 0.58, 0.56)],
	[Color(0.56, 0.53, 0.49), Color(0.53, 0.5, 0.47), Color(0.59, 0.56, 0.52)],
	[Color(0.6, 0.6, 0.59), Color(0.56, 0.56, 0.55), Color(0.63, 0.62, 0.6)],
	[Color(0.57, 0.53, 0.48), Color(0.54, 0.51, 0.47), Color(0.6, 0.56, 0.51)],
	[Color(0.52, 0.51, 0.5), Color(0.55, 0.54, 0.52), Color(0.58, 0.57, 0.55)],
]
const PAL_R := [
	[Color(0.44, 0.32, 0.54), Color(0.5, 0.36, 0.58), Color(0.74, 0.38, 0.2)],
	[Color(0.74, 0.38, 0.2), Color(0.8, 0.46, 0.24), Color(0.44, 0.32, 0.54)],
	[Color(0.6, 0.3, 0.22), Color(0.66, 0.34, 0.24), Color(0.38, 0.42, 0.52)],
	[Color(0.38, 0.42, 0.52), Color(0.44, 0.32, 0.54), Color(0.72, 0.56, 0.3)],
	[Color(0.72, 0.56, 0.3), Color(0.74, 0.38, 0.2), Color(0.6, 0.3, 0.22)],
]
## Türler: ad, ilçe etiketi (village.gd seçer), en az boy sınıfı
const TYPES := [
	"ishi_to", "kaidan", "ento", "futago", "iwa_yakata", "hashira", "dango", "gake", "kura", "yagura",
	"kakoi", "kinoko", "kasa", "kamado", "dandan", "kakegake", "mise", "chaya", "suito", "hokora_to",
]

static var templates: Array = []
static var _mx := Mutex.new()


static func ensure() -> void:
	if not templates.is_empty():
		return
	_mx.lock()
	if templates.is_empty():
		HouseKit.ensure()
		templates = _make_all()
	_mx.unlock()


# ------------------------------------------------------------------ yerleştirme (village.gd)
## Belirli türü (ti) kur: yol / çakışma denetimi, eğimde taş kaide, çarpışma + peyzaj kaydı. true = kuruldu
static func place(b, x: float, n: float, yaw: float, ti: int, rng: RandomNumberGenerator, sector := 0, check := true) -> bool:
	ensure()
	var t: Dictionary = templates[ti]
	var fw := float(t["w"])
	var fd := float(t["d"])
	if check:
		if b.house_overlaps(x, n, fw * 0.5, fd * 0.5, yaw):
			return false
		if b.footprint_on_road(x, n, fw, fd, yaw):
			return false
	var g: Vector2 = b._ground_off(x, n, maxf(fw, fd) * 0.55)
	var base := g.x + 0.05
	if g.y - g.x > 0.25:
		# eğim: kaba taş kaide (zeminden evin tabanına), evin kendisi yüksek tarafa oturur
		var fh := g.y - g.x + 0.9
		b.boulder(Vector3(x, g.x - 0.5 + fh * 0.5, n), Vector3(fw * 0.92, fh, fd * 0.92), Color(0.5, 0.47, 0.43), 3 + ti, true, yaw)
		base = g.y - 0.15
	var s := sector % PAL_W.size()
	var pw: Array = PAL_W[s]
	var pr: Array = PAL_R[s]
	var wcol: Color = pw[rng.randi() % pw.size()].darkened(rng.randf_range(0.0, 0.05))
	var rcol: Color = pr[rng.randi() % pr.size()]
	var kp = placer(b)
	kp.sadd(b.w(Vector3(x, base, n)) - Vector3(0, b.yoff, 0), yaw, wcol, rcol, ti, int(t["dti"]))
	b.last_house = {"w": fw, "d": fd, "h": t["h"], "cols": []}
	b.last_floors = maxi(1, int(t["floors"]))
	b._record_house(x, n, fw, fd, yaw, base, "iwa")
	return true


## Builder._house_body kancası (b.house(..., "iwa", ...): mezralar, dükkân sırası, peyzaj): arsaya sığan Iwa türü; b.yoff zemine ayarlı
const LOT_TYPES := [0, 1, 2, 4, 6, 7, 8, 10, 11, 12, 13, 14, 15, 18]
static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var cand: Array = []
	for i in LOT_TYPES:
		var t: Dictionary = templates[i]
		if float(t["w"]) <= wdt + 2.0 and float(t["d"]) <= dep + 2.0:
			cand.append(i)
	var ti := 8
	if not cand.is_empty():
		ti = int(cand[rng.randi() % cand.size()])
	else:
		var best := 1e9
		for i in LOT_TYPES:
			var a := float(templates[i]["w"]) * float(templates[i]["d"])
			if a < best:
				best = a
				ti = i
	var t2: Dictionary = templates[ti]
	var s := absi(hash(Vector2i(floori(x / 200.0), floori(n / 200.0)))) % PAL_W.size()
	placer(b).sadd(b.w(Vector3(x, 0, n)), yaw, PAL_W[s][rng.randi() % 3], PAL_R[s][rng.randi() % 3], ti, int(t2["dti"]))
	b.last_house = {"w": t2["w"], "d": t2["d"], "h": t2["h"], "cols": []}
	return true


## Yükseltilmiş zemine (kaya tepesi, teras) kur: taban yerel y verilir, zemin / yol denetimi yok (yalnız ev çakışması)
static func place_at(b, x: float, y: float, n: float, yaw: float, ti: int, rng: RandomNumberGenerator, sector := 0) -> bool:
	ensure()
	var t: Dictionary = templates[ti]
	var fw := float(t["w"])
	var fd := float(t["d"])
	if b.house_overlaps(x, n, fw * 0.5, fd * 0.5, yaw):
		return false
	var s := sector % PAL_W.size()
	var wcol: Color = PAL_W[s][rng.randi() % 3].darkened(rng.randf_range(0.0, 0.05))
	var rcol: Color = PAL_R[s][rng.randi() % 3]
	placer(b).sadd(b.w(Vector3(x, y, n)) - Vector3(0, b.yoff, 0), yaw, wcol, rcol, ti, int(t["dti"]))
	b.last_house = {"w": fw, "d": fd, "h": t["h"], "cols": []}
	b.last_floors = maxi(1, int(t["floors"]))
	b._record_house(x, n, fw, fd, yaw, y, "iwa")
	return true


static func placer(b):
	if b.placer != null and b.placer.has_method("sadd"):
		return b.placer
	var kp = IPlacer.new(b.root, b.key)
	kp.view = b.view_dist
	kp.pack_chance = 0.0
	kp.tpl = templates
	if b.placer != null:
		kp.inner = b.placer
	b.placer = kp
	return kp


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
	print("BP iwa evleri %d tur, %d ms, ortalama %d en cok %d ucgen" % [templates.size(), Time.get_ticks_msec() - t0, tot / templates.size(), mx])
	var kp = IPlacer.new(b.root, b.key)
	kp.tpl = templates
	var rng = RandomNumberGenerator.new()
	var only := OS.get_environment("IWA_T")
	for k in templates.size():
		if only != "" and str(k) != only:
			continue
		rng.seed = 300 + k
		var s := k % 5
		var lx = x + (k % 5 - 2) * 40.0 if only == "" else x
		var ln = n + (k / 5 - 1.5) * 40.0 * -dn if only == "" else n
		kp.sadd(b.w(Vector3(lx, 0, ln)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][rng.randi() % 3], PAL_R[s][rng.randi() % 3], k, int(templates[k]["dti"]))
		print("BP tur %d %s  w %.1f d %.1f h %.1f ucgen %d sekil %d" % [k, TYPES[k], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"], templates[k]["shapes"].size()])
	kp.preview_meshes()


# ------------------------------------------------------------------ şablon üretimi
static func _make_all() -> Array:
	var out: Array = []
	for i in TYPES.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 9100 + i * 37
		var T := _new_t(rng, i)
		var dims: Array = _call(i, T)
		out.append(_conv(T, dims))
	return out


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_ishi_to(T)
		1: return _t_kaidan(T)
		2: return _t_ento(T)
		3: return _t_futago(T)
		4: return _t_iwa_yakata(T)
		5: return _t_hashira(T)
		6: return _t_dango(T)
		7: return _t_gake(T)
		8: return _t_kura(T)
		9: return _t_yagura(T)
		10: return _t_kakoi(T)
		11: return _t_kinoko(T)
		12: return _t_kasa(T)
		13: return _t_kamado(T)
		14: return _t_dandan(T)
		15: return _t_kakegake(T)
		16: return _t_mise(T)
		17: return _t_chaya(T)
		18: return _t_suito(T)
	return _t_hokora_to(T)


static func _new_t(rng: RandomNumberGenerator, i: int) -> Dictionary:
	var walls = KH.UMB.new()
	walls.soft = 0.3
	walls.min_big = 1.5
	var roof = KH.UMB.new()
	roof.soft = 0.15
	var det = KH.UMB.new()
	det.soft = 0.06
	det.cheap = true
	det.min_big = 0.9
	return {"w": walls, "r": roof, "d": det, "rng": rng, "solid": [], "cloth": CLOTH[rng.randi() % CLOTH.size()], "sd": 31 + i * 7}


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
		"roof_top": float(dims[3]) if dims.size() > 3 else h, "shapes": shapes, "cols": [], "arch": 6, "kind": "iwa",
		"floors": maxi(1, roundi(h / 3.8)), "tris": tris, "dti": dti}


# ------------------------------------------------------------------ yardımcılar (şablon uzayı: ön -Z)
## a = 0 ön (-Z), saat yönünde artar: dışa bakan yön
static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, -cos(a))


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


## Kaya yüzeyi gürültüsü: açıya göre periyodik harmonikler (ek yeri yok), yüksekliğe göre kayar; -1..1
static func _rn(a: float, y: float, sd: int) -> float:
	var p1 := float(sd % 13) * 0.71
	var p2 := float(sd % 7) * 1.37
	var p3 := float(sd % 5) * 2.11
	return 0.5 * sin(3.0 * a + p1 + y * 0.31) + 0.32 * sin(5.0 * a + p2 - y * 0.47) + 0.18 * sin(9.0 * a + p3 + y * 0.9)


static func _jit(k: int, i: int, sd: int) -> float:
	return float(absi(hash(Vector3i(k, i, sd))) % 1000) / 1000.0 - 0.5


static func _r_at(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if (y >= a.y and y <= b.y) or (y <= a.y and y >= b.y):
			var t := 0.0 if absf(b.y - a.y) < 0.001 else (y - a.y) / (b.y - a.y)
			return lerpf(a.x, b.x, t)
	return (prof[0] as Vector2).x if y < (prof[0] as Vector2).y else (prof[prof.size() - 1] as Vector2).x


## Aşınmış kaya dönel yüzey (profil alttan üste): yarıçap gürültülü, katman çıkıntıları, gürültülü renk; tepe kapaklı.
## Normaller komşu köşelerden (yumrular gölgelenir). Çarpışma: parçanın dışbükey kabuğu.
static func _rock(mb, c: Vector3, prof: Array, col: Color, seg: int, amp: float, sd: int, cap := true, sx := 1.0, sz := 1.0) -> void:
	var st: int = mb.verts.size()
	var n := prof.size()
	var P := []
	for i in n:
		var p: Vector2 = prof[i]
		var row := []
		var strata := 0.12 if i % 2 == 1 else -0.04
		for k in seg:
			var a := TAU * k / seg
			var r := maxf(0.05, p.x + amp * (_rn(a, p.y, sd) + strata) + amp * 0.35 * _jit(k, i, sd))
			if p.x < 0.01:
				r = 0.0
			row.append(c + Vector3(sin(a) * r * sx, p.y, -cos(a) * r * sz))
		P.append(row)
	for i in n:
		for k in seg + 1:
			var kk := k % seg
			var ta: Vector3 = P[i][(kk + 1) % seg] - P[i][(kk - 1 + seg) % seg]
			var ty: Vector3 = P[mini(i + 1, n - 1)][kk] - P[maxi(i - 1, 0)][kk]
			var a := TAU * kk / seg
			var radial := Vector3(sin(a), 0, -cos(a))
			var nr := ty.cross(ta).normalized()
			if nr.dot(radial + Vector3.UP * 0.05) < 0.0:
				nr = -nr
			if nr.length_squared() < 0.5:
				nr = radial
			mb.verts.append(P[i][kk])
			mb.normals.append(nr)
			var shade := 0.88 + 0.12 * _rn(a * 2.0 + 1.0, (prof[i] as Vector2).y * 1.7, sd + 3)
			if (prof[i] as Vector2).y < 0.8:
				shade *= 0.9
			mb.colors.append(Color(col.r * shade, col.g * shade, col.b * shade))
			mb.uvs.append(Vector2.ZERO)
	for i in n - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	if cap:
		var top: Vector2 = prof[n - 1]
		if top.x > 0.01:
			var ci: int = mb.verts.size()
			mb.verts.append(c + Vector3(0, top.y + 0.02, 0))
			mb.normals.append(Vector3.UP)
			mb.colors.append(col * 0.95)
			mb.uvs.append(Vector2.ZERO)
			var ring := st + (n - 1) * (seg + 1)
			for k in seg:
				var i0 := ring + k
				var i1 := ring + k + 1
				var p0: Vector3 = mb.verts[i0]
				var p1: Vector3 = mb.verts[i1]
				var cc: Vector3 = mb.verts[ci]
				if (p1 - cc).cross(p0 - cc).y > 0.0:
					mb.idx.append_array([ci, i1, i0])
				else:
					mb.idx.append_array([ci, i0, i1])
	mb.parts.append([st, mb.verts.size()])


## Düz dönel yüzey (yumuşak normaller): başlık çatıları, davul kuleler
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
			mb.verts.append(c + Vector3(sin(a) * p.x * sx, p.y, -cos(a) * p.x * sz))
			mb.normals.append(Vector3(sin(a) * nr.x / sx, nr.y, -cos(a) * nr.x / sz).normalized())
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
	for i in n - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	mb.parts.append([st, mb.verts.size()])


## Renkli küçük başlık çatısı (ref: mor / turuncu): iki taş basamak + küt koni + taş topuz. Döner: tepe y
static func _cap_roof(T: Dictionary, c: Vector3, y: float, r: float, h := -1.0) -> float:
	if h < 0.0:
		h = r * 0.95
	T["w"].add("cyl", c + Vector3(0, y + 0.18, 0), Vector3(r * 2.0 + 0.7, 0.36, r * 2.0 + 0.7), WB, Vector3.ZERO, 20)
	var prof := [Vector2(r + 0.3, y + 0.36), Vector2(r + 0.12, y + 0.56), Vector2(r * 0.62, y + 0.36 + h * 0.5), Vector2(r * 0.3, y + 0.36 + h * 0.84),
		Vector2(r * 0.12, y + 0.36 + h * 0.97), Vector2(0.0, y + 0.36 + h)]
	_lathe(T["r"], c, prof, R, 18)
	var top := y + 0.36 + h
	T["d"].add("sphere", c + Vector3(0, top + 0.1, 0), Vector3(0.5, 0.42, 0.5), WB, Vector3.ZERO, 8)
	return top + 0.3


## Basamaklı taş koni (ref: Tsuchikage / kademeli evler): r0'dan r1'e n halka, her biri ayrı katı parça. Döner: tepe y
static func _steps_cone(T: Dictionary, c: Vector3, y: float, r0: float, r1: float, n: int, sh: float, col := W) -> float:
	for k in n:
		var r := lerpf(r0, r1, float(k) / maxf(1.0, n - 1))
		T["w"].add("cyl", c + Vector3(0, y + sh * 0.5, 0), Vector3(r * 2.0, sh, r * 2.0), col if k % 2 == 0 else col * Color(0.94, 0.93, 0.92), Vector3.ZERO, 22)
		y += sh
	return y


## Yuvarlak / eğik yüzeyde tek pencere yarığı (koyu boşluk + taş lento); r: o yükseklikteki yüzey yarıçapı
static func _slot(T: Dictionary, c: Vector3, y: float, r: float, a: float, w := 0.7, h := 1.0, sx := 1.0, sz := 1.0) -> void:
	var d := _dir(a)
	var p := c + Vector3(d.x * (r + 0.04) * sx, y, d.z * (r + 0.04) * sz)
	var ry := rad_to_deg(PI - a)
	T["d"].add("box", p, Vector3(w, h, 0.34), DARK, Vector3(0, ry, 0))
	T["d"].add("box", p + Vector3(0, h * 0.5 + 0.1, 0) + d * 0.06, Vector3(w + 0.26, 0.18, 0.3), WB, Vector3(0, ry, 0))


## Kaya profilinde yarık sırası: gürültülü yüzeyin o açıdaki gerçek yarıçapında (gömülmez, taşmaz)
static func _rock_slots(T: Dictionary, c: Vector3, prof: Array, amp: float, y: float, cnt: int, skip_front := false, ph := 0.0, w := 0.7, h := 1.0) -> void:
	for k in cnt:
		var a := TAU * (k + 0.5) / cnt + ph
		if skip_front and absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		var r := _r_at(prof, y) + amp * (_rn(a, y, int(T["sd"])) + 0.0) - 0.08
		_slot(T, c, y, r, a, w, h)


## Kapı: taş çerçeve (söve + lento) + koyu boşluk + ahşap kanat + eşik taşı; p: duvar yüzeyindeki taban noktası
static func _door(T: Dictionary, p: Vector3, a: float, w := 1.5, h := 2.4) -> void:
	var d := _dir(a)
	var ry := rad_to_deg(PI - a)
	var side := Vector3(cos(a), 0, sin(a))
	T["d"].add("box", p + Vector3(0, h * 0.5, 0), Vector3(w, h, 0.5), DARK, Vector3(0, ry, 0))
	T["d"].add("box", p + Vector3(0, h * 0.5 - 0.05, 0) + d * 0.14, Vector3(w - 0.2, h - 0.2, 0.1), WOOD, Vector3(0, ry, 0))
	for q in 3:
		T["d"].add("box", p + Vector3(0, 0.5 + q * (h - 0.9) * 0.5, 0) + d * 0.2, Vector3(w - 0.25, 0.1, 0.05), IRON, Vector3(0, ry, 0))
	for s in [-1.0, 1.0]:
		T["d"].add("box", p + side * s * (w * 0.5 + 0.18) + Vector3(0, h * 0.5, 0) + d * 0.12, Vector3(0.36, h + 0.1, 0.4), WB, Vector3(0, ry, 0))
	T["d"].add("box", p + Vector3(0, h + 0.22, 0) + d * 0.14, Vector3(w + 0.9, 0.44, 0.5), WB, Vector3(0, ry, 0))
	_dsolid(T, p + d * 0.55 + Vector3(0, 0.1, 0), Vector3(w + 0.8, 0.2, 0.9), WB, ry)


## Damdaki tel direği (ref: çatılar arası teller): direk + çapraz kol + iki izolatör
static func _pole(T: Dictionary, p: Vector3, h := 3.2) -> void:
	# telgraf direği: T başlı (direk kolun üstüne çıkmaz), iki kol, kolların üstünde izolatörler
	T["d"].add("cyl", p + Vector3(0, h * 0.5, 0), Vector3(0.18, h, 0.18), WOOD_D, Vector3.ZERO, 6)
	for y in [h - 0.06, h - 0.55]:
		T["d"].add("box", p + Vector3(0, y, 0), Vector3(1.5, 0.12, 0.14), WOOD_D)
		for s in [-1.0, -0.35, 0.35, 1.0]:
			T["d"].add("cyl", p + Vector3(s * 0.62, y + 0.14, 0), Vector3(0.1, 0.16, 0.1), Color(0.82, 0.8, 0.74), Vector3.ZERO, 5)


## Yosun öbeği (kaya üstünde birkaç küçük yeşil topak)
static func _moss(T: Dictionary, p: Vector3, s := 1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	for k in 3:
		var o := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.15), rng.randf_range(-0.5, 0.5)) * s
		T["d"].add("sphere", p + o, Vector3(0.9, 0.45, 0.9) * s * rng.randf_range(0.7, 1.2), MOSS * rng.randf_range(0.85, 1.1), Vector3.ZERO, 7)


## Katı yumuşak kutu (duvar parçası)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W, ry := 0.0) -> void:
	T["w"].add("box", p, s, col, Vector3(0, ry, 0))


## Ayrıntıdaki katı parça (korkuluk, basamak, köprü): çarpışma görünen kutudan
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


## Yuvarlak teras korkuluğu: halka boyunca parçalı alçak taş duvar (katı)
static func _parapet_ring(T: Dictionary, c: Vector3, y: float, r: float, h := 0.9, seg := 12, gap_a := -99.0) -> void:
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if gap_a > -9.0 and absf(wrapf(a - gap_a, -PI, PI)) < PI / seg + 0.01:
			continue
		var d := _dir(a)
		var L := TAU * r / seg + 0.08
		_dsolid(T, c + d * (r - 0.22) + Vector3(0, y + h * 0.5, 0), Vector3(L, h, 0.44), WB * Color(1.12, 1.1, 1.08), rad_to_deg(PI - a))


## Düz korkuluk (ahşap): dikmeler + tırabzan, katı değil (alçak, ince)
static func _rail(T: Dictionary, p0: Vector3, p1: Vector3, h := 1.0) -> void:
	var L := p0.distance_to(p1)
	var dv := (p1 - p0).normalized()
	var ry := rad_to_deg(atan2(dv.x, dv.z)) + 90.0
	var cnt := maxi(2, int(L / 1.2) + 1)
	for k in cnt:
		T["d"].add("box", p0.lerp(p1, float(k) / (cnt - 1)) + Vector3(0, h * 0.5, 0), Vector3(0.12, h, 0.12), WOOD_D)
	T["d"].add("box", (p0 + p1) * 0.5 + Vector3(0, h, 0), Vector3(L + 0.1, 0.1, 0.12), WOOD, Vector3(0, ry, 0))


## Dış taş merdiven: dipte p, yukarı doğru dir yönünde n basamak (her basamak zemine kadar dolu, katı parça)
static func _stair(T: Dictionary, p: Vector3, dir: Vector3, n: int, rise: float, run: float, w: float, col := WB) -> void:
	var ry := rad_to_deg(atan2(dir.x, dir.z))
	for k in n:
		var top := p.y + rise * (k + 1)
		var q := p + dir * (run * (k + 0.5))
		_blk(T, Vector3(q.x, (top + p.y) * 0.5, q.z), Vector3(w, top - p.y, run + 0.02), col, ry)


## Ahşap kiriş uçları (kat hizasında dışa taşan)
static func _beams(T: Dictionary, c: Vector3, y: float, r: float, cnt: int, out := 0.7) -> void:
	for k in cnt:
		var a := TAU * (k + 0.25) / cnt
		var d := _dir(a)
		T["d"].add("box", c + d * (r + out * 0.5 - 0.1) + Vector3(0, y, 0), Vector3(0.26, 0.26, out + 0.2), WOOD_D, Vector3(0, rad_to_deg(PI - a), 0))


## Kasa / fıçı yığını
static func _crates(T: Dictionary, p: Vector3, s := 1.0) -> void:
	T["d"].add("box", p + Vector3(0, 0.4, 0) * s, Vector3(0.9, 0.8, 0.9) * s, WOOD, Vector3(0, 12, 0))
	T["d"].add("box", p + Vector3(0.95, 0.35, 0.1) * s, Vector3(0.8, 0.7, 0.8) * s, WOOD_D, Vector3(0, -8, 0))
	T["d"].add("cyl", p + Vector3(0.3, 1.15, 0.0) * s, Vector3(0.7, 0.8, 0.7) * s, WOOD, Vector3.ZERO, 10)


# ------------------------------------------------------------------ 20 tür
## 0) Ishi-tō: aşınmış kaya koni gövde, üç sıra yarık pencere, düz dam + silindir başlık kule + renkli küt çatı (ref ana tip)
static func _t_ishi_to(T: Dictionary) -> Array:
	var amp := 0.32
	var prof := [Vector2(6.0, 0.0), Vector2(5.9, 1.4), Vector2(5.4, 4.0), Vector2(4.9, 6.6), Vector2(4.3, 9.2), Vector2(3.8, 11.8), Vector2(3.5, 13.6), Vector2(3.1, 14.1), Vector2(0.0, 14.15)]
	_rock(T["w"], Vector3.ZERO, prof, W, 18, amp, T["sd"])
	_rock_slots(T, Vector3.ZERO, prof, amp, 5.0, 7, true)
	_rock_slots(T, Vector3.ZERO, prof, amp, 8.4, 6, false, 0.3)
	_rock_slots(T, Vector3.ZERO, prof, amp, 11.6, 5, false, 0.1, 0.6, 0.9)
	# başlık kule (ref: kaya konisinden çıkan küçük silindir + renkli çatı)
	T["w"].add("cyl", Vector3(0.6, 14.1 + 1.6, 0.4), Vector3(4.0, 3.2, 4.0), WL, Vector3.ZERO, 18)
	for a in [0.4, 2.2, 4.1]:
		_slot(T, Vector3(0.6, 0, 0.4), 15.8, 2.0, a, 0.55, 0.8)
	_cap_roof(T, Vector3(0.6, 0, 0.4), 17.3, 2.0, 2.0)
	_pole(T, Vector3(-2.0, 14.1, 1.2), 3.0)
	_door(T, Vector3(0, 0, -5.95), 0.0)
	_moss(T, Vector3(-3.6, 9.8, -2.6), 0.9)
	_moss(T, Vector3(2.8, 14.2, -1.6), 0.7)
	return [13.0, 13.0, 19.8, 20.2]


## 1) Kaidan: basamaklı ziggurat koni (ref sağ ön), her basamakta birkaç yarık, tepede renkli topuz çatı
static func _t_kaidan(T: Dictionary) -> Array:
	var n := 7
	var sh := 1.55
	T["w"].add("cyl", Vector3(0, 0.3, 0), Vector3(14.0, 0.6, 14.0), WB, Vector3.ZERO, 26)
	var y := _steps_cone(T, Vector3.ZERO, 0.6, 6.6, 2.4, n, sh)
	for k in n - 1:
		var r := lerpf(6.6, 2.4, float(k) / (n - 1))
		var cnt := maxi(3, int(r * 1.1))
		for j in cnt:
			var a := TAU * (j + 0.5 + k * 0.37) / cnt
			if k == 0 and absf(wrapf(a, -PI, PI)) < 0.55:
				continue
			_slot(T, Vector3.ZERO, 0.6 + sh * (k + 0.5), r, a, 0.55, 0.75)
	var top := _cap_roof(T, Vector3.ZERO, y, 1.7, 1.6)
	_door(T, Vector3(0, 0.6, -6.6), 0.0, 1.4, 1.3 + sh * 0.0 + 0.9)
	_moss(T, Vector3(3.6, 0.6 + sh * 2.0, -3.2), 0.8)
	_moss(T, Vector3(-2.5, 0.6 + sh * 4.0, 1.6), 0.6)
	return [14.2, 14.2, top, top + 0.2]


## 2) Entō: düz silindir kule, iki kat saçağı, sıra pencereler, kaidede davul, basamaklı tabanlı geniş renkli çatı
static func _t_ento(T: Dictionary) -> Array:
	var r := 3.6
	T["w"].add("cyl", Vector3(0, 1.1, 0), Vector3(9.0, 2.2, 9.0), WB, Vector3.ZERO, 22)
	T["w"].add("cyl", Vector3(0, 2.2 + 7.5, 0), Vector3(r * 2.0, 15.0, r * 2.0), W, Vector3.ZERO, 22)
	for y in [6.6, 11.6]:
		T["w"].add("cyl", Vector3(0, y, 0), Vector3(r * 2.0 + 0.8, 0.42, r * 2.0 + 0.8), WB, Vector3.ZERO, 22)
	for row in 3:
		var yy := 4.5 + row * 4.6
		for k in 6:
			var a := TAU * (k + 0.5 * (row % 2)) / 6.0
			if row == 0 and absf(wrapf(a, -PI, PI)) < 0.4:
				continue
			_slot(T, Vector3.ZERO, yy, r, a, 0.6, 1.0)
	T["w"].add("cyl", Vector3(0, 17.4, 0), Vector3(r * 2.0 + 1.2, 0.4, r * 2.0 + 1.2), WB, Vector3.ZERO, 22)
	var top := _cap_roof(T, Vector3.ZERO, 17.6, r + 0.4, 3.0)
	_door(T, Vector3(0, 0, -4.5), 0.0, 1.5, 2.2)
	_stair(T, Vector3(0, 0, -6.2), Vector3(0, 0, 1), 2, 0.55, 0.85, 2.6)
	_pole(T, Vector3(2.6, 17.6, 1.0), 2.4)
	return [9.6, 9.6, top, top + 0.2]


## 3) Futago: iki kaya koni kaynaşmış (biri yüksek), aralarında ahşap köprü, iki başlık
static func _t_futago(T: Dictionary) -> Array:
	var amp := 0.28
	var p1 := [Vector2(4.6, 0.0), Vector2(4.5, 1.6), Vector2(4.0, 5.0), Vector2(3.5, 9.0), Vector2(3.0, 13.0), Vector2(2.7, 15.4), Vector2(0.0, 15.45)]
	var p2 := [Vector2(4.2, 0.0), Vector2(4.1, 1.4), Vector2(3.7, 4.6), Vector2(3.2, 8.0), Vector2(2.8, 10.6), Vector2(0.0, 10.65)]
	var c1 := Vector3(-3.0, 0, 0.3)
	var c2 := Vector3(3.3, 0, -0.2)
	_rock(T["w"], c1, p1, W, 16, amp, T["sd"])
	_rock(T["w"], c2, p2, WL, 16, amp, int(T["sd"]) + 5)
	_rock_slots(T, c1, p1, amp, 5.0, 5, false, 0.9)
	_rock_slots(T, c1, p1, amp, 9.4, 5, false, 0.2)
	_rock_slots(T, c1, p1, amp, 13.0, 4, false, 0.6, 0.55, 0.85)
	_rock_slots(T, c2, p2, amp, 4.4, 5, false, 0.5)
	_rock_slots(T, c2, p2, amp, 8.2, 4, false, 1.1)
	# köprü: yüksek konunun 9 m'sinden alçağın damına (alçak dam 10.65)
	_dsolid(T, Vector3(0.2, 10.5, 0.05), Vector3(3.2, 0.25, 1.6), WOOD, 0.0)
	for z in [-0.75, 0.85]:
		_rail(T, Vector3(-1.3, 10.6, z), Vector3(1.7, 10.6, z), 0.9)
	_cap_roof(T, c1, 15.45, 1.8, 1.8)
	T["w"].add("cyl", c2 + Vector3(0.4, 10.65 + 1.2, 0.8), Vector3(2.8, 2.4, 2.8), WL, Vector3.ZERO, 14)
	_cap_roof(T, c2 + Vector3(0.4, 0, 0.8), 13.05, 1.4, 1.3)
	_door(T, c1 + Vector3(0, 0, -4.5), 0.0, 1.4, 2.3)
	_door(T, c2 + Vector3(0, 0, -4.1), 0.0, 1.3, 2.2)
	_pole(T, c2 + Vector3(-1.4, 10.65, -1.2), 2.6)
	_moss(T, c1 + Vector3(2.4, 6.0, -2.0), 0.8)
	return [15.6, 10.4, 19.0, 19.4]


## 4) Iwa-yakata: geniş alçak mesa kaya, düz dam teras + korkuluk, damda küçük başlık oda, yanda tırmanan taş merdiven
static func _t_iwa_yakata(T: Dictionary) -> Array:
	var amp := 0.36
	var prof := [Vector2(7.0, 0.0), Vector2(6.9, 1.2), Vector2(6.5, 3.4), Vector2(6.2, 5.4), Vector2(6.0, 6.0), Vector2(0.0, 6.05)]
	_rock(T["w"], Vector3.ZERO, prof, W, 20, amp, T["sd"])
	_rock_slots(T, Vector3.ZERO, prof, amp, 2.6, 8, true, 0.0, 0.8, 1.1)
	_rock_slots(T, Vector3.ZERO, prof, amp, 4.7, 9, false, 0.2, 0.6, 0.8)
	_parapet_ring(T, Vector3.ZERO, 6.0, 5.9, 0.8, 14, PI * 0.5)
	T["w"].add("cyl", Vector3(-1.4, 6.0 + 1.5, 1.2), Vector3(4.8, 3.0, 4.8), WL, Vector3.ZERO, 18)
	_slot(T, Vector3(-1.4, 0, 1.2), 7.6, 2.4, -0.6, 0.55, 0.8)
	_slot(T, Vector3(-1.4, 0, 1.2), 7.6, 2.4, 2.0, 0.55, 0.8)
	_door(T, Vector3(-1.4, 6.0, -1.2), 0.0, 1.2, 2.0)
	_cap_roof(T, Vector3(-1.4, 0, 1.2), 9.0, 2.4, 2.0)
	# merdiven: sağ yandan (doğu) arkaya tırmanır, damın boşluğuna çıkar
	_stair(T, Vector3(7.4, 0, -3.6), Vector3(0, 0, 1), 9, 0.67, 0.9, 1.6)
	_door(T, Vector3(0, 0, -6.95), 0.0, 1.6, 2.4)
	_crates(T, Vector3(-4.4, 0, -6.6), 0.9)
	_moss(T, Vector3(4.0, 6.1, 2.4), 0.8)
	return [16.4, 14.6, 11.6, 12.0]


## 5) Hashira: kaya kaide üstünde ince yüksek kaya sütun konut, balkon halkası, başlık kule
static func _t_hashira(T: Dictionary) -> Array:
	var amp := 0.22
	var pb := [Vector2(4.4, 0.0), Vector2(4.3, 1.0), Vector2(3.8, 2.6), Vector2(3.0, 3.4), Vector2(0.0, 3.45)]
	_rock(T["w"], Vector3.ZERO, pb, WB * Color(1.1, 1.08, 1.06), 22, 0.4, int(T["sd"]) + 9)
	var ps := [Vector2(3.0, 3.0), Vector2(2.9, 6.0), Vector2(2.75, 10.0), Vector2(2.65, 14.0), Vector2(2.55, 18.6), Vector2(0.0, 18.65)]
	_rock(T["w"], Vector3.ZERO, ps, W, 20, amp, T["sd"])
	for y in [6.0, 9.6, 16.6]:
		_rock_slots(T, Vector3.ZERO, ps, amp, y, 4, false, y * 0.3, 0.55, 0.9)
	# balkon: dairesel ahşap döşeme + korkuluk + kiriş destekleri
	_lathe(T["d"], Vector3(0, 13.0, 0), [Vector2(4.1, 0.0), Vector2(4.1, 0.25), Vector2(0.0, 0.25)], WOOD, 18)
	T["solid"].append(_cyl_pts(Vector3(0, 13.0, 0), 4.1, 0.25, 12))
	for k in 10:
		var a := TAU * k / 10.0
		var d := _dir(a)
		T["d"].add("box", d * 3.95 + Vector3(0, 13.7, 0), Vector3(0.12, 1.0, 0.12), WOOD_D)
		T["d"].add("box", d * 3.2 + Vector3(0, 12.6, 0), Vector3(0.22, 0.22, 1.8), WOOD_D, Vector3(-30, rad_to_deg(PI - a), 0))
	T["d"].add("torus", Vector3(0, 14.2, 0), Vector3(8.0, 0.4, 8.0), WOOD, Vector3.ZERO, 18)
	_slot(T, Vector3.ZERO, 14.2, 2.6, 0.0, 1.0, 1.9)
	_cap_roof(T, Vector3.ZERO, 18.65, 2.5, 2.2)
	_door(T, Vector3(0, 3.45, -2.9), 0.0, 1.2, 2.2)
	_stair(T, Vector3(0, 0, -6.4), Vector3(0, 0, 1), 4, 0.86, 0.8, 1.6)
	return [9.4, 12.4, 21.6, 21.9]


static func _cyl_pts(c: Vector3, r: float, h: float, seg: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in seg:
		var a := TAU * k / seg
		pts.append(c + Vector3(sin(a) * r, 0, cos(a) * r))
		pts.append(c + Vector3(sin(a) * r, h, cos(a) * r))
	return pts


## 6) Dango: üç üst üste daralan taş davul (Tsuchikage kulesinin küçük kuzeni), her birinde saçak + yarık kuşağı
static func _t_dango(T: Dictionary) -> Array:
	var y := 0.0
	var drums := [[5.2, 5.2], [4.2, 4.6], [3.2, 4.0]]
	for k in drums.size():
		var r: float = drums[k][0]
		var h: float = drums[k][1]
		var prof := [Vector2(r, y), Vector2(r * 1.03, y + h * 0.5), Vector2(r * 0.98, y + h)]
		_lathe(T["w"], Vector3.ZERO, prof, W if k % 2 == 0 else WL, 22)
		T["w"].add("cyl", Vector3(0, y + h, 0), Vector3(r * 2.0 + 0.7, 0.4, r * 2.0 + 0.7), WB, Vector3.ZERO, 22)
		var cnt := int(r * 1.6)
		for j in cnt:
			var a := TAU * (j + 0.5 * k) / cnt
			if k == 0 and absf(wrapf(a, -PI, PI)) < 0.45:
				continue
			_slot(T, Vector3.ZERO, y + h * 0.55, r * 1.02, a, 0.6, 0.95)
		y += h
	y = _steps_cone(T, Vector3.ZERO, y + 0.2, 2.8, 1.8, 3, 0.55)
	var top := _cap_roof(T, Vector3.ZERO, y, 1.3, 1.2)
	_beams(T, Vector3.ZERO, 5.0, 4.4, 8)
	_door(T, Vector3(0, 0, -5.2), 0.0, 1.5, 2.3)
	return [12.0, 12.0, top, top + 0.2]


## 7) Gake: arkada dev kaya çıkıntısı, önde oyma düz cephe (pencere ızgarası), ahşap balkon + kapı
static func _t_gake(T: Dictionary) -> Array:
	var amp := 0.4
	var prof := [Vector2(6.2, 0.0), Vector2(6.0, 2.0), Vector2(5.4, 6.0), Vector2(4.6, 10.0), Vector2(3.6, 13.6), Vector2(2.0, 15.6), Vector2(0.0, 16.0)]
	_rock(T["w"], Vector3(0, 0, 1.6), prof, W * Color(0.95, 0.94, 0.93), 22, amp, T["sd"], true, 1.15, 0.75)
	# oyma cephe: kayanın önünü kesen düz taş yüz (iki kat)
	_blk(T, Vector3(0, 4.6, -2.0), Vector3(9.4, 9.2, 2.2), WL)
	_blk(T, Vector3(0, 9.45, -2.0), Vector3(10.0, 0.5, 2.6), WB)
	for row in 2:
		for k in 4:
			var x := -3.3 + k * 2.2
			if row == 0 and absf(x - (-1.1)) < 0.5:
				continue
			T["d"].add("box", Vector3(x, 2.4 + row * 4.2, -3.12), Vector3(0.9, 1.4, 0.2), DARK)
			T["d"].add("box", Vector3(x, 3.25 + row * 4.2, -3.18), Vector3(1.2, 0.2, 0.25), WB)
	_door(T, Vector3(-1.1, 0, -3.1), 0.0, 1.5, 2.4)
	# ahşap balkon (ikinci kat önü)
	_dsolid(T, Vector3(1.6, 4.5, -3.9), Vector3(5.4, 0.22, 1.6), WOOD, 0.0)
	_rail(T, Vector3(-1.1, 4.6, -4.6), Vector3(4.3, 4.6, -4.6), 0.95)
	for x in [-0.9, 4.1]:
		T["d"].add("box", Vector3(x, 3.6, -3.5), Vector3(0.2, 0.2, 1.4), WOOD_D, Vector3(-35, 0, 0))
	T["d"].add("box", Vector3(1.6, 6.8, -3.6), Vector3(5.8, 0.08, 1.8), T["cloth"], Vector3(-14, 0, 0))
	_moss(T, Vector3(-3.0, 12.0, 0.6), 1.1)
	_moss(T, Vector3(2.6, 14.0, 1.6), 0.8)
	_pole(T, Vector3(0.0, 15.8, 1.6), 2.6)
	return [14.6, 12.0, 18.4, 18.6]


## 8) Kura: kalın duvarlı taş ambar, taş tonoz çatı, demir kapı + perçinler, yüksek havalandırma delikleri, taş kaide
static func _t_kura(T: Dictionary) -> Array:
	var w := 9.0
	var d := 6.4
	var h := 4.6
	_blk(T, Vector3(0, 0.35, 0), Vector3(w + 0.6, 0.7, d + 0.6), WB)
	T["w"].soft = 0.5
	_blk(T, Vector3(0, 0.7 + h * 0.5, 0), Vector3(w, h, d))
	T["w"].soft = 0.3
	for x in [-w * 0.5 + 0.35, w * 0.5 - 0.35]:
		_blk(T, Vector3(x, 0.7 + h * 0.5, 0), Vector3(0.9, h + 0.2, d + 0.4), WB)   # köşe payandaları
	T["r"].add("halfcyl", Vector3(0, 0.7 + h, 0), Vector3(w + 0.4, 2.6, d + 0.8), R * Color(0.72, 0.7, 0.68), Vector3.ZERO, 14)
	T["w"].add("box", Vector3(0, 0.7 + h + 0.1, -d * 0.5 - 0.15), Vector3(w + 0.2, 0.3, 0.5), WB)
	# demir kapı
	T["d"].add("box", Vector3(0, 0.7 + 1.3, -d * 0.5 - 0.05), Vector3(2.4, 2.6, 0.2), IRON)
	for q in 3:
		for s in 4:
			T["d"].add("sphere", Vector3(-0.9 + s * 0.6, 1.0 + q * 0.8, -d * 0.5 - 0.17), Vector3(0.12, 0.12, 0.1), Color(0.4, 0.38, 0.34), Vector3.ZERO, 5)
	T["d"].add("box", Vector3(0, 0.7 + 2.85, -d * 0.5 - 0.1), Vector3(3.2, 0.36, 0.4), WB)
	for x in [-3.0, 3.0]:
		T["d"].add("box", Vector3(x, 0.7 + h - 0.9, -d * 0.5 - 0.06), Vector3(0.7, 0.5, 0.2), DARK)
		T["d"].add("box", Vector3(x, 0.7 + h - 0.9, d * 0.5 + 0.06), Vector3(0.7, 0.5, 0.2), DARK)
	_crates(T, Vector3(3.2, 0.7, -d * 0.5 - 1.2), 1.0)
	_dsolid(T, Vector3(0, 0.45, -d * 0.5 - 0.8), Vector3(3.0, 0.5, 1.0), WB)
	return [w + 1.6, d + 2.2, 0.7 + h + 1.3, 0.7 + h + 1.3]


## 9) Yagura: kare taş gövde yukarı daralan, en üstte ahşap gözcü platformu (direkler, korkuluk) + kırma çatı, merdiven
static func _t_yagura(T: Dictionary) -> Array:
	var y := 0.0
	var parts := [[5.2, 4.0], [4.6, 4.0], [4.0, 4.0]]
	for k in parts.size():
		var s: float = parts[k][0]
		var h: float = parts[k][1]
		_blk(T, Vector3(0, y + h * 0.5, 0), Vector3(s, h, s), W if k % 2 == 0 else WL)
		_blk(T, Vector3(0, y + h - 0.15, 0), Vector3(s + 0.5, 0.3, s + 0.5), WB)
		for f in 4:
			var a := f * PI * 0.5
			var d := _dir(a)
			if k == 0 and f == 0:
				continue
			T["d"].add("box", d * (s * 0.5 + 0.04) + Vector3(0, y + h * 0.55, 0), Vector3(0.5, 1.1, 0.2), DARK, Vector3(0, rad_to_deg(PI - a), 0))
		y += h
	_dsolid(T, Vector3(0, y + 0.15, 0), Vector3(6.6, 0.3, 6.6), WOOD)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			T["d"].add("box", Vector3(sx * 3.1, y + 1.6, sz * 3.1), Vector3(0.28, 3.0, 0.28), WOOD_D)
			T["d"].add("box", Vector3(sx * 2.6, y - 0.8, sz * 2.6), Vector3(0.24, 2.0, 0.24), WOOD_D, Vector3(sz * 25.0, 0, -sx * 25.0))
	for f in 4:
		var a := f * PI * 0.5
		var d := _dir(a)
		var sd := Vector3(cos(a), 0, sin(a))
		_rail(T, d * 3.1 - sd * 3.1 + Vector3(0, y + 0.3, 0), d * 3.1 + sd * 3.1 + Vector3(0, y + 0.3, 0), 1.0)
	var hs: int = T["r"].verts.size()
	KH._hip(T["r"], Vector3(0, y + 3.1, 0), 7.6, 7.6, 2.2, R)
	T["r"].parts.append([hs, T["r"].verts.size()])
	_door(T, Vector3(0, 0, -2.6), 0.0, 1.3, 2.2)
	_pole(T, Vector3(2.4, y + 5.3, 0), 1.6)
	return [7.6, 7.6, y + 5.3, y + 5.4]


## 10) Kakoi: halka taş duvarlı avlu ev (önde kemerli giriş), içte duvara yaslı üç başlıklı oda, ortada kuyu
static func _t_kakoi(T: Dictionary) -> Array:
	var r := 7.2
	var seg := 16
	T["w"].soft = 0.0
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if absf(wrapf(a, -PI, PI)) < 0.25:
			continue
		var d := _dir(a)
		_blk(T, d * r + Vector3(0, 1.9, 0), Vector3(TAU * r / seg + 0.15, 3.8, 0.9), W, rad_to_deg(PI - a))
		T["d"].add("box", d * r + Vector3(0, 3.9, 0), Vector3(TAU * r / seg + 0.2, 0.25, 1.2), WB, Vector3(0, rad_to_deg(PI - a), 0))
	T["w"].soft = 0.3
	# giriş kemeri
	for s in [-1.0, 1.0]:
		_blk(T, Vector3(s * 1.5, 2.3, -r), Vector3(0.8, 4.6, 1.2), WB)
	_blk(T, Vector3(0, 4.9, -r), Vector3(3.8, 0.7, 1.3), WB)
	T["d"].add("box", Vector3(0, 4.1, -r - 0.62), Vector3(1.8, 0.6, 0.08), T["cloth"])
	for a in [PI * 0.6, PI, PI * 1.4]:
		var d := _dir(a)
		var c := d * (r - 2.6)
		T["w"].add("cyl", c + Vector3(0, 2.2, 0), Vector3(4.4, 4.4, 4.4), WL, Vector3.ZERO, 16)
		_cap_roof(T, c, 4.4, 2.2, 1.8)
		_door(T, c - d * 2.2, a + PI, 1.1, 2.0)
		_slot(T, c, 2.8, 2.2, a + PI * 0.5, 0.5, 0.7)
	# kuyu
	T["w"].add("cyl", Vector3(0, 0.45, 0.4), Vector3(2.2, 0.9, 2.2), WB, Vector3.ZERO, 14)
	T["d"].add("cyl", Vector3(0, 0.91, 0.4), Vector3(1.7, 0.04, 1.7), Color(0.22, 0.3, 0.34), Vector3.ZERO, 12)
	for s in [-1.0, 1.0]:
		T["d"].add("box", Vector3(s * 0.95, 1.6, 0.4), Vector3(0.16, 1.5, 0.16), WOOD_D)
	T["d"].add("box", Vector3(0, 2.35, 0.4), Vector3(2.2, 0.14, 0.14), WOOD_D)
	_moss(T, Vector3(4.0, 3.9, 5.0), 0.7)
	return [15.6, 15.8, 7.6, 7.8]


## 11) Kinoko: aşınmış ince kaya sapı üstünde şişkin kaya başlık konut (hoodoo), sapa sarılan ahşap merdiven, damda korkuluk
static func _t_kinoko(T: Dictionary) -> Array:
	var amp := 0.25
	var stem := [Vector2(3.4, 0.0), Vector2(3.0, 1.5), Vector2(2.4, 4.0), Vector2(2.3, 6.6), Vector2(2.6, 7.6), Vector2(0.0, 7.65)]
	_rock(T["w"], Vector3.ZERO, stem, WB * Color(1.14, 1.12, 1.1), 18, amp, int(T["sd"]) + 4)
	var cap := [Vector2(2.6, 7.2), Vector2(4.6, 8.2), Vector2(5.4, 9.8), Vector2(5.3, 11.6), Vector2(4.6, 12.8), Vector2(4.3, 13.0), Vector2(0.0, 13.05)]
	_rock(T["w"], Vector3.ZERO, cap, W, 18, 0.3, T["sd"])
	_rock_slots(T, Vector3.ZERO, cap, 0.3, 10.6, 8, false, 0.2)
	_parapet_ring(T, Vector3.ZERO, 13.0, 4.3, 0.75, 12)
	# sapa sarılan ahşap merdiven (sarmal basamak + dikmeler), başlığın altındaki kapıya
	var steps := 14
	for k in steps:
		var a := PI + TAU * 0.9 * k / steps
		var d := _dir(a)
		var yy := 0.4 + k * 0.5
		_dsolid(T, d * 3.3 + Vector3(0, yy, 0), Vector3(1.5, 0.18, 0.9), WOOD, rad_to_deg(PI - a))
		T["d"].add("box", d * 4.0 + Vector3(0, yy + 0.5, 0), Vector3(0.1, 1.0, 0.1), WOOD_D)
	_slot(T, Vector3.ZERO, 8.3, 4.5, PI + TAU * 0.9 + 0.2, 1.1, 1.5)
	T["w"].add("cyl", Vector3(1.2, 13.05 + 1.1, 1.0), Vector3(2.6, 2.2, 2.6), WL, Vector3.ZERO, 14)
	_cap_roof(T, Vector3(1.2, 0, 1.0), 15.25, 1.3, 1.3)
	_moss(T, Vector3(-3.8, 12.9, -1.2), 0.8)
	_moss(T, Vector3(2.0, 0.2, -2.6), 0.7)
	return [12.4, 12.4, 17.1, 17.4]


## 12) Kasa: düz silindir gövde + çok geniş, alçak basamaklı "hasır şapka" çatı (2 m saçak), renkli tepe
static func _t_kasa(T: Dictionary) -> Array:
	var r := 3.9
	T["w"].add("cyl", Vector3(0, 4.5, 0), Vector3(r * 2.0, 9.0, r * 2.0), W, Vector3.ZERO, 22)
	T["w"].add("cyl", Vector3(0, 0.4, 0), Vector3(r * 2.0 + 0.6, 0.8, r * 2.0 + 0.6), WB, Vector3.ZERO, 22)
	for row in 2:
		for k in 7:
			var a := TAU * (k + 0.5 * row) / 7.0
			if row == 0 and absf(wrapf(a, -PI, PI)) < 0.4:
				continue
			_slot(T, Vector3.ZERO, 3.0 + row * 3.6, r, a, 0.6, 1.0)
	var y := _steps_cone(T, Vector3.ZERO, 9.0, 6.2, 4.6, 3, 0.45, WB * Color(1.1, 1.08, 1.06))
	_beams(T, Vector3.ZERO, 8.7, r, 10, 2.0)
	y = _steps_cone(T, Vector3.ZERO, y, 3.6, 2.4, 3, 0.6)
	var top := _cap_roof(T, Vector3.ZERO, y, 1.6, 1.6)
	_door(T, Vector3(0, 0, -r), 0.0, 1.5, 2.4)
	return [13.0, 13.0, top, top + 0.2]


## 13) Kamado: demirci evi — basık davul + kare ek bina + yüksek küt taş baca (isli ağız), çatıda basamaklı koni, örs + odun
static func _t_kamado(T: Dictionary) -> Array:
	var r := 4.8
	T["w"].add("cyl", Vector3(-1.4, 2.6, 0.4), Vector3(r * 2.0, 5.2, r * 2.0), W, Vector3.ZERO, 22)
	var y := _steps_cone(T, Vector3(-1.4, 0, 0.4), 5.2, 5.2, 2.2, 4, 0.7)
	_cap_roof(T, Vector3(-1.4, 0, 0.4), y, 1.6, 1.4)
	_blk(T, Vector3(4.0, 2.0, -0.6), Vector3(4.6, 4.0, 5.2), WL)
	var hs: int = T["r"].verts.size()
	KH._hip(T["r"], Vector3(4.0, 4.0, -0.6), 5.4, 6.0, 1.6, R * Color(0.75, 0.72, 0.7))
	T["r"].parts.append([hs, T["r"].verts.size()])
	# baca: kalın, yukarıda hafif daralan, ağız halkası isli
	_lathe(T["w"], Vector3(4.8, 0, 1.2), [Vector2(1.2, 0.0), Vector2(1.1, 6.0), Vector2(0.95, 10.2), Vector2(1.15, 10.5), Vector2(1.15, 10.9), Vector2(0.0, 10.95)], WB, 12)
	T["d"].add("cyl", Vector3(4.8, 10.96, 1.2), Vector3(1.5, 0.06, 1.5), DARK, Vector3.ZERO, 12)
	T["d"].add("cyl", Vector3(4.8, 10.3, 1.2), Vector3(2.4, 0.6, 2.4), Color(0.2, 0.18, 0.17), Vector3.ZERO, 12)
	# önde açık ocak ağzı + örs + odun yığını
	T["d"].add("box", Vector3(4.0, 1.1, -3.25), Vector3(2.2, 1.6, 0.3), Color(0.32, 0.14, 0.08))
	T["d"].add("box", Vector3(4.0, 1.1, -3.3), Vector3(1.6, 1.0, 0.2), Color(0.9, 0.42, 0.12))
	T["d"].add("box", Vector3(1.8, 0.4, -5.6), Vector3(0.7, 0.8, 0.6), IRON)
	T["d"].add("box", Vector3(1.8, 0.95, -5.6), Vector3(1.4, 0.3, 0.5), IRON)
	for k in 5:
		T["d"].add("cyl", Vector3(6.4, 0.25 + (k % 3) * 0.45, -2.0 - (k / 3) * 0.5 + (k % 3) * 0.1), Vector3(0.4, 1.8, 0.4), WOOD, Vector3(90, 0, 0), 6)
	_door(T, Vector3(-1.4, 0, 0.4 - r), 0.0, 1.5, 2.3)
	for a in [1.2, 2.6, 4.0]:
		_slot(T, Vector3(-1.4, 0, 0.4), 3.2, r, a, 0.7, 1.0)
	return [14.2, 11.0, 11.2, 11.4]


## 14) Dandan: kayaya yaslı üç geri çekilen taş kat, her damı teras (korkuluk, saksı), yandan taş merdiven
static func _t_dandan(T: Dictionary) -> Array:
	var y := 0.0
	var blocks := [[Vector3(0, 0, 0), Vector3(11.6, 4.0, 8.4)], [Vector3(0.6, 0, 1.4), Vector3(8.6, 3.6, 5.6)], [Vector3(1.4, 0, 2.4), Vector3(5.4, 3.2, 3.6)]]
	for k in blocks.size():
		var o: Vector3 = blocks[k][0]
		var s: Vector3 = blocks[k][1]
		T["w"].soft = 0.55
		_blk(T, Vector3(o.x, y + s.y * 0.5, o.z), s, W if k != 1 else WL)
		T["w"].soft = 0.3
		_blk(T, Vector3(o.x, y + s.y - 0.12, o.z), Vector3(s.x + 0.4, 0.26, s.z + 0.4), WB)
		var front := o.z - s.z * 0.5
		for j in int(s.x / 2.4):
			var x := o.x - s.x * 0.5 + 1.4 + j * 2.4
			if k == 0 and absf(x + 2.0) < 1.0:
				continue
			T["d"].add("box", Vector3(x, y + s.y * 0.55, front - 0.05), Vector3(0.8, 1.2, 0.2), DARK)
			T["d"].add("box", Vector3(x, y + s.y * 0.55 + 0.72, front - 0.1), Vector3(1.1, 0.18, 0.26), WB)
		if k < blocks.size() - 1:
			var nf := float(blocks[k + 1][0].z) - float(blocks[k + 1][1].z) * 0.5
			_rail(T, Vector3(o.x - s.x * 0.5 + 0.3, y + s.y, front + 0.2), Vector3(o.x + s.x * 0.5 - 0.3, y + s.y, front + 0.2), 0.9)
			T["d"].add("cyl", Vector3(o.x - s.x * 0.3, y + s.y + 0.3, (front + nf) * 0.5), Vector3(0.7, 0.6, 0.7), Color(0.55, 0.32, 0.2), Vector3.ZERO, 8)
			T["d"].add("sphere", Vector3(o.x - s.x * 0.3, y + s.y + 0.75, (front + nf) * 0.5), Vector3(0.9, 0.6, 0.9), MOSS, Vector3.ZERO, 7)
		y += s.y
	_door(T, Vector3(-2.0, 0, -4.2), 0.0, 1.5, 2.4)
	_stair(T, Vector3(6.4, 0, -3.6), Vector3(0, 0, 1), 5, 0.8, 1.0, 1.4)
	_pole(T, Vector3(2.4, y, 3.4), 2.4)
	return [14.4, 9.8, y + 2.4, y + 0.3]


## 15) Kakegake: kaya kaide + üstünde ondan geniş taş-ahşap ev (öne taşan), altında çapraz ahşap payandalar, eğik çatı
static func _t_kakegake(T: Dictionary) -> Array:
	var amp := 0.3
	var prof := [Vector2(4.4, 0.0), Vector2(4.2, 1.5), Vector2(3.8, 3.8), Vector2(3.6, 5.6), Vector2(0.0, 5.65)]
	_rock(T["w"], Vector3(0, 0, 0.6), prof, WB * Color(1.12, 1.1, 1.08), 20, amp, T["sd"])
	T["w"].soft = 0.45
	_blk(T, Vector3(0, 5.6 + 2.0, -0.2), Vector3(9.0, 4.0, 7.4))
	T["w"].soft = 0.3
	_blk(T, Vector3(0, 5.6 + 0.15, -0.2), Vector3(9.4, 0.3, 7.8), WOOD_D)
	for x in [-3.6, 0.0, 3.6]:
		T["d"].add("box", Vector3(x, 5.6 + 2.0, -3.96), Vector3(0.3, 4.0, 0.2), WOOD_D)
	for x in [-1.8, 1.8]:
		T["d"].add("box", Vector3(x, 5.6 + 2.2, -3.98), Vector3(1.3, 1.3, 0.2), DARK)
		T["d"].add("box", Vector3(x, 5.6 + 2.95, -4.02), Vector3(1.6, 0.2, 0.26), WOOD)
	for s in [-1.0, 1.0]:
		T["d"].add("box", Vector3(s * 4.56, 5.6 + 2.2, -0.2), Vector3(0.2, 1.2, 1.6), DARK)
		T["d"].add("box", Vector3(s * 2.8, 4.1, -2.8), Vector3(0.3, 0.3, 3.6), WOOD_D, Vector3(-48, 0, 0))
		T["d"].add("box", Vector3(s * 4.0, 4.1, -0.2), Vector3(3.2, 0.3, 0.3), WOOD_D, Vector3(0, 0, s * 48))
	T["r"].add("box", Vector3(0, 5.6 + 4.6, -0.2), Vector3(10.2, 0.4, 8.8), R * Color(0.78, 0.76, 0.74), Vector3(-9, 0, 0))
	T["w"].add("box", Vector3(0, 5.6 + 4.1, 2.6), Vector3(9.0, 1.2, 1.6), W)
	_door(T, Vector3(0, 0, 0.6 - 4.3), 0.0, 1.3, 2.2)
	_stair(T, Vector3(-5.6, 0, 2.6), Vector3(0, 0, -1), 7, 0.8, 0.85, 1.3)
	return [12.6, 10.6, 11.0, 11.2]


## 16) Mise: taş dükkân — ahşap vitrin (direkler, tezgâh, noren şeritleri), kumaş tente, tabela, damda korkuluk + kasalar
static func _t_mise(T: Dictionary) -> Array:
	var w := 10.0
	var d := 7.0
	var h := 5.0
	_blk(T, Vector3(0, h * 0.5, 0.4), Vector3(w, h, d - 0.8))
	_blk(T, Vector3(0, h + 0.15, 0.2), Vector3(w + 0.5, 0.3, d - 0.2), WB)
	for s in [-1.0, 1.0]:
		_blk(T, Vector3(s * (w * 0.5 - 0.5), h * 0.5, -d * 0.5 + 0.4), Vector3(1.0, h, 0.8), WB)
	var fz := -d * 0.5 + 0.2
	T["d"].add("box", Vector3(0, 2.0, fz + 0.3), Vector3(w - 2.2, 3.6, 0.2), DARK)
	for x in [-2.6, 0.0, 2.6]:
		T["d"].add("box", Vector3(x, 2.0, fz), Vector3(0.3, 4.0, 0.3), WOOD_D)
	_dsolid(T, Vector3(-1.3, 0.55, fz - 0.4), Vector3(4.6, 1.1, 0.8), WOOD)
	for k in 6:
		T["d"].add("box", Vector3(-3.4 + k * 1.36, 3.4, fz - 0.05), Vector3(1.2, 1.3, 0.04), T["cloth"])
	T["d"].add("box", Vector3(0, 4.1, fz - 0.2), Vector3(w - 1.4, 0.2, 0.2), WOOD_D)
	T["d"].add("box", Vector3(0, 4.25, fz - 1.1), Vector3(w + 0.2, 0.08, 2.2), T["cloth"] * Color(0.9, 0.9, 0.9), Vector3(-13, 0, 0))
	T["d"].add("box", Vector3(0, 4.7, fz - 0.15), Vector3(3.6, 0.9, 0.16), WOOD)
	T["d"].add("box", Vector3(0, 4.7, fz - 0.24), Vector3(3.1, 0.6, 0.04), Color(0.86, 0.8, 0.66))
	for k in 3:
		T["d"].add("box", Vector3(-1.0 + k * 1.0, 4.7, fz - 0.27), Vector3(0.12, 0.42, 0.02), DARK)
	for k in 4:   # tezgâhta ürün (çömlek, taş kâseler)
		T["d"].add("cyl", Vector3(-3.0 + k * 0.9, 1.3, fz - 0.4), Vector3(0.5, 0.35, 0.5), Color(0.6, 0.42, 0.3).lerp(Color(0.5, 0.5, 0.48), k * 0.3), Vector3.ZERO, 8)
	for s in [-1.0, 1.0]:
		_dsolid(T, Vector3(s * (w * 0.5 - 0.2), h + 0.7, 0.2), Vector3(0.4, 0.8, d - 0.2), WB)
	_dsolid(T, Vector3(0, h + 0.7, d * 0.5 - 0.1), Vector3(w, 0.8, 0.4), WB)
	_crates(T, Vector3(2.0, h + 0.3, 1.0), 1.0)
	_crates(T, Vector3(w * 0.5 + 0.9, 0.0, -d * 0.5 + 1.0), 0.9)
	_pole(T, Vector3(-3.6, h + 0.3, 2.0), 2.6)
	return [w + 2.4, d + 2.4, h + 2.9, h + 1.1]


## 17) Chaya: yuvarlak çayevi — alçak davul, dairesel ahşap revak (12 direk), geniş basamaklı renkli çatı, önde bank + fener
static func _t_chaya(T: Dictionary) -> Array:
	var r := 4.2
	T["w"].add("cyl", Vector3(0, 0.25, 0), Vector3(13.0, 0.5, 13.0), WB, Vector3.ZERO, 26)
	T["w"].add("cyl", Vector3(0, 0.5 + 1.75, 0), Vector3(r * 2.0, 3.5, r * 2.0), WL, Vector3.ZERO, 22)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var d := _dir(a)
		T["d"].add("cyl", d * 6.0 + Vector3(0, 0.5 + 1.75, 0), Vector3(0.3, 3.5, 0.3), WOOD_D, Vector3.ZERO, 6)
		if k % 3 != 0:
			_slot(T, Vector3.ZERO, 2.4, r, a, 0.9, 1.1)
	# çatı: renkli geniş basamaklı koni (lathe), revakın üstüne
	var prof := [Vector2(6.9, 4.0), Vector2(6.6, 4.3), Vector2(5.2, 4.9), Vector2(5.0, 5.15), Vector2(3.8, 5.8), Vector2(3.6, 6.05), Vector2(2.2, 6.9), Vector2(1.0, 7.4), Vector2(0.0, 7.55)]
	_lathe(T["r"], Vector3.ZERO, prof, R, 24)
	T["w"].add("cyl", Vector3(0, 4.0, 0), Vector3(13.4, 0.3, 13.4), WOOD, Vector3.ZERO, 26)
	T["d"].add("sphere", Vector3(0, 7.6, 0), Vector3(0.7, 0.55, 0.7), WB, Vector3.ZERO, 8)
	_door(T, Vector3(0, 0.5, -r), 0.0, 1.4, 2.3)
	for s in [-1.0, 1.0]:
		_dsolid(T, Vector3(s * 3.4, 0.95, -5.1), Vector3(2.4, 0.18, 0.7), WOOD, s * 18.0)
		T["d"].add("box", Vector3(s * 3.4, 0.7, -5.1), Vector3(0.2, 0.4, 0.5), WOOD_D, Vector3(0, s * 18.0, 0))
	T["d"].add("box", Vector3(0, 3.3, -6.05), Vector3(0.9, 1.3, 0.04), Color(0.9, 0.86, 0.74))
	T["d"].add("cyl", Vector3(-6.0, 3.0, -1.0), Vector3(0.6, 0.8, 0.6), Color(0.85, 0.3, 0.2), Vector3.ZERO, 8)
	return [14.0, 14.0, 7.9, 7.9]


## 18) Suitō: taş sarnıç kulesi (üstte bantlı ahşap su teknesi, makara çerçevesi, aşağı inen boru) + yanında taş ev
static func _t_suito(T: Dictionary) -> Array:
	var c := Vector3(-2.6, 0, 0.6)
	var amp := 0.2
	var prof := [Vector2(3.4, 0.0), Vector2(3.3, 2.0), Vector2(3.0, 6.0), Vector2(2.8, 9.6), Vector2(3.1, 10.0), Vector2(0.0, 10.05)]
	_rock(T["w"], c, prof, W, 20, amp, T["sd"])
	_rock_slots(T, c, prof, amp, 5.2, 4, false, 0.8, 0.55, 0.85)
	T["d"].add("cyl", c + Vector3(0, 11.3, 0), Vector3(5.2, 2.5, 5.2), WOOD, Vector3.ZERO, 16)
	T["solid"].append(_cyl_pts(c + Vector3(0, 10.05, 0), 2.6, 2.5, 12))
	for y in [10.5, 11.3, 12.1]:
		T["d"].add("cyl", c + Vector3(0, y, 0), Vector3(5.36, 0.14, 5.36), IRON, Vector3.ZERO, 16)
	T["d"].add("cyl", c + Vector3(0, 12.56, 0), Vector3(4.8, 0.04, 4.8), Color(0.28, 0.38, 0.44), Vector3.ZERO, 14)
	for s in [-1.0, 1.0]:
		T["d"].add("box", c + Vector3(s * 2.0, 13.6, 0), Vector3(0.2, 2.2, 0.2), WOOD_D)
	T["d"].add("box", c + Vector3(0, 14.7, 0), Vector3(4.4, 0.2, 0.2), WOOD_D)
	T["d"].add("cyl", c + Vector3(0, 14.4, 0), Vector3(0.7, 0.24, 0.7), WOOD, Vector3(0, 0, 90), 10)
	T["d"].add("cyl", c + Vector3(2.9, 6.0, -0.4), Vector3(0.34, 10.0, 0.34), IRON, Vector3.ZERO, 6)
	_blk(T, Vector3(3.2, 2.1, -0.4), Vector3(5.6, 4.2, 5.4), WL)
	_blk(T, Vector3(3.2, 4.3, -0.4), Vector3(6.0, 0.3, 5.8), WB)
	_door(T, Vector3(3.2, 0, -3.1), 0.0, 1.4, 2.3)
	T["d"].add("box", Vector3(5.0, 2.6, -3.15), Vector3(0.8, 1.0, 0.2), DARK)
	_door(T, c + Vector3(0, 0, -3.3), 0.0, 1.2, 2.1)
	return [13.0, 8.4, 15.0, 15.0]


## 19) Hokora-tō: üç kademe kare taş kaide, altı taş sütunlu yuvarlak köşk, basık kubbe çatı (renkli) + topuz, şimenava ip + kâğıt
static func _t_hokora_to(T: Dictionary) -> Array:
	var y := 0.0
	for k in 3:
		var s := 9.0 - k * 1.8
		_blk(T, Vector3(0, y + 0.45, 0), Vector3(s, 0.9, s), W if k % 2 == 0 else WB)
		y += 0.9
	var r := 2.6
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var d := _dir(a)
		T["w"].add("cyl", d * r + Vector3(0, y + 1.6, 0), Vector3(0.6, 3.2, 0.6), WL, Vector3.ZERO, 8)
	T["w"].add("cyl", Vector3(0, y + 3.35, 0), Vector3(r * 2.0 + 1.2, 0.5, r * 2.0 + 1.2), WB, Vector3.ZERO, 18)
	T["r"].add("hemi", Vector3(0, y + 3.6, 0), Vector3(r * 2.0 + 1.0, 3.2, r * 2.0 + 1.0), R, Vector3.ZERO, 18)
	T["d"].add("sphere", Vector3(0, y + 5.35, 0), Vector3(0.8, 0.6, 0.8), WB, Vector3.ZERO, 8)
	# iç: taş sunak + şimenava
	_blk(T, Vector3(0, y + 0.6, 0.3), Vector3(1.4, 1.2, 1.0), WB)
	T["d"].add("box", Vector3(0, y + 1.5, 0.3), Vector3(0.7, 0.6, 0.5), Color(0.7, 0.66, 0.6))
	T["d"].add("torus", Vector3(0, y + 2.9, 0), Vector3(r * 2.0 + 0.4, 0.3, r * 2.0 + 0.4), Color(0.86, 0.78, 0.56), Vector3.ZERO, 18)
	for k in 6:
		var a := TAU * k / 6.0
		var d := _dir(a)
		T["d"].add("box", d * (r + 0.22) + Vector3(0, y + 2.55, 0), Vector3(0.26, 0.6, 0.03), Color(0.96, 0.95, 0.92), Vector3(0, rad_to_deg(PI - a), 0))
	_stair(T, Vector3(0, 0, -6.5), Vector3(0, 0, 1), 3, 0.9, 0.7, 2.4)
	return [10.0, 13.2, y + 5.7, y + 5.7]


# ------------------------------------------------------------------ yerleştirici (Suna SPlacer ile aynı yol)
class IPlacer extends KH.KPlacer:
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
		if key != "":
			if not Builder.roof_points.has(key):
				Builder.roof_points[key] = []
			Builder.roof_points[key].append(pos + Vector3(0, t["roof_top"], 0))
		return t
