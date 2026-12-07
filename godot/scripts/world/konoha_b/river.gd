extends RefCounted
## Naka Nehri (ve doğu deresi) kıyıları + köprüleri, elle modellenmiş. Kaynak (_tmp/bld/river/ref/):
##  - Naka_River1.png: yosunlu yeşil-gri kaya / taş kıyı, düz akan su
##  - köprü: koordinatör tarifi (anime Konoha köprüsü: kırmızı / kahve kemerli ahşap köprü, korkuluklu, taş ayaklı). Narutopedia'da
##    ve iki video kesitinde köprü karesi bulunamadı (notlar.md); eski oyundaki kırmızı lake korkuluk dili korunup ayrıntılandırıldı.
## YERLEŞİM eski Canal.build ile birebir (aynı örnekleme, yol kesişimi / köprü bölgesi tespiti, su şeridi, taban, su kaydı,
## yürünmez alan, kıyı süsleri); yalnız geometri değişti:
##  - kıyı seti: kutu parçalar yerine kanal boyunca kesintisiz (gönyeli) taş set, yuvarlak başlıklı; taş blok renk sırası;
##    alt iç yüz yosunlu. Her set koşusunun ucunda taş baş taşı (kapak). Çarpışma: parça başına eski set kutusu (başlık dahil).
##  - cadde köprüsü: kemerli tahta tabliye (kanal boyunca tahtalar), iki ucunda kırmızı lake korkuluk (soğan başlıklı dikme +
##    iki küpeşte, kemeri izler), altında koyu kiriş; iki kıyıda taş rampa. Çarpışma: kemeri izleyen 6 eğik kutu + korkuluk çiti.
##  - yaya köprüsü (footbridge): tam kemerli kırmızı köprü (sorihashi): tahta tabliye, kırmızı yan kirişler, soğan başlıklı
##    dikmeler, iki küpeşte, kanal içinde iki çift taş ayak. Yerleşim build_konoha._footbridges'ten aynen gelir.
##
## KULLANIM: Canal.build(b, pts, w, road_fn, rng) -> River.river(b, pts, w, road_fn, rng) (aynı argümanlar)
##           _footbridges içindeki köprü gövdesi -> River.footbridge(b, m, dir, half, g0)

const STONE := Color(0.57, 0.58, 0.52)
const STONE_L := Color(0.66, 0.66, 0.6)
const STONE_D := Color(0.47, 0.46, 0.42)
const MOSS := Color(0.36, 0.42, 0.33)
const CAP := Color(0.7, 0.69, 0.64)
const WOOD := Color(0.55, 0.38, 0.24)
const WOOD_D := Color(0.45, 0.3, 0.19)
const LACQ := Color(0.72, 0.18, 0.14)
const LACQ_D := Color(0.5, 0.13, 0.1)
const KNOB := Color(0.3, 0.27, 0.22)

static var _b: Builder
static var _flat := false


# ------------------------------------------------------------------ yardımcılar
static func _gy(p: Vector2) -> float:
	if _flat:
		return 0.0
	var wp := _b.w(Vector3(p.x, 0, p.y))
	return Game.terrain_height(wp.x, wp.z) - _b.origin.y


static func _W(p: Vector2, y: float) -> Vector3:
	return _b.w(Vector3(p.x, y, p.y))


static func _dw(v: Vector2) -> Vector3:   # yerel (x, n) yönü -> dünya
	return Vector3(v.x, 0, -v.y)


static func _yaw_of(v: Vector2) -> float:   # kutunun z ekseni bu yerel yönde
	var d := _dw(v)
	return rad_to_deg(atan2(d.x, d.z))


## dörtgen (a b c d sırayla), düz gölge; sarım ipucu normale göre
static func _quad(mb: MB, a: Vector3, bq: Vector3, c: Vector3, d: Vector3, col: Color, hint: Vector3) -> void:
	var base := mb.verts.size()
	var n := hint.normalized()
	for p in [a, bq, c, d]:
		mb.verts.append(p)
		mb.normals.append(n)
		mb.colors.append(col)
		mb.uvs.append(Vector2.ZERO)
	if (bq - a).cross(c - a).dot(n) < 0.0:
		mb.idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	else:
		mb.idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])


## kesit boyunca uzatma: secs = [yerel nokta, yanal (gönyeli) vektör, taban y]; prof = (d, y) kesit noktaları
static func _loft(secs: Array, prof: Array, cols: Callable, sz: float, closed := false) -> void:
	var cen := Vector2.ZERO
	for q in prof:
		cen += q
	cen /= prof.size()
	var ne := prof.size() if closed else prof.size() - 1
	for k in secs.size() - 1:
		var s0: Array = secs[k]
		var s1: Array = secs[k + 1]
		var mb := _b._mb(_W(((s0[0] as Vector2) + (s1[0] as Vector2)) * 0.5, float(s0[2])), sz)
		var pw := _dw(((s0[1] as Vector2) + (s1[1] as Vector2)).normalized())
		for j in ne:
			var q0: Vector2 = prof[j]
			var q1: Vector2 = prof[(j + 1) % prof.size()]
			var e := q1 - q0
			var n2 := Vector2(e.y, -e.x)
			if n2.dot((q0 + q1) * 0.5 - cen) < 0.0:
				n2 = -n2
			_quad(mb, _P(s0, q0), _P(s0, q1), _P(s1, q1), _P(s1, q0), cols.call(k, j), pw * n2.x + Vector3.UP * n2.y)


static func _P(s: Array, q: Vector2) -> Vector3:
	return _W((s[0] as Vector2) + (s[1] as Vector2) * q.x, float(s[2]) + q.y)


## a -> b arası eğik yumuşak çubuk (dünya noktaları); kalınlık (genişlik, yükseklik); isteğe bağlı çarpışma
static func _bar(a: Vector3, bq: Vector3, w: float, h: float, col: Color, r: float, side: Vector3, collide := false, sz := 1.4) -> void:
	var z := bq - a
	var L := z.length()
	if L < 0.01:
		return
	z /= L
	var x := side.normalized()
	var y := z.cross(x).normalized()
	if y.y < 0.0:
		y = -y
		x = -x
	x = y.cross(z).normalized()
	var bas := Basis(x, y, z)
	var c := (a + bq) * 0.5
	_b._mb(c, sz).add_soft(c, Vector3(w, h, L), r, col, bas, 1)
	if collide:
		_col_basis(c, Vector3(w, h, L), bas)


## dönmüş kutu çarpışması (Builder._collide euler arayüzü üzerinden)
static func _col_basis(c: Vector3, size: Vector3, bas: Basis) -> void:
	var e := bas.orthonormalized().get_euler()   # YXZ
	_b._collide(c, size, rad_to_deg(e.y), Vector3(rad_to_deg(e.x), 0, rad_to_deg(e.z)))


## soğan başlıklı (giboshi) lake dikme
static func _post(base: Vector3, h: float, side: Vector3, collide := true) -> void:
	var c := base + Vector3.UP * h * 0.5
	var bas := Basis(side.normalized(), Vector3.UP, side.normalized().cross(Vector3.UP).normalized())
	_b._mb(c, 1.4).add_soft(c, Vector3(0.22, h, 0.22), 0.04, LACQ, bas, 1)
	var t := base + Vector3.UP * h
	_b._mb(t, 1.0).add_xf("sphere", Transform3D(Basis.from_scale(Vector3(0.27, 0.16, 0.27)), t + Vector3.UP * 0.04), KNOB, 8)   # basık yuvarlak kapak (sivri uç yok)
	if collide:   # dikme + başlık (topuz ve uç dahil)
		_col_basis(c - Vector3.UP * 0.04, Vector3(0.19, h - 0.08, 0.19), bas)                                      # dikme (görünenle aynı dönüş)
		_col_basis(t + Vector3.UP * 0.03, Vector3(0.14, 0.08, 0.14), bas)               # topuzun içi


# ------------------------------------------------------------------ kanal / nehir (Canal.build yerine, aynı imza)
static func river(b: Builder, pts: Array, width: float, road_fn: Callable, rng: RandomNumberGenerator) -> void:
	_b = b
	# düzgün aralıklı örnekler (Canal.build ile aynı)
	var smp: Array = []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var n := maxi(1, int(a.distance_to(c) / 3.0))
		for k in n:
			smp.append(a.lerp(c, float(k) / n))
	smp.append(pts[pts.size() - 1])
	var half := width * 0.5
	var on_road: Array = []
	for p in smp:
		on_road.append(bool(road_fn.call(p.x, p.y)))
	var ri := 0
	while ri < on_road.size():
		if not on_road[ri]:
			ri += 1
			continue
		var rj := ri
		while rj + 1 < on_road.size() and on_road[rj + 1]:
			rj += 1
		if rj - ri + 1 > 8:
			for k in range(ri, rj + 1):
				on_road[k] = false
		ri = rj + 1
	var bridge: Array = on_road.duplicate()
	for i in smp.size():
		if on_road[i]:
			for d in range(-2, 3):
				if i + d >= 0 and i + d < smp.size():
					bridge[i + d] = true
	# gönyeli yanal vektörler (Canal.build ile aynı)
	var mit: Array = []
	for i in smp.size():
		var da: Vector2 = ((smp[i] as Vector2) - (smp[maxi(0, i - 1)] as Vector2)).normalized() if i > 0 else ((smp[1] as Vector2) - (smp[0] as Vector2)).normalized()
		var db: Vector2 = ((smp[mini(smp.size() - 1, i + 1)] as Vector2) - (smp[i] as Vector2)).normalized() if i < smp.size() - 1 else da
		var avg: Vector2 = (da + db).normalized()
		if avg.length() < 0.5:
			avg = db
		var mn := Vector2(-avg.y, avg.x)
		var cs: float = maxf(0.5, Vector2(-db.y, db.x).dot(mn))
		mit.append(mn / cs)
	# su şeridi + taban (Canal.build ile aynı)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stf := SurfaceTool.new()
	stf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var segs: Array = []
	for i in smp.size() - 1:
		var p0: Vector2 = smp[i]
		var p1: Vector2 = smp[i + 1]
		var dir := (p1 - p0).normalized()
		var y0 := _gy(p0) + 0.35
		var y1 := _gy(p1) + 0.35
		var L := p0.distance_to(p1)
		var n0: Vector2 = mit[i]
		var n1: Vector2 = mit[i + 1]
		var q := [[p0 - n0 * half, y0, 0.0, along], [p0 + n0 * half, y0, 1.0, along], [p1 + n1 * half, y1, 1.0, along + L],
			[p0 - n0 * half, y0, 0.0, along], [p1 + n1 * half, y1, 1.0, along + L], [p1 - n1 * half, y1, 0.0, along + L]]
		for v in q:
			st.set_uv(Vector2(v[2], v[3] / width))
			st.set_normal(Vector3.UP)
			var pp: Vector2 = v[0]
			st.add_vertex(b.w(Vector3(pp.x, v[1], pp.y)))
		along += L
		var w0 := b.w(Vector3(p0.x, y0, p0.y))
		var w1 := b.w(Vector3(p1.x, y1, p1.y))
		segs.append([Vector2(w0.x + w1.x, w0.z + w1.z) * 0.5, Vector2(width, L + 0.4), atan2(w1.x - w0.x, w1.z - w0.z), (w0.y + w1.y) * 0.5])
		var m := (p0 + p1) * 0.5
		var yaw := rad_to_deg(atan2(dir.x, dir.y))
		var fh: float = half + 0.1
		for v2 in [[p0 - n0 * fh, y0], [p0 + n0 * fh, y0], [p1 + n1 * fh, y1], [p0 - n0 * fh, y0], [p1 + n1 * fh, y1], [p1 - n1 * fh, y1]]:
			stf.set_normal(Vector3.UP)
			var pf: Vector2 = v2[0]
			stf.add_vertex(b.w(Vector3(pf.x, float(v2[1]) - 0.2, pf.y)))
		if not _flat:
			b._grass_clear(b.w(Vector3(m.x, (y0 + y1) * 0.5 - 0.3, m.y)), Vector3(width + 0.2, 0.2, L + 0.6), yaw)
		if not bridge[i]:
			# set çarpışması: görünen gönyeli setin kendi köşelerinden dışbükey gövde (kıvrımda kutu taşması / kama boşluğu olmaz);
			# yürünmez alan eskisi gibi
			for sd: float in [-1.0, 1.0]:
				var hp := PackedVector3Array()
				for kk in [i, i + 1]:
					var sp: Vector2 = smp[kk]
					var mv: Vector2 = (mit[kk] as Vector2) * sd
					var by := _gy(sp + mv * (half + 0.45))
					for dy: Vector2 in [Vector2(0.0, -0.45), Vector2(0.0, 1.04), Vector2(0.05, 1.33), Vector2(0.85, 1.33), Vector2(0.9, 1.04), Vector2(0.9, -0.45)]:   # görünen kesitin içi
						hp.append(_W(sp + mv * (half + dy.x), by + dy.y))
				var hc := Vector3.ZERO
				for hq in hp:
					hc += hq
				hc /= hp.size()
				for qi in hp.size():
					hp[qi] -= hc
				b._collide_convex(hc, hp, L * 0.5)
			b.add_solid(b.w(Vector3(m.x, 0, m.y)), half + 0.9, L * 0.5 + 0.2, deg_to_rad(-yaw))
	# kıyı seti koşuları (köprü olmayan ardışık parçalar) + köprü koşuları
	var i := 0
	var ns := smp.size() - 1
	while i < ns:
		var j := i
		while j + 1 < ns and bool(bridge[j + 1]) == bool(bridge[i]):
			j += 1
		if bridge[i]:
			_road_bridge(smp, mit, i, j + 1, half)
			if OS.get_environment("RVPOS") != "":   # yalnız görüntü almak için konum yazar
				var bq: Vector2 = ((smp[i] as Vector2) + (smp[j + 1] as Vector2)) * 0.5
				var bd: Vector2 = (mit[i] as Vector2)
				print("RVPOS cadde %.1f,%.1f yan %.2f,%.2f" % [bq.x, bq.y, bd.x, bd.y])
		else:
			for sd in [-1.0, 1.0]:
				_bank(smp, mit, i, j + 1, half, sd)
		i = j + 1
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Canal.STONE_D.darkened(0.25)
	fm.roughness = 1.0
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fi := MeshInstance3D.new()
	fi.mesh = stf.commit()
	fi.material_override = fm
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fi.visibility_range_end = 0.0   # 2026-12-07: uzun tek parça şerit; 700 m sınırında yaklaşınca su / taban kayboluyordu (YARRAK.png)
	b.root.add_child(fi)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Canal._water()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 0.0
	if OS.get_environment("RV_NOWATER") != "":   # yalnız çarpışma denetimi: su yüzeyi bilerek geçilir, denetim listesini doldurmasın
		mi.visible = false
		mi.mesh = null
	b.root.add_child(mi)
	for sg in segs:
		Game.add_water(mi, sg[0], sg[1], sg[2], sg[3])
	# kıyı süsleri: söğüt, fener, suya inen taş basamak (köprülerden uzak; Canal.build ile aynı seçim)
	for k in range(6, smp.size() - 6, 9):
		if OS.get_environment("RV_NOPROPS") != "":   # yalnız çarpışma denetimi: ortak ağaç / fener sistemi (denetleyici görmüyor) dışarıda
			break
		if bridge[k] or bridge[maxi(0, k - 4)] or bridge[mini(smp.size() - 1, k + 4)]:
			continue
		var p: Vector2 = smp[k]
		var dir2 := ((smp[k + 1] as Vector2) - p).normalized()
		var nr2 := Vector2(-dir2.y, dir2.x)
		var sd := 1.0 if (k / 9) % 2 == 0 else -1.0
		var bank := p + nr2 * (half + 3.2) * sd
		var wb := b.w(Vector3(bank.x, 0, bank.y))
		if not b.area_free(Vector2(wb.x, wb.z), 2.0):
			continue
		match (k / 9) % 4:
			0, 2:
				b.tree(bank.x, bank.y, rng.randf_range(0.9, 1.2), rng, _gy(bank))
			1:
				b.lantern(bank.x, bank.y, 3.2 + _gy(bank))
			3:
				_steps(p, dir2, nr2, sd, half)


## suya inen üç taş basamak (setin iç yüzünde)
static func _steps(p: Vector2, dir: Vector2, nr: Vector2, sd: float, half: float) -> void:
	var g := _gy(p + nr * (half + 0.45) * sd)
	for k in 3:
		var sp := p + nr * (half - 0.25 - k * 0.5) * sd
		var c := _W(sp, g + 0.95 - k * 0.32)
		var size := Vector3(0.55, 0.22, 2.2)
		var bas := Basis(Vector3.UP, deg_to_rad(_yaw_of(dir)))
		_b._mb(c, 2.5).add_soft(c, size, 0.05, CAP.darkened(0.05 * k), bas, 1)
		_b._collide(c, size - Vector3(0.04, 0.0, 0.04), _yaw_of(dir))


## bir yandaki kıyı seti: kesintisiz gönyeli taş set (smp[i0] .. smp[i1])
static func _bank(smp: Array, mit: Array, i0: int, i1: int, half: float, sd: float) -> void:
	if OS.get_environment("RVPOS") != "" and sd > 0.0 and i1 - i0 > 12:
		var bm: Vector2 = smp[(i0 + i1) / 2]
		var bv: Vector2 = mit[(i0 + i1) / 2]
		print("RVPOS kiyi %.1f,%.1f yan %.2f,%.2f" % [bm.x, bm.y, bv.x, bv.y])
	var secs: Array = []
	for k in range(i0, i1 + 1):
		var p: Vector2 = smp[k]
		var mv: Vector2 = mit[k]
		secs.append([p, mv * sd, _gy(p + mv * sd * (half + 0.45))])
	var h := half
	var prof := [Vector2(h, -1.6), Vector2(h, 0.55), Vector2(h, 1.04), Vector2(h - 0.07, 1.12), Vector2(h - 0.05, 1.27),
		Vector2(h + 0.05, 1.33), Vector2(h + 0.85, 1.33), Vector2(h + 0.95, 1.27), Vector2(h + 0.97, 1.12),
		Vector2(h + 0.9, 1.04), Vector2(h + 0.9, -0.45)]
	var cols := func(k: int, j: int) -> Color:
		var blk := (k + i0) * 7 + (3 if sd > 0.0 else 0)
		if j == 0:
			return MOSS
		if j >= 2 and j <= 7:
			return CAP if (k + i0) % 2 == 0 else CAP.darkened(0.04)
		var v := float((blk * 13 + j) % 5) * 0.025
		return STONE.darkened(v)
	_loft(secs, prof, cols, 6.0)
	# koşu uçlarında baş taşı (açık ucu kapatır)
	for k in [i0, i1]:
		var p: Vector2 = smp[k]
		var mv: Vector2 = mit[k]
		var dv: Vector2 = ((smp[mini(k + 1, smp.size() - 1)] as Vector2) - (smp[maxi(k - 1, 0)] as Vector2)).normalized()
		var e := p + mv * sd * (half + 0.45)
		var g := _gy(e)
		var c := _W(e, g + 0.55)
		var size := Vector3(1.4, 2.0, 1.3)
		var bas := Basis(Vector3.UP, deg_to_rad(_yaw_of(dv)))
		_b._mb(c, 3.0).add_soft(c, size, 0.15, STONE_L, bas, 2)
		var cc := _W(e, g + 1.64)
		_b._mb(cc, 2.0).add_soft(cc, Vector3(1.55, 0.2, 1.45), 0.06, CAP, bas, 1)
		_b._collide(_W(e, g + 0.64), Vector3(1.3, 2.18, 1.2), _yaw_of(dv))   # yuvarlak köşe payı (çapraz bakışta köşe boşluğu yok)


# ------------------------------------------------------------------ cadde köprüsü (yol kesişimi: smp[i0] .. smp[i1] boyunca)
static func _road_bridge(smp: Array, mit: Array, i0: int, i1: int, half: float) -> void:
	var span := half + 1.2
	var rise := minf(0.5, span * 0.06)
	var top := func(d: float) -> float:
		var t := d / span
		return 0.32 + rise * (1.0 - t * t)
	var secs: Array = []
	var basey := 0.0
	for k in range(i0, i1 + 1):
		var p: Vector2 = smp[k]
		var y := _gy(p) + 0.35
		basey += y
		secs.append([p, mit[k], y])
	basey /= secs.size()
	# tabliye kesiti: üstte tahtalar (kanal boyunca uzanır), altta kemerli alt yüz
	var np := maxi(8, int(span * 2.0 / 0.55))
	var prof: Array = []
	for k in np + 1:
		var d := -span + 2.0 * span * k / np
		prof.append(Vector2(d, float(top.call(d))))
	for k in range(np, -1, -1):
		var d := -span + 2.0 * span * k / np
		prof.append(Vector2(d, float(top.call(d)) - 0.32))
	var cols := func(_k: int, j: int) -> Color:
		if j < np:
			return WOOD if j % 2 == 0 else WOOD_D
		return WOOD_D.darkened(0.2)
	_loft(secs, prof, cols, 6.0, true)
	# uçlarda alın kirişi + korkuluk (kemeri izler)
	var a: Vector2 = smp[i0]
	var c: Vector2 = smp[i1]
	var along := (c - a).normalized()
	for e in [0, secs.size() - 1]:
		var s: Array = secs[e]
		var o: Vector2 = s[0]
		var pv: Vector2 = s[1]
		var out := along * (-1.0 if e == 0 else 1.0)
		var by := float(s[2])
		var nseg := maxi(4, int(round(span * 2.0 / 2.4)))
		var side := _dw(out)
		for k in nseg:
			var d0 := -span + 2.0 * span * k / nseg
			var d1 := -span + 2.0 * span * (k + 1) / nseg
			var p0 := o + pv * d0 + out * 0.12
			var p1 := o + pv * d1 + out * 0.12
			var y0 := by + float(top.call(d0))
			var y1 := by + float(top.call(d1))
			_bar(_W(p0, y0 - 0.2), _W(p1, y1 - 0.2), 0.3, 0.38, LACQ_D, 0.06, side)                       # alın kirişi
			_bar(_W(p0, y0 + 1.0), _W(p1, y1 + 1.0), 0.14, 0.12, LACQ, 0.02, side)                      # üst küpeşte
			_bar(_W(p0, y0 + 0.5), _W(p1, y1 + 0.5), 0.1, 0.08, LACQ.darkened(0.08), 0.02, side)         # orta küpeşte
			_rail_col(p0, p1, y0, y1)
		for k in nseg + 1:
			var d := -span + 2.0 * span * k / nseg
			var pp := o + pv * d + out * 0.12
			_post(_W(pp, by + float(top.call(d))), 1.08, side)
	# tabliye çarpışması: her kesit arası, görünen kemerli tabliyenin kendi noktalarından dışbükey gövde (kemer üstü dışbükey)
	var mid := (a + c) * 0.5
	var Lc := a.distance_to(c) + 0.4
	var nr := Vector2(-along.y, along.x)
	for k in secs.size() - 1:
		var hp := PackedVector3Array()
		for s2 in [secs[k], secs[k + 1]]:
			for q in 9:
				var d := -span + 2.0 * span * q / 8.0
				hp.append(_P(s2, Vector2(d, float(top.call(d)))))
			hp.append(_P(s2, Vector2(-span, 0.0)))
			hp.append(_P(s2, Vector2(span, 0.0)))
		var hc := Vector3.ZERO
		for q2 in hp:
			hc += q2
		hc /= hp.size()
		for qi in hp.size():
			hp[qi] -= hc
		_b._collide_convex(hc, hp, span)
	# iki kıyıda taş rampa (Canal._ramps ile aynı ölçü, yumuşak taş)
	for sd in [-1.0, 1.0]:
		var edge: Vector2 = mid + nr * sd * span
		var tp := basey + 0.32
		var g_out := _gy(edge + nr * sd * 3.0)
		var rise2 := maxf(0.05, tp - g_out)
		var run := clampf(rise2 / 0.27, 1.2, 4.0)
		var ln := sqrt(run * run + rise2 * rise2)
		var cpos: Vector2 = edge + nr * sd * run * 0.5
		var cy := (tp + g_out) * 0.5 - 0.12
		var xv2 := (_W(edge + nr * sd * run, g_out) - _W(edge, tp)).normalized()
		var zv2 := _dw(along).normalized()
		var yv2 := zv2.cross(xv2).normalized()
		if yv2.y < 0.0:
			yv2 = -yv2
		var xn2 := yv2.cross(zv2).normalized()
		var bas := Basis(xn2, yv2, zv2)
		if bas.determinant() < 0.0:
			bas = Basis(-xn2, yv2, zv2)
		var cw := _W(cpos, cy)
		_b._mb(cw, 4.0).add_soft(cw, Vector3(ln, 0.3, Lc + 0.1), 0.06, CAP.darkened(0.08), bas, 1)
		_col_basis(cw, Vector3(ln - 0.1, 0.28, Lc), bas)   # yuvarlak kenar payı


## korkuluk çarpışması: görünen iki küpeştenin kendisi (açık korkuluk: arası görünür ve ışın geçer; aralık 0.5 m, oyuncu sığmaz)
static func _rail_col(p0: Vector2, p1: Vector2, y0: float, y1: float, hs: Array = [[1.0, 0.12, 0.1], [0.5, 0.08, 0.06]]) -> void:
	for h in hs:
		var a := _W(p0, y0 + float(h[0]))
		var c := _W(p1, y1 + float(h[0]))
		var z := (c - a)
		var L := z.length()
		z /= L
		var x := Vector3.UP.cross(z).normalized()
		var y := z.cross(x).normalized()
		_col_basis((a + c) * 0.5, Vector3(float(h[1]), float(h[2]), L - 0.12), Basis(x, y, z))   # uçlar dikmenin içinde kalır (yuvarlak uçta köşe boşluğu yok)


# ------------------------------------------------------------------ yaya köprüsü (build_konoha._footbridges gövdesi)
## m: kanal üzerindeki orta nokta (yerel), dir: kanal yönü (birim), half: su yarı genişliği, g0: m'deki zemin
static func footbridge(b: Builder, m: Vector2, dir: Vector2, half: float, g0: float) -> void:
	_b = b
	if OS.get_environment("RVPOS") != "":
		print("RVPOS yaya %.1f,%.1f yon %.2f,%.2f" % [m.x, m.y, dir.x, dir.y])
	var nr := Vector2(-dir.y, dir.x)
	var top := 1.75
	var span := half + 1.2
	var ramp := 4.2
	var total := span + ramp
	var hfun := func(u: float) -> float:
		var au := absf(u)
		if au <= span:
			return top + 0.25 * (1.0 - (au / span) * (au / span))
		return top * (1.0 - (au - span) / ramp)
	var yat := func(u: float) -> float:
		var p := m + nr * u
		if absf(u) > span:
			return _gy(p) + float(hfun.call(u))
		return maxf(_gy(p), g0 - 0.5) + float(hfun.call(u))
	# tabliye: geçiş boyunca 28 kesit; tahtalar geçişe dik (kesit başına renk sırası)
	var NS := 28
	var secs: Array = []
	for k in NS + 1:
		var u := -total + 2.0 * total * k / NS
		secs.append([m + nr * u, dir, float(yat.call(u))])
	var prof := [Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.3, -0.16), Vector2(-1.3, -0.16)]
	_loft(secs, prof, func(k: int, j: int) -> Color:
		if j == 0:
			return WOOD if k % 2 == 0 else WOOD_D
		return WOOD_D.darkened(0.15), 3.0, true)
	# kırmızı yan kirişler (kemeri izler)
	var beam := [Vector2(1.28, -0.02), Vector2(1.44, -0.02), Vector2(1.44, -0.42), Vector2(1.28, -0.42)]
	var beam2: Array = []
	for q in beam:
		beam2.append(Vector2(-q.x, q.y))
	var lc := func(_k: int, _j: int) -> Color: return LACQ_D
	_loft(secs, beam, lc, 3.0, true)
	_loft(secs, beam2, lc, 3.0, true)
	# dikmeler (iki kesitte bir) + küpeşteler + korkuluk çiti
	for sd in [-1.0, 1.0]:
		var side := _dw(dir * sd)
		for k in range(0, NS + 1, 4):   # ~3.3 m arayla dikme
			var s: Array = secs[k]
			_post(_W((s[0] as Vector2) + dir * sd * 1.36, float(s[2])), 1.0, side)
		for k in range(0, NS, 4):
			var s0: Array = secs[k]
			var s1: Array = secs[k + 4]
			var p0: Vector2 = (s0[0] as Vector2) + dir * sd * 1.36
			var p1: Vector2 = (s1[0] as Vector2) + dir * sd * 1.36
			var y0 := float(s0[2])
			var y1 := float(s1[2])
			_bar(_W(p0, y0 + 0.95), _W(p1, y1 + 0.95), 0.13, 0.11, LACQ, 0.02, side)
			_bar(_W(p0, y0 + 0.5), _W(p1, y1 + 0.5), 0.09, 0.08, LACQ.darkened(0.08), 0.02, side)
			_rail_col(p0, p1, y0, y1, [[0.95, 0.11, 0.09], [0.5, 0.07, 0.06]])
	# tabliye çarpışması: görünen 28 kesitle birebir (kemer-rampa kırığında kiriş görünenin altına düşmez)
	var nseg := NS
	for k in nseg:
		var u0 := -total + (2.0 * total) * k / nseg
		var u1 := -total + (2.0 * total) * (k + 1) / nseg
		var a := _W(m + nr * u0, float(yat.call(u0)) - 0.08)
		var c := _W(m + nr * u1, float(yat.call(u1)) - 0.08)
		var z := (c - a)
		var L := z.length()
		z /= L
		var x := _dw(dir).normalized()
		var y := z.cross(x).normalized()
		if y.y < 0.0:
			y = -y
			x = -x
		var bas := Basis(x, y, z)
		var cc := (a + c) * 0.5
		_col_basis(cc, Vector3(2.6, 0.16, L), bas)   # tabliye (görünen kalınlık)
		for sb in [-1.0, 1.0]:   # yan kirişler (görünen kesit)
			_col_basis(cc + x * sb * 1.36 - y * 0.14, Vector3(0.15, 0.38, L), bas)
	# kanal içinde iki çift taş ayak
	for sd2 in [-1.0, 1.0]:
		var u: float = sd2 * (half - 0.8)
		var lp: Vector2 = m + nr * u
		var gl := _gy(lp)
		var dt := float(yat.call(u)) - 0.42
		for sx in [-1.0, 1.0]:
			var q2: Vector2 = lp + dir * sx * 0.95
			var c := _W(q2, (gl - 0.3 + dt) * 0.5)
			var size := Vector3(0.7, dt - gl + 0.3, 0.9)
			var bas := Basis(Vector3.UP, deg_to_rad(_yaw_of(dir)))
			_b._mb(c, 2.0).add_soft(c, size, 0.08, STONE_D, bas, 1)
			_b._collide(c, size - Vector3(0.06, 0.0, 0.06), _yaw_of(dir))   # yuvarlak köşe payı
		var bc := _W(lp, dt + 0.06)
		_b._mb(bc, 2.0).add_soft(bc, Vector3(3.0, 0.14, 0.4), 0.04, LACQ_D, Basis(Vector3.UP, deg_to_rad(_yaw_of(dir) + 90.0)), 1)   # başlık kirişi


# ------------------------------------------------------------------ önizleme (prev.sh / chk.sh): düz zeminde S kıvrımlı nehir,
# ortadan cadde geçer (köprü), doğuda bir yaya köprüsü
static func build(b: Builder, x: float, n: float, _dn: float) -> void:
	_b = b
	_flat = true
	var ctrl := [Vector2(x - 110, n - 30), Vector2(x - 55, n - 18), Vector2(x, n), Vector2(x + 55, n + 16), Vector2(x + 110, n + 34)]
	var pts: Array = []
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(0, i - 1)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(ctrl.size() - 1, i + 2)]
		for k in 8:
			var t := k / 8.0
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	pts.append(ctrl[ctrl.size() - 1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	river(b, pts, 12.0 if OS.get_environment("RV_W") == "" else float(OS.get_environment("RV_W")), func(px: float, _pn: float) -> bool: return absf(px - x) < 6.0, rng)
	# yaya köprüsü: eğri üzerinde x + 60 civarı
	var best := 0
	for i in pts.size():
		if absf((pts[i] as Vector2).x - (x + 62.0)) < absf((pts[best] as Vector2).x - (x + 62.0)):
			best = i
	var a: Vector2 = pts[best]
	var e: Vector2 = pts[best + 1]
	_b = b
	_flat = true
	footbridge(b, a.lerp(e, 0.5), (e - a).normalized(), 6.0, 0.0)
	_flat = false
