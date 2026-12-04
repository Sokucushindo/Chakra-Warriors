extends RefCounted
const MeshArr = preload("res://scripts/core/mesh_arr.gd")
## Tam yüz maskeleri (ref refs/kiyafet/anbu/Konoha_Anbu): kavisli kabuk, yuvarlak göz deliği, yüzeye oturan fırça boyası.
## Her maske kendi çizimi; boyalar kabuğun üstünde incelen şeritler (çubuk / kutu yok).

const STYLES := ["anbu_kedi", "anbu_kurt", "anbu_kus", "anbu_ayi", "anbu_tilki", "anbu_kaplan", "anbu_yilan", "anbu_maymun", "anbu_baykus", "anbu_kartal", "anbu_tavsan", "anbu_geyik", "anbu_kaplumbaga", "anbu_yarasa", "anbu_kurbaga", "anbu_ejder", "kitsune", "kitsune_festival", "tengu", "oni", "hannya", "okame", "kok_maskesi", "avci_maske", "kemik_maske", "suna_hannya", "suna_anbu", "kiri_anbu", "kumo_anbu", "kumo_anbu_kaptan", "iwa_anbu", "iwa_anbu_kaptan", "kusa_anbu", "ame_anbu", "oto_anbu", "taki_anbu", "yu_anbu", "shimo_anbu", "tani_anbu", "suna_anbu_sasori", "kiri_anbu_same", "kumo_anbu_kumo", "iwa_anbu_yama", "kusa_anbu_kamakiri", "kusa_anbu_hozuki", "ame_anbu_sansho", "ame_anbu_kasa", "oto_anbu_hebi", "oto_anbu_ju", "taki_anbu_kabuto", "taki_anbu_nami", "yu_anbu_tanuki", "yu_anbu_kappa", "shimo_anbu_usagi", "shimo_anbu_yuki", "tani_anbu_washi", "tani_anbu_tokage"]
const PB = preload("res://scripts/actors/mask_v2_b.gd")
const PO = preload("res://scripts/actors/mask_v2_obito.gd")   # Obito / Tobi maskeleri: gerçek göz delikli
## Maskenin kendi rengi (eşya rengi değil: boyalı ahşap / kemik maske boyanmaz)
const BASE := {"kitsune": Color(0.95, 0.94, 0.9), "kitsune_festival": Color(0.97, 0.95, 0.9), "tengu": Color(0.72, 0.1, 0.1), "oni": Color(0.68, 0.12, 0.1), "hannya": Color(0.86, 0.82, 0.68), "okame": Color(0.97, 0.94, 0.88), "kok_maskesi": Color(0.93, 0.92, 0.89), "avci_maske": Color(0.93, 0.93, 0.9), "kemik_maske": Color(0.86, 0.82, 0.7)}
const ANBU_WHITE := Color(0.93, 0.93, 0.92)
const INK := Color(0.09, 0.08, 0.1)
const RED := Color(0.66, 0.11, 0.14)
const PUR := Color(0.28, 0.19, 0.42)
const BLU := Color(0.2, 0.28, 0.55)
const GRN := Color(0.2, 0.42, 0.26)
const GLD := Color(0.86, 0.66, 0.22)
const PNK := Color(0.93, 0.62, 0.64)
static var _cache := {}


static func has(s) -> bool:
	return s in STYLES or s in PB.STYLES or s in PO.STYLES


class Mk:
	var fg: Color
	var mb := MB.new()
	var ears := []    # [açı (0 tepe), genişlik, boy, sivri]
	var bumps := []   # [x, y, sx, sy, yükseklik, simetrik]

	func _init(c: Color) -> void:
		fg = c

	func S(x: float, y: float) -> float:
		var u := x / 0.105
		var v := y / 0.14
		var z := 0.034 - 0.06 * u * u - 0.018 * v * v
		z += 0.009 * exp(-pow(x / 0.015, 2.0)) * exp(-pow((y + 0.018) / 0.036, 2.0))   # burun sırtı
		z += 0.0035 * exp(-pow((y - 0.04) / 0.014, 2.0))   # kaş kemeri
		for b in bumps:
			for s in ([-1.0, 1.0] if b[5] else [1.0]):
				z += float(b[4]) * exp(-pow((x - float(b[0]) * s) / float(b[2]), 2.0) - pow((y - float(b[1])) / float(b[3]), 2.0))
		return z

	func N(x: float, y: float) -> Vector3:
		var e := 0.002
		return Vector3(S(x - e, y) - S(x + e, y), S(x, y - e) - S(x, y + e), 2.0 * e).normalized()

	func P(q: Vector2, lift := 0.0) -> Vector3:
		return Vector3(q.x, q.y, S(q.x, q.y) + lift)

	func edge(t: float) -> Vector2:
		var s := sin(t)
		var c := cos(t)
		var o := Vector2(0.098 * s * (1.0 - 0.2 * smoothstep(0.0, 1.0, -c)), (0.118 if c > 0.0 else 0.132) * c)
		var ang := absf(wrapf(t, -PI, PI))
		var k := 1.0
		for e in ears:
			var d: float = absf(ang - float(e[0])) / float(e[1])
			k += float(e[2]) * (exp(-d * 1.6) if e[3] else exp(-d * d))
		return o * k

	func _v(p: Vector3, n: Vector3, c: Color) -> int:
		mb.verts.append(p)
		mb.normals.append(n)
		mb.colors.append(c)
		mb.uvs.append(Vector2.ZERO)
		return mb.verts.size() - 1

	func _tri(a: int, b: int, c: int) -> void:
		var p: Vector3 = mb.verts[a]
		if (mb.verts[b] - p).cross(mb.verts[c] - p).z > 0.0:
			var t := b
			b = c
			c = t
		mb.idx.append(a)
		mb.idx.append(b)
		mb.idx.append(c)

	func shell() -> void:
		var NA := 72
		var NR := 11
		var c0 := _v(P(Vector2.ZERO), N(0, 0), fg)
		var grid := []
		for j in range(1, NR + 1):
			var ro := []
			for i in NA:
				var q := edge(TAU * i / NA) * (float(j) / NR)
				ro.append(_v(P(q), N(q.x, q.y), fg))
			grid.append(ro)
		var back := []
		var line := []
		var ln := fg.darkened(0.5)
		for i in NA:
			var q := edge(TAU * i / NA)
			var p := P(q)
			back.append(_v(p + Vector3(-q.x * 0.04, -q.y * 0.04, -0.02), Vector3(q.x, q.y, 0.0).normalized(), fg.darkened(0.35)))
			line.append([_v(P(q * 0.972, 0.0009), Vector3.BACK, ln), _v(P(q * 1.004, 0.0009), Vector3.BACK, ln)])
		for i in NA:
			var i2 := (i + 1) % NA
			_tri(c0, grid[0][i], grid[0][i2])
			for j in NR - 1:
				_tri(grid[j][i], grid[j + 1][i], grid[j + 1][i2])
				_tri(grid[j][i], grid[j + 1][i2], grid[j][i2])
			_tri2(line[i][0], line[i][1], line[i2][1], line[i2][0])
			var a: int = grid[NR - 1][i]
			var b: int = grid[NR - 1][i2]
			var pa: Vector3 = mb.verts[a]
			var pb: Vector3 = mb.verts[b]
			var o := (pa + pb) * 0.5
			var ba: int = back[i]
			var bb: int = back[i2]
			# kalınlık şeridi: dışa bakan yön
			var nn := Vector3(o.x, o.y, 0.0)
			var cr := (pb - pa).cross(mb.verts[bb] - pa)
			if cr.dot(nn) > 0.0:
				mb.idx.append_array([a, bb, b, a, ba, bb])
			else:
				mb.idx.append_array([a, b, bb, a, bb, ba])

	func _tri2(a: int, b: int, c: int, d: int) -> void:
		_tri(a, b, c)
		_tri(a, c, d)

	static func _cr(p: Array, sub: int) -> Array:
		var out := []
		for i in p.size() - 1:
			var p0: Vector2 = p[maxi(i - 1, 0)]
			var p1: Vector2 = p[i]
			var p2: Vector2 = p[i + 1]
			var p3: Vector2 = p[mini(i + 2, p.size() - 1)]
			for k in sub:
				var t := float(k) / sub
				out.append(0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
		out.append(p[p.size() - 1])
		return out

	## Fırça darbesi: uçlara doğru incelir (taper 0 = düz çizgi)
	func st(pts: Array, w: float, col: Color, sym := true, taper := 1.0) -> void:
		var q := _cr(pts, 6)
		var n := q.size()
		for s in ([-1.0, 1.0] if sym else [1.0]):
			var pa := -1
			var pb := -1
			for k in n:
				var t := float(k) / (n - 1)
				var d: Vector2 = q[mini(k + 1, n - 1)] - q[maxi(k - 1, 0)]
				var nr := Vector2(-d.y, d.x).normalized()
				var ww := maxf(0.0005, w * 0.5 * lerpf(1.0, pow(sin(PI * t), 0.6), taper))
				var c: Vector2 = q[k]
				var l: Vector2 = c + nr * ww
				var r: Vector2 = c - nr * ww
				l.x *= s
				r.x *= s
				var a := _v(P(l, 0.0014), N(l.x, l.y), col)
				var b := _v(P(r, 0.0014), N(r.x, r.y), col)
				if pa >= 0:
					_tri2(pa, pb, b, a)
				pa = a
				pb = b

	func dot(x: float, y: float, rx: float, ry: float, col: Color, sym := true, rot := 0.0, lift := 0.0016) -> void:
		for s in ([-1.0, 1.0] if sym else [1.0]):
			var f = func(a: float, k: float) -> Vector2:
				var o := Vector2(cos(a) * rx * k, sin(a) * ry * k).rotated(rot * s)
				return Vector2(x * s, y) + o
			var c := _v(P(f.call(0.0, 0.0), lift), N(x * s, y), col)
			var rings := []
			for r in 3:
				var ro := []
				for i in 18:
					var q: Vector2 = f.call(TAU * i / 18.0, float(r + 1) / 3.0)
					ro.append(_v(P(q, lift), N(q.x, q.y), col))
				rings.append(ro)
			for i in 18:
				var i2 := (i + 1) % 18
				_tri(c, rings[0][i], rings[0][i2])
				for r in 2:
					_tri2(rings[r][i], rings[r + 1][i], rings[r + 1][i2], rings[r][i2])

	## Dış bükey dolgu
	func poly(pts: Array, col: Color, sym := true, lift := 0.0012) -> void:
		var cn := Vector2.ZERO
		for p in pts:
			cn += p
		cn /= pts.size()
		var ed := []
		for i in pts.size():
			for k in 4:
				ed.append((pts[i] as Vector2).lerp(pts[(i + 1) % pts.size()], k / 4.0))
		for s in ([-1.0, 1.0] if sym else [1.0]):
			var m := Vector2(s, 1.0)
			var c := _v(P(cn * m, lift), N(cn.x * s, cn.y), col)
			var rings := []
			for r in 3:
				var ro := []
				for e in ed:
					var q: Vector2 = cn.lerp(e, float(r + 1) / 3.0) * m
					ro.append(_v(P(q, lift), N(q.x, q.y), col))
				rings.append(ro)
			var ne := ed.size()
			for i in ne:
				var i2 := (i + 1) % ne
				_tri(c, rings[0][i], rings[0][i2])
				for r in 2:
					_tri2(rings[r][i], rings[r + 1][i], rings[r + 1][i2], rings[r][i2])

	func eyes(y := 0.02, x := 0.036, r := 0.0135) -> void:
		dot(x, y, r * 1.14, r * 1.14, fg.darkened(0.42), true, 0.0, 0.0008)
		dot(x, y, r, r, Color(0.02, 0.02, 0.03))

	func nose(col := INK) -> void:
		st([Vector2(0, -0.022), Vector2(0, -0.038)], 0.0028, col, false, 0.3)
		st([Vector2(0, -0.038), Vector2(0.005, -0.033), Vector2(0.011, -0.033)], 0.0026, col)

	func frown(y := -0.068, col := INK) -> void:
		st([Vector2(0, y + 0.012), Vector2(0.018, y + 0.008), Vector2(0.038, y - 0.005)], 0.0034, col)

	## Kıvrık boynuz: kübik eğri omurga boyunca incelen yassı tüp (iki yana simetrik). Kökü kalın, uç sivri; renk köke doğru koyulaşır
	func horn_curve(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, r0: float, col: Color, flat := 0.72, ns := 18, na := 12) -> void:
		for s in [-1.0, 1.0]:
			var m := Vector3(s, 1.0, 1.0)
			var sp := []
			for i in ns + 1:
				var u := float(i) / ns
				var w := 1.0 - u
				sp.append((p0 * w * w * w + p1 * 3.0 * w * w * u + p2 * 3.0 * w * u * u + p3 * u * u * u) * m)
			var base := mb.verts.size()
			for i in ns + 1:
				var u := float(i) / ns
				var tg: Vector3 = ((sp[mini(i + 1, ns)] as Vector3) - (sp[maxi(i - 1, 0)] as Vector3)).normalized()
				var bx: Vector3 = tg.cross(Vector3.BACK).normalized()
				if bx.length_squared() < 0.5:
					bx = Vector3.RIGHT
				var by: Vector3 = bx.cross(tg).normalized()
				var r: float = r0 * pow(1.0 - u, 0.7) + 0.003
				var cc: Color = col.lightened(0.12 * u).darkened(0.18 * (1.0 - u) * (1.0 - u))
				for k in na:
					var a := TAU * k / na
					var nn: Vector3 = (bx * cos(a) + by * sin(a) * flat).normalized()
					var q: Vector3 = (sp[i] as Vector3) + bx * cos(a) * r + by * sin(a) * r * flat
					mb.verts.append(q)
					mb.normals.append(nn)
					mb.colors.append(cc.lightened(0.1 * maxf(0.0, nn.dot(Vector3(0.0, 0.5, 0.85).normalized()))))
					mb.uvs.append(Vector2.ZERO)
			for i in ns:
				for k in na:
					var k2 := (k + 1) % na
					var a0 := base + i * na + k
					var a1 := base + i * na + k2
					var b0 := a0 + na
					var b1 := a1 + na
					for tr in [[a0, b0, a1], [a1, b0, b1]]:
						var v0: Vector3 = mb.verts[tr[0]]
						var cr: Vector3 = (mb.verts[tr[1]] - v0).cross(mb.verts[tr[2]] - v0)
						if cr.dot(mb.normals[tr[0]] + mb.normals[tr[1]] + mb.normals[tr[2]]) < 0.0:
							mb.idx.append_array([tr[0], tr[2], tr[1]])
						else:
							mb.idx.append_array([tr[0], tr[1], tr[2]])

	func horn(x: float, y: float, z: float, w: float, h: float, tilt: float, col: Color, seg := 8, fwd := 0.0) -> void:
		for s in [-1.0, 1.0]:
			mb.add("cone", Vector3(x * s, y, z), Vector3(w, h, w * 0.8), col, Vector3(fwd, 0, -tilt * s), seg)


static func _design(k: Mk, s: String) -> void:
	var V = func(x: float, y: float) -> Vector2: return Vector2(x, y)
	match s:
		"anbu_kedi":
			k.ears = [[0.72, 0.13, 0.3, true]]
			k.shell()
			k.poly([V.call(-0.052, 0.112), V.call(0.052, 0.112), V.call(0.0, 0.03)], PUR, false)
			k.st([V.call(0.098, 0.0), V.call(0.078, -0.03), V.call(0.074, -0.075)], 0.017, PUR)
			k.dot(0.082, 0.112, 0.012, 0.016, PUR, true, -0.6)
			k.eyes()
			k.nose()
			k.frown()
		"anbu_kurt":
			k.ears = [[0.56, 0.1, 0.5, true]]
			k.bumps = [[0.0, -0.06, 0.03, 0.05, 0.018, false]]
			k.shell()
			k.dot(0.074, 0.138, 0.011, 0.024, BLU, true, -0.42)
			for i in 3:
				k.st([V.call(0.05 + i * 0.012, 0.062 - i * 0.012), V.call(0.078 + i * 0.008, 0.05 - i * 0.014)], 0.005, BLU)
			k.st([V.call(0.012, 0.044), V.call(0.03, 0.04), V.call(0.058, 0.03)], 0.0055, INK)
			k.eyes(0.016, 0.04, 0.012)
			k.dot(0.0, -0.047, 0.012, 0.008, INK, false)
			k.st([V.call(0, -0.054), V.call(0, -0.074)], 0.0028, INK, false, 0.2)
			k.st([V.call(0, -0.074), V.call(0.018, -0.083), V.call(0.038, -0.07)], 0.0034, INK)
			k.st([V.call(0.02, -0.082), V.call(0.024, -0.097)], 0.004, INK)
		"anbu_kus":
			k.bumps = [[0.0, -0.045, 0.02, 0.06, 0.03, false]]
			k.shell()
			k.poly([V.call(-0.046, 0.108), V.call(0.0, 0.118), V.call(0.046, 0.108), V.call(0.0, 0.03)], RED, false)
			for i in 5:
				var t := i / 4.0
				var p: Vector2 = V.call(0.06, 0.085).lerp(V.call(0.024, 0.04), t)
				k.st([p + V.call(-0.006, -0.005), p + V.call(0.006, 0.005)], 0.0026, INK, true, 0.2)
			for i in 3:
				k.st([V.call(0.066, 0.012 - i * 0.012), V.call(0.088, 0.018 - i * 0.012)], 0.0034, INK)
			k.eyes(0.015, 0.036, 0.0125)
			k.st([V.call(0.0, 0.0), V.call(0.012, -0.05), V.call(0.0, -0.118)], 0.003, INK)
			k.st([V.call(0.0, -0.03), V.call(0.0, -0.1)], 0.0025, INK, false)
		"anbu_ayi":
			k.ears = [[0.74, 0.17, 0.2, false]]
			k.shell()
			k.dot(0.094, 0.112, 0.012, 0.012, k.fg.darkened(0.3))
			k.eyes(0.03, 0.033, 0.0145)
			for i in 3:
				var y := -0.002 - i * 0.02
				k.st([V.call(0.056 + i * 0.004, y), V.call(0.074 + i * 0.002, y + 0.003), V.call(0.094, y + 0.012)], 0.006, RED)
			k.st([V.call(0, -0.024), V.call(0, -0.042)], 0.003, INK, false, 0.2)
			k.st([V.call(0, -0.042), V.call(0.01, -0.038), V.call(0.018, -0.031)], 0.0028, INK)
			k.st([V.call(0, -0.052), V.call(0.024, -0.06), V.call(0.048, -0.074)], 0.0038, INK)
		"anbu_tilki":
			k.ears = [[0.92, 0.1, 0.17, true]]
			k.shell()
			k.st([V.call(0.0, 0.114), V.call(0.002, 0.08), V.call(0.0, 0.044)], 0.017, RED, false)
			k.st([V.call(0.03, 0.11), V.call(0.024, 0.09), V.call(0.012, 0.066)], 0.01, RED)
			k.st([V.call(0.03, 0.044), V.call(0.054, 0.05), V.call(0.066, 0.026)], 0.006, RED)
			k.eyes(0.018, 0.036, 0.0125)
			k.dot(0.0, -0.03, 0.0034, 0.0026, INK, false)
			k.st([V.call(0.0, -0.058), V.call(0.024, -0.054), V.call(0.05, -0.066), V.call(0.068, -0.05)], 0.0075, RED)
			for i in 3:
				k.st([V.call(0.008 + i * 0.016, -0.09), V.call(0.006 + i * 0.015, -0.116 + i * 0.006)], 0.006, RED)
		"anbu_kaplan":
			k.ears = [[0.76, 0.14, 0.17, false]]
			k.bumps = [[0.0, -0.05, 0.04, 0.03, 0.01, false]]
			k.shell()
			k.st([V.call(0, 0.112), V.call(0, 0.086)], 0.009, INK, false)
			for i in 3:
				k.st([V.call(0.008, 0.09 - i * 0.014), V.call(0.026, 0.084 - i * 0.012), V.call(0.042 - i * 0.004, 0.09 - i * 0.02)], 0.0065, INK)
			for i in 3:
				k.st([V.call(0.094, 0.004 - i * 0.02), V.call(0.072, -0.004 - i * 0.02), V.call(0.054, -0.002 - i * 0.021)], 0.0085, INK)
			k.eyes(0.022, 0.037, 0.0125)
			k.nose(Color(0.74, 0.3, 0.18))
			k.st([V.call(0, -0.05), V.call(0.018, -0.066), V.call(0.042, -0.058)], 0.0036, INK)
		"anbu_yilan":
			k.ears = []
			k.shell()
			k.st([V.call(0.0, 0.11), V.call(0.03, 0.075), V.call(-0.024, 0.058), V.call(0.0, 0.036)], 0.0075, GRN, false)
			k.st([V.call(0.03, -0.004), V.call(0.044, 0.018), V.call(0.068, 0.03)], 0.0115, Color(0.03, 0.03, 0.04), true, 0.75)
			k.st([V.call(0.076, 0.012), V.call(0.08, -0.04), V.call(0.056, -0.09)], 0.008, PUR)
			k.dot(0.006, -0.026, 0.0018, 0.003, INK)
			k.st([V.call(0, -0.062), V.call(0.024, -0.058), V.call(0.04, -0.048)], 0.003, INK)
			k.st([V.call(0, -0.062), V.call(0, -0.082)], 0.0024, RED, false, 0.1)
			k.st([V.call(0, -0.082), V.call(0.007, -0.094)], 0.0022, RED)
		"anbu_maymun":
			k.ears = [[1.45, 0.17, 0.17, false]]
			k.shell()
			k.st([V.call(0.0, 0.052), V.call(0.038, 0.076), V.call(0.074, 0.044), V.call(0.074, -0.01), V.call(0.044, -0.05), V.call(0.056, -0.09), V.call(0.0, -0.112)], 0.0052, RED, true, 0.3)
			k.eyes(0.022, 0.033, 0.013)
			k.dot(0.006, -0.024, 0.0026, 0.0032, INK)
			k.st([V.call(0, -0.07), V.call(0.024, -0.064), V.call(0.042, -0.07)], 0.0042, INK)
			k.dot(0.06, -0.034, 0.012, 0.008, RED, true, 0.2)
		"anbu_baykus":
			k.ears = [[0.58, 0.1, 0.24, true]]
			k.bumps = [[0.0, -0.016, 0.012, 0.024, 0.012, false]]
			k.shell()
			k.dot(0.04, 0.024, 0.034, 0.034, Color(0.6, 0.44, 0.2), true, 0.0, 0.001)
			k.dot(0.04, 0.024, 0.028, 0.028, k.fg, true, 0.0, 0.0013)
			for i in 12:
				var a := TAU * i / 12.0
				k.st([V.call(0.04 + cos(a) * 0.019, 0.024 + sin(a) * 0.019), V.call(0.04 + cos(a) * 0.027, 0.024 + sin(a) * 0.027)], 0.0024, Color(0.45, 0.32, 0.15), true, 0.2)
			k.eyes(0.024, 0.04, 0.0145)
			k.poly([V.call(-0.011, 0.0), V.call(0.011, 0.0), V.call(0.0, -0.038)], GLD, false, 0.002)
			for i in 3:
				for j in 3 - i:
					k.st([V.call(0.016 + j * 0.022 + i * 0.011, -0.058 - i * 0.017), V.call(0.021 + j * 0.022 + i * 0.011, -0.065 - i * 0.017), V.call(0.026 + j * 0.022 + i * 0.011, -0.058 - i * 0.017)], 0.0026, Color(0.45, 0.32, 0.15))
		"anbu_kartal":
			k.bumps = [[0.0, -0.022, 0.016, 0.032, 0.026, false]]
			k.shell()
			k.st([V.call(0.014, 0.05), V.call(0.05, 0.05), V.call(0.088, 0.066)], 0.012, INK, true, 0.8)
			k.eyes(0.022, 0.04, 0.0115)
			k.poly([V.call(-0.016, 0.016), V.call(0.016, 0.016), V.call(0.01, -0.03), V.call(0.0, -0.066), V.call(-0.01, -0.03)], GLD, false, 0.003)
			k.st([V.call(-0.014, -0.016), V.call(0.0, -0.022), V.call(0.014, -0.016)], 0.0022, Color(0.5, 0.33, 0.1), false, 0.1)
			for i in 4:
				k.st([V.call(0.05 + i * 0.008, -0.03 - i * 0.015), V.call(0.08 - i * 0.006, -0.018 - i * 0.022)], 0.005, INK)
		"anbu_tavsan":
			k.ears = [[0.3, 0.075, 0.95, false]]
			k.shell()
			k.dot(0.05, 0.176, 0.009, 0.042, PNK, true, -0.26)
			k.eyes(0.022, 0.037, 0.0125)
			k.dot(0.0, -0.026, 0.0065, 0.0046, PNK, false)
			k.st([V.call(0, -0.032), V.call(0, -0.05)], 0.0026, INK, false, 0.1)
			k.st([V.call(0, -0.05), V.call(0.012, -0.057), V.call(0.024, -0.048)], 0.0028, INK)
			k.poly([V.call(0.001, -0.056), V.call(0.012, -0.058), V.call(0.011, -0.074), V.call(0.002, -0.074)], Color(0.96, 0.95, 0.92))
			for i in 2:
				k.st([V.call(0.058, -0.03 - i * 0.012), V.call(0.086, -0.024 - i * 0.016)], 0.0026, INK)
		"anbu_geyik":
			k.ears = [[1.15, 0.13, 0.22, true]]
			k.bumps = [[0.0, -0.06, 0.028, 0.04, 0.012, false]]
			k.shell()
			var br := Color(0.45, 0.3, 0.17)
			for t in [[0.04, 0.09, 0.075, 0.2], [0.058, 0.145, 0.03, 0.17], [0.064, 0.16, 0.1, 0.205]]:
				for s2 in [-1.0, 1.0]:
					_bar(k.mb, Vector3(float(t[0]) * s2, float(t[1]), 0.0), Vector3(float(t[2]) * s2, float(t[3]), -0.006), 0.0085, br)
			for p in [[0.058, 0.066], [0.074, 0.044], [0.06, -0.016], [0.078, -0.04], [0.05, -0.05]]:
				k.dot(float(p[0]), float(p[1]), 0.005, 0.005, Color(0.72, 0.46, 0.24))
			k.eyes(0.024, 0.038, 0.0125)
			k.dot(0.0, -0.07, 0.0095, 0.0062, INK, false)
			k.st([V.call(0, -0.076), V.call(0, -0.094)], 0.0024, INK, false, 0.1)
		"anbu_kaplumbaga":
			k.shell()
			var hexa = func(c: Vector2, r: float) -> void:
				var pts := []
				for i in 7:
					var a := PI / 6.0 + TAU * i / 6.0
					pts.append(c + Vector2(cos(a), sin(a)) * r)
				k.st(pts, 0.0034, GRN, false, 0.0)
			hexa.call(V.call(0.0, 0.086), 0.019)
			for s2 in [-1.0, 1.0]:
				hexa.call(V.call(0.034 * s2, 0.066), 0.019)
				hexa.call(V.call(0.068 * s2, 0.046), 0.016)
			k.eyes(0.012, 0.036, 0.0115)
			k.dot(0.005, -0.03, 0.002, 0.0026, INK)
			k.st([V.call(0, -0.056), V.call(0.024, -0.062), V.call(0.052, -0.052)], 0.0045, GRN)
		"anbu_yarasa":
			k.ears = [[0.62, 0.12, 0.62, true]]
			k.shell()
			k.dot(0.082, 0.138, 0.016, 0.036, INK, true, -0.48)
			k.st([V.call(0.0, 0.08), V.call(0.032, 0.05), V.call(0.074, 0.058)], 0.008, INK)
			k.eyes(0.018, 0.038, 0.0125)
			k.poly([V.call(-0.01, -0.02), V.call(0.01, -0.02), V.call(0.0, -0.036)], INK, false)
			k.st([V.call(0.0, -0.058), V.call(0.024, -0.05), V.call(0.05, -0.06)], 0.0036, INK)
			k.poly([V.call(0.02, -0.056), V.call(0.033, -0.056), V.call(0.027, -0.084)], RED)
		"anbu_kurbaga":
			k.ears = [[0.56, 0.17, 0.22, false]]
			k.shell()
			k.dot(0.058, 0.094, 0.025, 0.025, GRN, true, 0.0, 0.001)
			k.dot(0.058, 0.094, 0.018, 0.018, k.fg, true, 0.0, 0.0014)
			k.dot(0.058, 0.094, 0.009, 0.009, INK)
			k.eyes(0.014, 0.036, 0.0115)
			k.dot(0.008, -0.024, 0.0024, 0.002, INK)
			k.st([V.call(0.0, -0.06), V.call(0.04, -0.062), V.call(0.082, -0.03)], 0.0065, GRN, true, 0.5)
			for p in [[0.05, -0.012], [0.066, 0.006], [0.073, -0.022]]:
				k.dot(float(p[0]), float(p[1]), 0.0046, 0.0046, GRN)
		"anbu_ejder":
			k.ears = [[0.98, 0.12, 0.16, true]]
			k.bumps = [[0.0, -0.05, 0.036, 0.03, 0.016, false], [0.038, 0.05, 0.024, 0.01, 0.007, true]]
			k.shell()
			k.horn(0.056, 0.14, -0.006, 0.026, 0.1, 24.0, GLD, 8, -16.0)
			k.st([V.call(0.012, 0.052), V.call(0.044, 0.05), V.call(0.08, 0.07)], 0.0075, RED)
			k.eyes(0.02, 0.04, 0.0115)
			for i in 4:
				var y := 0.102 - i * 0.012
				k.st([V.call(0.0, y), V.call(0.009, y - 0.008), V.call(0.018, y)], 0.0028, RED)
			k.dot(0.011, -0.04, 0.0036, 0.0028, INK)
			k.st([V.call(0.0, -0.068), V.call(0.038, -0.074), V.call(0.074, -0.044)], 0.0045, INK)
			for i in 4:
				k.poly([V.call(0.008 + i * 0.016, -0.069 - (0.002 if i < 2 else -0.002)), V.call(0.021 + i * 0.016, -0.069 + i * 0.001), V.call(0.0145 + i * 0.016, -0.086 + i * 0.002)], Color(0.97, 0.96, 0.9))
			k.st([V.call(0.05, -0.012), V.call(0.076, -0.016), V.call(0.094, -0.002)], 0.0055, RED)
		"kitsune", "kitsune_festival":
			var fes := s == "kitsune_festival"
			k.ears = [[0.64, 0.12, 0.42, true]]
			k.bumps = [[0.0, -0.066, 0.024, 0.04, 0.022, false]]
			k.shell()
			k.dot(0.07, 0.126, 0.012, 0.03, RED, true, -0.46)
			k.st([V.call(0.012, 0.03), V.call(0.04, 0.02), V.call(0.07, 0.044)], 0.0092, Color(0.04, 0.03, 0.04), true, 0.7)
			k.st([V.call(0.014, 0.05), V.call(0.044, 0.046), V.call(0.08, 0.072)], 0.0062, RED)
			k.dot(0.0, 0.076, 0.009, 0.015, RED, false)
			if fes:
				k.dot(0.0, 0.076, 0.004, 0.008, GLD, false, 0.0, 0.0022)
				for p in [[0.052, 0.086], [0.03, 0.098]]:
					k.dot(float(p[0]), float(p[1]), 0.0056, 0.0056, GLD)
			for i in 3:
				k.st([V.call(0.05, -0.022 - i * 0.012), V.call(0.08 + i * 0.002, -0.014 - i * 0.017)], 0.0038, RED if fes else INK)
			k.dot(0.0, -0.092, 0.0062, 0.0042, INK, false)
			k.st([V.call(0, -0.097), V.call(0.016, -0.106), V.call(0.038, -0.082)], 0.004, RED)
		"tengu":
			k.bumps = [[0.03, 0.044, 0.03, 0.012, 0.012, true], [0.04, -0.04, 0.026, 0.024, 0.008, true]]
			k.shell()
			var dk := k.fg.darkened(0.34)
			k.st([V.call(0.008, 0.038), V.call(0.04, 0.058), V.call(0.082, 0.05)], 0.018, Color(0.96, 0.95, 0.92), true, 0.75)
			k.dot(0.04, 0.02, 0.0165, 0.0105, Color(0.97, 0.94, 0.8), true, -0.14)
			k.dot(0.04, 0.02, 0.0072, 0.0072, INK)
			k.st([V.call(0.018, -0.044), V.call(0.052, -0.054), V.call(0.08, -0.03)], 0.006, dk)
			k.st([V.call(0.02, -0.074), V.call(0.0, -0.066)], 0.0048, INK)
			k.mb.add_mesh(_nose_cone(k.fg))
			for i in 7:
				var t := i / 6.0
				k.st([V.call(0.012 + t * 0.03, -0.108 + t * 0.016), V.call(0.018 + t * 0.03, -0.14 + t * 0.03)], 0.0065, Color(0.96, 0.95, 0.92))
		"oni":
			k.bumps = [[0.038, 0.05, 0.034, 0.013, 0.018, true], [0.05, -0.046, 0.03, 0.022, 0.012, true]]
			k.shell()
			k.horn(0.056, 0.134, -0.006, 0.034, 0.095, 15.0, Color(0.92, 0.88, 0.74), 8, -12.0)
			k.st([V.call(0.006, 0.03), V.call(0.044, 0.062), V.call(0.088, 0.056)], 0.015, INK, true, 0.55)
			k.dot(0.042, 0.022, 0.0175, 0.0115, GLD, true, 0.18)
			k.dot(0.042, 0.022, 0.0058, 0.0058, INK)
			k.dot(0.011, -0.03, 0.0064, 0.0048, k.fg.darkened(0.55))
			k.poly([V.call(-0.05, -0.058), V.call(0.05, -0.058), V.call(0.04, -0.092), V.call(-0.04, -0.092)], Color(0.1, 0.03, 0.04), false)
			for i in 3:
				k.poly([V.call(0.004 + i * 0.015, -0.058), V.call(0.016 + i * 0.015, -0.058), V.call(0.01 + i * 0.015, -0.069)], Color(0.97, 0.95, 0.88), true, 0.002)
			k.poly([V.call(0.03, -0.092), V.call(0.043, -0.09), V.call(0.042, -0.058)], Color(0.97, 0.95, 0.88), true, 0.002)
		"hannya":
			k.ears = [[1.42, 0.11, 0.2, true]]
			k.bumps = [[0.036, 0.052, 0.03, 0.016, 0.02, true], [0.05, -0.05, 0.028, 0.024, 0.016, true]]
			k.shell()
			k.horn(0.05, 0.13, -0.008, 0.032, 0.125, 11.0, GLD, 8, -10.0)
			k.st([V.call(0.008, 0.024), V.call(0.03, 0.064), V.call(0.08, 0.078)], 0.0078, INK)
			k.dot(0.043, 0.022, 0.0185, 0.0085, GLD, true, 0.34)
			k.dot(0.044, 0.022, 0.0056, 0.0056, INK)
			k.st([V.call(0.012, 0.0), V.call(0.024, -0.02), V.call(0.012, -0.038)], 0.0034, INK.lightened(0.15))
			k.poly([V.call(-0.07, -0.05), V.call(-0.03, -0.056), V.call(0.03, -0.056), V.call(0.07, -0.05), V.call(0.044, -0.104), V.call(-0.044, -0.104)], Color(0.32, 0.03, 0.05), false)
			for i in 4:
				k.poly([V.call(0.003 + i * 0.015, -0.055 + i * 0.0003), V.call(0.0155 + i * 0.015, -0.054), V.call(0.009 + i * 0.015, -0.068)], GLD.lightened(0.45), true, 0.002)
			k.poly([V.call(0.04, -0.1), V.call(0.051, -0.09), V.call(0.052, -0.06)], GLD.lightened(0.45), true, 0.002)
		"okame":
			k.bumps = [[0.055, -0.03, 0.04, 0.034, 0.024, true], [0.0, 0.07, 0.06, 0.03, 0.006, false]]
			k.shell()
			k.dot(0.058, -0.026, 0.021, 0.0165, PNK)
			k.st([V.call(0.018, 0.0225), V.call(0.038, 0.03), V.call(0.058, 0.0205)], 0.0042, INK, true, 0.4)
			k.dot(0.026, 0.078, 0.009, 0.0062, INK, true, 0.1)
			k.dot(0.0, -0.026, 0.0034, 0.0026, INK.lightened(0.2), false)
			k.dot(0.0, -0.066, 0.0105, 0.0046, RED, false)
			k.dot(0.0, -0.0645, 0.0044, 0.0022, Color(0.32, 0.05, 0.08), false, 0.0, 0.0024)
		"kok_maskesi":
			k.shell()
			k.st([V.call(0.0, 0.106), V.call(0.0, 0.05)], 0.0052, INK, false, 0.3)
			for i in 3:
				var y := 0.092 - i * 0.016
				k.st([V.call(0.0, y), V.call(0.018 + i * 0.006, y - 0.012), V.call(0.03 + i * 0.012, y - 0.008)], 0.0038, INK)
			k.st([V.call(0.03, -0.012), V.call(0.042, -0.05), V.call(0.03, -0.094)], 0.0048, RED)
			k.eyes(0.02, 0.035, 0.0118)
			k.st([V.call(0.008, -0.075), V.call(0.0, -0.077)], 0.003, INK)
		"avci_maske":
			k.shell()
			for i in 2:
				k.st([V.call(-0.016 + i * 0.012, 0.094 + i * 0.012 - 0.012), V.call(0.0 + i * 0.012, 0.102 + i * 0.012 - 0.012), V.call(0.014 + i * 0.012, 0.09 + i * 0.012 - 0.012)], 0.0036, INK, false, 0.2)
			k.st([V.call(0.02, 0.018), V.call(0.038, 0.024), V.call(0.058, 0.014)], 0.0085, Color(0.02, 0.02, 0.03), true, 0.65)
			k.st([V.call(-0.05, -0.05), V.call(-0.026, -0.044), V.call(0.0, -0.05), V.call(0.026, -0.044), V.call(0.05, -0.05)], 0.0042, BLU, false, 0.4)
			k.st([V.call(-0.036, -0.068), V.call(-0.012, -0.062), V.call(0.012, -0.068), V.call(0.036, -0.062)], 0.0034, BLU, false, 0.4)
		"suna_hannya":   # Suna ANBU kaptanı (ref refs/kiyafet/suna_anbu/Suna_Assassin_Captain): beyaz yüz, şakaklardan yukarı kıvrılan bordo boynuzlar, çatık kaş, sırıtan ağız
			var hm := Color(0.33, 0.13, 0.11)
			k.bumps = [[0.036, 0.05, 0.034, 0.014, 0.018, true], [0.05, -0.045, 0.03, 0.022, 0.012, true]]
			k.shell()
			# şakaktan çıkıp dışa, sonra yukarı ve içe kıvrılan tek parça hilal boynuz (ref: kalın kök, sivri uç, başın tepe hizasında biter)
			k.horn_curve(Vector3(0.068, 0.072, -0.004), Vector3(0.132, 0.095, -0.016), Vector3(0.142, 0.17, -0.048), Vector3(0.1, 0.205, -0.07), 0.04, hm, 0.5)   # kök maskenin üst köşesine gömülü, başa sarılarak kıvrılır
			k.st([V.call(0.008, 0.03), V.call(0.03, 0.05), V.call(0.074, 0.064)], 0.0072, INK)
			k.dot(0.042, 0.021, 0.019, 0.0095, Color(0.62, 0.58, 0.46), true, 0.32)
			k.dot(0.043, 0.021, 0.0062, 0.0062, INK)
			k.st([V.call(0.012, -0.004), V.call(0.02, -0.022), V.call(0.011, -0.036)], 0.0032, INK.lightened(0.2))
			k.poly([V.call(-0.066, -0.052), V.call(-0.03, -0.06), V.call(0.03, -0.06), V.call(0.066, -0.052), V.call(0.04, -0.1), V.call(-0.04, -0.1)], Color(0.3, 0.05, 0.07), false)
			for i in 4:
				k.poly([V.call(0.003 + i * 0.014, -0.059), V.call(0.0145 + i * 0.014, -0.058), V.call(0.009 + i * 0.014, -0.071)], Color(0.96, 0.95, 0.9), true, 0.002)
				k.poly([V.call(0.004 + i * 0.012, -0.098), V.call(0.0135 + i * 0.012, -0.097), V.call(0.009 + i * 0.012, -0.086)], Color(0.96, 0.95, 0.9), true, 0.002)
			k.st([V.call(0.02, 0.09), V.call(0.0, 0.098), V.call(-0.02, 0.09)], 0.004, hm, false)
		"suna_anbu":   # Suna ANBU (kullanıcının sunaanbu.png): beyaz yüz, çekik dar göz yarıkları, alında kum rengi üç çizgi, yanakta bordo iz
			k.bumps = [[0.04, 0.04, 0.03, 0.012, 0.01, true]]
			k.shell()
			k.poly([V.call(0.018, 0.03), V.call(0.064, 0.036), V.call(0.058, 0.016), V.call(0.022, 0.018)], Color(0.03, 0.03, 0.04))
			k.st([V.call(0.014, 0.044), V.call(0.04, 0.054), V.call(0.07, 0.05)], 0.004, INK)
			for xx in [-0.016, 0.0, 0.016]:
				k.st([V.call(xx, 0.118), V.call(xx * 0.8, 0.07)], 0.0046, Color(0.72, 0.56, 0.32), false, 0.3)
			k.st([V.call(0.066, -0.006), V.call(0.06, -0.04)], 0.0062, Color(0.5, 0.14, 0.15), true, 0.4)
			k.nose(INK.lightened(0.25))
			k.st([V.call(0.0, -0.07), V.call(0.026, -0.068)], 0.003, INK)
		"kiri_anbu":   # Kiri ANBU (ref refs/kiyafet/anbu/Kirigakure_Anbu.png): uzun beyaz yüz, kavisli ince göz yarıkları, alında iki sıra kısa çizgi, alt yarıyı örten öne çıkık siyah gaga
			k.ears = [[0.0, 0.5, 0.12, false], [PI, 0.45, 0.1, false]]
			k.bumps = [[0.0, -0.062, 0.05, 0.045, 0.03, false], [0.0, -0.035, 0.018, 0.03, 0.01, false]]
			k.shell()
			k.st([V.call(0.016, 0.026), V.call(0.038, 0.036), V.call(0.064, 0.024)], 0.0042, INK, true, 0.6)
			for r in 2:
				for c in 2:
					var xx: float = 0.008 + c * 0.018 + r * 0.007
					var yy: float = 0.098 - r * 0.013
					k.st([V.call(xx, yy), V.call(xx + 0.011, yy + 0.002)], 0.0038, INK, false, 0.2)
			k.poly([V.call(0.0, -0.008), V.call(0.026, -0.034), V.call(0.06, -0.074), V.call(0.052, -0.112), V.call(0.022, -0.136), V.call(-0.022, -0.136), V.call(-0.052, -0.112), V.call(-0.06, -0.074), V.call(-0.026, -0.034)], Color(0.07, 0.07, 0.08), false, 0.0032)
		"kumo_anbu", "kumo_anbu_kaptan":   # Kumo ANBU (Raiun Butai, kanon görsel yok: köy simgesi bulut + şimşek): beyaz yüz, alnın ortasında siyah bulut kıvrımı, gözlerin üstünden yanağa inen sarı zikzak şimşek, dar yatay göz yarığı, ince ağız çizgisi; kaptanda alından iki kısa boynuz
			var yl := Color(0.92, 0.74, 0.16)
			k.bumps = [[0.0, 0.085, 0.03, 0.02, 0.006, false]]
			k.shell()
			if s == "kumo_anbu_kaptan":
				k.horn(0.03, 0.118, -0.004, 0.018, 0.05, 18.0, yl, 8, -6.0)
			k.st([V.call(-0.018, 0.08), V.call(-0.02, 0.095), V.call(-0.006, 0.104), V.call(0.006, 0.096), V.call(0.0, 0.088)], 0.004, INK, false, 0.2)
			k.st([V.call(0.0, 0.088), V.call(0.012, 0.082), V.call(0.024, 0.09), V.call(0.022, 0.102)], 0.004, INK, false, 0.2)
			k.poly([V.call(0.016, 0.03), V.call(0.066, 0.034), V.call(0.062, 0.022), V.call(0.02, 0.022)], Color(0.03, 0.03, 0.04))
			k.st([V.call(0.05, 0.07), V.call(0.068, 0.048), V.call(0.054, 0.04), V.call(0.074, 0.006), V.call(0.06, 0.0), V.call(0.078, -0.04)], 0.0058, yl, true, 0.6)
			k.st([V.call(-0.016, -0.072), V.call(0.016, -0.072)], 0.0026, INK, false, 0.2)
		"iwa_anbu", "iwa_anbu_kaptan":   # Iwa ANBU (Ganpeki Butai, kanon görsel yok: köy = kaya): gri-bej taş yüz, kalın çıkık kaş kemeri, derin yuvarlak göz çukurları, yüzde ince çatlaklar, alında kızıl kaya katmanı bandı, dişsiz düz ağız; kaptanda alnın ortasından tek kısa taş boynuz
			var rd := Color(0.5, 0.22, 0.16)
			k.bumps = [[0.036, 0.048, 0.038, 0.012, 0.016, true], [0.05, -0.03, 0.03, 0.03, 0.008, true], [0.0, -0.075, 0.04, 0.02, 0.006, false]]
			k.shell()
			if s == "iwa_anbu_kaptan":
				k.horn(0.0, 0.112, 0.0, 0.022, 0.045, 0.0, k.fg.darkened(0.2), 8, -4.0)
			k.st([V.call(-0.1, 0.074), V.call(-0.05, 0.08), V.call(0.0, 0.074), V.call(0.05, 0.08), V.call(0.1, 0.074)], 0.009, rd, false, 0.0)
			k.dot(0.04, 0.022, 0.016, 0.013, Color(0.03, 0.03, 0.04))
			k.st([V.call(0.064, 0.064), V.call(0.07, 0.03), V.call(0.082, 0.012)], 0.0022, k.fg.darkened(0.45))
			k.st([V.call(-0.03, -0.02), V.call(-0.046, -0.05), V.call(-0.04, -0.08), V.call(-0.06, -0.1)], 0.0022, k.fg.darkened(0.45), false)
			k.st([V.call(-0.022, -0.074), V.call(0.022, -0.074)], 0.0042, INK, false, 0.0)
		"kusa_anbu":   # Kusa ANBU (Tenrō-shū): çeneden yanaklara yükselen üç yeşil ot yaprağı, çekik ince göz yarıkları, alında küçük ot düğümü
			var g1 := Color(0.24, 0.46, 0.22)
			k.bumps = [[0.0, 0.07, 0.024, 0.016, 0.006, false]]
			k.shell()
			k.poly([V.call(0.018, 0.028), V.call(0.066, 0.04), V.call(0.06, 0.02), V.call(0.022, 0.018)], Color(0.03, 0.03, 0.04))
			for i in 3:
				var x0: float = 0.03 + 0.016 * i
				k.st([V.call(x0 - 0.01, -0.11), V.call(x0, -0.06), V.call(x0 + 0.014, -0.02 + 0.01 * i), V.call(x0 + 0.03, 0.0 + 0.012 * i)], 0.0075 - 0.001 * i, g1.darkened(0.08 * i), true, 0.9)
			k.st([V.call(-0.012, 0.078), V.call(0.0, 0.09), V.call(0.012, 0.078)], 0.004, g1, false, 0.3)
		"ame_anbu":   # Ame ANBU (Kirisame Butai; kaynak: Hanzō dönemi Ame ninjalarının solunum aygıtı): yuvarlak çift camlı göz gözlüğü, alt yarıda yatay oluklu koyu solunum ağzı + yanlarda iki filtre, alında mor yağmur çizgileri
			k.bumps = [[0.0, -0.06, 0.05, 0.04, 0.022, false], [0.05, -0.07, 0.018, 0.018, 0.016, true]]
			k.shell()
			k.dot(0.038, 0.024, 0.024, 0.022, Color(0.18, 0.18, 0.2))
			k.dot(0.038, 0.024, 0.016, 0.015, Color(0.36, 0.42, 0.5), true, 0.0, 0.0022)
			k.st([V.call(0.012, 0.03), V.call(-0.012, 0.03)], 0.004, Color(0.18, 0.18, 0.2), false, 0.0)
			k.poly([V.call(0.0, -0.022), V.call(0.044, -0.036), V.call(0.058, -0.078), V.call(0.034, -0.112), V.call(-0.034, -0.112), V.call(-0.058, -0.078), V.call(-0.044, -0.036)], Color(0.14, 0.14, 0.16), false, 0.003)
			for i in 5:
				var yy: float = -0.045 - i * 0.014
				k.st([V.call(-0.046 + i * 0.002, yy), V.call(0.046 - i * 0.002, yy)], 0.0022, Color(0.3, 0.3, 0.33), false, 0.0)
			k.dot(0.062, -0.07, 0.014, 0.014, Color(0.24, 0.24, 0.27))
			for xx in [-0.03, -0.01, 0.01, 0.03]:
				k.st([V.call(xx, 0.11), V.call(xx - 0.004, 0.07)], 0.0028, Color(0.4, 0.34, 0.56), false, 0.5)
		"oto_anbu":   # Oto ANBU (kaynak: Dosu / Zaku ses aygıtları): alında siyah sekizlik nota, iki yanakta 3x3 hoparlör delikleri, ince kavisli göz yarıkları, ağız yerine dalga çizgisi
			k.shell()
			k.dot(-0.008, 0.07, 0.011, 0.008, INK, false, -0.4)
			k.st([V.call(0.002, 0.072), V.call(0.002, 0.112)], 0.0034, INK, false, 0.0)
			k.st([V.call(0.002, 0.112), V.call(0.018, 0.1), V.call(0.022, 0.086)], 0.0034, INK, false, 0.2)
			k.st([V.call(0.016, 0.024), V.call(0.04, 0.034), V.call(0.066, 0.026)], 0.0048, INK, true, 0.6)
			for r in 3:
				for c in 3:
					k.dot(0.046 + c * 0.011, -0.02 - r * 0.011, 0.0034, 0.0034, INK.lightened(0.15))
			var wv := []
			for i in 9:
				wv.append(V.call(-0.03 + i * 0.0075, -0.08 + 0.006 * sin(i * 1.6)))
			k.st(wv, 0.0028, Color(0.38, 0.22, 0.5), false, 0.2)
		"taki_anbu":   # Taki ANBU (şelale köyü): alından çeneye inen üç dalgalı mavi şelale şeridi (ortada), iki yanında badem gözler, yanaklarda damla
			var bl := Color(0.2, 0.46, 0.6)
			k.shell()
			for i in 3:
				var xx: float = -0.014 + 0.014 * i
				var pts := []
				for j in 8:
					pts.append(V.call(xx + 0.004 * sin(j * 1.3 + i), 0.11 - j * 0.03))
				k.st(pts, 0.0048, bl.darkened(0.1 * float(i % 2)), false, 0.5)
			k.poly([V.call(0.024, 0.024), V.call(0.044, 0.036), V.call(0.068, 0.028), V.call(0.05, 0.016)], Color(0.03, 0.03, 0.04))
			k.dot(0.062, -0.03, 0.006, 0.01, bl, true, 0.0)
		"yu_anbu":   # Yu ANBU (kaplıca köyü): alında kızıl kaplıca işareti (çanak + üç dalgalı buhar), dinlenen kapalı göz kavisleri, yanaklarda pembe allık, küçük ağız
			var rb := Color(0.62, 0.2, 0.16)
			k.shell()
			k.st([V.call(-0.03, 0.074), V.call(-0.016, 0.062), V.call(0.016, 0.062), V.call(0.03, 0.074)], 0.0042, rb, false, 0.2)
			for xx in [-0.014, 0.0, 0.014]:
				k.st([V.call(xx, 0.078), V.call(xx + 0.006, 0.09), V.call(xx - 0.004, 0.102), V.call(xx + 0.004, 0.116)], 0.0034, rb, false, 0.6)
			k.st([V.call(0.018, 0.03), V.call(0.04, 0.018), V.call(0.064, 0.028)], 0.0046, INK, true, 0.6)
			k.dot(0.062, -0.02, 0.016, 0.009, Color(0.88, 0.5, 0.5), true, 0.0)
			k.st([V.call(-0.01, -0.072), V.call(0.0, -0.077), V.call(0.01, -0.072)], 0.003, rb, false, 0.2)
		"shimo_anbu":   # Shimo ANBU (kırağı köyü): alında altı kollu mavi kar tanesi, dar göz yarıklarından inen buz mavisi gözyaşı çizgileri, çenede üç kısa buz saçağı kabartması
			var ib := Color(0.42, 0.62, 0.8)
			k.bumps = [[0.0, -0.11, 0.008, 0.014, 0.01, false], [0.022, -0.104, 0.007, 0.012, 0.008, true]]
			k.shell()
			for i in 6:
				var a := TAU * i / 6.0
				k.st([V.call(0.0, 0.088), V.call(0.018 * sin(a), 0.088 + 0.018 * cos(a))], 0.0028, ib, false, 0.0)
			k.poly([V.call(0.02, 0.028), V.call(0.064, 0.032), V.call(0.06, 0.02), V.call(0.024, 0.02)], Color(0.03, 0.03, 0.04))
			k.st([V.call(0.05, 0.014), V.call(0.052, -0.02), V.call(0.048, -0.05)], 0.0036, ib, true, 0.8)
		"tani_anbu":   # Tani ANBU (kanyon köyü): alt yüzü geçen kızıl-aşı kumtaşı katman bantları, üçgen göz delikleri, burun boyunca sırt kabartması
			var oc := Color(0.7, 0.46, 0.26)
			k.bumps = [[0.0, 0.0, 0.01, 0.05, 0.012, false]]
			k.shell()
			k.poly([V.call(0.018, 0.018), V.call(0.066, 0.042), V.call(0.058, 0.012)], Color(0.03, 0.03, 0.04))
			for i in 4:
				var yy: float = -0.032 - i * 0.018
				k.st([V.call(-0.07, yy + 0.004), V.call(-0.03, yy), V.call(0.0, yy - 0.002), V.call(0.03, yy), V.call(0.07, yy + 0.004)], 0.0062, oc.darkened(0.12 * float(i % 2)) if i < 3 else Color(0.5, 0.24, 0.16), false, 0.0)
		"suna_anbu_sasori":   # Suna: alından sol gözün üstüne kıvrılan kızıl akrep kuyruğu (kukla ustalarının simgesi), dar çekik göz yarıkları
			var rd := Color(0.62, 0.14, 0.12)
			k.shell()
			k.poly([V.call(0.018, 0.03), V.call(0.064, 0.036), V.call(0.058, 0.018), V.call(0.022, 0.02)], Color(0.03, 0.03, 0.04))
			var tl := []
			for i in 9:
				var u := float(i) / 8.0
				tl.append(V.call(-0.06 + 0.07 * sin(u * 2.6), 0.0 + 0.11 * u - 0.03 * u * u))
			k.st(tl, 0.0062, rd, false, 0.4)
			k.poly([V.call(-0.004, 0.086), V.call(0.018, 0.078), V.call(0.004, 0.068)], rd, false)
			for i in 4:
				k.dot(-0.06 + 0.07 * sin(float(i) / 8.0 * 2.6 * 2.0), 0.022 * i, 0.006, 0.004, rd.darkened(0.25), false)
		"kiri_anbu_same":   # Kiri: köpekbalığı — yanaklarda üç solungaç çizgisi, küçük yuvarlak göz, ağızda sivri diş sırası
			var bl := Color(0.3, 0.42, 0.55)
			k.bumps = [[0.0, 0.02, 0.012, 0.05, 0.012, false]]
			k.shell()
			k.dot(0.04, 0.026, 0.01, 0.01, INK)
			for i in 3:
				k.st([V.call(0.066 + i * 0.007, -0.006), V.call(0.058 + i * 0.007, -0.04)], 0.0034, bl, true, 0.4)
			var zz := []
			for i in 11:
				zz.append(V.call(-0.04 + i * 0.008, -0.07 + (0.008 if i % 2 == 0 else -0.004)))
			k.st(zz, 0.0026, INK, false, 0.0)
		"kumo_anbu_kumo":   # Kumo: iki yanakta sarmal fırtına bulutu (koyu mavi-gri), alnın ortasında küçük sarı şimşek, yuvarlak gözler
			var cb := Color(0.3, 0.36, 0.5)
			k.shell()
			for c in [[0.058, -0.03, 0.016], [0.072, -0.012, 0.012], [0.044, -0.012, 0.012]]:
				var sp := []
				for i in 10:
					var a := float(i) / 9.0 * TAU * 0.85
					sp.append(V.call(c[0] + cos(a) * c[2] * (1.0 - 0.06 * i), c[1] + sin(a) * c[2] * (1.0 - 0.06 * i)))
				k.st(sp, 0.0034, cb, true, 0.3)
			k.eyes(0.026, 0.038, 0.012)
			k.st([V.call(0.006, 0.11), V.call(-0.006, 0.09), V.call(0.006, 0.086), V.call(-0.006, 0.066)], 0.004, Color(0.92, 0.74, 0.16), false, 0.4)
		"iwa_anbu_yama":   # Iwa: alında üç doruklu kahve dağ silueti, kare göz delikleri, çenede taş blok kabartması
			var br := Color(0.42, 0.28, 0.2)
			k.bumps = [[0.0, -0.1, 0.04, 0.02, 0.012, false]]
			k.shell()
			k.poly([V.call(-0.05, 0.06), V.call(-0.026, 0.096), V.call(-0.012, 0.078), V.call(0.0, 0.11), V.call(0.014, 0.08), V.call(0.028, 0.094), V.call(0.05, 0.06)], br, false)
			k.poly([V.call(0.026, 0.036), V.call(0.056, 0.036), V.call(0.056, 0.014), V.call(0.026, 0.014)], Color(0.03, 0.03, 0.04))
			k.st([V.call(-0.03, -0.09), V.call(0.03, -0.09)], 0.0026, br, false, 0.0)
		"kusa_anbu_kamakiri":   # Kusa: peygamberdevesi — iki yana çekik iri yeşil oval göz, alından yukarı iki ince anten kabartması, ağızda çene kıskaçları
			var g1 := Color(0.26, 0.5, 0.22)
			k.ears = [[0.25, 0.02, 0.5, true]]
			k.bumps = [[0.0, -0.05, 0.03, 0.04, 0.012, false]]
			k.shell()
			k.dot(0.042, 0.03, 0.026, 0.015, g1.darkened(0.3), true, 0.5)
			k.dot(0.042, 0.03, 0.02, 0.01, g1, true, 0.5, 0.002)
			k.st([V.call(0.012, -0.062), V.call(0.02, -0.08), V.call(0.008, -0.094)], 0.0036, INK, true, 0.5)
		"kusa_anbu_hozuki":   # Kusa (Hōzuki-jō): alında turuncu hōzuki feneri (fener çiçeği), altında ince dal, dar göz yarıkları, yanakta yaprak damarı
			var og := Color(0.9, 0.46, 0.14)
			k.shell()
			k.dot(0.0, 0.078, 0.016, 0.02, og, false)
			for xx in [-0.008, 0.0, 0.008]:
				k.st([V.call(xx, 0.096), V.call(xx * 1.4, 0.06)], 0.0018, og.darkened(0.35), false, 0.3)
			k.st([V.call(0.0, 0.098), V.call(0.004, 0.11), V.call(0.012, 0.116)], 0.0026, Color(0.24, 0.4, 0.2), false, 0.3)
			k.poly([V.call(0.018, 0.028), V.call(0.064, 0.034), V.call(0.06, 0.02), V.call(0.022, 0.02)], Color(0.03, 0.03, 0.04))
			k.st([V.call(0.05, -0.02), V.call(0.066, -0.05), V.call(0.054, -0.07)], 0.0034, Color(0.24, 0.4, 0.2), true, 0.6)
		"ame_anbu_sansho":   # Ame (Hanzō'nun semenderi Ibuse): mor-gri yüz, tepeye yakın küçük göz çifti, yüz boyunca siyah benekler, geniş düz semender ağzı
			var pg := Color(0.44, 0.38, 0.52)
			k.shell()
			k.dot(0.034, 0.05, 0.009, 0.009, INK)
			for q in [[0.05, 0.0, 0.009], [0.07, 0.03, 0.006], [0.02, -0.03, 0.007], [0.06, -0.05, 0.008], [0.0, 0.09, 0.01]]:
				k.dot(q[0], q[1], q[2], q[2] * 0.8, pg.darkened(0.3), q[0] != 0.0)
			k.st([V.call(-0.06, -0.05), V.call(-0.03, -0.066), V.call(0.0, -0.07), V.call(0.03, -0.066), V.call(0.06, -0.05)], 0.0036, INK, false, 0.1)
		"ame_anbu_kasa":   # Ame: alında yarım şemsiye kubbesi (altı kaburgalı), şemsiyeden yanaklara düşen yağmur damlaları, tek yatay göz yarığı bandı
			var pu := Color(0.4, 0.34, 0.56)
			k.shell()
			var dm := []
			for i in 9:
				var a := PI * float(i) / 8.0
				dm.append(V.call(cos(a) * 0.05, 0.07 + sin(a) * 0.03))
			k.st(dm, 0.004, pu, false, 0.0)
			for i in 5:
				var a2 := PI * (0.15 + 0.7 * float(i) / 4.0)
				k.st([V.call(0.0, 0.07), V.call(cos(a2) * 0.05, 0.07 + sin(a2) * 0.03)], 0.002, pu, false, 0.0)
			k.poly([V.call(0.012, 0.03), V.call(0.068, 0.03), V.call(0.068, 0.018), V.call(0.012, 0.018)], Color(0.03, 0.03, 0.04))
			for q in [[0.05, -0.01], [0.064, -0.04], [0.04, -0.06]]:
				k.dot(q[0], q[1], 0.0038, 0.006, pu)
		"oto_anbu_hebi":   # Oto (Orochimaru'nun yılanı): mor göz çevresi gölgesi, dikey yarık göz bebekleri, alında pul deseni, ince uzun ağız
			var pu := Color(0.42, 0.24, 0.56)
			k.shell()
			k.dot(0.04, 0.026, 0.02, 0.013, pu, true, 0.3)
			k.dot(0.04, 0.026, 0.012, 0.008, Color(0.86, 0.72, 0.2), true, 0.3, 0.002)
			k.dot(0.04, 0.026, 0.0024, 0.008, INK, true, 0.0, 0.0026)
			for r in 3:
				for c in 3:
					k.st([V.call(-0.016 + c * 0.016, 0.08 + r * 0.011), V.call(-0.008 + c * 0.016, 0.074 + r * 0.011), V.call(0.0 + c * 0.016, 0.08 + r * 0.011)], 0.0018, pu.darkened(0.2), false, 0.0)
			k.st([V.call(-0.05, -0.066), V.call(0.05, -0.066)], 0.0024, INK, false, 0.2)
		"oto_anbu_ju":   # Oto (Ten no Juin lanet mührü): sağ yanakta üç siyah tomoe virgülü, sol gözden aşağı alev biçimli lanet işareti, dar göz yarıkları
			k.shell()
			k.poly([V.call(0.018, 0.03), V.call(0.064, 0.034), V.call(0.06, 0.02), V.call(0.022, 0.02)], Color(0.03, 0.03, 0.04))
			for i in 3:
				var a := TAU * float(i) / 3.0
				var cx: float = -0.052 + cos(a) * 0.014
				var cy: float = -0.03 + sin(a) * 0.014
				k.dot(cx, cy, 0.0058, 0.0058, INK, false)
				k.st([V.call(cx, cy), V.call(cx + cos(a + 1.8) * 0.01, cy + sin(a + 1.8) * 0.01)], 0.0034, INK, false, 0.8)
			k.st([V.call(0.05, 0.012), V.call(0.058, -0.012), V.call(0.048, -0.03), V.call(0.062, -0.056)], 0.005, INK, false, 0.8)
		"taki_anbu_kabuto":   # Taki (gergedan böceği, Nanabi Chōmei): alından yükselen tek kısa boynuz, turuncu böcek gözleri, yanakta kanat kabuğu çizgisi
			var tq := Color(0.2, 0.5, 0.52)
			k.shell()
			k.horn(0.0, 0.11, -0.002, 0.014, 0.05, 0.0, tq.darkened(0.2), 8, -10.0)
			k.dot(0.04, 0.026, 0.016, 0.012, Color(0.9, 0.5, 0.14), true, 0.2)
			k.dot(0.04, 0.026, 0.006, 0.006, INK, true, 0.0, 0.002)
			k.st([V.call(0.0, 0.06), V.call(0.0, -0.1)], 0.003, tq, false, 0.0)
			k.st([V.call(0.03, 0.002), V.call(0.07, -0.02), V.call(0.08, -0.06)], 0.0036, tq, true, 0.4)
		"taki_anbu_nami":   # Taki: iki yanakta kıvrılan mavi dalga başı, alında tek damla, badem göz yarıkları
			var bl := Color(0.2, 0.46, 0.6)
			k.shell()
			var wv := []
			for i in 12:
				var u := float(i) / 11.0
				var a := u * TAU * 0.9
				wv.append(V.call(0.05 + 0.02 * u + cos(a) * 0.012 * (1.0 - u), -0.04 + 0.02 * u + sin(a) * 0.012 * (1.0 - u)))
			k.st(wv, 0.004, bl, true, 0.3)
			k.dot(0.0, 0.088, 0.009, 0.013, bl, false)
			k.poly([V.call(0.024, 0.024), V.call(0.044, 0.036), V.call(0.068, 0.028), V.call(0.05, 0.016)], Color(0.03, 0.03, 0.04))
		"yu_anbu_tanuki":   # Yu (tanuki, kaplıca masallarının rakun köpeği): gözlerin çevresinde koyu kahve maske lekesi, yuvarlak kısa kulaklar, kara burun ucu
			var br := Color(0.32, 0.22, 0.16)
			k.ears = [[0.75, 0.13, 0.12, false]]
			k.shell()
			k.poly([V.call(0.0, 0.02), V.call(0.03, 0.044), V.call(0.07, 0.036), V.call(0.08, 0.0), V.call(0.05, -0.02), V.call(0.02, -0.004)], br)
			k.eyes(0.022, 0.044, 0.009)
			k.dot(0.0, -0.034, 0.008, 0.006, INK, false)
		"yu_anbu_kappa":   # Yu (kappa, su perisi): tepede yeşil tabak halkası, öne çıkık sarı gaga, yuvarlak gözler, yanakta yeşil pul
			var gr := Color(0.3, 0.5, 0.3)
			k.bumps = [[0.0, -0.04, 0.03, 0.022, 0.03, false]]
			k.shell()
			k.st([V.call(-0.04, 0.1), V.call(-0.02, 0.112), V.call(0.02, 0.112), V.call(0.04, 0.1)], 0.006, gr, false, 0.0)
			k.poly([V.call(-0.024, -0.026), V.call(0.024, -0.026), V.call(0.012, -0.06), V.call(-0.012, -0.06)], GLD, false, 0.0032)
			k.eyes(0.026, 0.036, 0.011)
			k.dot(0.066, -0.02, 0.007, 0.005, gr, true)
		"shimo_anbu_usagi":   # Shimo (kar tavşanı): uzun dik kulaklar, kırmızı gözler, burunda pembe nokta, ağzın iki yanında bıyık çizgileri
			k.ears = [[0.24, 0.06, 0.85, false]]
			k.shell()
			k.dot(0.036, 0.024, 0.012, 0.012, Color(0.7, 0.12, 0.14))
			k.dot(0.036, 0.024, 0.005, 0.005, INK, true, 0.0, 0.002)
			k.dot(0.0, -0.028, 0.006, 0.0044, PNK, false)
			for i in 2:
				k.st([V.call(0.02, -0.04 - i * 0.008), V.call(0.07, -0.036 - i * 0.014)], 0.0016, Color(0.42, 0.62, 0.8), true, 0.2)
		"shimo_anbu_yuki":   # Shimo (Yuki-onna kar kadını): uzun kirpikli kapalı göz kavisleri, mavi dudak, alından yanağa uzanan buz kristali dalları
			var ib := Color(0.42, 0.62, 0.8)
			k.shell()
			k.st([V.call(0.018, 0.03), V.call(0.04, 0.02), V.call(0.066, 0.03)], 0.0042, INK, true, 0.5)
			for i in 3:
				k.st([V.call(0.03 + i * 0.012, 0.022), V.call(0.026 + i * 0.014, 0.012)], 0.0018, INK, true, 0.3)
			k.dot(0.0, -0.07, 0.012, 0.005, ib, false)
			k.st([V.call(0.03, 0.09), V.call(0.06, 0.06), V.call(0.074, 0.02)], 0.0028, ib, true, 0.4)
			k.st([V.call(0.05, 0.072), V.call(0.064, 0.082)], 0.002, ib, true, 0.2)
		"tani_anbu_washi":   # Tani (kanyon akbabası): öne kıvrık kalın gaga kabartması, kahve kaş çizgisi, gaga ucu koyu
			var br := Color(0.48, 0.3, 0.18)
			k.bumps = [[0.0, -0.03, 0.016, 0.04, 0.034, false]]
			k.shell()
			k.st([V.call(0.012, 0.05), V.call(0.04, 0.044), V.call(0.08, 0.056)], 0.011, br, true, 0.7)
			k.eyes(0.026, 0.038, 0.0105)
			k.poly([V.call(-0.012, -0.05), V.call(0.012, -0.05), V.call(0.0, -0.072)], INK, false, 0.003)
		"tani_anbu_tokage":   # Tani (kaya kertenkelesi): aşı renkli pul benekleri, dikey yarık göz bebekli sarı gözler, burun delikleri, geniş ağız çizgisi
			var oc := Color(0.7, 0.46, 0.26)
			k.shell()
			k.dot(0.042, 0.03, 0.013, 0.011, Color(0.86, 0.72, 0.2))
			k.dot(0.042, 0.03, 0.0022, 0.009, INK, true, 0.0, 0.002)
			for r in 3:
				for c in 4:
					k.dot(-0.03 + c * 0.02 + (0.01 if r % 2 else 0.0), 0.07 + r * 0.013, 0.006, 0.0045, oc.darkened(0.1 * float((r + c) % 2)), false)
			k.dot(0.01, -0.03, 0.0026, 0.0018, INK)
			k.st([V.call(-0.064, -0.054), V.call(0.0, -0.066), V.call(0.064, -0.054)], 0.003, INK, false, 0.0)
		"kemik_maske":
			k.bumps = [[0.042, 0.028, 0.03, 0.026, -0.006, true], [0.05, -0.03, 0.024, 0.02, -0.009, true]]
			k.shell()
			k.dot(0.041, 0.022, 0.0255, 0.0245, Color(0.03, 0.03, 0.04))
			k.poly([V.call(0.0, -0.002), V.call(0.0105, -0.034), V.call(-0.0105, -0.034)], Color(0.03, 0.03, 0.04), false)
			k.st([V.call(0.074, 0.074), V.call(0.052, 0.082), V.call(0.044, 0.1)], 0.0034, k.fg.darkened(0.42))
			k.st([V.call(-0.02, 0.112), V.call(-0.012, 0.086), V.call(-0.024, 0.068)], 0.0034, k.fg.darkened(0.42), false)
			k.st([V.call(0.0, -0.06), V.call(0.038, -0.058), V.call(0.058, -0.05)], 0.0034, INK)
			for i in 5:
				k.st([V.call(0.005 + i * 0.012, -0.05), V.call(0.005 + i * 0.012, -0.112 + i * 0.008)], 0.0026, INK, true, 0.1)


static func _bar(mb: MB, a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var d := b - a
	var up := d.normalized()
	var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(up).normalized()
	mb.add_xf("cyl", Transform3D(Basis(x * w, up * d.length(), z * w), (a + b) * 0.5), c, 6)


## Tengu burnu: kabuktan öne çıkan, kök kalın uç küt koni
static func _nose_cone(c: Color) -> MB:
	var mb := MB.new()
	mb.add("cone", Vector3(0, -0.017, 0.09), Vector3(0.036, 0.135, 0.034), c, Vector3(84, 0, 0), 12)
	mb.add("sphere", Vector3(0, -0.009, 0.154), Vector3(0.015, 0.015, 0.016), c.lightened(0.05), Vector3.ZERO, 8)
	mb.add("sphere", Vector3(0, -0.018, 0.04), Vector3(0.05, 0.042, 0.04), c, Vector3.ZERO, 10)
	return mb


static func build(m, s, fg: Color) -> bool:
	if s in PB.STYLES:
		return PB.build(m, s, fg)
	if s in PO.STYLES:
		return PO.build(m, s, fg)
	if not s in STYLES:
		return false
	fg = BASE.get(s, ANBU_WHITE)
	var key := String(s)
	if not _cache.has(key):
		var k := Mk.new(fg)
		_design(k, s)
		_cache[key] = k.mb.build(LazyFx.g("Props").toon())
	var hc: Vector3 = m._head_center()
	var ab: AABB = m.head_ab
	var hw := clampf(ab.size.x, 0.16, 0.26) if ab.size.x > 0.05 else 0.2
	var ey: float = m.eye_center_model.y if m.face_mi else hc.y - 0.03
	var sc := clampf(hw / 0.19, 0.85, 1.15) * 0.8   # yalnız yüzü kaplasın (kullanıcı: "kabile maskesi gibi büyük")
	var org := Vector3(hc.x, ey - 0.012, hc.z + 0.075 * sc)
	org.z += _push(m, org, sc)   # yüz kabuğun önüne taşmasın (şakak / kaş köşeleri 1-2 cm içeri giriyordu)
	m._mesh_on("Head", _cache[key], Transform3D(Basis.from_scale(Vector3.ONE * sc), org))
	return true


static var _push_cache := {}
## Maske dış çizgisinin içinde kalan yüz köşelerinden kabuğun önüne en çok taşanı kadar maske öne alınır (+3 mm pay).
## Yüz modeline göre önbellekli (yaş / cinsiyet / yüz kaynağı)
static func _push(m, org: Vector3, sc: float) -> float:
	if m._face_src.is_empty():
		return 0.0
	var key := "%s|%.3f|%.3f" % [m._sk_key, sc, org.z - float(m._head_center().z)]
	if _push_cache.has(key):
		return _push_cache[key]
	var fm: Mesh = m._face_src[0]
	var fx: Transform3D = m._face_src[1]
	var k := Mk.new(Color.WHITE)
	var worst := 0.0
	for si in fm.get_surface_count():
		for v in (MeshArr.get_arrays(fm, si)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var q: Vector3 = fx * v
			var l := Vector2(q.x - org.x, q.y - org.y) / sc
			if l.length() > k.edge(atan2(l.x, l.y)).length() * 0.97:
				continue
			worst = maxf(worst, q.z - (org.z + k.S(l.x, l.y) * sc))
	var r := (worst + 0.003) if worst > 0.0 else 0.0
	_push_cache[key] = r
	return r
