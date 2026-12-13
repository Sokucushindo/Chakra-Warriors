extends RefCounted
## VRoid Studio'nun yüz / göz / kaş / burun / ağız / kulak özelleştirmesi oyunun içinde (2026-12-13).
## Kaynak: VRoid'in kendi verisi (data.unity3d): poz setindeki her kaydırıcının kemik kaymaları yüz ağına uygulanıp
## "1 birim kaydırıcı = köşe başına kayma" alanı olarak önceden çıkarıldı (_tmp/vroidx/face). Kaydırıcılar doğrusal toplanır
## (gerçek kemik hesabıyla fark: gerçek değerlerde ≤0.2 mm). Şablon yüz VR_F1 (kullanıcının 1.vrm'i): onun kendi değerleri
## "b" olarak dosyada; yeni yüz = şablon + Σ (değer - b) × alan.
## look["vr"] = {"p": {Kategori: parça adı}, "s": {kaydırıcı: değer (elle)}, "b": {beden ayarı: -1..1}}

const BIN := "res://data/vroid_face.bin"
const CAT := "res://data/vroid_face_cat.json"
const TEX_DIR := "res://assets/vroid_face/%s.png"
const TEMPLATE := "VR_F1"

static var _sl := {}          # kaydırıcı -> [şablon değeri, köşe no'ları, kaymalar]
static var _key2i := {}       # şablon köşe konumu (10 µm) -> glTF köşe no
static var _cat := {}
static var _tex := {}
static var _faces := {}       # değer anahtarı -> kurulmuş yüz (paylaşılır)
static var _n := 0            # glTF köşe sayısı (dikişteki aynı konumlu köşeler anahtarda birleşir)


static func _load() -> void:
	if not _sl.is_empty():
		return
	var f = FileAccess.open(BIN, FileAccess.READ)
	if f == null:
		return
	var hl := f.get_32()
	var hdr: Dictionary = JSON.parse_string(f.get_buffer(hl).get_string_from_utf8())
	var n := int(hdr["n"])
	_n = n
	var g := f.get_buffer(n * 12).to_float32_array()
	for i in n:
		_key2i[_vkey(Vector3(g[i * 3], g[i * 3 + 1], g[i * 3 + 2]))] = i
	f.get_buffer(n * 8)   # UV (eşleme denetimi için; burada gerekmez)
	for s in hdr["sliders"]:
		var c := int(s["c"])
		var idx := f.get_buffer(c * 4).to_int32_array()
		var dd := f.get_buffer(c * 12).to_float32_array()
		var dv := PackedVector3Array()
		dv.resize(c)
		for i in c:
			dv[i] = Vector3(dd[i * 3], dd[i * 3 + 1], dd[i * 3 + 2])
		_sl[String(s["k"])] = [float(s["b"]), idx, dv]


static func _vkey(v: Vector3) -> Vector3i:
	return Vector3i(roundi(v.x * 100000.0), roundi(v.y * 100000.0), roundi(v.z * 100000.0))


## şablon yüzün (donör ağı) köşesi -> glTF köşe no (-1: bulunamadı)
static func gidx(v: Vector3) -> int:
	_load()
	return int(_key2i.get(_vkey(v), -1))


static func cat() -> Dictionary:
	if _cat.is_empty():
		var t = FileAccess.get_file_as_string(CAT)
		_cat = JSON.parse_string(t) if t != "" else {}
	return _cat


## kategorideki parça adları (sıralı; "Default" / "Preset_*" başa)
static func parts(c: String) -> Array:
	var d: Dictionary = cat().get("parts", {}).get(c, {})
	var ks: Array = d.keys()
	ks.sort_custom(func(a, b):
		var pa = 0 if String(a) == "Default" else (1 if String(a).begins_with("Preset") else 2)
		var pb = 0 if String(b) == "Default" else (1 if String(b).begins_with("Preset") else 2)
		return pa < pb if pa != pb else String(a) < String(b))
	return ks


static func part(c: String, nm: String) -> Dictionary:
	return cat().get("parts", {}).get(c, {}).get(nm, {})


static func tex(c: String, nm: String) -> Texture2D:
	var t = String(part(c, nm).get("t", ""))
	if t == "":
		return null
	if not _tex.has(t):
		var p = TEX_DIR % t
		_tex[t] = load(p) if ResourceLoader.exists(p) else null
	return _tex[t]


## hazır takımlar: "FaceSet" / "EyeSet" / "EyeballSet" / "HairSet" -> {ad: [parça yolları]}
static func sets(kind: String) -> Dictionary:
	return cat().get("sets", {}).get(kind, {})


## takımın parçalarını look.vr.p'ye yazar ("Face/Iris/N00/108" -> p.Iris = "108")
static func apply_set(vr: Dictionary, kind: String, nm: String) -> void:
	var p: Dictionary = vr.get("p", {})
	for path in sets(kind).get(nm, []):
		var bits = String(path).split("/")
		if bits.size() >= 4 and bits[0] in ["Face", "Overlay"]:
			p[bits[1]] = bits[bits.size() - 1]
	vr["p"] = p


## saç takımı -> "vh:Front/001+Back/103"
static func hair_set(nm: String) -> String:
	var ks := []
	for path in sets("HairSet").get(nm, []):
		var s = String(path).replace("Hair/N00/", "")
		if not s.begins_with("Base/") and cat_has_hair(s):   # havada asılı çizim düzlemi tutamları veriden silindi (2026-12-13): o parça yoksa atla
			ks.append(s)
	return "vh:" + "+".join(ks) if not ks.is_empty() else "kel"


static func cat_has_hair(k: String) -> bool:
	return load("res://scripts/actors/vroid_hair.gd").data().has(k)


const SLIDER_CATS := ["FaceShape", "Nose", "Ear", "EyeSurrounding", "Eyebrow", "Iris"]


## parçalardan + elle ayardan son kaydırıcı değerleri
static func values(vr: Dictionary) -> Dictionary:
	var v := {}
	var p: Dictionary = vr.get("p", {})
	for c in SLIDER_CATS:
		if p.has(c):
			var s: Dictionary = part(c, String(p[c])).get("s", {})
			for k in s:
				v[k] = float(v.get(k, 0.0)) + float(s[k])
	var o: Dictionary = vr.get("s", {})
	for k in o:
		v[k] = float(o[k])
	return v


## şablon yüz (donör parçası: mesh/mats/gi/hb) + değerler -> yeni yüz (önbellekli, herkes paylaşır)
static func build_face(base: Dictionary, vals: Dictionary) -> Dictionary:
	_load()
	if _sl.is_empty() or not base.has("gi") or not base.has("arrs"):
		return base
	var keys := vals.keys()
	keys.sort()
	var vk := ""
	for k in keys:
		if absf(float(vals[k])) > 0.0005:
			vk += "%s=%.3f;" % [k, float(vals[k])]
	if _faces.has(vk):
		return _faces[vk]
	var t0 := Time.get_ticks_usec()
	var n := _n
	var dlt := PackedVector3Array()
	dlt.resize(n)
	for k in _sl:
		var w = float(vals.get(k, 0.0)) - float(_sl[k][0])
		if absf(w) < 0.0001:
			continue
		var idx: PackedInt32Array = _sl[k][1]
		var dv: PackedVector3Array = _sl[k][2]
		for j in idx.size():
			dlt[idx[j]] += dv[j] * w
	var hb: Basis = (base["hb"] as Transform3D).basis
	var src: ArrayMesh = base["mesh"]
	var am := ArrayMesh.new()
	var tds: Array = base.get("td", [])
	if not tds.is_empty():
		am.add_blend_shape("talk")
	var aabb := AABB()
	var first := true
	var iris := AABB()
	var iris_c: Array = base.get("iris_c", [])
	for si in src.get_surface_count():
		var a: Array = (base["arrs"][si] as Array).duplicate()
		var vv: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var gi: PackedInt32Array = base["gi"][si]
		for k in vv.size():
			if gi[k] >= 0:
				vv[k] += hb * dlt[gi[k]]
		a[Mesh.ARRAY_VERTEX] = vv
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, talk_arrs(a, tds[si]) if not tds.is_empty() else [])
		for q in vv:
			if first:
				aabb = AABB(q, Vector3.ZERO)
				first = false
			else:
				aabb = aabb.expand(q)
		var mat: Material = base["mats"][si]
		if mat and String(mat.resource_name).contains("EyeIris"):
			iris = AABB(vv[0], Vector3.ZERO)
			for q in vv:
				iris = iris.expand(q)
			var cx := iris.get_center().x
			var bx := [[1e9, -1e9, 1e9, -1e9, 0.0, 0], [1e9, -1e9, 1e9, -1e9, 0.0, 0]]
			var uvs = a[Mesh.ARRAY_TEX_UV]
			var ub := [Rect2(), Rect2()]
			var uf := [true, true]
			for vi in vv.size():
				var q: Vector3 = vv[vi]
				var sd = 0 if q.x < cx else 1
				bx[sd][0] = minf(bx[sd][0], q.x); bx[sd][1] = maxf(bx[sd][1], q.x)
				bx[sd][2] = minf(bx[sd][2], q.y); bx[sd][3] = maxf(bx[sd][3], q.y)
				bx[sd][4] += q.z; bx[sd][5] += 1
				if uvs != null:
					if uf[sd]:
						ub[sd] = Rect2(uvs[vi], Vector2.ZERO); uf[sd] = false
					else:
						ub[sd] = (ub[sd] as Rect2).expand(uvs[vi])
			if bx[0][5] > 0 and bx[1][5] > 0:
				iris_c = [Vector3((bx[0][0] + bx[0][1]) * 0.5, (bx[0][2] + bx[0][3]) * 0.5, bx[0][4] / bx[0][5]),
					Vector3((bx[1][0] + bx[1][1]) * 0.5, (bx[1][2] + bx[1][3]) * 0.5, bx[1][4] / bx[1][5]),
					(bx[0][1] - bx[0][0]) * 0.5, (bx[0][3] - bx[0][2]) * 0.5, ub[0], ub[1]]
	var out := {"mesh": am, "mats": base["mats"], "aabb": aabb, "iris": iris, "iris_c": iris_c, "gi": base["gi"], "hb": base["hb"], "arrs": base["arrs"], "vroid": true}
	if not tds.is_empty():
		out["td"] = tds
	if OS.has_environment("VR_PROF"):
		print("VRFACE kurulum %.1f ms (kaydırıcı dahil %d yüz önbellekte)" % [(Time.get_ticks_usec() - t0) / 1000.0, _faces.size() + 1])
	if _faces.size() > 96:
		_faces.clear()   # modeller kendi ağlarını tutar; önbellek yalnız tekrar eden yüzler için
	_faces[vk] = out
	return out


# ------------------------------------------------------------------ yaratıcı
## [etiket, artı yön kaydırıcısı, eksi yön kaydırıcısı ("" = tek yönlü)]
const GROUPS := {
	"Yüz": [["Yüz Hattı", "facelineDown", "facelineUp"], ["Yüz Derinliği", "facelineForward", "facelineBackward"], ["Çene Kemiği", "mandibleSize", ""],
		["Çene İnceliği", "chinSlim", ""], ["Çene Ucu Yüksekliği", "chinUp", "chinDown"], ["Sivri Çene", "chinSharp", "chinRound"], ["Çene Yuvarlaklığı", "chinRoundness", ""],
		["Tombul Yanak", "chinFullCheeked", ""], ["Çene Öne", "chinJawForward", "chinJawBackward"], ["Alın", "sinciputUp", "sinciputDown"],
		["Erkeksi Yüz", "faceMale", "faceFemale"], ["Kafa Biçimi", "headShapeMale", "headShapeFemale"], ["Çene Çizgisi", "chinOutlineMale", "chinOutlineFemale"]],
	"Göz": [["Göz Yüksekliği", "eyePosUp", "eyePosDown"], ["Göz Arası", "eyePosOut", "eyePosIn"], ["Göz Eni", "eyeSizeX", "eyeSizeXShrink"], ["Göz Boyu", "eyeSizeY", "eyeSizeYShrink"],
		["Göz Eğimi", "eyeRotateOuter", "eyeRotateInner"], ["Dış Köşe", "eyeOutsideUp", "eyeOutsideDown"], ["Göz Ortası", "eyeCenterUp", "eyeCenterDown"], ["İç Köşe", "eyeInsideUp", "eyeInsideDown"],
		["Düşük Göz", "eyeDrooping", ""], ["Yarım Bakış", "eyeJitome", ""], ["Üst Kapak Düzlüğü", "eyelidStraightUpper", ""], ["Alt Kapak Düzlüğü", "eyelidStraightLower", ""],
		["İç Köşe Kıvrımı", "eyeInsideSuppressCurve", ""], ["Erkeksi Göz", "eyeShapeMale", "eyeShapeFemale"], ["İris Eni", "eyeIrisScaleXMag", "eyeIrisScaleXShrink"],
		["İris Boyu", "eyeIrisScaleYMag", "eyeIrisScaleYShrink"], ["Bakış Yukarı", "gazeUpward", "gazeDownward"], ["Bakış Dışa", "gazeOutside", "gazeInside"]],
	"Kaş": [["Kaş Yüksekliği", "eyebrowUp", "eyebrowDown"], ["Kaş Arası", "eyebrowSeparate", "eyebrowGather"], ["Kaş Kalkıklığı", "eyebrowRise", "eyebrowDrooping"],
		["Kaş Eğimi", "eyebrowRotateOuter", "eyebrowRotateInner"], ["Kaş Eni", "eyebrowSizeX", "eyebrowSizeXShrink"], ["Kaş Kalınlığı", "eyebrowSizeY", "eyebrowSizeYShrink"],
		["Kaş Öne", "eyebrowForward", "eyebrowBackward"], ["Erkeksi Kaş", "eyebrowShapeMale", "eyebrowShapeFemale"]],
	"Burun": [["Burun Yüksekliği", "noseUp", "noseDown"], ["Burun Eni", "noseWide", ""], ["Burun Boyu", "noseBig", "noseSmall"], ["Burun Kökü", "noseRootLow", ""],
		["Burun Kavisi", "noseCurve", ""], ["Burun Sırtı", "noseBridgeWide", "noseBridgeNarrow"], ["Burun Kanadı", "noseWingWide", "noseWingNarrow"],
		["Burun Ucu", "noseBottomUp", "noseBottomDown"], ["Burun Ucu Öne", "noseBottomForward", "noseBottomBackward"], ["Burnun Tümü", "noseWholeUp", "noseWholeDown"],
		["Erkeksi Burun", "noseShapeMale", "noseShapeFemale"]],
	"Ağız": [["Ağız Yüksekliği", "mouthUp", "mouthDown"], ["Ağız Eni", "mouthWide", "mouthNarrow"], ["Ağız Köşesi", "mouthCornerUp", "mouthCornerDown"],
		["Ağız Öne", "mouthForward", "mouthBackward"], ["Erkeksi Ağız", "mouthShapeMale", "mouthShapeFemale"]],
	"Kulak": [["Kulak Boyu", "earScaleMag", "earScaleShrink"], ["Kulak Ucu", "earTipUp", "earTipDown"], ["Kulak Ucu Eni", "earTipWide", ""],
		["Kulak Duruşu", "earStandUp", "earLieDown"], ["Yuvarlak Kulak", "earRound", ""]],
}
## bölüm -> [ [etiket, kategori] ] doku / hazır parça seçicileri
const PART_PICKS := {
	"Yüz": [["Yüz Şekli", "FaceShape"], ["Yanak", "Cheek"]],
	"Göz": [["Göz Çevresi", "EyeSurrounding"], ["İris", "Iris"], ["Göz Parıltısı", "EyeHighlight"], ["Göz Akı", "EyeWhite"], ["Kirpik", "Eyelash"], ["Göz Çizgisi", "Eyeline"]],
	"Kaş": [["Kaş", "Eyebrow"]],
	"Burun": [["Burun", "Nose"], ["Burun Işığı", "NoseLighting"]],
	"Ağız": [["Ağız İçi", "Mouth"], ["Dudak", "Lip"], ["Ağız Çizgisi", "MouthLine"]],
	"Kulak": [["Kulak", "Ear"]],
}
## beden: [etiket, anahtar]
const BODY := [["Boy", "h"], ["Baş", "head"], ["Boyun", "neck"], ["Omuz", "sh"], ["Göğüs", "bust"], ["Bel", "waist"], ["Kol Kalınlığı", "arm"], ["Bacak Kalınlığı", "leg"], ["Bacak Boyu", "legl"]]
## saç parçası seçicileri: [etiket, kategori]
const HAIR_PICKS := [["Ön Saç", "Front"], ["Arka Saç", "Back"], ["Yan Saç", "Sideburns"], ["Bağlı Saç", "Tied"], ["Uçuşan Tutam", "Hanege"], ["Tepe Tutamı", "Ahoge"], ["Tam Saç", "AllHair"]]
const OPTIONAL := ["Cheek", "Lip", "NoseLighting", "MouthLine", "EyeSurrounding", "Nose", "Ear"]


## kaydırıcı çiftinin görünen değeri (-1..1)
static func pair_value(vr: Dictionary, pos: String, neg: String) -> float:
	var v := values(vr)
	return float(v.get(pos, 0.0)) - (float(v.get(neg, 0.0)) if neg != "" else 0.0)


static func set_pair(vr: Dictionary, pos: String, neg: String, x: float) -> void:
	var o: Dictionary = vr.get("s", {})
	o[pos] = maxf(x, 0.0) if neg != "" else maxf(x, 0.0)
	if neg != "":
		o[neg] = maxf(-x, 0.0)
	vr["s"] = o


## saç parçaları <-> "vh:" dizgesi
static func hair_parts_of(style: String) -> Dictionary:
	var d := {}
	if style.begins_with("vh:"):
		for k in style.substr(3).split("+", false):
			var c = k.split("/")[0]
			d[c] = k
	return d


static func hair_style_of(d: Dictionary) -> String:
	var ks := []
	for hp in HAIR_PICKS:
		if d.has(hp[1]) and String(d[hp[1]]) != "":
			ks.append(d[hp[1]])
	return "vh:" + "+".join(ks) if not ks.is_empty() else "kel"


# ------------------------------------------------------------------ dünya verisinden çeşit (köylü / düşman)
## erkeğe uygun kısa saç takımları: 37 takımın önden + arkadan ızgarası (_tmp/vroidx/hairsets.jpg) ile seçildi
const MALE_HAIRSETS := ["014", "015", "017", "019", "020", "025", "027", "031", "032", "033", "034", "037"]
const MALE_BACKS := ["AllHair/216", "AllHair/215", "Back/136", "Back/137", "Back/134", "Back/151", "Back/152", "Back/148", "Back/149", "Back/150", "Back/138"]
## (021/024/028/029'un göğse inen yan saçları veriden silindi; takımlar artık düzgün)
const NPC_SKIP_HAIRSETS := []


## kişinin tohumundan (ad / yüz kimliği) yüz takımı + küçük kişisel sapmalar; erkek: yüz erkeksi
static func random_vr(seed_s: String, gender: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_s + "|vr")
	var vr := {"p": {}, "s": {}, "b": {}}
	var fs: Array = sets("FaceSet").keys().filter(func(k): return not String(k).begins_with("Preset"))
	fs.sort()
	if fs.is_empty():
		return vr
	apply_set(vr, "FaceSet", fs[rng.randi() % fs.size()])
	var es: Array = sets("EyeSet").keys().filter(func(k): return not String(k).begins_with("Preset"))
	es.sort()
	if not es.is_empty() and rng.randf() < 0.5:
		apply_set(vr, "EyeSet", es[rng.randi() % es.size()])
	var s: Dictionary = vr["s"]
	if gender == "m":
		var p: Dictionary = vr["p"]
		p["FaceShape"] = ["Preset_M", "014", "016"][rng.randi() % 3]
		for k in ["faceMale", "eyeShapeMale", "eyebrowShapeMale", "noseShapeMale", "mouthShapeMale", "headShapeMale", "chinOutlineMale"]:
			s[k] = rng.randf_range(0.6, 1.0)
		for k in ["faceFemale", "eyeShapeFemale", "eyebrowShapeFemale", "noseShapeFemale", "mouthShapeFemale", "headShapeFemale", "chinOutlineFemale"]:
			s[k] = 0.0
		p["Eyebrow"] = ["Preset_M", "Default"][rng.randi() % 2] if rng.randf() < 0.5 else String(p.get("Eyebrow", "Preset_M"))
		p["Eyeline"] = "Preset_M"
		p["Eyelash"] = "Default"
		p.erase("Cheek")
		p.erase("Lip")
	# iki üç belirgin kişisel özellik (hepsi ortalama kalmasın)
	var gk := ["Göz", "Kaş", "Burun", "Ağız", "Yüz"]
	for t in 3:
		var g: Array = GROUPS[gk[rng.randi() % gk.size()]]
		var pr: Array = g[rng.randi() % g.size()]
		if String(pr[0]).begins_with("Erkeksi"):
			continue
		set_pair(vr, pr[1], pr[2], rng.randf_range(-0.5, 0.5) if pr[2] != "" else rng.randf_range(0.0, 0.5))
	var b: Dictionary = vr["b"]
	for bp in BODY:
		b[bp[1]] = snappedf(rng.randf_range(-0.35, 0.35), 0.05)
	return vr


## NPC saçı: erkek kısa takım ya da ön+kısa arka; kadın 37 takımdan
static func random_hair(seed_s: String, gender: String) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_s + "|vh")
	if gender == "m":
		if rng.randf() < 0.6:
			return hair_set(MALE_HAIRSETS[rng.randi() % MALE_HAIRSETS.size()])
		var fr := []
		for k in MALE_HAIRSETS:
			for pth in sets("HairSet").get(k, []):
				if String(pth).contains("/Front/"):
					fr.append(String(pth).replace("Hair/N00/", ""))
		var bk: String = MALE_BACKS[rng.randi() % MALE_BACKS.size()]
		return "vh:" + bk if bk.begins_with("AllHair") else "vh:%s+%s" % [fr[rng.randi() % fr.size()], bk]
	var hs: Array = sets("HairSet").keys().filter(func(k): return not (k in NPC_SKIP_HAIRSETS))
	hs.sort()
	return hair_set(hs[rng.randi() % hs.size()])


static func cat_parts_hair(c: String) -> Array:
	return load("res://scripts/actors/vroid_hair.gd").parts(c)


## Konuşma ağzı: şablon yüzün "A" şeklinin köşe kaymaları (yüzey köşe sırasıyla). Godot şekli mutlak konum da verebilir
## (içe aktarıcıya göre): çoğu köşe taban konumuna eşitse mutlak sayılır, taban çıkarılır.
static func talk_delta(mesh: Mesh, si: int, bi: int, vv: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	if bi < 0 or not (mesh is ArrayMesh):
		return out
	var memo: Dictionary = mesh.get_meta("_talk", {}) if mesh.has_meta("_talk") else {}
	if memo.has(si):
		return (memo[si] as PackedVector3Array).duplicate()
	var bs: Array = (mesh as ArrayMesh).surface_get_blend_shape_arrays(si)
	if bi < bs.size() and bs[bi] is Array and (bs[bi] as Array).size() > Mesh.ARRAY_VERTEX and bs[bi][Mesh.ARRAY_VERTEX] is PackedVector3Array:
		var bv: PackedVector3Array = bs[bi][Mesh.ARRAY_VERTEX]
		if bv.size() == vv.size():
			var same := 0
			for k in bv.size():
				if bv[k].distance_squared_to(vv[k]) < 1e-12:
					same += 1
			var absolute := same * 2 > bv.size()
			out.resize(bv.size())
			for k in bv.size():
				out[k] = bv[k] - vv[k] if absolute else bv[k]
	memo[si] = out
	mesh.set_meta("_talk", memo)
	return out.duplicate()


## add_surface_from_arrays için konuşma şekli dizisi: Godot 4.7 göreli kipte KAYMA bekler (mutlak konum verilince yüz 1.8 kat
## büyüyordu); normaller tabandan
static func talk_arrs(a: Array, td: PackedVector3Array) -> Array:
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var vv := PackedVector3Array()
	vv.resize(n)
	for k in mini(n, td.size()):
		vv[k] = td[k]
	b[Mesh.ARRAY_VERTEX] = vv
	b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]   # sıfır normal sıkıştırmada rastgele yöne dönüyor (yüz ışığı bozuldu): taban normali
	return [b]
