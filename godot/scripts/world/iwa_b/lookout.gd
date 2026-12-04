extends RefCounted
## IWA GÖZETLEME KULESİ — elle 3B (2026-12-05). build_site(b, v, 0.0). Paylaşılan etkileşim tepede (0, 41.3, 0) r 8:
## aşınmış kaya iğnesi (küt, oyma pencereli) + tepesinde yürünür yuvarlak taş platform (y 40.6..41.2, r 7), korkuluk taşları,
## dört direkli küçük gözcü köşkü ve turuncu küt başlık. Kaya yüzü duvar koşusuyla tırmanılır (çarpışma kayanın kendi şekli).

const K = preload("res://scripts/world/iwa_b/kit.gd")


static func build_site(b, v: Dictionary, _a: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v["id"]) + "_iwa_kule")
	var info := K.rock(b, 0.0, -0.6, 0.0, 8.0, 40.4, 940, Color(0.55, 0.52, 0.48), 0.62, true)
	K.carve(b, info, rng, 0.7, 1)
	# platform: dolu taş disk (kaya tepesini örter) + alt konsol halkası
	b.cyl(Vector3(0, 40.6, 0), 14.0, 1.2, Color(0.6, 0.57, 0.53), true, 20)
	b.cyl(Vector3(0, 39.6, 0), 11.0, 1.0, Color(0.47, 0.44, 0.41), true, 18)
	for k in 12:   # alçak korkuluk taşları (aralıklı: kenardan bakılır)
		var a := TAU * k / 12.0
		b.box(Vector3(sin(a) * 6.5, 41.65, cos(a) * 6.5), Vector3(1.6, 0.9, 0.6), Color(0.5, 0.47, 0.44), rad_to_deg(a), true)
	# gözcü köşkü: 4 ahşap direk + başlık (platform ortası boş, etkileşim dairesi açık)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		b.cyl(Vector3(sin(a) * 4.2, 43.7, cos(a) * 4.2), 0.4, 4.6, K.WOOD_D, true, 6)
	b.cyl(Vector3(0, 46.1, 0), 10.0, 0.4, K.WOOD, false, 16)
	K.cap(b, 0.0, 46.3, 0.0, 5.0, K.CAP_ORANGE, 3.8)
	K.lantern(b, 3.0, 3.0, 41.2)
