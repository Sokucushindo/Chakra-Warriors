extends RefCounted
## Köy sokak yemeği tezgâhları (2026-12-05, elle 3B). Her köy kendi tarzında tezgâh + kendi yemeği (StreetFood.VILLAGE);
## tezgâhta yemek pişirildiği düzende sergilenir (ızgara, ateş çevresine dikili balık, buharlık, taş fırın, tava, kalıp, kazan),
## önünde [F] ile alınıp ayakta yenir (Progress._street_food -> StreetEat). Konoha'nın tezgâhları konoha_b/stalls.gd (yalnız satış eklenir).
##
## stall(b, F, vid, idx, rng): F = dünya çerçevesi (köken tezgâh ortası zeminde, +z müşteri / ön, +x tezgâh boyu).
## Tezgâh 4.4 x 1.3, üst y 1.0; dikmeler x ±2.35, ön z +1.0 / arka z -1.7; ayak izi ~5.4 x 3.6 (çarpışma: gövde + dikmeler).
## frame(...) köylerin kendi yerel düzlemlerinden çerçeve kurar.

const SF = preload("res://scripts/core/street_food.gd")
const KS = preload("res://scripts/world/konoha_b/stalls.gd")

const COAL := Color(0.12, 0.1, 0.09)
const EMBER := Color(1.0, 0.45, 0.12)
const IRON := Color(0.3, 0.27, 0.24)   # isli demir (gri-mavi ton toon ışıkta lacivert okunuyordu)

## köy tarzı: tezgâh gövdesi, tabla, dikme, tente renkleri (A/B şerit), saçak, tente türü
const STYLE := {
	"suna": {"body": Color(0.86, 0.74, 0.56), "top": Color(0.52, 0.38, 0.24), "post": Color(0.42, 0.3, 0.2), "a": Color(0.78, 0.3, 0.2), "b": Color(0.93, 0.86, 0.7), "trim": Color(0.2, 0.45, 0.5), "roof": "sag"},
	"kiri": {"body": Color(0.5, 0.33, 0.28), "top": Color(0.48, 0.38, 0.28), "post": Color(0.25, 0.2, 0.17), "a": Color(0.2, 0.28, 0.4), "b": Color(0.2, 0.28, 0.4), "trim": Color(0.92, 0.92, 0.88), "roof": "noren"},
	"kumo": {"body": Color(0.92, 0.92, 0.9), "top": Color(0.45, 0.32, 0.22), "post": Color(0.32, 0.22, 0.15), "a": Color(0.24, 0.45, 0.72), "b": Color(0.95, 0.95, 0.93), "trim": Color(0.92, 0.75, 0.2), "roof": "slope"},
	"iwa": {"body": Color(0.55, 0.5, 0.45), "top": Color(0.42, 0.3, 0.2), "post": Color(0.3, 0.22, 0.16), "a": Color(0.6, 0.28, 0.18), "b": Color(0.48, 0.36, 0.26), "trim": Color(0.3, 0.22, 0.16), "roof": "plank"},
	"_": {"body": Color(0.5, 0.36, 0.24), "top": Color(0.45, 0.32, 0.22), "post": Color(0.3, 0.21, 0.14), "a": Color(0.55, 0.3, 0.25), "b": Color(0.85, 0.8, 0.68), "trim": Color(0.9, 0.85, 0.7), "roof": "slope"},
}


## o: tezgâh ortası (dünya, zeminde); front: müşteriye bakan yatay yön (dünya)
static func frame(o: Vector3, front: Vector3) -> Transform3D:
	var z := Vector3(front.x, 0, front.z).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, Vector3.UP, z), o)


static func stall(b, F: Transform3D, vid: String, idx: int, rng: RandomNumberGenerator) -> void:
	var st: Dictionary = STYLE.get(vid, STYLE["_"])
	var food := SF.food_at(vid, idx)
	_body(b, F, st, vid)
	_roof(b, F, st, rng)
	if food == "craft":
		_craft(b, F, vid, rng)
		return
	_display(b, F, food, rng)
	# satış: müşteri tarafında [F]
	var inf: Array = SF.info(food)
	var wp := F * Vector3(0, 0, 1.9)
	var o: Vector3 = b.origin
	b.interact(Vector3(wp.x - o.x, wp.y - o.y - b.yoff, -(wp.z - o.z)), 2.4, "street_food", "[F] %s (%d Ryō)" % [inf[0], int(inf[2])], {"food": food, "vid": vid, "c": F.origin})
	_vendor_site(vid, F)


## Tezgâhın arkasına satıcı (VillageLife "stall" yeri: yaklaşınca satıcı gelir, müşteriye döner). 2026-12-05 kullanıcı: "Tani'de satıcı
## yok, onigiri yedim" — yalnız Konoha'nın tezgâhları yer bildiriyordu. Köy yeniden kurulursa aynı yer ikinci kez eklenmez.
static func _vendor_site(vid: String, F: Transform3D) -> void:
	var VL = load("res://scripts/world/village_life.gd")
	var back: Vector3 = F * Vector3(0, 0, -1.1)
	var front: Vector3 = F * Vector3(0, 0, 1.9)
	back.y = Game.terrain_height(back.x, back.z)
	front.y = Game.terrain_height(front.x, front.z)
	if not VL.sites.has(vid):
		VL.sites[vid] = []
	for s in VL.sites[vid]:
		if String(s.get("type", "")) == "stall" and (s["back"] as Vector3).distance_to(back) < 0.5:
			return
	var d := back - front
	VL.sites[vid].append({"type": "stall", "pos": F.origin, "back": back, "front": front, "face": atan2(-d.x, -d.z)})


# ---------------------------------------------------------------- gövde
static func _body(b, F: Transform3D, st: Dictionary, vid: String) -> void:
	var body: Color = st["body"]
	if vid == "iwa":   # yontma taş bloklardan tezgâh: üç blok, aralarında harç izi
		for k in 3:
			KS._bc(b, F, Vector3(-1.47 + k * 1.47, 0.47, 0), Vector3(1.42, 0.94, 1.25), body.darkened(0.04 * k))
	else:
		KS._bc(b, F, Vector3(0, 0.47, 0), Vector3(4.3, 0.94, 1.2), body)
		if vid == "kiri":   # tuğla sıraları
			for r in 4:
				KS._bx(b, F, Vector3(0, 0.15 + r * 0.22, 0.605), Vector3(4.28, 0.025, 0.02), body.lightened(0.25))
		elif vid == "suna":   # kerpiç: yumuşak sıvalı alt şerit + boyalı kuşak
			KS._bx(b, F, Vector3(0, 0.12, 0.6), Vector3(4.34, 0.22, 0.06), body.darkened(0.12))
			KS._bx(b, F, Vector3(0, 0.7, 0.61), Vector3(4.3, 0.1, 0.03), st["trim"])
		else:   # dikey tahtalar + boyalı kuşak
			for k in 9:
				KS._bx(b, F, Vector3(-1.9 + k * 0.475, 0.47, 0.61), Vector3(0.04, 0.86, 0.02), body.darkened(0.12))
			KS._bx(b, F, Vector3(0, 0.82, 0.62), Vector3(4.3, 0.1, 0.03), st["trim"] if vid == "kumo" else st["a"])
	KS._bc(b, F, Vector3(0, 0.97, 0.03), Vector3(4.6, 0.08, 1.4), st["top"])   # tabla (öne taşar)
	# arka: satıcının raf / tezgâhı
	KS._bc(b, F, Vector3(0, 0.45, -1.35), Vector3(3.6, 0.9, 0.55), st["top"].darkened(0.15))
	KS._bx(b, F, Vector3(0, 1.4, -1.55), Vector3(3.6, 0.06, 0.4), st["top"])
	for sx in [-1.7, 1.7]:
		KS._bx(b, F, Vector3(sx, 1.15, -1.55), Vector3(0.06, 0.5, 0.4), st["post"])


# ---------------------------------------------------------------- dikmeler + tente
static func _roof(b, F: Transform3D, st: Dictionary, rng: RandomNumberGenerator) -> void:
	var post: Color = st["post"]
	var kind := String(st["roof"])
	var fy := 2.35   # ön saçak
	var by := 2.95   # arka
	for px in [-2.35, 2.35]:
		KS._bc(b, F, Vector3(px, fy * 0.5, 1.0), Vector3(0.13, fy, 0.13), post)
		KS._bc(b, F, Vector3(px, by * 0.5, -1.7), Vector3(0.13, by, 0.13), post)
		KS._bx(b, F, Vector3(px, (fy + by) * 0.5 - 0.05, -0.35), Vector3(0.09, 0.09, 2.8), post, Basis(Vector3.RIGHT, atan2(by - fy, 2.7)))
	KS._bx(b, F, Vector3(0, fy - 0.05, 1.0), Vector3(4.85, 0.1, 0.1), post)
	KS._bx(b, F, Vector3(0, by - 0.05, -1.7), Vector3(4.85, 0.1, 0.1), post)
	var a: Color = st["a"]
	var bb: Color = st["b"]
	match kind:
		"sag":   # Suna: iki ucundan bağlı, ortası sarkan çizgili bez + yanlarda sarkan bez uçları
			_sheet(b, F, Vector2(1.25, fy + 0.05), Vector2(-1.95, by + 0.05), 0.28, 8, a, bb, 9)
			for s in [-1.0, 1.0]:
				for k in 3:
					KS._bx(b, F, Vector3(s * 2.62, fy - 0.25 - k * 0.04, 0.9 - k * 0.9), Vector3(0.03, 0.55 + k * 0.05, 0.85), a.darkened(0.1 * k))
		"noren":   # Kiri: düz eğik koyu bez + önde beyaz kenarlı noren şeritleri
			_sheet(b, F, Vector2(1.25, fy + 0.05), Vector2(-1.95, by + 0.05), 0.06, 4, a, a.darkened(0.08), 6)
			for k in 5:
				KS._bx(b, F, Vector3(-1.9 + k * 0.95, fy - 0.35, 1.08), Vector3(0.88, 0.62, 0.025), a.lightened(0.04))
				KS._bx(b, F, Vector3(-1.9 + k * 0.95, fy - 0.64, 1.085), Vector3(0.88, 0.05, 0.03), st["trim"])
				KS._pr(b, F, "sphere", Vector3(-1.9 + k * 0.95, fy - 0.3, 1.1), Vector3(0.22, 0.22, 0.01), st["trim"], 10)   # yuvarlak arma
		"plank":   # Iwa: kalas çatı (enine tahtalar) + üstünde taş ağırlıklar, önde kalın bez saçak
			var L := Vector2(1.25, fy + 0.1).distance_to(Vector2(-1.95, by + 0.1))
			var th := atan2(by - fy, 3.2)
			for k in 9:
				var x := -2.5 + k * 0.625
				KS._bx(b, F, Vector3(x, (fy + by) * 0.5 + 0.1, -0.35), Vector3(0.6, 0.08, L + 0.2), bb.darkened(0.06 * (k % 3)), Basis(Vector3.RIGHT, th))
			for k in 4:
				KS._pr(b, F, "sphere", Vector3(-1.8 + k * 1.2, (fy + by) * 0.5 + 0.28, -0.35 + rng.randf_range(-0.6, 0.6)), Vector3(0.36, 0.22, 0.3), Color(0.5, 0.47, 0.43), 7)
			KS._bx(b, F, Vector3(0, fy - 0.12, 1.08), Vector3(5.1, 0.32, 0.04), a)
		_:   # Kumo / diğer: tek eğimli çizgili tente + sarı kenarlı dalgalı saçak
			_sheet(b, F, Vector2(1.45, fy - 0.05), Vector2(-1.95, by + 0.05), 0.1, 5, a, bb, 8)
			for k in 10:
				var x := -2.48 + k * 0.55
				KS._pr(b, F, "hemi", Vector3(x, fy - 0.08, 1.47), Vector3(0.55, 0.26, 0.03), a if k % 2 == 0 else bb, 10, Vector3(180, 0, 0))
			KS._bx(b, F, Vector3(0, fy - 0.06, 1.49), Vector3(5.5, 0.05, 0.035), st["trim"])
	# tente kabuğu (üstüne çıkılır / içinden geçilmez)
	var tp := PackedVector3Array()
	var tc := F * Vector3(0, (fy + by) * 0.5, -0.35)
	for sx in [-2.7, 2.7]:
		for e in [[1.45, fy + 0.12], [-1.95, by + 0.12], [1.45, fy + 0.02], [-1.95, by + 0.02]]:
			tp.append(F * Vector3(sx, float(e[1]), float(e[0])) - tc)
	b._collide_convex(tc, tp, 4.0)


## Eğik / sarkık kumaş: ön kenar (z, y) -> arka kenar (z, y), ortası sag kadar sarkar; enine şeritler a / b sırayla
static func _sheet(b, F: Transform3D, fr: Vector2, bk: Vector2, sag: float, nseg: int, a: Color, bb: Color, nstr: int) -> void:
	var W := 5.5
	var pts := []
	for i in nseg + 1:
		var t := float(i) / nseg
		var p := fr.lerp(bk, t)
		p.y -= sag * 4.0 * t * (1.0 - t)
		pts.append(p)
	for s in nstr:
		var x := -W * 0.5 + (s + 0.5) * W / nstr
		var col: Color = a if s % 2 == 0 else bb
		for i in nseg:
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			var d := p1 - p0
			var phi := atan2(-d.y, d.x)   # yerel z boyunca uzanan kutu, x ekseni çevresinde
			var c := (p0 + p1) * 0.5
			KS._bx(b, F, Vector3(x, c.y, c.x), Vector3(W / nstr + 0.01, 0.035, d.length() + 0.03), col.darkened(0.04 * (i % 2)), Basis(Vector3.RIGHT, phi))


# ---------------------------------------------------------------- yemek vitrini (pişme düzeni)
static func _item(b, F: Transform3D, p: Vector3, id: String, rot: Basis, sc := 1.0) -> void:
	var xf := Transform3D(F.basis * rot, F * p)
	SF.add_item(b._mb(xf.origin, 0.6), xf, id, sc)


static func _display(b, F: Transform3D, food: String, rng: RandomNumberGenerator) -> void:
	var disp := String(SF.info(food)[5])
	var t := 1.01   # tabla üstü
	match disp:
		"grill":   # kömür ızgarası: demir tekne, kor, üstünde yan yatmış şişler; yanında dik şiş kabı
			# açık üstlü demir tekne: taban + dört kenar (içi görünür), kor yatağı kenardan yukarı taşar, ızgara teli üstte
			KS._bx(b, F, Vector3(-0.4, t + 0.05, 0.05), Vector3(2.4, 0.1, 0.62), IRON)
			for s in [-1.0, 1.0]:
				KS._bx(b, F, Vector3(-0.4, t + 0.14, 0.05 + s * 0.29), Vector3(2.4, 0.2, 0.04), IRON)
				KS._bx(b, F, Vector3(-0.4 + s * 1.18, t + 0.14, 0.05), Vector3(0.04, 0.2, 0.62), IRON)
			for k in 27:
				KS._pr(b, F, "sphere", Vector3(-1.5 + (k % 9) * 0.27, t + 0.17, -0.15 + (k / 9) * 0.2), Vector3(0.22, 0.1, 0.2), EMBER if k % 3 == 1 else COAL, 6)
			for k in 7:
				KS._bx(b, F, Vector3(-0.4, t + 0.25, -0.2 + k * 0.07), Vector3(2.36, 0.012, 0.012), IRON.lightened(0.25))
			for k in 7:
				_item(b, F, Vector3(-1.35 + k * 0.32, t + 0.27, 0.32), food, Basis(Vector3.RIGHT, -PI * 0.5), 1.7)
			_jar_upright(b, F, Vector3(1.55, t, 0.1), food, rng)
		"robata":   # kum dolu kenarlı kutu, ortada kor; balıklı çubuklar ateşin çevresine eğik dikili
			KS._bx(b, F, Vector3(0, t + 0.1, 0.05), Vector3(2.6, 0.2, 1.0), Color(0.45, 0.3, 0.2))
			KS._bx(b, F, Vector3(0, t + 0.2, 0.05), Vector3(2.45, 0.02, 0.88), Color(0.75, 0.72, 0.66))   # kül
			for k in 9:
				KS._pr(b, F, "sphere", Vector3(-0.8 + k * 0.2, t + 0.23, 0.05 + (k % 2) * 0.1), Vector3(0.2, 0.08, 0.2), EMBER if k % 2 else COAL, 6)
			for s in [-1.0, 1.0]:
				for k in 6:
					var x := -1.0 + k * 0.4
					_item(b, F, Vector3(x, t + 0.2, 0.05 + s * 0.36), food, Basis(Vector3.RIGHT, s * 0.45), 1.5)
		"upright":   # saman demeti / delikli takoz: çubuklar dik dizili
			for g in 2:
				var c := Vector3(-0.9 + g * 1.8, t, 0.05)
				KS._pr(b, F, "cyl", c + Vector3(0, 0.2, 0), Vector3(0.42, 0.4, 0.42), Color(0.82, 0.7, 0.4), 10)
				KS._pr(b, F, "torus", c + Vector3(0, 0.2, 0), Vector3(0.45, 0.3, 0.45), Color(0.55, 0.4, 0.22), 10)
				for k in 9:
					var a := TAU * k / 9.0
					var r := 0.0 if k == 0 else 0.13
					_item(b, F, c + Vector3(cos(a) * r, 0.36, sin(a) * r), food, Basis(Vector3.BACK, cos(a) * r * 1.6) * Basis(Vector3.RIGHT, sin(a) * r * 1.6), 1.9)
		"pan":   # geniş demir tava, kestaneler; yanında kâğıt külah yığını
			KS._pr(b, F, "cyl", Vector3(-0.4, t + 0.25, 0.05), Vector3(0.6, 0.5, 0.6), Color(0.45, 0.32, 0.22), 10)   # mangal
			KS._pr(b, F, "hemi", Vector3(-0.4, t + 0.62, 0.05), Vector3(1.0, 0.22, 1.0), IRON, 16, Vector3(180, 0, 0))
			KS._pr(b, F, "torus", Vector3(-0.4, t + 0.62, 0.05), Vector3(1.02, 0.12, 1.02), IRON.lightened(0.15), 16)
			for k in 26:
				var a := k * 2.4
				var r := sqrt(float(k) / 26.0) * 0.38
				KS._pr(b, F, "sphere", Vector3(-0.4 + cos(a) * r, t + 0.6, 0.05 + sin(a) * r), Vector3(0.07, 0.06, 0.068), Color(0.36, 0.2, 0.12).darkened(rng.randf() * 0.2), 6)
			for k in 5:
				_item(b, F, Vector3(0.9 + (k % 3) * 0.22, t + 0.09, -0.15 + (k / 3) * 0.3), food, Basis.IDENTITY, 1.3)
		"plate":   # takoyaki demiri: yarım küre çukurlu levha, toplar; yanında hazır kayıklar
			KS._bx(b, F, Vector3(-0.3, t + 0.12, 0.05), Vector3(1.7, 0.24, 0.8), IRON)
			for r in 3:
				for k in 7:
					var p := Vector3(-1.0 + k * 0.23, t + 0.26, -0.18 + r * 0.23)
					KS._pr(b, F, "sphere", p, Vector3(0.17, 0.15, 0.17), Color(0.72, 0.45, 0.2).darkened(rng.randf() * 0.15), 8)
			for k in 3:
				_item(b, F, Vector3(1.0 + k * 0.3, t + 0.01, 0.15), food, Basis.IDENTITY, 1.5)
		"steamer":   # üst üste bambu buharlıklar, üstteki açık: çörekler görünür
			for g in 2:
				var c := Vector3(-1.0 + g * 1.4, t, 0.05)
				for lv in 3 - g:
					KS._pr(b, F, "cyl", c + Vector3(0, 0.11 + lv * 0.21, 0), Vector3(0.9, 0.2, 0.9), Color(0.82, 0.68, 0.42).darkened(0.05 * lv), 14)
					KS._pr(b, F, "torus", c + Vector3(0, 0.2 + lv * 0.21, 0), Vector3(0.92, 0.15, 0.92), Color(0.62, 0.48, 0.28), 14)
				var top := 0.22 + (2 - g) * 0.21
				for k in 5:
					var a := TAU * k / 5.0
					_item(b, F, c + Vector3(cos(a) * 0.24, top - 0.04, sin(a) * 0.24), food, Basis.IDENTITY, 2.3)
				if g == 1:
					KS._pr(b, F, "cyl", c + Vector3(0.75, 0.04, 0), Vector3(0.88, 0.06, 0.88), Color(0.75, 0.6, 0.36), 14)   # kapak yanda
		"roaster":   # yaki-imo: demir kasalı taş fırın, sıcak taşlar arasında patatesler
			KS._bx(b, F, Vector3(-0.2, t + 0.25, 0.05), Vector3(2.0, 0.5, 0.95), IRON.darkened(0.2))
			for k in 40:
				var p := Vector3(-1.1 + (k % 10) * 0.2 + rng.randf_range(-0.04, 0.04), t + 0.55, -0.3 + (k / 10) * 0.2)
				KS._pr(b, F, "sphere", p, Vector3(0.18, 0.12, 0.16), Color(0.32, 0.3, 0.3).lightened(rng.randf() * 0.15), 6)
			for k in 6:
				KS._pr(b, F, "sphere", Vector3(-0.9 + k * 0.32, t + 0.62, -0.05 + (k % 2) * 0.2), Vector3(0.12, 0.1, 0.32), Color(0.55, 0.2, 0.25), 8, Vector3(0, 30.0 * k, 0))
			for k in 3:
				_item(b, F, Vector3(1.2 + (k % 2) * 0.2, t + 0.08, -0.15 + k * 0.18), food, Basis.IDENTITY, 1.4)
		"jar":   # senbei: üstünde fırça olan ızgara + cam kavanozlar
			KS._bx(b, F, Vector3(-0.6, t + 0.1, 0.05), Vector3(1.5, 0.2, 0.7), IRON)
			for k in 8:
				_item(b, F, Vector3(-1.12 + (k % 4) * 0.34, t + 0.21, -0.08 + (k / 4) * 0.3), food, Basis(Vector3.RIGHT, -PI * 0.5), 2.3)
			for k in 3:
				var c := Vector3(0.6 + k * 0.45, t, 0.0)
				KS._pr(b, F, "cyl", c + Vector3(0, 0.28, 0), Vector3(0.36, 0.55, 0.36), Color(0.75, 0.85, 0.88), 12)
				KS._pr(b, F, "cyl", c + Vector3(0, 0.58, 0), Vector3(0.38, 0.08, 0.38), Color(0.55, 0.3, 0.2), 12)
				for j in 4:
					KS._pr(b, F, "cyl", c + Vector3(0, 0.1 + j * 0.11, 0), Vector3(0.3, 0.025, 0.3), Color(0.72, 0.48, 0.24), 10)
		"tray":   # lake tepsiler, sıra sıra
			for g in 3:
				var c := Vector3(-1.4 + g * 1.4, t, 0.05)
				KS._bx(b, F, c + Vector3(0, 0.03, 0), Vector3(1.1, 0.05, 0.8), Color(0.35, 0.12, 0.1))
				KS._bx(b, F, c + Vector3(0, 0.06, 0), Vector3(1.0, 0.015, 0.7), Color(0.45, 0.62, 0.35))   # yaprak
				for k in 6:
					_item(b, F, c + Vector3(-0.3 + (k % 3) * 0.3, 0.07, -0.18 + (k / 3) * 0.32), food, Basis(Vector3.RIGHT, -PI * 0.5 if SF.info(food)[3] == "hand" else 0.0), 1.5)
		"mold":   # taiyaki kalıbı: menteşeli demir kalıp, açık; yanında dizili taiyakiler
			for s in [-1.0, 1.0]:
				KS._bx(b, F, Vector3(-0.6, t + 0.12 + (0.25 if s > 0 else 0.0), 0.05 + s * 0.28), Vector3(1.6, 0.1, 0.5), IRON, Basis(Vector3.RIGHT, -0.9 if s > 0 else 0.0))
			for k in 6:
				_item(b, F, Vector3(-1.2 + k * 0.24, t + 0.17, -0.2), food, Basis(Vector3.RIGHT, -PI * 0.5), 1.5)
				_item(b, F, Vector3(0.7 + (k % 3) * 0.3, t + 0.03 + (k / 3) * 0.05, 0.1 + (k / 3) * 0.05), food, Basis(Vector3.RIGHT, -PI * 0.5), 1.5)
		"pot":   # oden / kushikatsu: bölmeli kare kazan; çubuklar kenara yaslı
			var liq := Color(0.78, 0.6, 0.32) if food == "oden" else Color(0.85, 0.7, 0.3)
			KS._bx(b, F, Vector3(-0.3, t + 0.2, 0.05), Vector3(1.6, 0.4, 0.9), Color(0.55, 0.55, 0.56))
			KS._bx(b, F, Vector3(-0.3, t + 0.38, 0.05), Vector3(1.5, 0.02, 0.8), liq)
			for k in 3:
				KS._bx(b, F, Vector3(-0.8 + k * 0.5, t + 0.39, 0.05), Vector3(0.02, 0.06, 0.8), Color(0.6, 0.6, 0.62))
			for k in 9:
				_item(b, F, Vector3(-0.95 + k * 0.17, t + 0.32, -0.25 + (k % 2) * 0.12), food, Basis(Vector3.RIGHT, 0.6), 1.4)
			_jar_upright(b, F, Vector3(1.4, t, 0.1), food, rng)


static func _jar_upright(b, F: Transform3D, c: Vector3, food: String, rng: RandomNumberGenerator) -> void:
	KS._pr(b, F, "cyl", c + Vector3(0, 0.18, 0), Vector3(0.36, 0.36, 0.36), Color(0.5, 0.36, 0.24), 10)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		_item(b, F, c + Vector3(cos(a) * 0.08, 0.3, sin(a) * 0.08), food, Basis(Vector3.BACK, cos(a) * 0.15), 1.4)


# ---------------------------------------------------------------- el sanatı tezgâhı (satış yok): köyün kendi işi
static func _craft(b, F: Transform3D, vid: String, rng: RandomNumberGenerator) -> void:
	var t := 1.01
	match vid:
		"suna":   # kukla parçaları: arkada asılı tahta kollar / bacaklar, tezgâhta kukla başları
			KS._bx(b, F, Vector3(0, 2.2, -1.6), Vector3(4.2, 0.05, 0.05), Color(0.3, 0.22, 0.15))
			for k in 8:
				var x := -1.9 + k * 0.54
				KS._bx(b, F, Vector3(x, 2.1, -1.6), Vector3(0.01, 0.2, 0.01), Color(0.2, 0.15, 0.1))
				KS._pr(b, F, "cyl", Vector3(x, 1.7, -1.6), Vector3(0.08, 0.6, 0.08), Color(0.75, 0.6, 0.42), 6)
				KS._pr(b, F, "sphere", Vector3(x, 1.38, -1.6), Vector3(0.1, 0.1, 0.1), Color(0.65, 0.5, 0.35), 6)
			for k in 4:
				var c := Vector3(-1.5 + k * 1.0, t + 0.16, 0.05)
				KS._pr(b, F, "sphere", c, Vector3(0.3, 0.34, 0.28), Color(0.82, 0.7, 0.55), 10)
				for s in [-1.0, 1.0]:
					KS._pr(b, F, "sphere", c + Vector3(s * 0.07, 0.04, 0.13), Vector3(0.06, 0.04, 0.02), Color(0.1, 0.1, 0.1), 6)
				KS._bx(b, F, c + Vector3(0, -0.06, 0.135), Vector3(0.12, 0.02, 0.01), Color(0.55, 0.15, 0.15))
		"kiri":   # balık ağları + cam şamandıralar
			KS._bx(b, F, Vector3(0, 1.75, -1.62), Vector3(4.0, 1.4, 0.02), Color(0.45, 0.5, 0.45))
			for k in 9:
				KS._bx(b, F, Vector3(-1.9 + k * 0.475, 1.75, -1.6), Vector3(0.012, 1.4, 0.012), Color(0.3, 0.33, 0.3))
			for k in 6:
				KS._pr(b, F, "sphere", Vector3(-1.7 + k * 0.68, t + 0.17, 0.0 + (k % 2) * 0.2), Vector3(0.34, 0.34, 0.34), Color(0.4, 0.65, 0.7), 10)
				KS._pr(b, F, "torus", Vector3(-1.7 + k * 0.68, t + 0.17, 0.0 + (k % 2) * 0.2), Vector3(0.36, 0.2, 0.36), Color(0.55, 0.45, 0.3), 10)
		"kumo":   # demirhaneden bıçaklar: eğik rafta kılıçlar, tezgâhta kunai dizisi
			KS._bx(b, F, Vector3(0, 1.6, -1.5), Vector3(4.0, 1.0, 0.1), Color(0.3, 0.22, 0.15), Basis(Vector3.RIGHT, -0.25))
			for k in 6:
				var x := -1.6 + k * 0.64
				KS._bx(b, F, Vector3(x, 1.65, -1.42), Vector3(0.07, 0.95, 0.012), Color(0.82, 0.84, 0.86), Basis(Vector3.RIGHT, -0.25))
				KS._bx(b, F, Vector3(x, 1.12, -1.55), Vector3(0.2, 0.03, 0.06), Color(0.85, 0.7, 0.2))
				KS._bx(b, F, Vector3(x, 0.96, -1.6), Vector3(0.05, 0.3, 0.05), Color(0.15, 0.15, 0.2))
			for k in 10:
				var x := -1.8 + k * 0.4
				KS._bx(b, F, Vector3(x, t + 0.02, 0.2), Vector3(0.05, 0.015, 0.2), Color(0.3, 0.3, 0.32))
				KS._bx(b, F, Vector3(x, t + 0.02, -0.04), Vector3(0.025, 0.02, 0.12), Color(0.15, 0.12, 0.1))
				KS._pr(b, F, "torus", Vector3(x, t + 0.02, -0.13), Vector3(0.05, 0.3, 0.05), Color(0.3, 0.3, 0.32), 8)
		_:   # Iwa: taş oyma figürler ve küçük taş fenerler
			for k in 5:
				var c := Vector3(-1.6 + k * 0.8, t, 0.0)
				var h := rng.randf_range(0.3, 0.55)
				KS._pr(b, F, "cyl", c + Vector3(0, h * 0.5, 0), Vector3(0.24, h, 0.24), Color(0.55, 0.52, 0.48), 8)
				KS._pr(b, F, "sphere", c + Vector3(0, h + 0.08, 0), Vector3(0.22, 0.2, 0.22), Color(0.58, 0.55, 0.5), 8)
				KS._pr(b, F, "cone", c + Vector3(0, h + 0.25, 0), Vector3(0.3, 0.14, 0.3), Color(0.5, 0.47, 0.43), 6)
