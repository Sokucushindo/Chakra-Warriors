class_name KakuzuMasks
extends RefCounted
## Jiongu: çalınmış kalplerin maskeleri sırtta, deriye dikili (ref refs/kakuzu_maske/Kakuzu_with_masks.png: 2x2 dizili dört
## beyaz yuvarlak maske, çevrelerinde kalın siyah dikişler). Her kalbin doğası kendi maskesini taşır:
##  katon  = kırmızı koca ağızlı, dişli (sağ üst)      fuuton = açık mavi damla işaretli, küçük gagalı (sol üst)
##  raiton = boynuzlu, sarı gagalı, dişli (sol alt)     suiton = koyu mavi diş işaretli, gagalı (sağ alt)
## Oyuncu isteği (2026-12-12): maskeler kıyafetin üstünden de görünsün → sırt yüzeyinin biraz dışına oturur.

const WHITE := Color(0.95, 0.94, 0.9)
const INK := Color(0.07, 0.06, 0.07)
const SLOT := [Vector2(-0.074, 0.02), Vector2(0.074, 0.02), Vector2(-0.074, -0.125), Vector2(0.074, -0.125)]


## els: kalplerin doğaları (en çok 4). ch: göğüs merkezi (model uzayı), sırt -Z.
static func build(m: CharacterModel, els: Array, ch: Vector3, toon: Material, back_z := -0.108) -> void:
	if els.is_empty():
		return
	var mb := MB.new()
	for i in mini(els.size(), 4):
		_mask(mb, String(els[i]), Vector3(SLOT[i].x, SLOT[i].y, 0.0))
	m._mesh_on("UpperChest", mb.build(toon), Transform3D(Basis.IDENTITY, ch + Vector3(0, 0.0, back_z)))


## Tek maske: merkez c, yüzü -Z'ye bakar
static func _mask(mb: MB, el: String, c: Vector3) -> void:
	var r := 0.06
	mb.add("sphere", c + Vector3(0, 0, 0.012), Vector3(r * 2.0, r * 2.15, 0.07), WHITE, Vector3.ZERO, 12)
	# dikişler: maskenin çevresinde ışınsal kısa siyah iplikler
	for k in 10:
		var a := TAU * k / 10.0 + 0.2
		var p := c + Vector3(cos(a) * (r + 0.006), sin(a) * (r * 1.07 + 0.006), 0.022)
		mb.add("box", p, Vector3(0.02, 0.007, 0.007), INK, Vector3(0, 0, rad_to_deg(a)))
	var f := -0.026   # yüz ayrıntılarının derinliği (maskenin önü)
	match el:
		"katon":
			for sx in [-1.0, 1.0]:
				mb.add("sphere", c + Vector3(0.028 * sx, 0.036, f + 0.004), Vector3(0.02, 0.014, 0.01), INK, Vector3.ZERO, 6)
			mb.add("box", c + Vector3(0, -0.018, f + 0.002), Vector3(0.088, 0.046, 0.008), Color(0.75, 0.08, 0.1))
			mb.add("box", c + Vector3(0, -0.006, f - 0.004), Vector3(0.074, 0.011, 0.006), WHITE)
			mb.add("box", c + Vector3(0, -0.03, f - 0.004), Vector3(0.074, 0.011, 0.006), WHITE)
			for k in 5:
				mb.add("box", c + Vector3(-0.032 + k * 0.016, -0.018, f - 0.005), Vector3(0.003, 0.034, 0.006), INK)
		"fuuton":
			for sx in [-1.0, 1.0]:
				mb.add("sphere", c + Vector3(0.03 * sx, 0.02, f + 0.006), Vector3(0.016, 0.016, 0.01), INK, Vector3.ZERO, 6)
			mb.add("cone", c + Vector3(0, -0.012, f - 0.012), Vector3(0.03, 0.04, 0.03), WHITE.darkened(0.08), Vector3(-90, 0, 0), 6)
			mb.add("sphere", c + Vector3(0.036, -0.004, f + 0.006), Vector3(0.026, 0.042, 0.01), Color(0.45, 0.72, 0.9), Vector3(0, 0, 18), 8)
			mb.add("box", c + Vector3(0, -0.04, f + 0.006), Vector3(0.05, 0.005, 0.008), INK)
		"raiton":
			for sx in [-1.0, 1.0]:
				mb.add("cone", c + Vector3(0.058 * sx, 0.062, 0.0), Vector3(0.022, 0.06, 0.022), WHITE, Vector3(0, 0, -24 * sx), 6)
				mb.add("sphere", c + Vector3(0.028 * sx, 0.03, f + 0.005), Vector3(0.02, 0.016, 0.01), INK, Vector3.ZERO, 6)
			mb.add("cone", c + Vector3(0, 0.002, f - 0.016), Vector3(0.03, 0.05, 0.03), Color(0.95, 0.72, 0.15), Vector3(-90, 0, 0), 6)
			mb.add("box", c + Vector3(0, -0.038, f + 0.004), Vector3(0.07, 0.022, 0.01), INK)
			for k in 4:
				mb.add("box", c + Vector3(-0.024 + k * 0.016, -0.038, f - 0.003), Vector3(0.011, 0.016, 0.008), WHITE)
		_:   # suiton
			for sx in [-1.0, 1.0]:
				mb.add("sphere", c + Vector3(0.03 * sx, 0.026, f + 0.006), Vector3(0.018, 0.012, 0.01), INK, Vector3.ZERO, 6)
			mb.add("cone", c + Vector3(-0.008, -0.004, f - 0.012), Vector3(0.028, 0.044, 0.028), WHITE.darkened(0.08), Vector3(-90, 0, 0), 6)
			mb.add("cone", c + Vector3(0.034, -0.02, f + 0.004), Vector3(0.024, 0.06, 0.01), Color(0.1, 0.2, 0.55), Vector3(0, 0, 160), 6)
			mb.add("box", c + Vector3(-0.004, -0.044, f + 0.006), Vector3(0.05, 0.005, 0.008), INK)
