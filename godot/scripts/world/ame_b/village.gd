extends RefCounted
## Amegakure — baştan elle 3B köy (2026-12-05 gece). BuildSites.ame buraya yönlenir (OLDB=1 eski köy).
## Kaynak: naruto.fandom Amegakure.png (yağmur altında kuleler), Pain's Tower.png (kulenin tepesi), Team 25 / Kakashi / yetimler
## kareleri (_tmp/ameref/sheet.jpg). Ortak tasarım:
##  - kuleler düz kutu değil: basamaklı katlı çekirdek, cephelerin boyunca DİKEY BORU DEMETLERİ (org borusu gibi; üstte dirsekle
##    duvara girer, kelepçe bilezikleri), aralarında dar pencere yarıkları, kat saçakları; tepede ince iğneler + anten çubukları.
##  - renk yeşilimsi pas (bakır pası) + ıslak beton grisi; boru kuşakları daha açık yeşil.
##  - Pain kulesi (köyün kalbi): en yüksek, tepeye doğru daralan katlar, iki yanında dev boynuzlu iblis başı (sağdaki dilini çıkarır,
##    pençesiyle kuleyi kavrar).
##  - sokak katı: kule diplerinde sıcak ışıklı dükkânlar, neon tabelalar (ep 129), kuleler arası boru köprüler.
## Oyun noktaları (Ame kulesi kapısı 0,-36; akademi / hastane / antrenman alanları; dükkânlar; oyuncu evi) eski köydeki gibi.

const PIPE := Color(0.4, 0.5, 0.46)
const PIPE_L := Color(0.5, 0.6, 0.55)
const CORE := Color(0.36, 0.39, 0.4)
const CORE_D := Color(0.27, 0.3, 0.31)
const SLIT := Color(0.06, 0.07, 0.08)
const LIT := Color(0.95, 0.8, 0.45)
const DEMON := Color(0.42, 0.33, 0.42)
const DEMON_D := Color(0.3, 0.23, 0.31)


static func build(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Ame")
	b.view_dist = 6000.0
	var rng = BuildSites._rng(6)
	var r = float(v["r"])
	LazyFx.g("VillageStyles").water(b, Vector3(0, 0.45, 0), Vector2(r * 1.85, r * 1.85), 0.0, Color(0.12, 0.15, 0.17, 0.9))   # koyu ıslak sokak / göl suyu
	_pain_tower(b)
	LazyFx.g("KageHall").door(b, 0.0, -36.0, 0.0, "ame", "[F] Gir: Ame Kulesi (görevler, köy yönetimi)", 7.0)
	await BuildSites._yield()
	if not is_instance_valid(b.root):
		return
	var ame_clear: Array = BuildSites._site_clear(v)
	var tw := []
	var tries := 0
	while tw.size() < 30 and tries < 400:
		tries += 1
		var a = rng.randf() * TAU
		var rr = rng.randf_range(95, r * 0.85)
		var px = rr * sin(a)
		var pn = rr * cos(a)
		var h = rng.randf_range(60, 190) * (1.15 - 0.4 * rr / r)
		var w = rng.randf_range(18, 30)
		var bad := false
		for q in ame_clear:   # akademi / hastane / antrenman alanlarına kule dikilmez
			if Vector2(px - float(q[0]), pn - float(q[1])).length() < float(q[2]) + w:
				bad = true
		for t in tw:
			if Vector2(px - float(t[0]), pn - float(t[1])).length() < (w + float(t[3])) * 0.9 + 14.0:
				bad = true
		if bad or BuildSites._on_road(b, px, pn, w * 0.75 + 3.0):
			continue
		if rng.randf() < 0.4:
			_organ_tower(b, px, pn, w * 0.5, h, rng)
		else:
			_tier_tower(b, px, pn, w, h, rng)
		tw.append([px, pn, h, w])
		if tw.size() % 4 == 0:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return
	_bridges(b, tw, rng)
	await _street_shops(b, tw, rng)
	if not is_instance_valid(b.root):
		return
	await BuildSites._fill(b, r * 0.85, 90, 28, "ame", rng, ame_clear, 1100)
	await BuildSites._streets(b, v, "ame", rng)
	print("AME koy: %d kule, %d ev" % [tw.size(), b.houses.size()])
	b.finish()


# ------------------------------------------------------------------ ortak parçalar
## Kutu çekirdeğin dört yüzüne dikey boru demeti: her boru alttan üste, tepede duvara giren dirsek, kelepçe bilezikleri.
## skip: [x0, x1, y1] ön yüzde bu aralık boş (kapı)
static func _pipes_box(b, x: float, n: float, w: float, d: float, y0: float, y1: float, dia: float, gap: float, rng: RandomNumberGenerator, skip := []) -> void:
	for face in 4:
		var along: float = w if face % 2 == 0 else d
		var off: float = (d if face % 2 == 0 else w) * 0.5 + dia * 0.5 - 0.15
		var cnt := maxi(2, int(along / gap))
		for i in cnt:
			if rng.randf() < 0.22:
				continue
			var t := (float(i) + 0.5) / cnt - 0.5
			var u := t * along
			var lx: float
			var ln: float
			var ox := 0.0
			var on := 0.0
			match face:
				0: lx = u; ln = -off; on = -1.0
				1: lx = off; ln = u; ox = 1.0
				2: lx = u; ln = off; on = 1.0
				_: lx = -off; ln = u; ox = -1.0
			var yb := y0
			if face == 0 and not skip.is_empty() and lx > float(skip[0]) and lx < float(skip[1]):
				yb = maxf(y0, float(skip[2]))
			var yt := y1 - rng.randf_range(0.0, (y1 - y0) * 0.35)
			if yt - yb < 4.0:
				continue
			var dd := dia * rng.randf_range(0.7, 1.15)
			var col: Color = PIPE if rng.randf() < 0.7 else PIPE_L
			b.cyl(Vector3(x + lx, (yb + yt) * 0.5, n + ln), dd, yt - yb, col, false, 8)
			# dirsek: tepede duvara dönen kısa yatay boru + eklem
			b.sphere(Vector3(x + lx, yt, n + ln), Vector3(dd, dd, dd) * 1.08, col, 8)
			var el := Vector3(x + lx - ox * dd * 0.6, yt, n + ln - on * dd * 0.6)
			b.box(el, Vector3(dd * (1.2 if ox != 0.0 else 0.85), dd * 0.85, dd * (1.2 if on != 0.0 else 0.85)), col.darkened(0.08), 0.0, false)
			var yc := yb + rng.randf_range(4.0, 9.0)
			while yc < yt - 2.0:   # kelepçe bilezikleri
				b.cyl(Vector3(x + lx, yc, n + ln), dd * 1.22, dd * 0.35, CORE_D, false, 8)
				yc += rng.randf_range(8.0, 14.0)


## Kutu çekirdeğin yüzlerinde dar dikey pencere yarıkları (bazıları yanan)
static func _slits_box(b, x: float, n: float, w: float, d: float, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	for face in 4:
		var along: float = w if face % 2 == 0 else d
		var off: float = (d if face % 2 == 0 else w) * 0.5 + 0.06
		var cols := maxi(2, int(along / 5.5))
		var y := y0 + 3.0
		while y < y1 - 3.0:
			for i in cols:
				if rng.randf() < 0.35:
					continue
				var u := ((float(i) + 0.5) / cols - 0.5) * along * 0.9
				var c := LIT if rng.randf() < 0.18 else SLIT
				match face:
					0: b.box(Vector3(x + u, y, n - off), Vector3(0.9, 2.6, 0.12), c, 0.0, false)
					1: b.box(Vector3(x + off, y, n + u), Vector3(0.12, 2.6, 0.9), c, 0.0, false)
					2: b.box(Vector3(x + u, y, n + off), Vector3(0.9, 2.6, 0.12), c, 0.0, false)
					_: b.box(Vector3(x - off, y, n + u), Vector3(0.12, 2.6, 0.9), c, 0.0, false)
			y += 4.2


## Tepe: DÜZ DAM (2026-12-05 kullanıcı: "sivri / Disney şatosu yapma"): korkuluk, su depoları, düz kapaklı kısa baca
## demetleri, makine dairesi kutusu, kısa anten direği. Hiçbir sivri külah yok.
static func _crown(b, x: float, n: float, y: float, w: float, rng: RandomNumberGenerator) -> void:
	b.box(Vector3(x, y + 0.3, n), Vector3(w, 0.6, w), CORE_D, 0.0, true)   # dam döşemesi
	for s in [-1.0, 1.0]:   # alçak korkuluk
		b.box(Vector3(x, y + 1.1, n + s * w * 0.5), Vector3(w, 1.0, 0.4), CORE_D, 0.0, false)
		b.box(Vector3(x + s * w * 0.5, y + 1.1, n), Vector3(0.4, 1.0, w), CORE_D, 0.0, false)
	var mw := w * rng.randf_range(0.3, 0.45)   # makine dairesi
	b.box(Vector3(x - w * 0.15, y + 0.6 + 2.0, n + w * 0.1), Vector3(mw, 4.0, mw * 0.8), CORE.darkened(0.1), 0.0, true)
	for i in rng.randi_range(1, 2):   # su deposu: dikmeler + silindir + düz kapak
		var tx := x + w * rng.randf_range(0.1, 0.3) * (1.0 if i == 0 else -1.0)
		var tn := n - w * rng.randf_range(0.1, 0.3)
		var tr := clampf(w * 0.12, 1.4, 3.5)
		b.cyl(Vector3(tx, y + 0.6 + 1.2, tn), tr * 0.5, 2.4, CORE_D, false, 6)
		b.cyl(Vector3(tx, y + 0.6 + 2.4 + tr * 0.8, tn), tr * 2.0, tr * 1.6, PIPE, true, 12)
		b.cyl(Vector3(tx, y + 0.6 + 2.4 + tr * 1.6 + 0.15, tn), tr * 2.1, 0.3, PIPE.darkened(0.2), false, 12)
	var k := rng.randi_range(2, 4)   # kısa baca demeti (düz ağızlı)
	for i in k:
		var px := x + w * 0.25 + (i - k * 0.5) * clampf(w * 0.08, 1.0, 2.2)
		var hh := rng.randf_range(3.0, 7.0)
		var dia := clampf(w * 0.07, 0.9, 2.0)
		b.cyl(Vector3(px, y + 0.6 + hh * 0.5, n + w * 0.25), dia, hh, PIPE_L, false, 8)
		b.cyl(Vector3(px, y + 0.6 + hh + 0.15, n + w * 0.25), dia * 1.25, 0.3, CORE_D, false, 8)
	if rng.randf() < 0.6:   # tek kısa anten
		var ah := rng.randf_range(5.0, 9.0)
		b.cyl(Vector3(x - w * 0.3, y + 0.6 + ah * 0.5, n - w * 0.3), 0.3, ah, CORE_D, false, 5)
		b.box(Vector3(x - w * 0.3, y + 0.6 + ah * 0.8, n - w * 0.3), Vector3(2.4, 0.25, 0.25), CORE_D, 30.0, false)


## Kat saçağı (dışa taşan ince kuşak) + korkuluk dikmeleri
static func _ledge(b, x: float, n: float, w: float, d: float, y: float) -> void:
	b.box(Vector3(x, y, n), Vector3(w + 2.4, 1.0, d + 2.4), CORE_D, 0.0, true)
	b.box(Vector3(x, y + 1.0, n), Vector3(w + 1.4, 0.4, d + 1.4), PIPE.darkened(0.2), 0.0, false)


# ------------------------------------------------------------------ kuleler
## Basamaklı kutu kule: 3-4 kat, her kat daha dar; boru demetleri, yarıklar, saçaklar, tepede taç
static func _tier_tower(b, x: float, n: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	var tiers := rng.randi_range(3, 4)
	var y := 0.0
	var ww := w
	var dd := w * rng.randf_range(0.8, 1.05)
	for t in tiers:
		var th: float = h * [0.42, 0.3, 0.2, 0.12][t] if tiers == 4 else h * [0.48, 0.32, 0.2][t]
		var col := CORE.darkened(rng.randf_range(0.0, 0.12))
		b.box(Vector3(x, y + th * 0.5, n), Vector3(ww, th, dd), col, 0.0, false)
		b._collide(b.w(Vector3(x, y + th * 0.5, n)), Vector3(ww + 2.4, th, dd + 2.4), 0.0)   # borular dahil gövde
		_pipes_box(b, x, n, ww, dd, y, y + th, clampf(ww * 0.09, 1.2, 2.6), clampf(ww * 0.16, 2.6, 5.0), rng)
		_slits_box(b, x, n, ww, dd, y, y + th, rng)
		y += th
		_ledge(b, x, n, ww, dd, y)
		y += 1.0
		ww *= rng.randf_range(0.62, 0.76)
		dd *= rng.randf_range(0.62, 0.76)
	_crown(b, x, n, y, ww, rng)


## Org kulesi: yuvarlak çekirdeğin çevresinde sık dikey borular (farklı boylarda biter: basamaklı siluet), kuşak halkaları
static func _organ_tower(b, x: float, n: float, rad: float, h: float, rng: RandomNumberGenerator) -> void:
	b.cyl(Vector3(x, h * 0.5, n), rad * 2.0, h, CORE.darkened(rng.randf_range(0.0, 0.1)), false, 16)
	b._collide_cyl(b.w(Vector3(x, h * 0.5, n)), rad + 1.6, h)
	var cnt := int(clampf(rad * 1.5, 10.0, 22.0))
	for i in cnt:
		var a := TAU * i / cnt
		var dia := rng.randf_range(2.0, 3.2)
		var ph := h * rng.randf_range(0.45, 1.0)
		var p := Vector2(sin(a), cos(a)) * (rad + dia * 0.4)
		var col: Color = PIPE if i % 3 != 0 else PIPE_L
		b.cyl(Vector3(x + p.x, ph * 0.5, n + p.y), dia, ph, col, false, 8)
		b.cyl(Vector3(x + p.x, ph + 0.2, n + p.y), dia * 1.2, 0.4, col.darkened(0.15), false, 8)   # boru ağzı bileziği (düz)
	var yb := 10.0
	while yb < h - 6.0:   # kuşak halkaları + pencere yarığı sırası
		b.cyl(Vector3(x, yb, n), (rad + 3.4) * 2.0, 0.8, CORE_D, false, 20)
		yb += rng.randf_range(14.0, 22.0)
	for k in 3:   # üst kat: dar teraslı başlık
		b.cyl(Vector3(x, h + 1.0 + k * 4.0, n), rad * (1.6 - k * 0.35) * 2.0 * 0.5, 4.0, CORE_D.lightened(0.05 * k), true, 14)
	_crown(b, x, n, h + 12.0, rad * 1.2, rng)


# ------------------------------------------------------------------ Pain kulesi (köyün kalbi, ön yüz güney: kapı 0,-30)
static func _pain_tower(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	# kaide basamakları
	b.box(Vector3(0, 2.0, 0), Vector3(76, 4.0, 76), CORE_D, 0.0, true)
	# katlar: [yarı genişlik, alt y, üst y]
	var tiers := [[30.0, 4.0, 86.0], [26.0, 87.0, 156.0], [22.0, 157.0, 214.0], [17.0, 215.0, 252.0], [11.0, 253.0, 282.0]]
	for i in tiers.size():
		var t: Array = tiers[i]
		var hw: float = t[0]
		var y0: float = t[1]
		var y1: float = t[2]
		b.box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(hw * 2.0, y1 - y0, hw * 2.0), CORE.darkened(0.04 * i), 0.0, false)
		b._collide(b.w(Vector3(0, (y0 + y1) * 0.5, 0)), Vector3(hw * 2.0 + 4.0, y1 - y0, hw * 2.0 + 4.0), 0.0)
		_pipes_box(b, 0.0, 0.0, hw * 2.0, hw * 2.0, y0, y1, 3.4 - i * 0.35, 5.2 - i * 0.4, rng, [-9.0, 9.0, 20.0] if i == 0 else [])
		_slits_box(b, 0.0, 0.0, hw * 2.0, hw * 2.0, y0 + (16.0 if i == 0 else 0.0), y1, rng)
		_ledge(b, 0.0, 0.0, hw * 2.0, hw * 2.0, y1)
	# tepe: dar baca kulesi + antenler
	b.box(Vector3(0, 292, 0), Vector3(12, 20, 12), CORE_D, 0.0, true)
	for k in 6:
		var ch := 6.0 + (k % 3) * 3.0
		b.cyl(Vector3(-12 + k * 5, 302 + ch * 0.5, 0), 2.5, ch, CORE_D.darkened(0.2), false, 8)   # düz ağızlı bacalar
		b.cyl(Vector3(-12 + k * 5, 302 + ch + 0.2, 0), 3.1, 0.4, CORE_D, false, 8)
	_crown(b, 0.0, 0.0, 302.0, 12.0, rng)
	# iki yanda iblis başları (ref Pain's Tower: üçüncü katın tepesinde, dışa bakar; doğudaki dil çıkarır + pençe)
	_demon_head(b, Vector3(-27.0, 236.0, 0), -1.0, true)    # batı: göz bağlı, dil çıkaran (ref: solda)
	_demon_head(b, Vector3(27.0, 236.0, 0), 1.0, false)    # doğu: boynuzlu, yukarı bakan, el kavrar (ref: sağda)
	_door(b)


## Kule kapısı (2026-12-02 kullanıcı: "meclis kapısı yok"): koyu kasa + çift metal kanat + saçak + Ame arması + basamaklar + lambalar
static func _door(b) -> void:
	var dk := CORE.darkened(0.35)
	b.box(Vector3(0, 8.6, -30.35), Vector3(9.0, 9.2, 0.7), dk, 0, false)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 1.85, 8.0, -30.75), Vector3(3.5, 8.0, 0.12), CORE.darkened(0.05), 0, false)
		for q in 4:
			b.box(Vector3(sx * 1.85, 5.2 + q * 1.9, -30.83), Vector3(3.3, 0.14, 0.06), dk, 0, false)
		b.box(Vector3(sx * 0.35, 8.0, -30.86), Vector3(0.14, 1.2, 0.1), Color(0.65, 0.67, 0.7), 0, false)
		b.box(Vector3(sx * 5.2, 8.0, -30.6), Vector3(0.5, 8.0, 0.5), dk, 0, false)
		b.box(Vector3(sx * 5.2, 10.5, -31.0), Vector3(0.6, 0.9, 0.5), Color(0.3, 0.32, 0.36), 0, false)
		b.box(Vector3(sx * 5.2, 10.5, -31.27), Vector3(0.42, 0.65, 0.04), Color(0.85, 0.9, 1.0), 0, false)
	b.box(Vector3(0, 13.6, -32.0), Vector3(11.0, 0.5, 3.6), dk, 0, false, Vector3(8, 0, 0))
	for k in 4:   # Ame arması (dört dikey çizgi)
		b.box(Vector3(-1.2 + k * 0.8, 15.6, -30.75), Vector3(0.3, 2.4, 0.15), Color(0.3, 0.36, 0.5), 0, false)
	for st in 4:   # kaideden kapıya basamaklar
		b.box(Vector3(0, 0.5 + st * 1.0, -38.5 + st * 0.0 + st * 1.2), Vector3(12.0, 1.0, 1.2), CORE_D.darkened(0.05 * st), 0, true)
	b.box(Vector3(0, 2.0, -36.4), Vector3(12.0, 4.0, 3.4), CORE_D, 0, true)


## İblis başları (2026-12-05 baştan, kullanıcı: "iğrenç, referanstan adam gibi modelle"; ref _tmp/ameref Pain's Tower):
## kulenin üst katlarının iki yanında, damdan yükselen kalın boyunlu, YANA (dışa) bakan iri insan yüzlü taş başlar (mor-gri sıva).
##  - batı (tongue=true): kel, gözleri bezle bağlı (kafayı saran bant + ense düğümü), yanakta kırmızı çapraz çizgiler, açık ağız,
##    aşağı-dışa sarkan uzun kırmızı dil; baş hafif öne eğik.
##  - doğu: yukarı bakar (başı geriye atık), kısık gözler, kapalı ağız; tepeden geriye kıvrılan büyük mor boynuz + şakaktan öne
##    kıvrılan fildişi boynuz; kule tarafından kafayı kavrayan iskelet el (boğumlu uzun parmaklar); çeneden kuleye inen boru.
## Gövde: elipsoit kafatası yerel (ileri, yukarı, yan) koordinatta şekillenir: kafatası arkası dolgun, çene daralır, kaş
## çıkıntısı, göz çukurları, üçgen burun + kanatlar, elmacık, dudaklar, çene, kulaklar.
static func _demon_head(b, c: Vector3, sd: float, tongue: bool) -> void:
	var F0 := Vector3(sd, 0, 0)
	var S0 := Vector3(0, 0, 1)
	var pitch := deg_to_rad(-8.0 if tongue else 24.0)   # + = yüz yukarı
	var F: Vector3 = (F0 * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
	var U: Vector3 = (Vector3.UP * cos(pitch) - F0 * sin(pitch)).normalized()
	var S := S0
	var RD := 12.0   # derinlik (ön-arka yarı)
	var RH := 14.5   # yükseklik yarı
	var RW := 8.6    # genişlik yarı
	var mb = b._mb(b.w(c), 40.0)
	var NT := 40
	var NP := 56
	var st: int = mb.verts.size()
	var g := func(v: float, v0: float, w: float) -> float: return exp(-pow((v - v0) / w, 2.0))
	var RED := Color(0.72, 0.18, 0.16)
	var CLOTH := Color(0.28, 0.24, 0.3)
	var grid := []
	for i in NT + 1:
		var th := PI * float(i) / NT
		var row := []
		for j in NP + 1:
			var ph := TAU * float(j) / NP - PI
			# birim küre yönü: x ileri, y yukarı, z yan
			var x := sin(th) * cos(ph)
			var y := cos(th)
			var z := sin(th) * sin(ph)
			var fr: float = maxf(0.0, x)
			# temel biçim: kafatası arkası dolgun, alt yüz ve çene daralır, çene öne çıkar
			var sx := (0.82 if x < 0.0 else 0.9) + 0.06 * maxf(0.0, -x) * maxf(0.0, y + 0.2)   # arka kısa, ön yüz düz
			var sz := 1.0 - 0.26 * smoothstep(0.1, -0.9, y)
			var sy := 1.0
			var dx := 0.0
			dx += 0.17 * g.call(y, 0.29, 0.06) * g.call(z, 0.0, 0.5) * fr          # kaş çıkıntısı
			var eye: float = 0.0
			for es in [-1.0, 1.0]:
				eye = maxf(eye, g.call(y, 0.16, 0.07) * g.call(z, es * 0.34, 0.13))
			dx -= 0.24 * eye * fr                                                   # göz çukuru
			var nose: float = smoothstep(0.26, -0.18, y) * smoothstep(-0.34, -0.2, y) * g.call(z, 0.0, 0.07 + 0.12 * smoothstep(0.2, -0.25, y))
			dx += 0.55 * nose * fr                                                  # burun (aşağı doğru genişler)
			dx += 0.06 * g.call(y, -0.24, 0.05) * (g.call(z, 0.15, 0.06) + g.call(z, -0.15, 0.06)) * fr   # burun kanatları
			dx += 0.13 * g.call(y, 0.0, 0.09) * (g.call(z, 0.58, 0.14) + g.call(z, -0.58, 0.14))             # elmacık
			dx -= 0.08 * g.call(y, -0.25, 0.1) * (g.call(z, 0.5, 0.14) + g.call(z, -0.5, 0.14)) * fr   # yanak çukuru
			var lip: float = g.call(y, -0.47, 0.06) * g.call(z, 0.0, 0.3) * fr
			var mouth: float = g.call(y, -0.47, 0.045 if not tongue else 0.08) * g.call(z, 0.0, 0.22 if not tongue else 0.26) * fr
			dx += 0.14 * lip
			dx -= (0.06 if not tongue else 0.22) * mouth                             # ağız yarığı / açık ağız
			dx += 0.2 * g.call(y, -0.76, 0.09) * g.call(z, 0.0, 0.3) * fr            # çene ucu
			var ear: float = g.call(y, 0.08, 0.13) * g.call(x, -0.05, 0.16) * smoothstep(0.75, 0.95, absf(z))
			var r := 1.0 + dx + 0.2 * ear
			var band: float = 0.0
			if tongue:   # göz bağı: kafayı saran kumaş bant (biraz kabarık)
				band = smoothstep(0.03, 0.06, y) * smoothstep(0.3, 0.27, y)
				r += 0.035 * band
			var lp: Vector3 = F * (RD * x * sx * r) + U * (RH * y * sy * (1.0 + 0.04 * maxf(0.0, -y))) + S * (RW * z * sz * r)
			# renk: çıkıntı açık, çukur koyu
			var col: Color = DEMON.lightened(clampf(dx * 1.6, 0.0, 0.2)).darkened(clampf(-dx * 2.4, 0.0, 0.4))
			if eye > 0.5 and fr > 0.3:
				col = col.darkened(0.3)
			if nose > 0.3 and absf(y + 0.27) < 0.03 and absf(z) > 0.05:
				col = DEMON_D.darkened(0.4)   # burun delikleri
			if tongue and band > 0.5:
				col = CLOTH.darkened(0.08 * float((i + j / 3) % 2))
			elif not tongue and eye > 0.55 and x > 0.3 and absf(y - 0.16) < 0.035:
				col = Color(0.08, 0.05, 0.08)   # kısık göz yarığı
			if mouth > 0.55:
				col = Color(0.14, 0.04, 0.06) if tongue else DEMON_D.darkened(0.35)
			if tongue and x > -0.1 and absf(z) > 0.35 and absf(z) < 0.85 and y < 0.0 and y > -0.42:
				if fposmod((y * 1.3 + absf(z) * 0.9) * 7.0, 1.0) < 0.28:
					col = RED   # yanakta kırmızı çapraz çizgiler
			row.append([c + lp, col])
		grid.append(row)
	for i in NT + 1:
		for j in NP + 1:
			var p: Vector3 = grid[i][j][0]
			var pu: Vector3 = grid[mini(i + 1, NT)][j][0] - grid[maxi(i - 1, 0)][j][0]
			var pv: Vector3 = grid[i][(j + 1) % (NP + 1)][0] - grid[i][(j - 1 + NP + 1) % (NP + 1)][0]
			var nrm := pv.cross(pu).normalized()
			if nrm.dot(p - c) < 0.0:
				nrm = -nrm
			mb.verts.append(b.w(p))
			mb.normals.append(Vector3(nrm.x, nrm.y, -nrm.z))
			mb.colors.append(grid[i][j][1])
			mb.uvs.append(Vector2.ZERO)
	for i in NT:
		for j in NP:
			var a0 := st + i * (NP + 1) + j
			var b0 := a0 + NP + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	# boyun: çene altından geriye-aşağı, kulenin damına (iç tarafa) gömülür
	var np0: Vector3 = c - U * (RH * 0.55) - F * (RD * 0.25)
	var np1: Vector3 = Vector3(sd * 19.0, 212.0, c.z)
	var npts := []
	for k in 9:
		var tt := float(k) / 8.0
		npts.append(np0.lerp(np1, tt) + F0 * sin(tt * PI) * 1.5)
	_tube(b, mb, npts, 6.2, 7.6, DEMON, DEMON_D)
	if tongue:
		# göz bağının ense düğümü + sarkan iki uç
		var kn: Vector3 = c - F * (RD * 1.0) + U * (RH * 0.16)
		b.sphere(kn, Vector3(2.4, 2.0, 2.4), CLOTH, 8)
		for e in [-1.0, 1.0]:
			_tube(b, mb, [kn, kn - F * 1.6 - U * 2.0 + S * e * 0.8, kn - F * 2.2 - U * 4.8 + S * e * 1.2], 0.7, 0.4, CLOTH, CLOTH.darkened(0.1), 0.35)
		# dil: açık ağızdan dışa, sonra aşağı sarkar, uçta hafif kıvrılır (yassı)
		var tpts := []
		var q2: Vector3 = c + F * (RD * 0.86) - U * (RH * 0.47)
		var dv: Vector3 = (F * 0.9 - U * 0.25).normalized()
		for k in 13:
			tpts.append(q2)
			q2 += dv * 1.5
			dv = (dv - U * 0.16 - F * 0.02).normalized()
		_tube(b, mb, tpts, 1.7, 0.5, Color(0.82, 0.28, 0.24), Color(0.74, 0.22, 0.2), 0.42)
	else:
		# büyük mor boynuz: tepeden geriye-yukarı kıvrılır
		var pts := []
		var q: Vector3 = c + U * (RH * 0.82) + F * (RD * 0.2) - S * 2.0
		var dirv: Vector3 = (U * 0.9 + F * 0.3).normalized()
		for k in 14:
			pts.append(q)
			q += dirv * 1.9
			dirv = (dirv + F * 0.16 - U * 0.05).normalized()
		_tube(b, mb, pts, 2.8, 0.12, DEMON_D, DEMON.lightened(0.1))
		# fildişi boynuz: şakaktan dışa, sonra öne kıvrılır
		var pts2 := []
		var q3: Vector3 = c + U * (RH * 0.5) + F * (RD * 0.25) + S * (RW * 0.75)
		var d3: Vector3 = (S * 0.6 + U * 0.6 + F * 0.2).normalized()
		for k in 12:
			pts2.append(q3)
			q3 += d3 * 1.5
			d3 = (d3 + F * 0.2 - S * 0.06).normalized()
		_tube(b, mb, pts2, 1.9, 0.1, Color(0.62, 0.5, 0.36), Color(0.92, 0.84, 0.64))
		# iskelet el: kule tarafından (içeri) başın arkasını ve yanını kavrar; avuç ensede, dört boğumlu parmak kafanın
		# güney yanını sarar, başparmak altta
		var palm: Vector3 = c - F * (RD * 0.95) - S * (RW * 0.4) + U * 1.0
		b.sphere(palm, Vector3(7.0, 11.0, 5.0), DEMON_D, 10)
		_tube(b, mb, [palm - F0 * 2.0 - U * 3.0, palm - F0 * 6.0 - U * 10.0, Vector3(sd * 17.5, 214.0, c.z - 6.0)], 2.2, 2.6, DEMON_D, DEMON_D.darkened(0.1))   # kol (dama)
		for k in 4:
			var fp: Vector3 = palm + U * (5.5 - k * 3.4) - S * 2.2
			var fd: Vector3 = (-S * 0.8 + F * 0.6).normalized()
			var fpts := []
			for qq in 7:
				fpts.append(fp)
				fp += fd * 2.4
				fd = (fd + F * 0.3 + S * 0.2).normalized()
			_tube(b, mb, fpts, 1.25, 0.55, DEMON, DEMON_D.darkened(0.2))
			for jn in [2, 4]:   # boğumlar
				b.sphere(fpts[jn], Vector3(2.8, 2.8, 2.8), DEMON.lightened(0.05), 6)
		var thp: Vector3 = palm - U * 5.0
		_tube(b, mb, [thp, thp - S * 3.0 + F * 2.0, thp - S * 4.6 + F * 5.5 + U * 1.5], 1.3, 0.55, DEMON, DEMON_D)
		# çeneden kuleye inen boru (ref)
		var jp: Vector3 = c - U * (RH * 0.8) + F * (RD * 0.3)
		_tube(b, mb, [jp, jp - U * 6.0 + F * 1.0, jp - U * 12.0 - F0 * 2.0, Vector3(sd * 22.5, 214.5, c.z + 3.0)], 0.7, 0.7, PIPE, PIPE)


## Dönen kesitli eğri tüp (boynuz / dil / parmak): r0 -> r1 incelir, col0 -> col1; flat < 1 = yassı (dil)
static func _tube(b, mb, pts: Array, r0: float, r1: float, col0: Color, col1: Color, flat := 1.0) -> void:
	var n := pts.size()
	var SEG := 10
	var st: int = mb.verts.size()
	var up := Vector3.UP
	for i in n:
		var p: Vector3 = pts[i]
		var tg: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var ax := tg.cross(up)
		if ax.length() < 0.1:
			ax = tg.cross(Vector3(1, 0, 0))
		ax = ax.normalized()
		var ay := ax.cross(tg).normalized()
		var t := float(i) / (n - 1)
		var r := lerpf(r0, r1, pow(t, 0.8))
		var col := col0.lerp(col1, t)
		for k in SEG + 1:
			var a := TAU * k / SEG
			var o := ax * cos(a) * r + ay * sin(a) * r * flat
			var q: Vector3 = p + o
			mb.verts.append(b.w(q))
			var nn := o.normalized()
			mb.normals.append(Vector3(nn.x, nn.y, -nn.z))
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
	for i in n - 1:
		for k in SEG:
			var a0 := st + i * (SEG + 1) + k
			var b0 := a0 + SEG + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)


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


# ------------------------------------------------------------------ kuleler arası boru köprüler + kule dibi dükkânları
static func _bridges(b, tw: Array, rng: RandomNumberGenerator) -> void:
	for i in tw.size():
		var t0: Array = tw[i]
		var best := -1
		var bd := 1e9
		for j in tw.size():
			if j == i:
				continue
			var dd := Vector2(float(tw[j][0]) - float(t0[0]), float(tw[j][1]) - float(t0[1])).length()
			if dd < bd:
				bd = dd
				best = j
		if best < i or bd > 220.0:
			continue
		var t1: Array = tw[best]
		var d := Vector3(float(t1[0]) - float(t0[0]), 0, float(t1[1]) - float(t0[1]))
		for q in rng.randi_range(1, 2):
			var y := minf(float(t0[2]), float(t1[2])) * rng.randf_range(0.18, 0.38)   # alt katta: üst katlar daralır, boru boşlukta kalırdı
			var mid := Vector3((float(t0[0]) + float(t1[0])) * 0.5, y, (float(t0[1]) + float(t1[1])) * 0.5)
			var wpm: Vector3 = b.w(mid)
			# yön dünya uzayında (b.w köy n eksenini -z'ye çevirir; eskiden n'li açı → boru boşluğa / yere gidiyordu)
			var wd: Vector3 = b.w(mid + d * 0.5) - b.w(mid - d * 0.5)
			var yaw := rad_to_deg(atan2(wd.x, wd.z))
			# yatay boru: silindir ekseni (Y) → dünya yönü wd; açı sırasına güvenmeden açık taban
			var ax: Vector3 = wd.normalized()
			var side: Vector3 = ax.cross(Vector3.UP).normalized()
			var pb := Basis(side * 2.6, ax * d.length(), side.cross(ax).normalized() * 2.6)
			b._mb(wpm).add_xf("cyl", Transform3D(pb, wpm), PIPE_L, 8)
			for e in [0, 1]:   # iki uçta kule yüzüne oturan flanş bileziği + kelepçe plakası
				var tt: Array = t0 if e == 0 else t1
				var r_face: float = float(tt[3]) * 0.42   # en dar yüz (basamaklı kule derinliği 0.8w): bilezik yüzde ya da gömülü, asla boşlukta
				var dirn: Vector3 = d.normalized() * (1.0 if e == 0 else -1.0)
				var fp: Vector3 = Vector3(float(tt[0]), y, float(tt[1])) + dirn * r_face
				var wf: Vector3 = b.w(fp)
				b._mb(wf).add_xf("cyl", Transform3D(Basis(side * 3.6, ax * 0.6, side.cross(ax).normalized() * 3.6), wf), CORE_D, 10)
				var wf2: Vector3 = b.w(fp - dirn * 0.6)
				b._mb(wf2).add("box", wf2, Vector3(4.6, 4.6, 0.5), CORE_D.darkened(0.1), Vector3(0, yaw, 0))
			if q == 0:   # borunun altında dar yürüme köprüsü (korkuluklu)
				var wq: Vector3 = b.w(mid - Vector3(0, 2.2, 0))
				b._mb(wq).add("box", wq, Vector3(2.4, 0.3, d.length()), CORE_D, Vector3(0, yaw, 0))
				b._collide(wq, Vector3(2.4, 0.3, d.length()), yaw)


static func _street_shops(b, tw: Array, rng: RandomNumberGenerator) -> void:
	# SOKAK HAYATI (ref ep 129: Jiraiya'nın girdiği Ame — kule diplerinde sıcak ışıklı dükkânlar, çörekçi buharı, neon tabelalar)
	var neon := [Color(0.996, 0.302, 0.702), Color(0.302, 0.898, 0.996), Color(0.996, 0.898, 0.302)]
	var signs := ["饅頭", "酒", "居酒屋", "ラーメン", "質屋", "茶", "宿", "薬"]
	for t in tw:
		var tx: float = t[0]
		var tn: float = t[1]
		var tww: float = float(t[3]) + 2.6   # borular dahil gövde
		for q in rng.randi_range(2, 3):
			var ang := deg_to_rad(90.0 * float(q))
			var sx := sin(ang)
			var sn := cos(ang)
			var along := rng.randf_range(-tww * 0.2, tww * 0.2)
			var cx := tx + sx * (tww * 0.5 + 0.3) + cos(ang) * along
			var cn := tn + sn * (tww * 0.5 + 0.3) - sin(ang) * along
			var yaw := rad_to_deg(atan2(sx, sn))
			b.box(Vector3(cx, 1.8, cn), Vector3(6.4, 3.6, 0.5), Color(0.24, 0.25, 0.28), yaw, false)
			var fo := Builder.rot(0, 0.28, yaw)
			b.box(Vector3(cx + fo.x, 1.5, cn + fo.y), Vector3(4.8, 1.9, 0.1), Color(0.996, 0.749, 0.502), yaw, false)
			for qq in 3:
				var mo := Builder.rot(-1.6 + qq * 1.6, 0.34, yaw)
				b.box(Vector3(cx + mo.x, 1.5, cn + mo.y), Vector3(0.08, 1.9, 0.06), Color(0.16, 0.16, 0.18), yaw, false)
			var to := Builder.rot(0, 1.2, yaw)
			b.box(Vector3(cx + to.x, 3.55, cn + to.y), Vector3(6.8, 0.12, 2.2), [Color(0.5, 0.15, 0.14), Color(0.2, 0.24, 0.3), Color(0.32, 0.3, 0.26)][q % 3], yaw, false, Vector3(14, 0, 0))
			var no := Builder.rot(0, 0.42, yaw)
			var nc: Color = neon[rng.randi() % neon.size()]
			b.box(Vector3(cx + no.x, 4.9, cn + no.y), Vector3(3.2, 1.1, 0.12), Color(0.1, 0.1, 0.12), yaw, false)
			b.box(Vector3(cx + no.x, 4.37, cn + no.y), Vector3(3.36, 0.08, 0.16), nc, yaw, false)
			b.box(Vector3(cx + no.x, 5.44, cn + no.y), Vector3(3.36, 0.08, 0.16), nc, yaw, false)
			var ko := Builder.rot(0, 0.52, yaw)
			b.kanji(Vector3(cx + ko.x, 4.92, cn + ko.y), String(signs[rng.randi() % signs.size()]), 0.75, nc.lightened(0.3), yaw + 180.0)
			if rng.randf() < 0.6:   # dikey neon tabela
				var vo := Builder.rot(3.8, 0.6, yaw)
				var vc: Color = neon[rng.randi() % neon.size()]
				b.box(Vector3(cx + vo.x, 6.5, cn + vo.y), Vector3(1.0, 3.4, 0.14), Color(0.1, 0.1, 0.12), yaw, false)
				b.box(Vector3(cx + vo.x, 6.5, cn + vo.y), Vector3(1.12, 3.52, 0.1), vc, yaw, false)
		await BuildSites._yield()
		if not is_instance_valid(b.root):
			return
