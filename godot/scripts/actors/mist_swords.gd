class_name MistSwords
extends RefCounted
## Sis'in Yedi Kılıcı — referanslara bakılarak modellendi (naruto.fandom: her kılıcın kendi sayfası + "Seven Ninja Swords").
## Silah yerel ekseni: tutuş noktası orijin, ağız +Z boyunca, ağzın yassı yüzü X'e bakar, keskin kenar -Y.

const IDS := ["kubikiribocho", "samehada", "kiba", "hiramekarei", "shibuki", "nuibari", "kabutowari"]


static func build(id: String, b: MB) -> void:
	match id:
		"kubikiribocho": _kubikiri(b)
		"samehada": _samehada_wrapped(b)   # varsayılan: beyaz bezlere sarılı (Storm / anime)
		"samehada_acik": _samehada(b)        # açılmış mod: pullu canlı kılıç (moda bağlanacak)
		"kiba": _kiba(b)
		"hiramekarei": _hiramekarei(b)
		"hiramekarei_yari": _hiramekarei_half(b)
		"shibuki": _shibuki(b)
		"nuibari": _nuibari(b)
		"kabutowari": _kabutowari(b)
		"kabutowari_cekic": _kabutowari_cekic(b)


static func _v(arr: Array) -> PackedVector2Array:
	var out = PackedVector2Array()
	for p in arr:
		out.append(Vector2(p[0], p[1]))
	return out


## Sargılı sap: koyu öz + çapraz sargı bantları
static func _grip(b: MB, z0: float, z1: float, r: float, core: Color, wrapc: Color, bands := 6) -> void:
	b.add("cyl", Vector3(0, 0, (z0 + z1) * 0.5), Vector3(r * 2.0, z1 - z0, r * 2.0), core, Vector3(90, 0, 0), 10)
	for k in bands:
		var z = lerpf(z0 + 0.02, z1 - 0.02, (k + 0.5) / bands)
		b.add("torus", Vector3(0, 0, z), Vector3(r * 2.25, r * 1.4, r * 2.25), wrapc, Vector3(90, 0, 18 if k % 2 == 0 else -18), 10)


## Kubikiribōchō: dev satır — düz uzun keskin alt kenar, geniş kare uç, uca yakın yuvarlak delik,
## sapın dibinde sırtta yarım ay oyuk; kısa sargılı sap
## Kubikiribōchō (ref zabuzababa.png): koyu gri geniş dikdörtgen ağız (boy/en ~4.2), düz sırt (x+); keskin kenar (x-) boyunca beyaz
## bileylenmiş şerit, kabzaya yakın keskin kenarda derin yarım ay kesik (ağız eninin ~%30'u), uca yakın sırt tarafında yuvarlak delik,
## uçta keskin kenar köşesi sivri öne çıkar, uç kenarı içbükey kıvrılır. Kabza tabanında ince koyu muhafız plakası + sırtta küçük koyu
## yama; ince sap: siyah sargı bölümleri, aralarında gümüş halkalar, uçta gümüş topuz. Profil x -> model Y (keskin kenar -Y).
static func _kubikiri(b: MB) -> void:
	# ref zabuzababa.png: SIRT ucu en ileride; uç, sırttan keskin kenara İÇBÜKEY kıvrılıp kenarda sivri bir kanca yapar.
	# keskin kenarda kabzaya yakın yarım ay kesik, uca yakın ortada yuvarlak delik; kenar+kesik+uç boyunca beyaz ağız şeridi
	var steel = Color(0.3, 0.31, 0.33)
	var edge_c = Color(0.9, 0.91, 0.92)
	var dark = Color(0.1, 0.1, 0.11)
	var silver = Color(0.8, 0.81, 0.84)
	var sp = 0.075          # sırt (x)
	var ed = -0.36          # keskin kenar (x)
	var L = 1.86
	var tipc = []           # uç kıvrımı: sırt (sp, L) -> kenar kancası (ed, L - 0.2)
	for k in range(0, 11):
		var t = float(k) / 10.0
		tipc.append(Vector2(lerpf(sp, ed, t), L - 0.2 * t - 0.09 * sin(t * PI)))
	var c = Vector2(ed, 0.32)
	var r = 0.13
	var notch = []          # kenardaki yarım ay (kabza yakını), uçtan kabzaya doğru
	for k in range(0, 15):
		var t = PI * k / 14.0
		notch.append(Vector2(c.x + sin(t) * r, c.y + cos(t) * r))
	var pts = PackedVector2Array([Vector2(sp, 0.03)])
	for q in tipc:
		pts.append(q)
	for q in notch:
		pts.append(q)
	pts.append(Vector2(ed, 0.03))
	var outline = MB.hole(pts, Vector2((sp + ed) * 0.5 - 0.03, L - 0.36), 0.095, 24)
	b.add_slab(outline, 0.02, steel, Transform3D.IDENTITY, func(p: Vector2) -> float: return lerpf(0.006, 0.02, clampf((p.x - ed) / 0.2, 0.0, 1.0)), steel.darkened(0.3))
	# beyaz ağız şeridi: parça parça dörtgenler (kendini kesen tek çokgen üçgenlenmiyordu -> görünmüyordu)
	var w = 0.042
	var path = []           # [nokta, içe yön]
	for k in 6:
		path.append([Vector2(ed, lerpf(0.05, c.y - r, k / 5.0)), Vector2(1, 0)])
	for k in range(notch.size() - 1, -1, -1):
		var q: Vector2 = notch[k]
		path.append([q, (q - c).normalized()])
	for k in 12:
		path.append([Vector2(ed, lerpf(c.y + r, L - 0.2, k / 11.0)), Vector2(1, 0)])
	for k in range(tipc.size() - 1, 2, -1):
		var q: Vector2 = tipc[k]
		var dq: Vector2 = tipc[k - 1] - tipc[k]
		var n = Vector2(dq.y, -dq.x).normalized()
		if n.y > 0.0:
			n = -n
		path.append([q, n])
	for i in path.size() - 1:
		var p0: Vector2 = path[i][0]
		var p1: Vector2 = path[i + 1][0]
		var q = PackedVector2Array([p0, p1, p1 + path[i + 1][1] * w, p0 + path[i][1] * w])
		b.add_slab(q, 0.023, edge_c, Transform3D.IDENTITY, func(_p: Vector2) -> float: return 0.0215, edge_c.darkened(0.15))
	# muhafız: ince koyu plaka + sırt tarafında kabzaya yaslı yuvarlak koyu yama
	b.add("box", Vector3(0, (sp + ed) * 0.5, 0.02), Vector3(0.05, sp - ed + 0.05, 0.035), dark)
	var patch = PackedVector2Array()
	for k in range(0, 9):
		var t = PI * 0.5 * k / 8.0
		patch.append(Vector2(sp - 0.15 + cos(t) * 0.15, 0.04 + sin(t) * 0.17))
	patch.append(Vector2(sp - 0.15, 0.04))
	b.add_slab(patch, 0.026, dark.lightened(0.08), Transform3D.IDENTITY, Callable(), dark)
	# sap: siyah sargı + gümüş halkalar (ref: ince, uzun), gümüş topuz
	b.add("cyl", Vector3(0, 0, -0.01), Vector3(0.05, 0.04, 0.05), silver, Vector3(90, 0, 0), 10)
	for k in 4:
		var z = -0.08 - k * 0.12
		b.add("cyl", Vector3(0, 0, z), Vector3(0.038, 0.095, 0.038), dark, Vector3(90, 0, 0), 10)
		b.add("cyl", Vector3(0, 0, z - 0.06), Vector3(0.042, 0.026, 0.042), silver, Vector3(90, 0, 0), 10)
	b.add("cyl", Vector3(0, 0, -0.56), Vector3(0.044, 0.04, 0.044), silver, Vector3(90, 0, 0), 10)


## Samehada (sargılı, anime/Storm): uca doğru kalınlaşan kalın sopa, spiral beyaz bez sargısı (bantlar arası ince gri çizgi,
## yer yer bez katmanı kabarık), ucu açıkta koyu mavi pullu yuvarlak baş; örgülü sap ve kafatası topuz aynı
static func _samehada_wrapped(b: MB) -> void:
	# kaynak boyleolacak.png: sargılı gövde sapa doğru hafifçe incelir, altta bezin ucu dışa açılır;
	# sargının altından uzun, koyu lacivert, kıllı/dikenli pullu kısım çıkar (kubbe değil — gövdenin ~1/3'ü kadar uzun)
	var cloth = Color(0.94, 0.94, 0.92)
	var shade = Color(0.78, 0.79, 0.82)
	var R = 0.21
	var FL = 0.55   # yassı kesit (videoda uçtan bakınca geniş, ince oval): ince yüz sırta yaslanır (x)
	var z0 = 0.06
	var z1 = 1.15
	var n = 12
	for k in n:
		var t = (k + 0.5) / n
		var z = lerpf(z0, z1, t)
		var r = lerpf(R * 0.74, R, t)
		b.add("cyl", Vector3(0, 0, z), Vector3(r * 2.0 * FL, (z1 - z0) / n * 1.02, r * 2.0), shade, Vector3(90, 0, 0), 16)
		b.add("cyl", Vector3(0, 0, z), Vector3(r * 2.1 * FL, (z1 - z0) / n * 0.86, r * 2.1), cloth, Vector3(90 + (7.0 if k % 2 == 0 else -5.0), 0, 0), 16)
	b.add("cyl", Vector3(0, 0, z1 + 0.02), Vector3(R * 2.35 * FL, 0.06, R * 2.35), cloth, Vector3(90, 0, 0), 16)
	var sc = Color(0.18, 0.2, 0.36)
	var z2 = 1.85
	b.add("cyl", Vector3(0, 0, (z1 + z2) * 0.5), Vector3(R * 1.7 * FL, z2 - z1, R * 1.7), sc, Vector3(90, 0, 0), 14)
	b.add("sphere", Vector3(0, 0, z2), Vector3(R * 1.7 * FL, R * 1.7, R * 0.9), sc, Vector3.ZERO, 12)
	var rows = 12
	for k in rows:
		var z = lerpf(z1 + 0.04, z2 + 0.02, float(k) / (rows - 1))
		var rr = R * 0.85 * (1.0 - 0.25 * pow(float(k) / (rows - 1), 2.0))
		var cnt = 14
		for i in cnt:
			var a2 = TAU * (i + (k % 2) * 0.5) / cnt + k * 0.13
			var radial = Vector3(cos(a2) * FL, sin(a2), 0)
			var d = (Vector3(cos(a2), sin(a2), 0) * 0.75 + Vector3(0, 0, 0.66)).normalized()
			var tng = Vector3(-sin(a2), cos(a2), 0)
			var ln = 0.1 + 0.03 * ((i + k) % 3)
			b.add_xf("cone", Transform3D(Basis(tng * 0.05, d * ln, tng.cross(d).normalized() * 0.02), radial * rr + Vector3(0, 0, z) + d * ln * 0.35), sc.lightened(0.1 * ((i + k) % 2)), 3)
	# sap: uzun ince ten rengi çubuk + halkalar (önceki sap), ucunda küçük beyaz kurukafa (kaynak: samehadauc.png)
	var pole = Color(0.82, 0.68, 0.45)
	b.add("cyl", Vector3(0, 0, 0.04), Vector3(R * 1.6 * FL, 0.06, R * 1.6), cloth, Vector3(90, 0, 0), 14)
	b.add("cyl", Vector3(0, 0, -0.32), Vector3(0.055, 0.7, 0.055), pole, Vector3(90, 0, 0), 10)
	for k in 6:
		b.add("torus", Vector3(0, 0, -0.08 - k * 0.1), Vector3(0.065, 0.06, 0.065), pole.darkened(0.2), Vector3(90, 0, 0), 10)
	# kurukafa (küçük): sapın ucunda; tepesi sapın tersine (-Z), yüzü dışa (+X). Göz çukurları gömülü
	var bone = Color(0.96, 0.95, 0.9)
	var hole = Color(0.1, 0.09, 0.1)
	var k0 = 0.7
	var c0 = Vector3(0, 0, -0.71)
	b.add("sphere", c0, Vector3(0.12, 0.11, 0.12) * k0, bone, Vector3.ZERO, 16)
	b.add("box", c0 + Vector3(0.012, 0, 0.055) * k0, Vector3(0.062, 0.066, 0.04) * k0, bone)
	for sy in [-1.0, 1.0]:
		b.add("sphere", c0 + Vector3(0.046, sy * 0.023, -0.004) * k0, Vector3(0.024, 0.028, 0.028) * k0, hole, Vector3.ZERO, 10)
	b.add("box", c0 + Vector3(0.052, 0, 0.024) * k0, Vector3(0.008, 0.012, 0.014) * k0, hole)
	for i in 3:
		b.add("box", c0 + Vector3(0.0435, -0.015 + i * 0.015, 0.062) * k0, Vector3(0.003, 0.004, 0.026) * k0, hole)



## Samehada: canlı kılıç — üst üste binmiş mor-mavi pul dikenleriyle kaplı kalın gövde, uçta dişli ağız;
## örgülü sarı-bej sap, ucunda küçük kafatası
static func _samehada(b: MB) -> void:
	var sc = Color(0.3, 0.32, 0.52)
	var sc2 = Color(0.22, 0.23, 0.4)
	var L = 1.45
	# gövde özü (sapa doğru incelir, uca doğru genişler)
	for k in 8:
		var z = 0.08 + k * 0.18
		var rr = lerpf(0.12, 0.3, clampf(k / 5.0, 0.0, 1.0)) * (0.8 if k == 7 else 1.0)
		b.add("sphere", Vector3(0, 0, z), Vector3(rr * 2.0, rr * 1.7, 0.36), sc2, Vector3.ZERO, 12)
	# pullar: halka halka, geriye-dışa yatık yassı dikenler (her halka bir öncekini yarı örter)
	for k in 15:
		var z = 0.05 + k * 0.095
		var rr = lerpf(0.12, 0.3, clampf(k / 9.0, 0.0, 1.0))
		var n = 7 + int(rr * 24.0)
		for i in n:
			var a = TAU * (i + (k % 2) * 0.5) / n
			var radial = Vector3(cos(a), sin(a) * 0.85, 0)
			var d = (radial * 0.75 - Vector3(0, 0, 0.65)).normalized()   # dışa ve sapa doğru
			var tng = Vector3(-sin(a), cos(a), 0).normalized()
			var bz = tng.cross(d).normalized()
			var ln = 0.14 + rr * 0.45
			var xf = Transform3D(Basis(tng * 0.17, d * ln, bz * 0.03), radial * rr + Vector3(0, 0, z + 0.04) + d * ln * 0.4)
			b.add_xf("cone", xf, sc if (i + k) % 3 else sc2, 4)
	# uç: diş dizili ağız
	var mz = L + 0.06
	b.add("sphere", Vector3(0, 0, mz - 0.05), Vector3(0.5, 0.44, 0.24), sc2, Vector3.ZERO, 12)
	b.add("box", Vector3(0, -0.02, mz + 0.05), Vector3(0.42, 0.1, 0.04), Color(0.45, 0.08, 0.12))
	for i in 13:
		var x = lerpf(-0.19, 0.19, i / 12.0)
		b.add("cone", Vector3(x, 0.025, mz + 0.03), Vector3(0.025, 0.06, 0.02), Color(0.96, 0.95, 0.9), Vector3(180, 0, 0), 4)
		b.add("cone", Vector3(x + 0.012, -0.065, mz + 0.03), Vector3(0.025, 0.06, 0.02), Color(0.96, 0.95, 0.9), Vector3.ZERO, 4)
	# örgülü sap
	var braid = Color(0.82, 0.68, 0.38)
	for k in 12:
		var z = -0.04 - k * 0.04
		b.add("box", Vector3(0, 0, z), Vector3(0.07, 0.05, 0.05), braid, Vector3(0, 0, 40 if k % 2 == 0 else -40))
	b.add("cyl", Vector3(0, 0, -0.27), Vector3(0.05, 0.48, 0.05), braid.darkened(0.25), Vector3(90, 0, 0), 8)
	# kafatası topuz
	var bone = Color(0.94, 0.92, 0.86)
	b.add("sphere", Vector3(0, 0, -0.55), Vector3(0.08, 0.08, 0.09), bone, Vector3.ZERO, 10)
	for sx in [-1.0, 1.0]:
		b.add("sphere", Vector3(0.022 * sx, 0.015, -0.592), Vector3(0.025, 0.028, 0.02), Color(0.1, 0.1, 0.1), Vector3.ZERO, 6)


## Kiba (ref kiba.png): düz, ince, uzun açık gümüş-lavanta ağız; kabza yanında bir yana, uca yakın öbür yana çıkan kavisli kanca
## dikenler (ikisi de hafif uca doğru kıvrık); eğik kesik uç; kalın yuvarlak gümüş tsuba; kahverengi ahşap sap, gümüş topuz kapağı
static func _kiba(b: MB) -> void:
	var st = Color(0.6, 0.62, 0.72)
	var w = 0.024
	var pts = [[w, 0.05], [w, 0.12],
		[0.06, 0.14], [0.11, 0.17], [0.16, 0.205], [0.21, 0.25],   # kabza yanı diken (dış kavis)
		[0.15, 0.228], [0.1, 0.22], [0.06, 0.225], [w, 0.24],     # iç kavis
		[w, 1.04], [-w, 0.97],                                    # eğik uç
		[-w, 0.8], [-0.06, 0.785], [-0.11, 0.79], [-0.16, 0.81], [-0.21, 0.85],   # uç yanı diken
		[-0.15, 0.76], [-0.1, 0.735], [-0.06, 0.72], [-w, 0.705],
		[-w, 0.05]]
	b.add_slab(_v(pts), 0.016, st, Transform3D.IDENTITY, func(p: Vector2) -> float: return 0.005 if absf(p.x) > w * 0.8 else 0.016, st.darkened(0.2))
	b.add("box", Vector3(0, 0, 0.55), Vector3(0.018, 0.004, 0.88), st.lightened(0.25))   # orta sırt parlaklığı
	b.add("cyl", Vector3(0, 0, 0.025), Vector3(0.075, 0.035, 0.075), Color(0.72, 0.73, 0.82), Vector3(90, 0, 0), 16)   # kalın tsuba
	b.add("cyl", Vector3(0, 0, 0.025), Vector3(0.06, 0.04, 0.06), Color(0.55, 0.56, 0.66), Vector3(90, 0, 0), 16)
	b.add("cyl", Vector3(0, 0, -0.12), Vector3(0.028, 0.23, 0.028), Color(0.36, 0.22, 0.13), Vector3(90, 0, 0), 10)   # ahşap sap
	b.add("cyl", Vector3(0, 0, -0.245), Vector3(0.031, 0.03, 0.031), Color(0.5, 0.5, 0.6), Vector3(90, 0, 0), 10)
	b.add("cyl", Vector3(0, 0, -0.272), Vector3(0.032, 0.03, 0.032), Color(0.78, 0.79, 0.86), Vector3(90, 0, 0), 10)   # topuz kapağı


## Hiramekarei: çift saplı geniş yaprak-balık ağzı (koyu), uca yakın iki delik, dipte geri kıvrılan yüzgeç kanca
## Hiramekarei (ref hiramekarei.png kapalı / hiramekarei2.png açık): koyu mavi-gri geniş yaprak ağız, ortadan boydan boya ince çizgi,
## kabzaya yakın iki yanda geriye (sapa doğru) kıvrılan kanca yüzgeç, alt yarıda iki delik; üstte yan yana iki örgü sargılı kabza
## (uçta birleşen ilmek). Açık hâl: ağız ikiye ayrılır, her yarı (daha dar yaprak) kendi kabzasıyla ayrı silah (_hiramekarei_half).
## Kabza -Z, ağız +Z (tutuş z=0 kabza ortası); profil x -> Y, y -> Z.
static func _leaf(b: MB, w: float, holes: Array, dk: Color, z0: float) -> void:
	var L = 1.3
	var pts = [[0.0, 0.0], [0.05 * w, 0.0], [0.17 * w, -0.04], [0.28 * w, -0.08], [0.25 * w, -0.03], [0.16 * w, 0.06], [0.12 * w, 0.14],
		[0.2 * w, 0.34], [0.27 * w, 0.58], [0.28 * w, 0.84], [0.22 * w, 1.06], [0.12 * w, 1.22], [0.0, L],
		[-0.12 * w, 1.22], [-0.22 * w, 1.06], [-0.28 * w, 0.84], [-0.27 * w, 0.58], [-0.2 * w, 0.34], [-0.12 * w, 0.14],
		[-0.16 * w, 0.06], [-0.25 * w, -0.03], [-0.28 * w, -0.08], [-0.17 * w, -0.04], [-0.05 * w, 0.0]]
	var o = _v(pts)
	for h in holes:
		o = MB.hole(o, Vector2(h[0] * w, h[1]), h[2], 16)
	b.add_slab(o, 0.026, dk, Transform3D(Basis.IDENTITY, Vector3(0, 0, z0)), func(p: Vector2) -> float: return 0.008 if absf(p.x) > 0.2 * w else 0.026, dk.darkened(0.25))
	b.add("box", Vector3(0, 0, z0 + L * 0.5), Vector3(0.028, 0.004, L * 0.98), Color(0.55, 0.57, 0.66))   # orta çizgi


static func _hk_grip(b: MB, y: float, tilt: float) -> void:
	var cream = Color(0.86, 0.8, 0.6)
	var tan = Color(0.6, 0.45, 0.3)
	var xf = Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, y, 0))
	b.add_xf("cyl", xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.04, 0.34, 0.04)), Vector3(0, 0, -0.14)), cream, 10)
	for k in 9:
		for sg in [-1.0, 1.0]:
			b.add_xf("torus", xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, sg * 0.5) * Basis.from_scale(Vector3(0.044, 0.02, 0.044)), Vector3(0, 0, -0.29 + k * 0.035)), tan, 8)


static func _hiramekarei(b: MB) -> void:
	var dk = Color(0.24, 0.24, 0.3)
	_leaf(b, 1.0, [[0.16, 0.84, 0.05], [0.06, 1.04, 0.04]], dk, 0.03)
	for sy in [-1.0, 1.0]:
		_hk_grip(b, sy * 0.022, 0.0)
	b.add("torus", Vector3(0, 0, -0.33), Vector3(0.07, 0.07, 0.04), Color(0.15, 0.15, 0.17), Vector3(0, 90, 0), 10)   # kabza ucu ilmeği


static func _hiramekarei_half(b: MB) -> void:
	var dk = Color(0.24, 0.24, 0.3)
	_leaf(b, 0.8, [[0.14, 0.86, 0.045], [0.05, 1.04, 0.035]], dk, 0.03)
	_hk_grip(b, 0.0, 0.0)
## Shibuki: patlayıcı parşömen kılıcı — geniş düz ağız, sırtında koca parşömen rulosu, yüzü sıra sıra patlayıcı etiketlerle kaplı
## SHIBUKI — tüm kaynaklardan ortak sonuç (bombakilici, ornek2-5, boyleolmaliydi, yukardanbakis, Sketchfab "Shibuki"):
## - sap ~0.4 m ince spiral sargılı, rulo ekseninden çıkar (sağ yumruk arka uçta z 0, sol el 0.2 önde)
## - kalın koyu mor rulo (Ø0.2, ~0.9 m), uçlarında açık gri bantlar; sap tarafında gri disk, uçta gri disk + koyu mil topuzu
## - HER ŞEY rulo ekseninden geçen TEK DÜZ DÜZLEMDE (x = 0): AĞIZ (-Y, vuran kenar) geniş ince gri çerçeve + içinde gevşek duran
##   爆 kâğıt tabakası; SIRT (+Y) dar çerçeve, onun içinde de 爆 kâğıdı; rulonun mor dış bezi sırt tarafını sarar
## - çerçeve yan plakaları düzlemde yassı, kökte geniş uca doğru daralan (ornek5'teki "damla" bunun perspektifi)
const SH_Z0 := 0.41   # rulo başı
const SH_Z1 := 1.31   # rulo sonu


static func _shibuki(b: MB) -> void:
	var met = Color(0.62, 0.63, 0.67)
	var dk = met.darkened(0.3)
	var lt = met.lightened(0.12)
	var roll = Color(0.2, 0.17, 0.25)
	var cloth = Color(0.3, 0.24, 0.36)
	var z0 = SH_Z0; var z1 = SH_Z1; var zm = (z0 + z1) * 0.5
	# sap (z -0.05..0.34) + pommel + boğaz bileziği
	b.add("cyl", Vector3(0, 0, 0.145), Vector3(0.04, 0.39, 0.04), Color(0.82, 0.82, 0.82), Vector3(90, 0, 0), 10)
	for k in 11:
		b.add("cyl", Vector3(0, 0, -0.03 + k * 0.034), Vector3(0.044, 0.008, 0.044), Color(0.4, 0.4, 0.43), Vector3(90 + 28, 0, 0), 10)
	b.add("cyl", Vector3(0, 0, -0.065), Vector3(0.05, 0.03, 0.05), met, Vector3(90, 0, 0), 10)
	b.add("cyl", Vector3(0, 0, 0.35), Vector3(0.07, 0.04, 0.07), met, Vector3(90, 0, 0), 12)
	# rulo SEKİZGEN (Sketchfab sekizgen; ornek4/5'te düz yüz parlamaları): düz yüzlü prizma; uç bantları ve kapaklar da sekizgen
	var oct = func(rad: float) -> PackedVector2Array:
		var o = PackedVector2Array()
		for k in 8:
			var a = TAU * (k + 0.5) / 8.0   # düz yüz üstte/altta
			o.append(Vector2(cos(a) * rad, sin(a) * rad))   # (y, -x)
		return o
	# (add_slab bu dönüşümde yan yüzleri içe çeviriyordu -> rulo saydam görünüyordu): elle düz yüzlü, iki yönlü sekizgen prizma
	_oct_prism(b, 0.108, z0, z1, roll)
	for z in [z0 + 0.03, z1 - 0.03]:
		_oct_prism(b, 0.115, z - 0.03, z + 0.03, lt)
	for z in [z0 - 0.025, z1 + 0.025]:
		_oct_prism(b, 0.13, z - 0.025, z + 0.025, met)
	b.add("cyl", Vector3(0, 0, z1 + 0.08), Vector3(0.085, 0.07, 0.085), Color(0.12, 0.1, 0.14), Vector3(90, 0, 0), 12)   # mil topuzu
	# çerçeveler (x = 0 düzleminde): yan plakalar kökte geniş (diske kaynaklı), dışa doğru daralır; dış çubuk
	for fr in [[-1.0, 0.48], [1.0, 0.17]]:   # -Y: geniş kâğıtlı AĞIZ (vuran taraf); +Y: dar sırt (o da kâğıtlı)
		var sg = float(fr[0]); var L = float(fr[1])
		for zs in [[z0 - 0.025, 1.0], [z1 + 0.025, -1.0]]:
			var zc = float(zs[0]); var zi = float(zs[1])   # zi: rulonun içine doğru
			# yan plaka profili (y, z): kökte 0.09 geniş, uçta 0.04
			var pl = [[sg * 0.06, zc - zi * 0.025], [sg * 0.06, zc + zi * 0.065], [sg * L, zc + zi * 0.04], [sg * (L + 0.02), zc - zi * 0.025]]
			b.add_slab(_v(pl), 0.018, met, Transform3D.IDENTITY, Callable(), dk)
			b.add("sphere", Vector3(0.011, sg * (L - 0.03), zc + zi * 0.01), Vector3(0.012, 0.012, 0.012), dk, Vector3.ZERO, 6)
			b.add("sphere", Vector3(-0.011, sg * (L - 0.03), zc + zi * 0.01), Vector3(0.012, 0.012, 0.012), dk, Vector3.ZERO, 6)
		b.add_slab(_v([[sg * (L - 0.02), z0 - 0.05], [sg * (L + 0.02), z0 - 0.05], [sg * (L + 0.02), z1 + 0.05], [sg * (L - 0.02), z1 + 0.05]]), 0.018, met, Transform3D.IDENTITY, Callable(), dk)
		b.add("box", Vector3(0, sg * (L + 0.02), zm), Vector3(0.008, 0.006, z1 - z0 + 0.1), dk)   # dış kenar çizgisi
		# çerçevenin içi DOLU: ince metal plaka (kılıcın gövdesi); kâğıtlar ön yüzünde (-x), arka yüz metal
		b.add_slab(_v([[sg * 0.06, z0 + 0.0], [sg * (L - 0.01), z0 + 0.0], [sg * (L - 0.01), z1], [sg * 0.06, z1]]), 0.01, met.darkened(0.08), Transform3D(Basis.IDENTITY, Vector3(0.007, 0, 0)), Callable(), dk)


## Düz yüzlü sekizgen prizma (z ekseni boyunca, düz yüz üstte/altta): yüz normalleri düz, üçgenler iki yönlü (asla saydam görünmez)
static func _oct_prism(b: MB, rad: float, za: float, zb: float, col: Color) -> void:
	var P = []
	for k in 8:
		var a = TAU * (k + 0.5) / 8.0
		P.append(Vector2(cos(a) * rad, sin(a) * rad))   # (x, y)
	var quad = func(q: Array, n: Vector3):
		for wind in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:
			var base = b.verts.size()
			for v in q:
				b.verts.append(v)
				b.normals.append(n if wind[1] == 1 else -n)
				b.colors.append(col)
				b.uvs.append(Vector2.ZERO)
			for i in wind:
				b.idx.append(base + i)
	for k in 8:
		var p0: Vector2 = P[k]; var p1: Vector2 = P[(k + 1) % 8]
		var mid = (p0 + p1) * 0.5
		quad.call([Vector3(p0.x, p0.y, za), Vector3(p1.x, p1.y, za), Vector3(p1.x, p1.y, zb), Vector3(p0.x, p0.y, zb)], Vector3(mid.x, mid.y, 0).normalized())
	for cap in [[za, -1.0], [zb, 1.0]]:
		for k in 8:
			var p0: Vector2 = P[k]; var p1: Vector2 = P[(k + 1) % 8]
			quad.call([Vector3(0, 0, cap[0]), Vector3(p0.x, p0.y, cap[0]), Vector3(p1.x, p1.y, cap[0]), Vector3(0, 0, cap[0])], Vector3(0, 0, cap[1]))


## Shibuki'nin dokulu parçası: -Y çerçevesinde gevşek duran 爆 kâğıt tabakası (çerçeveye tam yapışık değil, hafif kalkık/sarkık)
static var _tag_mat: ShaderMaterial
static func shibuki_tags(m: ArrayMesh) -> void:
	if _tag_mat == null:
		_tag_mat = ShaderMaterial.new()
		_tag_mat.shader = load("res://shaders/toon.gdshader")
		_tag_mat.set_shader_parameter("use_vertex_color", false)
		_tag_mat.set_shader_parameter("tex", load("res://assets/weapons/shibuki_tags.png"))
		_tag_mat.set_shader_parameter("rim_amount", 0.1)
		_tag_mat.set_shader_parameter("tint", Color(0.86, 0.85, 0.83))
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 = SH_Z0 + 0.07; var z1 = SH_Z1 - 0.07
	# [x ofseti fonksiyonu yerine sabit kavis], ağız: rulodan teğet, çerçevenin hafif önünde gevşek; sırt: dar düz şerit
	var sheets = []
	var M = 6
	var wide = []
	for k in M + 1:
		var t = float(k) / M
		wide.append(Vector2(-0.07 * (1.0 - t) - 0.016 - 0.014 * sin(t * PI), -0.07 - t * 0.39))   # (x, y)
	sheets.append([wide, 0.6])
	var back = []
	for k in 3:
		var t = float(k) / 2.0
		back.append(Vector2(0.06 * (1.0 - t) + 0.012, 0.075 + t * 0.085))
	sheets.append([back, 0.13])
	for sh in sheets:
		var pts: Array = sh[0]
		var uw = float(sh[1])
		var n = pts.size() - 1
		for sd in [1.0, -1.0]:
			for k in n:
				var pa: Vector2 = pts[k]; var pb: Vector2 = pts[k + 1]
				var nrm = Vector3(pb.y - pa.y, -(pb.x - pa.x), 0).normalized() * sd
				var o = nrm * 0.002
				var q = [Vector3(pa.x, pa.y, z0) + o, Vector3(pb.x, pb.y, z0) + o, Vector3(pb.x, pb.y, z1) + o, Vector3(pa.x, pa.y, z1) + o]
				var u0 = uw * k / n; var u1 = uw * (k + 1) / n
				var uv = [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1.15), Vector2(u0, 1.15)]
				for order in [[0, 2, 1, 0, 3, 2], [0, 1, 2, 0, 2, 3]]:
					for i in order:
						st.set_normal(nrm)
						st.set_uv(uv[i])
						st.add_vertex(q[i])
	st.commit(m)
	m.surface_set_material(m.get_surface_count() - 1, _tag_mat)


## Nuibari: uzun ince iğne-kılıç; sapın dibindeki iğne gözünden sarkan tel
## NUIBARI (ref nuibari.png): çok uzun ince iğne-kılıç — üstte uzun baklava (çapraz) sargılı kabza, kabza ucunda iğne gözü
## (tel buradan geçer, telin kendisi kombo sırasında dinamik), kabzadan sonra boydan boya ince düz ağız, iğne gibi sivri uç.
## Kabza 0, ağız +Z (toplam ~1.9 m).
static func _nuibari(b: MB) -> void:
	var st = Color(0.8, 0.82, 0.86)
	var dk = Color(0.2, 0.2, 0.23)
	# kabza: koyu öz + çapraz (baklava) sargı
	b.add("cyl", Vector3(0, 0, -0.16), Vector3(0.036, 0.42, 0.036), dk, Vector3(90, 0, 0), 10)
	for k in 12:
		var z = -0.35 + k * 0.034
		for sg in [-1.0, 1.0]:
			b.add("torus", Vector3(0, 0, z), Vector3(0.042, 0.026, 0.042), Color(0.58, 0.58, 0.62), Vector3(90, 0, 28 * sg), 8)
	b.add("cyl", Vector3(0, 0, 0.06), Vector3(0.03, 0.03, 0.03), Color(0.3, 0.3, 0.34), Vector3(90, 0, 0), 10)   # bilezik
	# ağız: boydan boya incelen ince çubuk + iğne ucu
	b.add_xf("cone", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90)) * Basis.from_scale(Vector3(0.024, 1.5, 0.024)), Vector3(0, 0, 0.82)), st, 8)
	b.add("cyl", Vector3(0, 0, 0.3), Vector3(0.022, 0.46, 0.022), st, Vector3(90, 0, 0), 8)
	# iğne gözü: kabza ucunda yassı halka
	b.add("torus", Vector3(0, 0, -0.42), Vector3(0.07, 0.07, 0.05), st, Vector3(0, 90, 0), 10)


## KABUTOWARI — kabuto1-4 ortak sonucu: iki ayrı silah, sap uçlarındaki halkalar arasında halat (halat CharacterModel'de, dinamik).
## BALTA (sağ el, "kabutowari"): kahverengi örgü sap, ucunda koyu halka; kafada geniş hilal ağız (ortası oval delik, kenarı açık),
## arkasında (+Y) dikdörtgen koyu topuz bloğu. Kabza 0, sap +Z, ağız -Y, yassı yüz X.
static func _kabutowari(b: MB) -> void:
	var brown = Color(0.5, 0.35, 0.22)
	var steel = Color(0.56, 0.58, 0.62)
	var poll = Color(0.24, 0.31, 0.31)
	_grip(b, -0.1, 0.66, 0.026, brown, brown.darkened(0.3), 11)
	b.add("torus", Vector3(0, 0, -0.16), Vector3(0.13, 0.13, 0.13), poll, Vector3(0, 0, 90), 14)   # sap ucu halkası (halat buraya)
	var out = _v([[-0.03, 0.44], [-0.12, 0.42], [-0.24, 0.36], [-0.36, 0.27], [-0.41, 0.4], [-0.43, 0.54], [-0.41, 0.68], [-0.36, 0.81],
		[-0.24, 0.72], [-0.12, 0.66], [-0.03, 0.64]])
	var holed = MB.hole(out, Vector2(-0.22, 0.54), 0.05, 14)   # ref3: ağzın ortasında oval delik
	b.add_slab(holed, 0.035, steel, Transform3D.IDENTITY, func(q: Vector2) -> float: return 0.012 if q.x < -0.37 else 0.036, steel.darkened(0.2))
	# açık renkli keskin kenar şeridi (dış yay)
	var arc = [[-0.36, 0.27], [-0.41, 0.4], [-0.43, 0.54], [-0.41, 0.68], [-0.36, 0.81]]
	var band = []
	for q in arc:
		band.append([q[0], q[1]])
	for k in range(arc.size() - 1, -1, -1):
		band.append([arc[k][0] + 0.045, arc[k][1] + (0.02 if k == 0 else (-0.02 if k == arc.size() - 1 else 0.0))])
	b.add_slab(_v(band), 0.016, Color(0.86, 0.88, 0.92), Transform3D.IDENTITY, Callable(), Color(0.7, 0.72, 0.76))
	b.add("box", Vector3(0, 0.11, 0.54), Vector3(0.085, 0.2, 0.3), poll)            # arka topuz bloğu (ref1/ref4: uzun, dışa taşan)
	b.add("box", Vector3(0, 0.0, 0.54), Vector3(0.06, 0.07, 0.25), poll.darkened(0.1))   # sapı kavrayan yuva


## ÇEKİÇ (sol el, "kabutowari_cekic"): fıçı biçimli koyu kafa (sapa dik, ±Y), ortasında kahverengi örgü bant; örgü sap, ucunda halka
static func _kabutowari_cekic(b: MB) -> void:
	var brown = Color(0.55, 0.4, 0.27)
	var slate = Color(0.3, 0.31, 0.38)
	_grip(b, -0.1, 0.5, 0.026, brown.darkened(0.08), brown.darkened(0.35), 9)
	b.add("torus", Vector3(0, 0, -0.16), Vector3(0.13, 0.13, 0.13), slate.darkened(0.2), Vector3(0, 0, 90), 14)
	var hc = Vector3(0, 0, 0.62)
	b.add("cyl", hc, Vector3(0.3, 0.44, 0.3), slate, Vector3.ZERO, 20)                     # fıçı gövde
	for sy in [-1.0, 1.0]:
		b.add("cyl", hc + Vector3(0, sy * 0.215, 0), Vector3(0.27, 0.03, 0.27), slate.darkened(0.25), Vector3.ZERO, 20)   # yüzler
		b.add("cyl", hc + Vector3(0, sy * 0.13, 0), Vector3(0.31, 0.1, 0.31), slate.lightened(0.05), Vector3.ZERO, 20)    # fıçı şişkinliği
	b.add("cyl", hc, Vector3(0.318, 0.17, 0.318), brown, Vector3.ZERO, 20)                 # örgü bant
	for k in 12:   # bant üstünde çapraz örgü çizgileri
		var a = TAU * k / 12.0
		b.add_xf("box", Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, deg_to_rad(35.0 if k % 2 == 0 else -35.0)) * Basis.from_scale(Vector3(0.012, 0.17, 0.01)),
			hc + Vector3(sin(a) * 0.16, 0, cos(a) * 0.16)), brown.darkened(0.35))
