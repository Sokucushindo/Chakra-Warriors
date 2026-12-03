extends RefCounted
## Ichiraku Ramen (elle modellenmiş tezgâh dükkânı). Kaynak: refs/konoha/Ramen_Ichiraku.png (Part I dış cephe: önde 5 krem noren
## "ラーメン一楽", sol köşede büyük krem kâğıt fener "一楽", beyaz üstlü tezgâh + siyah tabureler, yeşil zemin, dikişli sac saçak,
## yan duvarda alt yarısı dikey tahta kaplama, afişler, saçaklı pencere, iki "ガス" tüpü, arkada üst kat + silindir su tankı),
## _tmp/bld/ichiraku/ref/Team_Leaders_Drinking.png (tezgâh üstü: kâse yığını, şişeler, çubuk kutusu),
## Naruto_and_Boruto_at_Ichiraku_Ramen.png (iç: ahşap bölme, mutfak kapısı, şerit menü).
##
## Yerel çerçeve: u = cephe boyunca (sokaktan bakınca soldan sağa), v = sokağa doğru (ön), y yukarı.
## Dünya: x + s*u, n + dn*v  (s = -dn; dn = +1 iken 180° döner, ayna yok).
##
## BAĞLANTI NOKTALARI (yerel x/n; mevcut build_konoha çağrısıyla AYNI):
##  - tabureler: (x + s*(-3 + i*2), n + dn*2.2), i = 0..3, oturma yüksekliği 0.48 (RAMEN_STOOL_H)
##  - oturan yüzü: tezgâha, yani -dn yönüne
##  - usta / "back": (x, n - dn*0.3)  (tezgâh ile bölme arası boş koridor: v -0.5..0.85)
##  - tezgâh: gövde v 0.9..1.7, üst levha v 0.85..2.0, y 0.92
##  - etkileşim tetikleyicisi: (x, n + dn*4) sokakta; site merkezi (x, n + dn*3)
##  - ayak izi: u -5.6..5.6, v -5.6..3.9 (saçak dahil) ≈ 11.2 x 9.5 m
##  NOT: mevcut köy kodu tezgâhın önünü +n'ye (kuzeye) koyuyor (oturanlar güneye bakar) -> köye takarken dn = +1 ver;
##       dn = -1 verilirse önü güneye döner, tabure / usta noktaları da n + dn*... ile güneye geçer.

static var _b: Builder
static var _xf: Transform3D
static var _yaw := 0.0
static var _x := 0.0
static var _n := 0.0
static var _dn := -1.0
static var _s := 1.0

const PLASTER := Color(0.88, 0.82, 0.70)
const WOOD := Color(0.42, 0.29, 0.18)
const DARK := Color(0.26, 0.18, 0.12)
const BOARD := Color(0.55, 0.42, 0.28)
const ROOF := Color(0.47, 0.43, 0.42)
const ROOF_D := Color(0.36, 0.33, 0.33)
const NOREN := Color(0.94, 0.91, 0.82)
const INK := Color(0.52, 0.14, 0.09)
const STEEL := Color(0.72, 0.73, 0.74)

# saçak (hisashi): ön ağız v=EAVE_V y=EAVE_Y, üst kata dayandığı yer v=-1.2 y=HIS_TOP
const EAVE_V := 3.85
const EAVE_Y := 3.22
const HIS_TOP := 4.62
const WALL_U := 5.15
const SOFT_MIN := 3.0   # bundan küçük süs düz kutu (üçgen bütçesi 25 bin)
const LAMP := Color(1.0, 0.85, 0.5)   # Builder.LANTERN_GLOW: toon gölgelendiricisi gece yakar, gündüz kâğıt rengi


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	_b = b
	_x = x
	_n = n
	_dn = -1.0 if dn < 0.0 else 1.0
	_s = -_dn
	_yaw = 0.0 if _dn < 0.0 else 180.0
	_xf = Transform3D(Basis(Vector3(_s, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -_dn)), b.w(Vector3(x, 0, n)))
	_ground()
	_side_walls()
	_front()
	_counter_and_stools()
	_kitchen_line()
	_partition()
	_hisashi()
	_upper_floor()
	_back()
	_east_side()
	_west_side()
	_collision()


# ------------------------------------------------------------------ yardımcılar
static func _P(u: float, y: float, v: float) -> Vector3:
	return _xf * Vector3(u, y, v)


## yerel noktayı builder'ın yerel (x, y, n) uzayına (kanji / ilkel çağrıları için)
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
	elif mx >= 2.0:
		r = clampf(mn * 0.18, 0.03, 0.2)
	else:
		r = clampf(mn * 0.18, 0.02, 0.06)
	mb.add_soft(wp, size, maxf(r, bev), col, _xf.basis * rot, seg)


static func _cy(c: Vector3, r: float, h: float, col: Color, seg := 12, rot := Basis.IDENTITY) -> void:
	var wp := _xf * c
	_b._mb(wp, maxf(r * 2.0, h)).add_xf("cyl", Transform3D(_xf.basis * rot * Basis.from_scale(Vector3(r * 2.0, h, r * 2.0)), wp), col, seg)


static func _prim(kind: String, c: Vector3, size: Vector3, col: Color, seg := 12, rot := Basis.IDENTITY) -> void:
	var wp := _xf * c
	_b._mb(wp, maxf(size.x, maxf(size.y, size.z))).add_xf(kind, Transform3D(_xf.basis * rot * Basis.from_scale(size), wp), col, seg)


## dönel profil (Vector2(r, y), alttan üste), taban c
static func _rev(c: Vector3, prof: Array, col, seg := 14, sz := 1.0) -> void:
	var wp := _xf * c
	LazyFx.g("Furni").revolve(_b._mb(wp, sz), Transform3D(_xf.basis, wp), prof, col, seg)


## yan duvar çokgeni: (y, v) hattı, u'da kalınlık
static func _slab_u(u: float, outline: PackedVector2Array, thick: float, col: Color, sz: float) -> void:
	var wp := _xf * Vector3(u, 0, 0)
	_b._mb(wp, sz).add_slab(outline, thick, col, Transform3D(_xf.basis, wp))


static func _kj(u: float, y: float, v: float, t: String, size: float, col: Color) -> void:
	_b.kanji(_L(u, y, v), t, size, col, _yaw)


static func _col(c: Vector3, size: Vector3, tilt_deg := 0.0) -> void:
	_b._collide(_xf * c, size, _yaw, Vector3(tilt_deg, 0, 0) if tilt_deg != 0.0 else Vector3.ZERO)


static func _his_y(v: float) -> float:   # saçak sacının üst yüzü
	return EAVE_Y + (EAVE_V - v) / (EAVE_V + 1.2) * (HIS_TOP - EAVE_Y)


# ------------------------------------------------------------------ zemin
static func _ground() -> void:
	_bx(Vector3(0, 0.03, -1.3), Vector3(11.0, 0.06, 8.5), 0.02, Color(0.6, 0.58, 0.54))   # taş taban
	_bx(Vector3(0, 0.065, 2.4), Vector3(9.7, 0.012, 1.0), 0.0, Color(0.24, 0.42, 0.28))     # müşteri tarafı yeşil zemin
	for k in 6:   # zemin karo derzleri
		_bx(Vector3(-4.85 + (k + 0.5) * 9.7 / 6.0, 0.072, 2.4), Vector3(0.025, 0.004, 1.0), 0.0, Color(0.18, 0.32, 0.22))
	_bx(Vector3(0, 0.05, 3.25), Vector3(10.4, 0.1, 0.5), 0.02, Color(0.55, 0.53, 0.5))    # ön basamak taşı
	_bx(Vector3(0, 0.065, -0.2), Vector3(9.7, 0.012, 2.0), 0.0, Color(0.5, 0.48, 0.45))    # usta koridoru beton


# ------------------------------------------------------------------ yan duvarlar (ahşap iskelet + sıva + alt tahta kaplama)
static func _side_walls() -> void:
	for sg in [-1.0, 1.0]:
		var u: float = sg * WALL_U
		var ol := PackedVector2Array([Vector2(0.0, -5.4), Vector2(0.0, 2.85), Vector2(_his_y(2.85) - 0.12, 2.85),
			Vector2(_his_y(-1.2) - 0.12, -1.2), Vector2(6.35, -1.2), Vector2(6.35, -5.4)])
		_slab_u(u, ol, 0.2, PLASTER, 12.0)
		# iskelet: dikmeler
		for v in [2.85, 0.85, -1.2, -3.3, -5.4]:
			var top: float = (_his_y(v) - 0.1) if v > -1.2 else 6.35
			if v > 2.0:   # ön köşe dikmesi: keskin kenar (çarpışma kutusuyla birebir; köşeden sürtünen ışın / oyuncu ayrışmasın)
				var wpp := _xf * Vector3(u + sg * 0.03, top * 0.5, v)
				_b._mb(wpp, top).add_xf("box", Transform3D(_xf.basis * Basis.from_scale(Vector3(0.28, top, 0.28)), wpp), DARK)
			else:
				_bx(Vector3(u + sg * 0.03, top * 0.5, v), Vector3(0.28, top, 0.28), 0.03, DARK)
		# alt kuşak (eşik), orta kuşak, üst kat döşeme kirişi
		_bx(Vector3(u + sg * 0.06, 0.12, -1.27), Vector3(0.24, 0.2, 8.4), 0.02, DARK)
		_bx(Vector3(u + sg * 0.12, 1.16, -1.27), Vector3(0.1, 0.1, 8.3), 0.015, DARK)
		_bx(Vector3(u + sg * 0.08, 3.55, -3.3), Vector3(0.16, 0.22, 4.4), 0.02, DARK)
		# alt yarı dikey tahta kaplama (ref: yan cephe altı açık tahta)
		var nb := 26
		for k in nb:
			var v0 := -5.3 + (k + 0.5) * 8.05 / nb
			_bx(Vector3(u + sg * 0.12, 0.65, v0), Vector3(0.025, 0.9, 8.05 / nb - 0.025), 0.0, BOARD.darkened(0.05 * (k % 3)))


# ------------------------------------------------------------------ ön cephe: alın kirişi, noren, fener
static func _front() -> void:
	_bx(Vector3(0, 3.24, 2.9), Vector3(10.6, 0.24, 0.22), 0.03, DARK)           # alın kirişi (kamoi), saçak sacının altında
	# noren çubuğu + 5 perde (ラ ー メ ン 一楽), sokaktan soldan sağa okunur
	_cy(Vector3(0, 3.2, 3.06), 0.025, 10.2, DARK, 8, Basis(Vector3(0, 0, 1), PI * 0.5))
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * 5.0, 3.2, 3.02), Vector3(0.05, 0.12, 0.1), 0.0, DARK)   # çubuk askısı
	var txt := ["ラ", "ー", "メ", "ン", ""]
	for i in 5:
		var pu := -3.92 + i * 1.96
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(-2.0 - 1.2 * (i % 2)))
		_bx(Vector3(pu, 2.72, 3.08), Vector3(1.86, 0.95, 0.025), 0.0, NOREN, tilt)
		_bx(Vector3(pu, 3.17, 3.075), Vector3(1.86, 0.08, 0.06), 0.0, NOREN.darkened(0.06))   # üst kılıf (çubuğu sarar)
		_bx(Vector3(pu, 2.255, 3.1), Vector3(1.86, 0.02, 0.03), 0.0, NOREN.darkened(0.12))      # alt kenar dikişi
		if txt[i] != "":
			_kj(pu, 2.74, 3.11, txt[i], 0.9, INK)
		else:
			_kj(pu, 3.0, 3.11, "一", 0.5, INK)
			_kj(pu, 2.6, 3.11, "楽", 0.62, INK)
	# büyük krem kâğıt fener (sol ön köşe): saçak altından demir kolla
	var lu := -5.55
	var lv := 3.25
	_bx(Vector3(lu + 0.25, 3.05, lv), Vector3(0.6, 0.05, 0.05), 0.0, DARK)
	_bx(Vector3(lu, 2.95, lv), Vector3(0.02, 0.2, 0.02), 0.0, DARK)
	var lxf := Transform3D(_xf.basis, _P(lu, 2.85, lv))
	var lmb := _b._mb(lxf.origin, 1.2)
	LazyFx.g("Furni").chochin(lmb, lmb, lxf, 1.7, LAMP, LAMP)
	_kj(lu, 2.48, lv + 0.36, "一", 0.24, INK)
	_kj(lu, 2.2, lv + 0.36, "楽", 0.3, INK)


# ------------------------------------------------------------------ tezgâh + tabureler
static func _counter_and_stools() -> void:
	# gövde: koyu ahşap, müşteri yüzünde gömme panel + dikey çıtalar, alt ayak dayama
	_bx(Vector3(0, 0.44, 1.3), Vector3(9.3, 0.82, 0.8), 0.02, WOOD)
	for k in 7:
		var pu := -4.65 + (k + 0.5) * 9.3 / 7.0
		_bx(Vector3(pu, 0.47, 1.71), Vector3(9.3 / 7.0 - 0.16, 0.56, 0.03), 0.01, WOOD.darkened(0.25))   # gömme panel
		_bx(Vector3(pu - 4.65 / 7.0, 0.47, 1.715), Vector3(0.07, 0.7, 0.04), 0.0, DARK)                 # panel dikmesi
	_bx(Vector3(0, 0.08, 1.74), Vector3(9.3, 0.12, 0.08), 0.01, DARK)          # süpürgelik
	_cy(Vector3(0, 0.2, 1.9), 0.03, 9.1, STEEL.darkened(0.3), 8, Basis(Vector3(0, 0, 1), PI * 0.5))   # ayak dayama borusu
	for k in 5:
		_bx(Vector3(-4.4 + k * 2.2, 0.2, 1.8), Vector3(0.04, 0.04, 0.2), 0.0, STEEL.darkened(0.3))
	# üst levha (ref Part I: açık renk), ön kalın kenar + damla pervazı
	_bx(Vector3(0, 0.895, 1.42), Vector3(9.5, 0.07, 1.15), 0.02, Color(0.9, 0.86, 0.78))
	_bx(Vector3(0, 0.86, 1.995), Vector3(9.5, 0.1, 0.05), 0.015, WOOD.darkened(0.1))
	# tezgâhın arka (usta) tarafında yükseltilmiş servis rafı
	_bx(Vector3(0, 1.1, 0.95), Vector3(9.3, 0.04, 0.22), 0.01, Color(0.82, 0.76, 0.66))
	for k in 6:
		_bx(Vector3(-4.6 + k * 1.84, 1.0, 0.95), Vector3(0.05, 0.16, 0.18), 0.0, WOOD.darkened(0.15))
	# tezgâh üstü: koltuk başına çubuk kutusu + baharat + peçete, sağ uçta kâse yığını, solda sake şişeleri
	for i in 4:
		var cu := -2.0 + i * 2.0
		if i == 3:
			cu = 2.0 + 0.95
		_rev(Vector3(cu, 0.93, 1.3), [Vector2(0.08, 0.0), Vector2(0.085, 0.18), Vector2(0.075, 0.185)], Color(0.62, 0.5, 0.36), 8, 0.3)
		for q in 5:
			_bx(Vector3(cu - 0.04 + q * 0.02, 1.15, 1.3 + (q % 2) * 0.02), Vector3(0.012, 0.16, 0.012), 0.0, Color(0.88, 0.76, 0.56))
		_rev(Vector3(cu + 0.22, 0.93, 1.3), [Vector2(0.035, 0.0), Vector2(0.04, 0.08), Vector2(0.02, 0.12), Vector2(0.012, 0.15)], Color(0.82, 0.32, 0.14), 8, 0.3)
		_rev(Vector3(cu + 0.34, 0.93, 1.3), [Vector2(0.035, 0.0), Vector2(0.04, 0.08), Vector2(0.02, 0.12), Vector2(0.012, 0.15)], Color(0.22, 0.14, 0.1), 8, 0.3)
		_bx(Vector3(cu - 0.26, 0.98, 1.3), Vector3(0.16, 0.1, 0.12), 0.0, Color(0.95, 0.94, 0.9))
	var bowl := [Vector2(0.03, 0.0), Vector2(0.1, 0.01), Vector2(0.15, 0.07), Vector2(0.155, 0.08), Vector2(0.14, 0.08)]
	for k in 4:
		_rev(Vector3(4.2, 0.93 + k * 0.06, 1.35), bowl, Color(0.74, 0.18, 0.14) if k % 2 == 0 else Color(0.95, 0.94, 0.9), 12, 0.4)
	for k in 2:
		_rev(Vector3(-4.2 + k * 0.28, 0.93, 1.35), [Vector2(0.09, 0.0), Vector2(0.11, 0.12), Vector2(0.1, 0.24), Vector2(0.04, 0.3), Vector2(0.035, 0.38)], Color(0.3, 0.22, 0.26), 10, 0.5)
	# tabureler (ref: siyah yuvarlak oturak, ince dikme, yuvarlak taban) — oturma üstü 0.48
	for i in 4:
		var su := -3.0 + i * 2.0
		_rev(Vector3(su, 0.0, 2.2), [Vector2(0.2, 0.0), Vector2(0.22, 0.015), Vector2(0.18, 0.04), Vector2(0.05, 0.06)], Color(0.14, 0.14, 0.15), 12, 0.5)
		_cy(Vector3(su, 0.25, 2.2), 0.028, 0.4, Color(0.3, 0.3, 0.32), 8)
		_prim("torus", Vector3(su, 0.2, 2.2), Vector3(0.3, 0.12, 0.3), Color(0.3, 0.3, 0.32), 10)
		_rev(Vector3(su, 0.4, 2.2), [Vector2(0.05, 0.0), Vector2(0.17, 0.015), Vector2(0.2, 0.04), Vector2(0.2, 0.065), Vector2(0.17, 0.08), Vector2(0.0, 0.082)], Color(0.1, 0.1, 0.12), 14, 0.5)


# ------------------------------------------------------------------ usta tarafı: arka tezgâh, kazanlar, davlumbaz
static func _kitchen_line() -> void:
	# arka tezgâh gövdesi (u -4.9..2.5) + paslanmaz üst
	_bx(Vector3(-1.2, 0.45, -0.82), Vector3(7.4, 0.86, 0.62), 0.02, Color(0.5, 0.5, 0.5))
	for k in 6:
		_bx(Vector3(-4.6 + k * 1.24 + 0.62, 0.48, -0.505), Vector3(1.14, 0.66, 0.02), 0.008, Color(0.6, 0.6, 0.61))   # dolap kapakları
		_bx(Vector3(-4.6 + k * 1.24 + 0.62, 0.72, -0.49), Vector3(0.22, 0.025, 0.02), 0.0, Color(0.3, 0.3, 0.3))
	_bx(Vector3(-1.2, 0.9, -0.82), Vector3(7.5, 0.05, 0.7), 0.01, STEEL)
	# ocak üstünde üç büyük kazan (kapaklı / açık et suyu), erişte kaynatıcısı + süzgeç sapları
	for k in 3:
		var pu := -4.0 + k * 1.15
		_rev(Vector3(pu, 0.925, -0.85), [Vector2(0.3, 0.0), Vector2(0.33, 0.02), Vector2(0.33, 0.5), Vector2(0.35, 0.52), Vector2(0.34, 0.54)], Color(0.68, 0.68, 0.7), 16, 0.8)
		_bx(Vector3(pu - 0.36, 1.33, -0.85), Vector3(0.06, 0.04, 0.12), 0.0, Color(0.25, 0.25, 0.25))
		_bx(Vector3(pu + 0.36, 1.33, -0.85), Vector3(0.06, 0.04, 0.12), 0.0, Color(0.25, 0.25, 0.25))
		if k == 1:
			_cy(Vector3(pu, 1.43, -0.85), 0.31, 0.01, Color(0.78, 0.6, 0.36), 16)   # açık et suyu
		else:
			_rev(Vector3(pu, 1.46, -0.85), [Vector2(0.35, 0.0), Vector2(0.3, 0.06), Vector2(0.06, 0.09), Vector2(0.05, 0.14), Vector2(0.0, 0.14)], Color(0.6, 0.6, 0.62), 16, 0.8)
	var bu := -0.4
	_bx(Vector3(bu, 1.15, -0.85), Vector3(0.9, 0.45, 0.55), 0.02, Color(0.62, 0.62, 0.64))   # erişte kaynatıcısı
	for q in 3:
		var hu := bu - 0.25 + q * 0.25
		_cy(Vector3(hu, 1.42, -0.85), 0.08, 0.12, Color(0.45, 0.45, 0.45), 8)
		_bx(Vector3(hu, 1.52, -0.62), Vector3(0.025, 0.025, 0.45), 0.0, WOOD, Basis(Vector3.RIGHT, deg_to_rad(-25)))
	# sağda kesme tahtası + soğan + kâse rafı (bölme önünde)
	_bx(Vector3(1.5, 0.94, -0.8), Vector3(0.7, 0.04, 0.4), 0.0, Color(0.78, 0.66, 0.48))
	for q in 3:
		_prim("sphere", Vector3(1.3 + q * 0.12, 0.99, -0.75), Vector3(0.08, 0.06, 0.08), Color(0.42, 0.62, 0.28), 8)
	# davlumbaz (eğik sac) + baca kanalı tavana
	_bx(Vector3(-2.85, 2.82, -0.85), Vector3(3.3, 0.42, 0.62), 0.03, STEEL.darkened(0.15))   # davlumbaz gövdesi
	_bx(Vector3(-2.85, 2.6, -0.85), Vector3(3.36, 0.05, 0.68), 0.01, STEEL.darkened(0.3))    # alt ağız dudağı
	_bx(Vector3(-2.85, 3.2, -1.0), Vector3(0.5, 0.36, 0.32), 0.02, STEEL.darkened(0.2))      # tavana kanal


# ------------------------------------------------------------------ bölme duvarı (mutfak önü): tahta, raflar, menü şeritleri, kapı
static func _partition() -> void:
	var v := -1.2
	_bx(Vector3(0, 1.7, v - 0.05), Vector3(10.1, 3.4, 0.12), 0.0, BOARD.darkened(0.15))
	var nb := 16
	for k in nb:   # tahta derzleri
		var pu := -5.0 + (k + 0.5) * 10.0 / nb
		if pu > 3.0 and pu < 4.3:
			continue
		_bx(Vector3(pu, 1.7, v + 0.02), Vector3(10.0 / nb - 0.03, 3.4, 0.02), 0.0, BOARD.darkened(0.05 * (k % 3)))
	# mutfak kapısı (u 3.65): koyu boşluk, kasa, kısa beyaz noren
	_bx(Vector3(3.65, 1.08, v + 0.01), Vector3(1.0, 2.1, 0.02), 0.0, Color(0.12, 0.1, 0.09))
	for sg in [-1.0, 1.0]:
		_bx(Vector3(3.65 + sg * 0.56, 1.1, v + 0.06), Vector3(0.1, 2.2, 0.1), 0.015, DARK)
	_bx(Vector3(3.65, 2.2, v + 0.06), Vector3(1.22, 0.1, 0.1), 0.015, DARK)
	for q in 2:
		_bx(Vector3(3.4 + q * 0.5, 1.88, v + 0.1), Vector3(0.48, 0.55, 0.015), 0.0, NOREN)
	# kâse rafları
	for r in 2:
		var ry := 1.55 + r * 0.42
		_bx(Vector3(1.3, ry, v + 0.15), Vector3(2.6, 0.04, 0.26), 0.01, WOOD)
		for k in 6:
			_rev(Vector3(0.2 + k * 0.42, ry + 0.02, v + 0.15), [Vector2(0.03, 0.0), Vector2(0.1, 0.01), Vector2(0.14, 0.07), Vector2(0.13, 0.08)], Color(0.74, 0.18, 0.14) if (k + r) % 2 == 0 else Color(0.95, 0.94, 0.9), 10, 0.3)
	for sg in [0.05, 2.55]:
		_bx(Vector3(sg, 1.75, v + 0.15), Vector3(0.04, 0.5, 0.24), 0.0, WOOD.darkened(0.2))
	# menü şeritleri (ahşap etiketler)
	var menu := ["醤油", "味噌", "塩", "豚骨", "餃子", "炒飯", "大盛"]
	for k in menu.size():
		var mu := -0.45 + k * 0.5
		_bx(Vector3(mu, 2.75, v + 0.04), Vector3(0.4, 0.62, 0.02), 0.0, LAMP)   # kâğıt menü: gece arkadan yanık
		_bx(Vector3(mu, 3.1, v + 0.05), Vector3(0.46, 0.05, 0.03), 0.0, DARK)
		_kj(mu, 2.75, v + 0.06, menu[k].substr(0, 1), 0.2, Color(0.12, 0.1, 0.08))
	_bx(Vector3(0, 3.24, v + 0.06), Vector3(10.1, 0.14, 0.12), 0.02, DARK)
	# iç tavan (tahta) + kirişler + iki sarkık lamba
	_bx(Vector3(0, 3.34, 0.82), Vector3(10.1, 0.04, 4.1), 0.0, BOARD.darkened(0.25))
	for k in 4:
		_bx(Vector3(-4.2 + k * 2.8, 3.26, 0.82), Vector3(0.14, 0.12, 4.1), 0.015, DARK)
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * 2.0, 3.12, 1.3), Vector3(0.012, 0.4, 0.012), 0.0, Color(0.1, 0.1, 0.1))
		_rev(Vector3(sg * 2.0, 2.8, 1.3), [Vector2(0.0, 0.0), Vector2(0.16, 0.02), Vector2(0.2, 0.1), Vector2(0.17, 0.2), Vector2(0.05, 0.24)], LAMP, 12, 0.4)
	# usta tezgâhı üstünde floresan çubuk lamba (tavana vidalı kasa + ışıklı tüp): gece tezgâh içi aydınlık
	_bx(Vector3(-0.6, 3.27, -0.5), Vector3(7.0, 0.08, 0.16), 0.0, STEEL.darkened(0.2))
	_bx(Vector3(-0.6, 3.2, -0.5), Vector3(6.8, 0.06, 0.08), 0.0, LAMP)
	for sg in [-1.0, 1.0]:   # müşteri tarafı tavanında kâğıt ışık panelleri (kirişler arası, gece yanar)
		_bx(Vector3(sg * 2.1, 3.27, 1.0), Vector3(2.4, 0.02, 1.2), 0.0, LAMP)
		_bx(Vector3(sg * 2.1, 3.29, 1.0), Vector3(2.5, 0.03, 1.3), 0.0, DARK)


# ------------------------------------------------------------------ ön saçak: dikişli sac, oluk, alın tahtası, eğik uç örtüsü
static func _hisashi() -> void:
	var L := sqrt(pow(EAVE_V + 1.2, 2.0) + pow(HIS_TOP - EAVE_Y, 2.0)) + 0.1
	var t := atan2(HIS_TOP - EAVE_Y, EAVE_V + 1.2)
	var rot := Basis(Vector3.RIGHT, t)
	var nrm := rot * Vector3.UP
	var mid_v := (EAVE_V - 1.2) * 0.5
	var mid := Vector3(0, (EAVE_Y + HIS_TOP) * 0.5 - 0.04, mid_v)
	_bx(mid, Vector3(11.6, 0.08, L), 0.02, ROOF, rot)
	var nr := 24
	for k in nr + 1:   # dikiş (standing seam) kaburgaları
		var ru := -5.8 + k * 11.6 / nr
		_bx(mid + nrm * 0.06 + Vector3(ru, 0, 0), Vector3(0.05, 0.05, L), 0.0, ROOF_D, rot)
	# ağız: alın tahtası + yarım boru oluk + köşe iniş boruları
	_bx(Vector3(0, EAVE_Y - 0.1, EAVE_V + 0.02), Vector3(11.7, 0.18, 0.05), 0.0, DARK)
	_cy(Vector3(0, EAVE_Y - 0.12, EAVE_V + 0.12), 0.08, 11.6, ROOF_D, 8, Basis(Vector3(0, 0, 1), PI * 0.5))
	for sg in [-1.0, 1.0]:
		# yan uçta eğik alın tahtası (kenara bakınca sac kalınlığı görünmesin)
		_bx(mid + Vector3(sg * 5.82, -0.02, 0), Vector3(0.05, 0.2, L), 0.0, DARK, rot)
	# üst kata birleşme sacı (yağmur kapağı)
	_bx(Vector3(0, HIS_TOP + 0.03, -1.15), Vector3(11.6, 0.06, 0.25), 0.0, ROOF_D)
	# saçağı taşıyan konsollar (ön dikmelerden dışa)
	for sg in [-1.0, 1.0]:
		_bx(Vector3(sg * 5.15, 3.17, 3.35), Vector3(0.14, 0.14, 0.95), 0.015, DARK, Basis(Vector3.RIGHT, deg_to_rad(-6)))


# ------------------------------------------------------------------ üst kat (mutfak / ev): pencereler, tabela, beşik çatı, su tankı
static func _upper_floor() -> void:
	# ön yüz (v=-1.2), saçak üstünden 6.35'e
	var fy0 := HIS_TOP
	var fh := 6.35 - fy0
	_bx(Vector3(0, fy0 + fh * 0.5, -1.25), Vector3(10.5, fh, 0.16), 0.0, PLASTER)
	_bx(Vector3(0, 6.3, -1.15), Vector3(10.6, 0.14, 0.12), 0.02, DARK)   # tepe kirişi
	for pu in [-5.15, -1.6, 1.6, 5.15]:
		_bx(Vector3(pu, fy0 + fh * 0.5, -1.14), Vector3(0.18, fh, 0.08), 0.015, DARK)
	for sg in [-1.0, 1.0]:
		_window(Vector3(sg * 3.35, 5.45, -1.17), 2.2, 1.05, 0.0)
	# tabela: koyu çerçeveli ahşap levha "一楽"
	_bx(Vector3(0, 5.45, -1.1), Vector3(2.6, 0.95, 0.08), 0.02, DARK)
	_bx(Vector3(0, 5.45, -1.05), Vector3(2.4, 0.78, 0.04), 0.01, Color(0.86, 0.74, 0.52))
	_kj(-0.48, 5.45, -1.02, "一", 0.6, INK)
	_kj(0.42, 5.45, -1.02, "楽", 0.66, INK)
	# beşik çatı (mahya u boyunca), dikişli sac, yan alın tahtaları, mahya örtüsü
	var rv := -3.3
	var ry := 7.4
	var half := 2.75
	var drop := 1.05
	var t := atan2(drop, half)
	var L := sqrt(half * half + drop * drop) + 0.05
	for sd in [-1.0, 1.0]:   # +1 ön eğim
		var rot := Basis(Vector3.RIGHT, t * sd)
		var mid := Vector3(0, ry - drop * 0.5 - 0.04, rv + sd * half * 0.5)
		_bx(mid, Vector3(11.3, 0.08, L), 0.02, ROOF, rot)
		var nrm := rot * Vector3.UP
		for k in 23:
			_bx(mid + nrm * 0.06 + Vector3(-5.5 + k * 0.5, 0, 0), Vector3(0.05, 0.05, L), 0.0, ROOF_D, rot)
		for sg in [-1.0, 1.0]:
			_bx(mid + Vector3(sg * 5.66, -0.04, 0), Vector3(0.06, 0.22, L), 0.0, DARK, rot)
		_bx(Vector3(0, ry - drop - 0.12, rv + sd * (half + 0.02)), Vector3(11.4, 0.16, 0.05), 0.0, DARK)
	_cy(Vector3(0, ry + 0.02, rv), 0.1, 11.4, ROOF_D, 8, Basis(Vector3(0, 0, 1), PI * 0.5))
	# beşik üçgenleri (yan duvar uzantısı)
	for sg in [-1.0, 1.0]:
		_slab_u(sg * WALL_U, PackedVector2Array([Vector2(6.35, -5.45), Vector2(6.35, -1.15), Vector2(ry - 0.12, rv)]), 0.2, PLASTER, 6.0)
		_bx(Vector3(sg * (WALL_U + 0.11), 6.85, rv), Vector3(0.04, 0.45, 0.6), 0.0, DARK)   # havalandırma kafesi
	# su tankı (ref: çatı üstünde silindir tank): ahşap ayaklı platform, çember bantlı gövde, konik kapak
	var tu := -3.2
	var tv := rv
	_bx(Vector3(tu, 7.62, tv), Vector3(1.7, 0.1, 1.7), 0.02, WOOD)
	for a in [-1.0, 1.0]:
		for c in [-1.0, 1.0]:
			_bx(Vector3(tu + a * 0.7, 7.3, tv + c * 0.7), Vector3(0.12, 0.6, 0.12), 0.015, DARK)
	_rev(Vector3(tu, 7.67, tv), [Vector2(0.72, 0.0), Vector2(0.75, 0.05), Vector2(0.75, 1.55), Vector2(0.72, 1.6)], Color(0.62, 0.56, 0.5), 20, 2.0)
	for k in 3:
		_rev(Vector3(tu, 7.9 + k * 0.5, tv), [Vector2(0.765, 0.0), Vector2(0.765, 0.07)], Color(0.38, 0.34, 0.32), 20, 2.0)
	_rev(Vector3(tu, 9.27, tv), [Vector2(0.76, 0.0), Vector2(0.4, 0.25), Vector2(0.08, 0.36), Vector2(0.0, 0.37)], Color(0.5, 0.45, 0.42), 20, 2.0)
	_cy(Vector3(tu + 0.8, 8.2, tv), 0.05, 1.6, ROOF_D, 8)   # inen boru
	# sol pencerenin önünde dar balkon (ref: üst katta korkuluklu çıkma): saçak sacına oturan döşeme, ahşap korkuluk
	var bu0 := -4.75
	var bu1 := -1.95
	var by := HIS_TOP + 0.06
	_bx(Vector3((bu0 + bu1) * 0.5, by, -0.78), Vector3(bu1 - bu0, 0.08, 0.84), 0.015, WOOD)
	for k in 3:
		var pu: float = bu0 + 0.05 + k * (bu1 - bu0 - 0.1) * 0.5
		_bx(Vector3(pu, by - 0.12, -0.45), Vector3(0.1, _his_y(-0.45) * 0.0 + 0.2, 0.1), 0.0, DARK)   # döşeme takozu
	for k in 2:
		_bx(Vector3((bu0 + bu1) * 0.5, by + 0.35 + k * 0.42, -0.4), Vector3(bu1 - bu0, 0.06, 0.07), 0.015, DARK)
	_bx(Vector3((bu0 + bu1) * 0.5, by + 0.83, -0.4), Vector3(bu1 - bu0 + 0.1, 0.06, 0.12), 0.015, WOOD)
	for k in 13:
		_bx(Vector3(bu0 + 0.08 + k * (bu1 - bu0 - 0.16) / 12.0, by + 0.42, -0.4), Vector3(0.035, 0.78, 0.035), 0.0, DARK)
	for su in [bu0, bu1]:
		_bx(Vector3(su, by + 0.42, -0.8), Vector3(0.06, 0.06, 0.8), 0.0, DARK)
		_bx(Vector3(su, by + 0.45, -0.4), Vector3(0.09, 0.9, 0.09), 0.01, DARK)
		_bx(Vector3(su, by + 0.83, -0.8), Vector3(0.06, 0.06, 0.8), 0.0, WOOD)
	# ocak bacası (arka sağ), çatıdan çıkar
	_cy(Vector3(3.7, 6.6, -4.9), 0.22, 3.6, Color(0.34, 0.32, 0.31), 12)
	_rev(Vector3(3.7, 8.4, -4.9), [Vector2(0.3, 0.0), Vector2(0.32, 0.08), Vector2(0.1, 0.28), Vector2(0.0, 0.3)], Color(0.24, 0.23, 0.23), 12, 1.0)


## pencere: koyu iç, kasa, ortada kayıt, cam (gece yanar), denizlik; c = yüz merkezi, w genişlik, h yükseklik
static func _window(c: Vector3, w: float, h: float, extra: float) -> void:
	var f := 1.0 if c.z > -3.0 else -1.0   # dış yüz yönü (v)
	_bx(c, Vector3(w + 0.22, h + 0.22, 0.06), 0.015, DARK)
	_bx(c + Vector3(0, 0, f * 0.03), Vector3(w, h, 0.02), 0.0, MB.WIN_KEY)
	_bx(c + Vector3(0, 0, f * 0.05), Vector3(0.06, h, 0.03), 0.0, DARK)
	for q in [-1.0, 1.0]:
		_bx(c + Vector3(q * w * 0.25, 0, f * 0.05), Vector3(0.03, h, 0.02), 0.0, DARK)
	_bx(c + Vector3(0, 0, f * 0.05), Vector3(w, 0.03, 0.02), 0.0, DARK)
	_bx(c + Vector3(0, -h * 0.5 - 0.14, f * 0.07), Vector3(w + 0.36, 0.06, 0.18), 0.01, WOOD)
	if extra > 0.0:
		_bx(c + Vector3(0, h * 0.5 + 0.2, f * 0.3), Vector3(w + 0.4, 0.05, 0.62), 0.0, ROOF_D, Basis(Vector3.RIGHT, deg_to_rad(-f * 18.0)))


# ------------------------------------------------------------------ arka cephe (v=-5.4): mutfak kapısı, kafes pencere, odun, fıçı
static func _back() -> void:
	var v := -5.4
	_bx(Vector3(0, 3.18, v), Vector3(10.5, 6.35, 0.16), 0.0, PLASTER)
	for pu in [-5.15, -1.6, 1.6, 5.15]:
		_bx(Vector3(pu, 3.18, v - 0.1), Vector3(0.18, 6.35, 0.08), 0.015, DARK)
	_bx(Vector3(0, 3.55, v - 0.12), Vector3(10.6, 0.2, 0.1), 0.02, DARK)
	var nb := 30
	for k in nb:
		_bx(Vector3(-5.1 + (k + 0.5) * 10.2 / nb, 0.65, v - 0.1), Vector3(10.2 / nb - 0.025, 0.9, 0.025), 0.0, BOARD.darkened(0.05 * (k % 3)))
	# kapı + küçük saçak
	_bx(Vector3(-3.2, 1.1, v - 0.1), Vector3(1.0, 2.1, 0.04), 0.01, WOOD.darkened(0.1))
	for q in 3:
		_bx(Vector3(-3.2, 0.5 + q * 0.6, v - 0.13), Vector3(0.9, 0.04, 0.02), 0.0, DARK)
	_bx(Vector3(-3.2, 2.3, v - 0.4), Vector3(1.6, 0.05, 0.7), 0.0, ROOF_D, Basis(Vector3.RIGHT, deg_to_rad(15)))
	_window(Vector3(0.0, 1.9, v - 0.1), 1.6, 0.9, 0.0)
	for sg in [-1.0, 1.0]:
		_window(Vector3(sg * 3.35, 5.0, v - 0.1), 1.8, 1.0, 0.0)
	# odun yığını, fıçılar, kasalar
	for r in 3:
		for k in 6 - r:
			_cy(Vector3(1.6 + k * 0.24 + r * 0.12, 0.12 + r * 0.21, v - 0.5), 0.11, 0.9, Color(0.5, 0.36, 0.22).darkened(0.05 * (k % 3)), 7, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 2:
		_rev(Vector3(-1.4 + k * 0.7, 0.0, v - 0.5), [Vector2(0.26, 0.0), Vector2(0.3, 0.35), Vector2(0.26, 0.7), Vector2(0.0, 0.7)], Color(0.48, 0.34, 0.2), 12, 0.8)
	_bx(Vector3(4.2, 0.25, v - 0.45), Vector3(0.6, 0.5, 0.5), 0.02, Color(0.62, 0.5, 0.34))
	_bx(Vector3(4.25, 0.7, v - 0.45), Vector3(0.5, 0.4, 0.45), 0.02, Color(0.58, 0.46, 0.3))


# ------------------------------------------------------------------ doğu yan (sokaktan bakınca sağ): saçaklı pencere, afişler, gaz tüpleri
static func _east_side() -> void:
	var u := WALL_U + 0.12
	var wb := Basis(Vector3.UP, PI * 0.5)   # yüz +u'ya baksın
	# saçaklı pencere (usta tarafı)
	var wc := Vector3(u, 2.0, -0.2)
	_bx(wc, Vector3(2.0, 1.2, 0.06), 0.015, DARK, wb)
	_bx(wc + Vector3(0.03, 0, 0), Vector3(1.8, 1.0, 0.02), 0.0, MB.WIN_KEY, wb)
	_bx(wc + Vector3(0.05, 0, 0), Vector3(0.05, 1.0, 0.03), 0.0, DARK, wb)
	_bx(wc + Vector3(0.08, -0.65, 0), Vector3(2.2, 0.06, 0.18), 0.01, WOOD, wb)
	_bx(wc + Vector3(0.38, 0.8, 0), Vector3(2.4, 0.05, 0.7), 0.0, Color(0.3, 0.3, 0.33), wb * Basis(Vector3.RIGHT, deg_to_rad(-20)))
	# afişler (eğik kâğıtlar)
	var posters := [[1.7, 2.6, 6.0], [2.3, 1.85, -8.0], [0.85, 3.0, 3.0], [-3.6, 2.3, -5.0]]
	for p in posters:
		_bx(Vector3(u + 0.02, p[1], p[0]), Vector3(0.4, 0.58, 0.008), 0.0, Color(0.93, 0.9, 0.82), wb * Basis(Vector3.BACK, deg_to_rad(p[2])))
		_bx(Vector3(u + 0.03, p[1] + 0.1, p[0]), Vector3(0.24, 0.05, 0.006), 0.0, Color(0.3, 0.25, 0.22), wb * Basis(Vector3.BACK, deg_to_rad(p[2])))
	# iki gaz tüpü + duvar kelepçesi + boru
	for k in 2:
		var gv := -2.0 - k * 0.6
		var gu := u + 0.32
		_rev(Vector3(gu, 0.0, gv), [Vector2(0.22, 0.0), Vector2(0.24, 0.04), Vector2(0.24, 1.1), Vector2(0.2, 1.22), Vector2(0.1, 1.3), Vector2(0.06, 1.32)], Color(0.48, 0.3, 0.24), 14, 1.4)
		_cy(Vector3(gu, 1.38, gv), 0.035, 0.12, Color(0.6, 0.55, 0.4), 8)
		_b.kanji(_L(gu + 0.245, 0.7, gv), "ガス", 0.16, Color(0.18, 0.12, 0.1), _yaw - 90.0)
	_bx(Vector3(u + 0.1, 1.0, -2.3), Vector3(0.12, 0.05, 1.2), 0.0, DARK)
	# üst kat pencere
	var uc := Vector3(u, 5.3, -3.3)
	_bx(uc, Vector3(1.8, 1.0, 0.06), 0.015, DARK, wb)
	_bx(uc + Vector3(0.03, 0, 0), Vector3(1.6, 0.82, 0.02), 0.0, MB.WIN_KEY, wb)
	_bx(uc + Vector3(0.05, 0, 0), Vector3(0.05, 0.82, 0.03), 0.0, DARK, wb)


# ------------------------------------------------------------------ batı yan: kafes pencere, kasalar, afiş
static func _west_side() -> void:
	var u := -WALL_U - 0.12
	var wb := Basis(Vector3.UP, -PI * 0.5)
	var wc := Vector3(u, 2.0, -3.3)
	_bx(wc, Vector3(1.6, 1.0, 0.06), 0.015, DARK, wb)
	_bx(wc + Vector3(-0.03, 0, 0), Vector3(1.4, 0.82, 0.02), 0.0, MB.SHOJI_KEY, wb)
	for k in 5:
		_bx(wc + Vector3(-0.05, 0, -0.56 + k * 0.28), Vector3(0.03, 0.82, 0.03), 0.0, DARK, wb)
	for k in 2:
		_bx(wc + Vector3(-0.05, -0.2 + k * 0.4, 0), Vector3(1.4, 0.03, 0.03), 0.0, DARK, wb)
	_bx(Vector3(u - 0.35, 0.3, -1.6), Vector3(0.6, 0.6, 0.6), 0.02, Color(0.6, 0.48, 0.32))
	_bx(Vector3(u - 0.3, 0.28, -0.9), Vector3(0.5, 0.56, 0.55), 0.02, Color(0.55, 0.43, 0.28))
	_bx(Vector3(u - 0.02, 2.4, 1.3), Vector3(0.42, 0.6, 0.008), 0.0, Color(0.93, 0.9, 0.82), wb * Basis(Vector3.BACK, deg_to_rad(5)))
	var uc := Vector3(u, 5.3, -3.3)
	_bx(uc, Vector3(1.8, 1.0, 0.06), 0.015, DARK, wb)
	_bx(uc + Vector3(-0.03, 0, 0), Vector3(1.6, 0.82, 0.02), 0.0, MB.WIN_KEY, wb)


# ------------------------------------------------------------------ çarpışma (görünen kütlelerle örtüşür)
static func _collision() -> void:
	for sg in [-1.0, 1.0]:
		_col(Vector3(sg * (WALL_U + 0.03), 1.65, 0.895), Vector3(0.28, 3.3, 4.19))    # ön bölüm yan duvarı (görünen sıva + dikme: u 5.03..5.33, v -1.2..3.0)
	_col(Vector3(0, 3.18, -3.35), Vector3(10.66, 6.35, 4.45))              # mutfak + üst kat bloğu (arka kaplama v -5.55 dahil)
	# arka sokak eşyası: odun yığını, fıçılar, kasalar; batı kasaları (katı, üstüne çıkılır)
	for r in 3:   # odun yığını: kütük sırası başına basamak (piramit)
		_col(Vector3(2.2, 0.12 + r * 0.21, -5.9), Vector3(1.18 - r * 0.24, 0.12, 0.68))
	for k in 2:
		_b._collide_cyl(_P(-1.4 + k * 0.7, 0.35, -5.9), 0.29, 0.7)
	_col(Vector3(4.22, 0.45, -5.85), Vector3(0.6, 0.9, 0.5))
	_col(Vector3(-WALL_U - 0.47, 0.3, -1.6), Vector3(0.56, 0.6, 0.56))
	_col(Vector3(-WALL_U - 0.42, 0.28, -0.9), Vector3(0.46, 0.56, 0.51))
	_col(Vector3(0, 0.465, 1.3), Vector3(9.3, 0.93, 0.9))                   # tezgâh gövdesi + üst levha
	for i in 4:   # tezgâh üstü eşya öbekleri (çubuk kutusu, şişeler, peçete) ve kâse yığını / sake şişeleri
		var cu := -2.0 + i * 2.0 if i < 3 else 2.95
		_col(Vector3(cu + 0.04, 1.03, 1.3), Vector3(0.66, 0.2, 0.18))
	_col(Vector3(4.2, 1.06, 1.35), Vector3(0.28, 0.26, 0.28))
	_col(Vector3(-1.2, 0.75, -0.82), Vector3(7.5, 1.5, 0.7))              # arka tezgâh + kazanlar / kaynatıcı (görünen 1.6 m)
	# ön saçak (eğik)
	var t := rad_to_deg(atan2(HIS_TOP - EAVE_Y, EAVE_V + 1.2))
	var L := sqrt(pow(EAVE_V + 1.2, 2.0) + pow(HIS_TOP - EAVE_Y, 2.0))
	_col(Vector3(0, (EAVE_Y + HIS_TOP) * 0.5 - 0.08, (EAVE_V - 1.2) * 0.5), Vector3(11.6, 0.16, L), t)
	# üst beşik çatı iki eğim
	var tt := rad_to_deg(atan2(1.05, 2.75))
	var LL := sqrt(2.75 * 2.75 + 1.05 * 1.05)
	for sd in [-1.0, 1.0]:
		_col(Vector3(0, 7.4 - 0.525 - 0.08, -3.3 + sd * 1.375), Vector3(11.3, 0.16, LL), tt * sd)
	# balkon döşemesi + korkuluk
	_col(Vector3(-3.35, HIS_TOP + 0.06, -0.78), Vector3(2.8, 0.1, 0.84))
	_col(Vector3(-3.35, HIS_TOP + 0.5, -0.4), Vector3(2.8, 0.9, 0.1))
	# su tankı, gaz tüpleri, baca
	_b._collide_cyl(_P(-3.2, 8.45, -3.3), 0.76, 1.6)
	for k in 2:
		_b._collide_cyl(_P(WALL_U + 0.44, 0.66, -2.0 - k * 0.6), 0.24, 1.32)
	_b._collide_cyl(_P(3.7, 7.5, -4.9), 0.24, 1.8)
