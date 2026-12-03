extends RefCounted
## Konoha suru + yan kapılar, elle modellenmiş modül. Kaynak (_tmp/bld/village_wall/ref/):
##  - Invasion_of_Konoha.png: yüksek, açık ten / bej dikey panelli düz sur yüzü, üst kenarda koyu başlık + ince korkuluk çizgisi
##  - Pains_Invasion_Begins.png: sur iç yüzü dikey tahta / panel, önünde borular (kapı binasında kullanıldı)
##  - kapılar: main_gate.gd (ana A-Un kapısının küçük kardeşi: MainGate.side_flat)
##
## Sur YERLEŞİMİ eski Builder.wall_ring ile birebir aynı (aynı açı adımı, boşluk testi, zemin ölçümü, taban / tepe formülü, çarpışma
## kutusu + başlık); yalnız görünüş ve şekle uygun çarpışma değişti. Bir parça (1.2° adımda ~30.6 m) = tekrarlayan modül:
##  - gövde (düz kutu: komşu parçalarla derz vermeden birleşsin), taş etek, dış yüzde dikey panel derzleri + yatay kuşak,
##    iç yüzde seyrek derz, dışta iki konik payanda (çarpışma: dışbükey prizma), üstte koyu başlık (yuvarlak burunlu: iki uzun silindir),
##    dış kenarda korkuluk (dikme + iki küpeşte; çarpışma ince çit), iç kenarda alçak bordür, iç yüzde gece yanan duvar feneri.
## İnce ayrıntılar küçük _mb boyutuyla verilir (220 m'de söner).
##
## KULLANIM (build_konoha "# ---- sur + kapılar"):
##   VillageWall.ring(b, R, WALL_H, 5.0, wall_c, gaps, 1.2, Color(0.5, 0.2, 0.15), 6.0, WALL_H)     # b.wall_ring yerine
##   VillageWall.gate(b, ga, R, 1.6, 1.2)                                                          # b.village_gate yerine (yan kapılar)
##   VillageWall.segment(b, mid_deg, R, L, bot, top, 5.0, wall_c, top_col)                         # kaya ucu / su kapısı parçaları için (isteğe bağlı)
## Ana kapı: MainGate.place(b, 180.0, R, 2.4).

const MainGate := preload("res://scripts/world/konoha_b/main_gate.gd")
const STONE := Color(0.66, 0.64, 0.6)
const LAMP := Color(1.0, 0.85, 0.5)   # Builder.LANTERN_GLOW
const RAIL := Color(0.3, 0.2, 0.16)

static var _b: Builder
static var _flat := false            # önizleme: düz zemin (y 0)
static var _off := Vector2.ZERO      # önizleme: konum kaydırma
static var _rot := 0.0               # önizleme: açı döndürme (yerleşim açısından düşülür)
static var _xf: Transform3D
static var _yaw := 0.0
static var _gaps: Array = []          # ring çağrısının boşlukları: kapıya / boşluğa yakın payanda atlanır
static var _r := 1460.0


## Builder.wall_ring ile aynı yerleşim
static func ring(b: Builder, r: float, h: float, thick: float, col: Color, gaps: Array, step := 4.0, top_col := Color(0.5, 0.2, 0.15), rise_cap := -1.0, flat_top := NAN) -> void:
	_b = b
	_gaps = gaps
	_r = r
	var a := 0.0
	while a < 360.0:
		var mid := a + step * 0.5
		var skip := false
		for g in gaps:
			var d := absf(fmod(mid - float(g[0]) + 540.0, 360.0) - 180.0)
			if d < float(g[1]) * 0.5:
				skip = true
		if not skip:
			var rad := deg_to_rad(mid)
			var L := 2.0 * PI * r * step / 360.0 + 0.4
			var lo := 0.0
			var top := h
			if not _flat:
				var gg := b._ground_off(r * sin(rad), r * cos(rad), L * 0.5)
				lo = gg.x
				for k in 9:
					var aa := deg_to_rad(a + step * k / 8.0)
					for rr in [r - thick * 0.5, r + thick * 0.5]:
						var wp2 := b.w(Vector3(rr * sin(aa), 0, rr * cos(aa)))
						lo = minf(lo, Game.terrain_height(wp2.x, wp2.z) - b.origin.y)
				top = (minf(gg.y, gg.x + rise_cap) if rise_cap >= 0.0 else gg.y) + h
			if not is_nan(flat_top):
				top = maxf(flat_top, lo + 3.0)
			var bot := minf(lo, 0.0) - 2.0
			segment(b, mid, r, L, bot, top, thick, col, top_col, lo)
		a += step
	_gaps = []


## sur boşluğu (wall_ring'in atladığı parçalar) kapı açısına göre [en düşük, en yüksek] derece farkı
static func hole(ga: float, gap_deg: float, step: float) -> Vector2:
	var lo := 0.0
	var hi := 0.0
	var a := 0.0
	while a < 360.0:
		var mid := a + step * 0.5
		var dd := fmod(mid - ga + 540.0, 360.0) - 180.0
		if absf(dd) < gap_deg * 0.5:
			lo = minf(lo, dd - step * 0.5)
			hi = maxf(hi, dd + step * 0.5)
		a += step
	return Vector2(lo, hi)


## yan kapı: kapı açısında, sur boşluğunu (asimetrikse geniş ucuna göre) tamamen örten kapı binası
static func gate(b: Builder, ga: float, r: float, gap_deg: float, step: float) -> void:
	_b = b
	var hl := hole(ga, gap_deg, step)
	var half := maxf(absf(hl.x), absf(hl.y)) / 360.0 * TAU * r + 0.6
	var a := deg_to_rad(ga)
	var c := Vector2(r * sin(a), r * cos(a))
	var y0 := 0.0
	if not _flat:
		y0 = b._ground_off(c.x, c.y, half + 4.0).x
	var pa := deg_to_rad(ga - _rot)
	var pc := Vector2(r * sin(pa), r * cos(pa)) + _off
	MainGate.side_flat(b, ga - _rot, pc.x, pc.y, y0, half)


# ------------------------------------------------------------------ önizleme (prev.sh / chk.sh): 260° yan kapısı + iki yanda 3'er sur parçası
static func build(b: Builder, x: float, n: float, _dn: float) -> void:
	var R := 1460.0
	var ga := 260.0
	_flat = true
	_rot = ga - 180.0
	_off = Vector2(x, n + R)
	var wall_c := Color(0.86, 0.76, 0.58)
	# pencere: kapının ±4.2° dışı atlanır (karşı açıda 351.6° boşluk) + kapı boşluğu
	ring(b, R, 28.0, 5.0, wall_c, [[ga, 1.6], [fmod(ga + 180.0, 360.0), 351.6, false]], 1.2, Color(0.5, 0.2, 0.15), 6.0, 28.0)
	if OS.get_environment("VW_NOGATE") == "":
		gate(b, ga, R, 1.6, 1.2)
	_flat = false
	_rot = 0.0
	_off = Vector2.ZERO


# ------------------------------------------------------------------ bir sur parçası (modül)
static func segment(b: Builder, mid_deg: float, r: float, L: float, bot: float, top: float, thick: float, col: Color, top_col: Color, lo := NAN) -> void:
	_b = b
	if is_nan(lo):
		lo = bot + 2.0
	var pa := deg_to_rad(mid_deg - _rot)
	var c := Vector2(r * sin(pa), r * cos(pa)) + _off
	var outv := Vector3(sin(pa), 0, -cos(pa))
	var uu := Vector3(-cos(pa), 0, -sin(pa))
	_xf = Transform3D(Basis(uu, Vector3.UP, outv), b.w(Vector3(c.x, 0, c.y)))
	_yaw = 180.0 - (mid_deg - _rot)
	var t2 := thick * 0.5
	var hb := L * 0.5
	var seam := col.darkened(0.2)
	# gövde + taş etek
	_box(Vector3(0, (bot + top) * 0.5, 0), Vector3(L, top - bot, thick), col, L)
	_box(Vector3(0, (bot + lo + 1.2) * 0.5, 0), Vector3(L, lo + 1.2 - bot, thick + 0.5), STONE, L)
	# dış yüz: dikey panel derzleri (3.8 m) + yatay kuşak; iç yüz seyrek derz (7.6 m)
	var y_lo := lo + 1.2
	var y_hi := top - 0.4
	var u := -hb + 2.5
	while u < hb - 1.0:
		_box(Vector3(u, (y_lo + y_hi) * 0.5, t2 + 0.02), Vector3(0.14, y_hi - y_lo, 0.04), seam, 1.4)
		u += 5.1
	_box(Vector3(0, top - 7.0, t2 + 0.03), Vector3(L, 0.3, 0.04), seam, 1.4)
	_box(Vector3(0, top - 1.2, t2 + 0.03), Vector3(L, 0.5, 0.04), seam, 1.4)
	for ui in [-hb * 0.5, hb * 0.5]:
		_box(Vector3(ui, (y_lo + y_hi) * 0.5, -t2 - 0.02), Vector3(0.12, y_hi - y_lo, 0.04), seam, 1.4)
	# payandalar: dışta sura yaslanan eğik dikdörtgen kütle (yumuşak kenar) + taş ayak; çarpışma görünenle aynı eğik kutu
	var pb := Vector2(lo + 0.9, t2 + 1.75)    # (y, v) alt uç: ön yüz ayakta ~2.15 m dışarıda
	var pt := Vector2(top - 4.0, t2 - 0.2)    # üst uç: sura gömülür
	var bl := (pt - pb).length()
	var phi := atan2(pb.y - pt.y, pt.x - pb.x)   # dikeyden içe eğim
	# modül başına bir payanda (ortada, ~30 m arayla); kapı / boşluk kenarına 6 m'den yakınsa atlanır (kapı binasının önüne taşmasın)
	var bs: Array = [0.0]
	for g in _gaps:
		if g.size() > 2:   # önizleme penceresi (kapı değil)
			continue
		var dd := absf(fmod(mid_deg - float(g[0]) + 540.0, 360.0) - 180.0)
		if dd < float(g[1]) * 0.5 + rad_to_deg(6.0 / _r) + 0.6:
			bs = []
	for su in bs:
		var bc := Vector3(su, (pb.x + pt.x) * 0.5, (pb.y + pt.y) * 0.5)
		var rot := Basis(Vector3.RIGHT, -phi)
		var wpb := _xf * bc
		_b._mb(wpb, 6.0).add_soft(wpb, Vector3(3.4, bl, 1.6), 0.2, col.darkened(0.06), _xf.basis * rot, 1)
		b._collide(wpb, Vector3(3.0, bl - 0.4, 1.56), _yaw, Vector3(rad_to_deg(-phi), 0, 0))
		_box(Vector3(su, (lo - 1.0 + lo + 1.3) * 0.5, t2 + 1.45), Vector3(3.8, 2.3, 2.9), STONE, 3.0)   # payanda ayağı
		_col(Vector3(su, (lo - 1.0 + lo + 1.3) * 0.5, t2 + 1.45), Vector3(3.8, 2.3, 2.9))
	# başlık: yuvarlak burunlu koyu kapak (gövde genişliğinde kutu + iki kenarda uzun silindir), üstünde yürünür
	_box(Vector3(0, top + 0.4, 0), Vector3(L, 0.8, thick), top_col, L)
	for f in [1.0]:   # dış burun (iç kenarda bordür var)
		var wpc := _xf * Vector3(0, top + 0.4, f * t2)
		_b._mb(wpc, L).add_xf("cyl", Transform3D(_xf.basis * Basis(Vector3(0, 0, 1), PI * 0.5) * Basis.from_scale(Vector3(0.8, L, 0.8)), wpc), top_col, 6)
	# korkuluk (dış kenar): dikmeler ~7.7 m, küpeşte
	var ry := top + 0.8
	u = -hb + 1.0
	while u < hb - 0.5:
		_box(Vector3(u, ry + 0.55, t2 + 0.1), Vector3(0.1, 1.1, 0.1), RAIL, 1.2)
		u += hb * 0.5
	_box(Vector3(0, ry + 1.08, t2 + 0.1), Vector3(L, 0.08, 0.08), RAIL, 1.4)
	_box(Vector3(0, ry + 0.12, -t2 + 0.25), Vector3(L, 0.24, 0.3), top_col.darkened(0.15), 1.4)   # iç bordür
	# iç yüz duvar feneri (gece yanar)
	_box(Vector3(0, top - 2.95, -t2 - 0.3), Vector3(0.5, 0.1, 0.6), RAIL, 1.0)
	_box(Vector3(0, top - 3.3, -t2 - 0.45), Vector3(0.42, 0.6, 0.42), LAMP, 1.0)
	# çarpışma: gövde (eski wall_ring ile aynı), başlık (yürünür), korkuluk çiti
	_col(Vector3(0, (bot + top) * 0.5, 0), Vector3(L, top - bot, thick))
	_col(Vector3(0, (bot + lo + 1.0) * 0.5, 0), Vector3(L, lo + 1.0 - bot, thick + 0.5))   # taş etek
	_col(Vector3(0, top + 0.4, 0.2), Vector3(L, 0.8, thick + 0.4))   # dış yuvarlak burun dahil
	_col(Vector3(0, ry + 0.56, t2 + 0.1), Vector3(L, 1.12, 0.08))


static func _box(c: Vector3, size: Vector3, col: Color, sz: float) -> void:
	var wp := _xf * c
	_b._mb(wp, sz).add_xf("box", Transform3D(_xf.basis * Basis.from_scale(size), wp), col)


static func _col(c: Vector3, size: Vector3) -> void:
	_b._collide(_xf * c, size, _yaw)
