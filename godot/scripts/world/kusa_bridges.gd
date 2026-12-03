class_name KusaBridges
extends RefCounted
## Çimen Ülkesi köprüleri (2026-12-02 kullanıcı: "Kannabi Köprüsü, Tenchi Köprüsü animedeki gibi"). Yarık araziyi Game._ravine_patch
## oyar; burada köprü + uçurum duvarı kayaları. Yerel çerçeve: n = yol yönü (köprü boyu), x = enine; güverte üstü y = 0.
##  Kannabi (ref refs/kusa/Kannabi_Bridge.PNG): beyaz kesme taş, tek büyük yarım kemer, kemer üstü dolu taş duvar (spandrel),
##    iki yanda pembe-kızıl tuğla korkuluk + başlık; ormanlık yarık.
##  Tenchi (ref refs/kusa/Tenchi_Bridge.png): kızıl-kahve kemerli güverte (ortası yüksek), koyu alt kiriş, alçak demir korkuluk,
##    üstte DÜZ yatay tırabzan çerçevesi: dikmeler kemerli güverteden düz üst kirişe iner, uçlarda çapraz gergiler; kayalık derin yarık.

static func build(parent: Node3D, rv: Dictionary) -> void:
	var c: Vector2 = rv["c"]
	var dir: Vector2 = rv["dir"]
	var yaw := rad_to_deg(atan2(dir.x, dir.y))
	var b = Builder.new(parent, c.x, c.y, float(rv["y"]), "Kopru_" + String(rv["id"]))
	b.view_dist = 3000.0
	var span: float = float(rv["hw"]) + 16.0
	if String(rv["id"]) == "kannabi_bridge":
		_kannabi(b, rv, yaw, span)
	else:
		_tenchi(b, rv, yaw, span)
	# uçurum kaya sütunları kaldırıldı (ref: kat kat toprak uçurum = arazinin kendi kaya katmanı boyaması)
	_ends(b, rv, yaw, span)
	b.finish()


## yerel (x enine, n boyuna) -> Builder yerel konumu (yaw döndürülmüş)
static func _p(x: float, y: float, n: float, yaw: float) -> Vector3:
	var o := Builder.rot(x, n, yaw)
	return Vector3(o.x, y, o.y)


## Kannabi: beyaz taş tek kemer
static func _kannabi(b: Builder, rv: Dictionary, yaw: float, span: float) -> void:
	var white := Color(0.88, 0.86, 0.8)
	var stone := Color(0.78, 0.76, 0.7)
	var brick := Color(0.72, 0.38, 0.42)
	var W := 8.0
	var hw: float = rv["hw"]
	# güverte: taş döşeme (iki uçta kenara oturur)
	var seg := 8
	for k in seg:
		var n0 := -span + 2.0 * span * k / seg
		var n1 := -span + 2.0 * span * (k + 1) / seg
		b.box(_p(0, -0.6, (n0 + n1) * 0.5, yaw), Vector3(W, 1.2, n1 - n0 + 0.05), white.darkened(0.04 if k % 2 else 0.0), yaw)
	# kemer: yarım elips; açıklık hw*2 - 4, yükseklik derinliğin ~%55'i
	var R: float = hw - 1.5
	var rise: float = float(rv["depth"]) * 0.8   # ref: kemer yarığın dibine yakın yerden yükselir
	var N := 18
	var arch_y := func(n: float) -> float:   # kemerin iç kenarı (güverte altına göre)
		var q := clampf(n / R, -1.0, 1.0)
		return -1.2 - (rise) * (1.0 - sqrt(1.0 - q * q))
	for k in N:
		var a0 := PI * k / N
		var a1 := PI * (k + 1) / N
		var p0 := Vector2(-cos(a0) * R, -1.2 - rise + sin(a0) * rise)
		var p1 := Vector2(-cos(a1) * R, -1.2 - rise + sin(a1) * rise)
		var mid := (p0 + p1) * 0.5
		var ln := p0.distance_to(p1)
		var pitch := rad_to_deg(atan2(p1.y - p0.y, p1.x - p0.x))
		b.box(_p(0, mid.y - 1.4, mid.x, yaw), Vector3(W - 0.2, 2.8, ln + 0.3), stone, yaw, true, Vector3(pitch, 0, 0))
	# spandrel: kemerle güverte arası dolu beyaz taş (dikey dilimler) + kemerin altında ayaklar yarık duvarına iner
	var sl := 3.0
	var n := -span + sl * 0.5
	while n < span:
		var top := -1.2
		var bot: float = arch_y.call(n) if absf(n) < R else -float(rv["depth"]) - 6.0
		if absf(n) >= R:
			bot = -float(rv["depth"]) * 0.7
		var hh := top - bot
		if hh > 0.3:
			b.box(_p(0, (top + bot) * 0.5, n, yaw), Vector3(W - 0.4, hh, sl + 0.05), white.darkened(0.03 * float(int(n / sl) % 2)), yaw)
		n += sl
	# tuğla korkuluk + başlık
	for sx in [-1.0, 1.0]:
		b.box(_p(sx * (W * 0.5 - 0.35), 0.55, 0, yaw), Vector3(0.7, 1.1, 2.0 * span), brick, yaw)
		b.box(_p(sx * (W * 0.5 - 0.35), 1.15, 0, yaw), Vector3(0.85, 0.16, 2.0 * span + 0.2), brick.lightened(0.12), yaw, false)
		var k := -span + 1.0
		while k < span:   # tuğla dizisi çizgileri
			b.box(_p(sx * (W * 0.5 - 0.35) + sx * 0.36, 0.55, k, yaw), Vector3(0.04, 1.0, 0.08), brick.darkened(0.25), yaw, false)
			k += 2.0


## Tenchi (ref: ep 39-41 kareleri _tmp/kusaref/gsheet0-1, 066 uzak çekim): çok geniş düz tabanlı yarığın üstünde uzun, ince, DÜZ ahşap
## köprü: tahta güverte (enine tahtalar, aralarında koyu derz), sık ahşap dikmeler, iki sıra ahşap korkuluk; altında taşıyıcı yok.
static func _tenchi(b: Builder, rv: Dictionary, yaw: float, span: float) -> void:
	var plank := Color(0.62, 0.5, 0.36)
	var dark := Color(0.36, 0.27, 0.19)
	var post := Color(0.48, 0.36, 0.25)
	var W := 4.4
	var seg := 24
	for k in seg:   # güverte (çarpışmalı parçalar)
		var n0 := -span + 2.0 * span * k / seg
		var n1 := -span + 2.0 * span * (k + 1) / seg
		b.box(_p(0, -0.15, (n0 + n1) * 0.5, yaw), Vector3(W, 0.3, n1 - n0 + 0.02), plank.darkened(0.04 if k % 2 else 0.0), yaw)
		b.box(_p(0, -0.55, (n0 + n1) * 0.5, yaw), Vector3(W - 0.6, 0.5, n1 - n0 + 0.02), dark, yaw, false)   # alt kiriş
	var n := -span
	while n < span:   # enine tahta derzleri
		b.box(_p(0, 0.005, n, yaw), Vector3(W - 0.1, 0.02, 0.05), dark, yaw, false)
		n += 0.55
	for sx in [-1.0, 1.0]:
		var x: float = sx * (W * 0.5 - 0.1)
		var q := -span
		while q <= span + 0.01:
			b.box(_p(x, 0.6, q, yaw), Vector3(0.16, 1.2, 0.16), post, yaw, false)
			q += 2.5
		b.box(_p(x, 1.15, 0, yaw), Vector3(0.12, 0.1, 2.0 * span), post.lightened(0.05), yaw)          # üst korkuluk (çarpışmalı)
		b.box(_p(x, 0.6, 0, yaw), Vector3(0.08, 0.08, 2.0 * span), post, yaw, false)                     # orta korkuluk


## Uçurum duvarları: yarık kenarı boyunca dik kaya blokları (dik arazi yüzü gergin dokulu görünmesin), köprü önü boş
static func _cliffs(b: Builder, rv: Dictionary, yaw: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(rv["id"]) + "_yar")
	var hw: float = rv["hw"]
	var L: float = float(rv["len"]) * 0.5 - 60.0
	var depth: float = rv["depth"]
	var col := Color(0.46, 0.4, 0.36) if String(rv["id"]) == "tenchi_bridge" else Color(0.5, 0.44, 0.34)
	var sd: float = rv["seed"]
	var t := -L
	while t < L:
		if absf(t) > 12.0:
			for sx in [-1.0, 1.0]:
				var edge: float = hw * (1.0 + 0.16 * sin(t * 0.031 + sd) + 0.08 * sin(t * 0.087 + sd * 2.0))
				var taper := 1.0 - smoothstep(L - 50.0, L + 60.0, absf(t))
				var h: float = depth * taper * rng.randf_range(0.75, 1.0)
				if h > 6.0:
					# kaya duvarın İÇİNDE: dibi yarık tabanında, tepesi kenar hizasında (kenarın üstüne dikilen sütunlar gibiydi)
					var d := rng.randf_range(10.0, 16.0)
					var oi := Builder.rot(-t, sx * (edge - d * 0.3), yaw)
					var oo := Builder.rot(-t, sx * (edge + 5.0), yaw)
					var by: float = Game.terrain_height(b.origin.x + oi.x, b.origin.z - oi.y) - b.origin.y
					var ty: float = Game.terrain_height(b.origin.x + oo.x, b.origin.z - oo.y) - b.origin.y
					var hh: float = ty - by - rng.randf_range(0.5, 2.5)
					if hh > 6.0:
						b.crag(Vector3(oi.x, by - 2.0, oi.y), d, hh + 2.0, col.darkened(rng.randf() * 0.15), 100 + int(rng.randi() % 16), true, rng.randf() * 360.0)
		t += rng.randf_range(10.0, 15.0)


## Köprü başları: kanji taş levha (神無毘橋 / 天地橋)
static func _ends(b: Builder, rv: Dictionary, yaw: float, span: float) -> void:
	var nm := "神無毘橋" if String(rv["id"]) == "kannabi_bridge" else "天地橋"
	for sn in [-1.0, 1.0]:
		var n: float = sn * (span + 3.0)
		var p := _p(5.5, 0, n, yaw)
		var gy: float = Game.terrain_height(b.origin.x + p.x, b.origin.z - p.z) - b.origin.y
		b.box(Vector3(p.x, gy + 1.4, p.z), Vector3(1.0, 2.8, 0.6), Color(0.6, 0.6, 0.56), yaw)
		var f := Builder.rot(0, -0.32 * sn, yaw)
		b.kanji(Vector3(p.x + f.x, gy + 1.6, p.z + f.y), "
".join(PackedStringArray(Array(nm.split("")).filter(func(ch): return ch != ""))), 0.5, Color(0.18, 0.17, 0.16), yaw + (180.0 if sn > 0.0 else 0.0))
