extends RefCounted
## Tanigakure kanyonu (2026-12-05 gece, kullanıcı: "Tani'nin dağlarını baştan yap, 3B yap"; eski hali tek tek kaya yığını + havada
## tahta yollar + kayaya yapışık kutu cepheler). Narutopedia: Nehirler Ülkesi'nin vadilerde gizlenen köyü (görsel yok).
## Tasarım: vadinin iki yanında düz uzanan, yatay kumtaşı katmanlı kanyon duvarı. Duvar dört kat halinde geri çekilir: her katın
## önünde doğal kaya SEKİSİ (yürünür), sekinin üstünde arkadaki duvara yaslı kerpiç kaya evleri (ahşap kiriş uçları, kapı, pencere),
## seki kenarında ahşap korkuluk, katlar arası kayaya oyulmuş dolu taş merdivenler. En üstte otlu plato; dış yüz dışarıya alçalır.
## Vadinin iki ucunda duvar alçalıp açılır (köyün girişleri). Yapım Suna surunun yöntemi: sütun (vadi boyunca) × kesit profili
## ızgarası, çarpışma görünen üçgenlerden (ConcavePolygon).
const BS = preload("res://scripts/world/build_sites.gd")

const ROCK_A := Color(0.74, 0.54, 0.37)
const ROCK_B := Color(0.6, 0.42, 0.29)
const ROCK_R := Color(0.68, 0.38, 0.25)
const LIP := Color(0.8, 0.64, 0.45)
const SHELF := Color(0.56, 0.45, 0.33)
const TOP := Color(0.34, 0.44, 0.2)
const FOOT := Color(0.5, 0.38, 0.27)
const RI := 94.0             # en alt duvar yüzünün vadi ekseninden uzaklığı
const STEP := 10.5           # her kat geri çekilme (seki derinliği)
const LY := [5.6, 27.6, 49.6, 71.6]   # seki üst yükseklikleri
const HTOP := 104.0
const COL_STEP := 5.0
const CHUNK := 14

const CLAY := Color(0.74, 0.52, 0.36)
const CLAY_D := Color(0.62, 0.42, 0.29)
const WOOD := Color(0.42, 0.29, 0.18)
const WOOD_D := Color(0.26, 0.18, 0.12)
const DARK := Color(0.08, 0.06, 0.05)
const GLOW := Color(0.98, 0.74, 0.4)


static func _nz(a: float, sd: float) -> float:
	return 0.5 * sin(3.0 * a + sd) + 0.3 * sin(7.0 * a + sd * 1.7) + 0.2 * sin(17.0 * a + sd * 2.3)


## Uçlarda duvar alçalır ve açılır: 1 = tam, 0 = açık
static func _endk(n: float, L: float) -> float:
	return 1.0 - smoothstep(L * 0.44, L * 0.5 + 50.0, absf(n))


## Kesit profili: [r (eksenden), y, renk türü, satır türü (0 yüz, 1 üst yüzey)]
static func _prof(dr: float, H: float, a: float, ek: float) -> Array:
	var P := []
	var r0: float = RI + dr + (1.0 - ek) * 46.0
	P.append([r0 - 4.0, -99.0, 0, 0])
	var yb := 0.0
	for t in 4:
		var rf: float = r0 + STEP * t
		var yt: float = float(LY[t]) * ek
		# katman bantları: her ikinci bant 0.9 m dışa çıkık, yüz hafifçe geriye yatık; kat ortasında kızıl bant
		var fr := [0.0, 0.22, 0.26, 0.5, 0.54, 0.8, 0.84] if t > 0 else [0.0, 0.45, 0.5]
		for k in fr.size():
			var f: float = fr[k]
			var band: int = (k + 1) / 2
			var off: float = (1.3 + 0.9 * _nz(a * 9.0 + k, 2.2)) if band % 2 == 1 else 0.0
			var kind: int = 1 if band % 2 == 0 else (3 if band == 1 and t % 2 == 0 else 2)
			P.append([rf + off + f * 0.8, lerpf(yb, yt - 0.7, f), kind, 0])
		P.append([rf - 0.5, yt - 0.6, 4, 0])     # seki dudağı (öne çıkık)
		P.append([rf - 0.3, yt, 4, 1])
		P.append([rf + STEP * 0.5, yt + 0.05, 5, 1])
		P.append([rf + STEP, yt, 5, 1])          # arkadaki duvarın dibi
		yb = yt
	var rt: float = r0 + STEP * 4.0
	var ht: float = HTOP * ek + 6.0 * _nz(a, 4.1) * ek
	var fr2 := [0.0, 0.14, 0.18, 0.38, 0.42, 0.62, 0.66, 0.86, 0.9, 1.0]
	for k in fr2.size():
		var f: float = fr2[k]
		var band: int = (k + 1) / 2
		var off: float = (1.8 + 1.2 * _nz(a * 7.0 + k, 5.2)) if band % 2 == 1 else 0.0
		P.append([rt + off + f * 2.5, lerpf(yb, ht, f), 1 if band % 2 == 0 else (3 if band == 2 else 2), 0])
	P.append([rt + 3.6, ht + 1.0, 4, 0])
	for k in 6:
		P.append([rt + 9.0 + k * 9.0, ht + 1.5 + 1.2 * sin(a * 19.0 + k * 1.7), 6, 1])
	P.append_array([[rt + 66.0, ht * 0.72, 2, 0], [rt + 80.0, ht * 0.4, 1, 0], [rt + 94.0, ht * 0.12, 2, 0], [rt + 100.0, -99.0, 0, 0]])
	return P


static func _rcol(kind: int, sh: float) -> Color:
	var c: Color = [FOOT, ROCK_A, ROCK_B, ROCK_R, LIP, SHELF, TOP][kind]
	return Color(c.r * sh, c.g * sh, c.b * sh)


static func build(b, L: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40411
	var n0: float = -L * 0.5 - 60.0
	var ncol: int = int((L + 120.0) / COL_STEP)
	for sx in [-1.0, 1.0]:
		var c0 := 0
		while c0 < ncol:
			var c1: int = mini(ncol, c0 + CHUNK)
			_chunk(b, sx, n0, ncol, c0, c1, L)
			c0 = c1
			await BS._yield()
			if not is_instance_valid(b.root):
				return
	await _dwellings(b, L, rng)


static func _chunk(b, sx: float, n0: float, ncol: int, c0: int, c1: int, L: float) -> void:
	var nm: float = n0 + (float(c0 + c1) * 0.5) * COL_STEP
	var wc: Vector3 = b.w(Vector3(sx * (RI + 40.0), 0.0, nm))
	var mb: MB = b._cell(wc, 2)
	var faces := PackedVector3Array()
	var G := []
	var CL := []
	var prof0: Array = []
	for c in range(c0 - 1, c1 + 2):
		var n: float = n0 + float(clampi(c, 0, ncol)) * COL_STEP
		var a: float = n * 0.004 + (0.0 if sx > 0 else 3.0)
		var ek: float = _endk(n, L)
		var dr: float = 1.0 * _nz(a * 3.0, 1.3) * ek
		var prof: Array = _prof(dr, HTOP, a, ek)
		if c == c0:
			prof0 = prof
		var row := []
		var crow := []
		for pr: Array in prof:
			var r: float = pr[0]
			var y: float = pr[1]
			var x: float = sx * r
			var nn: float = n
			if y < -90.0:
				var wp: Vector3 = b.w(Vector3(x, 0, n))
				y = Game.terrain_height(wp.x, wp.z) - b.origin.y - 8.0
			elif int(pr[3]) == 0 and y > 1.0:   # yüz pürüzü: duvar boyunca kaydır (kesit katlanmasın), üst duvarda daha çok
				var amp: float = 0.9 if y < float(LY[3]) * ek else 1.6
				nn += amp * sin(n * 0.61 + y * 0.29) + amp * 0.6 * sin(n * 1.37 + y * 0.07)
				x += sx * 0.35 * sin(n * 0.83 + y * 0.5)
			row.append(b.w(Vector3(x, y, nn)))
			var sh: float = 0.92 + 0.05 * sin(n * 0.37 + y * 0.21) + 0.05 * sin(n * 1.13)
			if int(pr[3]) == 0:
				sh *= 1.0 - 0.2 * pow(maxf(0.0, sin(n * 0.9 + 0.6 * sin(n * 0.29))), 14.0)   # dikey yarık / su izi çizgileri
			crow.append(_rcol(int(pr[2]), sh))
		G.append(row)
		CL.append(crow)
	var nr: int = (G[0] as Array).size()
	var st: int = mb.verts.size()
	var tops := []
	for j in nr:
		if int(prof0[j][3]) == 1:
			tops.append(j)
	var jt: int = tops[tops.size() - 3]
	var tu0: Vector3 = (G[2][jt] as Vector3) - (G[0][jt] as Vector3)
	var tv0: Vector3 = (G[1][jt + 1] as Vector3) - (G[1][jt - 1] as Vector3)
	var sgn := 1.0 if tu0.cross(tv0).y >= 0.0 else -1.0
	for ci in range(1, G.size() - 1):
		for j in nr:
			var tu: Vector3 = (G[ci + 1][j] as Vector3) - (G[ci - 1][j] as Vector3)
			var tv: Vector3 = (G[ci][mini(j + 1, nr - 1)] as Vector3) - (G[ci][maxi(j - 1, 0)] as Vector3)
			var nv: Vector3 = tu.cross(tv) * sgn
			nv = nv.normalized() if nv.length_squared() > 1e-8 else Vector3.UP
			mb.verts.append(G[ci][j])
			mb.normals.append(nv)
			mb.colors.append(CL[ci][j])
			mb.uvs.append(Vector2.ZERO)
	var ncl: int = G.size() - 2
	for ci in ncl - 1:
		for j in nr - 1:
			var a0: int = st + ci * nr + j
			var b0: int = a0 + nr
			BS_tri(mb, a0, b0, a0 + 1, faces, wc)
			BS_tri(mb, a0 + 1, b0, b0 + 1, faces, wc)
	if b.has_method("add_shape") and faces.size() > 0:
		var shp := ConcavePolygonShape3D.new()
		shp.backface_collision = true
		shp.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = shp
		cs.position = wc
		b.add_shape(cs)


static func BS_tri(mb: MB, i0: int, i1: int, i2: int, faces: PackedVector3Array, wc: Vector3) -> void:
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


# ------------------------------------------------------------------ seki yerleşimi
## Merdivenler (her kat için iki yanda 4'er, katlar arasında kaydırılmış), seki korkulukları, sekilerde kaya evleri
static func _dwellings(b, L: float, rng: RandomNumberGenerator) -> void:
	var span: float = L * 0.42
	for sx in [-1.0, 1.0]:
		var stairs := {}   # seki (t-1) -> [[n0, n1]]
		for t in 4:
			var yb: float = 0.0 if t == 0 else float(LY[t - 1])
			var yt: float = float(LY[t])
			var rf: float = RI + STEP * t
			var run: float = (yt - yb) / 0.62
			var occ: Array = []
			for m in 4:
				var ns: float = -span + (m + 0.5) * span * 0.5 + (t - 1.5) * 17.0 * sx
				if sx < 0.0 and t <= 1 and absf(ns + run * 0.5) < 26.0 + run * 0.5:   # meclis cephesinin önü boş
					ns += 40.0
				_stair(b, sx, rf, yb, yt, ns, run)
				occ.append([ns - 2.0, ns + run + 2.0])
			stairs[t - 1] = occ
			if t % 2 == 1:
				await BS._yield()
				if not is_instance_valid(b.root):
					return
		for t in 4:
			var yt: float = float(LY[t])
			var rf: float = RI + STEP * t
			var occ: Array = stairs.get(t, [])
			_rail(b, sx, rf, yt, span, stairs.get(t - 1, []), occ)
			var nn: float = -span + rng.randf_range(0.0, 6.0)
			while nn < span:
				var ww: float = 11.0
				var free := true
				for o: Array in occ:
					if nn + ww * 0.5 > float(o[0]) - 1.0 and nn - ww * 0.5 < float(o[1]) + 1.0:
						free = false
				if sx < 0.0 and t <= 1 and absf(nn) < 26.0:
					free = false
				var used := 6.0
				if free and rng.randf() < 0.8:
					used = _house(b, sx, rf + STEP, yt, nn + 0.0, ww, rng)
				nn += used + rng.randf_range(1.5, 7.0)
			await BS._yield()
			if not is_instance_valid(b.root):
				return


## Kayaya oyulmuş dolu taş merdiven: duvar yüzünün önünde (alt sekinin / zeminin üstünde), vadi boyunca n0'dan yükselir
static func _stair(b, sx: float, rf: float, yb: float, yt: float, n0: float, run: float) -> void:
	var nst: int = int(ceil((yt - yb) / 0.4))
	var dn: float = run / nst
	var xc: float = sx * (rf - 1.3)
	var col := ROCK_B.lightened(0.06)
	for i in nst:
		var ytop: float = minf(yb + (i + 1) * 0.4, yt)
		var hh: float = ytop - yb + (2.0 if yb < 0.5 else 0.0)
		b.box(Vector3(xc, ytop - hh * 0.5, n0 + (i + 0.5) * dn), Vector3(2.6, hh, dn + 0.02), col.darkened(0.04 * float(i % 2)))
	# dış kenar: alçak taş parmaklık (uçtan düşmesin)
	var ln: float = sqrt(run * run + (yt - yb) * (yt - yb))
	var ang: float = rad_to_deg(atan2(yt - yb, run))
	b.box(Vector3(sx * (rf - 2.75), (yb + yt) * 0.5 + 0.55, n0 + run * 0.5), Vector3(0.35, 0.7, ln), ROCK_A.darkened(0.08), 0.0, true, Vector3(ang, 0, 0))


## Seki kenarı korkuluğu: dikmeler + iki kat ahşap tırabzan; merdiven ağızlarında açık
static func _rail(b, sx: float, rf: float, yt: float, span: float, below: Array, here: Array) -> void:
	var gaps: Array = []
	for o: Array in below:   # alttan gelen merdivenin vardığı yer (merdiven tepesi: n1)
		gaps.append([float(o[1]) - 5.0, float(o[1]) + 1.0])
	var x: float = sx * (rf - 0.2)
	var q: float = -span
	var seg0: float = q
	while q <= span + 0.01:
		var blocked := false
		for g: Array in gaps:
			if q >= float(g[0]) and q <= float(g[1]):
				blocked = true
		if not blocked:
			b.box(Vector3(x, yt + 0.55, q), Vector3(0.18, 1.1, 0.18), WOOD, 0.0, false)
		var nq: float = q + 3.0
		var nb := false
		for g: Array in gaps:
			if nq >= float(g[0]) and nq <= float(g[1]):
				nb = true
		if blocked or nb or nq > span:
			if not blocked and q - seg0 > 0.5:
				b.box(Vector3(x, yt + 1.05, (seg0 + q) * 0.5), Vector3(0.14, 0.14, q - seg0), WOOD_D)
				b.box(Vector3(x, yt + 0.6, (seg0 + q) * 0.5), Vector3(0.1, 0.1, q - seg0), WOOD_D, 0.0, false)
			seg0 = nq
		q = nq


## Kaya evi: sekide arkadaki duvara yaslı, Tani ev setinden (toprak duvar, taş bastırmalı alçak çatı); önü vadiye bakar
const SHELF_TYPES := [5, 5, 0, 3, 6]   # kulübe, kulübe, toprak ev, tahıl ambarı, balıkçı (derinliği sekiye sığanlar)


static func _house(b, sx: float, rback: float, y: float, n: float, w: float, rng: RandomNumberGenerator) -> float:
	var TH = load("res://scripts/world/tani_b/houses.gd")
	TH.ensure()
	var ti: int = SHELF_TYPES[rng.randi() % SHELF_TYPES.size()]
	var tp: Dictionary = TH.templates[ti]
	if float(tp["d"]) > STEP - 1.6:
		ti = 5
		tp = TH.templates[ti]
	var d: float = float(tp["d"])
	var sector: int = rng.randi() % 5
	var pw: Array = TH.PAL_W[sector]
	var pr: Array = TH.PAL_R[sector]
	TH._placer(b).sadd(b.w(Vector3(sx * (rback - d * 0.5 - 0.2), y, n)), 90.0 * sx, (pw[rng.randi() % pw.size()] as Color).darkened(rng.randf_range(0.0, 0.06)), pr[rng.randi() % pr.size()], ti, int(tp["dti"]))
	return float(tp["w"])
