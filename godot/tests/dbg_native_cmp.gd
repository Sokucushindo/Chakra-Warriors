extends Node
## C++ hızlandırmaları betik sürümleriyle birebir mi + hız: arazi yüksekliği (CwTerrain), şimşek şeridi / tüpü (CwFx.ribbon / tube),
## kalabalık itmesi (CwFx.crowd_push). Çıktı: "NC ..." satırları (en büyük fark + µs/çağrı)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var G = Game
	print("NC arazi C++ var: ", G._nterr != null, " | yama ", G.patches.size())
	seed(11)
	# 1) arazi: dünyanın her yerinden 200k nokta (yamalar + köyler dahil)
	var pts := []
	for i in 200000:
		pts.append(Vector2(randf_range(G.x0, G.x0 + G.hw * G.res), randf_range(-G.y1, -G.y1 + G.hh * G.res)))
	for pt in G.patches:   # yama içleri ayrıca
		for i in 2000:
			pts.append(Vector2(float(pt["x0"]) + randf() * float(pt["size"]), float(pt["z0"]) + randf() * float(pt["size"])))
	var mx := 0.0
	var at := Vector2.ZERO
	for p in pts:
		var a: float = G._nterr.height(p.x, p.y)
		var b: float = G.terrain_height_gd(p.x, p.y)
		if absf(a - b) > mx:
			mx = absf(a - b)
			at = p
	print("NC arazi en büyük fark %.6f m @ %s (%d nokta)" % [mx, str(at), pts.size()])
	var t0 := Time.get_ticks_usec()
	for i in 20000:
		G._nterr.height(pts[i].x, pts[i].y)
	var t1 := Time.get_ticks_usec()
	for i in 20000:
		G.terrain_height_gd(pts[i].x, pts[i].y)
	var t2 := Time.get_ticks_usec()
	print("NC arazi C++ %.2f µs, betik %.2f µs / çağrı" % [(t1 - t0) / 20000.0, (t2 - t1) / 20000.0])
	# 2) şerit: rastgele kırık çizgiler
	var L = load("res://scripts/combat/fx/lightning_fx.gd")
	var R = load("res://scripts/combat/fx/lib/raiton_lib.gd")
	var nfx = ClassDB.instantiate("CwFx")
	var polys := []
	for q in 12:
		var pp := []
		var s := Vector3(randf() * 10, randf() * 3, randf() * 10)
		for i in randi_range(2, 20):
			pp.append(s + Vector3(i * 0.4, randf() * 0.5, randf() * 0.3))
		polys.append({"p": pp, "w": randf_range(0.02, 0.3), "a": randf(), "t": randf(), "k": randi() % 4})
	var cam := Vector3(3, 5, 20)
	var am := ArrayMesh.new()
	L._draw_polys_arr(am, null, polys, cam)
	var sa: Array = am.surface_get_arrays(0)
	var na: Array = nfx.ribbon(polys, 1.0, cam, false, 1)
	print("NC serit tepe %d/%d | en büyük konum farkı %.6f | uv farkı %.6f | indeks aynı %s" % [na[0].size(), sa[Mesh.ARRAY_VERTEX].size(),
		_maxd(na[0], sa[Mesh.ARRAY_VERTEX]), _maxd2(na[2], sa[Mesh.ARRAY_TEX_UV]), str(na[3] == sa[Mesh.ARRAY_INDEX])])
	# RaitonLib.draw: C++ yolu ile betik yolu
	var am2 := ArrayMesh.new()
	var am3 := ArrayMesh.new()
	R.draw(am2, null, polys, 0.8, cam, false)
	var keep = R._nfx
	R._nfx = null
	R.draw(am3, null, polys, 0.8, cam, false)
	var t3 := Time.get_ticks_usec()
	for i in 300:
		var x := ArrayMesh.new()
		R.draw(x, null, polys, 0.8, cam, false)
	var t4 := Time.get_ticks_usec()
	R._nfx = keep
	for i in 300:
		var x := ArrayMesh.new()
		R.draw(x, null, polys, 0.8, cam, false)
	var t5 := Time.get_ticks_usec()
	var a2: Array = am2.surface_get_arrays(0)
	var a3: Array = am3.surface_get_arrays(0)
	print("NC raiton serit fark konum %.6f uv %.6f renk aynı %s | C++ %.0f µs betik %.0f µs" % [_maxd(a2[Mesh.ARRAY_VERTEX], a3[Mesh.ARRAY_VERTEX]),
		_maxd2(a2[Mesh.ARRAY_TEX_UV], a3[Mesh.ARRAY_TEX_UV]), str(a2[Mesh.ARRAY_COLOR] == a3[Mesh.ARRAY_COLOR]), (t5 - t4) / 300.0, (t4 - t3) / 300.0])
	# 3) tüp
	var tp := []
	var rads := []
	for i in 24:
		tp.append(Vector3(sin(i * 0.3) * 3.0, i * 0.4, cos(i * 0.2) * 2.0))
		rads.append(0.3 + 0.05 * i)
	var tn: Array = nfx.tube(tp, rads, 14, 1.12)
	var tg: Array = L._tube_arr(tp, rads, 14, 1.12)
	print("NC tup tepe %d/%d konum farkı %.6f normal farkı %.6f uv farkı %.6f" % [tn[0].size(), tg[0].size(), _maxd(tn[0], tg[0]), _maxd(tn[1], tg[1]), _maxd2(tn[2], tg[2])])
	# 4) kalabalık itmesi: 60 kişi 6x6 m içinde
	var pos := PackedVector3Array()
	var alive := PackedByteArray()
	for i in 60:
		pos.append(Vector3(randf() * 6.0, randf() * 0.5, randf() * 6.0))
		alive.append(1 if randf() < 0.9 else 0)
	pos[5] = pos[4]   # üst üste
	var mxp := 0.0
	for me in 60:
		var a: Vector3 = nfx.crowd_push(pos, alive, me, 1.23)
		var b := _push_gd(pos, alive, me, 1.23)
		mxp = maxf(mxp, (a - b).length())
	print("NC itme en büyük fark %.6f" % mxp)
	get_tree().quit()


func _push_gd(pos: PackedVector3Array, alive: PackedByteArray, me: int, ang: float) -> Vector3:
	var push := Vector3.ZERO
	var m := pos[me]
	for i in pos.size():
		if i == me or alive[i] == 0:
			continue
		var dx: float = m.x - pos[i].x
		var dz: float = m.z - pos[i].z
		if absf(dx) > 0.8 or absf(dz) > 0.8 or absf(m.y - pos[i].y) > 1.6:
			continue
		var d2 := dx * dx + dz * dz
		if d2 > 0.64:
			continue
		var d := sqrt(d2)
		if d < 0.02:
			dx = cos(ang); dz = sin(ang); d = 1.0
		push += Vector3(dx / d, 0, dz / d) * ((0.8 - minf(d, 0.8)) / 0.8 * 3.2)
	return push.limit_length(3.2)


func _maxd(a, b) -> float:
	if a.size() != b.size():
		return INF
	var m := 0.0
	for i in a.size():
		m = maxf(m, (a[i] - b[i]).length())
	return m


func _maxd2(a, b) -> float:
	if a.size() != b.size():
		return INF
	var m := 0.0
	for i in a.size():
		m = maxf(m, (a[i] - b[i]).length())
	return m
