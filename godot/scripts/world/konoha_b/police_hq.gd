extends RefCounted
## Konoha Askerî Polis Birliği karargâhı (Uchiha polisi), elle modellenmiş. Kaynak: refs/konoha/Konoha_Military_Police_Force.png
## (ön cephe: geniş 3 basamak, 4 silindir sütun, tuğla rengi dikişli sac saçak, zemin katta mavi çerçeveli cam kapılar + küçük saçaklı
## vitrin + mor-mavi dikey kaplama alt bandı; saçak üstünde açık hardal kat bandı ve ikinci tuğla saçak; üstte yarım elips kemer
## cephe, iki yanında içe gömük yuvarlak lomboz (koyu camlı kubbe); ortada üstü yuvarlak açık renk kule: 3x5 ızgara pencere,
## "木ノ葉警務部隊" yazısı, tepede teal dört köşeli yıldız içinde Uchiha yelpazesi; solda arkaya eğimle yükselen kütle + çatı korkuluğu),
## _tmp/bld/police_hq/ref/Military_Police_Symbol.svg (amblem oranları: yıldız uçları ±1, iç köşeler ±1/3; renk #427b8f).
##
## Yerel çerçeve: u = cephe boyunca (sokaktan bakınca soldan sağa), v = caddeye doğru (ön), y yukarı; dünya: x + s*u, n + dn*v, s = -dn.
## Merkez / yön mantığı eski SpecialBuildings.police_hq ile aynı: (x, nc) gövde merkezi, gövde 28 x 16, ön yüz nc + dn*8, kaide 0.6.
## ÇAĞRI: build_konoha'daki gibi dn = +1 (ön cephe kuzeye, Uchiha kapısına giden caddeye bakar). b.yoff'u çağıran ayarlar
## (eski fonksiyon b.yoff = _g(b, x, nc) yapıyordu: bağlarken bunu çağıran tarafta yap).
##
## BAĞLANTI NOKTALARI (yerel, v = dn yönünde metre):
##  - ön cephe (gövde) v = 7.0; sütun sırası v = 9.6; veranda döşemesi y 0.6, v -8..10.0; basamaklar v 10.0..11.8 (y 0.6 -> 0)
##  - eski "pon" = nc + dn*8 (ön yüz): bekçi noktaları pon + 4.6 = v 12.6 (basamakların hemen önü, sokakta) -> değişmedi
##  - kapılar: sol çift cam kapı u -5.6, sağ kapı u 5.6 (girilmez, düz cephe; gövde dolu çarpışma)
##  - ayak izi: u -14.6..14.6, v -8.6..11.8; en yüksek nokta kule amblemi ~ y 17.6

static var _b: Builder
static var _xf: Transform3D
static var _yaw := 0.0
static var _x := 0.0
static var _n := 0.0
static var _dn := 1.0
static var _s := -1.0

const OCHRE := Color(0.84, 0.66, 0.45)
const OCHRE_L := Color(0.93, 0.8, 0.58)
const OCHRE_D := Color(0.66, 0.5, 0.34)
const CREAM := Color(0.97, 0.9, 0.66)
const BRICK := Color(0.56, 0.31, 0.27)
const BRICK_D := Color(0.42, 0.22, 0.2)
const VIOLET := Color(0.5, 0.5, 0.8)
const FRAME := Color(0.24, 0.42, 0.66)
const GLASS := Color(0.55, 0.72, 0.85)   # MB.WIN_KEY: gece yanar
const STONE := Color(0.74, 0.75, 0.78)
const TEAL := Color(0.26, 0.48, 0.56)

const FRONT := 7.0          # zemin kat ön yüzü
const W := 28.0
const BODY_TOP := 7.6       # gövde (iki kat) düz çatısı
const ARCH_A := 10.6        # kemer yarı genişliği
const ARCH_B := 6.4         # kemer yüksekliği (BODY_TOP üstü)
const ARCH_V0 := -4.0       # tonozun arka ucu
const ARCH_F := 7.5         # kemer cephe levhasının ön yüzü
const SOFT_MIN := 0.3
const LAMP := Color(1.0, 0.85, 0.5)   # Builder.LANTERN_GLOW: toon gölgelendiricisi gece yakar, gündüz kâğıt rengi


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	_b = b
	_x = x
	_n = n
	_dn = -1.0 if dn < 0.0 else 1.0
	_s = -_dn
	_yaw = 0.0 if _dn < 0.0 else 180.0
	_xf = Transform3D(Basis(Vector3(_s, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -_dn)), b.w(Vector3(x, 0, n)))
	_base()
	_ground_front()
	_canopy()
	_columns()
	_body_and_bands()
	_vault()
	_portholes()
	_tower()
	_left_block()
	_back_and_sides()
	_collision()


# ------------------------------------------------------------------ yardımcılar
static func _P(u: float, y: float, v: float) -> Vector3:
	return _xf * Vector3(u, y, v)


static func _L(u: float, y: float, v: float) -> Vector3:
	return Vector3(_x + _s * u, y, _n + _dn * v)


## yumuşak kenarlı kutu (BRIEF "yumuşak kenar"): r parçanın sınıfına göre — ana kütle / duvar 0.15-0.35 (seg 2),
## uzun kiriş / levha / saçak 0.03-0.2, küçük parça (çerçeve, kasa, eşya) 0.02-0.06; 4.5 cm'den ince parça düz kutu.
## bev: eski elle verilen pah; artık yalnız alt sınır olarak kullanılır.
static func _bx(c: Vector3, size: Vector3, bev: float, col: Color, rot := Basis.IDENTITY) -> void:
	var wp := _xf * c
	var mx := maxf(size.x, maxf(size.y, size.z))
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _b._mb(wp, mx)
	if mn < 0.045 or mx < SOFT_MIN:
		mb.add_xf("box", Transform3D(_xf.basis * rot * Basis.from_scale(size), wp), col)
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
	mb.add_soft(wp, size, maxf(r, bev), col, _xf.basis * rot, seg)


static func _prim(kind: String, c: Vector3, size: Vector3, col: Color, seg := 12, rot := Basis.IDENTITY) -> void:
	var wp := _xf * c
	_b._mb(wp, maxf(size.x, maxf(size.y, size.z))).add_xf(kind, Transform3D(_xf.basis * rot * Basis.from_scale(size), wp), col, seg)


static func _rev(c: Vector3, prof: Array, col, seg := 16, sz := 1.0) -> void:
	var wp := _xf * c
	LazyFx.g("Furni").revolve(_b._mb(wp, sz), Transform3D(_xf.basis, wp), prof, col, seg)


## ön cepheye paralel levha: hat Vector2(y, -u), kalınlık v boyunca, v = levhanın orta düzlemi
const _FB := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
static func _slab_f(v: float, outline: PackedVector2Array, thick: float, col: Color, sz: float, side_col = null) -> void:
	var wp := _xf * Vector3(0, 0, v)
	_b._mb(wp, sz).add_slab(outline, thick, col, Transform3D(_xf.basis * _FB, wp), Callable(), side_col)


## yan duvara paralel levha: hat Vector2(y, v), kalınlık u boyunca
static func _slab_u(u: float, outline: PackedVector2Array, thick: float, col: Color, sz: float) -> void:
	var wp := _xf * Vector3(u, 0, 0)
	_b._mb(wp, sz).add_slab(outline, thick, col, Transform3D(_xf.basis, wp))


static func _kj(u: float, y: float, v: float, t: String, size: float, col: Color, yaw_off := 0.0) -> void:
	_b.kanji(_L(u, y, v), t, size, col, _yaw + yaw_off)


static func _col(c: Vector3, size: Vector3, tilt_deg := 0.0) -> void:
	_b._collide(_xf * c, size, _yaw, Vector3(tilt_deg, 0, 0) if tilt_deg != 0.0 else Vector3.ZERO)


static func _arch_y(u: float) -> float:
	var t := clampf(u / ARCH_A, -1.0, 1.0)
	return BODY_TOP + ARCH_B * sqrt(1.0 - t * t)


static func _arch_outline(a: float, bb: float, y0: float, seg: int) -> PackedVector2Array:
	var ol := PackedVector2Array()
	for i in seg + 1:
		var th := PI * i / seg
		ol.append(Vector2(y0 + bb * sin(th), -a * cos(th)))
	return ol


## eğik sac saçak: üst kenar (v_top, y_top) -> ağız (v_eave, y_eave), u0..u1; dikiş kaburgaları, alın tahtası, uç kapakları
static func _sheet_roof(u0: float, u1: float, v_top: float, y_top: float, v_eave: float, y_eave: float, col: Color, seam: float) -> void:
	var L := Vector2(v_eave - v_top, y_eave - y_top).length() + 0.05
	var t := atan2(y_top - y_eave, v_eave - v_top)
	var rot := Basis(Vector3.RIGHT, t)
	var nrm := rot * Vector3.UP
	var mid := Vector3((u0 + u1) * 0.5, (y_top + y_eave) * 0.5 - 0.05, (v_top + v_eave) * 0.5)
	var w := u1 - u0
	_bx(mid, Vector3(w, 0.1, L), 0.03, col, rot)
	var nr := int(w / seam)
	for k in nr + 1:
		_bx(mid + nrm * 0.065 + Vector3(-w * 0.5 + k * w / nr, 0, 0), Vector3(0.06, 0.04, L), 0.0, col.darkened(0.22), rot)
	_bx(Vector3((u0 + u1) * 0.5, y_eave - 0.12, v_eave + 0.03), Vector3(w + 0.1, 0.2, 0.08), 0.02, col.darkened(0.35))   # ağız
	for su in [u0, u1]:
		_bx(mid + Vector3(su - mid.x, -0.03, 0), Vector3(0.08, 0.2, L), 0.0, col.darkened(0.35), rot)


# ------------------------------------------------------------------ kaide, veranda, basamaklar
static func _base() -> void:
	var kp := _xf * Vector3(0, 0.3, 0.7)   # kaide + veranda (v -8.6..10): keskin kenar, çarpışma kutusuyla birebir
	_b._mb(kp, W + 1.2).add_xf("box", Transform3D(_xf.basis * Basis.from_scale(Vector3(W + 1.2, 0.6, 18.6)), kp), STONE)
	for k in 14:   # veranda döşeme derzleri
		_bx(Vector3(-14.0 + (k + 0.5) * 2.0, 0.605, 8.5), Vector3(0.03, 0.01, 3.0), 0.0, STONE.darkened(0.12))
	for k in 3:   # geniş basamaklar
		var vv := 10.3 + k * 0.6
		var top := 0.6 - (k + 1) * 0.15
		var sp := _xf * Vector3(0, top * 0.5, vv)   # keskin kenar: çarpışma kutusuyla birebir
		_b._mb(sp, W).add_xf("box", Transform3D(_xf.basis * Basis.from_scale(Vector3(W - 1.0 - k * 0.6, top, 0.6)), sp), STONE.lightened(0.04 * k))
	_bx(Vector3(0, 0.6 - 0.02, 10.02), Vector3(W + 1.2, 0.04, 0.06), 0.0, STONE.darkened(0.2))   # basamak burnu çizgisi


# ------------------------------------------------------------------ zemin kat ön cephe
static func _ground_front() -> void:
	var y0 := 0.6
	_bx(Vector3(0, y0 + 2.5, FRONT - 0.1), Vector3(W, 5.0, 0.2), 0.0, OCHRE)
	# alt mor-mavi dikey çıtalı kaplama (1.5 m), kapı boşluklarında kesik
	var doors := [[-5.6, 4.4], [5.6, 2.6]]
	_bx(Vector3(0, y0 + 0.75, FRONT + 0.02), Vector3(W, 1.5, 0.06), 0.0, VIOLET)
	var ns := int(W / 0.22)
	for k in ns:
		var su := -W * 0.5 + (k + 0.5) * W / ns
		var skip := false
		for d in doors:
			if absf(su - d[0]) < d[1] * 0.5 + 0.1:
				skip = true
		if not skip:
			_bx(Vector3(su, y0 + 0.75, FRONT + 0.07), Vector3(0.05, 1.5, 0.04), 0.0, VIOLET.darkened(0.22))
	_bx(Vector3(0, y0 + 1.52, FRONT + 0.08), Vector3(W, 0.07, 0.1), 0.01, VIOLET.darkened(0.35))   # kaplama üst pervazı
	# cam kapılar: koyu mavi kasa, iki kanat, yatay kayıt, kulp
	for d in doors:
		var du: float = d[0]
		var dw: float = d[1]
		var dh := 3.3
		_bx(Vector3(du, y0 + dh * 0.5, FRONT + 0.05), Vector3(dw + 0.3, dh + 0.15, 0.14), 0.02, FRAME)
		_bx(Vector3(du, y0 + dh * 0.5, FRONT + 0.135), Vector3(dw, dh, 0.03), 0.0, GLASS)
		var nl := 2
		for q in nl + 1:
			_bx(Vector3(du - dw * 0.5 + q * dw / nl, y0 + dh * 0.5, FRONT + 0.17), Vector3(0.1, dh, 0.06), 0.0, FRAME)
		_bx(Vector3(du, y0 + 1.05, FRONT + 0.17), Vector3(dw, 0.08, 0.06), 0.0, FRAME)
		for sg in [-1.0, 1.0]:
			_bx(Vector3(du + sg * 0.16, y0 + 1.6, FRONT + 0.23), Vector3(0.04, 0.5, 0.04), 0.0, Color(0.8, 0.8, 0.82))
		_bx(Vector3(du, y0 + 0.02, FRONT + 0.4), Vector3(dw + 0.4, 0.04, 0.7), 0.0, Color(0.3, 0.32, 0.4))   # paspas
	# orta vitrin + küçük tuğla saçak (ref: kapılar arasında)
	var wu := 1.9
	_bx(Vector3(wu, y0 + 2.75, FRONT + 0.05), Vector3(4.0, 2.1, 0.14), 0.02, FRAME)
	_bx(Vector3(wu, y0 + 2.75, FRONT + 0.135), Vector3(3.8, 1.9, 0.03), 0.0, GLASS)
	for q in 3:
		_bx(Vector3(wu - 0.95 + q * 0.95, y0 + 2.75, FRONT + 0.17), Vector3(0.07, 1.9, 0.05), 0.0, FRAME)
	_bx(Vector3(wu, y0 + 1.66, FRONT + 0.16), Vector3(4.2, 0.08, 0.22), 0.01, OCHRE_D)
	_sheet_roof(wu - 2.3, wu + 2.3, FRONT, y0 + 4.2, FRONT + 0.9, y0 + 3.85, BRICK, 0.28)
	# dar perdeli pencere (sol sütunun yanında)
	_bx(Vector3(-1.3, y0 + 2.6, FRONT + 0.05), Vector3(0.8, 2.4, 0.12), 0.015, FRAME)
	_bx(Vector3(-1.3, y0 + 2.6, FRONT + 0.125), Vector3(0.62, 2.2, 0.02), 0.0, GLASS)
	_bx(Vector3(-1.42, y0 + 2.9, FRONT + 0.145), Vector3(0.3, 1.6, 0.02), 0.0, Color(0.6, 0.35, 0.32))   # perde
	# kapı yanı duvar lambaları (kol + küre)
	for lu in [-8.3, -2.9, 3.7, 7.3]:
		_bx(Vector3(lu, y0 + 3.0, FRONT + 0.2), Vector3(0.08, 0.08, 0.35), 0.0, FRAME.darkened(0.3))
		_prim("sphere", Vector3(lu, y0 + 2.9, FRONT + 0.4), Vector3(0.26, 0.3, 0.26), LAMP, 10)
		_bx(Vector3(lu, y0 + 3.08, FRONT + 0.4), Vector3(0.2, 0.05, 0.2), 0.0, FRAME.darkened(0.3))
	# pilastr (koyu ochre dikmeler) cephe ritmi
	for pu in [-13.9, -8.6, -2.4, 3.9, 7.8, 13.9]:
		_bx(Vector3(pu, y0 + 2.5, FRONT + 0.06), Vector3(0.36, 5.0, 0.14), 0.02, OCHRE_D)


# ------------------------------------------------------------------ büyük tuğla saçak (veranda)
static func _canopy() -> void:
	_sheet_roof(-W * 0.5 - 0.6, W * 0.5 + 0.6, FRONT, 5.95, 10.4, 4.95, BRICK, 0.32)
	_bx(Vector3(0, 5.2, FRONT + 0.15), Vector3(W, 0.25, 0.3), 0.02, OCHRE_D)   # saçak kirişi duvarda
	# saçak altı: sütun başı kirişi + tavan
	_bx(Vector3(0, 4.82, 9.6), Vector3(W + 0.6, 0.3, 0.5), 0.04, OCHRE_L)
	_bx(Vector3(0, 5.1, 8.3), Vector3(W + 0.4, 0.05, 2.6), 0.0, OCHRE_D.darkened(0.1), Basis(Vector3.RIGHT, deg_to_rad(10)))


static func _columns() -> void:
	for cu in [-12.4, -2.4, 7.8, 12.8]:
		_rev(Vector3(cu, 0.6, 9.6), [Vector2(0.62, 0.0), Vector2(0.62, 0.12), Vector2(0.54, 0.18), Vector2(0.47, 0.26),
			Vector2(0.46, 3.7), Vector2(0.5, 3.8), Vector2(0.58, 3.92), Vector2(0.58, 4.05), Vector2(0.0, 4.06)], OCHRE_L, 18, 4.5)
		_rev(Vector3(cu, 0.6, 9.6), [Vector2(0.475, 1.6), Vector2(0.48, 1.62), Vector2(0.48, 1.7), Vector2(0.475, 1.72)], OCHRE_D, 18, 1.0)


# ------------------------------------------------------------------ gövde: üst kat bandı, ikinci saçak, düz çatı korkuluğu
static func _body_and_bands() -> void:
	# saçak üstü açık hardal kat bandı (ref: kalın, öne çıkık)
	_bx(Vector3(0, 6.55, FRONT + 0.25), Vector3(W + 0.6, 1.1, 0.7), 0.06, OCHRE_L)
	_bx(Vector3(0, 6.0, FRONT + 0.5), Vector3(W + 0.6, 0.06, 0.2), 0.0, OCHRE_D)
	# ikinci tuğla saçak (kemerin iki yanında, kule hariç)
	_sheet_roof(-W * 0.5 - 0.3, -2.7, FRONT - 0.4, BODY_TOP + 0.55, FRONT + 0.75, 7.1, BRICK, 0.3)
	_sheet_roof(2.7, W * 0.5 + 0.3, FRONT - 0.4, BODY_TOP + 0.55, FRONT + 0.75, 7.1, BRICK, 0.3)
	# gövdenin düz çatısı + parapet (kemerin dışında kalan sağ arka teras): korkuluk
	_bx(Vector3(0, BODY_TOP - 0.05, -0.5), Vector3(W, 0.12, 15.0), 0.02, OCHRE_D)
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * (W * 0.5 - 0.1), BODY_TOP + 0.3, -0.5), Vector3(0.22, 0.6, 15.0), 0.03, OCHRE)
	_bx(Vector3(0, BODY_TOP + 0.3, -7.9), Vector3(W, 0.6, 0.22), 0.03, OCHRE)
	# sağ teras metal korkuluğu (ref arka planındaki çatı korkuluğu)
	var ru := 13.6
	for k in 9:
		_bx(Vector3(ru, BODY_TOP + 1.0, -7.4 + k * 1.6), Vector3(0.06, 0.8, 0.06), 0.0, Color(0.3, 0.32, 0.3))
	_bx(Vector3(ru, BODY_TOP + 1.4, -1.0), Vector3(0.07, 0.07, 12.8), 0.0, Color(0.3, 0.32, 0.3))
	_bx(Vector3(ru, BODY_TOP + 0.95, -1.0), Vector3(0.04, 0.04, 12.8), 0.0, Color(0.3, 0.32, 0.3))


# ------------------------------------------------------------------ yarım elips kemer cephe + tonoz
static func _vault() -> void:
	var seg := 28
	# ön levha (lomboz delikleri açık)
	var ol := _arch_outline(ARCH_A, ARCH_B, BODY_TOP, seg)
	for sg in [-1.0, 1.0]:
		ol = MB.hole(ol, Vector2(_PH_Y, -sg * _PH_U), _PH_R, 20)
	_slab_f(ARCH_F - 0.3, ol, 0.6, OCHRE, 22.0, OCHRE_L)
	# kemer kenarı pervazı (ön yüzde ince açık şerit)
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		var p0 := Vector2(-ARCH_A * cos(a0), ARCH_B * sin(a0))
		var p1 := Vector2(-ARCH_A * cos(a1), ARCH_B * sin(a1))
		var m := (p0 + p1) * 0.5
		var ang := atan2(p1.y - p0.y, p1.x - p0.x)
		var nrm := Vector2(-sin(ang), cos(ang))
		var lc := Vector3(m.x - nrm.x * 0.12, BODY_TOP + m.y - nrm.y * 0.12, ARCH_F + 0.03)
		_bx(lc, Vector3((p1 - p0).length() + 0.04, 0.22, 0.08), 0.0, OCHRE_L, Basis(Vector3(0, 0, 1), ang))
		# tonoz kabuğu (kemerden arkaya)
		var vc := Vector3(m.x - nrm.x * 0.12, BODY_TOP + m.y - nrm.y * 0.12, (ARCH_V0 + ARCH_F - 0.05) * 0.5)
		_bx(vc, Vector3((p1 - p0).length() + 0.06, 0.3, ARCH_F - 0.05 - ARCH_V0), 0.0, OCHRE if i % 2 == 0 else OCHRE.darkened(0.03), Basis(Vector3(0, 0, 1), ang))
	# arka kapama
	_slab_f(ARCH_V0 + 0.15, _arch_outline(ARCH_A, ARCH_B, BODY_TOP, seg), 0.3, OCHRE.darkened(0.05), 22.0)


const _PH_U := 6.4
const _PH_Y := 10.6
const _PH_R := 1.45


static func _portholes() -> void:
	var rv := Basis(Vector3.RIGHT, PI * 0.5)   # y ekseni -> v
	for sg in [-1.0, 1.0]:
		var c := Vector3(sg * _PH_U, _PH_Y, ARCH_F)
		# gömme iç yüz: uçları açık, normali içe bakan halka duvar (önden arkaya profil)
		var wp := _xf * (c - Vector3(0, 0, 0.62))
		LazyFx.g("Furni").revolve(_b._mb(wp, 3.0), Transform3D(_xf.basis * rv, wp), [Vector2(_PH_R + 0.01, 0.64), Vector2(_PH_R, 0.6), Vector2(_PH_R, 0.0)], OCHRE_D.darkened(0.15), 24)
		_prim("hemi", c - Vector3(0, 0, 0.6), Vector3(_PH_R * 2.0, 1.0, _PH_R * 2.0), Color(0.34, 0.44, 0.5), 20, rv)       # kubbeli koyu cam
		_prim("torus", c + Vector3(0, 0, 0.02), Vector3(_PH_R * 2.25, 0.3, _PH_R * 2.25), OCHRE_L, 24, rv)                   # dış halka
		_prim("sphere", c + Vector3(-0.45, 0.45, -0.17), Vector3(0.35, 0.22, 0.08), Color(0.75, 0.82, 0.85), 8)              # cam parlaması


# ------------------------------------------------------------------ orta kule: yuvarlak tepe, ızgara pencere, yazı, amblem
static func _tower() -> void:
	var tw := 5.0
	var tv0 := 3.0
	var tv1 := ARCH_F + 0.7
	var y0 := 6.0
	var y1 := 15.2   # düz kısım üstü; tepe yarım daire r = tw/2
	var r := tw * 0.5
	var segs := 16
	# kule gövdesi: dikdörtgen gövde (pahlı kutu) + yarım elips tepe levhası
	_bx(Vector3(0, (y0 + y1) * 0.5, (tv0 + tv1) * 0.5), Vector3(tw, y1 - y0, tv1 - tv0), 0.04, CREAM)
	_slab_f((tv0 + tv1) * 0.5, _arch_outline(r, r * 0.9, y1 - 0.02, segs), tv1 - tv0, CREAM, 6.0, OCHRE_L)
	# ön kenar pervazı
	_bx(Vector3(0, y0 + 0.15, tv1 + 0.05), Vector3(tw + 0.1, 0.3, 0.12), 0.02, OCHRE_L)
	# 3x5 ızgara pencere (hafif bombeli: orta sütun öne)
	var gw := 2.5
	var gy0 := 7.0
	var gy1 := 12.4
	_bx(Vector3(0, (gy0 + gy1) * 0.5, tv1 + 0.02), Vector3(gw + 0.24, gy1 - gy0 + 0.24, 0.08), 0.02, CREAM.darkened(0.15))
	for c in 3:
		var cu := -gw / 3.0 + c * gw / 3.0
		var bulge := 0.08 if c == 1 else 0.0
		_bx(Vector3(cu, (gy0 + gy1) * 0.5, tv1 + 0.09 + bulge), Vector3(gw / 3.0 - 0.02, gy1 - gy0, 0.03), 0.0, GLASS)
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * gw / 6.0, (gy0 + gy1) * 0.5, tv1 + 0.12), Vector3(0.1, gy1 - gy0, 0.1), 0.0, CREAM.darkened(0.08))
	for q in 6:
		_bx(Vector3(0, gy0 + q * (gy1 - gy0) / 5.0, tv1 + 0.12), Vector3(gw + 0.05, 0.1, 0.1), 0.0, CREAM.darkened(0.08))
	_bx(Vector3(0, gy0 - 0.12, tv1 + 0.2), Vector3(gw + 0.4, 0.1, 0.3), 0.01, OCHRE_L)   # denizlik
	# yazı: 木ノ葉警務部隊 (ref: pencere üstünde tek satır)
	_kj(0, 13.15, tv1 + 0.03, "木ノ葉警務部隊", 0.58, Color(0.22, 0.17, 0.12))
	# amblem: teal dört köşeli yıldız (svg oranı: iç köşe = uç / 3), ortada Uchiha yelpazesi (kırmızı üst, beyaz alt, sap)
	var ey := 15.15
	var es := 1.35
	var star := PackedVector2Array()
	for k in 8:
		var a := PI * 0.5 * k / 2.0
		var rr := es if k % 2 == 0 else es * 0.471   # (1/3)*sqrt(2)
		star.append(Vector2(ey + sin(a) * rr, cos(a) * rr))
	_slab_f(tv1 + 0.06, star, 0.12, TEAL, 3.0, TEAL.darkened(0.3))
	var fan_r := 0.42
	var fy := ey + 0.12
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for i in 13:
		var th := PI * i / 12.0
		top.append(Vector2(fy + 0.06 + sin(th) * fan_r * 0.62, cos(th) * fan_r))
	for i in 13:
		var th2 := PI + PI * i / 12.0
		bot.append(Vector2(fy + sin(th2) * fan_r * 0.55, cos(th2) * fan_r * 0.82))
	_slab_f(tv1 + 0.16, top, 0.05, Color(0.86, 0.1, 0.08), 1.0)
	_slab_f(tv1 + 0.16, bot, 0.05, Color(0.97, 0.97, 0.95), 1.0)
	_bx(Vector3(0, fy - 0.62, tv1 + 0.16), Vector3(0.1, 0.5, 0.05), 0.0, Color(0.97, 0.97, 0.95))
	# kule tepesi şapka pervazı (yuvarlak hattı izler)
	for i in segs:
		var a0 := PI * i / segs
		var a1 := PI * (i + 1) / segs
		var p0 := Vector2(r * cos(a0), y1 + r * sin(a0) * 0.9)
		var p1 := Vector2(r * cos(a1), y1 + r * sin(a1) * 0.9)
		var m := (p0 + p1) * 0.5
		_bx(Vector3(-m.x, m.y + 0.06, (tv0 + tv1) * 0.5), Vector3((p1 - p0).length() + 0.05, 0.14, tv1 - tv0 + 0.16), 0.0, OCHRE_L, Basis(Vector3(0, 0, 1), -atan2(p1.y - p0.y, p1.x - p0.x)))


# ------------------------------------------------------------------ sol üst kütle: arkadan öne eğimle inen omuz + çatı korkuluğu
static func _left_block() -> void:
	var u0 := -W * 0.5
	var u1 := -7.0
	var by := 12.2
	var bv0 := -8.0
	var bv1 := -1.5
	var mid_u := (u0 + u1) * 0.5
	_bx(Vector3(mid_u, (BODY_TOP + by) * 0.5, (bv0 + bv1) * 0.5), Vector3(u1 - u0, by - BODY_TOP, bv1 - bv0), 0.05, OCHRE)
	# öne eğimli omuz (ref sol: yukarıdan kemer bandına inen eğik yüz)
	var ol := PackedVector2Array([Vector2(BODY_TOP, bv1), Vector2(BODY_TOP, 6.7), Vector2(by - 0.3, bv1)])
	_slab_u(mid_u, ol, u1 - u0, OCHRE.darkened(0.04), 14.0)
	var t := atan2(by - 0.3 - BODY_TOP, 6.7 - bv1)
	var L := Vector2(6.7 - bv1, by - 0.3 - BODY_TOP).length()
	_bx(Vector3(mid_u, (by - 0.3 + BODY_TOP) * 0.5 + 0.06, (bv1 + 6.7) * 0.5), Vector3(u1 - u0 + 0.1, 0.1, L), 0.02, OCHRE_L, Basis(Vector3.RIGHT, t))
	# tepe pervazı + korkuluk (ref sol üst)
	_bx(Vector3(mid_u, by + 0.05, (bv0 + bv1) * 0.5), Vector3(u1 - u0 + 0.2, 0.12, bv1 - bv0 + 0.2), 0.03, OCHRE_L)
	var rc := Color(0.28, 0.3, 0.26)
	for k in 7:
		_bx(Vector3(u0 + 0.2 + k * (u1 - u0 - 0.4) / 6.0, by + 0.6, bv1 - 0.1), Vector3(0.06, 1.0, 0.06), 0.0, rc)
	_bx(Vector3(mid_u, by + 1.08, bv1 - 0.1), Vector3(u1 - u0 - 0.3, 0.07, 0.07), 0.0, rc)
	_bx(Vector3(mid_u, by + 0.6, bv1 - 0.1), Vector3(u1 - u0 - 0.3, 0.04, 0.04), 0.0, rc)
	for k in 5:
		_bx(Vector3(u0 + 0.2, by + 0.6, bv1 - 0.1 - k * (bv1 - bv0 - 0.3) / 4.0), Vector3(0.06, 1.0, 0.06), 0.0, rc)
	_bx(Vector3(u0 + 0.2, by + 1.08, (bv0 + bv1) * 0.5), Vector3(0.07, 0.07, bv1 - bv0 - 0.3), 0.0, rc)
	# yan / arka pencereler
	for k in 2:
		_win_u(u0 - 0.02, 9.9, -6.4 + k * 3.4, 2.0, 1.4, -1.0)
	_win_back(mid_u, 9.9, bv0 - 0.02, 2.6, 1.4)


## yan cephe penceresi (yüz u yönünde, sg = dış yön)
static func _win_u(u: float, y: float, v: float, w: float, h: float, sg: float) -> void:
	_bx(Vector3(u, y, v), Vector3(0.12, h + 0.24, w + 0.24), 0.02, FRAME)
	_bx(Vector3(u + sg * 0.05, y, v), Vector3(0.03, h, w), 0.0, GLASS)
	_bx(Vector3(u + sg * 0.08, y, v), Vector3(0.05, h, 0.07), 0.0, FRAME)
	_bx(Vector3(u + sg * 0.12, y - h * 0.5 - 0.14, v), Vector3(0.22, 0.08, w + 0.3), 0.01, OCHRE_L)


static func _win_back(u: float, y: float, v: float, w: float, h: float) -> void:
	_bx(Vector3(u, y, v), Vector3(w + 0.24, h + 0.24, 0.12), 0.02, FRAME)
	_bx(Vector3(u, y, v - 0.05), Vector3(w, h, 0.03), 0.0, GLASS)
	_bx(Vector3(u, y, v - 0.08), Vector3(0.07, h, 0.05), 0.0, FRAME)
	_bx(Vector3(u, y - h * 0.5 - 0.14, v - 0.12), Vector3(w + 0.3, 0.08, 0.22), 0.01, OCHRE_L)


# ------------------------------------------------------------------ arka ve yan cepheler: gövde duvarları, iki kat pencere, kat bandı, mor taban
static func _back_and_sides() -> void:
	var v0 := -8.0
	var y0 := 0.6
	var h := BODY_TOP - y0
	_bx(Vector3(0, y0 + h * 0.5, v0 + 0.1), Vector3(W, h, 0.2), 0.0, OCHRE)
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * (W * 0.5 - 0.1), y0 + h * 0.5, -0.5), Vector3(0.2, h, 15.0), 0.0, OCHRE)
	# kat bandı (tuğla) çepeçevre + mor-mavi taban
	_bx(Vector3(0, 4.3, v0 - 0.02), Vector3(W + 0.2, 0.3, 0.2), 0.02, BRICK)
	_bx(Vector3(0, y0 + 0.6, v0 - 0.02), Vector3(W + 0.1, 1.2, 0.08), 0.0, VIOLET)
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * (W * 0.5 + 0.02), 4.3, -0.5), Vector3(0.2, 0.3, 15.2), 0.02, BRICK)
		_bx(Vector3(sg * (W * 0.5 + 0.02), y0 + 0.6, -0.5), Vector3(0.08, 1.2, 15.0), 0.0, VIOLET)
		for k in 30:
			_bx(Vector3(sg * (W * 0.5 + 0.07), y0 + 0.6, -7.8 + (k + 0.5) * 0.5), Vector3(0.04, 1.2, 0.05), 0.0, VIOLET.darkened(0.22))
		# yan pencereler: 2 kat x 3
		for fl in 2:
			for k in 3:
				_win_u(sg * (W * 0.5 + 0.02), 2.9 + fl * 3.1, -5.6 + k * 4.6, 2.2, 1.5, sg)
		# yağmur borusu
		_prim("cyl", Vector3(sg * (W * 0.5 + 0.15), BODY_TOP * 0.5, -7.85), Vector3(0.14, BODY_TOP, 0.14), BRICK_D, 8)
	for k in 56:
		_bx(Vector3(-W * 0.5 + (k + 0.5) * W / 56.0, y0 + 0.6, v0 - 0.07), Vector3(0.05, 1.2, 0.04), 0.0, VIOLET.darkened(0.22))
	# arka: 2 kat x 5 pencere, servis kapısı + saçak
	for fl in 2:
		for k in 5:
			var wu := -10.8 + k * 5.4
			if fl == 0 and k == 3:
				continue
			_win_back(wu, 2.9 + fl * 3.1, v0 - 0.02, 2.6, 1.5)
	_bx(Vector3(5.4, y0 + 1.5, v0 - 0.03), Vector3(2.6, 3.1, 0.12), 0.02, FRAME)
	_bx(Vector3(5.4, y0 + 1.45, v0 - 0.08), Vector3(2.3, 2.9, 0.03), 0.0, GLASS.darkened(0.3))
	_bx(Vector3(5.4, y0 + 1.45, v0 - 0.11), Vector3(0.08, 2.9, 0.05), 0.0, FRAME)
	_sheet_roof(3.6, 7.2, v0, y0 + 3.75, v0 - 1.1, y0 + 3.35, BRICK, 0.3)
	# çatı su deposu (sağ terasta) + çatı çıkış kulübesi
	var tu := 9.6
	var tv := -5.0
	for a in [-1.0, 1.0]:
		for c in [-1.0, 1.0]:
			_bx(Vector3(tu + a * 0.9, BODY_TOP + 0.5, tv + c * 0.9), Vector3(0.14, 1.0, 0.14), 0.0, Color(0.35, 0.35, 0.36))
	_rev(Vector3(tu, BODY_TOP + 1.0, tv), [Vector2(1.2, 0.0), Vector2(1.25, 0.06), Vector2(1.25, 1.9), Vector2(1.1, 2.15), Vector2(0.2, 2.3), Vector2(0.0, 2.3)], Color(0.75, 0.74, 0.72), 20, 3.0)
	for k in 2:
		_rev(Vector3(tu, BODY_TOP + 1.5 + k * 0.8, tv), [Vector2(1.27, 0.0), Vector2(1.27, 0.08)], Color(0.5, 0.5, 0.52), 20, 3.0)
	_bx(Vector3(9.4, BODY_TOP + 1.25, 1.5), Vector3(2.6, 2.5, 2.4), 0.04, OCHRE)
	_bx(Vector3(9.4, BODY_TOP + 2.55, 1.5), Vector3(2.9, 0.12, 2.7), 0.02, BRICK)
	_bx(Vector3(10.71, BODY_TOP + 1.05, 1.5), Vector3(0.08, 2.0, 1.0), 0.01, FRAME)


# ------------------------------------------------------------------ çarpışma
static func _collision() -> void:
	_col(Vector3(0, 0.3, 0.7), Vector3(W + 1.2, 0.6, 18.6))                  # kaide + veranda
	for k in 3:
		var top := 0.6 - (k + 1) * 0.15
		if top > 0.01:
			_col(Vector3(0, top * 0.5, 10.3 + k * 0.6), Vector3(W - 1.0 - k * 0.6, top, 0.6))
	_col(Vector3(0, 0.6 + (BODY_TOP - 0.6) * 0.5, -0.5), Vector3(W + 0.2, BODY_TOP - 0.6, 15.24))   # gövde: görünen kaplama / pilastr / pencere çıkıntıları dahil (u ±14.1, v -8.12..7.12)
	_col(Vector3(0, 6.55, FRONT + 0.25), Vector3(W + 0.6, 1.1, 0.7))                         # kat bandı
	for cu in [-12.4, -2.4, 7.8, 12.8]:
		_b._collide_cyl(_P(cu, 0.6 + 2.03, 9.6), 0.46, 4.06)   # gövde yarıçapı (taban halkası 0.62 yalnız alt 0.26 m)
	# veranda saçağı + ikinci saçaklar (eğik)
	var t1 := rad_to_deg(atan2(5.95 - 4.95, 10.4 - FRONT))
	_col(Vector3(0, (5.95 + 4.95) * 0.5 - 0.08, (FRONT + 10.4) * 0.5), Vector3(W + 1.2, 0.18, Vector2(3.4, 1.0).length()), t1)
	var t2 := rad_to_deg(atan2(BODY_TOP + 0.55 - 7.1, FRONT + 0.75 - (FRONT - 0.4)))
	for sg in [-1.0, 1.0]:
		_col(Vector3(sg * 8.5, (BODY_TOP + 0.55 + 7.1) * 0.5 - 0.08, FRONT + 0.17), Vector3(11.6, 0.18, Vector2(1.15, 1.05).length()), t2)
	# tonoz: yarım elips prizma (dışbükey kabuk)
	var pts := PackedVector3Array()
	var cen := _P(0, BODY_TOP + ARCH_B * 0.5, (ARCH_V0 + ARCH_F) * 0.5)
	for i in 13:
		var th := PI * i / 12.0
		for vv in [ARCH_V0, ARCH_F]:
			pts.append(_P(-ARCH_A * cos(th), BODY_TOP + ARCH_B * sin(th), vv) - cen)
	_b._collide_convex(cen, pts, ARCH_A)
	# kule (kutu + yuvarlak tepe yaklaşık kutu), sol kütle + eğik omuz, sağ teras kulübesi, su deposu
	_col(Vector3(0, (6.0 + 15.2) * 0.5, (3.0 + 8.4) * 0.5), Vector3(5.0, 9.2, 5.4))   # kule gövdesi (amblem / pervaz önde v 8.4'e kadar)
	var cp := PackedVector3Array()
	var cc := _P(0, 16.3, 5.7)
	for i in 13:
		var th := PI * i / 12.0
		for vv in [3.0, 8.4]:
			cp.append(_P(2.55 * cos(th), 15.2 + 2.32 * sin(th), vv) - cc)
	_b._collide_convex(cc, cp, 2.6)   # kule yuvarlak tepesi (pervaz dahil)
	_col(Vector3(-10.5, (BODY_TOP + 12.2) * 0.5, -4.75), Vector3(7.0, 12.2 - BODY_TOP, 6.5))
	var ts := rad_to_deg(atan2(12.2 - 0.3 - BODY_TOP, 6.7 + 1.5))
	_col(Vector3(-10.5, (BODY_TOP + 11.9) * 0.5 - 0.1, (6.7 - 1.5) * 0.5), Vector3(7.0, 0.3, Vector2(8.2, 11.9 - BODY_TOP).length()), ts)
	_col(Vector3(9.4, BODY_TOP + 1.3, 1.5), Vector3(2.9, 2.6, 2.7))
	_b._collide_cyl(_P(9.6, BODY_TOP + 2.15, -5.0), 1.25, 2.3)
	# arka servis kapısı saçağı (eğik)
	_col(Vector3(5.4, 0.6 + 3.55 - 0.08, -8.55), Vector3(3.6, 0.14, Vector2(1.1, 0.4).length()), -rad_to_deg(atan2(0.4, 1.1)))
