extends RefCounted
## Sunagakure kaya suru (2026-12-05, kullanıcı: "Sunagakure duvarlarını animedeki gibi yap, 3B, vadi gibi geçişleri olsun, 3 farklı bölgede").
## Kaynak: köyler/Sunagakure.webp, refs/suna/wall/Sunagakure.png (havadan), Gaara_lost_control.png (içeriden sur).
## Ortak tasarım: köyü saran geniş, üstü düz kaya platosu. İç yüz dik uçurum, yatay kaya katmanlı (çıkıntılı bantlar); dışa doğru iki basamak
## halinde alçalan teraslar; üst yüzey kum rengi, derin çatlaklarla bloklara bölünmüş, üstünde yuvarlak kaya topakları. Kapılar platoyu boydan
## boya kesen dar, dik duvarlı kanyon geçitleri (vadi).
## Yapım: kapılar arası her yay bir ızgara (sütun = açı, satır = kesit profili); geçit kenarındaki sütun geçit eksenine sabit uzaklıkta durur,
## böylece geçit duvarı dik ve düz bir koridor olur; uç kesit dikey kapakla kapanır. Çarpışma görünen üçgenlerden (ConcavePolygon).
const BS = preload("res://scripts/world/build_sites.gd")

const SAND := Color(0.87, 0.75, 0.53)
const ROCK_A := Color(0.84, 0.66, 0.44)
const ROCK_B := Color(0.62, 0.45, 0.29)
const LIP := Color(0.84, 0.69, 0.47)
const FOOT := Color(0.6, 0.45, 0.3)
const GW := 19.0        # geçit yarı genişliği (kapı yapısı 15.2 m yarıya, nöbetçiler 17 m yana sığar)
const COL_STEP := 8.0   # sütun aralığı (m, plato ortasında)
const CHUNK := 12       # parça başına sütun (ayrı mesh + çarpışma)


## Bloklu basamak: düzgün gürültünün kesikli hali (kayanın köşeli blok çıkıntıları, anime havadan görünüşte kenar dişli)
static func _blk(a: float, sd: float, n := 3.0) -> float:
	return roundf(_nz(a * 2.3, sd) * n) / n


static func _nz(a: float, sd: float) -> float:
	return 0.5 * sin(3.0 * a + sd) + 0.3 * sin(7.0 * a + sd * 1.7) + 0.2 * sin(17.0 * a + sd * 2.3)


## Sur iç yüzünün yarıçapı (köy merkezinden): başka yapılar buna göre yer seçer
static func inner_r(v: Dictionary) -> float:
	return float(v["r"]) * 0.915 - 12.0


static func build(b, v: Dictionary) -> void:
	var R0: float = float(v["r"]) * 0.915
	var gates: Array = []
	for g in v.get("gates", []):
		gates.append(fposmod(float(g), 360.0))
	gates.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 51133
	# çatlaklar: [açı (derece), derinlik oranı, iç yüze ulaşır mı]
	var cracks := []
	var a := 6.0
	while a < 360.0:
		var near := false
		for g in gates:
			if absf(fposmod(a - float(g) + 180.0, 360.0) - 180.0) < 8.0:
				near = true
		if not near:
			cracks.append([a, rng.randf_range(0.45, 0.85), rng.randf() < 0.45])
		a += rng.randf_range(11.0, 22.0)
	if gates.is_empty():
		await _segment(b, R0, 0.0, 360.0, cracks, rng, false)
		return
	for i in gates.size():
		var g0: float = gates[i]
		var g1: float = float(gates[(i + 1) % gates.size()]) + (360.0 if i == gates.size() - 1 else 0.0)
		await _segment(b, R0, g0, g1, cracks, rng, true)
		if not is_instance_valid(b.root):
			return


## Geçit kenarı: eksenden yanal uzaklık (dalgalı ama dik)
static func _gw(rr: float, g: float, side: float) -> float:
	return GW + 2.2 * sin(rr * 0.045 + g * 0.7 + side) + 0.5 * sin(rr * 0.13 + g * 1.3 + side * 2.0)


static func _segment(b, R0: float, g0: float, g1: float, cracks: Array, rng: RandomNumberGenerator, gorge: bool) -> void:
	var arc: float = deg_to_rad(g1 - g0) * (R0 + 85.0)
	var ncol: int = maxi(4, int(arc / COL_STEP))
	var c0 := 0
	while c0 < ncol:
		var c1: int = mini(ncol, c0 + CHUNK)
		_chunk(b, R0, g0, g1, ncol, c0, c1, cracks, gorge, rng)
		c0 = c1
		await BS._yield()
		if not is_instance_valid(b.root):
			return


## Sütunun açısı (derece): rr yarıçapında; geçit kenarlarında eksenden _gw uzakta
static func _th(u: float, rr: float, g0: float, g1: float, gorge: bool) -> float:
	if not gorge:
		return lerpf(g0, g1, u)
	var ts: float = g0 + rad_to_deg(asin(clampf(_gw(rr, g0, 1.0) / rr, 0.0, 0.5)))
	var te: float = g1 - rad_to_deg(asin(clampf(_gw(rr, g1, -1.0) / rr, 0.0, 0.5)))
	return lerpf(ts, te, u)


## Kesit profili: [yarıçap, yükseklik (-99 = zemin altı), renk türü, satır türü (0 yüz, 1 tepe)]
static func _prof(Ri: float, H: float, an: float, bo := 2.4) -> Array:
	var o1: float = 12.0 * _blk(an, 2.9)
	var o2: float = 10.0 * _blk(an, 6.1)
	var P := []
	P.append([Ri - 5.0, -99.0, 0, 0])
	# iç uçurum: yatay katmanlar, her ikinci bant 2.4 m dışarı çıkıntılı; yarı yükseklikte geri çekilen ara basamak (içeriden kat kat görünür)
	var fr := [0.0, 0.11, 0.135, 0.28, 0.305, 0.47, 0.5]
	for k in fr.size():
		var f: float = fr[k]
		var band: int = (k + 1) / 2
		var off: float = bo if band % 2 == 1 else 0.0
		P.append([Ri + 4.0 * f + off, f * H, 1 + band % 2, 0])
	var rm: float = Ri + 10.0 + 4.0 * _blk(an, 3.7)
	P.append_array([[Ri + 4.6, 0.515 * H, 3, 0], [rm - 2.0, 0.525 * H, 4, 2], [rm, 0.53 * H, 3, 0]])
	var fr2 := [0.545, 0.66, 0.685, 0.85, 0.875, 1.0]
	for k in fr2.size():
		var f: float = fr2[k]
		var band: int = k / 2
		var off: float = bo if band % 2 == 1 else 0.0
		P.append([rm + 4.0 * (f - 0.5) + off, f * H, 1 + band % 2, 0])
	Ri = rm
	P.append([Ri + 5.6, H + 1.5, 3, 0])
	for k in 6:
		P.append([Ri + 10.0 + k * 10.0, H + 2.2 + 1.2 * sin(an * 23.0 + k * 1.9), 4, 1])
	# birinci basamak
	var r1: float = Ri + 70.0 + o1
	var H2: float = H * 0.62
	P.append_array([[r1, H + 1.4, 3, 0], [r1 + 1.6, H, 1, 0], [r1 + 2.2, lerpf(H, H2, 0.45), 2, 0], [r1 + 3.6, lerpf(H, H2, 0.55), 1, 0], [r1 + 4.0, H2 + 0.4, 2, 0], [r1 + 5.4, H2 + 1.6, 3, 0]])
	for k in 4:
		P.append([r1 + 10.0 + k * 10.0, H2 + 2.0 + 1.0 * sin(an * 19.0 + k * 2.3), 4, 1])
	# ikinci basamak
	var r2: float = r1 + 52.0 + o2
	var H3: float = H * 0.3
	P.append_array([[r2, H2 + 1.4, 3, 0], [r2 + 1.4, H2, 1, 0], [r2 + 2.0, lerpf(H2, H3, 0.5), 2, 0], [r2 + 3.2, lerpf(H2, H3, 0.55), 1, 0], [r2 + 3.6, H3 + 0.4, 2, 0], [r2 + 5.0, H3 + 1.6, 3, 0]])
	for k in 3:
		P.append([r2 + 10.0 + k * 10.0, H3 + 2.0 + 0.8 * sin(an * 29.0 + k * 1.3), 4, 1])
	# dış yüz zemine iner
	var r3: float = r2 + 40.0
	P.append_array([[r3, H3 + 1.2, 3, 0], [r3 + 1.5, H3 * 0.65, 1, 0], [r3 + 2.5, H3 * 0.3, 2, 0], [r3 + 3.5, 0.0, 1, 0], [r3 + 8.0, -99.0, 0, 0]])
	return P


static func _rcol(kind: int, y: float, sh: float) -> Color:
	var c: Color = [FOOT, ROCK_A, ROCK_B, LIP, SAND][kind]
	if kind in [1, 2] and y < 6.0:
		c = c.darkened(0.12)   # dip gölgesi / kum birikintisi
	return Color(c.r * sh, c.g * sh, c.b * sh)


static func _tri(mb: MB, i0: int, i1: int, i2: int, faces: PackedVector3Array, wc: Vector3) -> void:
	var p0: Vector3 = mb.verts[i0]
	var p1: Vector3 = mb.verts[i1]
	var p2: Vector3 = mb.verts[i2]
	var cr := (p1 - p0).cross(p2 - p0)
	if cr.length_squared() < 1e-8:
		return
	var nn: Vector3 = mb.normals[i0] + mb.normals[i1] + mb.normals[i2]
	if cr.dot(nn) > 0.0:
		mb.idx.append_array([i0, i2, i1])
	else:
		mb.idx.append_array([i0, i1, i2])
	faces.append_array([p0 - wc, p1 - wc, p2 - wc])


static func _chunk(b, R0: float, g0: float, g1: float, ncol: int, c0: int, c1: int, cracks: Array, gorge: bool, rng: RandomNumberGenerator) -> void:
	var um: float = (float(c0 + c1) * 0.5) / float(ncol)
	var tm: float = deg_to_rad(_th(um, R0 + 85.0, g0, g1, gorge))
	var wc: Vector3 = b.w(Vector3(sin(tm) * (R0 + 85.0), 0.0, cos(tm) * (R0 + 85.0)))
	var mb: MB = b._cell(wc, 2)
	var faces := PackedVector3Array()
	var G := []      # [sütun][satır] yerel nokta
	var CL := []     # renk
	var prof0: Array = []
	for c in range(c0 - 1, c1 + 2):   # komşu sütunlar: normal için
		var u: float = clampf(float(c) / float(ncol), 0.0, 1.0)
		var an: float = deg_to_rad(_th(u, R0 + 85.0, g0, g1, gorge))
		var Ri: float = R0 + 13.0 * _nz(an, 1.3) + 14.0 * _blk(an, 5.5) + 4.0 * absf(sin(an * 41.0))
		var H: float = 118.0 + 12.0 * _nz(an, 4.1) + 9.0 * _blk(an, 8.3, 2.0)
		var ef: float = clampf(minf(float(c), float(ncol - c)) / 3.0, 0.0, 1.0) if gorge else 1.0
		var prof: Array = _prof(Ri, H, an, 2.4 * ef)
		if c == c0:
			prof0 = prof
		var row := []
		var crow := []
		var deg: float = rad_to_deg(an)
		var ck := 0.0
		var cin := false
		var cdep := 0.6
		for cr: Array in cracks:
			var d: float = absf(fposmod(deg - float(cr[0]) + 180.0, 360.0) - 180.0)
			var e: float = exp(-pow(d / 0.7, 2.0))
			if e > ck:
				ck = e
				cdep = cr[1]
				cin = cr[2]
		for pr: Array in prof:
			var rr: float = pr[0]
			var th: float = deg_to_rad(_th(u, rr, g0, g1, gorge))
			var x: float = sin(th) * rr
			var n: float = cos(th) * rr
			var y: float = pr[1]
			if y < -90.0:
				y = Game.terrain_height(b.w(Vector3(x, 0, n)).x, b.w(Vector3(x, 0, n)).z) - b.origin.y - 8.0
			else:
				var cf: float = ck * (1.0 if cin else smoothstep(Ri + 25.0, Ri + 60.0, rr))
				y = lerpf(y, minf(y, H * (1.0 - cdep)), cf)
			if int(pr[3]) == 0 and y > 2.0:   # kaya yüzü pürüzü (gölgede de ışık kırılır)
				var jr: float = 1.5 * sin(an * 97.0 + y * 0.31) + 0.9 * sin(an * 231.0 + y * 0.07)
				x += cos(th) * jr * ef   # yana (duvar boyunca) kaydır: kesit katlanmasın
				n -= sin(th) * jr * ef
			row.append(b.w(Vector3(x, y, n)))
			var sh: float = 0.92 + 0.05 * sin(an * 37.0 + y * 0.21) + 0.05 * sin(an * 113.0) - 0.3 * ck * float(pr[1] > H * (1.0 - cdep) - 4.0)
			if int(pr[3]) == 0:
				sh *= 1.0 - 0.22 * pow(maxf(0.0, sin(an * 173.0 + 0.6 * sin(an * 29.0))), 12.0)   # dikey yarık çizgileri
			crow.append(_rcol(int(pr[2]), y, sh))
		G.append(row)
		CL.append(crow)
	var nr: int = (G[0] as Array).size()
	var st: int = mb.verts.size()
	var it0: int = mb.idx.size()
	# normaller: ızgara komşularından, tepe satırı yukarı bakacak yönde
	var sgn := 1.0
	var tops := []
	for j in nr:
		if int(prof0[j][3]) == 1:
			tops.append(j)
	var jt: int = tops[2]
	var tu0: Vector3 = (G[2][jt] as Vector3) - (G[0][jt] as Vector3)
	var tv0: Vector3 = (G[1][jt + 1] as Vector3) - (G[1][jt - 1] as Vector3)
	if tu0.cross(tv0).y < 0.0:
		sgn = -1.0
	for ci in range(1, G.size() - 1):
		for j in nr:
			var tu: Vector3 = (G[ci + 1][j] as Vector3) - (G[ci - 1][j] as Vector3)
			var tv: Vector3 = (G[ci][mini(j + 1, nr - 1)] as Vector3) - (G[ci][maxi(j - 1, 0)] as Vector3)
			var nn: Vector3 = tu.cross(tv) * sgn
			nn = nn.normalized() if nn.length_squared() > 1e-8 else Vector3.UP
			mb.verts.append(G[ci][j])
			mb.normals.append(nn)
			mb.colors.append(CL[ci][j])
			mb.uvs.append(Vector2.ZERO)
	var ncl: int = G.size() - 2
	for ci in ncl - 1:
		for j in nr - 1:
			var a0: int = st + ci * nr + j
			var b0: int = a0 + nr
			_tri(mb, a0, b0, a0 + 1, faces, wc)
			_tri(mb, a0 + 1, b0, b0 + 1, faces, wc)
	# geçit duvarının uç kapağı (dik düzlem)
	if gorge:
		for ce: Array in [[0, c0 == 0, g0], [ncl - 1, c1 == ncol, g1]]:
			if not ce[1]:
				continue
			var ci2: int = ce[0]
			var ga: float = deg_to_rad(float(ce[2]))
			var ax := Vector3(sin(ga), 0.0, -cos(ga))   # geçit ekseni (dünya)
			var o0: Vector3 = b.w(Vector3.ZERO)
			var FR := [0.0, 0.11, 0.135, 0.28, 0.305, 0.47, 0.495, 0.66, 0.685, 0.85, 0.875, 1.0]
			var nk: int = FR.size()
			var s2: int = mb.verts.size()
			for j in nr:
				var wp: Vector3 = G[ci2 + 1][j]
				var rel: Vector3 = wp - o0
				rel.y = 0.0
				var lat: Vector3 = rel - ax * rel.dot(ax)
				var nw: Vector3 = -lat.normalized()   # geçide bakar
				var fy: float = minf(wp.y, Game.terrain_height(wp.x, wp.z) - 8.0)
				var gy: float = Game.terrain_height(wp.x, wp.z)
				for k in nk:
					var f: float = FR[k]
					var band: int = (k + 1) / 2
					var yy: float = lerpf(fy, wp.y, f) if k > 0 else fy
					if k > 0 and k < nk - 1:
						yy = minf(gy + f * 120.0, wp.y)   # katmanlar mutlak yükseklikte: basamaklar arasında eğilmez
					var off := 0.0   # kapakta çıkıntı yok: basamak uçlarında açık kalıp delik gösteriyordu; katman yalnız renkte
					mb.verts.append(Vector3(wp.x, yy, wp.z) + nw * off)
					mb.normals.append(nw)
					var cc: Color = (ROCK_A if band % 2 == 0 else ROCK_B).darkened(0.04 + 0.04 * sin(float(j) * 1.7))
					mb.colors.append(cc if k < nk - 1 else (CL[ci2 + 1][j] as Color))
					mb.uvs.append(Vector2.ZERO)
			for j in nr - 1:
				for k in nk - 1:
					var a0: int = s2 + j * nk + k
					_tri(mb, a0, a0 + nk, a0 + 1, faces, wc)
					_tri(mb, a0 + 1, a0 + nk, a0 + nk + 1, faces, wc)
	# tepe kaya topakları (anime: plato üstünde yuvarlak kaya kümeleri)
	for ci in range(1, G.size() - 1):
		if rng.randf() > 0.16:
			continue
		var j2: int = tops[rng.randi() % tops.size()]
		var tp: Vector3 = (G[ci][j2] as Vector3) - b.w(Vector3.ZERO)
		tp.z = -tp.z
		var s: float = rng.randf_range(5.0, 11.0)
		b.boulder(tp + Vector3(rng.randf_range(-3.0, 3.0), s * 0.3, rng.randf_range(-3.0, 3.0)), Vector3(s, s * 0.75, s * 0.9), LIP.darkened(rng.randf_range(0.0, 0.12)), rng.randi() % 16, true, rng.randf() * 360.0)
	if b.has_method("add_shape") and faces.size() > 0:
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position = wc
		b.add_shape(cs)


## Eski kaya halkasının (BS._crag_ring) rastgele sayı tüketimini aynen tekrarlar: sonraki kule / bölge yerleşimi değişmesin
static func burn_old_rng(rng: RandomNumberGenerator, r: float, thick: float, gates: Array, step: float, gap: float) -> void:
	var a := 0.0
	var i := 0
	while a < 360.0:
		var open := false
		for ga in gates:
			if absf(fmod(a - float(ga) + 540.0, 360.0) - 180.0) <= gap:
				open = true
		if not open:
			rng.randf_range(-thick * 0.15, thick * 0.15)
			rng.randf_range(0.0, 1.0)
			rng.randf_range(0.0, 0.14)
			rng.randf_range(0.95, 1.3)
			rng.randf()
			if i % 2 == 0:
				rng.randf_range(0.25, 0.45)
				rng.randf()
			i += 1
		a += step
