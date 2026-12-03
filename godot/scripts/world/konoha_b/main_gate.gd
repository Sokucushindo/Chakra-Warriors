extends RefCounted
## Konoha Ana Kapısı (A-Un / 阿吽の門), elle modellenmiş. Kaynaklar (_tmp/bld/main_gate/ref/):
##  - Hana_arrives_in_Konoha.png (dıştan): dikey tahta kaplı kapı binası, dikdörtgen açıklık, üstünde kemerli üst kenarlı beyaz levha
##    "忍 [yaprak amblemi] 忍", levhanın iki yanında kemerli gömme panolar, dışa açılan iki açık yeşil tahta kanat (yatay kuşaklı),
##    sol kanatta kırmızı "あ", sağ kanatta kırmızı "ん" (hiragana; kanonda kanatlarda kanji değil hiragana yazılı).
##  - Naruto_and_jiraiya_leaving.png (içten): kahve dikey tahta sur cephesi, açıklık çevresinde perçinli gri çelik dikme + yaprak
##    kıvrımı işli çelik lento, cephenin önünde yukarı çıkıp çatıya kıvrılan kalın gri borular, ipli turuncu kiremit sırası çatı,
##    açıklığın içte solunda (dışarı bakınca) küçük sarı tahta nöbetçi kulübesi (kiremitli çatı, önü açık masa).
##  - Ada_Enters_Konoha.png (manga, kulübe içi): tahta duvar önünde uzun nöbetçi masası.
##
## Yerel çerçeve: u = sur boyunca (dışarıdan kapıya bakınca soldan sağa), v = dışarı (+) / köy içi (-), y yukarı (taban = zemin).
## İki giriş:
##  - place(b, ang, r, gap_deg): village_gate ile aynı yerleşim (köy merkezine göre açı 0 = kuzey, yarıçap r, sur boşluğu gap_deg).
##    Konoha güney kapısı için: MainGate.place(b, 180.0, R, 2.4) (_aun_gate'in yerine). b.yoff'a dokunmaz (village_gate gibi).
##  - build(b, x, n, dn): önizleme sarmalayıcısı (prev.sh). dn = dış yüzün baktığı yön (-1 güney: köyün güney kapısı).
##
## BAĞLANTI NOKTALARI (yerel u, v; ang = 180 iken u = x, v = -(n - gn), gn = -R): eski _aun_gate ile aynı yerde
##  - açıklık: u -11..11, y 0..20 (yürünür, yol geçer), sur boşluğu kapı binasıyla kapanır: u ±(yarı boşluk + 2), v -4.5..4.5
##  - nöbetçi kulübesi (masa, katı): merkez u 40, v -22 (eski (40, gn+22)); masa ön kenarı v -19.4, önü kapıya bakar (+v)
##    -> "[F] Kapı nöbetçisiyle konuş" tetikleyicisi eski yerinde kalır: u 40, v -17 (build_konoha _act)
##  - bekçiler u ±15, v -9; fenerler u ±13, v -16; flamalar u ±32, v -12 (build_konoha yerleştirir, değişmedi)

static var _b: Builder
static var _xf: Transform3D
static var _yaw := 0.0      # _collide yaw'ı (kapı binasının çerçevesi)
static var _wh := 32.6      # kapı binası yarı genişliği (sur ucunu örter)
static var _hb := 30.0      # gövde üstü

static var OW := 11.0       # açıklık yarı genişliği (yan kapıda 7)
static var OH := 20.0       # açıklık yüksekliği (yan kapıda 14)
static var SIDE := false    # yan kapı: あ/ん, 忍 ve kulübe yok, levhada yalnız yaprak
static var PW := 10.6       # dış levha yarı genişliği
const FR := 1.4             # çelik çerçeve dikmesi
const D := 4.5              # kapı binası yarı derinliği (sur 5 m: ±2.5)
const DOOR_OPEN := 72.0     # kanatların dışa açılma açısı (derece)
const SOFT_MIN := 0.3
const LAMP := Color(1.0, 0.85, 0.5)   # Builder.LANTERN_GLOW: gece yanar

const PLANK := Color(0.56, 0.4, 0.3)
const PLANK_D := Color(0.4, 0.28, 0.21)
const STEEL := Color(0.55, 0.58, 0.6)
const STEEL_D := Color(0.38, 0.4, 0.43)
const STONE := Color(0.7, 0.68, 0.64)
const DOOR_G := Color(0.47, 0.7, 0.46)
const DOOR_GD := Color(0.3, 0.5, 0.33)
const RED := Color(0.74, 0.13, 0.11)
const ROOF_O := Color(0.82, 0.52, 0.24)
const ROOF_OD := Color(0.62, 0.36, 0.17)
const ROPE := Color(0.52, 0.2, 0.15)
const PLAQUE := Color(0.9, 0.88, 0.82)
const INK := Color(0.52, 0.14, 0.3)
const BOOTH := Color(0.82, 0.66, 0.34)
const BOOTH_D := Color(0.6, 0.46, 0.22)


## köy kurulumu: village_gate ile aynı yerleşim mantığı
static func place(b: Builder, ang: float, r: float, gap_deg: float) -> void:
	_kind(false)
	var a := deg_to_rad(ang)
	var c := Vector2(r * sin(a), r * cos(a))
	var half := gap_deg / 360.0 * TAU * r * 0.5 if gap_deg > 0.0 else 30.0
	var g := b._ground_off(c.x, c.y, half + 4.0)
	_make(b, ang, c.x, c.y, g.x, half)


## önizleme sarmalayıcısı (prev.sh): dn = dış yüzün yönü
static func build(b: Builder, x: float, n: float, dn: float) -> void:
	_kind(false)
	_make(b, 180.0 if dn < 0.0 else 0.0, x, n, 0.0, 2.4 / 360.0 * TAU * 1460.0 * 0.5)


## yan kapı (ana kapının küçük kardeşi): village_gate ile aynı yerleşim; Konoha'da gap_deg 1.6
static func side(b: Builder, ang: float, r: float, gap_deg: float) -> void:
	_kind(true)
	var a := deg_to_rad(ang)
	var c := Vector2(r * sin(a), r * cos(a))
	var half := gap_deg / 360.0 * TAU * r * 0.5 if gap_deg > 0.0 else 20.0
	var g := b._ground_off(c.x, c.y, half + 4.0)
	_make(b, ang, c.x, c.y, g.x, half)
	_kind(false)


## önizleme / düz zemin: yan kapı (village_wall önizlemesi kullanır)
static func side_flat(b: Builder, ang: float, cx: float, cn: float, y0: float, half: float) -> void:
	_kind(true)
	_make(b, ang, cx, cn, y0, half)
	_kind(false)


static func _kind(side_gate: bool) -> void:
	SIDE = side_gate
	OW = 7.0 if side_gate else 11.0
	OH = 14.0 if side_gate else 20.0
	PW = 6.4 if side_gate else 10.6


static func _make(b: Builder, ang: float, cx: float, cn: float, y0: float, half: float) -> void:
	_b = b
	var a := deg_to_rad(ang)
	# yerel (u, y, v) -> dünya: v = dışarı (köy merkezinden uzak), u = sağ el (dışarıdan bakınca)
	var out := Vector3(sin(a), 0, -cos(a))
	var uu := Vector3(-cos(a), 0, -sin(a))
	_xf = Transform3D(Basis(uu, Vector3.UP, out), b.w(Vector3(cx, y0, cn)))
	_yaw = 180.0 - ang
	_wh = half + 2.0
	_hb = maxf(30.0, 28.0 - y0 + 2.0)   # sur tepesi yerel y 28: kapı binası her zaman surdan yüksek
	_body()
	_frame()
	_plaque()
	_roof()
	_pipes()
	for sg in [-1.0, 1.0]:
		_door(sg)
	_lamps()
	if not SIDE:
		_booth()
	_collision()


# ------------------------------------------------------------------ yardımcılar
static func _P(u: float, y: float, v: float) -> Vector3:
	return _xf * Vector3(u, y, v)


## yumuşak kenarlı kutu (BRIEF): ana kütle 0.15-0.35 seg 2, uzun kiriş / levha 0.03-0.2, küçük parça 0.02-0.06; < 4.5 cm düz
static func _bx(c: Vector3, size: Vector3, col: Color, rot := Basis.IDENTITY, xf := Transform3D()) -> void:
	var t := _xf * xf
	var wp := t * c
	var mx := maxf(size.x, maxf(size.y, size.z))
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _b._mb(wp, mx)
	if mn < 0.045 or mx < SOFT_MIN:
		mb.add_xf("box", Transform3D(t.basis * rot * Basis.from_scale(size), wp), col)
		return
	var r := 0.0
	var seg := 1
	if mn >= 0.25 and mx >= 3.0:
		r = clampf(mn * 0.2, 0.15, 0.35)
		seg = 2
	elif mx >= 2.0:
		r = clampf(mn * 0.18, 0.03, 0.2)
	else:
		r = clampf(mn * 0.18, 0.02, 0.06)
	mb.add_soft(wp, size, r, col, t.basis * rot, seg)


static func _prim(kind: String, c: Vector3, size: Vector3, col: Color, seg := 12, rot := Basis.IDENTITY) -> void:
	var wp := _xf * c
	_b._mb(wp, maxf(size.x, maxf(size.y, size.z))).add_xf(kind, Transform3D(_xf.basis * rot * Basis.from_scale(size), wp), col, seg)


## iki nokta arası silindir (boru); uçlar YEREL (u, y, v)
static func _pipe(p0: Vector3, p1: Vector3, r: float, col: Color, seg := 12) -> void:
	var d := p1 - p0
	var L := d.length()
	var yax := d / L
	var xax := yax.cross(Vector3.FORWARD if absf(yax.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var zax := xax.cross(yax)
	_prim("cyl", (p0 + p1) * 0.5, Vector3(r * 2.0, L, r * 2.0), col, seg, Basis(xax, yax, zax))


## cepheye paralel levha: hat Vector2(y, -u), kalınlık v boyunca, v = orta düzlem
const _FB := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
static func _slab_f(v: float, outline: PackedVector2Array, thick: float, col: Color, sz: float) -> void:
	var wp := _xf * Vector3(0, 0, v)
	_b._mb(wp, sz).add_slab(outline, thick, col, Transform3D(_xf.basis * _FB, wp))


## yan yüze paralel levha: hat Vector2(y, v), kalınlık u boyunca
static func _slab_u(u: float, outline: PackedVector2Array, thick: float, col: Color, sz: float) -> void:
	var wp := _xf * Vector3(u, 0, 0)
	_b._mb(wp, sz).add_slab(outline, thick, col, Transform3D(_xf.basis, wp))


## yazı: dünya noktası + dünya normali (yazının okunduğu yön)
static func _kjw(wp: Vector3, nrm: Vector3, t: String, size: float, col: Color) -> void:
	var o := _b.origin
	var p := Vector3(wp.x - o.x, wp.y - o.y - _b.yoff, -(wp.z - o.z))
	_b.kanji(p, t, size, col, rad_to_deg(atan2(-nrm.x, nrm.z)))


static func _col(c: Vector3, size: Vector3, tilt_deg := 0.0, yaw_off := 0.0) -> void:
	_b._collide(_xf * c, size, _yaw + yaw_off, Vector3(tilt_deg, 0, 0) if tilt_deg != 0.0 else Vector3.ZERO)


static func _arc_outline(w: float, h: float, rise: float, y0: float, seg: int) -> PackedVector2Array:
	# alt düz kenar, dik yanlar, yayvan kemerli üst kenar (hat: Vector2(y, -u))
	var ol := PackedVector2Array([Vector2(y0, w), Vector2(y0, -w)])
	for i in seg + 1:
		var t := float(i) / seg
		var u := lerpf(-w, w, t)
		ol.append(Vector2(y0 + h + rise * sin(PI * t), u))
	return ol


# ------------------------------------------------------------------ gövde: iki yan kütle + lento, dikey tahta kaplama
static func _body() -> void:
	var w := _wh - OW
	for sg in [-1.0, 1.0]:
		var uc: float = sg * (OW + w * 0.5)
		var mp := _P(uc, (_hb - 2.0) * 0.5, 0)   # yan kütle: köşe r 0.15 (çarpışma kutusu köşeye birebir otursun; sur ucunda açıkta)
		_b._mb(mp, _hb + 2.0).add_soft(mp, Vector3(w, _hb + 2.0, D * 2.0), 0.15, PLANK, _xf.basis, 2)
		_bx(Vector3(uc, 0.4, 0), Vector3(w, 2.8, D * 2.0 + 0.6), STONE)   # taş etek (y -1..1.8)
	_bx(Vector3(0, (OH + _hb) * 0.5, 0), Vector3(OW * 2.0 + 0.2, _hb - OH, D * 2.0), PLANK)
	# dikey tahta derzleri (iki yüz) + yatay kuşaklar
	for f in [-1.0, 1.0]:
		var fv: float = f * (D + 0.01)
		var u := -_wh + 0.45
		while u < _wh - 0.3:
			var in_open := absf(u) < OW + FR + 0.1
			var y_lo := OH + FR if in_open else 1.8
			_bx(Vector3(u, (y_lo + _hb - 0.2) * 0.5, fv), Vector3(0.07, _hb - 0.2 - y_lo, 0.04), PLANK_D)
			u += 0.9
		for hy in [8.0, 16.0, 24.0]:
			for sg in [-1.0, 1.0]:
				_bx(Vector3(sg * (OW + FR + (_wh - OW - FR) * 0.5), hy, f * (D + 0.06)), Vector3(_wh - OW - FR, 0.35, 0.12), PLANK_D)
		_bx(Vector3(0, OH + FR + (_hb - OH - FR) * 0.55, f * (D + 0.06)), Vector3(OW * 2.0 + FR * 2.0, 0.35, 0.12), PLANK_D)
		_bx(Vector3(0, _hb - 0.35, f * (D + 0.1)), Vector3(_wh * 2.0, 0.7, 0.2), PLANK_D)   # üst kuşak (saçak altı)
	# açıklık iç yüzleri (yan kütle yüzleri): çelik kaplama şeritleri
	for sg in [-1.0, 1.0]:
		for k in 4:
			_bx(Vector3(sg * (OW - 0.03), 0.9 + k * 5.4, 0), Vector3(0.06, 0.3, D * 2.0 - 0.4), STEEL_D)
	# tavan (lento altı) kirişleri
	for k in 4:
		_bx(Vector3(0, OH - 0.25, -D + 0.9 + k * (D * 2.0 - 1.8) / 3.0), Vector3(OW * 2.0, 0.5, 0.45), STEEL_D)
	# eşik: kanat rayları
	for f in [-1.0, 1.0]:
		_bx(Vector3(0, 0.03, f * (D - 0.4)), Vector3(OW * 2.0, 0.06, 0.3), STEEL_D)


# ------------------------------------------------------------------ çelik çerçeve: dikmeler + lento kirişi, perçin kuşakları
static func _frame() -> void:
	for f in [-1.0, 1.0]:
		var fv: float = f * (D + 0.3)
		for sg in [-1.0, 1.0]:
			var pu: float = sg * (OW + FR * 0.5)
			_bx(Vector3(pu, (OH + FR) * 0.5, fv), Vector3(FR, OH + FR, 0.6), STEEL)
			for k in 7:   # perçin kuşakları
				_bx(Vector3(pu, 1.5 + k * 3.0, f * (D + 0.62)), Vector3(FR - 0.2, 0.14, 0.04), STEEL_D)
			_bx(Vector3(pu, 0.35, fv), Vector3(FR + 0.3, 0.7, 0.9), STEEL_D)   # dikme ayağı
		_bx(Vector3(0, OH + FR * 0.5, fv), Vector3(OW * 2.0 + FR * 2.0, FR, 0.6), STEEL)
		for k in 9:
			_bx(Vector3(-OW + k * OW * 0.25, OH + FR * 0.5, f * (D + 0.62)), Vector3(0.14, FR - 0.3, 0.04), STEEL_D)
	# iç yüz lentosu: kıvrık yaprak işareti (içten görünen çelik kirişte)
	_leaf(Vector3(0, OH + FR * 0.5, -(D + 0.62)), -1.0, 0.55, STEEL_D)


## Konoha yaprak işareti: sarmal + yaprak ucu (çizgi parçaları); f = yüzün yönü (+1 dış, -1 iç), s = ölçek
static func _leaf(c: Vector3, f: float, s: float, col: Color) -> void:
	var w := 0.22 * s
	var prev := Vector2.ZERO
	var n := 34
	for i in n + 1:
		var t := float(i) / n
		var th := t * TAU * 1.75
		var rr := s * (0.12 + 0.88 * t)
		var p := Vector2(cos(th + PI * 0.5) * rr, sin(th + PI * 0.5) * rr)
		if i > 0:
			_stroke(c, prev, p, w, f, col)
		prev = p
	# yaprak ucu: sarmalın dış ucundan sağ üste sivri üçgen
	var tip := Vector2(1.55 * s, 1.25 * s)
	_stroke(c, prev, tip, w, f, col)
	_stroke(c, tip, Vector2(0.2 * s, 1.0 * s), w, f, col)


static func _stroke(c: Vector3, p0: Vector2, p1: Vector2, w: float, f: float, col: Color) -> void:
	var d := p1 - p0
	var L := d.length() + w * 0.6
	var ang := atan2(d.y, d.x)
	# yüzde (u, y) düzleminde döndür; dış yüzde u sağa, iç yüzde ayna
	var m := (p0 + p1) * 0.5
	var rot := Basis(Vector3(0, 0, 1), ang * f)
	_bx(c + Vector3(m.x * f, m.y, 0), Vector3(L, w, 0.04), col, rot)


# ------------------------------------------------------------------ dış levha: 忍 [yaprak] 忍 + yanlarda kemerli panolar
static func _plaque() -> void:
	var y0 := OH + FR + 0.7
	var v := D + 0.45
	_slab_f(v, _arc_outline(PW, 4.4, 1.0, y0 - 0.3, 16), 0.3, PLANK_D, PW * 2.0)   # koyu çerçeve
	_slab_f(v + 0.15, _arc_outline(PW - 0.6, 3.9, 0.9, y0, 16), 0.3, PLAQUE, PW * 2.0)
	_leaf(Vector3(0, y0 + 2.2, v + 0.33), 1.0, 1.25, INK)
	for sg in [-1.0, 1.0]:
		if not SIDE:
			_kjw(_P(sg * 6.2, y0 + 2.2, v + 0.34), _xf.basis.z, "忍", 3.4, INK)
		# yanda kemerli gömme pano
		var pu: float = sg * (PW + 3.9)
		var ol := PackedVector2Array()
		for p in _arc_outline(2.6, 5.0, 1.4, y0 - 0.4, 10):
			ol.append(Vector2(p.x, p.y - pu))
		_slab_f(D + 0.06, ol, 0.12, PLANK.lightened(0.12), 7.0)
	# iç yüzde de levha (içeriden çıkarken okunur; içte çelik lento üstünde)
	_slab_f(-(D + 0.2), _arc_outline(PW * 0.66, 3.0, 0.7, y0, 12), 0.25, PLAQUE.darkened(0.05), PW * 1.4)
	_leaf(Vector3(0, y0 + 1.6, -(D + 0.36)), -1.0, 0.9, INK)


# ------------------------------------------------------------------ çatı: yayvan beşik, turuncu kiremit sıraları, ip
static func _roof() -> void:
	var ye := _hb + 0.3
	var yr := _hb + 2.3
	var ve := D + 1.7
	var L := Vector2(ve, yr - ye).length() + 0.1
	var t := atan2(yr - ye, ve)
	var wr := _wh * 2.0 + 1.0
	for f in [-1.0, 1.0]:
		var rot := Basis(Vector3.RIGHT, t * f)
		var mid := Vector3(0, (ye + yr) * 0.5, f * ve * 0.5)
		_bx(mid, Vector3(wr, 0.3, L), ROOF_O, rot)
		var nrm := rot * Vector3.UP
		var k := 0
		var u := -wr * 0.5 + 0.3
		while u < wr * 0.5 - 0.2:   # kiremit oluk sıraları
			_bx(mid + nrm * 0.17 + Vector3(u, 0, 0), Vector3(0.12, 0.04, L), ROOF_OD, rot)
			u += 0.7
			k += 1
		for q in 4:   # yatay kiremit kademeleri
			var s := (q + 0.5) / 4.0 - 0.5
			var dl := rot * Vector3(0, 0, s * L)
			_bx(mid + nrm * 0.18 + dl, Vector3(wr, 0.04, 0.12), ROOF_OD, rot)
		_bx(Vector3(0, ye - 0.15, f * (ve + 0.02)), Vector3(wr + 0.1, 0.45, 0.18), ROOF_OD.darkened(0.2))   # alın tahtası
		# ip: saçak ağzı boyunca, bağ düğümleriyle
		_pipe(Vector3(-wr * 0.5, ye - 0.45, f * (ve + 0.15)), Vector3(wr * 0.5, ye - 0.45, f * (ve + 0.15)), 0.14, ROPE, 8)
		for j in 9:
			_bx(Vector3(-_wh + j * _wh * 0.25, ye - 0.45, f * (ve + 0.15)), Vector3(0.35, 0.4, 0.4), ROPE.darkened(0.15))
	_pipe(Vector3(-wr * 0.5 - 0.1, yr + 0.05, 0), Vector3(wr * 0.5 + 0.1, yr + 0.05, 0), 0.3, ROOF_OD, 10)   # mahya
	# beşik uçları (üçgen alınlık)
	for sg in [-1.0, 1.0]:
		_slab_u(sg * (_wh + 0.1), PackedVector2Array([Vector2(_hb - 0.05, -D), Vector2(_hb - 0.05, D), Vector2(yr - 0.1, 0)]), 0.3, PLANK, 10.0)


# ------------------------------------------------------------------ iç yüz boruları: yukarı çıkıp çatıya kıvrılır
static func _pipes() -> void:
	for pu in [-(OW + FR + 2.2), OW + FR + 2.2, -(_wh - 3.0), _wh - 3.0]:
		var v0 := -(D + 0.75)
		var top := _hb - 1.0
		_pipe(Vector3(pu, -0.5, v0), Vector3(pu, top, v0), 0.55, STEEL, 14)
		# dirsek: 4 parça, yarıçap 1.2, köy içinden dışa (çatının altına) döner
		var rc := 1.2
		var prev := Vector3(pu, top, v0)
		for i in 4:
			var th := PI * 0.5 * (i + 1) / 4.0
			var p := Vector3(pu, top + rc * sin(th), v0 + rc * (1.0 - cos(th)))
			_pipe(prev, p, 0.55, STEEL, 14)
			prev = p
		_pipe(prev, Vector3(pu, prev.y, -0.5), 0.55, STEEL, 14)
		for k in 5:   # ek bilezikleri + duvar kelepçesi
			var yk := 2.5 + k * (top - 3.0) / 4.0
			_prim("cyl", Vector3(pu, yk, v0), Vector3(1.32, 0.3, 1.32), STEEL_D, 14)
			_bx(Vector3(pu, yk + 0.6, -(D + 0.18)), Vector3(0.5, 0.25, 0.4), STEEL_D)
		_prim("cyl", Vector3(pu, 0.2, v0), Vector3(1.6, 0.4, 1.6), STEEL_D, 14)   # taban flanşı


# ------------------------------------------------------------------ kanatlar: dışa açık, yeşil tahta, kırmızı あ / ん
static func _door(sg: float) -> void:
	var beta := deg_to_rad(DOOR_OPEN) * sg
	var hinge := Vector3(sg * OW, 0, D + 0.35)
	var dxf := Transform3D(Basis(Vector3.UP, beta), hinge)
	var w := OW - 0.15
	var h := OH - 0.25
	var cu := -sg * (w * 0.5 + 0.1)
	_bx(Vector3(cu, h * 0.5 + 0.1, 0), Vector3(w, h, 0.6), DOOR_G, Basis.IDENTITY, dxf)
	for f in [-1.0, 1.0]:
		var ft: float = f * 0.31
		var k := 1
		while k * 0.85 < w - 0.3:   # dikey tahta derzleri
			_bx(Vector3(-sg * (0.1 + k * 0.85), h * 0.5 + 0.1, ft), Vector3(0.06, h - 0.4, 0.03), DOOR_GD, Basis.IDENTITY, dxf)
			k += 1
		for hy in [0.9, h * 0.36, h * 0.68, h - 0.5]:   # yatay kuşaklar
			_bx(Vector3(cu, hy, f * 0.36), Vector3(w - 0.1, 0.45, 0.12), DOOR_GD, Basis.IDENTITY, dxf)
		for e in [0.35, w - 0.15]:   # kenar dikmeleri
			_bx(Vector3(-sg * (0.1 + e), (h - 0.4) * 0.5 + 0.1, f * 0.36), Vector3(0.45, h - 0.4, 0.12), DOOR_GD, Basis.IDENTITY, dxf)   # üst 0.4 m yalnız levha
		# kırmızı hiragana: sol kanat (dışarıdan) あ, sağ ん; iki yüzde
		var wpk := (_xf * dxf) * Vector3(cu, h * 0.5 + 0.6, f * 0.44)
		var nrm := ((_xf.basis * dxf.basis) * Vector3(0, 0, f)).normalized()
		if not SIDE:
			_kjw(wpk, nrm, "あ" if sg < 0.0 else "ん", 8.5, RED)
	# menteşe kutuları
	for hy in [2.0, h * 0.5, h - 2.0]:
		_bx(Vector3(0, hy, 0), Vector3(0.6, 0.9, 0.8), STEEL_D, Basis.IDENTITY, dxf)
	_b._collide(_xf * dxf * Vector3(cu + sg * 0.1, h * 0.5 + 0.1, 0), Vector3(w - 0.2, h, 0.6), _yaw + rad_to_deg(beta))   # serbest uç yuvarlak köşe payı
	_b._collide(_xf * dxf * Vector3(cu + sg * 0.1, (h - 0.4) * 0.5 + 0.1, 0), Vector3(w - 0.1, h - 0.4, 0.82), _yaw + rad_to_deg(beta))   # kuşak / dikme kabartması


# ------------------------------------------------------------------ gece lambaları (çerçeve dikmelerinde, iki yüz)
static func _lamps() -> void:
	# çerçeve dikmelerinin dış kenarında kolla asılı büyük kâğıt fenerler (gece yanar), iki yüzde
	for f in [-1.0, 1.0]:
		for sg in [-1.0, 1.0]:
			var pu: float = sg * (OW + FR + 1.3)
			var arm := 1.5
			_bx(Vector3(pu, 10.2, f * (D + arm * 0.5)), Vector3(0.2, 0.2, arm), STEEL_D)      # kol
			_bx(Vector3(pu, 10.0, f * (D + 0.12)), Vector3(0.5, 0.7, 0.24), STEEL_D)          # duvar plakası
			_bx(Vector3(pu, 9.75, f * (D + arm - 0.1)), Vector3(0.05, 0.55, 0.05), STEEL_D)  # askı
			var lxf := Transform3D(_xf.basis, _P(pu, 9.5, f * (D + arm - 0.1)))
			var lmb := _b._mb(lxf.origin, 3.0)
			LazyFx.g("Furni").chochin(lmb, lmb, lxf, 3.2, LAMP, RED)


# ------------------------------------------------------------------ nöbetçi kulübesi (içeride, dışarı bakınca solda; önü kapıya)
static func _booth() -> void:
	var bu := 40.0
	var bv := -22.0
	var bw := 10.0
	var bd := 5.0
	var wh := 3.0
	var front := bv + bd * 0.5   # -19.5
	_bx(Vector3(bu, 0.15, bv), Vector3(bw + 0.4, 0.3, bd + 0.4), STONE)   # döşeme
	_bx(Vector3(bu, 0.3 + wh * 0.5, bv - bd * 0.5 + 0.1), Vector3(bw, wh, 0.2), BOOTH)   # arka duvar
	for sg in [-1.0, 1.0]:
		_bx(Vector3(bu + sg * (bw * 0.5 - 0.1), 0.3 + wh * 0.5, bv), Vector3(0.2, wh, bd), BOOTH)   # yan duvar
	# ön: alçak tezgâh duvarı + masa levhası + dikmeler
	_bx(Vector3(bu, 0.3 + 0.45, front - 0.1), Vector3(bw - 0.4, 0.9, 0.2), BOOTH)
	_bx(Vector3(bu, 1.24, front - 0.25), Vector3(bw - 0.2, 0.08, 0.9), BOOTH_D)   # masa (dışa taşar)
	for pu in [-bw * 0.5 + 0.1, 0.0, bw * 0.5 - 0.1]:
		_bx(Vector3(bu + pu, 0.3 + wh * 0.5, front - 0.1), Vector3(0.22, wh, 0.22), BOOTH_D)
	# tahta derzleri (arka / yanlar / tezgâh)
	for k in 11:
		_bx(Vector3(bu - bw * 0.5 + 0.5 + k * 0.9, 0.3 + wh * 0.5, bv - bd * 0.5 + 0.22), Vector3(0.05, wh - 0.1, 0.03), BOOTH_D)
		_bx(Vector3(bu - bw * 0.5 + 0.5 + k * 0.9, 0.75, front + 0.01), Vector3(0.05, 0.85, 0.03), BOOTH_D)
	for sg in [-1.0, 1.0]:
		for k in 5:
			_bx(Vector3(bu + sg * (bw * 0.5 + 0.01), 0.3 + wh * 0.5, bv - bd * 0.5 + 0.6 + k * 0.95), Vector3(0.03, wh - 0.1, 0.04), BOOTH_D)
	# çatı: öne / arkaya eğimli yayvan beşik, kiremit sıraları
	var ye := 0.3 + wh + 0.05
	var yr := ye + 0.9
	var ve := bd * 0.5 + 0.8
	var L := Vector2(ve, yr - ye).length() + 0.05
	var t := atan2(yr - ye, ve)
	for f in [-1.0, 1.0]:
		var rot := Basis(Vector3.RIGHT, t * f)
		var mid := Vector3(bu, (ye + yr) * 0.5, bv + f * ve * 0.5)
		_bx(mid, Vector3(bw + 1.4, 0.16, L), ROOF_O, rot)
		var nrm := rot * Vector3.UP
		for k in 16:
			_bx(mid + nrm * 0.1 + Vector3(-bw * 0.5 - 0.5 + k * 0.75, 0, 0), Vector3(0.08, 0.04, L), ROOF_OD, rot)
		_bx(Vector3(bu, ye - 0.1, bv + f * (ve - 0.06)), Vector3(bw + 1.5, 0.22, 0.1), ROOF_OD.darkened(0.2))   # alın: saçak ucunun altında
	_pipe(Vector3(bu - bw * 0.5 - 0.75, yr + 0.02, bv), Vector3(bu + bw * 0.5 + 0.75, yr + 0.02, bv), 0.14, ROOF_OD, 8)
	for sg in [-1.0, 1.0]:
		_slab_u(bu + sg * (bw * 0.5 - 0.05), PackedVector2Array([Vector2(ye - 0.02, bv - bd * 0.5), Vector2(ye - 0.02, bv + bd * 0.5), Vector2(yr - 0.08, bv)]), 0.2, BOOTH, 6.0)
	# içi: iki tabure, masa üstünde kâğıt / defter, tavanda lamba (gece yanar), önde kâğıt fener
	for k in 2:
		var su := bu - 2.0 + k * 4.0
		_prim("cyl", Vector3(su, 0.3 + 0.3, front - 1.3), Vector3(0.5, 0.6, 0.5), BOOTH_D, 10)
	for k in 3:
		_bx(Vector3(bu - 3.0 + k * 2.6, 1.3, front - 0.3), Vector3(0.6, 0.03, 0.45), Color(0.95, 0.94, 0.9))
	_bx(Vector3(bu + 1.4, 1.33, front - 0.35), Vector3(0.5, 0.1, 0.35), Color(0.3, 0.36, 0.55))
	_bx(Vector3(bu, 0.3 + wh - 0.15, bv), Vector3(1.6, 0.08, 0.5), LAMP)   # tavan lambası
	_bx(Vector3(bu, 0.3 + wh - 0.08, bv), Vector3(1.75, 0.06, 0.6), BOOTH_D)
	var lxf := Transform3D(_xf.basis, _P(bu - bw * 0.5 - 0.35, ye - 0.25, front + 0.3))
	var lmb := _b._mb(lxf.origin, 1.0)
	LazyFx.g("Furni").chochin(lmb, lmb, lxf, 1.4, LAMP, RED)
	# tabela levhası (yazısız; çatı alnında)
	_bx(Vector3(bu, ye + 0.25, front + 0.85), Vector3(3.2, 0.6, 0.08), PLAQUE)


# ------------------------------------------------------------------ çarpışma
static func _collision() -> void:
	var w := _wh - OW
	for sg in [-1.0, 1.0]:
		# uç köşeler yumuşak (r 0.35): kutu uçta 0.15 içeride, derinlik görünenle aynı (köşeyi sıyıran ışın görünmez duvar vermesin)
		_col(Vector3(sg * (OW + (w - 0.2) * 0.5), (_hb - 2.0) * 0.5, 0), Vector3(w - 0.2, _hb + 2.0, D * 2.0 - 0.2))
		_col(Vector3(sg * (OW + (w - 0.2) * 0.5), 0.3, 0), Vector3(w - 0.2, 2.6, D * 2.0 + 0.4))   # taş etek (üst kenarı yuvarlak: 0.2 aşağıda biter)
	_col(Vector3(0, (OH + _hb) * 0.5, 0), Vector3(OW * 2.0 + 0.2, _hb - OH, D * 2.0 + 0.05))
	for f in [-1.0, 1.0]:   # çelik çerçeve (dikmeler + lento) iki yüzde
		for sg in [-1.0, 1.0]:
			_col(Vector3(sg * (OW + FR * 0.5), (OH + FR) * 0.5, f * (D + 0.3)), Vector3(FR - 0.1, OH + FR, 0.55))
			_col(Vector3(sg * (OW + FR * 0.5), 0.35, f * (D + 0.3)), Vector3(FR + 0.25, 0.7, 0.85))   # dikme ayağı
		_col(Vector3(0, OH + FR * 0.5, f * (D + 0.3)), Vector3(OW * 2.0 + FR * 2.0, FR, 0.65))
	# dış levha
	_col(Vector3(0, OH + FR + 0.7 + 2.6, D + 0.5), Vector3(PW * 2.0 - 0.2, 5.6, 0.75))
	_col(Vector3(0, OH + FR + 0.7 + 1.8, -(D + 0.2)), Vector3(PW * 1.32, 3.6, 0.3))
	# çatı (iki eğik levha) + alınlıklar
	var ye := _hb + 0.3
	var yr := _hb + 2.3
	var ve := D + 1.7
	var L := Vector2(ve, yr - ye).length() + 0.1
	var t := rad_to_deg(atan2(yr - ye, ve))
	for f in [-1.0, 1.0]:
		_col(Vector3(0, (ye + yr) * 0.5 - 0.08, f * (ve + 0.3) * 0.5), Vector3(_wh * 2.0 + 1.0, 0.5, L + 0.3), t * f)   # alın tahtası + ip dahil
	# borular
	for pu in [-(OW + FR + 2.2), OW + FR + 2.2, -(_wh - 3.0), _wh - 3.0]:
		_b._collide_cyl(_P(pu, (_hb - 1.5) * 0.5, -(D + 0.75)), 0.53, _hb - 0.5)   # 14 kenarlı borunun iç yarıçapı
	if SIDE:
		return
	# nöbetçi kulübesi (katı masa + duvarlar + çatı)
	var bu := 40.0
	var bv := -22.0
	var front := bv + 2.5
	_col(Vector3(bu, 0.15, bv), Vector3(10.4, 0.3, 5.4))
	_col(Vector3(bu, 1.8, bv - 2.4), Vector3(10.0, 3.0, 0.25))
	for sg in [-1.0, 1.0]:
		_col(Vector3(bu + sg * 4.9, 1.8, bv), Vector3(0.25, 3.0, 5.0))
	_col(Vector3(bu, 0.65, front - 0.35), Vector3(9.6, 1.3, 0.7))   # tezgâh + masa (katı; ön yüz görünen tezgâh duvarıyla aynı)
	for pu in [-4.9, 0.0, 4.9]:
		_col(Vector3(bu + pu, 1.8, front - 0.1), Vector3(0.24, 3.0, 0.24))
	var bye := 3.35
	var byr := bye + 0.9
	var bve := 3.3
	var bL := Vector2(bve, byr - bye).length() + 0.05
	var bt := rad_to_deg(atan2(byr - bye, bve))
	for f in [-1.0, 1.0]:
		_col(Vector3(bu, (bye + byr) * 0.5, bv + f * (bve - 0.04) * 0.5), Vector3(11.3, 0.16, bL - 0.04), bt * f)   # görünen levhayla aynı kalınlık, uçtan 4 cm içeride
