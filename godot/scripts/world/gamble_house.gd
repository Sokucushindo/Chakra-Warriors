extends RefCounted
## Kumarhane (bakuchi-ba / chōhan-ba, 2026-12-07; Discord önerisi herkoye.png): her köyde bir tane, içine girilir.
## Kanon: Tanzaku-gai (Ateş Ülkesi) kumar kasabası, Chōhan (丁半: tek-çift zar) kanonun kendi kumar oyunu.
## Oyun köyün ÜLKESİNDEN gelir (dünya verisi): her biri gerçek bir Japon kumar oyunu
##   Ateş / Kaplıca / Ot  -> Chō-han (iki zar kapalı kapta, bahis kap kapandıktan sonra)
##   Rüzgâr / Nehir       -> Chinchirorin (üç zar kâseye; el: 4-5-6, üçlü, çift+sayı, 1-2-3)
##   Su / Dalga / Şelale  -> Oicho-Kabu (kabufuda kartları 1-10, toplamın birler basamağı, 9 en iyi)
##   Şimşek / Ses / Yağmur -> Chobo-ichi (tek zar kapta, sayı tahmini)
##   Toprak / Don / Demir -> Tehonbiki (dağıtıcı bezin altında 1-6 arası bir kart seçer, sayı tahmini)
## Bina: köyün mimarisinde (fire / wind / water / lightning / earth) elle 3B dış cephe; iç mekân oyunun masasıyla.
## Yerleştirme köyün kendi ev denetiminden geçer (house_overlaps + area_free + footprint_on_road): duvar / yol içine girmez.

const SH = preload("res://scripts/world/konoha_b/shops.gd")

const GAME_OF := {"fire": "chohan", "hotwater": "chohan", "grass": "chohan",
	"wind": "chinchiro", "rivers": "chinchiro",
	"water": "oicho", "waves": "oicho", "waterfall": "oicho",
	"lightning": "chobo", "sound": "chobo", "rain": "chobo",
	"earth": "tehonbiki", "frost": "tehonbiki", "iron": "tehonbiki"}
const CULT_OF := {"chohan": "fire", "chinchiro": "wind", "oicho": "water", "chobo": "lightning", "tehonbiki": "earth"}
const KANJI := {"chohan": "丁半", "chinchiro": "賽", "oicho": "札", "chobo": "賽", "tehonbiki": "手本"}
const NAME := {"chohan": "Chō-han", "chinchiro": "Chinchirorin", "oicho": "Oicho-Kabu", "chobo": "Chobo-ichi", "tehonbiki": "Tehonbiki"}
const W := 16.0
const DP := 12.0


static func game_of(vid: String) -> String:
	var v: Dictionary = Game.village(vid)
	return String(GAME_OF.get(String(v.get("country", "")), ""))


static func label(vid: String) -> String:
	return "[F] Gir: Kumarhane — %s" % NAME.get(game_of(vid), "")


# ------------------------------------------------------------------ yerleştirme (büyük beş dışındaki köyler + Konoha dışı)
## _shop_row'dan: dükkânların ardından, kendi yönünde boş bir arsa arar (ev denetimi + yol + eğim). Bulamazsa kurmaz.
static func place(b: Builder, v: Dictionary, ga: float, d0: float, spread: float) -> void:
	var g := game_of(String(v["id"]))
	if g == "" or b.has_meta("gamble"):
		return
	b.set_meta("gamble", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v["id"]) + "_kumar")
	var hw := W * 0.5 + 0.6
	var hd := DP * 0.5 + 2.6   # önde kapı sundurması + basamak payı
	for k in 48:
		var ang := ga + 200.0 + float(k) * 37.0 + rng.randf_range(-8.0, 8.0)
		var dir := Vector2(sin(deg_to_rad(ang)), cos(deg_to_rad(ang)))
		var along := d0 + spread * (0.35 + float(k % 6) * 0.22)
		var q := dir * along
		var fd := -q.normalized()   # kapı köy merkezine (caddeye) bakar
		var yaw := rad_to_deg(atan2(-fd.x, -fd.y))
		var wq := b.w(Vector3(q.x, 0, q.y))
		if not b.area_free(Vector2(wq.x, wq.z), maxf(hw, hd) + 1.0):
			continue
		if b.house_overlaps(q.x, q.y, hw, hd, yaw) or b.footprint_on_road(q.x, q.y, W + 1.0, DP + 4.0, yaw, 4.0):
			continue
		if b.steep_at(q.x, q.y, 9.0, 2.5) or b._underwater(q.x, q.y, Game.terrain_height(wq.x, wq.z)):
			continue
		_build_at(b, q, fd, yaw, v, g)
		return
	print("KUMAR yer yok: ", v["id"])


## Kendi dükkân düzeni olan köyler (Kiri, Kumo, Iwa): _shop_row'un açı / uzaklık hesabıyla, köyün evleri dolmadan önce
static func place_auto(b: Builder, inner: float) -> void:
	var v: Dictionary = Game.village(b.key)
	if v.is_empty():
		return
	var gates: Array = v.get("gates", [])
	var r := float(v["r"])
	place(b, v, float(gates[0]) if not gates.is_empty() else 180.0, minf(inner + 14.0, r * 0.6), clampf(r * 0.12, 30.0, 140.0))


static func _build_at(b: Builder, q: Vector2, fd: Vector2, yaw: float, v: Dictionary, g: String) -> void:
	var go := b._ground_off(q.x, q.y, 9.0)
	var c := ctx(b, q.x, q.y, fd, W, DP, go.y)
	# eğimde: alçak yanda taş kaide toprağa iner
	SH._box(c, Vector3(0, 0.25 - (go.y - go.x) * 0.5, 0), Vector3(W + 0.6, 0.5 + (go.y - go.x) + 0.6, DP + 0.6), Color(0.55, 0.53, 0.5))
	SH._col(c, Vector3(0, 0.25 - (go.y - go.x) * 0.5, 0), Vector3(W + 0.6, 0.5 + (go.y - go.x) + 0.6, DP + 0.6))
	exterior(c, String(CULT_OF[g]), g)
	front_door(c, g)
	# ev kaydı: sonra gelen evler, bahçe, ağaç üstüne binmez
	b.last_house = {"w": W + 1.0, "d": DP + 3.0}
	b.last_floors = 2
	b._record_house(q.x, q.y, W + 1.0, DP + 3.0, yaw, go.y, "gamble")
	var door := q + fd * (DP * 0.5 + 1.6)
	var dw := b.w(Vector3(door.x, go.y, door.y))
	b.interact(Vector3(door.x, go.y, door.y), 3.0, "enter", label(String(v["id"])), {"room": "gamble", "alias": "gamble", "vid": v["id"], "out": dw})
	b.set_meta("gamble_at", dw)
	# kapı önü boş kalsın: sonradan gelen evler / kuleler (Kiri, Kumo, Iwa kendi yerleştiricileri) bu alanı dolu sayar (çarpışmasız kayıt)
	var fr := q + fd * (DP * 0.5 + 1.6 + 4.5)
	b.add_solid(b.w(Vector3(fr.x, go.y, fr.y)), 4.5, 4.5, 0.0)


## Yerel çerçeve: u sağ, y yukarı, f ön (kapı yönü). Godot dönüşü a = atan2(ön.x, ön.z); shops.gd yardımcılarıyla aynı sözlük
static func ctx(b: Builder, x: float, n: float, front: Vector2, w: float, d: float, base: float) -> Dictionary:
	var f3 := Vector3(front.x, 0, -front.y).normalized()
	var a := atan2(f3.x, f3.z)
	var wp := b.origin + Vector3(x, base, -n)
	return {"b": b, "T": Transform3D(Basis(Vector3.UP, a), wp), "yaw": rad_to_deg(a), "x": x, "n": n, "s": 1.0, "w": w, "d": d}


## Yerel nokta -> Builder yereli (dome / kanji gibi Builder çağrıları için)
static func _lp(c: Dictionary, p: Vector3) -> Vector3:
	var wp: Vector3 = (c.T as Transform3D) * p
	var b: Builder = c.b
	return Vector3(wp.x - b.origin.x, wp.y - b.origin.y - b.yoff, b.origin.z - wp.z)


static func _kanji(c: Dictionary, p: Vector3, text: String, size: float, col: Color, side := 0.0) -> void:
	(c.b as Builder).kanji(_lp(c, p), text, size, col, -float(c.yaw) - side)


## Büyük tahta zar (kumarhanenin evrensel işareti): beyaz kübe oyulmuş benekler, 1 kırmızı
static func big_die(c: Dictionary, p: Vector3, s: float, bas := Basis.IDENTITY) -> void:
	SH._box(c, p, Vector3(s, s, s), Color(0.95, 0.93, 0.88), bas)
	var pips := {Vector3(0, 0, 1): 1, Vector3(1, 0, 0): 3, Vector3(0, 1, 0): 5, Vector3(-1, 0, 0): 4, Vector3(0, -1, 0): 2, Vector3(0, 0, -1): 6}
	for nrm in pips:
		var n: int = pips[nrm]
		for o in pip_layout(n):
			var t: Vector3 = nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
			var bt: Vector3 = nrm.cross(t)
			var pp: Vector3 = p + bas * (nrm * s * 0.5 + (t * o.x + bt * o.y) * s * 0.28)
			var col := Color(0.75, 0.08, 0.08) if n == 1 else Color(0.08, 0.07, 0.07)
			var pr := s * (0.16 if n == 1 else 0.09)
			var mb := SH._m(c, pp, pr)
			mb.add_xf("sphere", Transform3D((c.T as Transform3D).basis * bas * Basis.from_scale(Vector3(pr, pr, pr) * 2.0 * (Vector3.ONE - nrm.abs() * 0.75)), SH._wp(c, pp)), col, 8)


static func pip_layout(n: int) -> Array:
	match n:
		1: return [Vector2.ZERO]
		2: return [Vector2(-1, -1), Vector2(1, 1)]
		3: return [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)]
		4: return [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
		5: return [Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)]
	return [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]


## Asılı kâğıt fener (chōchin): gövde + üst/alt ahşap halka + kaburgalar
static func chochin(c: Dictionary, p: Vector3, r: float, col: Color) -> void:
	var mb := SH._m(c, p, r * 2.0)
	var wb := (c.T as Transform3D).basis
	mb.add_xf("sphere", Transform3D(wb * Basis.from_scale(Vector3(r * 2.0, r * 2.6, r * 2.0)), SH._wp(c, p)), col, 10)
	for k in 3:
		var yy := (k - 1) * r * 0.75
		var rr := r * 2.02 * sqrt(maxf(0.05, 1.0 - pow(yy / (r * 1.3), 2.0)))
		mb.add_xf("cyl", Transform3D(wb * Basis.from_scale(Vector3(rr, 0.02, rr)), SH._wp(c, p + Vector3(0, yy, 0))), col.darkened(0.35), 10)
	for sy in [-1.0, 1.0]:
		mb.add_xf("cyl", Transform3D(wb * Basis.from_scale(Vector3(r * 0.9, 0.08, r * 0.9)), SH._wp(c, p + Vector3(0, sy * r * 1.3, 0))), Color(0.15, 0.1, 0.08), 10)
	SH._rod(c, p + Vector3(0, r * 1.35, 0), p + Vector3(0, r * 1.35 + 0.35, 0), 0.015, Color(0.15, 0.1, 0.08), 4)


# ------------------------------------------------------------------ dış cepheler
## Döndürür: duvar üstü yüksekliği
static func exterior(c: Dictionary, cult: String, g: String) -> float:
	match cult:
		"wind": return _ext_wind(c, g)
		"water": return _ext_water(c, g)
		"lightning": return _ext_lightning(c, g)
		"earth": return _ext_earth(c, g)
	return _ext_fire(c, g)


## Ateş: Edo kumar hanı (bakuchi-yado). Zemin katta koyu ahşap kōshi kafes cephe (içerisi görünmez, gece kâğıt arkası yanar),
## üst katta beyaz sıva + mushiko-mado çıta pencereler, siyah kiremit beşik çatı, saçak altında kırmızı chōchin dizisi,
## köşede dikey tahta tabela + tepesinde büyük zar.
static func _ext_fire(c: Dictionary, g: String, konoha := false) -> float:
	var w: float = c.w; var d: float = c.d
	var FH := SH.FH
	var H := 0.5 + FH * 2.0
	var wood := Color(0.24, 0.15, 0.1)
	var plaster := Color(0.94, 0.91, 0.84)
	SH._body(c, 0.5, 0.5 + FH, wood)
	SH._body(c, 0.5 + FH, H, plaster, 0.2)
	SH._band(c, 0.5 + FH, wood.darkened(0.1), 0.32)
	# kōshi kafes: kâğıt arka yüz + sık dikey çıtalar (kapı bölgesi boş)
	var fz := d * 0.5
	for side in [-1.0, 1.0]:
		var u0 := 2.3; var u1 := w * 0.5 - 0.4
		SH._box(c, Vector3(side * (u0 + u1) * 0.5, 0.5 + 1.55, fz + 0.03), Vector3(u1 - u0, 2.6, 0.04), MB.SHOJI_KEY)
		var nsl := int((u1 - u0) / 0.16)
		for k in nsl:
			var u := u0 + (k + 0.5) * (u1 - u0) / nsl
			SH._box(c, Vector3(side * u, 0.5 + 1.55, fz + 0.09), Vector3(0.07, 2.7, 0.07), wood.darkened(0.25))
		SH._box(c, Vector3(side * (u0 + u1) * 0.5, 0.5 + 2.95, fz + 0.1), Vector3(u1 - u0 + 0.2, 0.14, 0.12), wood)
		SH._box(c, Vector3(side * (u0 + u1) * 0.5, 0.62, fz + 0.1), Vector3(u1 - u0 + 0.2, 0.14, 0.12), wood)
	# üst kat: mushiko-mado (sıvaya gömülü çıtalı yatay pencereler)
	for k in 4:
		var u := -w * 0.36 + k * w * 0.24
		SH._box(c, Vector3(u, 0.5 + FH * 1.5, fz - 0.05), Vector3(2.4, 0.9, 0.3), Color(0.1, 0.08, 0.07))
		for s in 7:
			SH._box(c, Vector3(u - 1.05 + s * 0.35, 0.5 + FH * 1.5, fz + 0.06), Vector3(0.12, 0.92, 0.12), plaster.darkened(0.08))
	# zemin kat saçağı (hisashi): tabelanın üstünde, cephe boyunca
	var roof := Color(0.17, 0.18, 0.21)
	var hp := [Vector3(-w * 0.5 - 0.3, 5.75, fz - 0.05), Vector3(w * 0.5 + 0.3, 5.75, fz - 0.05), Vector3(w * 0.5 + 0.3, 5.25, fz + 1.4), Vector3(-w * 0.5 - 0.3, 5.25, fz + 1.4)]
	SH._plane(c, hp, roof, 0.18)
	SH._ribs(c, hp[0], hp[1], hp[3], hp[2], roof.lightened(0.15), 0.32)
	# saçak altında kırmızı chōchin dizisi (kapı tabelasının iki yanı)
	for side in [-1.0, 1.0]:
		for k in 3:
			chochin(c, Vector3(side * (3.6 + k * 1.7), 4.45, fz + 1.05), 0.32, Color(0.85, 0.12, 0.1))
	# beşik çatı (kiremit kaburgalı) + mahya uçlarında oni-gawara
	SH._gable(c, w, d, H, 3.2, 1.2, roof, plaster, true, roof.lightened(0.18))
	for su in [-1.0, 1.0]:
		SH._box(c, Vector3(su * (w * 0.5 + 0.85), H + 3.45, 0), Vector3(0.5, 0.7, 0.6), roof.darkened(0.2))
	# köşe tabelası: dikey tahta + kanji + tepede büyük zar (sağ ön köşe, cepheden 0.6 m önde)
	var su := w * 0.5 - 0.6
	SH._box(c, Vector3(su, 0.5 + 2.0, fz + 0.75), Vector3(0.2, 4.0, 0.2), wood)
	SH._box(c, Vector3(su - 0.5, 0.5 + 2.7, fz + 0.75), Vector3(0.9, 2.6, 0.12), Color(0.18, 0.12, 0.08))
	SH._box(c, Vector3(su - 0.5, 0.5 + 2.7, fz + 0.82), Vector3(0.75, 2.4, 0.04), Color(0.96, 0.93, 0.85))
	var kj: String = KANJI[g]
	for i in kj.length():
		_kanji(c, Vector3(su - 0.5, 0.5 + 3.4 - i * 0.95, fz + 0.86), kj.substr(i, 1), 0.7, Color(0.1, 0.08, 0.08))
	big_die(c, Vector3(su - 0.5, 0.5 + 4.45, fz + 0.75), 0.6, Basis.from_euler(Vector3(0.35, 0.6, 0.0)))
	SH._col(c, Vector3(su - 0.3, 0.5 + 2.2, fz + 0.75), Vector3(1.0, 4.4, 0.3))
	SH._back_sides(c, [2.4, 6.2], MB.SHOJI_KEY, wood)
	return H


## Rüzgâr: Suna kerpici. Yuvarlak köşeli kalın kum duvar, tepede dişli korkuluk + alçak kubbe, kemerli kapı, çizgili kumaş
## tente, pirinç fenerler, asılı halı, yarık pencereler.
static func _ext_wind(c: Dictionary, g: String) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 7.2
	var clay := Color(0.82, 0.68, 0.48)
	SH._body(c, 0.5, H, clay)
	SH._band(c, 3.9, clay.darkened(0.12), 0.35, 0.08)
	# dişli korkuluk
	var n := int(w / 1.4)
	for k in n:
		var u := -w * 0.5 + (k + 0.5) * w / n
		SH._box(c, Vector3(u, H + 0.4, d * 0.5 - 0.25), Vector3(0.8, 0.8, 0.5), clay.darkened(0.05))
		SH._box(c, Vector3(u, H + 0.4, -d * 0.5 + 0.25), Vector3(0.8, 0.8, 0.5), clay.darkened(0.05))
	for k in int(d / 1.4):
		var f := -d * 0.5 + (k + 0.5) * d / int(d / 1.4)
		for su in [-1.0, 1.0]:
			SH._box(c, Vector3(su * (w * 0.5 - 0.25), H + 0.4, f), Vector3(0.5, 0.8, 0.8), clay.darkened(0.05))
	(c.b as Builder).dome(_lp(c, Vector3(-1.5, H, -0.5)), 7.5, 3.2, clay.lightened(0.06), 20)
	(c.b as Builder).cyl(_lp(c, Vector3(-1.5, H + 3.3, -0.5)), 0.5, 0.9, Color(0.7, 0.55, 0.25), false, 8)
	# kemerli kapı çerçevesi (kalın kerpiç kemer)
	var fz := d * 0.5
	for su in [-1.0, 1.0]:
		SH._box(c, Vector3(su * 2.0, 0.5 + 1.7, fz + 0.3), Vector3(0.7, 3.4, 0.6), clay.darkened(0.08))
	for k in 7:
		var a := PI * float(k) / 6.0
		SH._box(c, Vector3(cos(a) * 2.0, 0.5 + 3.4 + sin(a) * 1.0, fz + 0.3), Vector3(0.75, 0.5, 0.6), clay.darkened(0.08), Basis(Vector3.BACK, a - PI * 0.5))
	# çizgili tente (kırmızı / krem şeritler)
	for k in 10:
		var u := -w * 0.45 + (k + 0.5) * w * 0.9 / 10.0
		if absf(u) < 2.6:
			continue
		var col := Color(0.72, 0.18, 0.12) if k % 2 == 0 else Color(0.95, 0.9, 0.78)
		SH._plane(c, [Vector3(u - w * 0.045, 3.6, fz), Vector3(u + w * 0.045, 3.6, fz), Vector3(u + w * 0.045, 3.0, fz + 1.6), Vector3(u - w * 0.045, 3.0, fz + 1.6)], col, 0.08, false)
	# yarık pencereler + asılı halı
	for su in [-1.0, 1.0]:
		for k in 2:
			SH._box(c, Vector3(su * (4.0 + k * 2.4), 5.4, fz + 0.02), Vector3(0.5, 1.6, 0.08), Color(0.12, 0.08, 0.05))
	SH._box(c, Vector3(-w * 0.5 + 2.8, 4.9, fz + 0.06), Vector3(2.2, 2.4, 0.05), Color(0.55, 0.12, 0.15))
	SH._box(c, Vector3(-w * 0.5 + 2.8, 4.9, fz + 0.09), Vector3(1.6, 1.8, 0.03), Color(0.85, 0.65, 0.3))
	for su in [-1.0, 1.0]:   # pirinç fenerler
		var lp := Vector3(su * 2.9, 3.1, fz + 0.5)
		SH._rod(c, lp + Vector3(0, 0.5, -0.4), lp + Vector3(0, 0.5, 0), 0.03, Color(0.6, 0.45, 0.2))
		var mb := SH._m(c, lp, 0.6)
		mb.add_xf("cyl", Transform3D((c.T as Transform3D).basis * Basis.from_scale(Vector3(0.4, 0.55, 0.4)), SH._wp(c, lp)), Color(0.98, 0.8, 0.45), 6)
		mb.add_xf("cone", Transform3D((c.T as Transform3D).basis * Basis.from_scale(Vector3(0.5, 0.3, 0.5)), SH._wp(c, lp + Vector3(0, 0.42, 0))), Color(0.6, 0.45, 0.2), 6)
	# kapı üstü tabela + zar
	SH._box(c, Vector3(0, 5.0, fz + 0.12), Vector3(3.4, 1.2, 0.15), Color(0.35, 0.22, 0.12))
	_kanji(c, Vector3(0, 5.0, fz + 0.22), KANJI[g], 0.8, Color(0.95, 0.85, 0.55))
	big_die(c, Vector3(w * 0.5 - 1.2, H + 1.2, fz - 0.6), 0.9, Basis.from_euler(Vector3(0.3, 0.7, 0.2)))
	return H


## Su: Kiri iskele kumarhanesi. Kısa kazıklar üstünde koyu ahşap salon, önde engawa güverte + korkuluk, şoji sürgü cephe,
## derin kırma çatı (gri-mavi), mavi-beyaz fenerler, yanlarda su fıçıları.
static func _ext_water(c: Dictionary, g: String) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 6.4
	var wood := Color(0.27, 0.24, 0.22)
	var deck := Color(0.45, 0.38, 0.3)
	# kazıklar (kaide altında görünen) + yükseltilmiş taban
	for su in [-1.0, -0.33, 0.33, 1.0]:
		for sf in [-1.0, 0.0, 1.0]:
			SH._rod(c, Vector3(su * (w * 0.5 - 0.4), -0.6, sf * (d * 0.5 - 0.4)), Vector3(su * (w * 0.5 - 0.4), 1.2, sf * (d * 0.5 - 0.4)), 0.22, wood.darkened(0.3))
	SH._box(c, Vector3(0, 1.1, 0), Vector3(w, 0.3, d), deck)
	SH._col(c, Vector3(0, 0.6, 0), Vector3(w, 1.3, d))
	SH._body(c, 1.25, H, wood)
	# engawa güverte (önde 2 m) + korkuluk + basamaklar
	var fz := d * 0.5
	SH._box(c, Vector3(0, 1.1, fz + 1.0), Vector3(w, 0.25, 2.0), deck)
	SH._col(c, Vector3(0, 0.6, fz + 1.0), Vector3(w, 1.25, 2.0))
	for k in 3:
		SH._box(c, Vector3(0, 0.25 + k * 0.33, fz + 2.6 - k * 0.35), Vector3(3.2, 0.2, 0.45), deck.darkened(0.1))
		SH._col(c, Vector3(0, 0.25 + k * 0.33, fz + 2.6 - k * 0.35), Vector3(3.2, 0.2, 0.45))
	for su in [-1.0, 1.0]:
		SH._box(c, Vector3(su * (w * 0.25 + 1.0), 1.75, fz + 1.95), Vector3(w * 0.5 - 2.0, 0.1, 0.1), wood)
		for k in 6:
			SH._box(c, Vector3(su * (2.2 + k * (w * 0.5 - 2.6) / 5.0), 1.5, fz + 1.95), Vector3(0.1, 0.8, 0.1), wood)
		SH._col(c, Vector3(su * (w * 0.25 + 1.0), 1.6, fz + 1.95), Vector3(w * 0.5 - 2.0, 1.0, 0.15))
	# şoji sürgü cephe (kapı ortada açık)
	for k in 8:
		var u := -w * 0.5 + (k + 0.5) * w / 8.0
		if absf(u) < 2.0:
			continue
		SH._box(c, Vector3(u, 3.0, fz + 0.04), Vector3(w / 8.0 - 0.15, 3.2, 0.05), MB.SHOJI_KEY)
		for s in 3:
			SH._box(c, Vector3(u, 1.9 + s * 1.1, fz + 0.08), Vector3(w / 8.0 - 0.15, 0.05, 0.04), wood)
		SH._box(c, Vector3(u + w / 16.0, 3.0, fz + 0.08), Vector3(0.1, 3.3, 0.08), wood)
	var roof := Color(0.3, 0.36, 0.42)
	SH._hip(c, w, d + 2.0, H, 3.4, 1.4, roof, roof.lightened(0.15))
	for su in [-1.0, 1.0]:   # mavi-beyaz fenerler + fıçılar
		chochin(c, Vector3(su * 2.6, 4.5, fz + 1.6), 0.3, Color(0.82, 0.88, 0.95))
		(c.b as Builder).cyl(_lp(c, Vector3(su * (w * 0.5 + 0.8), 0.5, fz - 1.0)), 1.0, 1.1, Color(0.4, 0.3, 0.2), true, 10)
	SH._box(c, Vector3(0, 5.1, fz + 0.12), Vector3(3.6, 1.0, 0.12), Color(0.2, 0.25, 0.3))
	_kanji(c, Vector3(0, 5.1, fz + 0.2), KANJI[g], 0.75, Color(0.92, 0.95, 1.0))
	return H


## Şimşek: Kumo beyaz sıva iki kademeli yuvarlak köşeli blok, düz çatıda boru / depo, altın şerit, kapıda kızıl perde,
## cephede büyük dikey kızıl bayrak.
static func _ext_lightning(c: Dictionary, g: String) -> float:
	var w: float = c.w; var d: float = c.d
	var white := Color(0.9, 0.9, 0.88)
	var H := 4.6
	SH._body(c, 0.5, H, white)
	var c2 := c.duplicate()
	c2["w"] = w * 0.7; c2["d"] = d * 0.7
	SH._body(c2, H, H + 3.4, white.darkened(0.05))
	SH._box(c, Vector3(0, H + 0.1, 0), Vector3(w + 0.3, 0.3, d + 0.3), Color(0.82, 0.68, 0.3))
	SH._box(c, Vector3(0, H + 3.5, 0), Vector3(w * 0.7 + 0.3, 0.25, d * 0.7 + 0.3), Color(0.82, 0.68, 0.3))
	SH._tank(c, Vector3(w * 0.22, H + 3.6, -d * 0.15), 1.0, 1.6)
	SH._rod(c, Vector3(-w * 0.3, H + 3.6, 0), Vector3(-w * 0.3, H + 5.0, 0), 0.12, SH.PIPE)
	var fz := d * 0.5
	for k in 4:   # yuvarlak pencereler
		var u := -w * 0.36 + k * w * 0.24
		if absf(u) < 2.2:
			continue
		var mb := SH._m(c, Vector3(u, 2.8, fz), 1.4)
		var xb := (c.T as Transform3D).basis * Basis(Vector3.RIGHT, PI * 0.5)
		mb.add_xf("cyl", Transform3D(xb * Basis.from_scale(Vector3(1.3, 0.12, 1.3)), SH._wp(c, Vector3(u, 2.8, fz + 0.02))), Color(0.3, 0.3, 0.32), 14)
		mb.add_xf("cyl", Transform3D(xb * Basis.from_scale(Vector3(1.05, 0.12, 1.05)), SH._wp(c, Vector3(u, 2.8, fz + 0.06))), MB.WIN_KEY, 14)
	# kızıl dikey bayrak + kanji
	SH._box(c, Vector3(-w * 0.5 + 1.0, 3.6, fz + 0.15), Vector3(1.3, 5.0, 0.05), Color(0.75, 0.12, 0.12))
	var kj: String = KANJI[g]
	for i in kj.length():
		_kanji(c, Vector3(-w * 0.5 + 1.0, 4.8 - i * 1.1, fz + 0.2), kj.substr(i, 1), 0.85, Color(0.98, 0.9, 0.6))
	SH._box(c, Vector3(0, 3.9, fz + 0.12), Vector3(4.0, 0.9, 0.12), Color(0.82, 0.68, 0.3))
	_kanji(c, Vector3(0, 3.9, fz + 0.2), "博打", 0.6, Color(0.2, 0.08, 0.06))
	for k in 4:   # kapı kızıl perdesi (noren)
		SH._box(c, Vector3(-1.2 + k * 0.8, 2.75, fz + 0.3), Vector3(0.75, 1.1, 0.04), Color(0.7, 0.1, 0.1))
	big_die(c, Vector3(w * 0.3, H + 4.2, d * 0.2), 1.0, Basis.from_euler(Vector3(0.4, 0.3, 0.1)))
	return H + 3.4


## Toprak: Iwa taş salon. Kaba taş blok duvarlar (sıra sıra), kalın ahşap lento kirişleri, iki kademeli taş çatı,
## kızıl kumaş bayraklar, taş fenerler.
static func _ext_earth(c: Dictionary, g: String) -> float:
	var w: float = c.w; var d: float = c.d
	var stone := Color(0.52, 0.48, 0.44)
	var H := 6.0
	SH._body(c, 0.5, H, stone)
	var fz := d * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = int(float(c.x) * 13.0 + float(c.n))
	for row in 6:   # taş blok sıraları (cephe)
		var y := 0.9 + row * 0.9
		var u := -w * 0.5 + (0.7 if row % 2 else 0.0)
		while u < w * 0.5:
			var bw := rng.randf_range(1.1, 1.9)
			var cu := u + bw * 0.5
			if not (absf(cu) < 2.3 and y < 4.0):
				SH._box(c, Vector3(clampf(cu, -w * 0.5 + bw * 0.5, w * 0.5 - bw * 0.5), y, fz + 0.06), Vector3(bw - 0.08, 0.82, 0.14), stone.darkened(rng.randf_range(-0.08, 0.12)))
			u += bw
	SH._box(c, Vector3(0, 4.1, fz + 0.2), Vector3(5.2, 0.5, 0.45), Color(0.3, 0.2, 0.12))   # kapı lentosu
	for su in [-1.0, 1.0]:
		SH._box(c, Vector3(su * 2.3, 2.3, fz + 0.2), Vector3(0.5, 3.6, 0.45), Color(0.3, 0.2, 0.12))
	# iki kademeli taş çatı
	SH._box(c, Vector3(0, H + 0.3, 0), Vector3(w + 1.4, 0.6, d + 1.4), stone.darkened(0.15))
	SH._box(c, Vector3(0, H + 1.2, 0), Vector3(w * 0.7, 1.2, d * 0.7), stone.darkened(0.05))
	SH._box(c, Vector3(0, H + 2.0, 0), Vector3(w * 0.7 + 1.0, 0.4, d * 0.7 + 1.0), stone.darkened(0.15))
	SH._col(c, Vector3(0, H + 1.2, 0), Vector3(w * 0.7, 1.2, d * 0.7))
	# kızıl bayraklar + taş fenerler
	for su in [-1.0, 1.0]:
		SH._box(c, Vector3(su * 4.6, 3.3, fz + 0.12), Vector3(1.4, 4.0, 0.05), Color(0.62, 0.14, 0.1))
		_kanji(c, Vector3(su * 4.6, 4.3, fz + 0.17), KANJI[g].substr(0 if su < 0 else 1, 1), 0.85, Color(0.95, 0.88, 0.7))
		var lp := Vector3(su * 3.4, 0.5, fz + 1.6)
		(c.b as Builder).cyl(_lp(c, lp + Vector3(0, 0.5, 0)), 0.4, 1.0, stone, true, 8)
		SH._box(c, lp + Vector3(0, 1.3, 0), Vector3(0.75, 0.6, 0.75), stone.lightened(0.05))
		SH._box(c, lp + Vector3(0, 1.3, 0.38), Vector3(0.35, 0.3, 0.02), Color(1.0, 0.75, 0.4))
		SH._box(c, lp + Vector3(0, 1.75, 0), Vector3(1.1, 0.25, 1.1), stone.darkened(0.1))
	big_die(c, Vector3(0, H + 2.7, 0), 1.1, Basis.from_euler(Vector3(0.25, 0.6, 0.15)))
	return H + 2.2


## Kapı: ahşap kasa + karanlık iç + noren (köy dışı; Konoha'da shop_front kapıyı kurar)
static func front_door(c: Dictionary, g: String) -> void:
	var fz: float = float(c.d) * 0.5
	var y0 := 1.35 if CULT_OF[g] == "water" else 0.5
	var col: Color = {"fire": Color(0.15, 0.15, 0.3), "wind": Color(0.6, 0.18, 0.12), "water": Color(0.2, 0.3, 0.4), "lightning": Color(0.7, 0.1, 0.1), "earth": Color(0.55, 0.15, 0.1)}[CULT_OF[g]]
	SH._box(c, Vector3(0, y0 + 1.5, fz + 0.04), Vector3(2.6, 3.0, 0.06), Color(0.06, 0.05, 0.05))
	for su in [-1.0, 1.0]:
		SH._box(c, Vector3(su * 1.42, y0 + 1.5, fz + 0.12), Vector3(0.22, 3.0, 0.2), Color(0.3, 0.2, 0.12))
	SH._box(c, Vector3(0, y0 + 3.1, fz + 0.12), Vector3(3.1, 0.24, 0.22), Color(0.3, 0.2, 0.12))
	if CULT_OF[g] != "lightning":
		for k in 3:
			SH._box(c, Vector3(-0.85 + k * 0.85, y0 + 2.45, fz + 0.3), Vector3(0.8, 1.0, 0.04), col)
		_kanji(c, Vector3(0, y0 + 2.5, fz + 0.34), KANJI[g].substr(0, 1), 0.55, Color(0.97, 0.94, 0.88))


# ------------------------------------------------------------------ iç mekân
## Interiors._build("gamble") çağırır. I: Interiors. Oda: kapı d=0, içeri +d. Masa merkezi TABLE_D.
const TABLE_D := 5.6
static func interior(I, vid: String) -> void:
	var g := game_of(vid)
	if g == "":
		g = "chohan"
	var cult: String = CULT_OF[g]
	var Wr := 12.0; var D := 11.0; var H := 3.5
	var wall: Color = {"fire": Color(0.5, 0.34, 0.2), "wind": Color(0.8, 0.66, 0.46), "water": Color(0.32, 0.3, 0.3), "lightning": Color(0.88, 0.88, 0.86), "earth": Color(0.5, 0.46, 0.42)}[cult]
	var floor_c: Color = {"fire": Color(0.42, 0.28, 0.16), "wind": Color(0.66, 0.52, 0.36), "water": Color(0.36, 0.3, 0.25), "lightning": Color(0.5, 0.42, 0.34), "earth": Color(0.4, 0.36, 0.32)}[cult]
	I.shell(Wr, D, H, wall, floor_c, false)
	_room_decor(I, cult, Wr, D, H, g)
	var T := TABLE_D
	match g:
		"chohan", "chobo":
			I.tatami(-2.4, T - 1.9, 6, 2)
			# bon-goza: tatamiye serili uzun beyaz bez (zarın düştüğü yer)
			I.bx(0, 0.065, T, 4.2, 0.02, 1.3, Color(0.97, 0.96, 0.93))
			I.bx(0, 0.07, T - 0.66, 4.3, 0.025, 0.04, Color(0.2, 0.15, 0.12))
			I.bx(0, 0.07, T + 0.66, 4.3, 0.025, 0.04, Color(0.2, 0.15, 0.12))
			if g == "chobo":   # Chobo-ichi: bezde 1..6 sayı kareleri (bahis tahtası)
				for k in 6:
					I.bx(-1.75 + k * 0.7, 0.08, T - 0.42, 0.55, 0.01, 0.3, Color(0.85, 0.8, 0.7))
					var lb := Label3D.new()
					lb.text = "一二三四五六".substr(k, 1)
					lb.font_size = 64
					lb.pixel_size = 0.004
					lb.modulate = Color(0.1, 0.08, 0.08)
					lb.outline_size = 0
					lb.rotation_degrees = Vector3(-90, 180, 0)
					I.room.add_child(lb)
					lb.global_position = I.L(-1.75 + k * 0.7, 0.095, T - 0.42)
		"chinchiro":
			# alçak yuvarlak masa (halı üstünde) — kâse masanın ortasında
			I.bx(0, 0.02, T, 5.0, 0.03, 3.6, Color(0.55, 0.15, 0.15))
			I.bx(0, 0.025, T, 4.6, 0.03, 3.2, Color(0.85, 0.65, 0.3))
			I.cy(0, 0.32, T, 2.2, 0.08, Color(0.42, 0.28, 0.16), 24)
			I.cy(0, 0.15, T, 0.4, 0.3, Color(0.35, 0.22, 0.12), 10)
			I.solid(0, 0.18, T, 1.4, 0.36, 1.4)
		"oicho", "tehonbiki":
			# alçak dikdörtgen kart masası + yeşil keçe
			var tc := Color(0.3, 0.2, 0.13) if g == "oicho" else Color(0.36, 0.26, 0.18)
			I.bx(0, 0.34, T, 2.8, 0.08, 1.5, tc)
			I.bx(0, 0.385, T, 2.6, 0.01, 1.3, Color(0.15, 0.32, 0.22) if g == "oicho" else Color(0.92, 0.9, 0.84))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					I.bx(sx * 1.25, 0.15, T + sz * 0.6, 0.12, 0.3, 0.12, tc.darkened(0.2))
			I.solid(0, 0.19, T, 2.8, 0.38, 1.5)
	# oyuncunun yeri (kapı tarafı) + dağıtıcı karşıda; köşede ev sahibi (oyabun), kapıda iki fedai (yōjinbō)
	I.cushion(0, T - 1.15, Color(0.45, 0.12, 0.12))
	I.cushion(0, T + 1.15, Color(0.2, 0.2, 0.3))
	I.act(0, T - 1.6, 1.6, "gamble", "[F] Masaya otur — %s" % NAME[g], {"vid": vid, "game": g})
	# masadaki öbür kumarbazlar (yerde oturan köylüler / rōnin): masanın iki yanında
	var seats := [[-1.9, T - 1.0, 180.0], [1.9, T - 1.0, 180.0], [-1.9, T + 1.0, 0.0], [1.9, T + 1.0, 0.0], [-2.9, T, 90.0], [2.9, T, -90.0]]   # yüz masaya (0 = kapıya doğru)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(vid + str(int(Aging.clock() / 3600.0)))
	var gl := ["Bu sefer çift gelecek, hissediyorum.", "Kesem boşaldı ama gece daha uzun.", "Zar yalan söylemez, insan söyler.", "Bir kez daha... son kez.", "Dağıtıcının eli bugün sıcak.", "Kazandığını cebine koy, çık git; burada para durmaz."]
	for s in seats:
		if rng.randf() < 0.75:
			I.cushion(s[0], s[1], Color(0.35, 0.3, 0.25))
			I.person("sitter", s[0], s[1], s[2], "Bakuto (Kumarbaz)", [gl[rng.randi() % gl.size()]], {"floor_sit": true, "gamble_seat": true, "look_extra": _gambler_look(rng)})
	I.person("sitter", 0, T + 1.15, 0.0, {"chohan": "Tsubofuri (Zarcı)", "chobo": "Tsubofuri (Zarcı)", "chinchiro": "Oya (Kâseci)", "oicho": "Oya (Kartçı)", "tehonbiki": "Oya (Kartçı)"}[g], ["Bahisler, bahisler... Ortaya koyun."], {"floor_sit": true, "gamble_dealer": true, "look_extra": {"age": "adult", "top_style": "uzun", "top": Color(0.12, 0.12, 0.16), "top2": Color(0.9, 0.9, 0.88), "pants": Color(0.12, 0.12, 0.16), "hair": Color(0.1, 0.08, 0.06), "hair_style": "kısa", "beard": false}})
	I.person("keeper", -Wr * 0.5 + 1.4, D - 1.4, 135.0, "Oyabun (Ev Sahibi)", ["Benim evimde kural tek: kaybeden susar, kazanan payını bırakır.", "Masaya otur, ya da kapıdan çık."], {"gamble_boss": true, "look_extra": {"age": "adult", "top_style": "uzun", "top": Color(0.35, 0.1, 0.12), "top2": Color(0.15, 0.1, 0.1), "pants": Color(0.15, 0.1, 0.1), "hair": Color(0.55, 0.55, 0.57), "beard": true, "face_mark": "burun yarası"}})
	var gk := {"age": "adult", "top_style": "uzun", "top": Color(0.1, 0.1, 0.1), "top2": Color(0.1, 0.1, 0.1), "pants": Color(0.12, 0.12, 0.12), "hair_style": "kel", "beard": true, "face_mark": "yanak çizgisi"}
	I.person("keeper", -2.2, 1.0, 180.0, "Yōjinbō (Fedai)", ["Sorun çıkarma.", "Oyabun'un evinde kavga olmaz."], {"gamble_guard": true, "look_extra": gk})
	I.person("keeper", 2.2, 1.0, 180.0, "Yōjinbō (Fedai)", ["Kapıyı ben tutarım.", "..."], {"gamble_guard": true, "look_extra": gk})


static func _gambler_look(rng: RandomNumberGenerator) -> Dictionary:
	var tops := [Color(0.22, 0.24, 0.3), Color(0.35, 0.28, 0.2), Color(0.3, 0.18, 0.16), Color(0.25, 0.3, 0.25), Color(0.45, 0.4, 0.35)]
	var t: Color = tops[rng.randi() % tops.size()]
	return {"age": "adult", "top_style": "uzun", "top": t, "top2": t.darkened(0.2), "pants": t.darkened(0.3), "gender": "m" if rng.randf() < 0.8 else "f",
		"hair": [Color(0.1, 0.08, 0.06), Color(0.3, 0.2, 0.12), Color(0.5, 0.5, 0.52)][rng.randi() % 3], "beard": rng.randf() < 0.4}


## Duvar süsü: kamidana rafı, isim tahtası (fuda), kâğıt fenerler, kültürün ışığı
static func _room_decor(I, cult: String, Wr: float, D: float, H: float, g: String) -> void:
	var wood := Color(0.3, 0.2, 0.12)
	# arka duvarda kamidana (küçük ev tapınağı rafı) + şans tılsımları
	I.bx(0, 2.5, D - 0.2, 1.8, 0.08, 0.35, wood)
	I.bx(0, 2.75, D - 0.25, 0.7, 0.45, 0.25, Color(0.85, 0.75, 0.55))
	I.bx(0, 3.02, D - 0.25, 0.9, 0.08, 0.35, wood.darkened(0.2))
	for sx in [-0.6, 0.6]:
		I.cy(sx, 2.62, D - 0.25, 0.1, 0.16, Color(0.95, 0.95, 0.9), 8)
	# fuda tahtası (ahşap isim levhaları dizisi: bahisçilerin adları)
	I.bx(Wr * 0.5 - 0.08, 2.0, D * 0.55, 0.06, 1.2, 3.2, wood)
	for k in 10:
		I.bx(Wr * 0.5 - 0.13, 2.0, D * 0.55 - 1.4 + k * 0.31, 0.03, 0.9, 0.22, Color(0.9, 0.84, 0.68))
	# masanın üstünde alçak sarkan fener (yüzleri aydınlatır), köşelerde kâğıt fenerler
	var lc: Color = {"fire": Color(1.0, 0.55, 0.35), "wind": Color(1.0, 0.75, 0.45), "water": Color(0.75, 0.85, 1.0), "lightning": Color(1.0, 0.88, 0.6), "earth": Color(1.0, 0.6, 0.35)}[cult]
	I.paper_lantern(0, H - 1.1, TABLE_D, lc)
	I.lamp(0, H - 1.3, TABLE_D, lc, 1.8, 8.0)
	for sx in [-1.0, 1.0]:
		I.paper_lantern(sx * (Wr * 0.5 - 0.8), H - 0.7, 1.6, lc)
		I.paper_lantern(sx * (Wr * 0.5 - 0.8), H - 0.7, D - 1.6, lc)
	I.lamp(0, H - 0.4, 2.0, Color(1.0, 0.8, 0.55), 0.9, 9.0)
	match cult:
		"wind":   # duvarda halılar
			for sx in [-1.0, 1.0]:
				I.bx(sx * (Wr * 0.5 - 0.06), 1.8, D * 0.3, 0.04, 2.0, 2.4, Color(0.6, 0.15, 0.15))
				I.bx(sx * (Wr * 0.5 - 0.09), 1.8, D * 0.3, 0.03, 1.6, 2.0, Color(0.85, 0.65, 0.3))
		"water":   # şoji paneller + bambu
			for k in 4:
				I.bx(-Wr * 0.5 + 0.06, 1.6, 1.5 + k * 2.2, 0.04, 2.6, 1.9, MB.SHOJI_KEY)
		"lightning":   # kızıl duvar bayrağı
			I.bx(-Wr * 0.5 + 0.06, 2.0, D * 0.5, 0.04, 2.4, 1.2, Color(0.72, 0.1, 0.1))
		"earth":   # taş sütunlar
			for sx in [-1.0, 1.0]:
				I.bx(sx * (Wr * 0.5 - 0.4), H * 0.5, D * 0.5, 0.6, H, 0.6, Color(0.42, 0.38, 0.34), true)
		_:   # ateş: koyu ahşap panel kuşağı + çizgili duvar
			for sx in [-1.0, 1.0]:
				I.bx(sx * (Wr * 0.5 - 0.06), 0.6, D * 0.5, 0.04, 1.2, D - 0.4, wood)
