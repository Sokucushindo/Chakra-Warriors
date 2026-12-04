extends RefCounted
## Kumogakure ekonomik bölgeleri + şehir parçaları (2026-12-05, elle 3B). village.gd çağırır; her parça Builder yerelinde (x, n),
## zemin y = 0 (Kumo köy zemini düz taş döşeme). Çarpışma görünen şekilden (KIT.sbox / lathe / crag), görünmez duvar yok.
##  - Kajiba (demirhane mahallesi): yüksek fırını, döküm holü, cevher yığınları, ray + vagonlar, su teknesi, kılıç kurutma rafları
##  - Ishikiriba (taş ocağı): basamak basamak kesilmiş kaya yüzü, kesme bloklar, ahşap vinç, maden ağzı, ray
##  - Cha-batake (dağ çay terasları): taş istinat duvarlı kademeli teraslar, çay sıraları, alt sette pirinç (FarmKit), çiftlik evleri
##  - Taki-ba (şelale / su gücü): şelaleli kaya, taş havuz, su değirmeni çarkları, kemerli su kanalı
##  - Raiton antrenman alanı: kırık kayalar, yıldırım çarpmış direkler, hedef kütükleri
##  - Köy kapıları: iki kaya sütunu + yüksek taş köprü kemer + 雲 levhası
##  - Pazar tezgâhları (ref: mavi saçaklı tezgâhlar, kanvas çadırlar, kasalar)

const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const FK = preload("res://scripts/world/farm_kit.gd")
const STONE := Color(0.72, 0.7, 0.66)
const STONE_D := Color(0.58, 0.56, 0.53)
const ROCK := Color(0.6, 0.57, 0.52)
const BRICK := Color(0.55, 0.34, 0.26)
const WOOD := Color(0.45, 0.32, 0.22)
const WOOD_D := Color(0.32, 0.22, 0.15)
const METAL := Color(0.4, 0.42, 0.45)
const IRON := Color(0.3, 0.3, 0.32)
const ORE := Color(0.46, 0.3, 0.24)
const BLUE := Color(0.24, 0.45, 0.72)
const WHITE := Color(0.93, 0.93, 0.91)
const YEL := Color(0.92, 0.75, 0.2)
const CANVAS := Color(0.84, 0.8, 0.66)
const TEA := Color(0.24, 0.46, 0.22)
const TEA_L := Color(0.4, 0.6, 0.3)
const SOIL := Color(0.36, 0.27, 0.18)
const GLOW := Color(1.0, 0.55, 0.15)


## Yerel nokta (x, n) yola / önemli yapı alanına ne kadar uzak: true = boş
static func free_at(b, x: float, n: float, pad: float, site_cl: Array) -> bool:
	var wp: Vector3 = b.w(Vector3(x, 0, n))
	if Game.road_edge_dist(wp.x, wp.z) < pad:
		return false
	for sc in site_cl:
		if Vector2(x - float(sc[0]), n - float(sc[1])).length() < float(sc[2]) + pad:
			return false
	return true


# ================================================================== Kajiba (demirhane mahallesi)
static func forge(b, c: Vector2, face: float, rng: RandomNumberGenerator, site_cl: Array) -> void:
	# yüksek fırın: taş kaide (kesik koni) + tuğla gövde + demir kuşaklar + baca; ağzında kızıl ışık
	var f := Vector3(c.x, 0, c.y)
	KIT.lathe(b, f, [Vector2(9.0, 0.0), Vector2(8.6, 6.0), Vector2(7.0, 8.0)], STONE_D, 24, true)
	KIT.lathe(b, f + Vector3(0, 8.0, 0), [Vector2(7.0, 0.0), Vector2(6.0, 12.0), Vector2(4.2, 18.0)], BRICK, 24, true)
	for y in [10.0, 15.0, 20.0, 24.0]:
		KIT.ring(b, f + Vector3(0, y, 0), KIT.r_at([Vector2(7.0, 8.0), Vector2(6.0, 20.0), Vector2(4.2, 26.0)], y) + 0.15, 0.3, IRON, 32, 4)
	b.cyl(f + Vector3(0, 30.0, 0), 4.6, 8.0, BRICK.darkened(0.15), true, 16)
	b.cyl(f + Vector3(0, 34.3, 0), 5.6, 0.6, IRON, false, 16)
	var fd := KIT.dirv(face)
	var mouth := f + Vector3(fd.x * 8.6, 0, fd.y * 8.6)
	KIT.sbox(b, mouth + Vector3(0, 2.0, 0), Vector3(4.0, 4.0, 1.0), Color(0.12, 0.1, 0.1), face + 180.0, false)
	KIT.sbox(b, mouth + Vector3(fd.x * 0.3, 1.0, fd.y * 0.3), Vector3(3.0, 1.4, 0.4), GLOW, face + 180.0, false)
	# döküm holü: fırının önünde dikmeli, mavi çatılı açık hol (iki sıra ahşap dikme, beşik çatı)
	var hc := Vector2(c.x, c.y) + fd * 22.0
	var hy := face + 180.0
	for i in 4:
		for s in [-1.0, 1.0]:
			var o := Builder.rot(s * 7.0, -9.0 + i * 6.0, hy)
			KIT.sbox(b, Vector3(hc.x + o.x, 3.2, hc.y + o.y), Vector3(0.7, 6.4, 0.7), WOOD, hy)
	for s in [-1.0, 1.0]:
		var o2 := Builder.rot(s * 4.0, 0, hy)
		KIT.sbox(b, Vector3(hc.x + o2.x, 7.6, hc.y + o2.y), Vector3(9.0, 0.4, 22.0), BLUE, hy, true, Vector3(0, 0, -s * 22.0))
	KIT.sbox(b, Vector3(hc.x, 9.25, hc.y), Vector3(0.6, 0.6, 22.4), BLUE.darkened(0.2), hy, false)
	# holün içinde örsler, döküm kalıpları, su teknesi
	for i in 3:
		var o3 := Builder.rot(-3.0, -6.0 + i * 6.0, hy)
		KIT.sbox(b, Vector3(hc.x + o3.x, 0.45, hc.y + o3.y), Vector3(0.9, 0.9, 0.7), WOOD_D, hy)
		KIT.sbox(b, Vector3(hc.x + o3.x, 1.05, hc.y + o3.y), Vector3(1.3, 0.3, 0.6), IRON, hy, false)
		var o4 := Builder.rot(3.2, -6.0 + i * 6.0, hy)
		KIT.sbox(b, Vector3(hc.x + o4.x, 0.4, hc.y + o4.y), Vector3(2.0, 0.8, 1.2), WOOD, hy)
		KIT.sbox(b, Vector3(hc.x + o4.x, 0.82, hc.y + o4.y), Vector3(1.7, 0.06, 0.9), Color(0.55, 0.72, 0.85), hy, false)
	# cevher yığınları + kömür yığınları (kaya şekli, katı)
	for k in 7:
		var a := face + 90.0 + k * 26.0 + rng.randf_range(-6, 6)
		var dv := KIT.dirv(a)
		var rr := rng.randf_range(15.0, 24.0)
		var px := c.x + dv.x * rr
		var pn := c.y + dv.y * rr
		if not free_at(b, px, pn, 4.0, site_cl):
			continue
		var s := rng.randf_range(3.5, 6.0)
		b.boulder(Vector3(px, s * 0.25, pn), Vector3(s * 1.4, s * 0.8, s * 1.2), ORE if k % 3 != 0 else Color(0.16, 0.15, 0.15), k, true, rng.randf() * 360.0)
	# ray + vagonlar (ocaktan fırına)
	var ra := face - 90.0
	var rd := KIT.dirv(ra)
	for i in 12:
		var p0 := Vector2(c.x, c.y) + rd * (12.0 + i * 3.0)
		if not free_at(b, p0.x, p0.y, 0.5, site_cl):
			break
		KIT.sbox(b, Vector3(p0.x, 0.08, p0.y), Vector3(2.2, 0.16, 0.35), WOOD_D, ra + 90.0, false)
		if i == 4 or i == 9:
			KIT.sbox(b, Vector3(p0.x, 1.0, p0.y), Vector3(1.8, 1.2, 2.6), IRON, ra + 180.0)
			b.boulder(Vector3(p0.x, 1.8, p0.y), Vector3(1.4, 0.7, 2.0), ORE, i, false)
	for s in [-0.6, 0.6]:
		var e0: Vector2 = Vector2(c.x, c.y) + rd * 12.0 + Vector2(-rd.y, rd.x) * s
		var e1: Vector2 = Vector2(c.x, c.y) + rd * 45.0 + Vector2(-rd.y, rd.x) * s
		KIT.rod(b, Vector3(e0.x, 0.2, e0.y), Vector3(e1.x, 0.2, e1.y), 0.12, METAL, 4)
	# kılıç kurutma rafları (Kumo kılıçları: düz, tek ağız)
	for k in 3:
		var o5 := Builder.rot(-14.0 + k * 4.0, 4.0, face + 180.0 + 30.0)
		var q := Vector3(c.x + fd.x * 4.0 + o5.x, 0, c.y + fd.y * 4.0 + o5.y)
		KIT.sbox(b, q + Vector3(0, 1.3, 0), Vector3(3.0, 0.15, 0.3), WOOD_D, face + 30.0, false)
		for j in 5:
			var oj := Builder.rot(-1.2 + j * 0.6, 0.1, face + 30.0)
			KIT.sbox(b, q + Vector3(oj.x, 1.2, oj.y), Vector3(0.08, 2.2, 0.06), Color(0.8, 0.82, 0.86), face + 30.0, false)


# ================================================================== Ishikiriba (taş ocağı)
static func quarry(b, c: Vector2, face: float, rng: RandomNumberGenerator, site_cl: Array) -> void:
	var back := face + 180.0
	var bd := KIT.dirv(back)
	var sd := Vector2(-bd.y, bd.x)
	# arkada kesilen büyük kaya kütlesi; önünde 6 kademe kesik teras (düz üstlü, açık renk taze kesim yüzü + keski olukları)
	var kc := Vector2(c.x, c.y) + bd * 78.0
	b.crag(Vector3(kc.x, -6, kc.y), 80.0, 110.0, ROCK.darkened(0.05), 112, true, back)
	var LV := 6
	for i in LV:
		var w := 100.0 - i * 9.0
		var dpt := 10.0
		var h := 6.0 + i * 7.0
		var cc := Vector2(c.x, c.y) + bd * (14.0 + i * 9.0)
		KIT.sbox(b, Vector3(cc.x, h * 0.5, cc.y), Vector3(w, h, dpt), ROCK.lightened(0.04 + i * 0.025), back, true, Vector3.ZERO, 0.4)
		KIT.sbox(b, Vector3(cc.x, h + 0.05, cc.y), Vector3(w - 1.0, 0.12, dpt - 1.0), ROCK.lightened(0.2), back, false)
		var fo := cc - bd * (dpt * 0.5 + 0.02)
		for k in int(h / 1.6):   # keski olukları (yatay)
			KIT.sbox(b, Vector3(fo.x, 0.8 + k * 1.6, fo.y), Vector3(w - 2.0, 0.14, 0.1), ROCK.darkened(0.14), back, false)
		for k in int(w / 7.0):   # dikey kesim izleri
			var vo := fo + sd * (-w * 0.5 + 3.5 + k * 7.0)
			KIT.sbox(b, Vector3(vo.x, h * 0.5, vo.y), Vector3(0.12, h - 0.4, 0.1), ROCK.darkened(0.1), back, false)
		# kademe üstünde kesilmiş bloklar ve çalışma iskelesi
		for k in 4:
			var bq := cc + sd * rng.randf_range(-w * 0.4, w * 0.4) + bd * rng.randf_range(-2.0, 2.0)
			KIT.sbox(b, Vector3(bq.x, h + 0.9, bq.y), Vector3(3.0, 1.8, 2.0), STONE.lightened(rng.randf_range(0.0, 0.1)), back + rng.randf_range(-10, 10))
		# kademeyi çıkan ahşap merdiven (yan uçta, rampa basamakları)
		var sq0 := cc + sd * (w * 0.5 - 4.0) - bd * (dpt * 0.5 + 0.2)
		var h0 := 0.0 if i == 0 else 6.0 + (i - 1) * 7.0
		var rise := h - h0
		var steps := int(rise / 0.35)
		for k in steps:
			var t := float(k + 1) / steps
			var qq := sq0 - bd * ((1.0 - t) * rise * 1.1)
			KIT.sbox(b, Vector3(qq.x, h0 + t * rise - 0.15, qq.y), Vector3(2.6, 0.3, 0.42), WOOD, back)
	# maden ağzı: en alt kademede ahşap çerçeveli tünel
	var m := Vector2(c.x, c.y) + bd * 8.9 - sd * 20.0
	KIT.sbox(b, Vector3(m.x, 2.4, m.y), Vector3(5.0, 4.8, 0.6), Color(0.08, 0.07, 0.07), back, false)
	for s in [-1.0, 1.0]:
		var so := Builder.rot(s * 2.8, -0.4, back)
		KIT.sbox(b, Vector3(m.x + so.x, 2.6, m.y + so.y), Vector3(0.6, 5.2, 0.6), WOOD, back)
	var lo := Builder.rot(0, -0.4, back)
	KIT.sbox(b, Vector3(m.x + lo.x, 5.3, m.y + lo.y), Vector3(6.6, 0.7, 0.8), WOOD, back)
	for i in 16:   # ray + vagonlar
		var q2 := m - bd * (1.5 + i * 2.6)
		if not free_at(b, q2.x, q2.y, 0.5, site_cl):
			break
		KIT.sbox(b, Vector3(q2.x, 0.08, q2.y), Vector3(2.2, 0.16, 0.35), WOOD_D, back + 90.0, false)
		if i % 5 == 3:
			KIT.sbox(b, Vector3(q2.x, 1.0, q2.y), Vector3(1.8, 1.2, 2.6), IRON, back)
			b.boulder(Vector3(q2.x, 1.8, q2.y), Vector3(1.4, 0.7, 2.0), ROCK, i, false)
	# kesme taş blok yığınları (taş avlusu: sıra sıra)
	for row in 3:
		for k in 8:
			var p := Vector2(c.x, c.y) + sd * (-35.0 + k * 10.0 + rng.randf_range(-1.5, 1.5)) - bd * (8.0 + row * 9.0)
			if not free_at(b, p.x, p.y, 3.0, site_cl) or rng.randf() < 0.2:
				continue
			var stack := rng.randi_range(1, 4)
			var yaw := back + rng.randf_range(-8, 8)
			for j in stack:
				KIT.sbox(b, Vector3(p.x, 0.9 + j * 1.8, p.y), Vector3(3.4 - j * 0.3, 1.8, 2.4), STONE.lightened(rng.randf_range(-0.05, 0.1)), yaw + j * 6.0)
	# üç ahşap vinç (biri üst kademede)
	for vi in 3:
		var vc := Vector2(c.x, c.y) + sd * (-28.0 + vi * 26.0) + bd * (2.0 + vi * 9.0)
		var vy := 0.0 if vi == 0 else 6.0 + (vi * 2 - 1) * 7.0
		if vi > 0:
			vc = Vector2(c.x, c.y) + sd * (-28.0 + vi * 26.0) + bd * (14.0 + (vi * 2 - 1) * 9.0)
		KIT.sbox(b, Vector3(vc.x, vy + 0.5, vc.y), Vector3(4.0, 1.0, 4.0), STONE_D, back)
		KIT.rod(b, Vector3(vc.x, vy + 1.0, vc.y), Vector3(vc.x, vy + 19.0, vc.y), 0.8, WOOD, 8, true)
		for s in [-1.0, 1.0]:   # payanda ayakları
			var fo2: Vector2 = vc + sd * s * 3.5
			KIT.rod(b, Vector3(fo2.x, vy + 1.0, fo2.y), Vector3(vc.x, vy + 9.0, vc.y), 0.4, WOOD_D, 6)
		var tip := vc - bd * 14.0
		KIT.rod(b, Vector3(vc.x, vy + 5.0, vc.y), Vector3(tip.x, vy + 17.0, tip.y), 0.55, WOOD, 6)
		KIT.rod(b, Vector3(vc.x, vy + 19.0, vc.y), Vector3(tip.x, vy + 17.0, tip.y), 0.12, WOOD_D, 4)
		KIT.rod(b, Vector3(tip.x, vy + 17.0, tip.y), Vector3(tip.x, vy + 8.0, tip.y), 0.08, WOOD_D, 4)
		KIT.sbox(b, Vector3(tip.x, vy + 7.1, tip.y), Vector3(2.8, 1.6, 2.0), STONE, back, false)
		b.cyl(Vector3(vc.x + sd.x * 1.6, vy + 2.0, vc.y + sd.y * 1.6), 1.6, 1.4, WOOD_D, false, 10)   # vinç tamburu
	# taşçı barakaları (mavi çatılı açık sundurmalar) + işçi kulübeleri
	for si in 3:
		var sh := Vector2(c.x, c.y) - sd * (48.0 - si * 2.0) - bd * (si * 13.0 - 6.0)
		if not free_at(b, sh.x, sh.y, 5.0, site_cl):
			continue
		for i in 3:
			for s in [-1.0, 1.0]:
				var o := Builder.rot(s * 4.0, -5.0 + i * 5.0, back + 90.0)
				KIT.sbox(b, Vector3(sh.x + o.x, 1.8, sh.y + o.y), Vector3(0.5, 3.6, 0.5), WOOD, back)
		KIT.sbox(b, Vector3(sh.x, 3.9, sh.y), Vector3(9.6, 0.35, 12.0), BLUE if si != 1 else CANVAS, back + 90.0, true, Vector3(8, 0, 0))
		for k in 3:
			var o6 := Builder.rot(-2.0 + k * 2.0, 0.0, back + 90.0)
			KIT.sbox(b, Vector3(sh.x + o6.x, 0.5, sh.y + o6.y), Vector3(1.4, 1.0, 1.4), STONE, back + k * 20.0)
	for hi in 4:
		var hp := Vector2(c.x, c.y) + sd * (46.0 + (hi % 2) * 9.0) - bd * (hi / 2 * 12.0 - 2.0)
		if free_at(b, hp.x, hp.y, 4.0, site_cl):
			KIT.sbox(b, Vector3(hp.x, 1.6, hp.y), Vector3(6.0, 3.2, 5.0), Color(0.82, 0.8, 0.74), back)
			KIT.sbox(b, Vector3(hp.x, 3.4, hp.y), Vector3(6.8, 0.3, 5.8), BLUE, back, true, Vector3(6, 0, 0))
			KIT.sbox(b, Vector3(hp.x - bd.x * 2.52, 1.1, hp.y - bd.y * 2.52), Vector3(1.1, 2.2, 0.1), WOOD_D, back, false)


# ================================================================== Cha-batake (dağ çay terasları)
## Yay biçimli parsel: köy merkezine göre açı a0..a1, yarıçap r0..r1; kademe yüksekliği dışa doğru artar (dağ yamacı)
static func terraces(b, a0: float, a1: float, r0: float, r1: float, rng: RandomNumberGenerator, site_cl: Array) -> void:
	var rows := int((r1 - r0) / 18.0)
	for i in rows:
		var rr := r0 + 9.0 + i * 18.0
		var h := 0.9 + i * 1.3
		var step := 24.0 / rr * 180.0 / PI   # ~24 m'lik parseller
		var a := a0
		while a < a1:
			var dv := KIT.dirv(a + step * 0.5)
			var px := dv.x * rr
			var pn := dv.y * rr
			if free_at(b, px, pn, 14.0, site_cl) and b.area_free(Vector2(b.w(Vector3(px, 0, pn)).x, b.w(Vector3(px, 0, pn)).z), 10.0):
				var yaw := a + step * 0.5
				if i == 0 and rng.randf() < 0.6:
					# alt set: su tutan pirinç tarlası (FarmKit, zemini izler)
					FK.paddy(b, px, pn, yaw, 20.0, 15.0, rng)
				else:
					# taş istinat duvarlı yüksek teras + üstünde çay sıraları
					KIT.sbox(b, Vector3(px, h * 0.5, pn), Vector3(22.0, h, 16.0), STONE_D.lerp(ROCK, 0.4), yaw, true, Vector3.ZERO, 0.25)
					KIT.sbox(b, Vector3(px, h + 0.04, pn), Vector3(21.2, 0.1, 15.2), SOIL, yaw, false)
					for k in 6:   # çay sıraları: yuvarlak budanmış çit (kapsül gibi uzun yaprak kütlesi)
						var o := Builder.rot(-8.5 + k * 3.4, 0, yaw)
						var q := Vector3(px + o.x, h + 0.55, pn + o.y)
						var wp: Vector3 = b.w(q)
						var bas := Basis(Vector3.UP, deg_to_rad(-yaw))
						b._mb(wp, 14.0).add_xf("sphere", Transform3D(bas * Basis.from_scale(Vector3(1.5, 1.2, 13.0)), wp), TEA.lerp(TEA_L, rng.randf() * 0.5), 10)
					# kademe merdiveni (önde, basamaklı)
					var steps := maxi(2, int(ceil(h / 0.4)))
					for s in steps:
						var hh := h * float(s + 1) / steps
						var o2 := Builder.rot(9.0, -8.6 - (steps - s - 0.5) * 0.45, yaw)
						KIT.sbox(b, Vector3(px + o2.x, hh * 0.5, pn + o2.y), Vector3(2.2, hh, 0.46), STONE, yaw, true, Vector3.ZERO, 0.04)
				if rng.randf() < 0.18:   # tarla bekçisi kulübesi / çay toplama sepetleri
					var ko := Builder.rot(-11.5, 6.0, a)
					KIT.sbox(b, Vector3(px + ko.x, 0.6, pn + ko.y), Vector3(1.0, 1.2, 1.0), WOOD, a)
			a += step


# ================================================================== Taki-ba (şelale + su gücü)
static func hydro(b, c: Vector2, face: float, rng: RandomNumberGenerator, site_cl: Array, fx_key: String) -> void:
	var fd := KIT.dirv(face)
	# şelale kayası: yüksek mesa, önünde taş havuz
	var rk := Vector2(c.x, c.y) - fd * 30.0
	b.crag(Vector3(rk.x, -6, rk.y), 64.0, 150.0, ROCK.darkened(0.03), 108, true, face)
	var pool := Vector2(c.x, c.y)
	KIT.lathe(b, Vector3(pool.x, 0, pool.y), [Vector2(19.0, 0.0), Vector2(19.0, 1.4), Vector2(18.0, 1.6), Vector2(17.4, 1.6), Vector2(17.4, 0.3), Vector2(0.0, 0.3)], STONE, 40, false)
	for k in 20:   # havuz kenarı (alçak taş duvar parçaları: katı)
		var a := 360.0 * (k + 0.5) / 20.0
		var dv := KIT.dirv(a)
		b._collide(b.w(Vector3(pool.x + dv.x * 18.2, 0.8, pool.y + dv.y * 18.2)), Vector3(5.8, 1.6, 1.6), -a)
	KageHall._water_disc(b, Vector3(pool.x, 1.1, pool.y), 35.0)
	_fall(b, rk, fd, 141.0, 33.0, 39.0, 12.0, rng)
	# su değirmeni: havuzdan çıkan kanal + iki çark + değirmen evi
	var cd := KIT.dirv(face + 70.0)
	for i in 8:
		var q := pool + cd * (20.0 + i * 4.0)
		if not free_at(b, q.x, q.y, 1.0, site_cl):
			break
		KIT.sbox(b, Vector3(q.x, 0.6, q.y), Vector3(4.2, 1.2, 4.2), STONE_D, face + 70.0)
		KageHall._water_disc(b, Vector3(q.x, 1.22, q.y), 2.4)
		if i == 2 or i == 6:
			var hub := Vector3(q.x, 4.2, q.y)
			var D := Vector3(cd.x, 0, -cd.y)          # kanal yönü (dünya)
			var P := Vector3(D.z, 0, -D.x)            # çark ekseni: kanala dik, yatay
			var axb := Basis(P, Vector3.UP, P.cross(Vector3.UP))
			var wp: Vector3 = b.w(hub)
			var mb: MB = b._mb(wp, 9.0)
			for j in 12:   # kanatlar + jantlar
				var t := TAU * j / 12.0
				var rv := axb * Vector3(0, sin(t), cos(t))
				var cs := Basis(axb.x, rv, axb.x.cross(rv))
				mb.add_xf("box", Transform3D(cs * Basis.from_scale(Vector3(1.4, 0.2, 1.3)), wp + rv * 3.6), WOOD)
				mb.add_xf("box", Transform3D(cs * Basis.from_scale(Vector3(0.25, 3.6, 0.25)), wp + rv * 1.8), WOOD_D)
			mb.add_xf("cyl", Transform3D(axb * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.9, 2.6, 0.9)), wp), IRON, 10)
			for s in [-1.0, 1.0]:
				var ro := axb * Vector3(s * 0.8, 0, 0)
				mb.add_xf("torus", Transform3D(axb * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(8.0, 0.6, 8.0)), wp + ro), WOOD, 24)
			var mh := Vector2(q.x, q.y) + Vector2(-cd.y, cd.x) * 10.5
			KIT.sbox(b, Vector3(mh.x, 3.2, mh.y), Vector3(9.0, 6.4, 8.0), WHITE, face + 70.0 + 90.0)
			KIT.sbox(b, Vector3(mh.x, 6.9, mh.y), Vector3(10.2, 0.4, 9.2), BLUE, face + 70.0 + 90.0, true, Vector3(6, 0, 0))
			KIT.rod(b, hub, Vector3(mh.x, 4.2, mh.y), 0.5, IRON, 8)
	# kemerli su kanalı (havuzdan köye): taş ayaklar + üstte oluk
	var ad := KIT.dirv(face - 60.0)
	var prev := Vector3.ZERO
	for i in 7:
		var q3 := pool + ad * (24.0 + i * 12.0)
		if not free_at(b, q3.x, q3.y, 3.0, site_cl):
			break
		KIT.sbox(b, Vector3(q3.x, 4.0, q3.y), Vector3(2.6, 8.0, 2.6), STONE, face - 60.0)
		var top := Vector3(q3.x, 8.6, q3.y)
		if i > 0:
			var mid := (prev + top) * 0.5
			KIT.sbox(b, mid, Vector3(3.2, 1.2, 12.2), STONE_D, face - 60.0)
			KIT.sbox(b, mid + Vector3(0, 0.62, 0), Vector3(2.2, 0.1, 12.0), Color(0.45, 0.62, 0.72), face - 60.0, false)
		prev = top


## Şelale (kendi geometrisi): kaya tepesinde taş oluk + taşan su dili, kayadan ayrık düşen üst üste su şeritleri (açık mavi / köpük
## beyazı, aşağı doğru açılan), önde ince beyaz akıntı çizgileri, dipte köpük topakları. rk kaya merkezi, fd kayadan havuza yön,
## top: düşüş başlangıç yüksekliği, r0 / r1: kaya merkezinden üst / alt uzaklık, wd genişlik.
static func _fall(b, rk: Vector2, fd: Vector2, top: float, r0: float, r1: float, wd: float, rng: RandomNumberGenerator) -> void:
	var sd := Vector2(-fd.y, fd.x)
	var WATER := Color(0.58, 0.78, 0.9)
	var FOAM := Color(0.93, 0.96, 0.98)
	# taş oluk (kaya tepesinden dışa taşar) + oluktaki su
	var g0 := rk + fd * (r0 - 14.0)
	var g1 := rk + fd * (r0 + 0.5)
	var gm := (g0 + g1) * 0.5
	var gy := rad_to_deg(atan2(fd.x, fd.y))
	KIT.sbox(b, Vector3(gm.x, top - 0.6, gm.y), Vector3(wd + 2.4, 1.6, 15.0), STONE_D, gy, true, Vector3.ZERO, 0.3)
	KIT.sbox(b, Vector3(gm.x, top + 0.25, gm.y), Vector3(wd, 0.2, 14.6), WATER, gy, false)
	for s in [-1.0, 1.0]:
		var e: Vector2 = gm + sd * s * (wd * 0.5 + 0.6)
		KIT.sbox(b, Vector3(e.x, top + 0.6, e.y), Vector3(1.2, 1.2, 15.0), STONE_D, gy, true)
	# düşen su perdeleri: parabolik dil (önce dışa, sonra dik), her şerit hafif farklı
	var cen: Vector3 = b.w(Vector3((rk + fd * r0).x, top * 0.5, (rk + fd * r0).y))
	var mb: MB = b._mb(cen, top)
	var strips := 7
	var segs := 28
	for k in strips:
		var u0 := -wd * 0.5 + wd * float(k) / strips - 0.4
		var u1 := u0 + wd / strips + 0.8
		var dr := rng.randf_range(-0.6, 0.6)
		var st := mb.verts.size()
		for i in segs + 1:
			var t := float(i) / segs
			var y := top + 0.3 - t * (top - 0.8)
			var r := r0 + (r1 - r0 + dr) * sqrt(t) + 0.4 * (k % 2)
			var spread := 1.0 + t * 0.25
			var col: Color = WATER.lerp(FOAM, clampf(t * 1.3 - 0.2 + 0.25 * (k % 2), 0.0, 1.0))
			for uu in [u0 * spread, u1 * spread]:
				var p2: Vector2 = rk + fd * r + sd * uu
				mb.verts.append(b.w(Vector3(p2.x, y, p2.y)))
				mb.normals.append(Vector3(fd.x, 0.2, -fd.y).normalized())
				mb.colors.append(col)
				mb.uvs.append(Vector2.ZERO)
		for i in segs:
			var a0 := st + i * 2
			mb.idx.append_array([a0, a0 + 1, a0 + 2, a0 + 1, a0 + 3, a0 + 2, a0, a0 + 2, a0 + 1, a0 + 1, a0 + 2, a0 + 3])
	# önde ince akıntı çizgileri (beyaz)
	for k in 9:
		var uu := rng.randf_range(-wd * 0.45, wd * 0.45)
		var t0 := rng.randf_range(0.0, 0.5)
		var t1 := minf(1.0, t0 + rng.randf_range(0.2, 0.5))
		var pa := rk + fd * (r0 + (r1 - r0) * sqrt(t0) + 0.9) + sd * uu
		var pb := rk + fd * (r0 + (r1 - r0) * sqrt(t1) + 0.9) + sd * uu * 1.1
		KIT.rod(b, Vector3(pa.x, top - t0 * (top - 0.8), pa.y), Vector3(pb.x, top - t1 * (top - 0.8), pb.y), rng.randf_range(0.25, 0.5), FOAM, 4)
	# dipte köpük topakları
	var bp := rk + fd * r1
	for k in 16:
		var o := sd * rng.randf_range(-wd * 0.7, wd * 0.7) + fd * rng.randf_range(-2.0, 4.0)
		var sz := rng.randf_range(2.0, 4.2)
		b.sphere(Vector3(bp.x + o.x, 1.2, bp.y + o.y), Vector3(sz, sz * 0.45, sz), FOAM.darkened(rng.randf() * 0.06), 8)


# ================================================================== Raiton antrenman alanı
static func training(b, c: Vector2, rng: RandomNumberGenerator, site_cl: Array) -> void:
	# kumlu toprak saha (yuvarlak), çevresinde kırık kayalar, ortada yıldırım çarpmış kararmış direkler, hedef kütükleri
	KIT.lathe(b, Vector3(c.x, 0, c.y), [Vector2(34.0, 0.02), Vector2(33.0, 0.14), Vector2(0.0, 0.16)], Color(0.62, 0.55, 0.45), 40, false)
	for k in 9:
		var a := 360.0 * k / 9.0 + rng.randf_range(-10, 10)
		var dv := KIT.dirv(a)
		var rr := rng.randf_range(26.0, 36.0)
		var s := rng.randf_range(4.0, 8.0)
		var px := c.x + dv.x * rr
		var pn := c.y + dv.y * rr
		if free_at(b, px, pn, 3.0, site_cl):
			b.boulder(Vector3(px, s * 0.3, pn), Vector3(s, s * 0.8, s * 1.1), ROCK.lightened(rng.randf_range(-0.05, 0.05)), k + 3, true, rng.randf() * 360.0)
	for k in 5:
		var a2 := 72.0 * k + 20.0
		var dv2 := KIT.dirv(a2)
		var p := Vector3(c.x + dv2.x * 12.0, 0, c.y + dv2.y * 12.0)
		KIT.rod(b, p, p + Vector3(rng.randf_range(-0.4, 0.4), 6.0, rng.randf_range(-0.4, 0.4)), 0.9, Color(0.18, 0.16, 0.15), 8, true)
		KIT.rod(b, p + Vector3(0, 6.0, 0), p + Vector3(0.6, 7.4, 0.3), 0.5, Color(0.12, 0.11, 0.1), 6)   # kırık uç
		for j in 3:   # kararmış çatlak izleri (zeminde)
			var o := KIT.dirv(a2 + j * 120.0 + 30.0)
			KIT.sbox(b, p + Vector3(o.x * 1.6, 0.18, o.y * 1.6), Vector3(0.18, 0.04, 3.0), Color(0.15, 0.14, 0.13), a2 + j * 120.0 + 30.0, false)
	for k in 6:   # hedef kütükleri
		var dv3 := KIT.dirv(60.0 * k)
		var q := Vector3(c.x + dv3.x * 22.0, 0, c.y + dv3.y * 22.0)
		b.cyl(q + Vector3(0, 1.0, 0), 0.8, 2.0, WOOD, true, 10)
		b.cyl(q + Vector3(0, 2.05, 0), 0.82, 0.1, Color(0.8, 0.7, 0.5), false, 10)


# ================================================================== Köy kapısı
static func gate(b, x: float, n: float, ang: float, rng: RandomNumberGenerator) -> void:
	# ang: kapıdan dışarı yön (yerel açı). Yolun iki yanında kaya sütun + üstte taş köprü kemer + 雲 levhası + mavi sancaklar
	var side := KIT.dirv(ang + 90.0)
	for s in [-1.0, 1.0]:
		var p: Vector2 = Vector2(x, n) + side * s * 17.0
		b.crag(Vector3(p.x, -4, p.y), 16.0, 34.0, ROCK.darkened(0.04 * (s + 1.0)), 212 + int(s + 1.0), true, rng.randf() * 360.0)
		KIT.sbox(b, Vector3(p.x, 0.7, p.y), Vector3(15.0, 1.4, 15.0), STONE_D, ang, true, Vector3.ZERO, 0.3)
	KIT.sbox(b, Vector3(x, 22.0, n), Vector3(42.0, 3.0, 6.0), STONE, ang + 90.0, true, Vector3.ZERO, 0.5)
	KIT.sbox(b, Vector3(x, 23.8, n), Vector3(44.0, 0.6, 7.0), BLUE, ang + 90.0, true)
	KIT.rail_line(b, Vector3(x, 0, n) + Vector3(side.x * -20.0, 24.1, side.y * -20.0) + Vector3(KIT.dirv(ang).x * 3.0, 0, KIT.dirv(ang).y * 3.0),
		Vector3(x, 0, n) + Vector3(side.x * 20.0, 24.1, side.y * 20.0) + Vector3(KIT.dirv(ang).x * 3.0, 0, KIT.dirv(ang).y * 3.0))
	var od := KIT.dirv(ang)
	for s in [-1.0, 1.0]:   # iki yüzde levha: beyaz disk + 雲
		var q := Vector3(x + od.x * 3.2 * s, 22.0, n + od.y * 3.2 * s)
		b.disc(q, 6.0, 0.4, YEL, ang + (0.0 if s > 0.0 else 180.0) + 180.0, 24)
		b.disc(q + Vector3(od.x * 0.25 * s, 0, od.y * 0.25 * s), 5.0, 0.3, WHITE, ang + (0.0 if s > 0.0 else 180.0) + 180.0, 24)
		b.kanji(q + Vector3(od.x * 0.5 * s, 0, od.y * 0.5 * s), "雲", 3.6, Color(0.15, 0.25, 0.45), ang + (0.0 if s > 0.0 else 180.0) + 180.0)
		for k in [-1.0, 1.0]:   # sarkan mavi sancaklar
			var bq := Vector3(x + side.x * k * 9.0 + od.x * 3.15 * s, 16.5, n + side.y * k * 9.0 + od.y * 3.15 * s)
			KIT.sbox(b, bq, Vector3(2.6, 8.0, 0.08), BLUE, ang + 90.0 + 90.0, false)
