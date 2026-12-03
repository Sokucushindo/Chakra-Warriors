class_name AnimeTree
extends RefCounted
## Anime ağaçları (ref tree1..tree10.png): dallı gövde + taç, tırtıklı yaprak öbeği kartlarından (assets/tex/anime_leaf.png,
## 2x2 atlas: "yaprak -> öbek -> ağaç" tekniği, tree9). Kartların normali taç merkezinden dışa (kütle gölgesi: güneşli üst
## canlı sarı-yeşil, öbek altları derin yeşil), köşe rengi tacın yüksekliğine göre açılır. Gövde ve yapraklar rüzgârda
## aynı formülle salınır (toon "sway" = anime_leaf "sway"). Üçgen bütçesi: geniş yapraklı ~400, orman devi ~900, LOD ~100.
## Orman ağacı (9) gövde/dal ölçüleri Props.FOREST_* ile birebir (dal çarpışmaları üstünde koşulur).

const PAL := {
	"green": [Color(0.66, 0.9, 0.3), Color(0.34, 0.68, 0.22), Color(0.1, 0.36, 0.15)],
	"forest": [Color(0.58, 0.86, 0.3), Color(0.28, 0.6, 0.2), Color(0.08, 0.3, 0.14)],
	"death": [Color(0.44, 0.7, 0.26), Color(0.2, 0.46, 0.18), Color(0.04, 0.17, 0.1)],
	"sakura": [Color(1.0, 0.88, 0.92), Color(0.98, 0.72, 0.82), Color(0.8, 0.46, 0.6)],
	"momiji": [Color(1.0, 0.66, 0.24), Color(0.94, 0.34, 0.14), Color(0.56, 0.1, 0.07)],
	"ginkgo": [Color(1.0, 0.94, 0.42), Color(0.98, 0.8, 0.24), Color(0.72, 0.52, 0.08)],
	"bush": [Color(0.6, 0.86, 0.3), Color(0.3, 0.62, 0.2), Color(0.1, 0.32, 0.14)],
	"pine": [Color(0.42, 0.68, 0.36), Color(0.18, 0.44, 0.28), Color(0.05, 0.2, 0.14)],
	"fir": [Color(0.36, 0.62, 0.42), Color(0.14, 0.38, 0.28), Color(0.04, 0.17, 0.13)],
	"bamboo": [Color(0.7, 0.9, 0.36), Color(0.4, 0.68, 0.24), Color(0.14, 0.36, 0.14)],
	"palm": [Color(0.62, 0.84, 0.32), Color(0.32, 0.6, 0.2), Color(0.12, 0.32, 0.12)],
	"dead": [Color(0.5, 0.45, 0.4), Color(0.4, 0.36, 0.32), Color(0.3, 0.26, 0.23)],
	"frost": [Color(0.96, 0.98, 1.0), Color(0.76, 0.84, 0.9), Color(0.3, 0.4, 0.44)],   # kırağı tutmuş iğne yaprak (Shimo)
}
const BARK := {"green": Color(0.43, 0.35, 0.28), "forest": Color(0.45, 0.39, 0.32), "death": Color(0.31, 0.26, 0.21),
	"sakura": Color(0.32, 0.24, 0.22), "momiji": Color(0.38, 0.28, 0.2), "ginkgo": Color(0.46, 0.38, 0.28), "bush": Color(0.4, 0.32, 0.24),
	"pine": Color(0.36, 0.28, 0.24), "fir": Color(0.38, 0.3, 0.25), "bamboo": Color(0.52, 0.7, 0.3), "palm": Color(0.56, 0.45, 0.32),
	"dead": Color(0.46, 0.42, 0.38)}
const TEX := {"leaf": "res://assets/tex/anime_leaf.png", "needle": "res://assets/tex/anime_needle.png",
	"bamboo": "res://assets/tex/anime_bamboo.png", "frond": "res://assets/tex/anime_frond.png"}

static var _leaf_m: ShaderMaterial
static var _bark_m: ShaderMaterial
static var _cache := {}


static var _mats := {}
static func leaf_mat(tex := "leaf") -> ShaderMaterial:
	if not _mats.has(tex):
		var m = ShaderMaterial.new()
		m.shader = load("res://shaders/anime_leaf.gdshader")
		m.set_shader_parameter("leaf_tex", load(TEX[tex]))
		_mats[tex] = m
	return _mats[tex]


static func bark_mat() -> ShaderMaterial:
	if _bark_m == null:
		_bark_m = Props.bark_toon().duplicate()
		_bark_m.set_shader_parameter("sway", 1.0)   # yapraklarla aynı salınım (dal uçları öbeklerden kopmasın)
		_bark_m.set_shader_parameter("rim_amount", 0.15)
	return _bark_m


## kind: broad / oak / slender / forest / giant / bush; pal: PAL anahtarı; lod: uzak kopya (öbek başına tek kart, ince gövde)
static func mesh(kind: String, pal := "green", seed := 0, lod := false, far := false) -> ArrayMesh:
	var key = "%s|%s|%d|%s|%s" % [kind, pal, seed, lod, far]
	if _cache.has(key):
		return _cache[key]
	var t = AnimeTree.new()
	t.rng.seed = hash(key)
	t.pal = PAL.get(pal, PAL["green"])
	t.bark = BARK.get(pal, BARK["green"])
	t.lod = lod or far
	t.far = far
	t.bb = kind in BB_KINDS
	t.vseed = seed
	t.call("_" + kind)
	var m = t._commit()
	m.set_meta("anime_tree", [kind, pal, seed])   # Builder paketleri: kendi orta/uzak kademeleri (genel sadeleştirici kartları bozar)
	_cache[key] = m
	return m


var rng := RandomNumberGenerator.new()
var pal: Array
var bark: Color
var lod := false
var far := false   # çok uzak kademe (700 m+): taçta birkaç büyük kart, 3 kenarlı gövde
var tex := "leaf"
var vseed := 0   # çeşit numarası: dal düzeni bundan türer (yakın / uzak kademede aynı düzen)
## Kameraya dönen yaprak kartları (kabarık taç; godotshaders "stylized fluffy tree leaves" fikri): deneme türleri.
## Yakın / orta / uzak kopyalar aynı kodla (clump) kurulduğu için hepsi döner. Kart merkezi + boyu CUSTOM0, köşenin ekran düzlemindeki yeri CUSTOM1 (anime_leaf.gdshader); boyu 0 olan kart dönmez.
const BB_KINDS := ["forest", "broad", "oak", "slender", "taki", "oto"]
var bb := false
var sb := SurfaceTool.new()   # gövde
var sl := SurfaceTool.new()   # yaprak kartları
var nb := 0
var nl := 0
var cols: Array = []   # çarpışma dalları [a, b, r] (gövde hariç kalın dallar; yakın kademe)
var tcol: Array = []   # gövde çarpışması [a, b, r]
var rcols: Array = []  # kök çarpışması [a, b, r]: kökün gerçek (ortalama) kalınlığıyla, toprağa inen kısım dahil
var _in_root := false
## Bir ağacın en fazla kök kapsülü (Vegetation havuzu bu kadar yuva açar)
const MAX_ROOT_COLS := 18


func _init() -> void:
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	sl.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	sl.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)


func _commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	if nb > 0:
		sb.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, bark_mat())
	if nl > 0:
		sl.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, leaf_mat(tex))
	if not lod:
		# en kalın 6 dal çarpışma alır (dalların içinden geçiliyordu; üstlerine basılabilir — ağaçtan ağaca parkur)
		cols.sort_custom(func(x, y): return float(x[2]) * (x[1] - x[0]).length() > float(y[2]) * (y[1] - y[0]).length())
		m.set_meta("limbs", cols.slice(0, 6))
		m.set_meta("roots", rcols.slice(0, MAX_ROOT_COLS))
		if not tcol.is_empty():
			m.set_meta("trunk", tcol)
	return m


## Dal kapsülü: a -> b ekseninde, yerel dönüş/ölçekle (CollisionShape3D'nin yerel dönüşümü)
static func limb_xf(a: Vector3, b: Vector3) -> Transform3D:
	var d = (b - a).normalized()
	var x = d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	var z = x.cross(d).normalized()
	return Transform3D(Basis(x, d, z), (a + b) * 0.5)


# ------------------------------------------------------------------ gövde parçaları
## a -> b sivrilen dal/gövde (kesit seg kenar); renk dibe doğru koyulaşır
func limb(a: Vector3, b: Vector3, r0: float, r1: float, seg := 7) -> void:
	if lod:
		seg = 4 if not far else 3
	var trunk = a.y < 1.2   # yerden başlayan parça gövdedir: uzak kademede de kalır
	if far and r0 < 0.2 and not trunk:
		return   # çok uzakta ince dallar görünmez (gövde DEĞİL: eskiden ince gövdeli ağaçların gövdesi uzakta kayboluyordu)
	if trunk and lod:
		# uzak kademede gövde birkaç piksele düşüp titremesin: biraz kalınlaşır (yakın kademeyle geçişte göze batmaz)
		var k = 1.6 if far else 1.25
		r0 = maxf(r0 * k, 0.22)
		r1 = maxf(r1 * k, 0.16)
	var ax := b - a
	var L := ax.length()
	if L < 0.01:
		return
	if not lod and trunk and not _in_root and tcol.is_empty():
		tcol = [a, b, minf(r0, r1)]   # gövdenin gerçek ekseni/kalınlığı (Builder gövde çarpışması)
	if not lod and not trunk and r0 >= 0.13 and L >= 1.0 and not _in_root:
		cols.append([a, b, maxf(r0, r1)])
	var d := ax / L
	var u := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var c0 := bark.darkened(0.18)
	var c1 := bark.lightened(0.04)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var n0 := u * cos(a0) + v * sin(a0)
		var n1 := u * cos(a1) + v * sin(a1)
		var p00 := a + n0 * r0
		var p01 := a + n1 * r0
		var p10 := b + n0 * r1
		var p11 := b + n1 * r1
		for q in [[p00, n0, c0], [p10, n0, c1], [p11, n1, c1], [p00, n0, c0], [p11, n1, c1], [p01, n1, c0]]:
			sb.set_color(q[2])
			sb.set_normal(q[1])
			sb.set_uv(Vector2.ZERO)
			sb.add_vertex(q[0])
		nb += 2


## Gövde dibinden toprağa kıvrılan kök çıkıntıları
func roots(r: float, n: int, spread: float, skip_dir := Vector3.ZERO, skip_ang := 0.0) -> void:
	if lod:
		return
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.25, 0.25)
		var d := Vector3(sin(a), 0, cos(a))
		if skip_ang > 0.0 and d.angle_to(skip_dir) < skip_ang:
			continue   # bu yönde kök yok (Oto: sığınak girişinin önü — kök kapının içinden çıkıyordu)
		var L := spread * rng.randf_range(0.75, 1.15)
		# gövdeye kaynaşan kök: gövde içinden çıkar, yay çizip toprağa dalar (yuvarlak kesit)
		var p0 := Vector3(0, r * 1.6, 0) + d * r * 0.35
		var p1 := d * (r * 0.9 + L * 0.3) + Vector3(0, r * 0.45, 0)
		var p2 := d * (r * 0.9 + L * 0.75) + Vector3(0, r * 0.12, 0)
		var p3 := d * (r * 0.9 + L * 1.1) + Vector3(0, -0.2, 0)
		_in_root = true   # kök dal sayılmaz: eskiden üst parçası kalın-uçlu "dal" kapsülü alıp görünmez tümsek yapıyordu, alt kısmı hiç almıyordu
		limb(p0, p1, r * 0.55, r * 0.36, 6)
		limb(p1, p2, r * 0.36, r * 0.2, 6)
		limb(p2, p3, r * 0.2, r * 0.05, 5)
		_in_root = false
		if r >= 1.0:   # yalnız büyük ağaçlar (dev ağaç, Ölüm Ormanı): köy ağaçlarının kökleri küçük, çarpışmasız
			# yarıçap parçanın İNCE ucunun mesh yarıçapı x0.9 (altıgen kesit): kapsül ucu
			# komşu ince parçanın üstüne taşıp görünmez tümsek yapmasın (ölçüldü: tests/test_tree_roots.gd)
			# kök başına 2 kapsül (şekil bütçesi: köylerde binlerce ağaç var; 4'te fizik şekil sınırı aşılıyordu)
			rcols.append([p0, p1, r * 0.36 * 0.9])
			rcols.append([p1, p2, r * 0.2 * 0.9])


# ------------------------------------------------------------------ yaprak öbekleri
## c merkezli, r yarıçaplı öbek; cc taç merkezi (normal yönü), y0..y1 taç boyu (renk açılması)
func clump(c: Vector3, r: float, cc: Vector3, y0: float, y1: float, cards := 6, tone := 0.0, flat := 0.0) -> void:
	if far:
		if rng.randf() < 0.65:
			return   # çok uzak: öbeklerin çoğu atlanır, kalanlar büyür
		cards = 1
		r *= 1.7
	elif lod:
		cards = mini(cards, 3)   # uzak kopya: öbek başına üç kart (yakın modele benzesin: geçişte silüet değişmesin)
	var jit = rng.randf_range(-0.05, 0.05) + tone
	for i in cards:
		var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.8) * (1.0 - flat * 0.7), rng.randf_range(-1, 1)) * r * (0.45 if not lod else 0.3)
		var p := c + off
		var size := r * (rng.randf_range(1.15, 1.55) if not lod else rng.randf_range(1.6, 1.9))
		var out := (p - cc)
		out = out.normalized() if out.length() > 0.01 else Vector3.UP
		var rnd := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var nrm := out.lerp(rnd, 0.55).normalized()
		if flat > 0.0:   # iğne pedi: kartlar yataya yakın (yassı bulut katmanları)
			nrm = nrm.lerp(Vector3.UP, flat).normalized()
		var u := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := nrm.cross(u)
		var rot := rng.randf() * TAU
		var uu := u * cos(rot) + v * sin(rot)
		var vv := nrm.cross(uu)
		var q := rng.randi() % 4
		var uv0 := Vector2(float(q % 2) * 0.5, float(q >> 1) * 0.5)
		var corners = [[p - uu * size * 0.5 - vv * size * 0.5, uv0 + Vector2(0.0, 0.5)], [p + uu * size * 0.5 - vv * size * 0.5, uv0 + Vector2(0.5, 0.5)],
			[p + uu * size * 0.5 + vv * size * 0.5, uv0 + Vector2(0.5, 0.0)], [p - uu * size * 0.5 + vv * size * 0.5, uv0]]
		var vs = []
		for cr in corners:
			var pp: Vector3 = cr[0]
			var h := clampf((pp.y - y0) / maxf(0.5, y1 - y0) + jit, 0.0, 1.0)
			var col: Color = (pal[2] as Color).lerp(pal[1], smoothstep(0.0, 0.55, h)).lerp(pal[0], smoothstep(0.55, 1.0, h) * 0.75)
			# taç içi ortam gölgesi: merkeze yakın / içe bakan kartlar koyulaşır (taç düz değil hacimli görünsün)
			var depth := clampf((pp - cc).length() / maxf(1.0, (y1 - y0) * 0.5), 0.0, 1.0)
			col = col.lerp(pal[2], (1.0 - smoothstep(0.35, 0.9, depth)) * 0.45)
			var on := (pp - cc)
			var vn := (on.normalized() * 0.75 + (pp - c).normalized() * 0.25 + Vector3(0, 0.12, 0)).normalized()
			vs.append([pp, cr[1], col, vn])
		# ekran düzleminde köşe (kart kendi içinde rastgele döner: öbekler aynı yöne dizilmesin)
		var sc := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
		var br := rng.randf() * TAU
		for k in [0, 1, 2, 0, 2, 3]:
			var w = vs[k]
			var co: Vector2 = (sc[k] as Vector2).rotated(br)
			sl.set_custom(0, Color(p.x, p.y, p.z, size * 0.82 if bb else 0.0))   # dönen kart %18 küçük: hep tam yüzle göründüğünden üst üste binme (GPU) artıyordu
			sl.set_custom(1, Color(co.x, co.y, 0.0, 0.0))
			sl.set_color(w[2])
			sl.set_normal(w[3])
			sl.set_uv(w[1])
			sl.add_vertex(w[0])
		nl += 2


## Elipsoit taç: üst kubbede düzgün dağılmış öbekler + içte koyu dolgu (taçtan gök görünmesin)
func crown(cc: Vector3, rad: Vector3, n: int, cr: float, bottom := -0.35) -> Array:
	var tips: Array = []
	var y0 := cc.y - rad.y
	var y1 := cc.y + rad.y
	var ga := PI * (3.0 - sqrt(5.0))
	for i in n:
		var yy := 1.0 - (float(i) + 0.5) / n * (1.0 - bottom)   # 1 .. bottom
		var rr := sqrt(maxf(0.0, 1.0 - yy * yy))
		var a := ga * i + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a) * rr, yy, sin(a) * rr)
		var p := cc + Vector3(dir.x * rad.x, dir.y * rad.y, dir.z * rad.z) * rng.randf_range(0.82, 1.0)
		clump(p, cr * rng.randf_range(0.85, 1.15), cc, y0, y1)
		tips.append(p)
	if not lod:
		for i in maxi(2, n / 6):   # iç dolgu
			var p := cc + Vector3(rng.randf_range(-0.4, 0.4) * rad.x, rng.randf_range(-0.5, 0.1) * rad.y, rng.randf_range(-0.4, 0.4) * rad.z)
			clump(p, cr * 1.3, cc, y0, y1, 4, -0.25)
	return tips


## Yaprak öbeğine giden ince dal (çarpışma almaz, üstünde yürünmez)
func _twig(a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	_in_root = true
	limb(a, b, r0, r1, 5)
	_in_root = false


## Gövde ucundan taçtaki öbeklere uzanan dallar (taçın içinde dallanma görünür)
func branches_to(from: Vector3, tips: Array, k: int, r0: float) -> void:
	if far:
		return
	var picks = tips.duplicate()
	picks.shuffle()
	# her dal ayrı: gövdeden farklı yükseklikte çıkar, kalınlığı ve dirsek yeri değişir, yay çizerek kıvrılır, bazıları
	# yandaki öbeğe ince bir çatal verir (eskiden hepsi aynı noktadan çıkan aynı boy düz çubuklardı)
	var br := RandomNumberGenerator.new()
	br.seed = hash("dal|%d|%d|%.2f" % [vseed, tips.size(), r0])
	for i in mini(k, picks.size()):
		var tip: Vector3 = picks[i]
		var span := from.distance_to(tip)
		var start := from - Vector3(0, br.randf_range(0.0, 1.0) * minf(span * 0.22, 2.2), 0)
		var rr := r0 * br.randf_range(0.72, 1.12)
		var bow := Vector3(br.randf_range(-1.0, 1.0), br.randf_range(0.25, 1.1), br.randf_range(-1.0, 1.0)) * span * 0.13
		var mid := start.lerp(tip, br.randf_range(0.4, 0.64)) + bow
		limb(start, mid, rr, rr * 0.6, 6)
		if not lod:
			var end := start.lerp(tip, 0.85) + bow * 0.25
			limb(mid, end, rr * 0.6, rr * 0.25, 5)
			if br.randf() < 0.6 and picks.size() > 1:
				# çatal: dirsekten en yakın başka öbeğe ince dal
				var best := tip
				var bd := 1e9
				for o in picks:
					var d2: float = (o as Vector3).distance_to(mid)
					if o != tip and d2 < bd:
						bd = d2
						best = o
				if bd < span * 0.9:
					_twig(mid, mid.lerp(best, 0.75) + Vector3(0, bd * 0.08, 0), rr * 0.34, rr * 0.12)


# ------------------------------------------------------------------ türler
## Geniş yapraklı (tree6/7/10): kısa gövde, 4-5 ana dala çatallanır, kubbe taç
func _broad() -> void:
	var th = 4.2
	limb(Vector3.ZERO, Vector3(0, th, 0), 0.46, 0.32, 8)
	roots(0.45, 5, 0.9)
	var cc = Vector3(rng.randf_range(-0.3, 0.3), 8.2, rng.randf_range(-0.3, 0.3))
	var tips = crown(cc, Vector3(4.6, 3.4, 4.6), 24, 2.2)
	branches_to(Vector3(0, th - 0.3, 0), tips, 6, 0.3)


## Takigakure'nin dev ağacı (ref refs/taki/Takigakure.png): göl ortasındaki kök adasında, dibi geniş yayılan kalın kök
## ağıyla suya kaynaşan çok kalın, hafif burgulu gövde; ortada yataya yakın uzanan kalın ana kollar; çok geniş, alçak, şemsiye
## gibi göle taşan koyu yeşil taç. Ölçü gerçek metre (kart boyu yerel birimde: ölçeklenmeden kurulur). Yükseklik ~150 m.
func _taki() -> void:
	var R := 15.0
	var segs := [[0.0, R * 1.35], [22.0, R], [48.0, R * 0.82], [72.0, R * 0.64], [92.0, R * 0.5]]
	for i in segs.size() - 1:
		var tw := 2.0 * float(i)   # hafif burgu: eksen her parçada biraz kayar
		limb(Vector3(sin(tw) * 2.0, segs[i][0], cos(tw) * 1.5), Vector3(sin(tw + 2.0) * 2.0, segs[i + 1][0], cos(tw + 2.0) * 1.5), segs[i][1], segs[i + 1][1], 14)
	# gövdeyi saran kalın dikey kök damarları (ref: gövde boyunca uzanan iplik iplik kökler)
	for i in 16:
		var a := TAU * i / 16.0 + rng.randf_range(-0.12, 0.12)
		var d := Vector3(sin(a), 0, cos(a))
		var top := rng.randf_range(30.0, 62.0)
		_in_root = true
		limb(d * R * 1.25 + Vector3(0, 2.0, 0), d * R * 0.78 + Vector3(0, top, 0), rng.randf_range(1.8, 3.2), 0.6, 6)
		_in_root = false
	roots(R, 18, 46.0)
	for i in 14:   # ikinci kat ince kökler (adaya örümcek ağı gibi yayılır)
		var a := TAU * (i + 0.5) / 14.0
		var d := Vector3(sin(a), 0, cos(a))
		var L := rng.randf_range(38.0, 62.0)
		_in_root = true
		limb(d * R * 1.1 + Vector3(0, 6.0, 0), d * (R + L * 0.55) + Vector3(0, 1.5, 0), 2.4, 1.3, 6)
		limb(d * (R + L * 0.55) + Vector3(0, 1.5, 0), d * (R + L) + Vector3(0, -0.6, 0), 1.3, 0.3, 5)
		_in_root = false
	# ana kollar: 64-88 m'den çıkar, önce yataya yakın, uçta taca kalkar
	var tips: Array = []
	var cc := Vector3(0, 128.0, 0)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(sin(a), 0, cos(a))
		var y0 := rng.randf_range(62.0, 88.0)
		var L := rng.randf_range(70.0, 105.0)
		var p0 := d * 6.0 + Vector3(0, y0, 0)
		var p1 := d * L * 0.5 + Vector3(0, y0 + rng.randf_range(4.0, 12.0), 0)
		var p2 := d * L + Vector3(0, y0 + rng.randf_range(22.0, 34.0), 0)
		limb(p0, p1, rng.randf_range(4.2, 5.6), 3.0, 9)
		limb(p1, p2, 3.0, 1.2, 8)
		tips.append(p2)
	# taç: çok geniş, alçak kubbe + kol uçlarında aşağı sarkan öbekler (şemsiye kenarı)
	var ct := crown(cc, Vector3(150.0, 34.0, 150.0), 120, 22.0, -0.2)
	for t in tips:
		for q in 3:
			clump(t + Vector3(rng.randf_range(-14, 14), rng.randf_range(-6, 8), rng.randf_range(-14, 14)), 18.0, cc, cc.y - 34.0, cc.y + 34.0, 6)
	branches_to(Vector3(0, 86.0, 0), ct, 12, 2.4)


## Otogakure sığınağının ağacı (ref refs/oto/Otogakure_Hideout.png: "karargâh bir ağacın altına kurulmuş"): kısa, çok kalın, kıvrık
## gövde; sığınağın iki yanından toprağa kemer yaparak inen dev kökler (giriş köklerin arasında), koyu, sık, alçak taç.
func _oto() -> void:
	var R := 6.5
	limb(Vector3(0, 0, 4.0), Vector3(1.5, 14.0, 2.0), R * 1.3, R, 12)
	limb(Vector3(1.5, 14.0, 2.0), Vector3(-1.0, 26.0, 0.0), R, R * 0.7, 12)
	limb(Vector3(-1.0, 26.0, 0.0), Vector3(0.5, 33.0, -1.0), R * 0.7, R * 0.5, 10)
	roots(R, 12, 24.0, Vector3(0, 0, 1), deg_to_rad(50.0))   # önü (sığınak girişi) boş: oradaki kökler aşağıdaki kemerler
	# girişin iki yanından öne doğru kemer yapan dev kökler (yerel +z = ön: ağaç n 13'te, kapı n -6'da; eskiden -z sanılıyordu,
	# ön kökler kapının dibine saplanıyor, "kemerler" binanın arkasına iniyordu)
	for sx in [-1.0, 1.0]:
		for q in 2:
			var x0: float = sx * (6.5 + q * 4.0)   # 4+3q: içteki kök basamakların dibine saplanıp girişi daraltıyordu
			_in_root = true
			limb(Vector3(x0 * 0.6, 12.0 - q * 3.0, -2.0), Vector3(x0 * 1.5, 9.0 - q * 2.0, 8.0 + q * 3.0), 2.8 - q * 0.6, 2.0, 8)
			limb(Vector3(x0 * 1.5, 9.0 - q * 2.0, 8.0 + q * 3.0), Vector3(x0 * 2.0, -0.5, 16.0 + q * 4.0), 2.0, 0.8, 8)
			_in_root = false
	var tips: Array = []
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(sin(a), 0, cos(a))
		var p0 := Vector3(0, rng.randf_range(24.0, 30.0), 0)
		var p2 := d * rng.randf_range(22.0, 34.0) + Vector3(0, rng.randf_range(34.0, 42.0), 0)
		limb(p0, p0.lerp(p2, 0.5) + Vector3(0, 3.0, 0), 2.4, 1.4, 8)
		limb(p0.lerp(p2, 0.5) + Vector3(0, 3.0, 0), p2, 1.4, 0.5, 6)
		tips.append(p2)
	var cc := Vector3(0, 42.0, 0)
	var ct := crown(cc, Vector3(38.0, 12.0, 38.0), 56, 9.0, -0.3)
	branches_to(Vector3(0, 30.0, 0), ct, 8, 1.2)


## Yaşlı meşe (tree10): kalın gövde, geniş yayvan taç
func _oak() -> void:
	var th = 4.6
	limb(Vector3.ZERO, Vector3(0, th, 0), 0.75, 0.55, 9)
	roots(0.75, 6, 1.4)
	var cc = Vector3(0, 9.2, 0)
	var tips = crown(cc, Vector3(6.4, 4.0, 6.4), 32, 2.6, -0.45)
	branches_to(Vector3(0, th - 0.4, 0), tips, 8, 0.42)


## İnce genç ağaç (tree8): ince uzun gövde, yuvarlak taç
func _slender() -> void:
	var th = 5.0
	limb(Vector3.ZERO, Vector3(0.15, th, 0.05), 0.24, 0.15, 6)
	roots(0.22, 3, 0.4)
	var cc = Vector3(0.15, 7.6, 0.05)
	var tips = crown(cc, Vector3(2.9, 3.2, 2.9), 16, 1.6, -0.5)
	branches_to(Vector3(0.15, th - 0.6, 0.05), tips, 4, 0.14)


## Konoha orman devi (tree2/3/5; Kakashi'nin zil testi ağaçları): düz uzun gövde, dallarda öbek kümeleri, yüksek taç.
## Dallar FOREST_BRANCHES ile birebir (yatay: çarpışma kutusunun üstü yürünür)
func _forest() -> void:
	var H: float = Props.FOREST_TRUNK_H
	var R: float = Props.FOREST_TRUNK_R
	limb(Vector3.ZERO, Vector3(0, H * 0.55, 0), R * 1.15, R * 0.95, 10)
	limb(Vector3(0, H * 0.55, 0), Vector3(0, H + 1.0, 0), R * 0.95, R * 0.55, 10)
	roots(R, 7, 2.2)
	var cc_top = Vector3(0, H + 2.5, 0)
	var lay := RandomNumberGenerator.new()
	lay.seed = hash("orman dal|%d" % vseed)
	for br in forest_layout(vseed):
		var a = deg_to_rad(br[1])
		var L: float = br[2]
		var d = Vector3(sin(a), 0, cos(a))
		var y: float = br[0]
		var tip = d * (R + L) + Vector3(0, y + 0.15 + float(br[3]), 0)
		limb(Vector3(0, y, 0), tip, float(br[4]), float(br[4]) * 0.5, 7)
		if not far:
			# yan çatal: dalın ortasından yana-yukarı ayrılan ince dal ve ucunda kendi öbeği (her dalda yeri, yönü, boyu ayrı)
			var fk0 = Vector3(0, y, 0).lerp(tip, lay.randf_range(0.42, 0.7))
			var sd = d.rotated(Vector3.UP, deg_to_rad(lay.randf_range(35.0, 65.0)) * (1.0 if lay.randf() < 0.5 else -1.0))
			var fk1 = fk0 + sd * lay.randf_range(2.2, 3.8) + Vector3(0, lay.randf_range(1.3, 2.6), 0)
			_twig(fk0, fk1, 0.125, 0.05)
			clump(fk1 + Vector3(0, 0.5, 0), lay.randf_range(1.7, 2.3), fk1 - Vector3(0, 1.0, 0), fk1.y - 2.0, fk1.y + 2.6)
		# dal ucu ve üstünde öbek kümesi (dalın üstü yürünebilir kalsın: öbekler dal hizasının üstünde/ucunda)
		var cc = tip + d * 1.2 + Vector3(0, 1.45, 0)
		var fork = tip + d * 1.1 + Vector3(0, 0.55, 0)
		_twig(tip - d * 0.25, fork, 0.2, 0.13)   # dal öbeğin içine kadar devam eder: küt bitip havada yaprak bırakmaz
		clump(fork + d * 0.3 + Vector3(0, 0.35, 0), 2.3, cc - Vector3(0, 1.2, 0), cc.y - 2.5, cc.y + 3.0)   # dal ucunu saran öbek
		for k in 4:
			var o = Vector3(rng.randf_range(-1, 1) * 2.0, rng.randf_range(-0.3, 1.0) * 1.2, rng.randf_range(-1, 1) * 2.0) + d * rng.randf_range(0.0, 1.8)
			clump(cc + o, 2.7, cc - Vector3(0, 1.2, 0), cc.y - 2.5, cc.y + 3.0)
			_twig(fork, fork.lerp(cc + o, 0.8), 0.13, 0.035)   # her öbeğe uzanan ince dal
	var tips = crown(cc_top, Vector3(7.5, 5.0, 7.5), 22, 3.0, -0.3)
	branches_to(Vector3(0, H - 2.0, 0), tips, 5, 0.5)


## Orman devinin kalın (üstünde yürünen) dalları: [yükseklik, açı°, boy, uçtaki yükselme, dip kalınlığı].
## Çeşit 0: klasik düzen (Props.FOREST_BRANCHES; uzak kademe de bunu çizer), yalnız eğim ve kalınlık dala göre değişir.
## Öbür çeşitler: dal sayısı (4-6), yüksekliği, yönü, boyu ayrı — ormanda yan yana duran ağaçlar aynı kalıptan çıkmış durmaz.
static func forest_layout(seed: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("orman duzen|%d" % seed)
	var out: Array = []
	var skip := -1 if seed == 0 else r.randi_range(-1, Props.FOREST_BRANCHES.size() - 1)
	var skip2 := -1 if seed < 3 else r.randi_range(0, Props.FOREST_BRANCHES.size() - 1)
	for i in Props.FOREST_BRANCHES.size():
		var b: Array = Props.FOREST_BRANCHES[i]
		var rise := r.randf_range(-0.2, 2.0)
		var th := r.randf_range(0.38, 0.56)
		var dy := r.randf_range(-1.3, 1.3)
		var da := r.randf_range(-30.0, 30.0)
		var kl := r.randf_range(0.62, 1.22)
		if i == skip or i == skip2:
			continue
		if seed == 0:
			out.append([b[0], b[1], b[2], rise * 0.6, th])
		else:
			out.append([float(b[0]) + dy, float(b[1]) + da + seed * 47.0, float(b[2]) * kl, rise, th])
	return out


## Ölüm Ormanı devi (anime 44. Alan): dev gövde, yayılan dev kökler, gövde boyunca kalın dallar, koyu yoğun tavan
func _giant() -> void:
	var H = 56.0
	limb(Vector3.ZERO, Vector3(0, H * 0.5, 0), 3.4, 3.0, 12)
	limb(Vector3(0, H * 0.5, 0), Vector3(0, H, 0), 3.0, 2.0, 12)
	roots(3.2, 9, 7.5)
	for i in 6:
		var a = deg_to_rad(i * 60.0 + 20.0)
		var y = 14.0 + i * 6.0
		var d = Vector3(sin(a), 0, cos(a))
		var tip = d * 15.0 + Vector3(0, y + 1.0, 0)
		limb(Vector3(0, y, 0) + d * 2.4, tip, 1.15, 0.55, 8)
		var cc = tip + Vector3(0, 2.5, 0)
		var fork = tip + d * 2.2 + Vector3(0, 1.0, 0)
		_twig(tip - d * 0.5, fork, 0.48, 0.3)
		for k in 5:
			var o = Vector3(rng.randf_range(-1, 1) * 3.5, rng.randf_range(-0.4, 1.0) * 2.0, rng.randf_range(-1, 1) * 3.5) + d * rng.randf_range(0.0, 3.0)
			clump(cc + o, 4.6, cc - Vector3(0, 2.0, 0), cc.y - 4.0, cc.y + 5.0)
			_twig(fork, fork.lerp(cc + o, 0.8), 0.28, 0.07)
	var tips = crown(Vector3(0, H + 2.0, 0), Vector3(22.0, 9.0, 22.0), 34, 6.2, -0.4)
	branches_to(Vector3(0, H - 4.0, 0), tips, 7, 1.0)


## Çalı: yerden öbekler
func _bush() -> void:
	var cc = Vector3(0, 0.55, 0)
	for i in 6:
		var a = TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var p = cc + Vector3(cos(a) * 0.7, rng.randf_range(-0.1, 0.35), sin(a) * 0.7)
		clump(p, 0.85, cc - Vector3(0, 0.4, 0), 0.0, 1.5, 4)
	clump(cc + Vector3(0, 0.45, 0), 0.95, cc - Vector3(0, 0.4, 0), 0.0, 1.5, 4)


# ------------------------------------------------------------------ iğne yapraklılar, bambu, palmiye, kuru ağaç
## Japon kara çamı (kuromatsu; ref w_Pinus_thunbergii): eğri, yana yatık gövde; yatay dallarda yassı iğne pedleri (bulut katmanları)
func _pine() -> void:
	tex = "needle"
	var lean = Vector3(rng.randf_range(0.8, 1.4), 0, rng.randf_range(-0.4, 0.4))
	var pts = [Vector3.ZERO, Vector3(0.3, 3.2, 0) + lean * 0.3, Vector3(0, 6.5, 0) + lean * 1.0, Vector3(0, 9.5, 0) + lean * 0.7, Vector3(0, 11.5, 0) + lean * 0.4]
	var rr = [0.42, 0.34, 0.26, 0.18, 0.08]
	for i in pts.size() - 1:
		limb(pts[i], pts[i + 1], rr[i], rr[i + 1], 7)
	roots(0.4, 4, 0.7)
	for k in 6:   # yatay dallar + uçlarında ped kümeleri
		var t = 0.35 + k * 0.11
		var seg = mini(int(t * 4.0), 3)
		var base: Vector3 = (pts[seg] as Vector3).lerp(pts[seg + 1], t * 4.0 - seg)
		var a = k * 2.4 + rng.randf_range(-0.4, 0.4)
		var d = Vector3(cos(a), 0, sin(a))
		var L = rng.randf_range(2.6, 4.2) * (1.0 - k * 0.08)
		var tip = base + d * L + Vector3(0, rng.randf_range(0.2, 0.8), 0)
		limb(base, tip, 0.13, 0.05, 5)
		var pc = tip + Vector3(0, 0.3, 0)
		for q in 3:
			clump(pc + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.4), rng.randf_range(-1, 1)) * 0.9 - d * q * 0.7, 1.5, pc - Vector3(0, 1.0, 0), pc.y - 1.0, pc.y + 1.0, 4, 0.0, 0.7)
	var top: Vector3 = pts[pts.size() - 1]
	for q in 4:
		clump(top + Vector3(rng.randf_range(-1, 1) * 1.2, rng.randf_range(-0.6, 0.4), rng.randf_range(-1, 1) * 1.2), 1.7, top - Vector3(0, 1.2, 0), top.y - 1.5, top.y + 1.0, 4, 0.1, 0.6)


## Köknar (ref w_Abies_sachalinensis; karlı kuzey, Demir Ülkesi): düz gövde, aşağıdan yukarı daralan katlı iğne pedleri
func _fir() -> void:
	tex = "needle"
	var H = 13.0
	limb(Vector3.ZERO, Vector3(0, H, 0), 0.38, 0.06, 7)
	roots(0.36, 4, 0.6)
	var tiers = 8
	for i in tiers:
		var t = float(i) / (tiers - 1)
		var y = 2.4 + t * (H - 2.8)
		var R = lerpf(3.4, 0.7, t)
		var n = maxi(3, int(lerpf(8, 3, t)))
		for k in n:
			var a = TAU * k / n + i * 0.7 + rng.randf_range(-0.2, 0.2)
			var d = Vector3(cos(a), 0, sin(a))
			var p = Vector3(0, y, 0) + d * R * 0.62 + Vector3(0, -R * 0.12, 0)   # uçları hafif sarkık
			clump(p, maxf(0.9, R * 0.55), Vector3(0, y + 0.5, 0), y - 1.0, y + 1.2, 3 if R < 1.5 else 4, (0.1 if i % 2 == 0 else -0.05), 0.5)
	clump(Vector3(0, H, 0), 0.8, Vector3(0, H - 1.0, 0), H - 1.0, H + 0.5, 3, 0.1, 0.2)


## Bambu öbeği (ref Bamboo Village): boğumlu ince saplar, üst kısımda sarkık mızrak yaprak öbekleri
func _bamboo() -> void:
	tex = "bamboo"
	var stalks = 7 if not lod else 4
	for i in stalks:
		var base = Vector3(rng.randf_range(-1.3, 1.3), 0, rng.randf_range(-1.3, 1.3))
		var h = rng.randf_range(9.0, 13.0)
		var tilt = Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)) + base * 0.25
		var segs = 7
		var prev = base
		for k in segs:
			var t1 = float(k + 1) / segs
			var q = base + Vector3(0, h * t1, 0) + tilt * t1 * t1
			limb(prev, q, 0.11, 0.1, 6 if not lod else 4)
			if not lod and k > 0:   # boğum halkası
				limb(prev - (q - prev).normalized() * 0.04, prev + (q - prev).normalized() * 0.04, 0.125, 0.125, 6)
			prev = q
			if k >= 3:
				clump(q + Vector3(rng.randf_range(-0.6, 0.6), 0.2, rng.randf_range(-0.6, 0.6)), 1.3 + (k - 3) * 0.15, q - Vector3(0, 1.5, 0), h * 0.4, h * 1.05, 2, 0.0)


## Hurma palmiyesi (ref w_Phoenix_dactylifera; Rüzgar Ülkesi vahaları): halkalı kavisli gövde, tepede kemerli yapraklar
func _palm() -> void:
	tex = "frond"
	var h = rng.randf_range(7.5, 9.5)
	var bend = Vector3(rng.randf_range(0.8, 1.6), 0, rng.randf_range(-0.5, 0.5))
	var prev = Vector3.ZERO
	var segs = 9 if not lod else 4
	var light = bark.lightened(0.12)
	for k in segs:
		var t = float(k + 1) / segs
		var q = Vector3(0, h * t, 0) + bend * t * t
		var keep = bark
		if k % 2 == 1:
			bark = light   # halkalar: ardışık açık/koyu parçalar
		limb(prev, q, lerpf(0.34, 0.22, float(k) / segs), lerpf(0.34, 0.22, t), 7 if not lod else 4)
		bark = keep
		prev = q
	var top = prev
	var nf = 13 if not lod else 7
	for i in nf:
		var a = TAU * i / nf + rng.randf_range(-0.15, 0.15)
		var d = Vector3(cos(a), 0, sin(a))
		var up = rng.randf_range(0.35, 0.8)
		var L = rng.randf_range(4.0, 5.4)
		var mid = top + d * L * 0.5 + Vector3(0, up * L * 0.5, 0)
		var tip = mid + d * L * 0.5 + Vector3(0, -L * rng.randf_range(0.35, 0.6), 0)   # uç sarkar
		_frond_card(top, mid, 0.0, 0.5, L * 0.55, d)
		_frond_card(mid, tip, 0.5, 1.0, L * 0.55, d)
	for i in 3:   # hurma salkımı
		_dates(top + Vector3(rng.randf_range(-0.4, 0.4), -0.5, rng.randf_range(-0.4, 0.4)))


## Kemerli palmiye yaprağının bir parçası: a -> b boyunca, genişlik w; doku v0..v1 (taban aşağıda)
func _frond_card(a: Vector3, b: Vector3, v0: float, v1: float, w: float, d: Vector3) -> void:
	var ax = (b - a).normalized()
	var side = ax.cross(Vector3.UP)
	if side.length() < 0.1:
		side = d.cross(Vector3.UP)
	side = side.normalized() * w * 0.5
	var nrm = side.cross(ax).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var col0: Color = (pal[1] as Color).lerp(pal[0], 0.4)
	var col1: Color = pal[1]
	var vs = [[a - side, Vector2(0, 1.0 - v0), col0], [a + side, Vector2(1, 1.0 - v0), col0], [b + side, Vector2(1, 1.0 - v1), col1], [b - side, Vector2(0, 1.0 - v1), col1]]
	for k in [0, 1, 2, 0, 2, 3]:
		var w2 = vs[k]
		sl.set_custom(0, Color(0, 0, 0, 0))   # palmiye yaprağı dönmez
		sl.set_custom(1, Color(0, 0, 0, 0))
		sl.set_color(w2[2])
		sl.set_normal((nrm + Vector3(0, 0.4, 0)).normalized())
		sl.set_uv(w2[1])
		sl.add_vertex(w2[0])
	nl += 2


func _dates(p: Vector3) -> void:
	if lod:
		return
	var keep = bark
	bark = Color(0.78, 0.48, 0.16)
	limb(p + Vector3(0, 0.4, 0), p - Vector3(0, 0.3, 0), 0.16, 0.1, 5)
	bark = keep


## Kuru ağaç (ref w_Snag_(ecology)): yapraksız, çatallanan gri gövde ve kırık dallar
func _dead() -> void:
	var th = rng.randf_range(5.5, 7.5)
	var top = Vector3(rng.randf_range(-0.4, 0.4), th, rng.randf_range(-0.4, 0.4))
	limb(Vector3.ZERO, top, 0.4, 0.2, 7)
	roots(0.38, 4, 0.8)
	_bare(top, Vector3.UP, 2.4, 0.2, 3)
	for k in 3:
		var y = rng.randf_range(2.5, th - 0.8)
		var a = rng.randf() * TAU
		_bare(Vector3(0, y, 0).lerp(top, y / th), Vector3(cos(a), 0.7, sin(a)).normalized(), 2.0, 0.14, 2)


func _bare(p: Vector3, d: Vector3, L: float, r: float, depth: int) -> void:
	var q = p + d * L
	limb(p, q, r, r * 0.55, 5)
	if depth <= 0 or lod:
		return
	for k in 2:
		var a = rng.randf() * TAU
		var nd = (d + Vector3(cos(a), rng.randf_range(0.1, 0.5), sin(a)) * 0.75).normalized()
		_bare(q, nd, L * rng.randf_range(0.55, 0.75), r * 0.55, depth - 1)
