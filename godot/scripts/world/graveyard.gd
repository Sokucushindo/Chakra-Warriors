class_name Graveyard
extends Node3D
## Köy mezarlığı: ana kapının dışında, surun ağaçsız şeridinde çitli alan. Ölen dostların adı mezar taşlarında yazar;
## dost ölünce birkaç dakika sonra burada cenaze töreni yapılır (Friends._funeral_tick).

var vid := ""
var item := {}
var center := Vector3.ZERO


## Köyün mezarlık yeri (harita [x, y]); bir kez seçilip kayda yazılır.
## 2026-12-05 (Discord "the cemetery ......"): köyler baştan yapılınca eski "kapı dışı sur + 45 m" noktası Suna'da plato duvarının
## üstüne, başka köylerde yapıların içine düşüyordu. Yeni seçim: köy kenarı kuşağında (içeriden dışarıya) DÜZ (eğim < 1.4 m),
## köy zemini yüksekliğinde (plato / yamaç üstü değil), yoldan uzak, alanında hiç çarpışma (bina, duvar, kaya, ağaç) olmayan ilk yer.
## Köy daha kurulmamışsa (çarpışma yok) sonuç kayda yazılmaz, köy kurulunca yeniden seçilir. Eski kayıtlar "graveyards4" ile yeniden seçilir.
static var _lv_slope := 1.4
static func pos_of(v_id: String, force := false) -> Vector3:
	var fl: Dictionary = Game.profile.get("flags", {})
	if not fl.has("graveyards4"):
		fl["graveyards4"] = {}
	var g: Dictionary = fl["graveyards4"]
	if g.has(v_id):
		return Game.from_map(Vector2(float(g[v_id][0]), float(g[v_id][1])))
	var v = Game.village(v_id)
	if v.is_empty():
		return Vector3.INF
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v["r"])
	var cw: Vector3 = Game.from_map(c)
	var h0: float = _base_h(cw, r)
	var gates: Array = v.get("gates", [180.0])
	var ga = deg_to_rad(float(gates[0] if not gates.is_empty() else 180.0))
	var ss = null
	if Game.player and Game.player.is_inside_tree():
		ss = Game.player.get_world_3d().direct_space_state
	# yer YALNIZ köy tam kurulunca kayda yazılır (2026-12-05 Discord Suna: yavaş makinede 30 sn bekleme dolunca yapısız / kum tepesiz
	# arazide seçilen yer kalıcı yazılıyordu, mezarlık kum tepesinin içinde kalıyordu); erken kurulan geçici mezarlık köy kurulunca taşınır
	var built: bool = ss != null and village_ready(v_id)
	var best = c + Vector2(sin(ga), cos(ga)) * (r + 60.0)
	var found := false
	_lv_slope = 99.0   # hiç aday yoksa yedek nokta yeniden denetimde taşınmaz (sonsuz yeniden kurma olmasın)
	# sıkıdan gevşeğe (yol payı, eğim, köy zemininden yükseklik farkı); yapı çakışması hiçbir aşamada kabul edilmez
	for lv in [[20.0, 1.4, 4.0], [10.0, 2.2, 8.0], [6.0, 3.2, 14.0]]:
		for f in [1.08, 1.16, 1.26, 1.4, 1.55, 0.95, 0.9, 0.82, 0.74, 0.66, 0.58]:   # önce kapı dışı (kanon), olmazsa köy içi
			for k in 24:
				var a: float = ga + (k + 1) / 2 * (1.0 if k % 2 == 0 else -1.0) * TAU / 24.0
				var q: Vector2 = c + Vector2(sin(a), cos(a)) * r * f
				if _ok(q, h0, ss, lv):
					best = q
					_lv_slope = float(lv[1])
					found = true
					break
			if found:
				break
		if found:
			break
	if not found:   # hiçbir aşama tutmadı: en düz, susuz, yapısız aday (kapı dışı sabit nokta yamaca / yola düşüyordu: Ame)
		var bs := 1e9
		for f in [1.08, 1.16, 1.26, 1.4, 0.95, 0.9, 0.82, 0.74]:
			for k in 24:
				var q: Vector2 = c + Vector2(sin(k * TAU / 24.0), cos(k * TAU / 24.0)) * r * f
				var sl := _ok_slope(q, ss)
				if sl < bs:
					bs = sl
					best = q
		_lv_slope = bs
	if built:
		g[v_id] = [best.x, best.y, _lv_slope + 0.2]   # 3.: seçildiği aşamanın eğim sınırı (yeniden denetimde aynı ölçü)
	return Game.from_map(best)


## Köy tamamen kuruldu mu (yapılar + çarpışma + düzlenmiş arazi): köy akışının "bitti" kaydı
static func village_ready(v_id: String) -> bool:
	return VillageRuin._root_of(v_id) != null


## Köy zemini: merkez çevresindeki arazinin ortancası (merkezde yapı / göl olabilir)
static func _base_h(cw: Vector3, r: float) -> float:
	var hs := []
	for k in 16:
		var a := k * TAU / 16.0
		for f in [0.3, 0.6]:
			hs.append(Game.terrain_height(cw.x + sin(a) * r * f, cw.z + cos(a) * r * f))
	hs.sort()
	return hs[hs.size() / 2]


static func _hits(ss, at: Vector3, half: Vector3, n := 1) -> Array:
	var sh := BoxShape3D.new()
	sh.size = half * 2.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.collision_mask = 1
	if Game.player:
		q.exclude = [Game.player.get_rid()]
	return ss.intersect_shape(q, n)


## Kayıtlı mezarlık yeri hâlâ düz mü (köy arazisi mezarlık kurulduktan sonra şekillenebiliyor: Ame); değilse kayıt silinir
static func still_ok(v_id: String) -> bool:
	var g: Dictionary = Game.profile.get("flags", {}).get("graveyards4", {})
	if not g.has(v_id):
		return not village_ready(v_id)   # geçici (köy kurulmadan) yer: köy kurulunca yeniden seçilsin
	var w: Vector3 = Game.from_map(Vector2(float(g[v_id][0]), float(g[v_id][1])))
	var lo := 1e9
	var hi := -1e9
	for ix in [-16.0, 0.0, 16.0]:
		for iz in [-12.0, 0.0, 12.0]:
			var h := Game.terrain_height(w.x + ix, w.z + iz)
			if Game.ground_height(w.x + ix, w.z + iz) > h + 0.05:
				hi = 1e9   # su basmış
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if hi - lo <= (float(g[v_id][2]) if (g[v_id] as Array).size() > 2 else 1.6):
		return true
	g.erase(v_id)
	return false


## Alanın üstü kapalı mı: yukarıdan aşağı ışın zeminden önce bir yüzeye çarparsa (sur / kaya kütlesinin İÇİ). İçi boş kabuk
## yapılarda (Suna kaya suru: çarpışma yalnız yüzeyde) kutu sorgusu gövdenin içinde hiçbir yüzeye değmiyor, mezarlık surun
## içine yerleşiyordu (2026-12-05 kullanıcı). Köşeler + merkez denenir.
static func _roofed(ss, w: Vector3, hi: float) -> bool:
	for o in [Vector3.ZERO, Vector3(-16, 0, -12), Vector3(16, 0, -12), Vector3(-16, 0, 12), Vector3(16, 0, 12)]:
		var q := PhysicsRayQueryParameters3D.create(w + o + Vector3.UP * (hi - w.y + 250.0), w + o + Vector3.UP * (hi - w.y + 3.0), 1)
		if Game.player:
			q.exclude = [Game.player.get_rid()]
		if not ss.intersect_ray(q).is_empty():
			return true
	return false


## Yedek seçim ölçüsü: eğim (su ya da yapı varsa çok büyük)
static func _ok_slope(q: Vector2, ss) -> float:
	var w: Vector3 = Game.from_map(q)
	var lo := 1e9
	var hi := -1e9
	for ix in [-16.0, 0.0, 16.0]:
		for iz in [-12.0, 0.0, 12.0]:
			var h := Game.terrain_height(w.x + ix, w.z + iz)
			if Game.ground_height(w.x + ix, w.z + iz) > h + 0.05 or h < 0.8:
				return 1e9
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if ss != null and (not _hits(ss, Vector3(w.x, hi + 2.2, w.z), Vector3(16.0, 2.0, 12.0)).is_empty() or _roofed(ss, w, hi)):
		return 1e9
	return hi - lo


## Mezarlık alanı (28 x 20 m + 3 m pay) uygun mu
static func _ok(q: Vector2, h0: float, ss, lv := [20.0, 1.4, 4.0]) -> bool:
	var w: Vector3 = Game.from_map(q)
	if Game.road_dist(w.x, w.z) < float(lv[0]):
		return false
	var lo := 1e9
	var hi := -1e9
	for ix in [-16.0, 0.0, 16.0]:
		for iz in [-12.0, 0.0, 12.0]:
			var h := Game.terrain_height(w.x + ix, w.z + iz)
			if Game.ground_height(w.x + ix, w.z + iz) > h + 0.05:
				return false   # su
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if hi - lo > float(lv[1]) or absf((hi + lo) * 0.5 - h0) > float(lv[2]) or lo < 0.8:
		return false
	if ss != null and (not _hits(ss, Vector3(w.x, hi + 2.2, w.z), Vector3(16.0, 2.0, 12.0)).is_empty() or _roofed(ss, w, hi)):
		return false
	return true


static func dead_of(v_id: String) -> Array:
	var out = []
	for id in Friends.all():
		var f: Dictionary = Friends.all()[id]
		if String(f.get("status", "")) == "öldü" and String(f.get("village", Progress.home())) == v_id:
			out.append(id)
	out.sort_custom(func(a, b): return float(Friends.all()[a].get("died_t", 0.0)) < float(Friends.all()[b].get("died_t", 0.0)))
	return out


func build(v_id: String, force := false) -> void:
	vid = v_id
	center = pos_of(v_id, force)
	center.y = Game.ground_height(center.x, center.z)
	global_position = center
	var b = MB.new()
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(v_id)
	var gy = func(x: float, z: float) -> float: return Game.ground_height(center.x + x, center.z + z) - center.y
	var wood = Color(0.38, 0.27, 0.18)
	var stone = Color(0.55, 0.55, 0.53)
	# alçak taş çit + giriş
	for side in 4:
		for k in 13:
			var t = -12.0 + k * 2.0
			if side == 0 and absf(t) < 2.0:
				continue
			var p = Vector3(t, 0, 9.0) if side == 0 else (Vector3(t, 0, -9.0) if side == 1 else Vector3(-13.0 if side == 2 else 13.0, 0, t * 0.7))
			b.add("box", p + Vector3(0, gy.call(p.x, p.z) + 0.4, 0), Vector3(2.0 if side < 2 else 0.5, 0.8, 0.5 if side < 2 else 1.5), stone.darkened(0.08 * (k % 3)))
	# giriş fenerleri + küçük tapınak (sunak) + tütsü kabı
	for sx in [-1.0, 1.0]:
		b.add("box", Vector3(sx * 2.4, gy.call(sx * 2.4, 9.5) + 0.7, 9.5), Vector3(0.4, 1.4, 0.4), stone)
		b.add("box", Vector3(sx * 2.4, gy.call(sx * 2.4, 9.5) + 1.55, 9.5), Vector3(0.6, 0.35, 0.6), stone.lightened(0.1))
	b.add("box", Vector3(0, gy.call(0, -6.5) + 0.3, -6.5), Vector3(3.0, 0.6, 2.0), stone.darkened(0.1))
	b.add("box", Vector3(0, gy.call(0, -6.5) + 1.3, -6.5), Vector3(2.0, 1.4, 1.4), wood)
	b.add("prism", Vector3(0, gy.call(0, -6.5) + 2.4, -6.5), Vector3(2.8, 0.9, 2.2), Color(0.22, 0.2, 0.22))
	b.add("cyl", Vector3(0, gy.call(0, -4.6) + 0.35, -4.6), Vector3(0.6, 0.7, 0.6), Color(0.3, 0.28, 0.25), Vector3.ZERO, 10)
	# mezar sıraları: önce dostların taşları (adlı), kalanı eski taşlar
	var dead = dead_of(v_id)
	var slots = []
	for row in 3:
		for col in 7:
			slots.append(Vector3(-9.0 + col * 3.0, 0, 5.0 - row * 3.4))
	for i in slots.size():
		var p: Vector3 = slots[i]
		var g = gy.call(p.x, p.z)
		var named = i < dead.size()
		var h = 1.3 if named else rng.randf_range(0.8, 1.2)
		b.add("box", p + Vector3(0, g + 0.12, 0), Vector3(1.4, 0.24, 1.0), stone.darkened(0.15))
		b.add("box", p + Vector3(0, g + 0.24 + h * 0.5, -0.2), Vector3(0.6, h, 0.35), stone.lightened(0.08 if named else rng.randf() * 0.1))
		b.add("box", p + Vector3(0, g + 0.24 + h + 0.05, -0.2), Vector3(0.7, 0.1, 0.42), stone.darkened(0.05))
		if named:
			var f: Dictionary = Friends.all()[dead[i]]
			for sx in [-0.45, 0.45]:   # çiçekler
				b.add("sphere", p + Vector3(sx, g + 0.35, 0.25), Vector3(0.25, 0.22, 0.25), [Color(0.95, 0.85, 0.3), Color(0.95, 0.95, 0.95), Color(0.85, 0.3, 0.4)][i % 3], Vector3.ZERO, 6)
			var l = Label3D.new()
			l.text = "%s\n%s" % [f["name"], String(f.get("epitaph", "Ateşin İradesi onda yaşadı"))]
			l.font_size = 30
			l.pixel_size = 0.004
			l.outline_size = 6
			l.modulate = Color(0.95, 0.92, 0.85)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.visibility_range_end = 14.0
			l.position = p + Vector3(0, g + h + 0.6, 0)
			add_child(l)
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(Props.toon())
	add_child(mi)
	item = {"pos": center + Vector3(0, 0.4, 7.0), "radius": 7.0, "kind": "graveyard", "label": "[F] Mezarlık", "vid": v_id}
	Interact.add(item)
	tree_exiting.connect(func(): Interact.items.erase(item))
	WorldKin.mourn_at(v_id, self)


## [F] mezarlıkta: yatanlar ve dua
static func talk(it: Dictionary) -> void:
	var v_id = String(it.get("vid", Progress.home()))
	var dead = dead_of(v_id)
	var lines = []
	for id in dead:
		var f: Dictionary = Friends.all()[id]
		var lg: Array = f.get("log", [])
		lines.append("• %s — %s" % [f["name"], String(lg[-1]) if not lg.is_empty() else "kahramanca öldü"])
	var txt = "Burada %s köyünün düşmüş ninjaları yatıyor." % Game.village(v_id).get("name", v_id)
	if not lines.is_empty():
		txt += "\n" + "\n".join(lines.slice(-6))
	var gopts = KinDrama.grave_opts(v_id)
	gopts.append({"label": "Tütsü yak ve dua et", "cb": func():
		Hud.msg("Tütsünün dumanı göğe yükseliyor... İçin biraz hafifledi.", Color(0.85, 0.85, 0.95), 4.0)
		if Game.player:
			FX.smoke_puff(Game.player.global_position + Game.player.face_dir() * 1.2 + Vector3.UP * 0.6, 0.4, 6)})
	Hud.dialog("Mezarlık", txt, gopts)
