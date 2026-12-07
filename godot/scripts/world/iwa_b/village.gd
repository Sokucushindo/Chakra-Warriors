extends RefCounted
## Iwagakure — baştan elle 3B köy (2026-12-05). BuildSites.iwa buraya yönlenir (OLDB=1 eski köy).
## Kaynak: köyler/Iwagakure_no_Sato.webp (anime) + renkli manga sayfası (_tmp/iwaref): sivri değil KÜT, aşınmış gri-kahve kaya
## konilerinden yükselen yuvarlak taş konutlar, sıra sıra küçük pencere yarıkları, basamaklı taş koni çatılar, renkli (mor /
## turuncu) küçük başlık çatılar, çatılar arası teller, dev davul gövdeli Tsuchikage kulesi (yanında mor ve turuncu başlıklı
## kuleler, çatıda 土 madalyonu), arkada şelaleli dev dağ duvarı.
##
## ŞEHİR PLANI (yerel x doğu, n kuzey; köy yarıçapı 1100, sur 1045; zemin r < ~950 düz; sokak ağı halka 444 / 768 + 9 ışın):
##  - Hon-machi (çekirdek, r < 330): Tsuchikage kaya masası + kule, meydan, 6 dükkân + oyuncu evi (eski kapı noktaları),
##    sık kule-konut dokusu, büyük kaya kütleleri (oyma pencereli) ve aralarında ahşap köprüler, damlar arası teller.
##  - Ichiba-dōri (pazar caddesi): kapıdan (107°) merkeze ana yol boyunca dükkân / çayevi / ambar + tezgâhlar + pazar meydanı.
##  - Kaji-machi (demirci mahallesi, kuzeydoğu): ergitme ocakları (bacalı), kömür yığınları, cüruf, demirci evleri.
##  - Kōzan (madenler, kuzey yamacı): kayaya açılmış ahşap çerçeveli galeriler, raylar + arabalar, kuyu kulesi, cevher yığınları.
##  - Ishikiriba (taş ocağı, batı yamacı): basamak basamak kesilmiş ocak yüzü, kesme blok yığınları, ahşap vinçler, taşçı ambarları.
##  - Dandan-batake (teras tarlalar, güney): istinat duvarlı basamak teraslar (sebze sıraları, meyve bahçesi) + vadi tabanı tarlaları.
##  - Konut halkası (r 330-950): kinoko / mesa / uçurum / avlulu / teras evler, orta boy kaya kütleleri, köprüler.
##  - Enshūjō (antrenman sahası, güneybatı): toprak saha, kütük direkler, hedefler, tırmanma kaya sütunları.
##  - Sur boyunca gözetleme kuleleri, kapının iki yanında kule.
## Oyun noktaları (Kage kapıları, meydan, bahçe, dükkân / ev kapıları, sokak süsleri) eski köydekiyle AYNI yerde.

const H = preload("res://scripts/world/iwa_b/houses.gd")
const STALLS = preload("res://scripts/world/street_stalls.gd")
const K = preload("res://scripts/world/iwa_b/kit.gd")
const FK = preload("res://scripts/world/farm_kit.gd")

const STONE := Color(0.58, 0.55, 0.51)
const STONE_D := Color(0.46, 0.43, 0.4)
const SOIL := Color(0.42, 0.33, 0.24)
const DUST := Color(0.66, 0.6, 0.52)

## Tür indeksleri (houses.gd TYPES sırası)
enum {ISHI_TO, KAIDAN, ENTO, FUTAGO, IWA_YAKATA, HASHIRA, DANGO, GAKE, KURA, YAGURA, KAKOI, KINOKO, KASA, KAMADO, DANDAN, KAKEGAKE, MISE, CHAYA, SUITO, HOKORA_TO}

## İlçe -> [tür, ağırlık]
const MIX := {
	"core": [[ISHI_TO, 6.0], [KAIDAN, 3.0], [ENTO, 4.0], [DANGO, 3.0], [FUTAGO, 2.0], [HASHIRA, 2.0], [KASA, 3.0], [GAKE, 1.0], [CHAYA, 0.5]],
	"res": [[IWA_YAKATA, 3.0], [KINOKO, 2.0], [GAKE, 2.0], [DANDAN, 3.0], [KAKEGAKE, 2.0], [KAKOI, 2.0], [SUITO, 1.5], [ISHI_TO, 3.0],
		[KAIDAN, 2.0], [ENTO, 2.0], [HASHIRA, 1.0], [HOKORA_TO, 0.4], [KURA, 1.0], [FUTAGO, 1.0], [KASA, 1.0], [DANGO, 1.0]],
	"forge": [[KAMADO, 6.0], [KURA, 3.0], [DANDAN, 1.0], [ENTO, 1.0]],
	"mine": [[KURA, 3.0], [YAGURA, 1.0], [KAMADO, 1.0], [KAKEGAKE, 2.0], [GAKE, 1.0]],
	"quarry": [[KURA, 3.0], [YAGURA, 1.0], [DANDAN, 2.0], [KAKEGAKE, 1.0], [IWA_YAKATA, 1.0]],
	"farm": [[KAKOI, 3.0], [SUITO, 2.0], [IWA_YAKATA, 1.0], [KURA, 1.0], [HOKORA_TO, 0.4]],
	"market": [[MISE, 6.0], [CHAYA, 2.0], [KURA, 2.0], [DANGO, 1.0]],
}

## Eski köydeki etkileşim noktaları (dokunulmayacak çevre): [x, n, yarıçap]
const KEEP_PTS := [[-644, 230, 14], [-618, 220, 10], [-322, 375, 12], [27, -495, 14], [126, 587, 12], [-381, -566, 12],
	[-323, -145, 10], [313, -110, 10], [16, -48, 8], [1023, -369, 14]]
## Dükkânlar (eski kapı noktaları, BuildSites.SHOPS sırası): kapı x, n, sıra, şablon, kapı önü mesafesi
const SHOP_DOORS := [[179.0, -29.0, 0, MISE, 3.3], [40.0, -197.0, 1, KURA, 3.25], [-185.0, -160.0, 2, MISE, 3.3], [-142.0, 61.0, 3, MISE, 3.3],
	[-28.0, 209.0, 4, CHAYA, 4.2], [126.0, 96.0, 5, DANGO, 5.2]]
const HOME_DOOR := [-196.0, -54.0]

static var _keep: Array = []


static var dbg_bridges: Array = []
static var dbg_ramp: Array = []   # test: rampa orta çizgisi (dbg_iwa_walk)

static func build(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Iwa")
	b.view_dist = 6000.0
	b.landscape = false   # peyzajın eski tip ara arsa evleri ilçeleri doldurmasın; süs ilçelerin kendi kodunda
	var rng = BuildSites._rng(5)
	H.ensure()
	_keep = []
	for k in BuildSites._site_clear(v):
		_keep.append([float(k[0]), float(k[1]), float(k[2])])
	for k in KEEP_PTS:
		_keep.append([float(k[0]), float(k[1]), float(k[2])])
	_keep.append([0.0, 88.0, 30.0])   # Kage bahçesi
	_keep.append([0.0, -87.0, 40.0])  # Kage meydanı
	await _kage(b, rng)
	if not is_instance_valid(b.root):
		return
	_shops(b, v, rng)
	LazyFx.g("GambleHouse").place_auto(b, 110.0)   # kumarhane: evlerden önce
	await BuildSites._yield()
	var spires: Array = await _spires(b, rng)
	if not is_instance_valid(b.root):
		return
	await _market(b, v, rng)
	await _forge(b, rng)
	await _mines(b, rng)
	await _quarry(b, rng)
	await _terraces(b, rng)
	await _training(b, rng)
	if not is_instance_valid(b.root):
		return
	# 3. tur (2026-12-05): sokak cepheleri kesintisiz sıra ev + arkadaki bloklar ızgara dolgusu; eski dağınık yerleşim yalnız tarla /
	# maden / ocak kuşağında kalır. Zemin boyası (koyu gri-okra döşeme / toprak) yollara değmeyen hücrelere.
	await _street_rows(b, v, spires)
	if not is_instance_valid(b.root):
		return
	await _block_fill(b, v, spires)
	if not is_instance_valid(b.root):
		return
	await _houses(b, v, rng)
	if not is_instance_valid(b.root):
		return
	await _ground_tint(b)
	if not is_instance_valid(b.root):
		return
	await _wires(b, rng)
	await _scatter(b, rng)
	if not is_instance_valid(b.root):
		return
	_wall_towers(b, v, rng)
	await _backdrop(b, v, rng)
	if not is_instance_valid(b.root):
		return
	await BuildSites._streets(b, v, "iwa", rng)
	BuildSites._kage_garden(b, "iwa", Vector2(0, 66.0), 0.0, false)
	print("IWA koy: %d ev, %d kaya kutlesi" % [b.houses.size(), spires.size()])
	b.finish()


# ------------------------------------------------------------------ yardımcılar
static func _u(deg: float) -> Vector2:
	return Vector2(sin(deg_to_rad(deg)), cos(deg_to_rad(deg)))


static func _kept(x: float, n: float, pad: float) -> bool:
	for k in _keep:
		if Vector2(x - float(k[0]), n - float(k[1])).length() < float(k[2]) + pad:
			return true
	return false


static func _road_d(b, x: float, n: float) -> float:
	var wp: Vector3 = b.w(Vector3(x, 0, n))
	return Game.road_dist(wp.x, wp.z)


static func _free(b, x: float, n: float, r: float) -> bool:
	var wp: Vector3 = b.w(Vector3(x, 0, n))
	return b.area_free(Vector2(wp.x, wp.z), r)


static func _gy(b, x: float, n: float) -> float:
	var wp: Vector3 = b.w(Vector3(x, 0, n))
	return Game.terrain_height(wp.x, wp.z) - b.origin.y


## Yerel yön fd'ye bakan yaw (Builder kuralı: yaw 0 = güneye bakar)
static func _yaw_to(fd: Vector2) -> float:
	return rad_to_deg(atan2(-fd.x, -fd.y))


static func _pick(mix: Array, rng: RandomNumberGenerator) -> int:
	var tot := 0.0
	for e in mix:
		tot += float(e[1])
	var r := rng.randf() * tot
	for e in mix:
		r -= float(e[1])
		if r <= 0.0:
			return int(e[0])
	return int(mix[0][0])


static func _district(x: float, n: float) -> String:
	var r := Vector2(x, n).length()
	var a := fposmod(rad_to_deg(atan2(x, n)), 360.0)
	if r < 330.0:
		return "core"
	if a > 96.0 and a < 120.0:
		return "market"
	if a > 22.0 and a < 92.0 and r < 930.0:
		return "forge"
	if (a > 330.0 or a < 22.0) and r > 780.0:
		return "mine"
	if a > 246.0 and a < 300.0 and r > 780.0:
		return "quarry"
	if a > 140.0 and a < 216.0 and r > 560.0:
		return "farm"
	return "res"


# ------------------------------------------------------------------ Tsuchikage kulesi + kaya masası + rampa + kapı + meydan
static func _kage(b, rng: RandomNumberGenerator) -> void:
	# kaya masası: tepe y ~ 50 (kulenin ve üst kapının oturduğu düzlük), tabanda r 64
	var M := K.rock(b, 0.0, -2.0, 0.0, 64.0, 50.8, 77, STONE.darkened(0.06), 0.6, true, 1.0, 1.0, true)
	await BuildSites._yield()
	var tw := Color(0.64, 0.61, 0.57)
	var td := Color(0.5, 0.47, 0.44)
	# kaide halkası + ana davul (ref: dev yuvarlak gövde, kat saçakları, sıra sıra küçük pencere)
	b.cyl(Vector3(0, 53.0, 0), 64.0, 6.0, td, true, 48)
	b.cyl(Vector3(0, 77.0, 0), 58.0, 42.0, tw, true, 48)
	for y in [70.0, 84.5]:
		b.cyl(Vector3(0, y, 0), 61.0, 1.3, td, true, 48)
	var rows := [61.0, 66.0, 75.0, 79.5, 89.0, 93.5]
	for ri in rows.size():
		var cnt := 30
		for k in cnt:
			var a := TAU * (k + 0.5 * (ri % 2)) / cnt
			if ri < 2 and absf(wrapf(a - PI, -PI, PI)) < 0.25:
				continue   # ön kapı ekseni
			var o := Vector2(sin(a), cos(a)) * 29.05
			b.box(Vector3(o.x, float(rows[ri]), o.y), Vector3(1.5, 2.2, 0.5), K.DARK, rad_to_deg(a), false)
			b.box(Vector3(o.x * 1.012, float(rows[ri]) + 1.35, o.y * 1.012), Vector3(2.0, 0.3, 0.5), td, rad_to_deg(a), false)
	# üst yürüyüş halkası + korkuluk
	b.cyl(Vector3(0, 98.6, 0), 66.0, 1.2, td, true, 48)
	for k in 40:
		var a := TAU * (k + 0.5) / 40.0
		var o := Vector2(sin(a), cos(a)) * 32.5
		b.box(Vector3(o.x, 99.8, o.y), Vector3(TAU * 32.5 / 40.0 + 0.1, 1.2, 0.6), td, rad_to_deg(a), true)
	b.cyl(Vector3(0, 104.6, 0), 50.0, 11.0, tw, true, 40)
	for k in 22:
		var a := TAU * (k + 0.5) / 22.0
		var o := Vector2(sin(a), cos(a)) * 25.05
		b.box(Vector3(o.x, 104.5, o.y), Vector3(1.3, 2.0, 0.5), K.DARK, rad_to_deg(a), false)
	# basamaklı taş koni çatı (ref: yatay basamak çizgileri) + madalyon + topuz
	var prof: Array = []
	var steps := 8
	for k in steps:
		var r0 := lerpf(27.5, 6.5, float(k) / steps)
		var r1 := lerpf(27.5, 6.5, float(k + 1) / steps)
		var y0 := 110.0 + k * 2.75
		prof.append(Vector2(r0 + 0.8, y0))
		prof.append(Vector2(r0 + 0.8, y0 + 0.5))
		prof.append(Vector2(r1 + 0.3, y0 + 2.75))
	prof.append(Vector2(6.8, 132.0))
	prof.append(Vector2(4.2, 133.8))
	prof.append(Vector2(0.0, 134.6))
	for i in prof.size():
		prof[i] = Vector2((prof[i] as Vector2).x, (prof[i] as Vector2).y - 110.0)
	K.lathe(b, 0.0, 110.0, 0.0, prof, tw.darkened(0.04), 40, true)
	b.cyl(Vector3(0, 110.3, 0), 58.0, 0.8, td, true, 40)
	b.box(Vector3(0, 121.5, -15.6), Vector3(9.0, 9.0, 5.0), tw, 0.0, true)   # madalyon yuvası (çatıdan çıkan dikey yüz)
	b.disc(Vector3(0, 121.5, -18.2), 7.6, 0.5, Color(0.9, 0.87, 0.8), 0.0, 24)
	b.disc(Vector3(0, 121.5, -18.45), 6.4, 0.2, Color(0.6, 0.22, 0.16), 0.0, 24)
	b.disc(Vector3(0, 121.5, -18.6), 5.4, 0.15, Color(0.9, 0.87, 0.8), 0.0, 24)
	b.kanji(Vector3(0, 121.5, -18.75), "土", 4.0, Color(0.42, 0.16, 0.12), 0.0)
	b.sphere(Vector3(0, 135.4, 0), Vector3(3.0, 2.0, 3.0), td, 12, true)
	b.cyl(Vector3(0, 138.0, 0), 0.5, 4.0, Color(0.3, 0.3, 0.32), false, 6)
	# sol (batı) mor başlıklı yan kule (ref), sağda dışa taşan turuncu başlıklı köşk
	b.cyl(Vector3(-29.0, 75.0, -6.0), 15.0, 50.0, tw.lightened(0.03), true, 24)
	for y in [62.0, 76.0, 90.0]:
		b.cyl(Vector3(-29.0, y, -6.0), 16.4, 0.8, td, true, 24)
		for a in [-1.9, -1.3, -0.7]:
			var o := Vector2(sin(a), cos(a)) * 7.55
			b.box(Vector3(-29.0 + o.x, y + 3.5, -6.0 + o.y), Vector3(1.2, 1.8, 0.5), K.DARK, rad_to_deg(a), false)
	K.cap(b, -29.0, 100.0, -6.0, 7.6, K.CAP_PURPLE, 7.0)
	K.lathe(b, 31.0, 76.0, -9.0, [Vector2(1.6, 0.0), Vector2(4.2, 5.0), Vector2(6.4, 9.0), Vector2(6.4, 9.2)], td, 20, true)   # konsol
	b.cyl(Vector3(31.0, 92.0, -9.0), 12.8, 14.0, tw.lightened(0.05), true, 22)
	for a in [0.9, 1.7, 2.5, 3.3]:
		var o := Vector2(sin(a), cos(a)) * 6.45
		b.box(Vector3(31.0 + o.x, 93.0, -9.0 + o.y), Vector3(1.2, 1.8, 0.5), K.DARK, rad_to_deg(a), false)
	K.cap(b, 31.0, 99.0, -9.0, 6.6, K.CAP_ORANGE, 5.6)
	K.lantern(b, -9.5, -33.0, 48.9)
	K.lantern(b, 9.5, -33.0, 48.9)
	await BuildSites._yield()
	# üst kapı + sahanlık (eski: y 50, n -34)
	b.box(Vector3(0, 53.6, -29.3), Vector3(8, 9.6, 1.0), K.DARK, 0, false)
	b.box(Vector3(0, 59.4, -29.6), Vector3(10.4, 0.9, 1.4), td, 0, false)
	# sahanlık masa tepesiyle aynı düzde (y 48.9): rampadan basamaksız yürünür (0.4 m basamağa bile oyuncu takılıyordu)
	b.box(Vector3(0, 48.45, -36.0), Vector3(18.0, 0.9, 11.0), STONE.darkened(0.12))
	LazyFx.g("KageHall").door(b, 0, -34.0, 50.0, "iwa", "[F] Gir: Tsuchikage Ofisi (Tsuchikage ile görüş, görevler)", 6.0)
	# masayı saran rampa yolu: batı-güneyden (200°) zeminden başlar, kuzey ve doğuyu dolaşıp üst sahanlığa (180°) çıkar
	var a0 := 200.0
	var a1 := 516.0   # 156°: sahanlık kutusunun (x -8..8) yanında biter; altına girerse oyuncu kutu kenarına takılıyordu
	var seg := 82
	var prev := Vector3.ZERO
	for k in seg + 1:
		var t := float(k) / seg
		var ad := lerpf(a0, a1, t)
		var y := lerpf(0.0, 48.8, t)   # masa tepesi (kaya üstü düzlük) yüksekliğinde biter
		var a := deg_to_rad(ad)
		var r := 0.0
		for q in 5:   # o yükseklikteki en dışa taşan yüzey
			r = maxf(r, K.rock_r(M, a + (q - 2) * 0.03, y + 0.5))
		var p := Vector3(sin(a) * (r + 3.0), y, cos(a) * (r + 3.0))
		dbg_ramp.append(p)
		if k > 0:
			var m := (prev + p) * 0.5
			var hz := Vector2(p.x - prev.x, p.z - prev.z).length()
			var dd := rad_to_deg(atan2(p.x - prev.x, p.z - prev.z))
			var pitch := -rad_to_deg(atan2(p.y - prev.y, hz))
			b.box(m - Vector3(0, 0.35, 0), Vector3(6.6, 0.7, hz + 0.25), STONE_D if k % 2 == 0 else STONE_D.lightened(0.05), dd - 180.0, true, Vector3(pitch, 0, 0))
			var out := Vector2(sin(a), cos(a))
			var po := m + Vector3(out.x, 0, out.y) * 3.2
			b.box(po + Vector3(0, 0.45, 0), Vector3(0.6, 0.9, hz + 0.3), STONE_D.darkened(0.1), dd - 180.0, true, Vector3(pitch, 0, 0))
			if k % 6 == 0:
				var dm := m - Vector3(out.x, 0, out.y) * 4.0
				b.box(dm + Vector3(0, 1.4, 0), Vector3(0.7, 2.8, 0.7), STONE_D, dd, true)   # rampa altı payanda (kayaya yaslı)
			if k % 10 == 5:
				K.lantern(b, po.x - out.x * 1.0, po.z - out.y * 1.0, m.y)
		prev = p
	await BuildSites._yield()
	# zemin kapısı (eski n -68): kayaya oyulmuş kapı bloğu, iki kaya payanda, kademeli lento, 土影 levhası, ahşap kanatlar
	for sx in [-1.0, 1.0]:
		K.rock(b, sx * 14.0, -0.5, -62.0, 6.5, 19.0, 300 + int(sx), STONE.darkened(0.1), 0.62, true)
	b.box(Vector3(0, 8.0, -61.0), Vector3(22.0, 16.0, 12.0), STONE_D, 0, true)     # kayaya giren kapı bloğu
	b.box(Vector3(0, 16.6, -66.0), Vector3(25.0, 1.6, 4.4), td, 0, false)
	b.box(Vector3(0, 18.0, -65.2), Vector3(19.0, 1.4, 3.0), td.lightened(0.04), 0, false)
	b.box(Vector3(0, 19.2, -64.6), Vector3(13.0, 1.2, 2.0), td, 0, false)
	K.cap(b, 0.0, 19.8, -64.6, 3.0, K.CAP_ORANGE, 2.6)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 8.6, 6.4, -67.6), Vector3(3.4, 12.8, 2.0), td.darkened(0.06), 0, true)
	b.box(Vector3(0, 13.4, -67.7), Vector3(14.0, 1.6, 2.2), td.darkened(0.1), 0, true)
	b.box(Vector3(0, 10.4, -68.9), Vector3(5.0, 2.2, 0.3), Color(0.9, 0.84, 0.72), 0, false)
	b.kanji(Vector3(0, 10.4, -69.1), "土影", 1.7, Color(0.42, 0.18, 0.12), 0)
	var dkw := Color(0.24, 0.15, 0.1)
	b.box(Vector3(0, 6.2, -66.6), Vector3(13.4, 12.4, 0.8), STONE.darkened(0.3), 0, true)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 2.05, 4.0, -67.1), Vector3(4.0, 8.0, 0.3), dkw.lightened(0.06 * (sx + 1.0)), 0, false)
		for q in 4:
			b.box(Vector3(sx * 2.05, 1.0 + q * 2.0, -67.28), Vector3(3.8, 0.18, 0.06), Color(0.18, 0.17, 0.16), 0, false)
		b.box(Vector3(sx * 0.55, 4.2, -67.3), Vector3(0.32, 0.32, 0.08), Color(0.55, 0.45, 0.3), 0, false, Vector3(0, 0, 45))
	b.box(Vector3(0, 8.35, -67.1), Vector3(8.6, 0.5, 0.4), dkw.darkened(0.2), 0, false)
	b.box(Vector3(0, 0.12, -67.9), Vector3(9.0, 0.24, 1.4), STONE.darkened(0.2), 0, true)
	LazyFx.g("KageHall").door(b, 0, -68.0, 0.0, "iwa", "[F] Gir: Tsuchikage Ofisi (Tsuchikage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "iwa", "front": -71.0, "hw": 36.0, "depth": 32.0, "climate": "rock", "stone": Color(0.62, 0.58, 0.52),
		"trim": Color(0.44, 0.4, 0.36), "acc": Color(0.58, 0.24, 0.17), "gate": Color(0.5, 0.44, 0.38), "kanji": "土", "terrace_h": 0.0})


# ------------------------------------------------------------------ dükkânlar + oyuncu evi (eski kapı noktalarında)
static func _shops(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	var lst: Array = BuildSites.SHOPS
	for e in SHOP_DOORS:
		var i := int(e[2])
		if i >= lst.size():
			continue
		var sh: Array = lst[i]
		var D := Vector2(float(e[0]), float(e[1]))
		var sd := 1.0 if i % 2 == 0 else -1.0
		var fd := _shop_face(D, sd, 10.6)
		var ti := int(e[3])
		var c := D - fd * (float(e[4]) + 1.4)
		var yaw := _yaw_to(fd)
		H.place(b, c.x, c.y, yaw, ti, rng, 2, false)
		var g := maxf(0.0, _gy(b, D.x, D.y))
		var col: Color = sh[2]
		var side := Vector2(fd.y, -fd.x)
		# kapı üstü noren (dükkân rengi) + ayaklı kanji tabela (kapının yanında)
		var fr := c + fd * (float(e[4]) + 0.12)
		for k in 4:
			var q := fr + side * (-1.5 + k * 1.0)
			b.box(Vector3(q.x, g + 2.75, q.y), Vector3(0.92, 0.9, 0.04), col, yaw, false)
		var sp := D + side * 3.2 - fd * 0.4
		for s in [-1.0, 1.0]:
			var pp: Vector2 = sp + side * s * 1.1
			b.box(Vector3(pp.x, g + 1.4, pp.y), Vector3(0.18, 2.8, 0.18), K.WOOD_D, yaw, false)
		b.box(Vector3(sp.x, g + 2.3, sp.y), Vector3(2.5, 1.0, 0.14), Color(0.94, 0.9, 0.8), yaw, false)
		var kp := sp + fd * 0.09
		b.kanji(Vector3(kp.x, g + 2.3, kp.y), String(sh[4]), 0.7, Color(0.14, 0.1, 0.08), yaw)
		var door := D
		b.interact(Vector3(door.x, g, door.y), 3.0, "enter", String(sh[1]), {"room": sh[0], "alias": sh[3], "vid": v["id"], "out": b.w(Vector3(door.x, g, door.y))})
	# oyuncu evi (Iwa doğumlular): kaya koni ev, kapı üstü isim levhası
	var HD := Vector2(HOME_DOOR[0], HOME_DOOR[1])
	var hfd := _shop_face(HD, 1.0, 10.3)
	var hc := HD - hfd * (5.95 + 1.2)
	var hyaw := _yaw_to(hfd)
	H.place(b, hc.x, hc.y, hyaw, ISHI_TO, rng, 1, false)
	var hg := maxf(0.0, _gy(b, HD.x, HD.y))
	var hp := hc + hfd * 6.2
	b.box(Vector3(hp.x, hg + 3.2, hp.y), Vector3(1.6, 0.5, 0.1), Color(0.9, 0.85, 0.7), hyaw, false)
	b.interact(Vector3(HD.x, hg, HD.y), 2.6, "enter", "[F] Evine gir (uyu, kaydet)", {"room": "home_player", "home_of": v["id"], "vid": v["id"], "out": b.w(Vector3(HD.x, hg, HD.y))})


## BuildSites._shop_row geometrisinden kapı yönü: kapı dükkân ekseninin yanında (sd tarafı, lat m), yüzü eksene dönük
static func _shop_face(D: Vector2, sd: float, lat: float) -> Vector2:
	var L := sqrt(maxf(1.0, D.length_squared() - lat * lat))
	var phi := rad_to_deg(atan2(D.x, D.y))
	var a := phi + rad_to_deg(atan2(sd * lat, L))
	return _u(a + 90.0) * sd


# ------------------------------------------------------------------ kaya kütleleri (oyma konutlu) + köprüler
static func _spires(b, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	# 2. tur (2026-12-05): orta / dış halkada kaya ormanı (anime: köy baştan sona oyma kaya iğneleri); kümelere yakın seçilir
	var specs := [[150.0, 330.0, 9, 12.0, 22.0, 50.0, 92.0], [360.0, 760.0, 30, 8.0, 18.0, 32.0, 78.0], [770.0, 950.0, 20, 8.0, 15.0, 28.0, 62.0]]
	var sd := 400
	for sp in specs:
		var want := int(sp[2])
		var tries := 0
		var made := 0
		while made < want and tries < 2500:
			tries += 1
			var a := rng.randf() * TAU
			var rr := rng.randf_range(float(sp[0]), float(sp[1]))
			var x := sin(a) * rr
			var n := cos(a) * rr
			var R := rng.randf_range(float(sp[3]), float(sp[4]))
			var dist := _district(x, n)
			if dist in ["market", "quarry", "mine", "farm"]:
				continue
			if rr > 340.0 and _cluster(x, n) < 0.05 and tries < 1800:
				continue   # önce mahalle öbeklerine (aralar meydan kalır, sonunda boş kalan yerlere de düşebilir)
			if Vector2(x, n).length() < 64.0 + R + 40.0:
				continue
			if _kept(x, n, R + 12.0) or _road_d(b, x, n) < R * 1.1 + 9.0 or not _free(b, x, n, R + 6.0):
				continue
			var bad := false
			for o in out:
				if Vector2(x - float(o["x"]), n - float(o["n"])).length() < R + float(o["R"]) + 13.0:
					bad = true
					break
			if bad:
				continue
			var Ht := rng.randf_range(float(sp[5]), float(sp[6]))
			sd += 1
			var col := STONE.darkened(rng.randf_range(0.0, 0.1)).lerp(Color(0.6, 0.52, 0.44), rng.randf_range(0.0, 0.35))
			var info := K.rock(b, x, -0.6, n, R, Ht, sd, col, rng.randf_range(0.5, 0.66))
			K.carve(b, info, rng, 1.0, 2)
			# tepede konutlar (ref: kaya konilerinden çıkan kuleler)
			var tr: float = info["top_r"]
			var ty: float = info["top"] - 0.2
			var tops := [ENTO, KASA, HASHIRA, ISHI_TO, DANGO, KAIDAN, HOKORA_TO]
			var nt := 1 if tr < 11.0 else (2 if tr < 15.0 else 3)
			for j in nt:
				var oa := rng.randf() * TAU
				var orr := 0.0 if nt == 1 else tr * 0.42
				var ti: int = tops[rng.randi() % tops.size()]
				if float(H.templates[ti]["w"]) * 0.5 + orr > tr + 0.5:
					ti = ENTO
				if float(H.templates[ti]["w"]) * 0.5 + orr > tr + 1.5:
					continue
				H.place_at(b, x + sin(oa) * orr, ty, n + cos(oa) * orr, rng.randf() * 360.0, ti, rng, made)
			out.append(info)
			made += 1
			if made % 3 == 0:
				await BuildSites._yield()
				if not is_instance_valid(b.root):
					return out
	# köprüler: her kütle en yakın 1-2 komşusuna (130 m içinde), iki yüzden yüksekte; uçlarda taş sahanlık + kayaya oyma kapı
	var links := {}
	for i in out.size():
		var A: Dictionary = out[i]
		var near: Array = []
		for j in out.size():
			if i == j:
				continue
			var B: Dictionary = out[j]
			var d := Vector2(float(B["x"]) - float(A["x"]), float(B["n"]) - float(A["n"])).length()
			if d < 140.0:
				near.append([d, j])
		near.sort_custom(func(p, q): return p[0] < q[0])
		for k in mini(2, near.size()):
			var j: int = near[k][1]
			var key := Vector2i(mini(i, j), maxi(i, j))
			if links.has(key):
				continue
			links[key] = true
			var B: Dictionary = out[j]
			var y := minf(float(A["Ht"]), float(B["Ht"])) * rng.randf_range(0.45, 0.62)
			var ab := atan2(float(B["x"]) - float(A["x"]), float(B["n"]) - float(A["n"]))
			var ba := ab + PI
			var pa := K.surf(A, ab, y, 1.6)
			var pb := K.surf(B, ba, y, 1.6)
			for e in [[A, ab, pa], [B, ba, pb]]:
				var inf: Dictionary = e[0]
				var aa: float = e[1]
				var deg := rad_to_deg(aa)
				b.box(K.surf(inf, aa, y - 0.3, 0.6), Vector3(5.0, 0.6, 3.6), STONE_D, deg, true)
				b.box(K.surf(inf, aa, y + 1.5, -0.5), Vector3(2.0, 3.0, 1.6), K.DARK, deg, false)
				b.box(K.surf(inf, aa, y + 3.2, -0.1), Vector3(3.0, 0.5, 1.0), STONE_D, deg, false)
			K.bridge(b, pa, pb, 3.0, clampf(pa.distance_to(pb) * 0.03, 0.4, 2.5))
			if dbg_bridges.size() < 40:   # test: köprü ortaları (dbg_iwa_shots LAND_BR=1 oyuncuyu üstlerine bırakır)
				dbg_bridges.append((pa + pb) * 0.5 - Vector3(0, clampf(pa.distance_to(pb) * 0.03, 0.4, 2.5), 0))
		if i % 4 == 3:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return out
	return out


# ------------------------------------------------------------------ Ichiba-dōri: kapı yolu boyunca pazar
static func _market(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	var cen := Vector2(float(v["x"]), float(v["y"]))
	var segs: Array = []
	for e in Game.road_segments_near(cen, float(v["r"])):
		var rd: Dictionary = Game.roads[e.x]
		if rd["kind"] != "road":
			continue
		var pa: Vector2 = (rd["pts"][e.y] as Vector2) - cen
		var pb: Vector2 = (rd["pts"][e.y + 1] as Vector2) - cen
		segs.append([pa, pb])
	var placed := 0
	var square_done := false
	for s in segs:
		var pa: Vector2 = s[0]
		var pb: Vector2 = s[1]
		var L := pa.distance_to(pb)
		if L < 1.0:
			continue
		var d := (pb - pa) / L
		var nr := Vector2(d.y, -d.x)
		var t := 0.0
		var k := 0
		while t < L:
			var q := pa + d * t
			var rq := q.length()
			if rq > 240.0 and rq < 960.0:
				if not square_done and absf(rq - 540.0) < 12.0:
					square_done = true
					_market_square(b, q, d, rng)
				for side in [-1.0, 1.0]:
					var fd: Vector2 = -nr * side
					if k % 4 == 3:
						var sp: Vector2 = q + nr * side * 9.5
						if not _kept(sp.x, sp.y, 4.0) and _road_d(b, sp.x, sp.y) > 5.5 and _free(b, sp.x, sp.y, 3.0):
							_stall(b, sp.x, sp.y, _yaw_to(fd), rng)
						continue
					var ti := _pick(MIX["market"], rng)
					var hd := float(H.templates[ti]["d"])
					var c: Vector2 = q + nr * side * (8.0 + hd * 0.5)
					if _kept(c.x, c.y, hd * 0.5) or not _free(b, c.x, c.y, hd * 0.4):
						continue
					if H.place(b, c.x, c.y, _yaw_to(fd), ti, rng, 3):
						placed += 1
			t += 13.0
			k += 1
		await BuildSites._yield()
		if not is_instance_valid(b.root):
			return


## Pazar tezgâhı (2026-12-05): köyün yemek / taş oyma tezgâhı (StreetStalls, Iwa tarzı: taş bloklu tezgâh, kalas çatı); ön yola bakar
static func _stall(b, x: float, n: float, yaw: float, rng: RandomNumberGenerator) -> void:
	var g := maxf(0.0, _gy(b, x, n))
	var yr := deg_to_rad(yaw)
	var fd := Vector2(-sin(yr), -cos(yr))
	var o: Vector3 = b.w(Vector3(x, g, n))
	var fw: Vector3 = b.w(Vector3(x + fd.x, g, n + fd.y)) - o
	STALLS.stall(b, STALLS.frame(o, fw), "iwa", absi(int(x * 7.0 + n * 13.0)) % 97, rng)
	b.add_solid(o, 3.0, 2.0, atan2(fw.x, fw.z))   # sonra konan fener / süs tezgâhın önüne düşmesin

## Pazar meydanı: döşeme halka, ortada kaya çeşme (yontulmuş taş kâse), çevresinde tezgâh halkası
static func _market_square(b, q: Vector2, d: Vector2, rng: RandomNumberGenerator) -> void:
	var g := maxf(0.0, _gy(b, q.x, q.y))
	_keep.append([q.x, q.y, 27.0])
	b.cyl(Vector3(q.x, g + 0.05, q.y), 52.0, 0.12, Color(0.6, 0.56, 0.5), false, 40)
	b.cyl(Vector3(q.x, g + 0.08, q.y), 46.0, 0.1, Color(0.66, 0.62, 0.56), false, 40)
	var side := Vector2(d.y, -d.x)
	var c := q + side * 15.0   # çeşme yolun kenarında (yol açık kalsın)
	K.lathe(b, c.x, g, c.y, [Vector2(4.2, 0.0), Vector2(4.4, 0.9), Vector2(3.9, 1.0), Vector2(3.9, 0.6), Vector2(0.0, 0.6)], STONE_D, 24, true)
	b.cyl(Vector3(c.x, g + 0.85, c.y), 7.6, 0.1, Color(0.3, 0.42, 0.48), false, 24)
	K.rock(b, c.x, g + 0.5, c.y, 1.5, 4.5, 911, STONE, 0.55, true)
	b.cyl(Vector3(c.x, g + 5.2, c.y), 2.4, 0.4, STONE_D, false, 12)
	for k in 8:
		var a := TAU * k / 8.0
		var p := q + Vector2(sin(a), cos(a)) * 19.0
		if _road_d(b, p.x, p.y) > 5.0 and _free(b, p.x, p.y, 2.5):
			_stall(b, p.x, p.y, rad_to_deg(a), rng)
	for s in [-1.0, 1.0]:
		var lp: Vector2 = q + side * s * 11.0
		K.lantern(b, lp.x, lp.y, g)


# ------------------------------------------------------------------ Kaji-machi: ergitme ocakları, kömür, cüruf
static func _forge(b, rng: RandomNumberGenerator) -> void:
	var spots := [[34.0, 560.0], [48.0, 690.0], [62.0, 600.0], [74.0, 760.0], [40.0, 830.0], [82.0, 560.0]]
	var made := 0
	for s in spots:
		var a := deg_to_rad(float(s[0]))
		var x := sin(a) * float(s[1])
		var n := cos(a) * float(s[1])
		var ok := false
		for t in 10:
			if not _kept(x, n, 22.0) and _road_d(b, x, n) > 24.0 and _free(b, x, n, 18.0):
				ok = true
				break
			x += rng.randf_range(-20.0, 20.0)
			n += rng.randf_range(-20.0, 20.0)
		if not ok:
			continue
		_smelter(b, x, n, rng.randf() * 360.0, rng)
		made += 1
		await BuildSites._yield()
		if not is_instance_valid(b.root):
			return


## Ergitme ocağı: şişe gövdeli taş fırın + küt baca (isli ağız), parlayan ağız, körük çatısı, kömür tepesi, cüruf, cevher arabası
static func _smelter(b, x: float, n: float, yaw: float, rng: RandomNumberGenerator) -> void:
	var g := maxf(0.0, _gy(b, x, n))
	_keep.append([x, n, 21.0])
	b.cyl(Vector3(x, g + 0.03, n), 40.0, 0.06, Color(0.34, 0.31, 0.29), false, 20)   # isli döküm avlusu
	K.lathe(b, x, g, n, [Vector2(6.8, 0.0), Vector2(7.0, 2.0), Vector2(6.4, 6.0), Vector2(4.6, 9.0), Vector2(2.6, 11.0), Vector2(2.4, 19.0),
		Vector2(2.9, 19.4), Vector2(2.9, 20.2), Vector2(0.0, 20.25)], Color(0.52, 0.47, 0.42), 20, true)
	b.cyl(Vector3(x, g + 20.26, n), 3.8, 0.05, K.DARK, false, 14)
	b.cyl(Vector3(x, g + 19.4, n), 6.2, 1.6, Color(0.2, 0.18, 0.17), false, 14)
	for k in 3:
		b.cyl(Vector3(x, g + 2.5 + k * 2.6, n), 14.4 - k * 1.2, 0.35, K.IRON, false, 20)
	var f := Builder.rot(0, -6.6, yaw)
	b.box(Vector3(x + f.x, g + 1.4, n + f.y), Vector3(2.6, 2.2, 1.2), Color(0.95, 0.5, 0.15), yaw, false)
	b.box(Vector3(x + f.x * 1.04, g + 2.7, n + f.y * 1.04), Vector3(3.4, 0.5, 1.0), K.STONE_D, yaw, false)
	# körük çatısı (yanında açık ahşap sundurma) + körük
	var s := Builder.rot(9.0, 0.0, yaw)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var o := Builder.rot(9.0 + sx * 2.6, sz * 2.6, yaw)
			b.box(Vector3(x + o.x, g + 1.8, n + o.y), Vector3(0.3, 3.6, 0.3), K.WOOD_D, yaw, true)
	b.box(Vector3(x + s.x, g + 3.75, n + s.y), Vector3(6.4, 0.25, 6.4), K.WOOD, yaw, false, Vector3(8, 0, 0))
	b.box(Vector3(x + s.x, g + 0.7, n + s.y), Vector3(2.2, 1.0, 1.4), Color(0.4, 0.28, 0.2), yaw, true)
	# kömür tepesi + cüruf + odun
	var c := Builder.rot(-10.0, 4.0, yaw)
	b.dome(Vector3(x + c.x, g, n + c.y), 7.0, 2.6, Color(0.14, 0.13, 0.13), 12)
	for k in 5:
		var o := Builder.rot(-6.0 + rng.randf_range(-3, 3), -9.0 + rng.randf_range(-2, 2), yaw)
		b.boulder(Vector3(x + o.x, g + 0.4, n + o.y), Vector3(1.8, 0.9, 1.5) * rng.randf_range(0.7, 1.3), Color(0.24, 0.22, 0.22), k + 3, true)
	var r := Builder.rot(4.0, -12.0, yaw)
	K.cart(b, x + r.x, n + r.y, yaw + 90.0, g, Color(0.5, 0.34, 0.26))
	b.box(Vector3(x + r.x + 3.0, g + 0.35, n + r.y), Vector3(1.8, 0.7, 0.9), K.IRON, yaw, true)   # örs kaidesi
	K.lantern(b, x - f.x * 1.6 + 3.0, n - f.y * 1.6, g)


# ------------------------------------------------------------------ Kōzan: kuzey yamacındaki madenler
static func _mines(b, rng: RandomNumberGenerator) -> void:
	var cx := 30.0
	var cn := 1005.0
	var info := K.rock(b, cx, -4.0, cn, 92.0, 78.0, 512, STONE.darkened(0.12), 0.5, true, 1.7, 0.85)
	var yard := Vector2(40.0, 812.0)
	_keep.append([yard.x, yard.y + 10.0, 72.0])
	await BuildSites._yield()
	var ports := [2.95, 3.14159, 3.33]
	var g := maxf(0.0, _gy(b, yard.x, yard.y))
	for k in ports.size():
		var a: float = ports[k]
		var p := K.surf(info, a, 4.0, 0.0)
		var pp := Vector2(p.x, p.z)
		var gy := maxf(0.0, _gy(b, pp.x, pp.y))
		var deg := rad_to_deg(a)
		# galeri ağzı: koyu tünel + ahşap kasa (iki dikme, kalın başlık, payandalar) + taş eşik
		var tp := K.surf(info, a, 0.0, -1.2)
		b.box(Vector3(tp.x, gy + 2.6, tp.z), Vector3(5.0, 5.2, 4.0), K.DARK, deg, false)
		var fp := K.surf(info, a, 0.0, 1.0)
		var side := Vector3(cos(a), 0, -sin(a))
		for s in [-1.0, 1.0]:
			b.box(Vector3(fp.x, gy + 2.8, fp.z) + side * s * 2.9, Vector3(0.7, 5.6, 0.7), K.WOOD_D, deg, true)
			b.box(Vector3(fp.x, gy + 4.4, fp.z) + side * s * 2.3, Vector3(0.3, 1.8, 0.3), K.WOOD_D, deg, false, Vector3(0, 0, 40.0 * s))
		b.box(Vector3(fp.x, gy + 5.9, fp.z), Vector3(7.4, 0.8, 0.9), K.WOOD_D, deg, true)
		b.box(Vector3(fp.x, gy + 6.6, fp.z), Vector3(2.4, 0.8, 0.12), Color(0.86, 0.8, 0.66), deg, false)
		b.kanji(Vector3(fp.x, gy + 6.6, fp.z) - Vector3(sin(a), 0, cos(a)) * -0.08, ["一", "二", "三"][k], 0.6, Color(0.2, 0.12, 0.1), deg + 180.0)
		# ray: galeriden avluya
		var dst := yard + Vector2(-14.0 + k * 14.0, 6.0)
		var mid := pp.lerp(dst, 0.5) + Vector2(rng.randf_range(-6, 6), 0)
		K.rail(b, [pp + Vector2(sin(a), cos(a)) * -1.0, mid, dst], gy)
		var cp := pp.lerp(mid, 0.6)
		K.cart(b, cp.x, cp.y, rad_to_deg(atan2(mid.x - pp.x, mid.y - pp.y)), maxf(0.0, _gy(b, cp.x, cp.y)))
		K.lantern(b, fp.x + side.x * 4.4, fp.z + side.z * 4.4, gy)
	# avlu: cevher yığınları, ahşap boşaltma bunkerleri, kuyu kulesi (dört ayak, çaprazlar, tepede makara), işçi ambarları
	b.box(Vector3(yard.x, g + 0.04, yard.y), Vector3(130.0, 0.08, 80.0), Color(0.36, 0.31, 0.27), 0.0, false)
	for k in 7:   # pasa tepeleri (havadan okunur koyu maden avlusu)
		b.dome(Vector3(yard.x - 58.0 + k * 19.0 + rng.randf_range(-3, 3), g, yard.y + 34.0 + rng.randf_range(-4, 4)), rng.randf_range(10.0, 15.0), rng.randf_range(3.5, 6.0), Color(0.3, 0.27, 0.24), 10)
	for k in 6:
		b.boulder(Vector3(yard.x - 30.0 + k * 11.0 + rng.randf_range(-2, 2), g + 1.0, yard.y - 12.0 + rng.randf_range(-3, 3)), Vector3(6.0, 2.6, 5.0) * rng.randf_range(0.7, 1.1), Color(0.34, 0.3, 0.27), k + 21, true)
	for k in 3:
		var hx := yard.x - 16.0 + k * 14.0
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				b.box(Vector3(hx + sx * 2.2, g + 2.5, yard.y + 6.0 + sz * 2.2), Vector3(0.4, 5.0, 0.4), K.WOOD_D, 0.0, true)
		b.box(Vector3(hx, g + 5.6, yard.y + 6.0), Vector3(5.4, 2.4, 5.4), K.WOOD, 0.0, true)
		b.box(Vector3(hx, g + 4.1, yard.y + 6.0), Vector3(2.0, 0.8, 2.0), K.WOOD_D, 0.0, false, Vector3(0, 45, 0))
	var hf := Vector2(-110.0, 870.0)
	var hg := maxf(0.0, _gy(b, hf.x, hf.y))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(Vector3(hf.x + sx * 3.2, hg + 8.0, hf.y + sz * 3.2), Vector3(0.6, 16.4, 0.6), K.WOOD_D, 0.0, true, Vector3(sz * 6.0, 0, -sx * 6.0))
	for y in [4.0, 9.0, 13.5]:
		b.box(Vector3(hf.x, hg + y, hf.y), Vector3(7.4, 0.4, 7.4), K.WOOD, 0.0, false)
	b.cyl(Vector3(hf.x, hg + 17.0, hf.y), 0.6, 4.0, K.IRON, false, 8)
	b.sphere(Vector3(hf.x, hg + 17.6, hf.y), Vector3(4.6, 4.6, 0.6), K.IRON, 14)
	b.cyl(Vector3(hf.x, hg + 0.6, hf.y), 7.0, 1.2, STONE_D, true, 16)
	b.cyl(Vector3(hf.x, hg + 1.22, hf.y), 5.6, 0.05, K.DARK, false, 16)
	K.rail(b, [hf + Vector2(4.0, -2.0), yard + Vector2(-30.0, 4.0)], hg)


# ------------------------------------------------------------------ Ishikiriba: batı yamacındaki taş ocağı
static func _quarry(b, rng: RandomNumberGenerator) -> void:
	var qx := -1005.0
	var qn := 30.0
	K.rock(b, qx - 30.0, -4.0, qn, 70.0, 74.0, 613, STONE.darkened(0.08), 0.55, true, 0.9, 1.7)
	await BuildSites._yield()
	# basamak basamak kesilmiş ocak yüzü (doğuya, köye bakar): 4 kesim basamağı, yüzlerinde matkap izleri
	var fresh := Color(0.66, 0.62, 0.57)
	for s in [-1.0, 1.0]:   # ocağı iki yandan çerçeveleyen kaba kaya yanakları (kesim kayanın içine girmiş görünsün)
		K.rock(b, qx + 22.0, -2.0, qn + s * 56.0, 17.0, 38.0, 620 + int(s), STONE.darkened(0.1), 0.6, true)
	for k in 4:
		var x := qx + 12.0 + k * 13.0
		var h := 34.0 - k * 8.0
		var wdt := 104.0 - k * 14.0
		var g := maxf(0.0, _gy(b, x, qn))
		b.box(Vector3(x, h * 0.5 - 1.0, qn), Vector3(13.2, h + 2.0, wdt), fresh.darkened(0.04 * k), 0.0, true)
		b.box(Vector3(x - 1.0, h - 0.9, qn), Vector3(11.0, 0.2, wdt - 2.0), DUST, 0.0, false)
		var z := -wdt * 0.5 + 3.0
		while z < wdt * 0.5 - 2.0:
			b.box(Vector3(x + 6.62, h * 0.5 - 1.0, qn + z), Vector3(0.06, h * 0.9, 0.18), Color(0.5, 0.46, 0.42), 0.0, false)
			z += rng.randf_range(1.8, 3.4)
		# basamaklar arası ahşap rampa
		var rz := qn - wdt * 0.5 + 8.0 + k * 6.0
		var x0 := x + 6.6
		var top := h - 8.0 if k < 3 else 0.0
		b.box(Vector3(x0 + 6.0, (h + top) * 0.5 - 0.2, rz), Vector3(3.0, 0.3, 14.6), K.WOOD, 90.0, true, Vector3(-rad_to_deg(atan2(h - top, 12.0)), 0, 0))
	var fx := qx + 76.0
	# ocak avlusu (2. tur: havadan okunsun): geniş açık okra toz zemin + moloz tepeleri; evler / dağınık kaya bu alana girmez
	b.box(Vector3(fx + 55.0, 0.04, qn), Vector3(150.0, 0.08, 200.0), Color(0.64, 0.55, 0.43), 0.0, false)
	b.box(Vector3(fx + 25.0, 0.06, qn), Vector3(70.0, 0.08, 110.0), DUST, 0.0, false)
	_keep.append([fx + 55.0, qn, 82.0])
	for k in 8:
		var hp := Vector2(fx + rng.randf_range(70.0, 125.0), qn + rng.randf_range(-90.0, 90.0))
		b.dome(Vector3(hp.x, 0.0, hp.y), rng.randf_range(9.0, 16.0), rng.randf_range(3.0, 6.0), Color(0.6, 0.56, 0.5).darkened(rng.randf_range(0.0, 0.1)), 10)
		for j in 4:
			b.boulder(Vector3(hp.x + rng.randf_range(-6, 6), 0.5, hp.y + rng.randf_range(-6, 6)), Vector3(1.6, 1.0, 1.3) * rng.randf_range(0.6, 1.3), fresh.darkened(0.08), j + k, true, rng.randf() * 360.0)
	# kesme blok yığınları
	for k in 30:
		var bx := fx + rng.randf_range(6.0, 110.0)
		var bn := qn + rng.randf_range(-90.0, 90.0)
		if not _free(b, bx, bn, 3.0):
			continue
		var y := 0.0
		for j in rng.randi_range(1, 3):
			var s := Vector3(rng.randf_range(2.0, 3.6), rng.randf_range(1.2, 2.0), rng.randf_range(1.6, 2.6))
			b.box(Vector3(bx + rng.randf_range(-0.3, 0.3), y + s.y * 0.5, bn), s, fresh.darkened(rng.randf_range(0.0, 0.12)), rng.randf_range(-15, 15), true)
			y += s.y
	# ahşap vinçler (direk + eğik bom + halat + asılı blok)
	for k in 3:
		var vx := fx + 4.0 + k * 3.0
		var vn := qn - 34.0 + k * 34.0
		b.cyl(Vector3(vx, 9.0, vn), 0.8, 18.0, K.WOOD_D, true, 8)
		b.box(Vector3(vx - 5.0, 15.0, vn), Vector3(0.5, 0.5, 14.0), K.WOOD, 90.0, false, Vector3(-28, 0, 0))
		b.box(Vector3(vx - 11.2, 11.0, vn), Vector3(0.08, 8.0, 0.08), K.ROPE, 0.0, false)
		b.box(Vector3(vx - 11.2, 6.2, vn), Vector3(2.6, 1.6, 1.8), fresh, 12.0, false)
		for s in [-1.0, 1.0]:
			b.box(Vector3(vx + 4.0, 8.5, vn + s * 4.0), Vector3(0.07, 0.07, 19.0), K.ROPE, 0.0, false, Vector3(64, s * 40.0, 0))
		b.box(Vector3(vx, 0.6, vn), Vector3(3.0, 1.2, 3.0), STONE_D, 0.0, true)
	# taşçı tezgâhları: yarım yontulmuş fener ve heykel blokları, keski tezgâhı
	for k in 4:
		var mx := fx + 34.0 + k * 5.0
		var mn := qn - 20.0 + (k % 2) * 40.0
		b.box(Vector3(mx, 0.45, mn), Vector3(2.4, 0.9, 1.4), K.WOOD, 0.0, true)
		K.lathe(b, mx, 0.9, mn, [Vector2(0.5, 0.0), Vector2(0.4, 0.8), Vector2(0.7, 0.9), Vector2(0.7, 1.4), Vector2(0.0, 1.5)], fresh, 10, false)
	K.rock(b, fx + 46.0, 0.0, qn + 6.0, 3.2, 9.0, 640, fresh.darkened(0.1), 0.7, true)   # yontulmaya başlanmış dev blok
	for k in 3:
		K.cart(b, fx + 20.0 + k * 8.0, qn + 50.0, 0.0, 0.0, fresh)


# ------------------------------------------------------------------ Dandan-batake: güney teras tarlaları + vadi tarlaları
static func _terraces(b, rng: RandomNumberGenerator) -> void:
	var soil := Color(0.44, 0.34, 0.24)
	var wall := Color(0.52, 0.48, 0.43)
	var cnt := 0
	for row in 5:
		var r0 := 792.0 + row * 44.0
		var top := 1.2 + row * 1.6
		var ang := 143.0
		while ang < 212.0:
			var segw := 38.0
			var am := ang + rad_to_deg(segw * 0.5 / r0)
			var u := _u(am)
			var c := u * (r0 + 20.0)
			var yaw := am - 180.0
			var gy := _gy(b, c.x, c.y)
			if gy < top - 0.4 and not _kept(c.x, c.y, 24.0) and _road_d(b, c.x, c.y) > 24.0:
				# dolgu + istinat duvarı (önde taş örgü), üstte toprak, ekin sıraları ya da meyve bahçesi
				b.box(Vector3(c.x, top * 0.5 - 0.5, c.y), Vector3(segw, top + 1.0, 42.0), wall.darkened(rng.randf_range(0, 0.06)), yaw, true)
				var fw := Builder.rot(0, -20.6, yaw)
				var j := -segw * 0.5 + 1.2
				while j < segw * 0.5 - 0.5:
					var o := Builder.rot(j, -21.02, yaw)
					b.box(Vector3(c.x + o.x, top * 0.5, c.y + o.y), Vector3(0.06, top - 0.2, 0.06), wall.darkened(0.25), yaw, false)
					j += rng.randf_range(1.2, 2.2)
				b.box(Vector3(c.x, top + 0.02, c.y), Vector3(segw - 1.0, 0.12, 40.0), soil, yaw, false)
				if (row + cnt) % 3 == 2:
					_orchard(b, c, yaw, top, segw, rng)
				else:
					_crop_rows(b, c, yaw, top, segw, rng)
				# terasın yanında taş basamak (bir alttaki sıradan çıkış)
				var so := Builder.rot(-segw * 0.5 + 1.5, -21.8, yaw)
				for s in 3:
					b.box(Vector3(c.x + so.x, (top / 3.0) * (s + 1) * 0.5, c.y + so.y), Vector3(2.0, (top / 3.0) * (s + 1), 0.9), wall, yaw, true)
					so += Builder.rot(0, 0.9, yaw)
				cnt += 1
				if cnt % 6 == 0:
					await BuildSites._yield()
					if not is_instance_valid(b.root):
						return
			ang += rad_to_deg((segw + 1.0) / r0)
	# vadi tabanı tarlaları (zeminde): FarmKit sebze parselleri, aralarında taş set
	var made := 0
	for k in 60:
		if made >= 16:
			break
		var a := deg_to_rad(rng.randf_range(148.0, 210.0))
		var rr := rng.randf_range(570.0, 750.0)
		var x := sin(a) * rr
		var n := cos(a) * rr
		var yaw := rad_to_deg(a)
		if _kept(x, n, 20.0) or _road_d(b, x, n) < 20.0 or not _free(b, x, n, 16.0):
			continue
		FK.veg(b, x, n, yaw, 24.0, 16.0, rng)
		b.add_solid(b.w(Vector3(x, 0, n)), 12.5, 8.5, deg_to_rad(-yaw))
		for s in [-1.0, 1.0]:
			var o := Builder.rot(0, s * 8.6, yaw)
			b.box(Vector3(x + o.x, 0.3, n + o.y), Vector3(25.0, 0.6, 0.7), wall, yaw, false)
		made += 1


static func _crop_rows(b, c: Vector2, yaw: float, top: float, segw: float, rng: RandomNumberGenerator) -> void:
	var green := Color(0.4, 0.56, 0.26).lerp(Color(0.6, 0.58, 0.26), rng.randf())
	var rows := int((segw - 3.0) / 2.2)
	for i in rows:
		var o := Builder.rot(-segw * 0.5 + 2.0 + i * 2.2, 0, yaw)
		b.box(Vector3(c.x + o.x, top + 0.2, c.y + o.y), Vector3(0.7, 0.3, 36.0), Color(0.36, 0.27, 0.19), yaw, false)
		b.box(Vector3(c.x + o.x, top + 0.55, c.y + o.y), Vector3(0.9, 0.5, 35.0), green.darkened(0.08 * (i % 2)), yaw, false)


static func _orchard(b, c: Vector2, yaw: float, top: float, segw: float, rng: RandomNumberGenerator) -> void:
	var fruit: Color = [Color(0.85, 0.45, 0.18), Color(0.8, 0.2, 0.15), Color(0.9, 0.75, 0.25)][rng.randi() % 3]
	var i := -segw * 0.5 + 4.0
	while i < segw * 0.5 - 3.0:
		var j := -15.0
		while j < 16.0:
			var o := Builder.rot(i + rng.randf_range(-0.5, 0.5), j, yaw)
			var p := Vector3(c.x + o.x, top, c.y + o.y)
			var s := rng.randf_range(0.8, 1.15)
			b.cyl(p + Vector3(0, 1.1 * s, 0), 0.32 * s, 2.2 * s, K.WOOD_D, false, 6)
			b.sphere(p + Vector3(0, 2.9 * s, 0), Vector3(3.0, 2.2, 3.0) * s, Color(0.3, 0.46, 0.22), 8)
			b.sphere(p + Vector3(0.6, 3.4 * s, 0.4), Vector3(1.9, 1.5, 1.9) * s, Color(0.36, 0.54, 0.26), 7)
			for f in 3:
				var fa := rng.randf() * TAU
				b.sphere(p + Vector3(cos(fa) * 1.3 * s, 2.6 * s, sin(fa) * 1.3 * s), Vector3(0.3, 0.3, 0.3), fruit, 5)
			j += 6.0
		i += 6.5


# ------------------------------------------------------------------ Enshūjō: antrenman sahası (güneybatı)
static func _training(b, rng: RandomNumberGenerator) -> void:
	var c := Vector2(-560.0, -360.0)
	if _road_d(b, c.x, c.y) < 30.0:
		c += Vector2(40.0, 30.0)
	b.box(Vector3(c.x, 0.04, c.y), Vector3(72.0, 0.08, 52.0), Color(0.6, 0.5, 0.4), 30.0, false)
	b.add_solid(b.w(Vector3(c.x, 0, c.y)), 36.0, 26.0, deg_to_rad(-30.0))
	for k in 5:   # kütük direkler (taijutsu)
		var o := Builder.rot(-16.0 + k * 4.0, -16.0, 30.0)
		b.cyl(Vector3(c.x + o.x, 1.0, c.y + o.y), 0.8, 2.0 + (k % 2) * 0.6, K.WOOD, true, 10)
		b.box(Vector3(c.x + o.x, 1.4, c.y + o.y), Vector3(0.9, 0.12, 0.9), K.ROPE, 0, false)
	for k in 3:   # hedef tahtaları
		var o := Builder.rot(14.0 + k * 5.0, 18.0, 30.0)
		b.box(Vector3(c.x + o.x, 1.4, c.y + o.y), Vector3(0.2, 2.8, 0.2), K.WOOD_D, 30.0, true)
		b.disc(Vector3(c.x + o.x, 2.4, c.y + o.y - 0.2), 1.5, 0.12, Color(0.88, 0.84, 0.74), 30.0, 16)
		b.disc(Vector3(c.x + o.x, 2.4, c.y + o.y - 0.28), 0.8, 0.1, Color(0.7, 0.2, 0.15), 30.0, 12)
	for k in 6:   # tırmanma / doton kaya sütunları
		var o := Builder.rot(rng.randf_range(-28, 28), rng.randf_range(-6, 12), 30.0)
		K.rock(b, c.x + o.x, -0.3, c.y + o.y, rng.randf_range(1.8, 3.2), rng.randf_range(6.0, 14.0), 700 + k, STONE.darkened(0.05), 0.6, true)
	# gölgelik + silah sehpası
	var s := Builder.rot(30.0, -20.0, 30.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var o := Builder.rot(30.0 + sx * 3.0, -20.0 + sz * 2.4, 30.0)
			b.box(Vector3(c.x + o.x, 1.5, c.y + o.y), Vector3(0.3, 3.0, 0.3), K.WOOD_D, 30.0, true)
	b.box(Vector3(c.x + s.x, 3.1, c.y + s.y), Vector3(7.0, 0.25, 5.6), K.WOOD, 30.0, false, Vector3(-8, 0, 0))
	b.box(Vector3(c.x + s.x, 0.9, c.y + s.y), Vector3(3.0, 1.8, 0.4), K.WOOD, 30.0, true)
	for sx in [-1.0, 1.0]:
		var l := Builder.rot(sx * 38.0, 0.0, 30.0)
		K.lantern(b, c.x + l.x, c.y + l.y)


# ------------------------------------------------------------------ konut dokusu
static func _houses(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	# mahalle kümeleri (ref: kule evler birbirine yaslı sık öbekler; aralarda açık taş meydan / yol): çekirdek tamamen sık,
	# dışarıda düşük frekanslı küme gürültüsü > eşik olan yerler sık, aralar çok seyrek
	var dens := clampf(sqrt(Builder.house_density() / 0.5), 0.7, 1.4)
	var R := 960.0
	var count := 0
	var cells: Array = []
	var x := -R
	while x <= R:
		var n := -R
		while n <= R:
			var rr := Vector2(x, n).length()
			if rr > 70.0 and rr < R:
				cells.append(Vector2(x, n))
			n += (14.5 if rr < 330.0 else 18.5) / dens
		x += (14.5 if absf(x) < 330.0 else 18.5) / dens
	for i in cells.size():
		var p: Vector2 = cells[i] + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
		var dist := _district(p.x, p.y)
		if dist in FILL_D:
			continue   # bu bölgeler sokak / blok dolgusuyla kuruldu
		var keep_p := {"core": 0.97, "res": 0.85, "forge": 0.6, "mine": 0.35, "quarry": 0.3, "farm": 0.25, "market": 0.6}.get(dist, 0.5) as float
		if dist != "core":
			var cl := _cluster(p.x, p.y)
			if cl < 0.18:
				keep_p *= 0.3
			elif cl < 0.32:
				keep_p *= 0.75
			if dist != "farm" and _road_d(b, p.x, p.y) < 26.0:
				keep_p = maxf(keep_p, 0.85)   # sokak cephesi dolu (yol boyu sıra evler)
		if rng.randf() > keep_p:
			continue
		var ti := _pick(MIX[dist], rng)
		var t: Dictionary = H.templates[ti]
		if _kept(p.x, p.y, maxf(float(t["w"]), float(t["d"])) * 0.5 + 2.0):
			continue
		if not _free(b, p.x, p.y, minf(float(t["w"]), float(t["d"])) * 0.42):
			continue
		# önü en yakın sokağa (60 m içinde), yoksa merkeze
		var fd := -p.normalized()
		var wp: Vector3 = b.w(Vector3(p.x, 0, p.y))
		var best := 60.0
		for e in Game.road_segments_near(Vector2(wp.x, -wp.z), 60.0):
			var rd: Dictionary = Game.roads[e.x]
			var pa: Vector2 = rd["pts"][e.y]
			var pb: Vector2 = rd["pts"][e.y + 1]
			var q := Vector2(wp.x, -wp.z)
			var cp := Geometry2D.get_closest_point_to_segment(q, pa, pb)
			var dd := cp.distance_to(q)
			if dd < best and dd > 0.5:
				best = dd
				fd = (cp - q) / dd
		var yaw := _yaw_to(fd) + rng.randf_range(-8.0, 8.0)
		var sector := absi(hash(Vector2i(floori(p.x / 180.0), floori(p.y / 180.0)))) % 5
		if H.place(b, p.x, p.y, yaw, ti, rng, sector):
			count += 1
			if count % 24 == 0:
				await BuildSites._yield()
				if not is_instance_valid(b.root):
					return
	print("IWA evler: %d" % count)


## Açık zemin: kaya çıkıntıları (küçük aşınmış kaya), dağınık kaya / moloz, kuru çalı, toz lekeleri (boş beyaz meydan kalmasın).
## Yol üstü, saha alanları ve ev / yapı oturan yerler atlanır. Kayalar Builder.boulder (çarpışma kendi gövdesi), çalı çarpışmasız.
static func _scatter(b, rng: RandomNumberGenerator) -> void:
	var cnt := [0, 0, 0]
	var step := 15.0
	var x := -950.0
	var shrub := [Color(0.44, 0.42, 0.27), Color(0.5, 0.45, 0.3), Color(0.38, 0.4, 0.26)]
	while x <= 950.0:
		var n := -950.0
		while n <= 950.0:
			var p := Vector2(x + rng.randf_range(-6.0, 6.0), n + rng.randf_range(-6.0, 6.0))
			n += step
			var rr := p.length()
			if rr < 90.0 or rr > 945.0:
				continue
			var dist := _district(p.x, p.y)
			if dist == "farm" and rr > 770.0:
				continue
			if _kept(p.x, p.y, 4.0) or _road_d(b, p.x, p.y) < 7.0 or not _free(b, p.x, p.y, 4.5):
				continue
			var g := _gy(b, p.x, p.y)
			var roll := rng.randf()
			var stone := STONE.darkened(rng.randf_range(0.0, 0.14)).lerp(Color(0.6, 0.52, 0.44), rng.randf_range(0.0, 0.4))
			if roll < 0.035 and _free(b, p.x, p.y, 9.0) and _road_d(b, p.x, p.y) > 12.0:
				# kaya çıkıntısı (alçak aşınmış kaya; tırmanılır)
				K.rock(b, p.x, g - 0.5, p.y, rng.randf_range(2.6, 5.0), rng.randf_range(4.0, 11.0), 1200 + cnt[0], stone, rng.randf_range(0.45, 0.7), true, rng.randf_range(0.8, 1.3), rng.randf_range(0.8, 1.3), false)
				cnt[0] += 1
			elif roll < 0.3:
				var m := 1 + rng.randi() % 3
				for k in m:
					var s := rng.randf_range(0.5, 2.2) * (1.0 if k == 0 else 0.6)
					var o := Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
					b.boulder(Vector3(p.x + o.x, g + s * 0.25, p.y + o.y), Vector3(s * 1.3, s * 0.8, s), stone, rng.randi() % 16, true, rng.randf() * 360.0)
					cnt[1] += 1
			elif roll < 0.46:
				var m := 2 + rng.randi() % 3
				var c: Color = shrub[rng.randi() % 3]
				for k in m:
					var s := rng.randf_range(0.7, 1.4)
					b.sphere(Vector3(p.x + rng.randf_range(-1.2, 1.2), g + s * 0.3, p.y + rng.randf_range(-1.2, 1.2)), Vector3(s, s * 0.7, s), c.darkened(rng.randf_range(0.0, 0.12)), 5)
				cnt[2] += 1
			elif roll < 0.53:
				b.cyl(Vector3(p.x, g + 0.025, p.y), rng.randf_range(6.0, 14.0), 0.05, DUST.darkened(rng.randf_range(0.04, 0.14)), false, 10)
		x += step
		if int(x) % 90 == 0:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return
	print("IWA zemin: %d cikinti, %d kaya, %d cali" % cnt)


const FILL_D := ["core", "res", "forge", "market"]


## Kaya kütlesinin (yerel) taban dairesine girmiyor mu (evler kayanın dibine yaslanabilir)
static func _off_rock(spires: Array, x: float, n: float, pad: float) -> bool:
	for sp in spires:
		var dx := x - float(sp["x"])
		var dn := n - float(sp["n"])
		var rr := float(sp["R"]) * 1.05 * maxf(float(sp["sx"]), float(sp["sz"])) + float(sp["amp"]) + pad
		if dx * dx + dn * dn < rr * rr:
			return false
	return true


## Bölge karışımından (MIX) ölçüye sığan tip: en çok maxw x maxw (sıra ev / blok arsası)
static func _pick_fit(dist: String, maxw: float, rng: RandomNumberGenerator) -> int:
	var ti := -1
	for t in 8:
		ti = _pick(MIX[dist], rng)
		var T: Dictionary = H.templates[ti]
		if float(T["w"]) <= maxw and float(T["d"]) <= maxw:
			return ti
	return -1


## Sokak cepheleri: her yol iki yandan 1 m adımlarla yürünür; ön cephe yola bakan evler bitişik sıra halinde (5-7 evde bir ara sokak).
## Evin yoldan uzaklığı yolun gerçek kenarına göre ayarlanır (Game.road_edge_dist).
static func _street_rows(b, v: Dictionary, spires: Array) -> void:
	var rng := BuildSites._rng(95)
	var count := 0
	var R := 935.0
	var cw: Vector3 = b.w(Vector3.ZERO)
	var org := Vector2(cw.x, -cw.z)
	for rd in Game.roads:
		var pts: PackedVector2Array = rd["pts"]
		var loc: Array = []
		var near := false
		for p in pts:
			var q := p - org
			loc.append(q)
			if q.length() < R:
				near = true
		if not near:
			continue
		for s in [-1.0, 1.0]:
			var next := rng.randf_range(0.0, 6.0)
			var acc := 0.0
			var run := 0
			for i in loc.size() - 1:
				var p0: Vector2 = loc[i]
				var p1: Vector2 = loc[i + 1]
				var seg := p0.distance_to(p1)
				if seg < 0.01:
					continue
				var tdir := (p1 - p0) / seg
				var nrm: Vector2 = Vector2(-tdir.y, tdir.x) * s
				var u := 0.0
				while u < seg:
					var pos := acc + u
					u += 1.0
					if pos < next:
						continue
					var c := p0 + tdir * (u - 1.0)
					var rr := c.length()
					var dist := _district(c.x, c.y)
					if rr < 100.0 or rr > R or not dist in FILL_D:
						next = pos + 6.0
						continue
					var ti := _pick_fit(dist, 13.0, rng)
					if ti < 0:
						next = pos + 3.0
						continue
					var T: Dictionary = H.templates[ti]
					var w := float(T["w"])
					var dp := float(T["d"])
					# yol kenarından 1 m geride ön cephe
					var off := 3.0
					var ok := false
					while off < 16.0:
						var fq: Vector2 = c + nrm * off
						var fw: Vector3 = b.w(Vector3(fq.x, 0, fq.y))
						if Game.road_edge_dist(fw.x, fw.z) > 1.0:
							ok = true
							break
						off += 1.0
					var q: Vector2 = c + nrm * (off + dp * 0.5)
					if not ok or _kept(q.x, q.y, maxf(w, dp) * 0.5 + 1.0) or not _off_rock(spires, q.x, q.y, maxf(w, dp) * 0.5):
						next = pos + 4.0
						continue
					var sector := absi(hash(Vector2i(floori(q.x / 180.0), floori(q.y / 180.0)))) % 5
					if H.place(b, q.x, q.y, _yaw_to(-nrm) + rng.randf_range(-2.0, 2.0), ti, rng, sector):
						count += 1
						run += 1
						next = pos + w + rng.randf_range(0.3, 1.2)
						if run >= rng.randi_range(5, 7):
							next += rng.randf_range(4.0, 7.0)   # ara sokak
							run = 0
						if count % 16 == 0:
							await BuildSites._yield()
							if not is_instance_valid(b.root):
								return
					else:
						next = pos + 3.0
				acc += seg
	print("IWA sokak evleri: %d" % count)


## Blok içi: 15 m sarsıntılı ızgara, en yakın yola bakan taş evler; 45 m'lik iri hücrelerin ~%12'si avlu / küçük meydan
## (döşeme + fener). Kaya kütlelerinin dibine kadar dolar; ekonomik avlular / meydanlar (_keep) boş kalır.
static func _block_fill(b, v: Dictionary, spires: Array) -> void:
	var rng := BuildSites._rng(96)
	var count := 0
	var STEP := 15.0
	var R := 925.0
	var lim := int(R / STEP)
	var cw: Vector3 = b.w(Vector3.ZERO)
	var org := Vector2(cw.x, -cw.z)
	var yards := {}
	for gi in range(-lim, lim + 1):
		for gj in range(-lim, lim + 1):
			var x := gi * STEP + rng.randf_range(-2.5, 2.5)
			var n := gj * STEP + rng.randf_range(-2.5, 2.5)
			var rr := Vector2(x, n).length()
			if rr < 95.0 or rr > R:
				continue
			var dist := _district(x, n)
			if not dist in FILL_D:
				continue
			var ck := Vector2i(floori(x / 45.0), floori(n / 45.0))
			if absi(hash(ck * 7 + Vector2i(5, 2))) % 100 < 12:
				if not yards.has(ck):
					yards[ck] = true
					var yc := Vector2((ck.x + 0.5) * 45.0, (ck.y + 0.5) * 45.0)
					var yw: Vector3 = b.w(Vector3(yc.x, 0, yc.y))
					if Game.road_edge_dist(yw.x, yw.z) > 8.0 and not _kept(yc.x, yc.y, 4.0) and _off_rock(spires, yc.x, yc.y, 4.0):
						b.cyl(Vector3(yc.x, _gy(b, yc.x, yc.y) + 0.06, yc.y), 16.0, 0.08, Color(0.5, 0.47, 0.43), false, 12)   # avlu döşemesi
						K.lantern(b, yc.x, yc.y, _gy(b, yc.x, yc.y))
				continue
			var ti := _pick_fit(dist, 13.5, rng)
			if ti < 0:
				continue
			var T: Dictionary = H.templates[ti]
			var hr := maxf(float(T["w"]), float(T["d"])) * 0.5
			if _kept(x, n, hr + 1.0) or not _off_rock(spires, x, n, hr * 0.8):
				continue
			var wq: Vector3 = b.w(Vector3(x, 0, n))
			if Game.road_edge_dist(wq.x, wq.z) < hr + 1.5:
				continue
			if not b.area_free(Vector2(wq.x, wq.z), hr * 0.8):
				continue
			var m := Vector2(wq.x, -wq.z)
			var best := Vector2.INF
			var bd := 1e9
			for e in Game.road_segments_near(m, 120.0):
				var pts: PackedVector2Array = Game.roads[e.x]["pts"]
				var q := Geometry2D.get_closest_point_to_segment(m, pts[e.y], pts[e.y + 1])
				var dd := q.distance_to(m)
				if dd < bd:
					bd = dd
					best = q
			var fd := -Vector2(x, n).normalized() if best == Vector2.INF else (best - m).normalized()
			var sector := absi(hash(Vector2i(floori(x / 180.0), floori(n / 180.0)))) % 5
			if H.place(b, x, n, _yaw_to(fd) + rng.randf_range(-6.0, 6.0), ti, rng, sector):
				count += 1
				if count % 16 == 0:
					await BuildSites._yield()
					if not is_instance_valid(b.root):
						return
	print("IWA blok evleri: %d" % count)


## Zemin boyası: köyün ağarmış döşemesini kırmak için 22.5 m'lik hücrelere koyu gri-okra döşeme / sıkışmış toprak plakaları.
## Yalnız yola değmeyen (köşeleri + merkezi yol kenarından > 0.8 m) hücreler; bölgeye göre ton (çekirdek taş, dış toprak).
static func _ground_tint(b) -> void:
	var rng := BuildSites._rng(97)
	var S := 22.5
	var lim := int(930.0 / S)
	var cnt := 0
	for gi in range(-lim, lim + 1):
		for gj in range(-lim, lim + 1):
			var c := Vector2((gi + 0.5) * S, (gj + 0.5) * S)
			var rr := c.length()
			if rr > 925.0 or rr < 70.0:
				continue
			var dist := _district(c.x, c.y)
			if dist == "farm" or dist == "quarry" or _kept(c.x, c.y, -6.0):
				continue
			var ok := true
			for o in [Vector2.ZERO, Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
				var q: Vector2 = c + o * S
				var wq: Vector3 = b.w(Vector3(q.x, 0, q.y))
				if Game.road_edge_dist(wq.x, wq.z) < 0.8:
					ok = false
					break
			if not ok:
				continue
			var col: Color
			if dist == "core":
				col = Color(0.55, 0.53, 0.5).darkened(rng.randf_range(0.0, 0.08))
			elif dist == "forge" or dist == "mine":
				col = Color(0.47, 0.43, 0.39).darkened(rng.randf_range(0.0, 0.08))
			else:
				col = Color(0.58, 0.52, 0.44).darkened(rng.randf_range(0.0, 0.1))
			b.box(Vector3(c.x, _gy(b, c.x, c.y) + 0.03, c.y), Vector3(S + 0.2, 0.06, S + 0.2), col, 0.0, false)
			cnt += 1
		if gi % 6 == 0:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return
	print("IWA zemin boyasi: %d hucre" % cnt)


## Mahalle küme alanı: düşük frekanslı dalga toplamı, -1..1 (eşik üstü = sık öbek)
static func _cluster(x: float, n: float) -> float:
	return 0.5 * sin(x / 71.0 + 0.7) * sin(n / 83.0 + 1.9) + 0.32 * sin((x + n) / 47.0 + 2.3) + 0.22 * sin((x - n * 0.6) / 33.0 + 0.4)


# ------------------------------------------------------------------ çatılar arası teller (ref), çekirdekte
static func _wires(b, rng: RandomNumberGenerator) -> void:
	var pts: Array = Builder.roof_points.get(b.key, [])
	var tall: Array = []
	for p in pts:
		var q: Vector3 = p
		var l := Vector2(q.x - b.origin.x, -(q.z - b.origin.z))
		if l.length() < 420.0 and q.y - b.origin.y > 12.0:
			tall.append(Vector3(l.x, q.y - b.origin.y - 1.4, l.y))
	var made := 0
	for i in tall.size():
		if made > 420:
			break
		var a: Vector3 = tall[i]
		var bestd := 34.0
		var bj := -1
		for j in range(i + 1, mini(tall.size(), i + 80)):
			var c: Vector3 = tall[j]
			var d := Vector2(c.x - a.x, c.z - a.z).length()
			if d > 9.0 and d < bestd:
				bestd = d
				bj = j
		if bj >= 0:
			K.wire(b, a, tall[bj], 0.8 + bestd * 0.03)
			made += 1
		if i % 60 == 59:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return


# ------------------------------------------------------------------ sur boyunca gözetleme kuleleri + kapı kuleleri
static func _wall_towers(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := float(v["r"]) * 0.95 - 16.0
	var gates: Array = v.get("gates", [])
	var a := 6.0
	while a < 360.0:
		var near_gate := false
		for ga in gates:
			if absf(wrapf(a - float(ga), -180.0, 180.0)) < 9.0:
				near_gate = true
		var p := _u(a) * r
		var g: Vector2 = b._ground_off(p.x, p.y, 5.0)
		if not near_gate and g.y - g.x < 4.0 and g.x < 6.0:
			H.place(b, p.x, p.y, a - 180.0, YAGURA, rng, 4)
		a += 18.0
	for ga in gates:
		var gd := float(ga)
		var out := _u(gd)
		var side := Vector2(out.y, -out.x)
		for s in [-1.0, 1.0]:
			var p: Vector2 = out * (float(v["r"]) * 0.95 - 26.0) + side * s * 24.0
			H.place(b, p.x, p.y, gd - 180.0, HASHIRA, rng, 0, false)


# ------------------------------------------------------------------ köyü saran şelaleli dağ duvarı + sis (eski köyden, ref arka plan)
static func _backdrop(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := float(v["r"])
	var wall_mist: Array = []
	for k in 50:
		var pa := 360.0 * k / 50.0 + rng.randf_range(-2.5, 2.5)
		var prr := r * rng.randf_range(1.12, 1.45)
		var po := Builder.rot(0, prr, pa)
		var ph := rng.randf_range(240, 460)
		var pd := ph * rng.randf_range(0.45, 0.65)
		var near_gate := false
		for ga in v.get("gates", []):
			if absf(wrapf(pa - float(ga), -180.0, 180.0)) < 9.0:
				near_gate = true
		if near_gate:
			continue
		b.crag(Vector3(po.x, -10, po.y), pd, ph, STONE.darkened(rng.randf_range(0.0, 0.16)), (100 + k), true, rng.randf() * 360.0)
		for j in 2:
			var mo := Builder.rot(rng.randf_range(-pd, pd) * 0.4, prr - pd * 0.45, pa)
			wall_mist.append(Vector3(mo.x, ph * rng.randf_range(0.25, 0.5), mo.y))
		if k % 12 == 5 and not BuildSites._fx_done.has("iwa_fall_%d" % k):
			BuildSites._fx_done["iwa_fall_%d" % k] = true
			var fo := Builder.rot(0, prr - pd * 0.42, pa)
			Waterfalls.add(b.w(Vector3(fo.x, 0, fo.y)), ph * 0.55, 10.0, pa + 180.0)
		if k % 10 == 9:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return
	LazyFx.g("VillageStyles").mist_points(b, wall_mist, 80.0, rng, 0.5)
