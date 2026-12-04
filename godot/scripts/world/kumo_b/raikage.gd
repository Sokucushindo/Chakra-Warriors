extends RefCounted
## Raikage binası (2026-12-05, elle 3B). Kaynak: köyler/Kumogakure.webp + _tmp/kref/kumo_ref*.jpg / kumo_tower.jpg (anime):
## en yüksek kaya iğnesinin tepesine oturmuş dev mavi "yumurta / ampul" gövde — altta dar, üst üçte birde en geniş; gövde boyunca
## dikey nervürler (dilimli kubbe gibi), alt kısımda üst üste sarı korkuluklu halka kuşaklar, üst kısımda geniş sarı balkon kuşağı ve
## üstünde sarı dikmeli cam pencere kuşağı; önde sarı yuvarlak çerçeveli beyaz diskte 雷 arması; tepede düz sırt, yeşillik kuşağı,
## kaya başlık ve üç ayaklı ince anten kulesi (küçük kubbeli platform).
## build(b, x, n, dn): taban (gövdenin en alt noktası) yerel (x, 0, n); köyde b.yoff = zirve platformu. Ön (arma) dn = -1 ise güney.

const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const BODY := Color(0.27, 0.45, 0.64)
const RIB := Color(0.2, 0.35, 0.52)
const YEL := Color(0.93, 0.76, 0.2)
const GLASS := Color(0.55, 0.72, 0.85)
const WHITE := Color(0.96, 0.96, 0.94)
const ROCK := Color(0.58, 0.55, 0.5)
const GREEN := Color(0.3, 0.5, 0.26)
const METAL := Color(0.62, 0.6, 0.56)

## Gövde profili (yarıçap, yükseklik): altta sivri, ~y 60'ta en geniş, üstte düz sırt
const PROF := [Vector2(5.0, 0.0), Vector2(13.0, 4.0), Vector2(22.0, 10.0), Vector2(30.0, 18.0), Vector2(36.5, 28.0), Vector2(41.0, 40.0),
	Vector2(44.0, 52.0), Vector2(45.0, 62.0), Vector2(44.0, 72.0), Vector2(41.0, 81.0), Vector2(36.0, 88.0), Vector2(30.0, 92.0)]
const TOP := 92.0


static func build(b, x: float, n: float, dn: float) -> void:
	var c := Vector3(x, 0, n)
	var face := 0.0 if dn < 0.0 else 180.0   # arma yönü (yerel açı, 180 = güney)
	var fa := face + 180.0
	# --- gövde (dışbükey: çarpışma kendi profilinden; Raikage zirvesine tırmanılabilir)
	KIT.lathe(b, c, PROF, BODY, 48, true)
	# dikey nervürler: profil boyunca ince koyu çubuklar
	var ribs := 40
	for k in ribs:
		var a := 360.0 * k / ribs
		var dv := KIT.dirv(a)
		for i in PROF.size() - 1:
			var p0: Vector2 = PROF[i]
			var p1: Vector2 = PROF[i + 1]
			if p0.y >= 44.0 and p1.y <= 72.0:
				continue   # cam kuşağında nervür yok (sarı dikmeler var)
			KIT.rod(b, c + Vector3(dv.x * (p0.x + 0.25), p0.y, dv.y * (p0.x + 0.25)), c + Vector3(dv.x * (p1.x + 0.25), p1.y, dv.y * (p1.x + 0.25)), 0.55, RIB, 4)
	# --- alt halka kuşakları (sarı korkuluklu): ref'te gövdenin dar alt kısmı kat kat halka
	for y in [7.0, 14.0, 22.0, 31.0]:
		var r := KIT.r_at(PROF, y)
		KIT.lathe(b, c + Vector3(0, y - 0.6, 0), [Vector2(r + 1.6, 0.0), Vector2(r + 1.6, 1.2)], BODY.darkened(0.1), 40, false)
		KIT.ring(b, c + Vector3(0, y + 0.9, 0), r + 1.5, 0.22, YEL, 48, 4)
		KIT.ring(b, c + Vector3(0, y + 0.1, 0), r + 1.65, 0.16, YEL, 48, 4)
	# --- ana balkon kuşağı (geniş sarı bant) + cam pencere kuşağı (sarı dikmeler)
	var by := 44.0
	var rb := KIT.r_at(PROF, by)
	KIT.lathe(b, c + Vector3(0, by - 1.6, 0), [Vector2(rb + 0.2, 0.0), Vector2(rb + 3.4, 1.2), Vector2(rb + 3.4, 3.2), Vector2(rb + 0.2, 3.4)], YEL, 56, false)
	var gl: Array = []
	for i in 9:
		var y := 47.0 + i * 3.0
		gl.append(Vector2(KIT.r_at(PROF, y) + 0.35, y))
	KIT.lathe(b, c, gl, GLASS, 56, false)
	for k in 36:
		var a := 360.0 * (k + 0.5) / 36.0
		var dv := KIT.dirv(a)
		for i in gl.size() - 1:
			var g0: Vector2 = gl[i]
			var g1: Vector2 = gl[i + 1]
			KIT.rod(b, c + Vector3(dv.x * (g0.x + 0.35), g0.y, dv.y * (g0.x + 0.35)), c + Vector3(dv.x * (g1.x + 0.35), g1.y, dv.y * (g1.x + 0.35)), 0.7, YEL, 4)
	for y in [55.0, 63.0]:   # cam kuşağında ince yatay kayıtlar
		KIT.ring(b, c + Vector3(0, y, 0), KIT.r_at(PROF, y) + 0.55, 0.22, YEL.darkened(0.1), 56, 3)
	var ty := 72.5
	KIT.lathe(b, c + Vector3(0, ty - 0.8, 0), [Vector2(KIT.r_at(PROF, ty) + 0.2, 0.0), Vector2(KIT.r_at(PROF, ty) + 2.0, 0.8), Vector2(KIT.r_at(PROF, ty) + 2.0, 1.8), Vector2(KIT.r_at(PROF, ty) + 0.2, 2.0)], YEL, 56, false)
	KIT.ring(b, c + Vector3(0, 82.0, 0), KIT.r_at(PROF, 82.0) + 0.6, 0.35, YEL, 48, 4)
	# --- arma: balkon kuşağının üstünde, önde: sarı yuvarlak çerçeve (kalkan), beyaz disk, 雷
	var dvf := KIT.dirv(fa)
	var er := KIT.r_at(PROF, 49.0)
	var ep := c + Vector3(dvf.x * (er + 1.4), 49.0, dvf.y * (er + 1.4))
	var wp: Vector3 = b.w(ep)
	var bas := Basis(Vector3.UP, deg_to_rad(-fa))
	var mb: MB = b._mb(wp, 20.0)
	mb.add_soft(wp + Vector3(0, -2.6, 0), Vector3(15.0, 4.0, 1.4), 0.5, YEL, bas, 2)   # alt omuz
	mb.add_xf("cyl", Transform3D(bas * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(15.5, 1.4, 15.5)), wp), YEL, 32)
	mb.add_xf("cyl", Transform3D(bas * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(12.2, 1.6, 12.2)), wp + bas * Vector3(0, 0, -0.3)), Color(0.3, 0.5, 0.72), 32)
	mb.add_xf("cyl", Transform3D(bas * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(10.4, 1.8, 10.4)), wp + bas * Vector3(0, 0, -0.45)), WHITE, 32)
	b.kanji(ep + Vector3(dvf.x * 1.5, 0.0, dvf.y * 1.5), "雷", 7.6, Color(0.1, 0.12, 0.18), fa + 180.0)
	# --- sırt: düz çatı diski, yeşillik kuşağı, kaya başlık, anten kulesi
	KIT.lathe(b, c + Vector3(0, TOP, 0), [Vector2(30.4, -0.6), Vector2(30.4, 1.2), Vector2(0.0, 1.4)], BODY.darkened(0.15), 48, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for k in 26:
		var a := 360.0 * k / 26.0 + rng.randf_range(-4, 4)
		var dv := KIT.dirv(a)
		var rr := rng.randf_range(21.0, 27.0)
		b.sphere(c + Vector3(dv.x * rr, TOP + 3.0 + rng.randf_range(0, 2.0), dv.y * rr), Vector3(7.5, 5.5, 7.5) * rng.randf_range(0.8, 1.2), GREEN.darkened(rng.randf() * 0.2), 9)
	b.crag(c + Vector3(0, TOP + 0.5, 0), 34.0, 30.0, ROCK, 205, true, 20.0)
	for k in 6:
		var a := 60.0 * k + 15.0
		var dv := KIT.dirv(a)
		b.sphere(c + Vector3(dv.x * 12.0, TOP + 9.0 + k % 3 * 3.0, dv.y * 12.0), Vector3(6, 3.5, 6), GREEN.darkened(0.1 * (k % 2)), 8)
	var my := TOP + 28.0
	for k in 3:   # üç ayaklı anten kulesi (ref: tepede ince kafes direk + küçük kubbeli platform)
		var dv := KIT.dirv(120.0 * k)
		KIT.rod(b, c + Vector3(dv.x * 4.0, my - 1.0, dv.y * 4.0), c + Vector3(dv.x * 0.9, my + 16.0, dv.y * 0.9), 0.6, METAL, 6, true)
	for y in [my + 5.0, my + 10.0]:
		var rr2 := lerpf(3.6, 1.1, (y - my) / 16.0)
		KIT.ring(b, c + Vector3(0, y, 0), rr2, 0.18, METAL, 16, 3)
	b.cyl(c + Vector3(0, my + 16.4, 0), 5.0, 0.8, WHITE, true, 20)
	b.dome(c + Vector3(0, my + 16.8, 0), 3.4, 2.0, YEL, 16)
	KIT.ring(b, c + Vector3(0, my + 17.6, 0), 2.5, 0.12, METAL, 16, 3)
	KIT.rod(b, c + Vector3(0, my + 18.6, 0), c + Vector3(0, my + 25.0, 0), 0.3, METAL, 5)
	# --- giriş köşkü: gövdenin dibinde, platforma açılan kapı (önde)
	var gq := c + Vector3(dvf.x * 12.5, 0, dvf.y * 12.5)
	KIT.sbox(b, gq + Vector3(0, 3.6, 0), Vector3(10.0, 7.2, 9.0), WHITE, fa + 180.0)
	KIT.sbox(b, gq + Vector3(0, 7.5, 0), Vector3(11.4, 0.7, 10.4), BODY, fa + 180.0)
	var df := gq + Vector3(dvf.x * 4.55, 0, dvf.y * 4.55)
	KIT.sbox(b, df + Vector3(0, 2.0, 0), Vector3(3.2, 4.0, 0.3), Color(0.12, 0.15, 0.22), fa + 180.0, false)
	KIT.sbox(b, df + Vector3(dvf.x * 0.2, 4.4, dvf.y * 0.2), Vector3(4.4, 0.5, 0.5), YEL, fa + 180.0, false)
	for s in [-1.0, 1.0]:
		var so := Builder.rot(s * 3.2, 0, fa + 180.0)
		KIT.sbox(b, df + Vector3(so.x + dvf.x * 0.4, 3.0, so.y + dvf.y * 0.4), Vector3(0.8, 6.0, 0.8), YEL.darkened(0.08), fa + 180.0, false)
