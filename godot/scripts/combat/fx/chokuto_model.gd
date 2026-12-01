extends RefCounted
## Kusanagi Tarzı Chokutō modeli = Sasuke'nin savaş sonrası yeni kılıcı (Narutopedia "Sword of Kusanagi (Scientific Ninja Tool)",
## refs/chokuto/: Sasukes_New_Sword.png yakın sap karesi, Sasuke_Vs_Urashiki.png saplama). Kaynak tarifi: uzun, düz, tek ağızlı
## ninjatō; sap BEYAZ BEZ sargılı (sargı aralarında koyu baklava), düz pürüzsüz İKİ KONİ biçimli BRONZ tsuba, düz yuvarlak
## kashira; kırmızı saya, sırta kayışla (kın: CharacterModel.SAYA / low_back). Mevcut Kusanagi'den (siyah sipersiz sap) ayrı.
## Kabza 0 (yumruk), ağız +Z, yassı yüz X, keskin ağız +Y.

const BL = preload("res://scripts/actors/blade_loft.gd")

const Z_POMMEL := -0.15
const Z_TSUBA := 0.078
const Z_BLADE := 0.112
const Z_TIP := 1.0
const TIP_LEN := 0.085


static func build(b: MB) -> void:
	var steel = Color(0.82, 0.84, 0.88)
	var steel_d = Color(0.62, 0.64, 0.69)
	var edge = Color(0.98, 0.99, 1.0)
	var mune = Color(0.52, 0.54, 0.59)
	var bronze = Color(0.7, 0.5, 0.26)
	_blade(b, steel, steel_d, edge, mune)
	_handle(b)
	_tsuba(b, bronze)


## Ağız: kusanagi'den biraz geniş ve uzun ninjatō; 7 köşeli kesit, uçta keskin ağız sırta kalkar (eğik kesik uç)
static func _blade(b: MB, steel: Color, steel_d: Color, edge: Color, mune: Color) -> void:
	var secs := []
	var zs := []
	var z_tip0 := Z_TIP - TIP_LEN
	var zl := [Z_BLADE - 0.02, Z_BLADE]
	var k := 1
	while Z_BLADE + k * 0.08 < z_tip0:
		zl.append(Z_BLADE + k * 0.08)
		k += 1
	for u in [0.0, 0.1, 0.22, 0.36, 0.5, 0.64, 0.78, 0.9, 0.97, 1.0]:
		zl.append(z_tip0 + u * TIP_LEN)
	for z in zl:
		var t_len := clampf((z - Z_BLADE) / (z_tip0 - Z_BLADE), 0.0, 1.0)
		var w := lerpf(0.0158, 0.0142, t_len)
		var th := lerpf(0.0046, 0.0037, t_len)
		var u := clampf((z - z_tip0) / TIP_LEN, 0.0, 1.0)
		var ys := -w
		var ye := -w + 2.0 * w * pow(1.0 - pow(u, 1.3), 0.7)
		var f := lerpf(0.3, 0.05, clampf(u / 0.3, 0.0, 1.0))
		th *= lerpf(1.0, 0.18, pow(u, 0.8))
		var span := ye - ys
		var y_sh := ys + span * f
		var y_bv := ys + span * 0.84
		secs.append(PackedVector2Array([
			Vector2(0.0, ye), Vector2(th * 0.32, y_bv), Vector2(th, y_sh), Vector2(th * 0.72, ys),
			Vector2(-th * 0.72, ys), Vector2(-th, y_sh), Vector2(-th * 0.32, y_bv)]))
		zs.append(z)
	BL.loft(b, secs, zs, [edge, steel, steel_d, mune, steel_d, steel, edge], true, true, true)


## Sap: koyu çekirdek + çapraz sarılı beyaz bez şeritler (aralarında koyu baklava kalır) + düz yuvarlak kashira
static func _handle(b: MB) -> void:
	var core = Color(0.16, 0.15, 0.16)
	var cloth = Color(0.92, 0.9, 0.85)
	var L := Z_TSUBA - 0.004 - (Z_POMMEL + 0.012)
	var zc := (Z_TSUBA - 0.004 + Z_POMMEL + 0.012) * 0.5
	b.add("cyl", Vector3(0, 0, zc), Vector3(0.0315, L, 0.0365), core, Vector3(90, 0, 0), 14)
	# tsuka-maki: iki yöne eğik bez halkalar art arda; kesiştikleri yerde bez, arada koyu baklava
	var n := 8
	for i in n:
		var z := Z_POMMEL + 0.03 + (float(i) + 0.5) * (L - 0.03) / float(n)
		for s in [-1.0, 1.0]:
			b.add("cyl", Vector3(0, 0, z), Vector3(0.0345, 0.011, 0.0395), cloth.darkened(0.04 if s > 0.0 else 0.0), Vector3(90.0 + s * 30.0, 0, 0), 14)
	# kashira (dipte düz yuvarlak başlık) + fuchi (tsuba önünde ince bilezik)
	b.add("cyl", Vector3(0, 0, Z_POMMEL + 0.006), Vector3(0.036, 0.014, 0.041), Color(0.58, 0.41, 0.2), Vector3(90, 0, 0), 16)
	b.add("cyl", Vector3(0, 0, Z_POMMEL - 0.002), Vector3(0.03, 0.004, 0.034), Color(0.45, 0.32, 0.16), Vector3(90, 0, 0), 16)
	b.add("cyl", Vector3(0, 0, Z_TSUBA - 0.01), Vector3(0.035, 0.012, 0.04), Color(0.6, 0.43, 0.21), Vector3(90, 0, 0), 16)


## Tsuba: pürüzsüz iki koni (ortada en geniş, iki yana incelir), bronz; ağzın geçtiği yerde
static func _tsuba(b: MB, bronze: Color) -> void:
	b.add("cone", Vector3(0, 0, Z_TSUBA - 0.008), Vector3(0.062, 0.016, 0.07), bronze.darkened(0.08), Vector3(-90, 0, 0), 20)
	b.add("cone", Vector3(0, 0, Z_TSUBA + 0.008), Vector3(0.062, 0.016, 0.07), bronze, Vector3(90, 0, 0), 20)
	b.add("cyl", Vector3(0, 0, Z_TSUBA), Vector3(0.064, 0.003, 0.072), bronze.lightened(0.15), Vector3(90, 0, 0), 20)   # en geniş kenar parlak
