extends RefCounted
## Hōzuki-jō (鬼灯城, "Kızıl Fener Kalesi", Kan Hapishanesi) — Çimen Ülkesi; Kusagakure'nin denetlediği en büyük hapishane.
## Kaynak: Narutopedia "Hōzuki Castle" (2026-12-01): uçurum üstünde, çevresi girdaplarla dolu su (yüzerek kaçan boğulur),
## ölüm tuzakları, arama ışıkları + siren, mahkûmların chakrası Katon: Ten no Rō ile mühürlü; gardiyanlar cop + köpek.
## Görünüş sıfırdan: girdaplı göl, kayalık ada, ada tepesinde sur + kuleler, ortada katlı kale ve tepesinde dev kızıl fener (hōzuki).
const MAP := Vector2(-12900.0, 5750.0)   # Kusagakure'nin (-11380, 4410) kuzeybatısı, düz çimen ova
const LAKE_R := 92.0
const ISLE_R := 46.0
const TOP := 30.0                         # ada platosu (göl yatağının dibinden; su yüzünden ~24 m)
const STONE := Color(0.5, 0.48, 0.45)
const ROCK := Color(0.36, 0.34, 0.32)
const WOOD := Color(0.28, 0.18, 0.12)
const ROOF := Color(0.18, 0.2, 0.24)
const LANT := Color(1.0, 0.42, 0.12)

static var ext: Node3D = null
static var at := Vector3.ZERO
static var lights: Array = []
static var _swirls: Array = []
static var _t := 0.0


static func pos() -> Vector3:
	var p := Game.from_map(MAP)
	p.y = Game.terrain_height(p.x, p.z)
	return p


## Kapının önü (plato, kalenin girişi): kanıt deposu / teslim yeri
static func gate_pos() -> Vector3:
	var p := pos()
	return p + Vector3(0, TOP + 0.2, ISLE_R - 12.0)


## Köprünün kara ayağı (kaçış / bırakılma noktası)
static func shore_pos() -> Vector3:
	var p := pos() + Vector3(0, 0, LAKE_R + 22.0)
	p.y = Game.ground_height(p.x, p.z)
	return p


static func site() -> Dictionary:
	return {"id": "hozuki", "name": "Hōzuki-jō", "x": MAP.x, "y": MAP.y, "r": 6.0}


static func tick(dt: float) -> void:
	if Game.player == null or Game.world == null or Game.profile.is_empty():
		return
	var d: float = Game.player.global_position.distance_to(pos())
	if is_instance_valid(ext) and d > 2600.0:
		drop()
	elif not is_instance_valid(ext) and d < 2000.0:
		_build()
	if not is_instance_valid(ext):
		return
	# kapı: alarmda (siren), isyanda ya da kaçış sürerken açık; başka her zaman kapalı (2026-12-01 kullanıcı: "hapsolurken kapı açık")
	var C = LazyFx.g("Capture")
	var cd: Dictionary = C.D()
	set_gate(C.alarm_hozuki() or bool(C.yard.get("riot", false)) or (not bool(cd.get("in", false)) and bool(cd.get("tenro", false))))
	_t += dt
	# girdaplar döner; arama ışıkları gece göl ve köprüyü tarar
	for i in _swirls.size():
		var s: Node3D = _swirls[i]
		if is_instance_valid(s):
			s.rotation.y -= dt * (0.9 + 0.25 * i)
	var night: bool = Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.76
	for i in lights.size():
		var l: SpotLight3D = lights[i]
		if not is_instance_valid(l):
			continue
		l.visible = night or LazyFx.g("Capture").alarm_hozuki()
		var a := _t * 0.35 + i * TAU / lights.size()
		var tgt: Vector3 = pos() + Vector3(cos(a) * LAKE_R * 0.8, 0.5, sin(a) * LAKE_R * 0.8)
		l.look_at(tgt, Vector3.UP)


static func drop() -> void:
	if is_instance_valid(ext):
		ext.queue_free()
	ext = null
	gate = null
	_gate_open = false
	lights = []
	_swirls = []
	for it in Interact.items.duplicate():
		if String(it.get("kind", "")) == "hozuki_gate":
			Interact.items.erase(it)


static func _build() -> void:
	at = pos()
	var b = Builder.new(Game.world, at.x, -at.z, at.y, "HozukiJo")
	b.landscape = false
	ext = b.root
	var rng := RandomNumberGenerator.new()
	rng.seed = 91053
	# ---- göl: arazi Game._hozuki_patch ile göl yatağı gibi oyuldu; su kıyının biraz altında (ovanın üstünde havada değil)
	var wy: float = Game.hozuki_water - at.y
	var mat = WaterWaves.flat_water_mat(Color(0.1, 0.22, 0.27, 0.92))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 0.3
	cm.radial_segments = 64
	cm.rings = 1
	cm.material = mat
	var wmi := MeshInstance3D.new()
	wmi.mesh = cm
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(wmi)
	wmi.global_position = at + Vector3(0, wy - 0.15, 0)
	wmi.scale = Vector3((LAKE_R + 0.5) * 2.0, 1.0, (LAKE_R + 0.5) * 2.0)   # kenar kıyı setinin içinde biter
	Game.add_water(wmi, Vector2(at.x, at.z), Vector2(LAKE_R * 2.0, LAKE_R * 2.0), 0.0, at.y + wy, true)
	b._grass_clear(at, Vector3(LAKE_R * 2.2, 0.1, LAKE_R * 2.2), 0.0)
	# kıyı: yer yer kıyıya oturan alçak kayalar (zemine gömülü; eskiden su seviyesinde havada duruyordu)
	for k in 22:
		var a2 := TAU * (k + rng.randf() * 0.5) / 22.0
		if absf(wrapf(a2 - PI * 0.5, -PI, PI)) < 0.22:
			continue   # köprünün kara ayağı açık kalsın
		var rr2 := LAKE_R + rng.randf_range(1.0, 6.0)
		var gx: float = Game.terrain_height(at.x + cos(a2) * rr2, at.z + sin(a2) * rr2) - at.y
		b.boulder(Vector3(cos(a2) * rr2, gx + 0.4, -sin(a2) * rr2), Vector3(rng.randf_range(5.0, 9.0), rng.randf_range(2.0, 3.6), rng.randf_range(4.0, 7.0)), ROCK.lightened(0.05).darkened(rng.randf() * 0.15), k, true, rad_to_deg(a2))
	# girdaplar (kanon: yüzerek kaçan boğulur) — kendi spiral gölgelendiricisi; içine giren aşağı çekilir (Capture)
	for k in 6:
		var a3 := TAU * k / 6.0 + 0.4
		var rr3 := rng.randf_range(ISLE_R + 16.0, LAKE_R - 14.0)
		var sw := _swirl(rng.randf_range(12.0, 18.0))
		b.root.add_child(sw)
		sw.global_position = at + Vector3(cos(a3) * rr3, wy + 0.05, sin(a3) * rr3)
		_swirls.append(sw)
	# kaynak (Shinobi Prison karesi): suyun içinden çıkan sivri, kara kaya iğneleri — adayı çepeçevre sarar
	var dark := Color(0.17, 0.18, 0.21)
	for k in 26:
		var a7 := TAU * (k + rng.randf() * 0.6) / 26.0
		var rr7 := rng.randf_range(ISLE_R + 6.0, LAKE_R - 6.0)
		var pp := Vector3(cos(a7) * rr7, 0, sin(a7) * rr7)
		if absf(pp.x) < 12.0 and pp.z > 0.0:
			continue   # köprü hattı (güney, builder n ekseni: -z)
		var sk := false
		for sw2 in _swirls:
			if Vector2(at.x + pp.x - sw2.global_position.x, at.z + pp.z - sw2.global_position.z).length() < float(sw2.get_meta("r", 10.0)) + 3.0:
				sk = true
		if sk:
			continue
		var hh: float = rng.randf_range(14.0, 34.0) * (1.25 if rr7 < ISLE_R + 18.0 else 1.0)
		var dd: float = rng.randf_range(6.0, 10.0)
		b.crag(Vector3(pp.x, wy - 4.0, -pp.z), dd, hh * 0.5, dark.lightened(rng.randf() * 0.08), 300 + k, true, rng.randf() * 360.0)
		# sivri, hafif eğik uç (iki kademe: kalın gövde + ince iğne), kaynaktaki gibi sudan kıvrılarak yükselir
		var lean := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
		b.cone(Vector3(pp.x, wy - 4.0 + hh * 0.5 + hh * 0.18, -pp.z) + lean * 0.5, dd * 0.62, hh * 0.38, dark.darkened(rng.randf() * 0.15), 7)
		b.cone(Vector3(pp.x, wy - 4.0 + hh * 0.5 + hh * 0.36 + hh * 0.17, -pp.z) + lean, dd * 0.3, hh * 0.36, dark.darkened(0.1 + rng.randf() * 0.15), 6)
	# ---- ada: sudan dimdik yükselen gri uçurum (kaynak: düz, dikey çizgili kaya duvarı); çarpışma: dolu silindir
	var cliff := Color(0.46, 0.47, 0.5)
	b.cyl(Vector3(0, (wy + TOP) * 0.5 - 2.0, 0), (ISLE_R - 4.0) * 2.0, TOP - wy + 4.0, cliff.darkened(0.25), true, 36)
	var nf := 30
	for k in nf:
		var a4 := TAU * (k + 0.5) / nf
		var rr4 := ISLE_R - 3.0 + rng.randf_range(-0.8, 1.6)
		var wdt := TAU * ISLE_R / nf + 1.6
		var top_k := rng.randf_range(-1.2, 0.6)
		var ht := TOP + top_k - (wy - 4.0)
		b.box(Vector3(sin(a4) * rr4, wy - 4.0 + ht * 0.5, cos(a4) * rr4), Vector3(wdt, ht, rng.randf_range(4.0, 6.5)), cliff.darkened(rng.randf_range(0.0, 0.22)), rad_to_deg(a4), false)
		for q in 2:   # dikey çatlak / akıntı izleri (kaynak: uçurum yüzündeki koyu çizgiler)
			var off := rng.randf_range(-wdt * 0.4, wdt * 0.4)
			var ch2 := rng.randf_range(ht * 0.35, ht * 0.8)
			var cpos := Vector3(sin(a4) * (rr4 + 2.6), wy - 4.0 + ht - ch2 * 0.5 - rng.randf_range(0.0, 2.0), cos(a4) * (rr4 + 2.6)) + Vector3(cos(a4), 0, -sin(a4)) * off
			b.box(cpos, Vector3(rng.randf_range(0.3, 0.7), ch2, 0.3), cliff.darkened(0.45), rad_to_deg(a4), false)
	for k in 18:   # uçurumun üst kenarında düzensiz kaya çıkıntıları (silindir gibi düz bitmesin)
		var a8 := TAU * (k + rng.randf() * 0.6) / 18.0
		var rr8 := ISLE_R - 1.5 + rng.randf_range(-0.5, 1.5)
		b.boulder(Vector3(sin(a8) * rr8, TOP - rng.randf_range(1.5, 4.0), cos(a8) * rr8), Vector3(rng.randf_range(6.0, 11.0), rng.randf_range(3.0, 6.0), rng.randf_range(4.0, 6.0)), cliff.darkened(rng.randf_range(0.05, 0.3)), 40 + k, false, rad_to_deg(a8))
	for q in 3:   # yatay katman bantları
		var yq: float = lerpf(wy + 2.0, TOP - 3.0, (q + 0.5) / 3.0)
		b.cyl(Vector3(0, yq, 0), (ISLE_R + 0.2) * 2.0, 0.5, cliff.darkened(0.32), false, 36)
	b.cyl(Vector3(0, TOP - 0.3, 0), (ISLE_R - 2.0) * 2.0, 0.6, STONE.darkened(0.25), true, 36)
	# ---- dış sur: plato kenarında; altında öne eğik taş kaide (ishigaki), kapı güneyde (köprü yönü)
	var WR := ISLE_R - 9.0
	var seg := 28
	for k in seg:
		var mid := (k + 0.5) * 360.0 / seg
		if absf(mid - 180.0) < 8.0:
			continue   # kapı boşluğu (n = +WR yönü: 180° = güney)
		var rad := deg_to_rad(mid)
		var L := 2.0 * PI * WR / seg + 0.5
		b.box(Vector3((WR + 2.2) * sin(rad), TOP + 2.4, (WR + 2.2) * cos(rad)), Vector3(L + 1.2, 5.2, 3.0), Color(0.34, 0.33, 0.33).darkened((k % 3) * 0.04), mid, false, Vector3(-14, 0, 0))   # eğik kaide
		b.box(Vector3(WR * sin(rad), TOP + 6.5, WR * cos(rad)), Vector3(L, 8.0, 2.6), Color(0.8, 0.78, 0.72).darkened((k % 3) * 0.03), mid)   # beyaz badanalı sur
		b.box(Vector3(WR * sin(rad), TOP + 10.9, WR * cos(rad)), Vector3(L, 0.8, 3.6), ROOF, mid)
		if k % 2 == 0:
			b.box(Vector3((WR + 1.35) * sin(rad), TOP + 8.0, (WR + 1.35) * cos(rad)), Vector3(0.6, 0.6, 0.08), Color(0.12, 0.11, 0.11), mid, false)   # atış deliği
	# kapı: ağır kemerli geçit + "鬼灯" levhası; kanatlar ayrı (Hōzuki'de varsayılan KAPALI; alarm / isyan / kaçışta açılır)
	var gz := -WR
	for s in [-1.0, 1.0]:
		b.box(Vector3(s * 5.6, TOP + 6.5, gz), Vector3(3.2, 13.0, 4.0), Color(0.3, 0.29, 0.3))
	b.box(Vector3(0, TOP + 11.5, gz), Vector3(14.4, 3.0, 4.2), Color(0.3, 0.29, 0.3))
	b.roof(Vector3(0, TOP + 13.0, gz), Vector3(16.0, 2.6, 6.0), ROOF)
	b.box(Vector3(0, TOP + 10.4, gz - 2.15), Vector3(5.0, 1.6, 0.2), Color(0.12, 0.1, 0.08), 0.0, false)
	b.kanji(Vector3(0, TOP + 10.4, gz - 2.3), "鬼灯", 1.3, Color(0.95, 0.6, 0.25), 0.0)
	_make_gate(b, Vector3(0, TOP, gz))
	# ---- kuleler (6): sur üstünde, tepede arama ışığı
	for k in 6:
		var a5 := deg_to_rad(30.0 + k * 60.0)
		var tp := Vector3(WR * sin(a5), TOP, WR * cos(a5))
		b.frustum(tp + Vector3(0, 8.0, 0), 9.0, 16.0, Color(0.36, 0.35, 0.36), true, 10)
		b.box(tp + Vector3(0, 16.6, 0), Vector3(7.0, 1.2, 7.0), WOOD)
		for q in 4:
			var ca := deg_to_rad(45.0 + q * 90.0)
			b.box(tp + Vector3(cos(ca) * 3.0, 18.2, sin(ca) * 3.0), Vector3(0.35, 2.4, 0.35), WOOD, 0.0, false)
		b.roof(tp + Vector3(0, 19.4, 0), Vector3(8.6, 2.6, 8.6), ROOF, k * 60.0)
		var sl := SpotLight3D.new()
		sl.light_color = Color(1.0, 0.96, 0.85)
		sl.light_energy = 14.0
		sl.spot_range = 160.0
		sl.spot_angle = 7.0
		sl.shadow_enabled = false
		b.root.add_child(sl)
		sl.global_position = b.w(tp + Vector3(0, 18.6, 0))
		sl.visible = false
		lights.append(sl)
		b.cyl(tp + Vector3(0, 18.4, 0), 1.1, 0.9, Color(0.25, 0.25, 0.27), false, 10)
	# ---- iç avlu: mahkûmların gündüz gezindiği kum zemin + çevrede beyaz duvarlı uzun hücre blokları (kaynak: beyaz bina sıraları)
	b.cyl(Vector3(0, TOP + 0.05, 0), (WR - 3.0) * 2.0, 0.1, Color(0.6, 0.55, 0.45), false, 28)
	for k in 10:
		var a6 := deg_to_rad(18.0 + k * 36.0)
		if absf(rad_to_deg(a6) - 180.0) < 20.0:
			continue
		var cr := WR - 6.0
		b.box(Vector3(cr * sin(a6), TOP + 3.0, cr * cos(a6)), Vector3(10.0, 6.0, 6.0), Color(0.84, 0.82, 0.77), rad_to_deg(a6))
		b.box(Vector3(cr * sin(a6), TOP + 0.6, cr * cos(a6)), Vector3(10.2, 1.2, 6.2), Color(0.3, 0.29, 0.3), rad_to_deg(a6), false)   # koyu taş etek
		b.roof(Vector3(cr * sin(a6), TOP + 6.0, cr * cos(a6)), Vector3(11.0, 2.0, 7.0), ROOF, rad_to_deg(a6))
		for q in 4:
			var off := (q - 1.5) * 2.2
			var pp2 := Vector3(cr * sin(a6), TOP + 3.6, cr * cos(a6)) + Vector3(cos(a6), 0, -sin(a6)) * off - Vector3(sin(a6), 0, cos(a6)) * 3.05
			b.box(pp2, Vector3(0.9, 0.7, 0.1), Color(0.08, 0.07, 0.07), rad_to_deg(a6), false)
	# ---- kaynaktaki yüksek kule: dikdörtgen, çok katlı, sık küçük pencereli hücre kulesi (kalenin arkasında yükselir)
	var tw := Vector3(-14.0, TOP, 16.0)
	var tcol := Color(0.78, 0.74, 0.7)
	b.box(tw + Vector3(0, 24.0, 0), Vector3(12.0, 48.0, 11.0), tcol)
	b.box(tw + Vector3(0, 48.6, 0), Vector3(12.8, 1.2, 11.8), Color(0.35, 0.34, 0.34))
	b.box(tw + Vector3(0, 50.4, 0), Vector3(7.0, 2.4, 6.0), Color(0.35, 0.34, 0.34))
	for fl in 14:
		var yy := 4.0 + fl * 3.2
		for face in 4:
			var fa := face * 90.0
			var fw := 12.0 if face % 2 == 0 else 11.0
			var fd := Vector3(sin(deg_to_rad(fa)), 0, cos(deg_to_rad(fa)))
			var half := (11.0 if face % 2 == 0 else 12.0) * 0.5 + 0.03
			var wn := int(fw / 1.6)
			for q in wn:
				var off2 := (q - (wn - 1) * 0.5) * 1.6
				var side := Vector3(fd.z, 0, -fd.x)
				b.box(tw + Vector3(0, yy, 0) + fd * half + side * off2, Vector3(0.55, 0.9, 0.06), Color(0.14, 0.13, 0.13), fa, false)
	# ince baca kulesi (kaynak: kalenin sağında)
	b.cyl(Vector3(22.0, TOP + 15.0, 10.0), 4.2, 30.0, Color(0.7, 0.66, 0.6), true, 12)
	b.cyl(Vector3(22.0, TOP + 30.4, 10.0), 4.8, 0.8, Color(0.35, 0.34, 0.34), false, 12)
	# ---- ana kale (tenshu): 3 kat, kıvrık saçaklı, koyu; tepesinde dev hōzuki feneri (kalenin adı)
	var floors := [[20.0, 8.0], [15.0, 6.5], [10.0, 5.5]]
	var y := TOP
	b.box(Vector3(0, y + 2.0, 4.0), Vector3(24.0, 4.0, 24.0), Color(0.3, 0.29, 0.3), 0.0, true, Vector3.ZERO)   # taş kaide
	y += 4.0
	for i in floors.size():
		var wdt2: float = floors[i][0]
		var hh2: float = floors[i][1]
		b.box(Vector3(0, y + hh2 * 0.5, 4.0), Vector3(wdt2, hh2, wdt2), Color(0.24, 0.23, 0.25) if i > 0 else Color(0.82, 0.8, 0.75))
		for q in 4:
			var ya := q * 90.0
			var fwd := Vector3(sin(deg_to_rad(ya)), 0, cos(deg_to_rad(ya)))
			for wq in 3:
				var side2 := Vector3(fwd.z, 0, -fwd.x) * ((wq - 1) * wdt2 * 0.28)
				b.box(Vector3(0, y + hh2 * 0.55, 4.0) + fwd * (wdt2 * 0.5 + 0.03) + side2, Vector3(1.4, 1.6, 0.08), Color(0.6, 0.55, 0.42) if i > 0 else Color(0.15, 0.1, 0.08), ya, false)
		y += hh2
		b.box(Vector3(0, y + 0.3, 4.0), Vector3(wdt2 + 4.0, 0.6, wdt2 + 4.0), ROOF)
		b.roof(Vector3(0, y + 0.6, 4.0), Vector3(wdt2 + 3.0, 3.0, wdt2 + 3.0), ROOF, 0.0)
		b.roof(Vector3(0, y + 0.6, 4.0), Vector3(wdt2 + 3.0, 3.0, wdt2 + 3.0), ROOF, 90.0)
		y += 2.4
	_lantern(b, Vector3(0, y + 4.2, 4.0))
	# kale merdiveni: avludan kapıya
	for q in 6:
		b.box(Vector3(0, TOP + 0.25 + q * 0.5, -7.0 - q * 0.9), Vector3(6.0, 0.5, 0.9), STONE.darkened(0.15))
	# ---- köprü: kıyıdan kapıya yükselen taş köprü (rampa) + korkuluk + fenerler; ayaklar göl dibine iner
	var n0 := -(LAKE_R + 20.0)
	var n1 := gz - 2.5
	var g0: float = Game.ground_height(at.x, at.z + (LAKE_R + 20.0)) - at.y
	var steps := 16
	for q in steps:
		var t0 := float(q) / steps
		var t1 := float(q + 1) / steps
		var na := lerpf(n0, n1, t0)
		var nb := lerpf(n0, n1, t1)
		var ya2 := lerpf(g0, TOP, t0)
		var yb := lerpf(g0, TOP, t1)
		var ln := Vector2(nb - na, yb - ya2).length()
		var pitch := rad_to_deg(atan2(yb - ya2, nb - na))
		b.box(Vector3(0, (ya2 + yb) * 0.5 - 0.4, (na + nb) * 0.5), Vector3(7.0, 0.8, ln + 0.1), Color(0.33, 0.32, 0.33), 0.0, true, Vector3(pitch, 0, 0))
		for s in [-1.0, 1.0]:
			b.box(Vector3(s * 3.3, (ya2 + yb) * 0.5 + 0.55, (na + nb) * 0.5), Vector3(0.35, 1.1, ln + 0.1), Color(0.26, 0.25, 0.26), 0.0, true, Vector3(pitch, 0, 0))
		var nm2 := (na + nb) * 0.5
		if q % 3 == 1 and nm2 < -ISLE_R and nm2 > -(LAKE_R + 2.0):   # köprü ayakları: göl dibinden döşemeye
			var ptop := minf(ya2, yb) - 0.9
			var pbot := wy - 7.0
			if ptop - pbot > 1.0:
				b.box(Vector3(0, (ptop + pbot) * 0.5, nm2), Vector3(5.0, ptop - pbot, 3.2), Color(0.28, 0.27, 0.28), 0.0, true)
	for q in [3, 7, 11]:
		var nq := lerpf(n0, n1, float(q) / steps)
		var yq2 := lerpf(g0, TOP, float(q) / steps)
		for s in [-1.0, 1.0]:
			b.cyl(Vector3(s * 3.3, yq2 + 1.6, nq), 0.3, 2.0, WOOD, false, 6)
			b.sphere(Vector3(s * 3.3, yq2 + 2.8, nq), Vector3(0.7, 0.9, 0.7), LANT, 10)
	b.interact(Vector3(0, TOP + 0.4, gz - 6.0), 7.0, "hozuki_gate", LazyFx.g("Lang").t("[F] Hōzuki-jō kapısı"))
	b.finish()


## Kapı kanatları: ayrı düğüm + çarpışma (kapalıyken geçilmez). Alarm / isyan / kaçış sırasında açılır (set_gate)
static var gate: Node3D = null
static var _gate_open := false
static func _make_gate(b, p: Vector3) -> void:
	gate = Node3D.new()
	b.root.add_child(gate)
	gate.global_position = b.w(p)
	var mb := MB.new()
	var iron := Color(0.2, 0.2, 0.22)
	for s in [-1.0, 1.0]:
		mb.add("box", Vector3(s * 2.0, 4.0, 0.0), Vector3(3.95, 8.0, 0.5), iron)
		for r in 4:   # demir kuşaklar + perçin sırası
			mb.add("box", Vector3(s * 2.0, 1.0 + r * 2.0, -0.28), Vector3(3.9, 0.22, 0.06), iron.lightened(0.2))
		mb.add("box", Vector3(s * 0.2, 4.0, -0.3), Vector3(0.3, 7.6, 0.08), iron.darkened(0.3))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build(LazyFx.g("Props").toon())
	gate.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8.0, 8.0, 0.6)
	cs.shape = bs
	cs.position = Vector3(0, 4.0, 0)
	sb.add_child(cs)
	gate.add_child(sb)
	gate.set_meta("cs", cs)
	_gate_open = false


static func set_gate(open: bool) -> void:
	if gate == null or not is_instance_valid(gate) or open == _gate_open:
		return
	_gate_open = open
	var mi: Node3D = gate.get_child(0)
	var tw := gate.create_tween()
	tw.tween_property(mi, "position:y", -7.6 if open else 0.0, 1.6).set_trans(Tween.TRANS_SINE)   # demir kapı yere iner (kale kapısı)
	(gate.get_meta("cs") as CollisionShape3D).set_deferred("disabled", open)
	if open:
		Sfx.play("alarm", gate.global_position, 0.6, 0.5)


## Dev hōzuki (fener çiçeği) feneri: kabarık, damarlı turuncu kese + tepe sapı + içinden ışık
static func _lantern(b, c: Vector3) -> void:
	b.sphere(c, Vector3(6.4, 7.4, 6.4), LANT, 16)
	for q in 5:   # beş damar (kesenin dilimleri)
		var a := q * 72.0
		b.box(c + Vector3(sin(deg_to_rad(a)) * 3.05, 0, cos(deg_to_rad(a)) * 3.05), Vector3(0.3, 6.6, 0.3), LANT.darkened(0.35), a, false)
	b.cone(c + Vector3(0, 3.6, 0), 2.2, 1.8, Color(0.3, 0.35, 0.18), 8)
	b.cyl(c + Vector3(0, 5.0, 0), 0.35, 1.6, Color(0.3, 0.35, 0.18), false, 6)
	var ol := OmniLight3D.new()
	ol.light_color = Color(1.0, 0.55, 0.2)
	ol.light_energy = 3.0
	ol.omni_range = 40.0
	b.root.add_child(ol)
	ol.global_position = b.w(c)


## Girdap: kendi spiral gölgelendiricisi (köpüklü kollar merkeze doğru kıvrılır, ortası koyu)
static var _swirl_mat: ShaderMaterial = null
static func _swirl(r: float) -> MeshInstance3D:
	if _swirl_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float arms = 4.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float s = sin(a * arms + log(r + 0.04) * 9.0 + TIME * 3.0);
	float foam = smoothstep(0.55, 0.95, s) * smoothstep(1.0, 0.45, r) * smoothstep(0.02, 0.2, r);
	float core = smoothstep(0.35, 0.0, r);
	vec3 col = mix(vec3(0.03, 0.08, 0.1), vec3(0.75, 0.85, 0.88), foam);
	ALBEDO = col;
	ALPHA = clamp(foam * 0.85 + core * 0.9 + (1.0 - r) * 0.15, 0.0, 1.0) * smoothstep(1.0, 0.8, r);
}"""
		_swirl_mat = ShaderMaterial.new()
		_swirl_mat.shader = sh
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 2.0, r * 2.0)
	pm.material = _swirl_mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("r", r)
	return mi


## Oyuncu bir girdabın içinde mi (yüzerek kaçış): Capture boğulmayı uygular
static func in_swirl(p: Vector3) -> bool:
	for s in _swirls:
		if is_instance_valid(s) and Vector2(p.x - s.global_position.x, p.z - s.global_position.z).length() < float(s.get_meta("r", 10.0)) * 0.8 and absf(p.y - s.global_position.y) < 3.0:
			return true
	return false
