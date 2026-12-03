extends RefCounted
## KONOHA KÜTÜPHANESİ (木ノ葉図書館) — elle 3B model (2026-12-03). Kaynak: refs/furniture/Konoha_Library.png (giriş: pembe sıva,
## alt kısımda dikey ahşap kaplama + üst çıtası, mavi çerçeveli dört bölmeli pencere, kahverengi kasalı girintili mavi cam kapı,
## kapının yanında duvara asılı yarım silindir tabela: koyu kapaklı, krem yüzlü, yeşil dikey "木ノ葉図書処" yazısı), ek açı:
## _tmp/bld/library/ref/Konoha_Archive_Library.png (aynı köyün arşiv binası: kapı üstünde çerçeveli ahşap levha, kalın kapı kasası),
## iç mekân refs/furniture/Konoha_Archive_Library_Inside.PNG (iki kat yüksekliğinde kitaplık salonu -> dışta iki kat pencere sırası).
## Kaynakta görünmeyen çatı / yan / arka cephe binanın kendi diliyle: aynı pencere + kaplama çepeçevre, kat kuşağı, parapetli düz çatı,
## cam tavan feneri (okuma salonu ışığı), su tankı, arka servis kapısı.
##
## ÇAĞRI: build(b, 168.0, tn - 140.0, -1.0)  (dn = -1: cephe güneye; eski SpecialBuildings.library ile aynı yer ve yön)
## Eksen: bina yereli (u, y, v): u = cepheye bakınca sağ, v = cepheden DIŞARI, y yukarı. Köy: lx = x - dn * u, ln = n + dn * v.
## Zemin: y = 0 bina merkezindeki yer (b.yoff'u yerleştiren ayarlar; eski fonksiyon _g ile merkezde ölçüyordu).
##
## BAĞLANTI NOKTALARI (u, y, v):
##   ayak izi           : u -12..12, v -7.5..7.5 (eski 24 x 15), kaide 0..0.5 (u ±12.3, v ±7.8), parapet tepesi y 10.2
##   ön cephe yüzü      : v = 7.5 (= eski front = nc + dn * 7.5)
##   ana kapı           : girinti içinde, kapı yüzü v = 7.05, merkez (0, 2.05, 7.05), açıklık u ±1.4, y 0.5..3.6
##   kapı önü noktası   : (0, 0, 9.6)  — basamaklar v 7.5..9.0 (üst y 0.5 -> 0.25), önü serbest
##   tabela (図書処)     : (2.45, 2.6, 7.5..8.25) duvara asılı, katı
##   ön saksılar        : u -11.4..-2.6 ve 6.0..11.4, v 7.5..8.4 (0.7 yüksek, katı)
##   arka servis kapısı : (7.2, 1.6, -7.5) dışa -v, basamak v -7.5..-8.6
##   çatı               : düz, y 9.5 (yürünür), parapet 0.7; tank (6.5, v -3), cam fener u -3..3 boyunca v ±1.4
## Kapı etkileşimi / iç mekân bu dosyada YOK.

const W := 24.0
const D := 15.0
const H := 9.5

const C_WALL := Color(0.94, 0.8, 0.84)
const C_TRIM := Color(0.82, 0.64, 0.68)
const C_PLANK := Color(0.6, 0.4, 0.33)
const C_FRAME := Color(0.33, 0.48, 0.62)
const C_REVEAL := Color(0.42, 0.26, 0.22)
const C_PLINTH := Color(0.72, 0.68, 0.68)
const C_COPING := Color(0.55, 0.38, 0.34)


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var T := Transform3D(Basis(Vector3.UP, 0.0 if dn < 0.0 else PI), b.w(Vector3(x, 0, n)))
	var kyaw := 0.0 if dn < 0.0 else 180.0
	# kaide + gövde (ön duvar ayrı: kapı girintisi)
	_bx(b, T, Vector3(0, 0.25, 0), Vector3(W + 0.6, 0.5, D + 0.6), 0.06, C_PLINTH)
	_cl(b, T, Vector3(0, 0.25, 0), Vector3(W + 0.6, 0.5, D + 0.6))
	_bx(b, T, Vector3(0, 0.5 + (H - 0.5) * 0.5, -0.25), Vector3(W, H - 0.5, D - 0.5), 0.06, C_WALL)
	_cl(b, T, Vector3(0, 0.5 + (H - 0.5) * 0.5, -0.25), Vector3(W, H - 0.5, D - 0.5))
	var Ff := T * Transform3D(Basis(), Vector3(0, 0, D * 0.5))
	_front_wall(b, Ff)
	# cepheler: pencere sıraları + ahşap kaplama + kat kuşağı + saçak kornişi
	var Fb := T * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -D * 0.5))
	var Fl := T * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-W * 0.5, 0, 0))
	var Fr := T * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(W * 0.5, 0, 0))
	_face(b, Ff, W, [-9.6, -4.8, 4.8, 9.6], [-9.6, -4.8, 4.8, 9.6], true, [[-1.5, 3.15]])
	_face(b, Fb, W, [-9.6, -4.8, 0.0, 4.8], [-9.6, -4.8, 0.0, 4.8, 9.6], true, [[6.2, 8.2]])
	_face(b, Fl, D, [-4.8, 0.0, 4.8], [-4.8, 0.0, 4.8], false, [])
	_face(b, Fr, D, [-4.8, 0.0, 4.8], [-4.8, 0.0, 4.8], false, [])
	_back_door(b, Fb, 7.2)
	# köşe yağmur boruları (arka iki köşe) — çatı kenarından inip kaidede dirsek
	for s in [-1.0, 1.0]:
		var px: float = s * (W * 0.5 - 0.45)
		_tube(b, Fb, [Vector3(px, H + 0.2, 0.55), Vector3(px, H - 0.3, 0.2), Vector3(px, 1.0, 0.2), Vector3(px, 0.6, 0.45)], 0.11, C_COPING, Vector3(0, 0, 1))
		for k in 3:
			_bx(b, Fb, Vector3(px, 2.5 + k * 2.6, 0.1), Vector3(0.36, 0.08, 0.22), 0.0, C_COPING.darkened(0.25))
	# yan duvarlarda dış klima üniteleri (Konoha sokak dili) + kapı üstü duvar lambası
	for F in [Fl, Fr]:
		for k in 2:
			var ax := -2.4 + k * 4.8
			_bx(b, F, Vector3(ax, 5.35, 0.36), Vector3(1.3, 0.85, 0.62), 0.05, Color(0.86, 0.86, 0.84))
			_pr(b, F, "cyl", Vector3(ax - 0.2, 5.35, 0.68), Vector3(0.6, 0.04, 0.6), Color(0.3, 0.3, 0.33), Vector3(90, 0, 0), 10)
			_bx(b, F, Vector3(ax, 4.98, 0.3), Vector3(1.1, 0.06, 0.5), 0.0, Color(0.5, 0.5, 0.52))
			_tube(b, F, [Vector3(ax + 0.55, 5.2, 0.3), Vector3(ax + 0.8, 5.1, 0.08), Vector3(ax + 0.8, 1.0, 0.08)], 0.04, Color(0.85, 0.85, 0.85), Vector3(0, 0, 1), 5)
	_bx(b, Ff, Vector3(0, 4.15, 0.18), Vector3(0.12, 0.12, 0.36), 0.0, Color(0.25, 0.25, 0.27))
	_pr(b, Ff, "cone", Vector3(0, 4.05, 0.38), Vector3(0.5, 0.25, 0.5), Color(0.25, 0.25, 0.27), Vector3.ZERO, 10)
	_pr(b, Ff, "sphere", Vector3(0, 3.92, 0.38), Vector3(0.26, 0.2, 0.26), MB.SHOJI_LIT, Vector3.ZERO, 8)
	# yarım silindir tabela (ref: kapının sağında duvara asılı)
	_sign(b, Ff, Vector3(2.45, 2.6, 0.0), x, n, dn, kyaw)
	# kapı üstü çerçeveli ahşap levha (木ノ葉図書館)
	_bx(b, Ff, Vector3(0, 7.15, 0.12), Vector3(7.4, 1.7, 0.24), 0.08, C_COPING)
	_bx(b, Ff, Vector3(0, 7.15, 0.27), Vector3(6.8, 1.2, 0.08), 0.0, Color(0.86, 0.66, 0.42))
	for s in [-1.0, 1.0]:
		_bx(b, Ff, Vector3(s * 3.5, 7.15, 0.3), Vector3(0.18, 1.5, 0.12), 0.0, C_COPING.darkened(0.15), Basis(Vector3.FORWARD, deg_to_rad(s * 0.0)))
	b.kanji(Vector3(x, 7.15, n + dn * (D * 0.5 + 0.33)), "木ノ葉図書館", 0.95, Color(0.18, 0.11, 0.08), kyaw)
	# giriş basamakları
	_bx(b, Ff, Vector3(0, 0.385, 0.45), Vector3(4.6, 0.27, 0.9), 0.04, C_PLINTH.lightened(0.05))
	_cl(b, Ff, Vector3(0, 0.385, 0.45), Vector3(4.6, 0.27, 0.9))
	_bx(b, Ff, Vector3(0, 0.125, 1.1), Vector3(5.2, 0.25, 0.8), 0.04, C_PLINTH.lightened(0.1))
	_cl(b, Ff, Vector3(0, 0.125, 1.1), Vector3(5.2, 0.25, 0.8))
	# ön saksılar + çalılar (ref: kaplama önünde yeşil çalı)
	for g in [[-7.0, 8.8], [8.7, 5.4]]:
		var gx: float = g[0]
		var gw: float = g[1]
		_bx(b, Ff, Vector3(gx, 0.35, 0.45), Vector3(gw, 0.7, 0.9), 0.06, C_PLINTH.darkened(0.05))
		_bx(b, Ff, Vector3(gx, 0.71, 0.45), Vector3(gw - 0.3, 0.03, 0.6), 0.0, Color(0.3, 0.22, 0.16))
		_bx(b, Ff, Vector3(gx, 1.21, 0.45), Vector3(gw - 0.2, 1.02, 0.8), 0.2, Color(0.31, 0.58, 0.27))   # sürekli çit gövdesi
		_cl(b, Ff, Vector3(gx, 0.35, 0.45), Vector3(gw, 0.7, 0.9), Vector3.ZERO, 0.06)   # saksı
		_cl(b, Ff, Vector3(gx, 1.21, 0.45), Vector3(gw - 0.2, 1.02, 0.8), Vector3.ZERO, 0.2)   # budanmış çit (görünenle birebir)
		var cnt := int(gw / 1.1)
		for k in cnt:
			var bu: float = gx - gw * 0.5 + (k + 0.5) * gw / cnt
			_pr(b, Ff, "sphere", Vector3(bu, 1.15 + 0.1 * float(k % 2), 0.45), Vector3(1.25, 1.0 + 0.15 * float(k % 3), 0.9), Color(0.32, 0.6, 0.28).darkened(0.05 * float(k % 3)), Vector3.ZERO, 8)
	# çatı: parapet + kiremit rengi başlık, döşeme, cam fener, tank, merdiven kulübesi
	_roof(b, T)


# ---------------------------------------------------------------- yardımcılar (hospital.gd ile aynı desen)

static func _yaw(F: Transform3D) -> float:
	return rad_to_deg(atan2(F.basis.z.x, F.basis.z.z))


static func _bx(b: Builder, F: Transform3D, c: Vector3, s: Vector3, bev: float, col: Color, rb := Basis()) -> void:
	# yumuşak kenar (BRIEF 2026-12-03): r en ince kenarın ~%18'i (ana kütle 0.15-0.35, kiriş / pervaz 0.03-0.1, çerçeve 0.02-0.04);
	# ana kütlede seg 2 (yuvarlak), ince parçada seg 1; < 4.5 cm düz kutu
	var p := F * c
	var mn := minf(s.x, minf(s.y, s.z))
	var mx := maxf(s.x, maxf(s.y, s.z))
	var r := clampf(maxf(mn * 0.18, bev), 0.02, 0.32)
	var seg := 2 if mn >= 1.5 else 1
	if mn < 0.13:   # ince levha / çubuk / kabartma panel: r < 2.3 cm görünmez, bütçe için düz kutu (BRIEF: küçük süste düz kutu)
		r = 0.0
	b._mb(p, mx).add_soft(p, s, r, col, F.basis * rb, seg)


static func _pr(b: Builder, F: Transform3D, kind: String, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO, seg := 8) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add(kind, p, s, col, rot + Vector3(0, _yaw(F), 0), seg)


static func _cl(b: Builder, F: Transform3D, c: Vector3, s: Vector3, rot := Vector3.ZERO, bev := 0.0) -> void:
	# görünen kutu _bx -> add_soft ile yuvarlak kenarlı: çarpışma aynı yarıçap / dilimle üretilen köşe noktalarının dışbükey
	# kabuğu (görünenle birebir; keskin kutu köşesi yalayan ışında / omuzda görünmez köşe kalıyordu). İnce parça: düz kutu.
	var mn := minf(s.x, minf(s.y, s.z))
	if rot != Vector3.ZERO or mn < 0.13:
		b._collide(F * c, s, _yaw(F), rot)
		return
	var h := s * 0.5
	var r := minf(clampf(maxf(mn * 0.18, bev), 0.02, 0.32), mn * 0.5 * 0.95)
	var seg := 2 if mn >= 1.5 else 1
	var inner := h - Vector3(r, r, r)
	var seen := {}
	var pts := PackedVector3Array()
	for ax in 3:
		for sgn in [-1.0, 1.0]:
			var a1 := (ax + 1) % 3
			var a2 := (ax + 2) % 3
			for k1 in 2 * seg + 2:
				for k2 in 2 * seg + 2:
					var q := Vector3.ZERO
					q[ax] = sgn * h[ax]
					q[a1] = (-h[a1] + r * k1 / seg) if k1 <= seg else (h[a1] - r * (2 * seg + 1 - k1) / seg)
					q[a2] = (-h[a2] + r * k2 / seg) if k2 <= seg else (h[a2] - r * (2 * seg + 1 - k2) / seg)
					var inn := q.clamp(-inner, inner)
					var d := q - inn
					var pos := inn + d.normalized() * r
					var key := Vector3i((pos * 1000.0).round())
					if seen.has(key):
						continue
					seen[key] = true
					pts.append(F.basis * pos)
	b._collide_convex(F * c, pts, maxf(h.x, maxf(h.y, h.z)))


static func _tube(b: Builder, F: Transform3D, pts: Array, r: float, col: Color, up := Vector3.UP, seg := 6) -> void:
	var wp := []
	var rr := []
	for p in pts:
		wp.append(F * (p as Vector3))
		rr.append(r)
	var span := (wp[0] as Vector3).distance_to(wp[wp.size() - 1])
	LazyFx.g("Loft").tube(b._mb(wp[0], span), wp, rr, col, seg, 3, true, true, Callable(), F.basis * up)


## Pencere: yüz yerel (duvar z = 0). Ref: mavi kasa, ortada dikme, üstte ince yatay kayıt (üst bölmeler küçük), altta denizlik
static func _window(b: Builder, F: Transform3D, x: float, y: float, w: float, h: float) -> void:
	var fr := C_FRAME
	_bx(b, F, Vector3(x, y, 0.03), Vector3(w - 0.16, h - 0.16, 0.06), 0.0, MB.WIN_KEY)
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(x + s * (w * 0.5 - 0.09), y, 0.1), Vector3(0.18, h, 0.2), 0.03, fr)
		_bx(b, F, Vector3(x, y + s * (h * 0.5 - 0.09), 0.1), Vector3(w, 0.18, 0.2), 0.03, fr)
	_bx(b, F, Vector3(x, y, 0.08), Vector3(0.1, h - 0.2, 0.14), 0.0, fr)
	_bx(b, F, Vector3(x, y + h * 0.27, 0.08), Vector3(w - 0.2, 0.1, 0.14), 0.0, fr)
	_bx(b, F, Vector3(x, y - h * 0.5 - 0.08, 0.17), Vector3(w + 0.3, 0.14, 0.34), 0.04, fr.lightened(0.25))


## Bir cephe: alt kaplama (dikey tahta + üst çıta), kat kuşağı, iki kat pencere, saçak kornişi.
## gaps: kaplamanın kesildiği [x0, x1] aralıkları (kapı / tabela)
static func _face(b: Builder, F: Transform3D, L: float, low: Array, up: Array, long: bool, gaps: Array) -> void:
	var ext := 0.3 if long else 0.0   # köşe karesini uzun cephe örter
	# dikey ahşap kaplama (ref: alt ~2 m, tahta tahta ton farkı, üstte yatay çıta)
	var pw := 0.48
	var cnt := int(L / pw)
	for k in cnt:
		var px := -L * 0.5 + (k + 0.5) * L / cnt
		var skip := false
		for g in gaps:
			if px > float(g[0]) - 0.2 and px < float(g[1]) + 0.2:
				skip = true
		if skip:
			continue
		var c := C_PLANK.darkened(0.05 * float(k % 3)).lightened(0.04 * float((k / 3) % 2))
		_bx(b, F, Vector3(px, 1.45, 0.06), Vector3(L / cnt - 0.04, 1.9, 0.1), 0.025, c)
	var segs := _split(-L * 0.5 - ext, L * 0.5 + ext, gaps)
	for sg in segs:
		var a: float = sg[0]
		var e: float = sg[1]
		_bx(b, F, Vector3((a + e) * 0.5, 2.45, 0.11), Vector3(e - a, 0.14, 0.22), 0.03, C_PLANK.darkened(0.2))
		_cl(b, F, Vector3((a + e) * 0.5, 2.45, 0.11), Vector3(e - a, 0.14, 0.22))
		var pa := maxf(a, -L * 0.5)
		var pe := minf(e, L * 0.5)
		if pe > pa:   # tahta kaplama katmanı (köşede ışın kaplamadan geçip gövdeyi ıskalamasın)
			_cl(b, F, Vector3((pa + pe) * 0.5, 1.45, 0.06), Vector3(pe - pa, 1.9, 0.1))
	# kat kuşağı + saçak kornişi
	_bx(b, F, Vector3(0, 4.75, 0.09), Vector3(L + ext * 0.6, 0.26, 0.18), 0.04, C_TRIM)
	_bx(b, F, Vector3(0, H - 0.25, 0.14), Vector3(L + ext * 1.0, 0.5, 0.28), 0.05, C_TRIM)
	_cl(b, F, Vector3(0, H - 0.25, 0.14), Vector3(L + ext * 1.0, 0.5, 0.28), Vector3.ZERO, 0.05)
	_bx(b, F, Vector3(0, H - 0.6, 0.07), Vector3(L + ext * 0.5, 0.2, 0.14), 0.0, C_TRIM.lightened(0.08))
	for wx in low:
		_window(b, F, wx, 3.55, 2.1, 1.9)
	for wx in up:
		_window(b, F, wx, 6.95, 2.1, 2.0)


static func _split(a: float, e: float, gaps: Array) -> Array:
	var out := []
	var cur := a
	var gs := gaps.duplicate()
	gs.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
	for g in gs:
		if float(g[0]) > cur:
			out.append([cur, float(g[0])])
		cur = maxf(cur, float(g[1]))
	if cur < e:
		out.append([cur, e])
	return out


## Ön duvar (0.5 kalın, kapı girintisi): yüz yereli z -0.5..0
static func _front_wall(b: Builder, Ff: Transform3D) -> void:
	var dw := 1.4
	var top := 3.6
	for s in [-1.0, 1.0]:
		var cx: float = s * (dw + (W * 0.5 - dw) * 0.5)
		_bx(b, Ff, Vector3(cx, 0.5 + (H - 0.5) * 0.5, -0.25), Vector3(W * 0.5 - dw, H - 0.5, 0.5), 0.0, C_WALL)
		_cl(b, Ff, Vector3(cx, 0.5 + (H - 0.5) * 0.5, -0.25), Vector3(W * 0.5 - dw, H - 0.5, 0.5))
	_bx(b, Ff, Vector3(0, (top + H) * 0.5, -0.25), Vector3(dw * 2.0, H - top, 0.5), 0.0, C_WALL)
	_cl(b, Ff, Vector3(0, (top + H) * 0.5, -0.25), Vector3(dw * 2.0, H - top, 0.5))
	# kahverengi kasa (girinti yanakları + tavanı) ve dış pervaz
	for s in [-1.0, 1.0]:
		_bx(b, Ff, Vector3(s * (dw - 0.05), 0.5 + (top - 0.5) * 0.5, -0.25), Vector3(0.1, top - 0.5, 0.5), 0.0, C_REVEAL)
		_bx(b, Ff, Vector3(s * (dw + 0.12), 0.5 + (top - 0.4) * 0.5, 0.04), Vector3(0.24, top - 0.4, 0.1), 0.03, C_REVEAL.darkened(0.1))
	_bx(b, Ff, Vector3(0, top - 0.05, -0.25), Vector3(dw * 2.0, 0.1, 0.5), 0.0, C_REVEAL)
	_bx(b, Ff, Vector3(0, top + 0.12, 0.04), Vector3(dw * 2.0 + 0.48, 0.24, 0.1), 0.03, C_REVEAL.darkened(0.1))
	# mavi cam çift kanat: kalın kasa, iki yatay kayıt (ref), kulplar
	_bx(b, Ff, Vector3(0, 0.5 + (top - 0.6) * 0.5, -0.47), Vector3(dw * 2.0 - 0.1, top - 0.6, 0.06), 0.0, Color(0.3, 0.38, 0.44))
	for s in [-1.0, 1.0]:
		var lx: float = s * dw * 0.5
		for e in [-1.0, 1.0]:
			_bx(b, Ff, Vector3(lx + e * (dw * 0.5 - 0.09), 0.5 + (top - 0.6) * 0.5, -0.42), Vector3(0.18, top - 0.6, 0.1), 0.02, C_FRAME)
		for yy in [0.6, 1.55, 2.4, top - 0.18]:
			_bx(b, Ff, Vector3(lx, yy, -0.42), Vector3(dw, 0.16, 0.1), 0.0, C_FRAME)
		_bx(b, Ff, Vector3(s * 0.18, 1.6, -0.35), Vector3(0.06, 0.7, 0.06), 0.0, Color(0.78, 0.78, 0.8))
	_bx(b, Ff, Vector3(0, 0.52, -0.25), Vector3(dw * 2.0, 0.04, 0.5), 0.0, C_PLINTH.darkened(0.1))   # eşik


static func _back_door(b: Builder, F: Transform3D, x: float) -> void:
	_bx(b, F, Vector3(x, 1.85, 0.06), Vector3(2.1, 2.9, 0.12), 0.03, C_REVEAL)
	_bx(b, F, Vector3(x, 1.8, 0.13), Vector3(1.7, 2.6, 0.06), 0.0, C_FRAME)
	_bx(b, F, Vector3(x, 2.4, 0.17), Vector3(1.2, 1.0, 0.04), 0.0, MB.WIN_KEY)
	_bx(b, F, Vector3(x + 0.6, 1.6, 0.2), Vector3(0.08, 0.3, 0.08), 0.0, Color(0.78, 0.78, 0.8))
	_bx(b, F, Vector3(x, 3.65, 0.6), Vector3(2.8, 0.14, 1.2), 0.03, C_COPING, Basis(Vector3.RIGHT, deg_to_rad(12.0)))
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(x + s * 1.2, 3.3, 0.3), Vector3(0.1, 0.6, 0.6), 0.0, C_COPING.darkened(0.2), Basis(Vector3.RIGHT, deg_to_rad(-40.0)))
	_bx(b, F, Vector3(x, 0.25, 0.55), Vector3(2.6, 0.5, 1.1), 0.04, C_PLINTH)
	_cl(b, F, Vector3(x, 0.25, 0.55), Vector3(2.6, 0.5, 1.1))
	# arkada kitap sandıkları (kâğıt / tomar teslimatı)
	for k in 3:
		var c := Vector3(x + 2.0 + 0.85 * float(k == 1), 0.3 + 0.6 * float(k == 2), 0.8)
		_bx(b, F, c, Vector3(0.8, 0.6, 0.7), 0.04, Color(0.62, 0.48, 0.32).darkened(0.05 * k))
		_cl(b, F, c, Vector3(0.8, 0.6, 0.7))


## Yarım silindir tabela: koyu kahve gövde, krem kavisli yüz, üst / alt koyu kapak, dikey yeşil yazı
static func _sign(b: Builder, Ff: Transform3D, c: Vector3, x: float, n: float, dn: float, kyaw: float) -> void:
	# yarısı duvara gömülü koyu kahve silindir gövde; önünde daha basık-uzun krem eliptik yüz (yanlarda kahve kenar görünür)
	var h := 3.3
	_pr(b, Ff, "cyl", Vector3(c.x, c.y, 0.05), Vector3(1.3, h, 1.3), Color(0.4, 0.24, 0.2), Vector3.ZERO, 16)
	_pr(b, Ff, "cyl", Vector3(c.x, c.y, 0.02), Vector3(1.04, h - 0.24, 1.5), Color(0.95, 0.93, 0.84), Vector3.ZERO, 16)
	for yy in [c.y + h * 0.5 + 0.16, c.y - h * 0.5 - 0.12]:
		_pr(b, Ff, "cyl", Vector3(c.x, yy, 0.05), Vector3(1.56, 0.3 if yy > c.y else 0.24, 1.56), Color(0.27, 0.28, 0.3), Vector3.ZERO, 16)
	b._collide_cyl(Ff * Vector3(c.x, c.y + 0.02, 0.05), 0.72, h + 0.56)   # görünen yarım silindirle aynı (eski kutu köşelerde görünmez duvardı)
	var chars := ["木", "ノ", "葉", "図", "書", "処"]
	for i in chars.size():
		var yy := c.y + h * 0.5 - 0.38 - i * 0.5
		b.kanji(Vector3(x - dn * c.x, yy, n + dn * (D * 0.5 + 0.78)), chars[i], 0.46, Color(0.2, 0.42, 0.3), kyaw)


static func _roof(b: Builder, T: Transform3D) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	# parapet (dört kenar) + başlık
	for k in 4:
		var F := T * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		var al := hw if k % 2 == 0 else hd
		var dp := hd if k % 2 == 0 else hw
		var ln := al * 2.0 if k % 2 == 0 else al * 2.0 - 0.6   # kısa kenar uzun kenarın arasına girer (köşede üst üste yüz yok)
		_bx(b, F, Vector3(0, H + 0.3, dp - 0.15), Vector3(ln, 0.6, 0.3), 0.0, C_WALL.darkened(0.04))
		_bx(b, F, Vector3(0, H + 0.66, dp - 0.12), Vector3(al * 2.0 + 0.12 if k % 2 == 0 else al * 2.0 - 1.1, 0.12, 0.5), 0.03, C_COPING)
		_cl(b, F, Vector3(0, H + 0.36, dp - 0.15), Vector3(ln, 0.72, 0.3))
	_bx(b, T, Vector3(0, H + 0.02, 0), Vector3(W - 0.6, 0.04, D - 0.6), 0.0, Color(0.6, 0.6, 0.62))
	# cam tavan feneri: alçak kasnak + iki eğik cam yüz + mahya, kayıtlar
	var fl := 6.0
	_bx(b, T, Vector3(0, H + 0.3, 0), Vector3(fl + 0.4, 0.6, 3.2), 0.04, C_WALL.darkened(0.08))
	_cl(b, T, Vector3(0, H + 0.3, 0), Vector3(fl + 0.4, 0.6, 3.2))
	var sl := atan2(0.9, 1.4)
	for s in [-1.0, 1.0]:
		_bx(b, T, Vector3(0, H + 1.05, s * 0.7), Vector3(fl, 0.06, 1.66), 0.0, MB.WIN_KEY, Basis(Vector3.RIGHT, s * sl))
		for k in 7:
			_bx(b, T, Vector3(-fl * 0.5 + k * fl / 6.0, H + 1.1, s * 0.7), Vector3(0.08, 0.08, 1.66), 0.0, C_FRAME, Basis(Vector3.RIGHT, s * sl))
	_bx(b, T, Vector3(0, H + 1.52, 0), Vector3(fl + 0.1, 0.14, 0.18), 0.0, C_FRAME.darkened(0.2))
	for s in [-1.0, 1.0]:
		var tri := PackedVector2Array([Vector2(-1.5, 0.0), Vector2(1.5, 0.0), Vector2(0.0, 0.92)])
		var o := T * Vector3(s * fl * 0.5, H + 0.6, 0)
		var Bs := T.basis * Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
		# alın üçgeni: slab yerel (y, z) -> (y yukarı, z derinlik), kalınlık x boyunca
		var pts := PackedVector2Array()
		for p in tri:
			pts.append(Vector2(p.y, p.x))
		b._mb(o, 3.0).add_slab(pts, 0.1, C_FRAME, Transform3D(Bs, o))
	var hp := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			hp.append(Vector3(sx * fl * 0.5, -0.45, sz * 1.5))
		hp.append(Vector3(sx * fl * 0.5, 0.47, 0.0))
	var hc := T * Vector3(0, H + 1.05, 0)
	var pp := PackedVector3Array()
	for p in hp:
		pp.append(T.basis * (p as Vector3))
	b._collide_convex(hc, pp, 3.0)
	# su tankı: dört ayak + kuşaklı silindir + kubbe kapak
	var tc := Vector3(6.5, H, -3.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_bx(b, T, tc + Vector3(sx * 0.85, 0.5, sz * 0.85), Vector3(0.14, 1.0, 0.14), 0.0, Color(0.4, 0.4, 0.44))
	_bx(b, T, tc + Vector3(0, 1.0, 0), Vector3(2.2, 0.1, 2.2), 0.0, Color(0.4, 0.4, 0.44))
	_pr(b, T, "cyl", tc + Vector3(0, 2.15, 0), Vector3(2.4, 2.2, 2.4), Color(0.8, 0.82, 0.84), Vector3.ZERO, 16)
	for k in 2:
		_pr(b, T, "cyl", tc + Vector3(0, 1.6 + k * 1.1, 0), Vector3(2.52, 0.1, 2.52), Color(0.6, 0.62, 0.66), Vector3.ZERO, 16)
	_pr(b, T, "hemi", tc + Vector3(0, 3.25, 0), Vector3(2.4, 0.8, 2.4), Color(0.74, 0.76, 0.78), Vector3.ZERO, 16)
	b._collide_cyl(T * (tc + Vector3(0, 1.65, 0)), 1.2, 3.3)
	b._collide_cyl(T * (tc + Vector3(0, 3.4, 0)), 0.8, 0.5)   # kubbe kapak
	# merdiven kulübesi (çatıya çıkış)
	var hc2 := Vector3(-7.5, H, -3.6)
	_bx(b, T, hc2 + Vector3(0, 1.3, 0), Vector3(3.0, 2.6, 2.4), 0.05, C_WALL)
	_bx(b, T, hc2 + Vector3(0, 2.7, 0), Vector3(3.5, 0.2, 2.9), 0.04, C_COPING)
	_bx(b, T, hc2 + Vector3(0, 1.05, 1.22), Vector3(1.0, 2.0, 0.06), 0.0, C_FRAME)
	_cl(b, T, hc2 + Vector3(0, 1.4, 0), Vector3(3.5, 2.8, 2.9))
	# çatıda kıvrılan mor kablo (Konoha çatı dili) kulübeden tanka
	_tube(b, T, [hc2 + Vector3(1.5, 2.0, 0.4), hc2 + Vector3(3.0, 0.4, 1.0), Vector3(0.0, H + 0.12, -2.6), Vector3(4.0, H + 0.12, -3.4), tc + Vector3(-1.2, 1.6, 0)], 0.1, Color(0.47, 0.4, 0.64), Vector3(0, 0, 1))
