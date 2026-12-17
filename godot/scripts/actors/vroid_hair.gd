extends RefCounted
## VRoid saç parçaları (programın kendi verisinden çıkarılan tutam eğrileri) -> oyunda üretilen saç kafesi.
## Veri: data/vroid_hair.json  {"Front/043": [ {p: [[x,y,z]..], r: [[..]..], w, n, x}, ..], ..}
## Konumlar VRoid kafa tepesi çerçevesinde; ORIGIN ile VRM (1.0, +Z ön) model uzayına taşınır.

const ORIGIN := Vector3(0.0, 1.610, -0.035)
const SCALE := 1.05
const SUB := 6            # iki nokta arası ara örnek (Catmull-Rom)
const WK := 1.2           # şerit eni katsayısı (VRoid çıktısıyla yan yana: 1.0-1.6 aynı görünüyor)
const UV_U := [0.278, 0.417, 0.556]

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/vroid_hair.json", FileAccess.READ)
		if f:
			_data = JSON.parse_string(f.get_as_text())
	return _data


static func parts(cat: String) -> Array:
	var out := []
	for k in data().keys():
		if String(k).begins_with(cat + "/"):
			out.append(k)
	out.sort()
	return out


static func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)


static func _spline(pts: Array) -> PackedVector3Array:
	var P := pts.duplicate()
	P.push_front(P[0] * 2.0 - P[1])
	P.append(P[P.size() - 1] * 2.0 - P[P.size() - 2])
	var out := PackedVector3Array()
	for i in range(1, P.size() - 2):
		for s in SUB:
			out.append(_cr(P[i - 1], P[i], P[i + 1], P[i + 2], float(s) / SUB))
	out.append(P[P.size() - 2])
	return out


## keys: ["Front/043", "Back/012", ...]  -> tek yüzeyli ArrayMesh (VRM model uzayı)
static func build(keys: Array, width_k := 1.0, length_k := 1.0) -> ArrayMesh:
	var R := build_arrays(keys, width_k, length_k)
	var V: PackedVector3Array = R[0]; var N: PackedVector3Array = R[1]; var UV: PackedVector2Array = R[2]; var I: PackedInt32Array = R[3]
	var am := ArrayMesh.new()
	if V.is_empty():
		return am
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TEX_UV] = UV; arr[Mesh.ARRAY_INDEX] = I
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## build ile aynı köşeler, ağ kurmadan: [V, N, UV, I]. Yalnız hesap -> iş parçacığında güvenli (data() önce ana akışta yüklenmeli)
static func build_arrays(keys: Array, width_k := 1.0, length_k := 1.0) -> Array:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var UV := PackedVector2Array(); var I := PackedInt32Array()
	var d := data()
	for key in keys:
		if not d.has(key):
			continue
		for s in d[key]:
			var pa: Array = s["p"]; var ra: Array = s["r"]
			if pa.size() < 2:
				continue
			var C := []; var R := []
			var root := Vector3(pa[0][0], pa[0][1], pa[0][2])
			for q in pa.size():
				var p := Vector3(pa[q][0], pa[q][1], pa[q][2])
				C.append(root + (p - root) * length_k)
				if q < ra.size() and (ra[q] as Array).size() == 3:
					R.append(Vector3(ra[q][0], ra[q][1], ra[q][2]))
				else:
					R.append((p - Vector3(0.0, -0.1, 0.0)).normalized())   # yön kaydı yok: kafa merkezinden dışa
			var c := _spline(C); var r := _spline(R)
			var n := c.size()
			var w := float(s["w"]) * WK * width_k
			var base := V.size()
			for k in n:
				var tg := (c[mini(k + 1, n - 1)] - c[maxi(k - 1, 0)]).normalized()
				var rad := r[k] - tg * r[k].dot(tg)
				rad = rad.normalized() if rad.length() > 0.0001 else Vector3.UP
				var side := tg.cross(rad).normalized()
				var u := float(k) / float(n - 1)
				var ww := w * 0.5 * (1.0 - u * u)
				var pc := c[k] * SCALE + ORIGIN
				var ps := [pc - side * ww, pc + rad * ww * 0.3, pc + side * ww]
				for e in 3:
					V.append(ps[e]); N.append(rad); UV.append(Vector2(UV_U[e], u))
			for k in n - 1:
				var a := base + 3 * k
				for e in 2:
					var b := a + 3
					I.append_array([a + e, b + e, b + e + 1, a + e, b + e + 1, a + e + 1])
	return [V, N, UV, I]
