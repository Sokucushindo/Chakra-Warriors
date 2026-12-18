class_name Interiors
extends Node3D
## Girilebilir binalar. Kapıda [F] -> ekran kararır -> köyün çok üstünde (gökte, karada) iç mekân kurulur,
## oyuncu oraya taşınır. Çıkış kapısında [F] -> geri döner. Aynı anda tek oda vardır.
## Oda yerel koordinatı: x sağ, y yukarı, d = kapıdan içeri derinlik (Godot'da -Z).

static var inst: Interiors
const ALT := 1500.0

const TITLES := {
	"academy": "Ninja Akademisi", "hokage": "Hokage Kulesi — Görev Ofisi", "weapon_shop": "Silah Dükkânı",
	"pharmacy": "Eczane", "scrolls": "Parşömenci", "contract_hall": "Sözleşme Ustası — Kuchiyose Salonu", "chunin_hall": "Merkez Kule — Ön Eleme Salonu", "secret_hq": "Gizli Birlik Karargâhı", "tailor": "Terzi", "bbq": "Yakiniku Restoranı", "hospital": "Konoha Hastanesi",
	"hozuki_keep": "Hōzuki-jō — Efendinin Dairesi",
	"gamble": "Kumarhane (Bakuchi-ba)", "home_player": "Senin Evin", "home": "Bir Ev", "teahouse": "Dango ve Çay Evi", "inn": "Han (Ryokan)",
	"summit": "Demir Kalesi — Beş Kage Zirve Salonu", "naka_shrine": "Naka Tapınağı", "rogue_hideout": "Kaçak Sığınağı", "prison_cell": "Hapishane Hücresi", "akatsuki_cave": "Akatsuki Mağarası", "snake_lab": "Yer Altı Laboratuvarı", "lair_cave": "Kaçakların Sığınağı", "lair_lab": "Gizli Deney İni",
}

var inside := ""
var room: Node3D
var door := {}
var items: Array = []
var npcs: Array = []
var pair_seats: Array = []   # arkadaşla oturulacak boş oturak çiftleri: {a, fa, b, fb} (dünya konumu, yön radyan)
var fade: ColorRect
var title_lbl: Label
var origin := Vector3.ZERO
var mb: MB
var glow_mb: MB
var body: StaticBody3D
## Sandalye oturakları ayrı katmanda (2026-12-02): oturanın oturak ışını onları bulur, ama köylü gövdesi (maske 1|2) çarpmaz.
## Aynı katmandayken fizik oturanı küçük oturak kutusundan dışarı, sandalyenin arkasına itiyordu. Oyuncu (maske 1|SEAT) çarpar.
const SEAT_LAYER := 16
var seat_body: StaticBody3D
var busy := false
var spawn_q: Array = []
var entry_yaw := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	inst = self
	var cl = CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade)
	title_lbl = LazyFx.g("UI").label("", 34, Color(1, 0.92, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	title_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_lbl.position = Vector2(-400, 150)
	title_lbl.size = Vector2(800, 50)
	title_lbl.modulate.a = 0.0
	cl.add_child(title_lbl)


## Kuyruktaki kişileri (her biri ayrı model kurulumu) karanlık ekran altında bitir; en çok 4 sn, sonra iki kare ısınma
func _drain_spawns() -> void:
	var t0 := Time.get_ticks_msec()
	while not spawn_q.is_empty() and Time.get_ticks_msec() - t0 < 4000:
		var _ts := Time.get_ticks_usec()  # KTPROF
		var _rq: Dictionary = spawn_q.pop_front()  # KTPROF
		_spawn_npc(_rq)
		if OS.has_environment("KTIME"): print("KTS %s %s %.0f ms" % [_rq["role"], _rq["display"], (Time.get_ticks_usec() - _ts) / 1000.0])  # KTPROF
		if Time.get_ticks_msec() - t0 > 30:
			await get_tree().process_frame
	# ısınma: yeni malzemelerin ilk çizimi / biten saç işleri de karanlıkta geçsin — art arda 3 kare 50 ms altına inene kadar (en çok 1.5 sn)
	var calm := 0
	var t1 := Time.get_ticks_msec()
	var tl := Time.get_ticks_usec()
	while calm < 3 and Time.get_ticks_msec() - t1 < 1500:
		await get_tree().process_frame
		var tn := Time.get_ticks_usec()
		calm = calm + 1 if tn - tl < 50000 else 0
		tl = tn


func _fade(to: float, dur := 0.35) -> void:
	var tw = create_tween()
	tw.tween_property(fade, "color:a", to, dur)
	await tw.finished


func _teleport(pos: Vector3, yaw_deg: float) -> void:
	var pl = Game.player
	if pl == null:
		return
	pl.global_position = pos
	_prev[pl.get_instance_id()] = pos   # ışınlama duvardan geçiş sayılmasın (kitaplık / merdiven geçişleri geri çekiliyordu)
	_safe[pl.get_instance_id()] = pos
	pl.velocity = Vector3.ZERO
	pl.wall_n = Vector3.ZERO
	pl.yaw = yaw_deg
	pl.facing = deg_to_rad(yaw_deg)
	pl.reset_physics_interpolation()
	pl.cam_pivot.global_position = pos + Vector3.UP * 1.6
	pl.model.transform = Transform3D(Basis(Vector3.UP, pl.facing), Vector3.ZERO)
	pl.model.scale = Vector3.ONE * pl.model.age_scale
	pl.model.play("idle", 0.0)


## Girişte kamera kapı duvarına çarpıp karakterin dibine geliyordu (karakter, özellikle çocuk, ekranı dolduruyordu):
## arkada kameraya ~4.5 m kalacak kadar odanın içine ilerle (önündeki boşluk elverdiği kadar)
func _room_for_cam() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var pl = Game.player
	if pl == null or inside == "":
		return
	var space = pl.get_world_3d().direct_space_state
	var f: Vector3 = pl.face_dir()
	f.y = 0
	f = f.normalized()
	var eye = pl.global_position + Vector3.UP * 1.2
	var hb = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye - f * 8.0, 1, [pl.get_rid()]))
	var back = eye.distance_to(hb["position"]) if not hb.is_empty() else 8.0
	var hf = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + f * 12.0, 1, [pl.get_rid()]))
	var front = eye.distance_to(hf["position"]) if not hf.is_empty() else 12.0
	var move = clampf(4.5 - back, 0.0, maxf(0.0, front - 2.0))
	if move > 0.1:
		var to = pl.global_position + f * move
		pl.global_position = to
		pl.cam_pivot.global_position = to + Vector3.UP * 1.6 * pl.model.age_scale
		pl.reset_physics_interpolation()


# ------------------------------------------------------------------ giriş / çıkış
func enter(it: Dictionary) -> void:
	if busy or inside != "" or Game.player == null:
		return
	var opx: Vector3 = it.get("out", it["pos"])
	for z in WorldAssault.ruins():   # yıkılmış bina (saklanılan bina bombalandı / köy düştü): içine girilmez
		if bool(z.get("total", false)) and not String(it.get("room", "")) in ["prison_cell", "akatsuki_cave", "rogue_hideout", "lair_cave", "lair_lab", "snake_lab"] and Vector2(opx.x - float(z["x"]), opx.z - float(z["z"])).length() < WorldAssault.ruin_r(z):
			Hud.msg(Lang.t("Bina yıkık: içine girilemez."), Color(1, 0.6, 0.45))
			return
	busy = true
	door = it
	entry_yaw = Game.player.yaw
	Sfx.play("step", Game.player.global_position, 0.8)
	await _fade(1.0)
	# oda kapının tam üstünde kurulur (görev masası vb. hangi köyde olduğunu konumdan anlar)
	var op: Vector3 = it.get("out", it["pos"])
	origin = Vector3(op.x, Game.terrain_height(op.x, op.z) + ALT, op.z)
	var kind: String = it.get("room", "home")
	# köy alarmdayken (kan döküldü / kuşatma) ya da kaçak olarak girilen köy binasında içeride kimse olmaz: Kage masasında
	# oturup adamlarıyla beklemez, dükkâncı tezgâhta durmaz (2026-11-28). Kendi evin ve sığınaklar hariç.
	var dvid = String(LazyFx.g("VillageFall").vid_at(op, 1.08))
	_no_people = dvid != "" and (Orgs.blood_on(dvid) or Orgs.is_rogue()) and not kind.begins_with("lair") and not kind in ["home_player", "secret_hq"]
	if OS.has_environment("KT_NOPPL"): _no_people = true  # KTPROF
	var t_b := Time.get_ticks_usec()
	_build(kind, int(it.get("seed", 0)))
	if OS.has_environment("KTIME"):
		print("KTIME build %s %.0f ms" % [kind, (Time.get_ticks_usec() - t_b) / 1000.0])
	inside = kind
	_teleport(origin + Vector3(0, 0.05, -2.4), 0.0)
	_room_for_cam.call_deferred()
	if kind.begins_with("lair_"):
		Missions.lair_room(origin)
	_rain(false)
	title_lbl.text = Lang.t(TITLES.get(kind, "İç Mekân"))   # İngilizce oyunda oda başlığı Türkçe kalıyordu
	if kind in ["hokage", "kage"]:
		title_lbl.text = (Lang.t("%s Köy Meclisi — Liderin Ofisi") % String(Game.village(String(it.get("vid", ""))).get("name", ""))) if Progress.minor_leader(String(it.get("vid", "konoha"))) else Lang.t("%s Kulesi — Kage Ofisi") % Progress.kage_title(String(it.get("vid", "konoha")))
	elif kind == "hospital" and it.has("vid"):
		title_lbl.text = Lang.t("%s Hastanesi") % String(Game.village(String(it["vid"])).get("name", "Konoha"))
	elif kind == "academy":
		title_lbl.text = Lang.t("%s Ninja Akademisi") % String(Game.village(String(it.get("vid", "konoha"))).get("name", "Konoha"))
	if kind == "naka_shrine" and LazyFx.g("UchihaLife").can_open_seal(Game.profile):
		# 2026-12-14 Discord: kaçak Uchiha gizli salonu bulamadı (kaçakken bekçi yok, hangi tatami olduğu hiçbir yerde yazmıyordu)
		Hud.msg(Lang.t("Babanın sözü aklına geliyor: «Ana salonda, sağdan yedinci tataminin altında...»"), Color(0.95, 0.45, 0.4), 7.0)
	await _view_build()   # pencere manzarası (varsa): ekran kararıkken çekilir
	await _drain_spawns()   # kişiler ekran kararıkken kurulsun (girişten sonra kare kare takılma: 2026-12-02 kule)
	await _fade(0.0)
	var tw = create_tween()
	tw.tween_property(title_lbl, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.4)
	tw.tween_property(title_lbl, "modulate:a", 0.0, 0.6)
	busy = false


func exit() -> void:
	if busy or inside == "":
		return
	if inside in ["zirve", "summit"] and LazyFx.g("KageSummit").meeting_live():
		Hud.msg(Lang.t("Zirve sürüyor: toplantı bitmeden salondan çıkamazsın."), Color(1, 0.8, 0.5), 3.0)
		return   # 2026-12-01 Discord: toplantı bitmeden çıkınca oyun çöküyordu
	busy = true
	await _fade(1.0)
	_clear()
	var was = inside
	inside = ""
	var p: Vector3 = door.get("out", door["pos"])
	if was.begins_with("lair_"):
		Missions.lair_left(p)
	# çıkış noktasının altındaki gerçek zemin (kaide, basamak, teras); arazi yüksekliği bina kaidesinin içinde kalabilir
	p = _exit_floor(p)
	p.y += 0.05
	_teleport(p, entry_yaw + 180.0)
	_rain(true)
	if was == "gamble":
		LazyFx.g("Gamble").outside(p)   # kaybeden kumarbaz kapıda bekliyorsa
	await _fade(0.0)
	busy = false


## Bina içinde oda değiştir (Kage makamı ↔ konsey salonu ↔ zirve salonu): dışarı çıkmadan, aynı kapının üstünde yeni oda
func switch_room(kind: String, vid: String) -> void:
	if busy or inside == "":
		return
	busy = true
	Sfx.play("step", Game.player.global_position, 0.8)
	await _fade(1.0)
	_clear()
	var d2: Dictionary = door.duplicate()
	d2["vid"] = vid
	var keep: Dictionary = door
	door = d2
	_build(kind, int(d2.get("seed", 0)))
	door = keep   # dışarı çıkış hep binanın gerçek kapısından
	if kind in ["konsey", "zirve"]:
		# salonun kapısı makama açılır (2026-11-30 kullanıcı: "konsey salonu direkt dışarı çıkıyor")
		for it in Interact.items:
			if it.get("interior", false) and String(it.get("kind", "")) == "exit":
				it["kind"] = "office_back"
				it["label"] = Lang.t("[F] Kage makamına dön")
				it["vid"] = vid
	inside = kind
	_teleport(origin + Vector3(0, 0.05, -2.4), 0.0)
	_room_for_cam.call_deferred()
	title_lbl.text = Lang.t(TITLES[kind]) if kind == "home_player" else {"konsey": Lang.t("Konsey Salonu"), "zirve": Lang.t("Kage Zirvesi Salonu")}.get(kind, ((Lang.t("%s Köy Meclisi — Liderin Ofisi") % String(Game.village(vid).get("name", ""))) if Progress.minor_leader(vid) else Lang.t("%s Kulesi — Kage Ofisi") % Progress.kage_title(vid)))
	await _view_build()   # pencere manzarası (varsa): ekran kararıkken çekilir
	await _drain_spawns()   # kişiler ekran kararıkken kurulsun (girişten sonra kare kare takılma: 2026-12-02 kule)
	await _fade(0.0)
	var tw = create_tween()
	tw.tween_property(title_lbl, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.4)
	tw.tween_property(title_lbl, "modulate:a", 0.0, 0.6)
	busy = false


## Işınlamadan odayı kapat (oyuncu öldü / başka yere taşındı)
func abort() -> void:
	var was = inside
	_clear()
	inside = ""
	busy = false
	_rain(true)
	if was.begins_with("lair_"):
		Missions.lair_reset()


func _exit_floor(p: Vector3) -> Vector3:
	var space = Game.player.get_world_3d().direct_space_state
	var gh = Game.ground_height(p.x, p.z)
	var top = maxf(p.y, gh) + 2.5
	var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, top, p.z), Vector3(p.x, gh - 1.0, p.z), 1))
	var fy = float(hit["position"].y) if not hit.is_empty() else gh
	var sq = PhysicsShapeQueryParameters3D.new()
	var sph = SphereShape3D.new()
	sph.radius = 0.4
	sq.shape = sph
	sq.collision_mask = 1
	sq.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, fy + 1.0, p.z))
	if space.intersect_shape(sq, 1).is_empty():
		return Vector3(p.x, fy, p.z)
	return Missions.open_ground(p, 40.0)


func _rain(on: bool) -> void:
	if Game.world and Game.world.env and Game.world.env.rain:
		Game.world.env.rain.visible = on
		Game.world.env.splash.visible = on
		Game.world.env.snow.visible = on


## Arkadaşla oturma (2026-12-01 Discord: oyuncu ve arkadaş odanın ortasında yere gömülü oturuyordu): odanın kayıtlı boş oturak
## çiftinden kapıya en yakını; oyuncu a'ya, arkadaş b'ye oturur. Çift yoksa false (çağıran eski yerleşimi kullanır).
func seat_pair(n: Node3D) -> bool:
	var pl = Game.player
	if pl == null:
		return false
	if pair_seats.is_empty():
		return _seat_pair_shapes(n)
	return _seat_pair_list(n)


## Odada hazır çift yoksa odanın kendi oturak çarpışmalarından (tabure / bank) oyuncuya en yakın oturak ve ona en yakın
## ikinci oturak; ikisi masanın karşısında karşılıklı oturur (2026-12-10 Discord zzx.png: dost odanın beton taburesi
## yerine yanında kurulan tahta tabureye oturuyordu)
func _seat_pair_shapes(n: Node3D) -> bool:
	var pl = Game.player
	if seat_body == null or not is_instance_valid(seat_body):
		return false
	var pts: Array = []
	for c in seat_body.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var sz: Vector3 = ((c as CollisionShape3D).shape as BoxShape3D).size
			if sz.x < 1.4 and sz.z < 1.4:   # tabure / tek kişilik oturak
				var g: Vector3 = (c as CollisionShape3D).global_position
				pts.append(Vector3(g.x, pl.global_position.y, g.z))
	if pts.size() < 2:
		return false
	pts.sort_custom(func(p1, p2): return p1.distance_to(pl.global_position) < p2.distance_to(pl.global_position))
	var a0: Vector3 = pts[0]
	if a0.distance_to(pl.global_position) > 6.0:
		return false
	var b0 = null
	for q in pts.slice(1):
		var dq: float = (q as Vector3).distance_to(a0)
		if dq > 0.6 and dq < 2.6 and (b0 == null or dq < (b0 as Vector3).distance_to(a0)):
			b0 = q
	if b0 == null:
		return false
	var ab: Vector3 = (b0 as Vector3) - a0
	pl.global_position = a0
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	pl.facing = atan2(-ab.x, -ab.z)
	pl.model.rotation.y = pl.facing
	if n != null and is_instance_valid(n):
		n.global_position = b0
		n.facing = atan2(ab.x, ab.z)
		if n.get("model"):
			n.model.rotation.y = n.facing
	return true


func _seat_pair_list(n: Node3D) -> bool:
	var pl = Game.player
	var best: Dictionary = pair_seats[0]
	for ps in pair_seats:
		if (ps["a"] as Vector3).distance_to(pl.global_position) < (best["a"] as Vector3).distance_to(pl.global_position):
			best = ps
	pair_seats.erase(best)
	pl.global_position = best["a"]
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	pl.facing = float(best["fa"])
	pl.model.rotation.y = pl.facing
	if n != null and is_instance_valid(n):
		n.global_position = best["b"]
		n.facing = float(best["fb"])
		if n.get("model"):
			n.model.rotation.y = n.facing
	return true


func _clear() -> void:
	_bounds_ok = false
	pair_seats.clear()
	_safe.clear()
	_prev.clear()
	for it in items:
		Interact.items.erase(it)
	items.clear()
	for n in npcs:
		if is_instance_valid(n):
			n.queue_free()
	npcs.clear()
	spawn_q.clear()
	_views.clear()   # görüntü alanları odanın altında: oda silinince gider
	view_req = {}
	view_on = false
	if room:
		room.queue_free()
		room = null


## Oda içi güvenlik (savaşçı itme / savrulma / hızlı atılışla duvarı delip odadan çıkmasın).
## 2026-11-30 Discord: "iç mekânda zıplayıp atılınca zıpladığım yere geri dönüyorum". Eski kural güvenli konumu yalnız yerdeyken
## kaydedip havadaki her karede o noktadan şimdiye ışın atıyordu: yoldaki kaya / basamak / eşya "duvar" sayılıyor, oyuncu zıpladığı
## yere geri konuyordu; oda sınırı da sabit 45 m / 14 m idi (Akatsuki mağarası 110x130x66 m: içeride gezerken sürekli geri
## çekiliyordu). Şimdi: duvar delme yalnız BİR ÖNCEKİ KAREDEN bu kareye, yalnız dik yüzeye çarpınca; oda sınırı odanın gerçek
## boyutundan (görsellerin kapladığı kutu).
var _safe := {}
var _prev := {}
var bounds := AABB()
var _bounds_ok := false


func _room_bounds() -> AABB:
	if _bounds_ok or room == null:
		return bounds
	var bb := AABB()
	var first := true
	for v in room.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		if vi == null or vi is Label3D or vi is Light3D:
			continue
		var a: AABB = vi.global_transform * vi.get_aabb()
		if a.size.length() < 0.01 or a.size.length() > 2000.0:
			continue
		bb = a if first else bb.merge(a)
		first = false
	if first:
		return AABB(origin - Vector3(30, 5, 60), Vector3(60, 25, 70))
	bounds = bb
	_bounds_ok = true
	return bounds


func _in_room(p: Vector3, pad: float) -> bool:
	var b := _room_bounds().grow(pad)
	return b.has_point(p) and p.y > origin.y - 3.0


func _physics_process(_dt: float) -> void:
	if inside == "" or busy or Game.player == null:
		_safe.clear()
		_prev.clear()
		_bounds_ok = false
		return
	var space = Game.player.get_world_3d().direct_space_state
	for f in get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(f) or not f is CharacterBody3D or f.is_queued_for_deletion():
			continue
		if f == Game.player and TailedBeasts.mind != null:
			_safe.erase(f.get_instance_id())   # zihin dünyasındayken oyuncu odada değil: geri çekme (mağaradan X ile zihne gidilemiyordu)
			_prev.erase(f.get_instance_id())
			continue
		var p: Vector3 = f.global_position
		if not _in_room(p, 40.0):
			continue   # bu odada değil
		var key = f.get_instance_id()
		var out := not _in_room(p, 1.5)
		var prev = _prev.get(key, null)
		if out:
			var last = _safe.get(key, prev)
			if last != null:
				f.global_position = last
				f.velocity = Vector3(0, minf(f.velocity.y, 0.0), 0)
				if f.has_method("reset_physics_interpolation"):
					f.reset_physics_interpolation()
				_prev[key] = last
			continue
		if prev != null:
			var a = (prev as Vector3) + Vector3.UP * 0.9
			var b = p + Vector3.UP * 0.9
			if a.distance_to(b) > 0.05:
				var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [f.get_rid()]))
				if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.5:
					# bu karede dik bir yüzeyi (duvar) deldi: duvarın önünde dur
					var dv = b - a
					dv.y = 0
					var hp: Vector3 = hit["position"] - (dv.normalized() * 0.45 if dv.length() > 0.01 else Vector3.ZERO)
					f.global_position = Vector3(hp.x, p.y, hp.z)
					f.velocity = Vector3(0, f.velocity.y, 0)
					if f.has_method("reset_physics_interpolation"):
						f.reset_physics_interpolation()
					p = f.global_position
		_prev[key] = p
		# son çare geri dönüş noktası: odanın zemininde dururken
		if f.is_on_floor():
			_safe[key] = p


var _strand_t := 0.0
func _process(_dt: float) -> void:
	if inside == "" and Game.player != null and not busy:
		_strand_check(_dt)
	if inside == "" or Game.player == null:
		return
	_view_tick()
	if TailedBeasts.mind != null:
		return   # zihin dünyası (y=7000): güvenlik ağı oyuncuyu odaya geri ışınlıyordu — mağaradan X ile zihne gidilemiyordu
	# güvenlik ağı (son çare): oda dışına düşen oyuncu dışarı ATILMAZ — girişe geri konur (sınavda/görevde kapıdan atılıyordu)
	var pp: Vector3 = Game.player.global_position
	if not busy and (pp.y < origin.y - 6.0 or not _in_room(pp, 8.0)):
		_teleport(origin + Vector3(0, 0.05, -2.4), 0.0)
		_room_for_cam.call_deferred()
		return
	# odada duvar koşusu yok (tavana tırmanıp üstünden aşılıyordu)
	if Game.player.wall_n != Vector3.ZERO and Game.player.has_method("_leave_wall"):
		Game.player._leave_wall()
	if not spawn_q.is_empty():
		_spawn_npc(spawn_q.pop_front())
	for it in items:
		if it.has("npc") and is_instance_valid(it["npc"]):
			it["pos"] = (it["npc"] as Node3D).global_position
	# odadan düşme güvenliği
	if Game.player.global_position.y < origin.y - 6.0:
		_teleport(origin + Vector3(0, 0.05, -2.4), 0.0)


# ------------------------------------------------------------------ yapı yardımcıları
func L(x: float, y: float, d: float) -> Vector3:
	return origin + Vector3(x, y, -d)


func bx(x: float, y: float, d: float, sx: float, sy: float, sd: float, col: Color, collide := false, rot := Vector3.ZERO) -> void:
	var p = L(x, y, d)
	mb.add("box", p, Vector3(sx, sy, sd), col, rot)
	if collide:
		var cs = CollisionShape3D.new()
		var sh = BoxShape3D.new()
		sh.size = Vector3(sx, sy, sd)
		cs.shape = sh
		cs.transform = Transform3D(Basis.from_euler(rot * PI / 180.0), p)
		body.add_child(cs)


## Yalnız çarpışma (görselin şekli cy / sp ile çizilen yuvarlak eşyalarda: ocak, kuyu, soba, masa gövdesi)
func seat(x: float, y: float, d: float, sx: float, sy: float, sd: float) -> void:
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(sx, sy, sd)
	cs.shape = sh
	cs.transform = Transform3D(Basis.IDENTITY, L(x, y, d))
	seat_body.add_child(cs)


func solid(x: float, y: float, d: float, sx: float, sy: float, sd: float) -> void:
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(sx, sy, sd)
	cs.shape = sh
	cs.transform = Transform3D(Basis.IDENTITY, L(x, y, d))
	body.add_child(cs)


func cy(x: float, y: float, d: float, dia: float, h: float, col: Color, seg := 10, rot := Vector3.ZERO) -> void:
	mb.add("cyl", L(x, y, d), Vector3(dia, h, dia), col, rot, seg)


func sp(x: float, y: float, d: float, s: Vector3, col: Color, seg := 8) -> void:
	mb.add("sphere", L(x, y, d), s, col, Vector3.ZERO, seg)


## Parlayan (ışık saçan) parça: pencere, fener kâğıdı, ateş
func gl(kind: String, x: float, y: float, d: float, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	glow_mb.add(kind, L(x, y, d), s, col, rot, 10)


func lamp(x: float, y: float, d: float, col := Color(1.0, 0.78, 0.5), energy := 1.3, rng_ := 9.0, shadow := true) -> void:
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow   # iç mekânda eşya / karakter gölgesi (oda başına birkaç lamba: ucuz; büyük salonda yalnız biri)
	l.shadow_blur = 0.8   # 1.5: lamba gölgesinin kenarı noktalı desene dönüşüyordu
	l.shadow_bias = 0.06
	room.add_child(l)
	l.global_position = L(x, y, d)


func act(x: float, d: float, radius: float, kind: String, label: String, data := {}) -> void:
	var it = {"pos": L(x, float(data.get("y", 0.0)), d), "radius": radius, "kind": kind, "label": label, "interior": true}   # data.y: üst kat / balkon
	it.merge(data)
	Interact.items.append(it)
	items.append(it)


## İnsan: rol + yerel konum + bakış (derece; 0 = kapıya doğru bakar) + isteğe bağlı ad/replikler
var _no_people := false
func person(role: String, x: float, d: float, face_deg: float, display := "", lines: Array = [], extra := {}) -> void:
	if _no_people:
		return
	var y = float(extra.get("y", 0.0))   # balkon gibi yüksek yerlerde duranlar
	var ex = extra.duplicate()
	ex.erase("y")
	spawn_q.append({"role": role, "pos": L(x, 0.05 + y, d), "face": face_deg, "display": display, "lines": lines, "extra": ex})


const NOT_PERSON := ["exit", "bed", "home_note", "enter"]
const PASSIVE_ROLES := ["student", "customer", "patient", "sitter", "kid"]


func _spawn_npc(req: Dictionary) -> void:
	var vg = Villager.new()
	vg.role = req["role"]
	vg.interior = true
	if req["display"] != "":
		vg.display_override = req["display"]
	vg.lines_override = req["lines"]
	for k in req["extra"]:
		if k in ["council_clan", "council_elder", "summit_kage", "squad_i", "gamble_seat", "gamble_dealer", "gamble_boss", "gamble_guard"]:
			vg.set_meta(k, req["extra"][k])   # konsey: toplantı sahnesi bu kişileri bulur
		elif k != "kage_vid":
			vg.set(k, req["extra"][k])
		else:
			vg.set_meta("kage_vid", req["extra"][k])
	room.add_child(vg)
	if req["extra"].has("kage_vid"):
		LazyFx.g("KageAttire").hat(vg.model, req["extra"]["kage_vid"])
	vg.global_position = req["pos"]
	vg.home = req["pos"]
	vg.facing = deg_to_rad(180.0 + float(req["face"]))
	vg.stand_face = vg.facing
	vg.fixed_face = true
	if vg.model:
		vg.model.rotation.y = vg.facing
	npcs.append(vg)
	# konuşma noktası masada değil kişinin kendisinde: yakındaki hizmet noktası bu kişiye bağlanır, onunla birlikte gezer
	# yalnız hizmet veren kişiye (öğrenci/müşteri/hasta değil); birden çok aday varsa noktanın asıl yerine en yakını
	if String(vg.role) in PASSIVE_ROLES:
		return
	for it in items:
		if String(it["kind"]) in NOT_PERSON or it.get("fixed", false):
			continue
		if not it.has("orig_pos"):
			it["orig_pos"] = it["pos"]
		var dv: Vector3 = it["orig_pos"] - vg.home
		dv.y = 0
		if dv.length() >= 3.5:
			continue
		var cur = it.get("npc")
		if cur != null and is_instance_valid(cur):
			var dc: Vector3 = it["orig_pos"] - cur.home
			dc.y = 0
			if dc.length() <= dv.length():
				continue
		if true:
			it["npc"] = vg
			it["radius"] = maxf(3.4, float(it["radius"]))   # kişiye bağlı: masanın karşısından da yetişilir; odada daha geniş verildiyse (kürsüdeki simsar) o kalır


## Ahşap zemin, sıvalı duvarlar + ahşap dikmeler, tavan kirişleri, kapı + çıkış, shoji pencereler
var plain_shell := false   # bir sonraki shell() ahşap süslemesiz (beton / modern oda)
## KÖYE ÖZEL ODA TEMASI (2026-12-02): köyün ortak odaları (dükkân, han, çay evi, ev...) o köyün malzemesiyle kurulur: duvar / zemin
## rengi, ahşap süsleme yerine köyün süslemesi. Odanın eşyaları ve işlevi aynı kalır. Kusa'nın odaları ayrıca kendine özel.
const ROOM_THEME := {
	# Ame (ref ep 127-129: sanayi köyü, beton + metal, hiç dinmeyen yağmur): lekeli beton, koyu zemin, tavan köşelerinde borular,
	# yağmurun süzüldüğü pencere, soğuk ışık
	"ame": {"wall": Color(0.5, 0.52, 0.54), "floor": Color(0.27, 0.28, 0.3), "decor": "ame"},
	# Taki (ref Fū'nun odası / lider evi: sıcak kahve tahta duvar, koyu tahta zemin, dikmeler, çıtalı pencereden yeşil orman ışığı)
	"taki": {"wall": Color(0.56, 0.4, 0.27), "floor": Color(0.34, 0.25, 0.17), "decor": "taki"},
	# Oto (ref sığınak içleri: kaba taş duvar, koyu taş zemin, mumlar, mor bez): evler ve dükkânlar yarı yeraltı
	"oto": {"wall": Color(0.5, 0.48, 0.46), "floor": Color(0.27, 0.26, 0.27), "decor": "oto"},
	# Yu (ryokan: açık ahşap dikmeler, krem sıva, aydınlık shoji paneller, ahşap lambri)
	"yu": {"wall": Color(0.9, 0.86, 0.76), "floor": Color(0.55, 0.42, 0.28), "decor": "yu"},
	# Shimo (soğuk ülke evi: alt duvar taş, üstü koyu ahşap, kırağılı pencere, köşede küçük ocak)
	"shimo": {"wall": Color(0.36, 0.3, 0.26), "floor": Color(0.3, 0.25, 0.2), "decor": "shimo"},
	# Tani (vadi evi: kumtaşı sıva, ahşap dikme/kiriş, hasır kilim)
	"tani": {"wall": Color(0.74, 0.6, 0.44), "floor": Color(0.46, 0.36, 0.26), "decor": "tani"},
	# Nami (balıkçı kasabası: tuzla grileşmiş tahta, duvarda ağ, tavandan kuru balık)
	"nami": {"wall": Color(0.56, 0.5, 0.44), "floor": Color(0.4, 0.34, 0.28), "decor": "nami"},
	# büyük köyler (2026-12-02, madde 5): Suna kerpiç + lombar, Kiri gri-mavi sıva + sisli pencere, Kumo beyaz sıva + mavi bant,
	# Iwa kesme taş + kızıl bant (Konoha: mevcut ahşap oda)
	"suna": {"wall": Color(0.78, 0.66, 0.5), "floor": Color(0.6, 0.48, 0.34), "decor": "suna"},
	"kiri": {"wall": Color(0.66, 0.72, 0.76), "floor": Color(0.34, 0.38, 0.42), "decor": "kiri"},
	"kumo": {"wall": Color(0.92, 0.92, 0.9), "floor": Color(0.55, 0.56, 0.6), "decor": "kumo"},
	"iwa": {"wall": Color(0.6, 0.5, 0.4), "floor": Color(0.42, 0.34, 0.27), "decor": "iwa"},
}
var _room_theme := {}
## Köy temasının süslemesi (shell içinde, oda boyutuyla)
func _theme_decor(W: float, D: float, H: float) -> void:
	match String(_room_theme.get("decor", "")):
		"suna":
			var sd := Color(0.66, 0.54, 0.4)
			for side in [-1.0, 1.0]:   # kerpiç duvarın yuvarlatılmış köşe dikmeleri + lombar pencere
				bx(side * (W * 0.5 - 0.1), H * 0.5, 0.25, 0.4, H, 0.5, sd)
				bx(side * (W * 0.5 - 0.1), H * 0.5, D - 0.25, 0.4, H, 0.5, sd)
			for wd_ in [D * 0.35, D * 0.7]:
				cy(-W * 0.5 + 0.08, 2.0, wd_, 1.1, 0.12, sd.darkened(0.1), 16, Vector3(0, 0, 90))
				gl("cyl", -W * 0.5 + 0.15, 2.0, wd_, Vector3(0.85, 0.04, 0.85), Color(1.0, 0.92, 0.72), Vector3(0, 0, 90))
			bx(0, 0.015, D * 0.5, minf(3.2, W * 0.5), 0.02, minf(4.0, D * 0.5), Color(0.62, 0.24, 0.16))   # kilim
			for q in 3:
				bx(0, 0.03, D * 0.5 - 1.0 + q * 1.0, minf(3.0, W * 0.48), 0.01, 0.14, Color(0.9, 0.78, 0.42))
		"kiri":
			for side in [-1.0, 1.0]:
				bx(side * (W * 0.5 - 0.03), 0.5, D * 0.5, 0.04, 1.0, D, Color(0.36, 0.42, 0.48))   # koyu lambri
				bx(side * (W * 0.5 - 0.04), 1.05, D * 0.5, 0.05, 0.08, D, Color(0.25, 0.45, 0.65))   # deniz mavisi şerit
			gl("box", -W * 0.5 + 0.06, 2.1, D * 0.55, Vector3(0.03, 1.3, minf(2.4, D * 0.3)), Color(0.84, 0.9, 0.94))   # sisli pencere
			for q in 4:
				bx(-W * 0.5 + 0.09, 1.5 + q * 0.4, D * 0.55, 0.03, 0.03, minf(2.4, D * 0.3), Color(0.36, 0.42, 0.48))
		"kumo":
			for side in [-1.0, 1.0]:
				bx(side * (W * 0.5 - 0.04), 2.6, D * 0.5, 0.05, 0.16, D, Color(0.25, 0.45, 0.7))   # mavi bant
				bx(side * (W * 0.5 - 0.04), 0.3, D * 0.5, 0.05, 0.6, D, Color(0.6, 0.6, 0.62))    # taş süpürgelik
			gl("box", -W * 0.5 + 0.06, 1.9, D * 0.55, Vector3(0.03, 1.1, minf(2.0, D * 0.25)), Color(0.9, 0.94, 1.0))
			for q in 5:   # pencerenin kaya kenarı
				bx(-W * 0.5 + 0.1, 1.3 + q * 0.3, D * 0.55 + (minf(2.0, D * 0.25) * 0.5 + 0.12) * (1.0 if q % 2 == 0 else -1.0), 0.1, 0.32, 0.26, Color(0.55, 0.55, 0.58))
		"iwa":
			var st := Color(0.5, 0.42, 0.33)
			for side in [-1.0, 1.0]:
				var yy := 0.55
				var row := 0
				while yy < H - 0.2:
					bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.03, 0.05, D, st.darkened(0.2))
					var k := 0.7 * float(row % 2)
					while k < D:
						bx(side * (W * 0.5 - 0.03), yy - 0.27, k, 0.03, 0.55, 0.05, st.darkened(0.2))
						k += 1.4
					yy += 0.55
					row += 1
				bx(side * (W * 0.5 - 0.05), H - 0.4, D * 0.5, 0.06, 0.18, D, Color(0.6, 0.24, 0.16))   # kızıl bant
		"nami":
			var tw := Color(0.32, 0.26, 0.2)
			for side in [-1.0, 1.0]:
				var yy := 0.4
				while yy < H - 0.2:
					bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.02, 0.04, D, tw.lightened(0.15))
					yy += 0.4
			bx(-W * 0.5 + 0.06, 1.8, D * 0.4, 0.02, 1.6, 2.6, Color(0.42, 0.44, 0.36))   # duvarda balık ağı
			for q in 6:
				bx(-W * 0.5 + 0.08, 1.0 + q * 0.3, D * 0.4, 0.01, 0.02, 2.6, Color(0.3, 0.32, 0.26))
			bx(0, H - 0.6, D * 0.6, minf(3.0, W * 0.5), 0.04, 0.04, tw)   # tavandan kuru balık ipi
			var k := -minf(1.4, W * 0.24)
			while k < minf(1.4, W * 0.24):
				bx(k, H - 0.95, D * 0.6, 0.12, 0.6, 0.05, Color(0.7, 0.66, 0.58))
				k += 0.4
		"tani":
			var tw := Color(0.34, 0.23, 0.15)
			for side in [-1.0, 1.0]:
				var k := 0.0
				while k <= D:
					bx(side * (W * 0.5 - 0.1), H * 0.5, k, 0.22, H, 0.22, tw)
					k += 3.0
				for q in 6:   # sıva lekeleri / dökülmüş yerler
					bx(side * (W * 0.5 - 0.03), rng.randf_range(0.6, H - 0.6), rng.randf_range(0.5, D - 0.5), 0.02, rng.randf_range(0.3, 0.8), rng.randf_range(0.4, 1.0), Color(0.64, 0.5, 0.36))
			var xx := -W * 0.5
			while xx <= W * 0.5:
				bx(xx, H - 0.15, D * 0.5, 0.24, 0.3, D, tw)
				xx += 2.5
			bx(0, 0.015, D * 0.5, minf(3.0, W * 0.5), 0.02, minf(4.0, D * 0.5), Color(0.66, 0.4, 0.22))   # kilim
			for q in 4:
				bx(0, 0.03, D * 0.5 - 1.5 + q * 1.0, minf(2.8, W * 0.48), 0.01, 0.12, Color(0.86, 0.72, 0.42))
		"shimo":
			for side in [-1.0, 1.0]:
				bx(side * (W * 0.5 - 0.05), 0.6, D * 0.5, 0.1, 1.2, D, Color(0.5, 0.52, 0.55))   # taş alt duvar
				for q in 3:
					bx(side * (W * 0.5 - 0.1), 0.2 + q * 0.4, D * 0.5, 0.02, 0.04, D, Color(0.38, 0.4, 0.42))
			gl("box", -W * 0.5 + 0.06, 1.9, D * 0.55, Vector3(0.03, 1.0, 1.4), Color(0.82, 0.9, 1.0))   # kırağılı pencere
			bx(-W * 0.5 + 0.1, 1.42, D * 0.55, 0.1, 0.12, 1.5, Color(0.9, 0.95, 1.0))
			bx(W * 0.5 - 0.6, 0.6, D * 0.25, 1.0, 1.2, 1.4, Color(0.42, 0.42, 0.44), true)   # küçük taş ocak
			gl("box", W * 0.5 - 0.6, 0.5, D * 0.25 - 0.71, Vector3(0.6, 0.5, 0.02), Color(1.0, 0.5, 0.2))
			lamp(W * 0.5 - 1.2, 0.8, D * 0.25, Color(1.0, 0.55, 0.25), 0.7, 5.0, false)
			bx(0, 0.02, D * 0.5, minf(3.0, W * 0.4), 0.02, minf(2.2, D * 0.3), Color(0.82, 0.8, 0.76))   # kürk halı
		"yu":
			var tim := Color(0.5, 0.36, 0.22)
			for side in [-1.0, 1.0]:
				bx(side * (W * 0.5 - 0.04), 0.45, D * 0.5, 0.06, 0.9, D, tim.lightened(0.05))   # ahşap lambri
				var k := 0.0
				while k <= D:
					bx(side * (W * 0.5 - 0.08), H * 0.5, k, 0.18, H, 0.18, tim)
					k += 2.0
				for wd_ in [D * 0.3, D * 0.7]:   # aydınlık shoji panel
					gl("box", side * (W * 0.5 - 0.06), 1.9, wd_, Vector3(0.02, 1.3, 1.6), Color(0.98, 0.92, 0.76))
					for q in 4:
						bx(side * (W * 0.5 - 0.09), 1.9, wd_ - 0.6 + q * 0.4, 0.03, 1.3, 0.03, tim)
					bx(side * (W * 0.5 - 0.09), 1.9, wd_, 0.03, 0.03, 1.6, tim)
			bx(0, H - 0.08, D * 0.5, W, 0.04, 0.2, tim)
			for q in int(D / 1.2):
				bx(0, H - 0.1, q * 1.2, W, 0.05, 0.08, tim.lightened(0.1))   # sazlı tavan çıtaları
		"oto":
			var st := Color(0.42, 0.4, 0.39)
			for side in [-1.0, 1.0]:   # kaba taş blok sıraları
				var yy := 0.4
				var row := 0
				while yy < H - 0.2:
					var k := 0.4 * float(row % 2)
					while k < D:
						bx(side * (W * 0.5 - 0.04), yy, k + 0.6, 0.04, 0.04, 1.15, st.darkened(0.15))
						k += 1.2
					bx(side * (W * 0.5 - 0.04), yy, D * 0.5, 0.03, 0.05, D, st.darkened(0.2))
					yy += 0.6
					row += 1
			for c in [[-W * 0.5 + 0.4, D * 0.3], [W * 0.5 - 0.4, D * 0.7]]:   # duvar dibinde mum öbekleri
				for q in 4:
					var hh := rng.randf_range(0.15, 0.4)
					cy(c[0] + rng.randf_range(-0.15, 0.15), hh * 0.5, c[1] + rng.randf_range(-0.3, 0.3), 0.08, hh, Color(0.92, 0.9, 0.82), 6)
					gl("sphere", c[0], hh + 0.06, c[1], Vector3(0.05, 0.08, 0.05), Color(1.0, 0.72, 0.35))
				lamp(c[0], 0.8, c[1], Color(1.0, 0.65, 0.35), 0.6, 4.0, false)
			for sx in [-1.0, 1.0]:   # arka duvarda mor bez perde + 音
				bx(sx * minf(2.5, W * 0.25), H * 0.55, D - 0.06, 1.0, H * 0.6, 0.03, Color(0.36, 0.26, 0.48))
		"taki":
			var post := Color(0.3, 0.2, 0.13)
			for side in [-1.0, 1.0]:
				var yy := 0.5
				while yy < H - 0.3:   # yatay tahtalar
					bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.02, 0.04, D, post.lightened(0.15))
					yy += 0.5
				var k := 0.0
				while k <= D:   # dikmeler
					bx(side * (W * 0.5 - 0.08), H * 0.5, k, 0.16, H, 0.2, post)
					k += 3.0
			var xx := -W * 0.5
			while xx <= W * 0.5:   # tavan kirişleri
				bx(xx, H - 0.15, D * 0.5, 0.22, 0.3, D, post)
				xx += 3.0
			# çıtalı pencere (sol duvar): yeşil orman ışığı
			var wd := minf(2.2, D * 0.3)
			gl("box", -W * 0.5 + 0.06, 1.9, D * 0.55, Vector3(0.03, 1.2, wd), Color(0.62, 0.82, 0.62))
			for q in 8:
				bx(-W * 0.5 + 0.1, 1.9, D * 0.55 - wd * 0.5 + (q + 0.5) * wd / 8.0, 0.06, 1.2, 0.06, post)
			for yy2 in [1.25, 2.55]:
				bx(-W * 0.5 + 0.1, yy2, D * 0.55, 0.1, 0.1, wd + 0.12, post)
		"ame":
			var pipe := Color(0.36, 0.38, 0.41)
			for side in [-1.0, 1.0]:
				cy(side * (W * 0.5 - 0.25), H - 0.3, D * 0.5, 0.22, D, pipe, 8, Vector3(90, 0, 0))
				cy(side * (W * 0.5 - 0.5), H - 0.55, D * 0.5, 0.14, D, pipe.darkened(0.15), 8, Vector3(90, 0, 0))
				for k in int(D / 2.4) + 1:   # beton lekeleri
					bx(side * (W * 0.5 - 0.03), rng.randf_range(0.6, H - 0.8), 0.6 + k * 2.4, 0.02, rng.randf_range(0.4, 1.0), rng.randf_range(0.4, 1.2), Color(0.4, 0.42, 0.44))
			# yağmurlu pencere (sol duvar): buzlu ışık + süzülen çizgiler + metal çerçeve
			var wd := minf(2.4, D * 0.3)
			gl("box", -W * 0.5 + 0.06, 1.9, D * 0.55, Vector3(0.03, 1.3, wd), Color(0.55, 0.6, 0.66))
			for q in 7:
				bx(-W * 0.5 + 0.09, 1.9 + rng.randf_range(-0.4, 0.4), D * 0.55 - wd * 0.5 + rng.randf() * wd, 0.01, rng.randf_range(0.3, 0.9), 0.02, Color(0.32, 0.36, 0.42))
			for yy in [1.22, 2.58]:
				bx(-W * 0.5 + 0.1, yy, D * 0.55, 0.08, 0.08, wd + 0.1, Color(0.2, 0.21, 0.23))


var no_ceiling := false   # bir sonraki shell() tavansız (KageTower alt kabuğu)
var side_d := -1.0   # bir sonraki shell() yan duvarları 0..side_d (yarım yuvarlak arka: camların arkasında kare duvar kalmasın)
var view_on := false   # pencere manzarası açık: camlı odalar cam yerine gerçek açıklık + görünmez çarpışma kullanır
var round_shell := false  # bir sonraki shell() yuvarlak bina: yan duvar yok, ön duvar yalnız kapı çevresi (ring_wall çizer)
var open_back := false     # bir sonraki shell() arka duvarsız (yuvarlak kule: makam arka kapının ardında)
var upper_shell := false   # bir sonraki shell() binanın üst katı (KageTower): çıkış [F] yok, ön kapı sahanlığa açık
func shell(W: float, D: float, H: float, wall := Color(0.93, 0.88, 0.76), floor_col := Color(0.62, 0.44, 0.28), windows := true) -> void:
	if not _room_theme.is_empty():
		wall = _room_theme["wall"]
		floor_col = _room_theme["floor"]
		plain_shell = true
		windows = false
		_theme_decor(W, D, H)
	var wood = Color(0.42, 0.29, 0.18)
	# tavandan aşağı bakan sıcak ana ışık (gölgeli): eşyalar ve karakter yere gölge düşürür, oda düz aydınlık durmasın
	var key = SpotLight3D.new()
	key.light_color = Color(1.0, 0.88, 0.7)
	key.light_energy = 7.0
	key.spot_range = H + 6.0
	key.spot_angle = clampf(rad_to_deg(atan2(maxf(W, D) * 0.62, H)), 40.0, 80.0)
	key.spot_attenuation = 0.6
	key.shadow_enabled = true
	key.shadow_blur = 0.8   # 1.2: kenar noktalı desen
	room.add_child(key)
	# kapı tarafı tavandan odanın içine açılı: gölgeler ayak dibinde kalmaz, uzar
	var kp = L(W * 0.18, H - 0.15, D * 0.22)
	key.global_position = kp
	key.look_at(L(-W * 0.05, 0.0, D * 0.62), Vector3.UP)
	# zemin (çarpışma tek kutu, görsel tahta şeritler)
	bx(0, -0.1, D * 0.5, W + 0.4, 0.2, D + 0.4, floor_col, true)
	var n = int(W / 0.6)
	for i in n:
		var x = -W * 0.5 + (i + 0.5) * W / n
		bx(x, 0.005, D * 0.5, W / n - 0.03, 0.01, D, floor_col.darkened(0.06 if i % 2 else -0.04))
	# duvarlar (çarpışmalı)
	if not round_shell:
		var sdp: float = D + 0.4 if side_d <= 0.0 else side_d   # yarım yuvarlak arkalı oda: yan duvar düz ön yarıda biter
		bx(-W * 0.5 - 0.1, H * 0.5, sdp * 0.5 - (0.2 if side_d <= 0.0 else 0.0), 0.2, H, sdp, wall, true)
		bx(W * 0.5 + 0.1, H * 0.5, sdp * 0.5 - (0.2 if side_d <= 0.0 else 0.0), 0.2, H, sdp, wall, true)
	side_d = -1.0
	if not open_back:
		bx(0, H * 0.5, D + 0.1, W + 0.4, H, 0.2, wall, true)
	open_back = false
	var dw = 1.8
	if round_shell:   # yuvarlak kule: duvarı halka çizer; ön yüzde yalnız kapı boşluğunun iki yanı (pencereler kare kabuğa bakmasın)
		round_shell = false
		bx(-dw * 0.5 - 0.7, H * 0.5, -0.1, 1.4, H, 0.2, wall, true)
		bx(dw * 0.5 + 0.7, H * 0.5, -0.1, 1.4, H, 0.2, wall, true)
	else:
		bx(-(W + dw) * 0.25 - 0.1, H * 0.5, -0.1, (W - dw) * 0.5 + 0.2, H, 0.2, wall, true)
		bx((W + dw) * 0.25 + 0.1, H * 0.5, -0.1, (W - dw) * 0.5 + 0.2, H, 0.2, wall, true)
	bx(0, (H + 2.4) * 0.5, -0.1, dw, H - 2.4, 0.2, wall, true)
	# kapı boşluğu: görünmez çarpışma (kamera dışarı kaçmasın, çıkış [F] ile)
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(dw, 2.4, 0.2)
	cs.shape = sh
	cs.position = L(0, 1.2, -0.1)
	body.add_child(cs)
	# kapı: koyu kasa + kapı dışında sokak ışığı
	bx(-dw * 0.5 - 0.06, 1.2, 0.0, 0.12, 2.4, 0.3, wood)
	bx(dw * 0.5 + 0.06, 1.2, 0.0, 0.12, 2.4, 0.3, wood)
	bx(0, 2.44, 0.0, dw + 0.24, 0.12, 0.3, wood)
	if not upper_shell:
		gl("box", 0, 1.2, -0.25, Vector3(dw, 2.4, 0.05), Color(1.0, 0.92, 0.75))
	else:
		cs.queue_free()   # üst kat: kapı boşluğu merdiven sahanlığına açılır (geçilir)
	# tavan (kule alt kabuğunda yok: üst katın zemini makamın kendi kabuğu)
	if not no_ceiling:
		bx(0, H + 0.1, D * 0.5, W + 0.4, 0.2, D + 0.4, wall.darkened(0.15), true)
	no_ceiling = false
	if plain_shell:   # beton / modern oda (Kusa hastanesi): ahşap kiriş, dikme, pervaz, noren yok (çıkış kapısı yine var)
		plain_shell = false
		if not upper_shell:
			act(0, 0.9, 1.6, "exit", "[F] Dışarı çık")
		return
	# noren perdesi
	for k in 3:
		bx(-0.6 + k * 0.6, 2.05, 0.18, 0.56, 0.7, 0.03, Color(0.15, 0.25, 0.5))
	# kirişler
	for k in int(D / 2.2) + 1:
		bx(0, H - 0.12, 0.3 + k * 2.2, W, 0.22, 0.22, wood)
	# dikmeler + pervaz + süpürgelik
	for side in [-1.0, 1.0]:
		var k = 0.0
		while k <= D:
			bx(side * (W * 0.5 - 0.06), H * 0.5, k, 0.16, H, 0.16, wood)
			k += 2.5
		bx(side * (W * 0.5 - 0.03), 2.2, D * 0.5, 0.06, 0.12, D, wood)
		bx(side * (W * 0.5 - 0.03), 0.08, D * 0.5, 0.06, 0.16, D, wood)
	bx(0, 2.2, D - 0.03, W, 0.12, 0.06, wood)
	# shoji pencereler (yan duvarlar): parlak kâğıt + ızgara
	if windows:
		for side in [-1.0, 1.0]:
			var k = 2.0
			while k < D - 1.0:
				gl("box", side * (W * 0.5 - 0.02), 1.6, k, Vector3(0.04, 1.1, 1.4), Color(1.0, 0.95, 0.82))
				for q in 3:
					bx(side * (W * 0.5 - 0.05), 1.6, k - 0.47 + q * 0.47, 0.04, 1.14, 0.04, wood)
				for q in 3:
					bx(side * (W * 0.5 - 0.05), 1.1 + q * 0.5, k, 0.04, 0.04, 1.44, wood)
				k += 3.2
	act(0, 0.9, 1.6, "exit", "[F] Dışarı çık")


## Mağara / deney ini: kaya duvarlar, meşaleler; sığınakta yatak, sandık, çalıntı mal; inde ameliyat masaları,
## yeşil ışıklı tüpler, kafeslerde kaçırılmış köylüler. Düşman odanın dibinde (Missions.lair_room).
func _lair(lab: bool) -> void:
	# büyük mağara salonu (eskiden 20x34x7: duvar kayalarıyla ~16 m genişlik, dövüşte kamera tavana/duvara gömülüyordu)
	var W = 36.0
	var D = 56.0
	var H = 13.0
	var rock = Color(0.32, 0.3, 0.29)
	var floor_c = Color(0.27, 0.25, 0.23)
	bx(0, -0.1, D * 0.5, W + 2.0, 0.2, D + 2.0, floor_c, true)
	# görünmez çarpışma duvarları + kayalık görünüm
	bx(-W * 0.5 - 0.5, H * 0.5, D * 0.5, 1.0, H, D + 2.0, rock, true)
	bx(W * 0.5 + 0.5, H * 0.5, D * 0.5, 1.0, H, D + 2.0, rock, true)
	bx(0, H * 0.5, D + 0.5, W + 2.0, H, 1.0, rock, true)
	bx(0, H * 0.5, -0.6, W + 2.0, H, 1.0, rock, true)
	bx(0, H + 0.5, D * 0.5, W + 2.0, 1.0, D + 2.0, rock.darkened(0.3), true)
	for i in 90:
		var side = -1.0 if i % 2 == 0 else 1.0
		var d = rng.randf_range(0.0, D)
		sp(side * (W * 0.5 - rng.randf_range(0.0, 1.2)), rng.randf_range(0.5, H - 0.5), d, Vector3.ONE * rng.randf_range(2.0, 4.0), rock.darkened(rng.randf() * 0.3), 7)
	for i in 34:   # arka duvar da kaya yumrularıyla kaplı (düz kutu görünmesin)
		var s3 = rng.randf_range(2.4, 4.4)
		sp(rng.randf_range(-W * 0.5, W * 0.5), rng.randf_range(0.5, H - 0.5), D + s3 * 0.5 - rng.randf_range(0.6, 1.4), Vector3.ONE * s3, rock.darkened(rng.randf() * 0.3), 7)
	for i in 36:
		sp(rng.randf_range(-W * 0.5, W * 0.5), H - rng.randf_range(0.0, 0.8), rng.randf_range(0.0, D), Vector3(rng.randf_range(2.0, 4.0), 1.5, rng.randf_range(2.0, 4.0)), rock.darkened(0.35), 7)
		sp(rng.randf_range(-W * 0.4, W * 0.4), H - 1.6, rng.randf_range(2.0, D), Vector3(0.45, 2.6, 0.45), rock.darkened(0.2), 5)   # sarkıt
	for i in 24:
		sp(rng.randf_range(-W * 0.45, W * 0.45), 0.1, rng.randf_range(3.0, D - 2.0), Vector3(rng.randf_range(0.5, 1.4), 0.4, rng.randf_range(0.5, 1.4)), rock.darkened(0.1), 6)
	# girişte gün ışığı
	gl("box", 0, 1.6, -0.05, Vector3(3.6, 3.2, 0.05), Color(0.95, 0.9, 0.75))
	act(0, 0.9, 1.8, "exit", "[F] Dışarı çık")
	var fire = Color(1.0, 0.55, 0.15) if not lab else Color(0.45, 1.0, 0.55)
	for k in 8:
		var d = 4.0 + k * 7.0
		for side in [-1.0, 1.0]:
			bx(side * (W * 0.5 - 0.6), 2.0, d, 0.12, 0.9, 0.12, Color(0.35, 0.25, 0.15), false, Vector3(0, 0, side * 20))
			gl("cone", side * (W * 0.5 - 0.75), 2.6, d, Vector3(0.25, 0.45, 0.25), fire)
		lamp(0, 5.0, d, fire, 1.4, 15.0)
	if not lab:
		# sığınak: yer yatakları, çalıntı sandıklar, kamp ateşi, harita masası
		for k in 4:
			bx(-W * 0.5 + 2.5, 0.12, 6.0 + k * 2.4, 2.0, 0.2, 1.0, Color(0.5, 0.4, 0.3))
		for k in 6:
			bx(W * 0.5 - 2.0 - (k % 2) * 1.0, 0.45 + (k / 2) * 0.0, 8.0 + k * 1.3, 0.9, 0.9, 0.9, Color(0.45, 0.32, 0.2), true)
		for k in 6:
			cy(0, 0.1, 16.0, 0.15, 1.2, Color(0.3, 0.2, 0.12), 5, Vector3(80, k * 30, 0))
		gl("cone", 0, 0.5, 16.0, Vector3(0.7, 1.0, 0.7), Color(1.0, 0.55, 0.15))
		lamp(0, 1.2, 16.0, Color(1, 0.6, 0.3), 1.6, 9.0)
		bx(5, 0.8, 22.0, 2.4, 0.12, 1.4, Color(0.4, 0.28, 0.18), true)
		bx(5, 0.87, 22.0, 1.8, 0.02, 1.0, Color(0.85, 0.8, 0.65))
	else:
		# deney ini: ameliyat masaları, yeşil tüpler, kafeste kaçırılmış köylüler, parşömen rafları
		for k in 3:
			var d = 8.0 + k * 5.5
			bx(-4.0, 0.85, d, 2.2, 0.15, 1.0, Color(0.55, 0.55, 0.58), true)
			for q in 4:
				bx(-4.0 + (q % 2 - 0.5) * 1.8, 0.42, d + (q / 2 - 0.5) * 0.7, 0.1, 0.85, 0.1, Color(0.35, 0.35, 0.38))
			bx(-4.0, 0.95, d, 1.6, 0.06, 0.5, Color(0.7, 0.68, 0.62))
			for t in 2:
				gl("cyl", 4.5 + t * 1.6, 1.3, d, Vector3(0.9, 2.4, 0.9), Color(0.35, 1.0, 0.5, 0.8))
				cy(4.5 + t * 1.6, 2.6, d, 1.0, 0.2, Color(0.3, 0.3, 0.32))
				cy(4.5 + t * 1.6, 0.1, d, 1.0, 0.2, Color(0.3, 0.3, 0.32))
		for k in 2:
			var cx = -W * 0.5 + 2.5
			var d = 25.0 + k * 4.0
			for q in 9:
				var a = TAU * q / 9.0
				cy(cx + cos(a) * 1.2, 1.2, d + sin(a) * 1.2, 0.08, 2.4, Color(0.3, 0.3, 0.32), 4)
			cy(cx, 2.45, d, 2.6, 0.1, Color(0.3, 0.3, 0.32), 10)
			var cc = CollisionShape3D.new()
			var csh = CylinderShape3D.new()
			csh.radius = 1.3
			csh.height = 2.4
			cc.shape = csh
			cc.position = L(cx, 1.2, d)
			body.add_child(cc)
			person("patient", cx, d, 90.0, "Kaçırılan köylü", ["Lütfen... bizi buradan çıkar!", "Her gece birimizi götürüyorlar...", "Sesini kes, duyacaklar!"])
		for k in 4:
			scroll(W * 0.5 - 0.2, 1.8, 20.0 + k * 1.2, -1.0, Color(0.85, 0.8, 0.65))


func scroll(x: float, y: float, d: float, side := 0.0, col := Color(0.95, 0.93, 0.86)) -> void:
	## Duvar parşömeni (kakemono). side: 0 = arka duvar, ±1 = yan duvar. 2026-12-03: gerçek asma parşömen (Furni.kakejiku)
	LazyFx.g("Furni").kakejiku(mb, fxf(x, y, d, -side * 90.0), 1.4, 0.62, col.darkened(0.55).lerp(Color(0.3, 0.32, 0.28), 0.5))

func paper_lantern(x: float, y: float, d: float, col := Color(1.0, 0.85, 0.6)) -> void:
	bx(x, y + 0.45, d, 0.02, 0.3, 0.02, Color(0.2, 0.15, 0.1))
	LazyFx.g("Furni").chochin(mb, glow_mb, fxf(x, y + 0.3, d, 0.0), 1.0, col)   # kaburgalı kâğıt fener


func shelf(x: float, d: float, w: float, h: float, side: float, goods: Array, depth := 0.45) -> void:
	## side: ±1 yan duvara dayalı (x yönünde derinlik), 0 = arka duvar. 2026-12-03: gerçek raf modeli (Furni.shop_shelf: yan / arka
	## pano, pervaz, kavanoz / şişe / kutu / bohça)
	LazyFx.g("Furni").shop_shelf(mb, fxf(x, 0.0, d, -side * 90.0), w, h, depth, goods, int(absf(x * 11.0 + d * 5.0)) + 1)

func counter(x: float, d: float, w: float, col := Color(0.5, 0.34, 0.2)) -> void:
	# 2026-12-03: gerçek tezgâh modeli (Furni.counter); çarpışma eski kutuyla aynı
	LazyFx.g("Furni").counter(mb, fxf(x, 0.0, d, 0.0), w, col, int(absf(x * 13.0 + d * 7.0)))
	col_box(x, 0.5, d, w, 1.0, 0.7)


func low_table(x: float, d: float, w := 1.4, dd := 0.9) -> void:
	var c = Color(0.38, 0.24, 0.14)
	bx(x, 0.34, d, w, 0.06, dd, c)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(x + sx * (w * 0.5 - 0.08), 0.16, d + sz * (dd * 0.5 - 0.08), 0.06, 0.32, 0.06, c)


func tatami(x0: float, d0: float, cols: int, rows: int) -> void:
	for i in cols:
		for j in rows:
			var x = x0 + i * 0.95
			var d = d0 + j * 1.9
			bx(x, 0.03, d, 0.93, 0.05, 1.88, Color(0.78, 0.74, 0.5))
			bx(x, 0.035, d - 0.9, 0.93, 0.055, 0.06, Color(0.2, 0.25, 0.2))
			bx(x, 0.035, d + 0.9, 0.93, 0.055, 0.06, Color(0.2, 0.25, 0.2))


## ------------------------------------------------------------------ eşya modelleri (2026-12-02 kullanıcı: "iki geometrik şekli yan
## yana koyunca nesne mi oluyor, oyunu Minecraft'a çevirdin"): saksı, bitki, minder, tabure, bank, makam koltuğu kutu yığını değil;
## Loft (kıvrımlı tüp / profil gövde: saç ve canavarlarla aynı araç) ile yumuşak kesitli, yuvarlak kenarlı, kavisli parçalar.
func _lf():
	return LazyFx.g("Loft")


## Döner gövdeli saksı / çömlek: dip dar, karın şişkin, ağız kenarı dışa kıvrık; üstte toprak
func pot(x: float, y: float, d: float, r: float, h: float, col: Color) -> void:
	var prof := [r * 0.62, r * 0.78, r * 0.95, r, r * 0.96, r * 0.9, r * 1.06, r * 1.04]
	_lf().blob(mb, L(x, y + h * 0.5, d), Vector3.UP, h, prof, [col.darkened(0.25), col.darkened(0.15), col, col, col.lightened(0.04), col, col.lightened(0.1), col.darkened(0.1)], 18)
	cy(x, y + h * 0.93, d, r * 1.8, 0.04, Color(0.24, 0.17, 0.11), 18)   # toprak


## Yaprak demeti. kind: "aloe" (kalın, sivri, yarı dik, kenarı açık), "fern" (ince uzun, dışa sarkan, çok sayıda),
## "palm" (uzun saplı, uçta yelpaze yaprak). s: boy çarpanı
func foliage(x: float, y: float, d: float, s: float, kind := "fern") -> void:
	var base := L(x, y, d)
	var n: int = {"aloe": 13, "fern": 18, "palm": 9}.get(kind, 14)
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.18, 0.18)
		var outv := Vector3(cos(a), 0, sin(a))
		var ring := 0 if i % 3 == 0 else 1   # iç halka daha dik ve kısa
		var pts: Array
		var rad: Array
		var cols: Array
		match kind:
			"aloe":
				var L0 := s * rng.randf_range(0.75, 1.0) * (0.75 if ring == 0 else 1.0)
				var lean := 0.25 if ring == 0 else 0.55
				pts = [base + outv * 0.03 * s, base + outv * (0.08 + lean * 0.25) * L0 + Vector3.UP * 0.32 * L0,
					base + outv * (0.12 + lean * 0.55) * L0 + Vector3.UP * 0.62 * L0, base + outv * (0.14 + lean * 0.9) * L0 + Vector3.UP * 0.8 * L0]
				rad = [Vector2(0.085, 0.035) * s, Vector2(0.075, 0.03) * s, Vector2(0.04, 0.02) * s, Vector2(0.004, 0.004) * s]
				cols = [Color(0.3, 0.42, 0.3), Color(0.42, 0.56, 0.4), Color(0.5, 0.64, 0.46), Color(0.62, 0.55, 0.38)]
			"palm":
				var L1 := s * rng.randf_range(0.85, 1.05)
				pts = [base, base + outv * 0.1 * L1 + Vector3.UP * 0.6 * L1, base + outv * 0.45 * L1 + Vector3.UP * 0.95 * L1, base + outv * 0.85 * L1 + Vector3.UP * 0.8 * L1]
				rad = [Vector2(0.015, 0.015) * s, Vector2(0.02, 0.01) * s, Vector2(0.16, 0.012) * s, Vector2(0.02, 0.006) * s]
				cols = [Color(0.36, 0.42, 0.24), Color(0.3, 0.5, 0.26), Color(0.34, 0.58, 0.3), Color(0.42, 0.62, 0.32)]
			_:
				var L2 := s * rng.randf_range(0.7, 1.05) * (0.8 if ring == 0 else 1.0)
				var droop := 0.35 if ring == 0 else 0.65
				pts = [base, base + outv * 0.15 * L2 + Vector3.UP * 0.4 * L2, base + outv * (0.3 + droop * 0.3) * L2 + Vector3.UP * 0.62 * L2,
					base + outv * (0.45 + droop * 0.55) * L2 + Vector3.UP * (0.62 - droop * 0.35) * L2]
				rad = [Vector2(0.02, 0.01) * s, Vector2(0.07, 0.012) * s, Vector2(0.075, 0.01) * s, Vector2(0.008, 0.004) * s]
				cols = [Color(0.22, 0.38, 0.2), Color(0.3, 0.5, 0.26), Color(0.36, 0.58, 0.3), Color(0.44, 0.64, 0.34)]
		# yaprak düz: kalınlık yönü (up) yaprağın dışa bakan yüzü — yan yarıçap genişlik olur
		_lf().tube(mb, pts, rad, cols, 7, 3, true, true, Callable(), outv)


## Saksı bitkisi (her odada aynı çağrı): çömlek + yaprak demeti
func plant(x: float, d: float, kind := "fern", s := 1.0) -> void:
	var r := 0.22 * s
	var h := 0.42 * s
	pot(x, 0.0, d, r, h, [Color(0.6, 0.36, 0.24), Color(0.42, 0.46, 0.52), Color(0.72, 0.68, 0.6)][absi(int(x * 7.0 + d * 13.0)) % 3])
	foliage(x, h * 0.9, d, (0.9 if kind == "fern" else 0.8) * s, kind)


## Yer minderi (zabuton): yuvarlak kenarlı, ortası kabarık yastık + ortada düğme
func cushion(x: float, d: float, col := Color(0.55, 0.2, 0.22)) -> void:
	LazyFx.g("Furni").zabuton(mb, fxf(x, 0.0, d, 0.0), col)   # kare yer minderi

func stool(x: float, d: float, col := Color(0.7, 0.18, 0.15)) -> void:
	var metal := Color(0.25, 0.25, 0.27)
	_lf().blob(mb, L(x, 0.455, d), Vector3.UP, 0.09, [0.19, 0.21, 0.205, 0.17], [col.darkened(0.15), col, col.lightened(0.05), col.lightened(0.1)], 16)
	for k in 3:
		var a := TAU * k / 3.0
		var top := L(x + cos(a) * 0.1, 0.41, d + sin(a) * 0.1)
		var bot := L(x + cos(a) * 0.17, 0.0, d + sin(a) * 0.17)
		_lf().limb(mb, top, bot, 0.025, 0.018, metal, 8, 1.05)
	_lf().tube(mb, [L(x + 0.135, 0.16, d), L(x, 0.16, d + 0.135), L(x - 0.135, 0.16, d), L(x, 0.16, d - 0.135), L(x + 0.135, 0.16, d)], [0.012, 0.012, 0.012, 0.012, 0.012], metal, 6, 4, false, false)
	seat(x, 0.25, d, 0.36, 0.5, 0.36)   # oturak katmanı: oturanı itmez


## Bank: yuvarlak kenarlı üç oturak çıtası + tornalanmış ayaklar + (back != 0) arkada dikmeli, kavisli iki arkalık çıtası.
## along_x: bank x boyunca uzanır; back: arkalığın derinlik yönü (-1 kapı tarafı, +1 iç taraf). Oturak katıdır (oturan oturur).
func bench(x: float, d: float, w: float, along_x := true, back := 0.0) -> void:
	var c := Color(0.45, 0.3, 0.18)
	var ax := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)   # yerel (x, d) uzunluk ekseni
	var ac := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)   # yerel çapraz eksen
	var at := func(u: float, y: float, v: float) -> Vector3: return L(x + ax.x * u + ac.x * v, y, d + ax.z * u + ac.z * v)
	for k in 3:
		var v := -0.14 + k * 0.14
		_lf().tube(mb, [at.call(-w * 0.5, 0.45, v), at.call(0.0, 0.452, v), at.call(w * 0.5, 0.45, v)], [Vector2(0.06, 0.022), Vector2(0.062, 0.024), Vector2(0.06, 0.022)],
			[c, c.lightened(0.06), c], 8, 3, true, true, Callable(), Vector3.UP)
	for su in [-1.0, 1.0]:
		var u: float = su * (w * 0.5 - 0.14)
		for sv in [-1.0, 1.0]:
			_lf().limb(mb, at.call(u, 0.43, sv * 0.14), at.call(u + su * 0.02, 0.0, sv * 0.16), 0.032, 0.026, c.darkened(0.2), 8, 1.04)
		_lf().tube(mb, [at.call(u, 0.12, -0.16), at.call(u, 0.12, 0.16)], [0.016, 0.016], c.darkened(0.25), 6, 2)   # ayak bağı
		if back != 0.0:   # arkalık dikmesi: oturağın arkasından yukarı, hafif geriye
			_lf().tube(mb, [at.call(u, 0.43, back * 0.2), at.call(u, 0.75, back * 0.24), at.call(u, 1.02, back * 0.3)], [0.03, 0.028, 0.026], c.darkened(0.15), 8, 3)
	if back != 0.0:
		for yy in [0.68, 0.92]:
			var vb: float = back * (0.235 + (yy - 0.68) * 0.25)
			_lf().tube(mb, [at.call(-w * 0.5 + 0.05, yy, vb), at.call(0.0, yy, vb + back * 0.03), at.call(w * 0.5 - 0.05, yy, vb)], [Vector2(0.055, 0.02), Vector2(0.06, 0.022), Vector2(0.055, 0.02)],
				c.lightened(0.04), 8, 4, true, true, Callable(), (ac * back).normalized() if not along_x else Vector3(0, 0, -back))
	if along_x:
		solid(x, 0.22, d, w, 0.46, 0.42)
	else:
		solid(x, 0.22, d, 0.42, 0.46, w)


## Makam koltuğu: kabarık döşemeli oturak, hafif geriye yatık kavisli yüksek arkalık (çerçeve + döşeme), kıvrık kolçaklar,
## tornalanmış ayaklar. sd: oturak merkezi derinliği, y0: oturak üstü, bh: arkalık boyu, wd: genişlik. Oturak katı (Kage oturur).
func kage_chair(sd: float, y0: float, frame: Color, pad: Color, bh := 1.4, wd := 1.0) -> void:
	var fwd := Vector3(0, 0, 1)   # dünya +z = kapıya doğru (L derinliği eksiler)
	var sy := y0 - 0.07
	# oturak: çerçeve + kabarık minder
	_lf().blob(mb, L(0, sy - 0.02, sd), Vector3.RIGHT, wd, [Vector2(0.38, 0.05), Vector2(0.44, 0.06), Vector2(0.45, 0.06), Vector2(0.44, 0.06), Vector2(0.38, 0.05)], frame, 14)
	_lf().blob(mb, L(0, sy + 0.05, sd - 0.03), Vector3.RIGHT, wd - 0.12, [Vector2(0.3, 0.04), Vector2(0.38, 0.07), Vector2(0.4, 0.075), Vector2(0.38, 0.07), Vector2(0.3, 0.04)],
		[pad.darkened(0.1), pad, pad.lightened(0.08), pad, pad.darkened(0.1)], 14)
	# arkalık: oturağın arkasından yükselen, hafif geriye yatık ve üstte kavisli çerçeve; önünde döşeme
	var bz := sd + 0.4
	_lf().tube(mb, [L(0, sy, bz), L(0, sy + bh * 0.5, bz + 0.06), L(0, sy + bh, bz + 0.12)], [Vector2(wd * 0.5, 0.07), Vector2(wd * 0.52, 0.08), Vector2(wd * 0.44, 0.07)],
		[frame, frame.lightened(0.05), frame], 14, 4, true, true, Callable(), fwd)
	_lf().tube(mb, [L(0, sy + 0.12, bz - 0.07), L(0, sy + bh * 0.5, bz - 0.02), L(0, sy + bh - 0.12, bz + 0.04)], [Vector2(wd * 0.4, 0.05), Vector2(wd * 0.43, 0.065), Vector2(wd * 0.36, 0.05)],
		[pad.darkened(0.05), pad.lightened(0.06), pad], 14, 4, true, true, Callable(), fwd)
	# kolçaklar: arkalıktan öne uzanıp önde aşağı kıvrılan
	for sx in [-1.0, 1.0]:
		var ax0: float = sx * (wd * 0.5 + 0.04)
		_lf().tube(mb, [L(ax0, sy + 0.32, bz - 0.05), L(ax0, sy + 0.34, sd - 0.05), L(ax0, sy + 0.3, sd - 0.36), L(ax0, sy + 0.02, sd - 0.4)],
			[Vector2(0.05, 0.035), Vector2(0.055, 0.04), Vector2(0.045, 0.04), Vector2(0.04, 0.04)], frame.darkened(0.08), 10, 4)
		for sz in [-0.34, 0.34]:   # ayaklar
			_lf().limb(mb, L(sx * (wd * 0.5 - 0.06), sy - 0.06, sd + sz), L(sx * (wd * 0.5 - 0.03), 0.0, sd + sz * 1.08), 0.04, 0.03, frame.darkened(0.25), 8, 1.06)
	solid(0, (sy + 0.05) * 0.5, sd, wd, sy + 0.05, 0.86)


## ------------------------------------------------------------------ yapı parçaları (2026-12-02: merdiven / korkuluk / sandalye /
## kanepe / masa / kapı kasası). Yerel (x, y, d): d kapıdan içeri; dünya yönü wv(vx, vd) = Vector3(vx, 0, -vd).
## Kişi / eşya yönü (yaw derece): 0 = kapıya (-d) bakar, 90 = +x, 180 = +d, -90 = -x  ->  ileri = (sin yaw, -cos yaw)
static func wv(vx: float, vd: float) -> Vector3:
	return Vector3(vx, 0.0, -vd)


static func fwd2(yaw: float) -> Vector2:
	var a := deg_to_rad(yaw)
	return Vector2(sin(a), -cos(a))


## Düz merdiven kolu: d0 (alt, y0) -> d1 (üst, y1), x merkez, w genişlik. Basamak tahtası (burunlu) + basamak yüzü + iki yan kiriş +
## eğik alt yüz (altı açık, blok değil) + rails içindeki yanlarda (-1 sol, +1 sağ) tek tek dikmeler, başta ve sonda baba dikme,
## kavisli küpeşte (Loft). Yürünür (ramp_col).
func staircase(x: float, d0: float, y0: float, d1: float, y1: float, w: float, wood: Color, rails := [-1.0, 1.0]) -> void:
	var dir := 1.0 if d1 > d0 else -1.0
	var run := absf(d1 - d0)
	var rise := y1 - y0
	var n := maxi(3, roundi(rise / 0.19))
	var rh := rise / n
	var rd := run / n
	var tread := wood.lightened(0.08)
	for k in n:
		var dk := d0 + dir * (rd * (k + 0.5))
		var yk := y0 + rh * (k + 1)
		bx(x, yk - 0.03, dk + dir * 0.02, w, 0.06, rd + 0.05, tread)                       # basamak tahtası (burunlu)
		bx(x, yk - rh * 0.5 - 0.03, dk - dir * (rd * 0.5 - 0.015), w - 0.04, rh - 0.05, 0.03, wood.darkened(0.12))   # basamak yüzü
	var hyp := sqrt(run * run + rise * rise)
	var ang := rad_to_deg(atan2(rise, run)) * dir
	var dm := (d0 + d1) * 0.5
	var ym := (y0 + y1) * 0.5
	for sx in [-1.0, 1.0]:   # yan kirişler (basamakları taşır)
		bx(x + sx * (w * 0.5 + 0.04), ym - 0.02, dm, 0.08, 0.34, hyp + 0.2, wood.darkened(0.18), false, Vector3(ang, 0, 0))
	bx(x, ym - 0.24, dm, w, 0.04, hyp, wood.darkened(0.25), false, Vector3(ang, 0, 0))   # eğik alt yüz
	ramp_col(x, minf(d0, d1), y0 if d0 < d1 else y1, maxf(d0, d1), y1 if d0 < d1 else y0, w)
	for sx in rails:
		var rx: float = x + float(sx) * (w * 0.5 - 0.06)
		# 2026-12-03 (oyuncu görüntüsü: tırabzan gövdenin içinden geçiyor): tırabzan çizgisinde eğik ince duvar çarpışması
		var ra: Vector3 = Vector3(rx, y0 + 0.55, d0)
		var re: Vector3 = Vector3(rx, y1 + 0.55, d1)
		col_box(rx, (ra.y + re.y) * 0.5, (d0 + d1) * 0.5, 0.1, 1.1, hyp, Vector3(ang, 0, 0))
		var top := []
		for k in n + 1:
			var dk := d0 + dir * rd * k
			var yk := y0 + rh * k
			if k % 2 == 0 or k == n:
				_lf().limb(mb, L(rx, yk, dk), L(rx, yk + 0.9, dk), 0.022, 0.02, wood.darkened(0.3), 6, 1.0)
			top.append(L(rx, yk + 0.92, dk))
		for e in [0, n]:   # baba dikmeler
			var de: float = d0 + dir * rd * e
			var ye: float = y0 + rh * e
			_lf().tube(mb, [L(rx, ye, de), L(rx, ye + 1.05, de)], [Vector2(0.06, 0.06), Vector2(0.055, 0.055)], wood.darkened(0.2), 8, 2)
			sp(rx, ye + 1.1, de, Vector3(0.1, 0.08, 0.1), wood.darkened(0.1), 8)
		_lf().tube(mb, top, top.map(func(_p): return Vector2(0.04, 0.03)), wood.lightened(0.02), 8, 2, true, true)   # küpeşte


## Korkuluk: yerel noktalar (Vector2 x, d) boyunca, y zemininde; dikmeler ~0.22 m, üstte küpeşte, altta alt kuşak. Katı (geçilmez).
func railing(pts: Array, y: float, col: Color, h := 1.0) -> void:
	var top := []
	for i in pts.size():
		top.append(L((pts[i] as Vector2).x, y + h, (pts[i] as Vector2).y))
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ln := a.distance_to(b)
		var m := maxi(1, int(ln / 0.22))
		for k in m:
			var p := a.lerp(b, float(k) / m)
			_lf().limb(mb, L(p.x, y + 0.08, p.y), L(p.x, y + h, p.y), 0.018, 0.016, col.darkened(0.1), 6, 1.0)
		var c := (a + b) * 0.5
		solid(c.x, y + h * 0.5, c.y, maxf(absf(b.x - a.x), 0.12), h, maxf(absf(b.y - a.y), 0.12))
	for i in [0, pts.size() - 1]:
		var p0: Vector2 = pts[i]
		_lf().tube(mb, [L(p0.x, y, p0.y), L(p0.x, y + h + 0.08, p0.y)], [0.05, 0.045], col.darkened(0.15), 8, 2)
	_lf().tube(mb, top, top.map(func(_p): return Vector2(0.045, 0.032)), col, 8, 2, true, true)
	var bot := []
	for p in pts:
		bot.append(L((p as Vector2).x, y + 0.08, (p as Vector2).y))
	_lf().tube(mb, bot, bot.map(func(_p): return Vector2(0.03, 0.025)), col.darkened(0.2), 6, 2, true, true)


## Sandalye: oturak minderi, dört tornalanmış ayak, arkada kavisli iki dikme + yaslanma tahtası. yaw: oturanın baktığı yön. Oturak katı.
func chair(x: float, d: float, yaw: float, frame: Color, pad: Color, y := 0.0) -> void:
	var f := fwd2(yaw)
	var r := Vector2(-f.y, f.x)   # sağ yan
	var at := func(u: float, h: float, v: float) -> Vector3: return L(x + r.x * u + f.x * v, y + h, d + r.y * u + f.y * v)
	_lf().blob(mb, at.call(0.0, 0.44, 0.0), wv(r.x, r.y), 0.46, [Vector2(0.18, 0.03), Vector2(0.22, 0.04), Vector2(0.23, 0.045), Vector2(0.22, 0.04), Vector2(0.18, 0.03)],
		[pad.darkened(0.08), pad, pad.lightened(0.06), pad, pad.darkened(0.08)], 12)
	for su in [-1.0, 1.0]:
		for sv in [-1.0, 1.0]:
			_lf().limb(mb, at.call(su * 0.19, 0.41, sv * 0.19), at.call(su * 0.21, 0.0, sv * 0.21), 0.024, 0.018, frame, 6, 1.05)
		_lf().tube(mb, [at.call(su * 0.19, 0.42, -0.2), at.call(su * 0.19, 0.7, -0.23), at.call(su * 0.18, 0.98, -0.27)], [0.024, 0.022, 0.02], frame, 6, 3)
	_lf().tube(mb, [at.call(-0.2, 0.82, -0.25), at.call(0.0, 0.84, -0.27), at.call(0.2, 0.82, -0.25)], [Vector2(0.09, 0.018), Vector2(0.1, 0.02), Vector2(0.09, 0.018)],
		frame.lightened(0.05), 8, 3, true, true, Callable(), wv(f.x, f.y))
	seat(x, y + 0.22, d, 0.44, 0.46, 0.44)   # oturak katmanı: oturanı itmez


## Kanepe: yere yakın kaide, kabarık oturak minderleri, arkada yuvarlak yaslanma, iki yanda rulo kolçak. yaw: oturanın baktığı yön.
func sofa(x: float, d: float, yaw: float, w: float, col: Color, y := 0.0) -> void:
	var f := fwd2(yaw)
	var r := Vector2(-f.y, f.x)
	var at := func(u: float, h: float, v: float) -> Vector3: return L(x + r.x * u + f.x * v, y + h, d + r.y * u + f.y * v)
	var axis := wv(r.x, r.y)
	_lf().blob(mb, at.call(0.0, 0.2, 0.0), axis, w, [Vector2(0.4, 0.14), Vector2(0.44, 0.17), Vector2(0.45, 0.18), Vector2(0.44, 0.17), Vector2(0.4, 0.14)], col.darkened(0.2), 12)
	var nc := maxi(2, roundi(w / 0.75))
	for k in nc:
		var u := -w * 0.5 + (k + 0.5) * w / nc
		_lf().blob(mb, at.call(u, 0.41, 0.05), axis, w / nc - 0.04, [Vector2(0.3, 0.05), Vector2(0.36, 0.08), Vector2(0.37, 0.085), Vector2(0.36, 0.08), Vector2(0.3, 0.05)],
			[col.darkened(0.05), col, col.lightened(0.07), col, col.darkened(0.05)], 12)
		_lf().blob(mb, at.call(u, 0.68, -0.3), axis, w / nc - 0.05, [Vector2(0.1, 0.18), Vector2(0.13, 0.24), Vector2(0.14, 0.25), Vector2(0.13, 0.24), Vector2(0.1, 0.18)],
			[col.darkened(0.08), col, col.lightened(0.05), col, col.darkened(0.08)], 12)
	for su in [-1.0, 1.0]:   # rulo kolçaklar
		_lf().blob(mb, at.call(su * (w * 0.5 + 0.05), 0.48, -0.02), wv(f.x, f.y), 0.86, [0.09, 0.12, 0.13, 0.13, 0.12, 0.1], col.darkened(0.12), 12)
	var ax_x := absf(r.x) > 0.5
	solid(x - f.x * 0.06, y + 0.24, d - f.y * 0.06, (w + 0.2) if ax_x else 0.9, 0.48, 0.9 if ax_x else (w + 0.2))


## Çalışma masası: yuvarlatılmış kenarlı üst tabla, bir yanda çekmeceli dolap (kulplu üç çekmece), öbür yanda iki ayak, arkada etek.
## along_x: masanın uzun kenarı x boyunca; back: eteğin olduğu taraf (oturan karşı tarafta, ±1 d ya da x).
func desk(x: float, d: float, w: float, dd: float, col: Color, along_x := true, y := 0.0) -> void:
	var sw := w if along_x else dd
	var sd := dd if along_x else w
	_lf().blob(mb, L(x, y + 0.76, d), wv(1, 0) if along_x else wv(0, 1), w, [Vector2(dd * 0.47, 0.025), Vector2(dd * 0.5, 0.03), Vector2(dd * 0.5, 0.03), Vector2(dd * 0.47, 0.025)],
		col.lightened(0.08), 10)
	var px := x - sw * 0.5 + 0.25 if along_x else x
	var pd := d if along_x else d - sd * 0.5 + 0.25
	bx(px, y + 0.37, pd, 0.45 if along_x else dd - 0.1, 0.72, dd - 0.1 if along_x else 0.45, col, true)
	for q in 3:
		var dy := y + 0.15 + q * 0.22
		if along_x:
			bx(px, dy, d - dd * 0.5 + 0.045, 0.4, 0.18, 0.02, col.lightened(0.05))
			sp(px, dy, d - dd * 0.5 + 0.03, Vector3(0.06, 0.025, 0.025), Color(0.75, 0.62, 0.3), 6)
		else:
			bx(x - dd * 0.5 + 0.045, dy, pd, 0.02, 0.18, 0.4, col.lightened(0.05))
			sp(x - dd * 0.5 + 0.03, dy, pd, Vector3(0.025, 0.025, 0.06), Color(0.75, 0.62, 0.3), 6)
	for sv in [-1.0, 1.0]:
		var lx: float = x + sw * 0.5 - 0.06 if along_x else x + sv * (dd * 0.5 - 0.06)
		var ld: float = d + sv * (dd * 0.5 - 0.06) if along_x else d + sd * 0.5 - 0.06
		_lf().limb(mb, L(lx, y + 0.74, ld), L(lx, y, ld), 0.03, 0.025, col.darkened(0.15), 6, 1.04)
	solid(x, y + 0.38, d, sw, 0.76, sd)


## Kapı kasası + açık sürgü kanat: duvar düzleminde (along_x: duvar x boyunca uzanır, kapı x merkezli; değilse duvar d boyunca).
## Kasa: iki pervaz + üst lento + eşik; kanat açıklığın bir yanına çekilmiş (shoji ya da ahşap).
func door_frame(x: float, d: float, along_x: bool, w: float, h: float, y: float, frame: Color, panel: Color, shoji := false) -> void:
	var t := 0.24
	for s in [-1.0, 1.0]:
		if along_x:
			bx(x + s * (w * 0.5 + 0.06), y + h * 0.5, d, 0.12, h, t, frame)
		else:
			bx(x, y + h * 0.5, d + s * (w * 0.5 + 0.06), t, h, 0.12, frame)
	if along_x:
		bx(x, y + h + 0.08, d, w + 0.36, 0.16, t, frame)
		bx(x, y + 0.01, d, w, 0.02, t, frame.darkened(0.2))
		bx(x - w * 0.75 - 0.14, y + h * 0.5, d + 0.17, w * 0.5, h - 0.05, 0.04, panel)   # açık kanat: boşluğun ve kasanın dışında, duvara yaslı (2026-12-03 kasaya gömülüyordu)
		if shoji:
			for k in 4:
				bx(x - w * 0.75 - 0.14, y + 0.4 + k * (h - 0.6) / 3.0, d + 0.195, w * 0.5, 0.03, 0.01, frame)
	else:
		bx(x, y + h + 0.08, d, t, 0.16, w + 0.36, frame)
		bx(x, y + 0.01, d, t, 0.02, w, frame.darkened(0.2))
		bx(x + 0.17, y + h * 0.5, d - w * 0.75 - 0.14, 0.04, h - 0.05, w * 0.5, panel)
		if shoji:
			for k in 4:
				bx(x + 0.195, y + 0.4 + k * (h - 0.6) / 3.0, d - w * 0.75 - 0.14, 0.01, 0.03, w * 0.5, frame)


## Duvar tabelası: ahşap çerçeveli levha + yazı, duvara düz (yaw: levhanın baktığı yön, kişi yönüyle aynı tanım)
func wall_sign(x: float, y: float, d: float, yaw: float, text: String, board: Color, ink: Color, size := 0.18) -> void:
	var f := fwd2(yaw)
	var along_x := absf(f.y) > 0.5
	var wdt := maxf(0.5, text.length() * size * 1.1 + 0.2)
	if along_x:
		bx(x, y, d, wdt + 0.08, size + 0.2, 0.04, board.darkened(0.3))
		bx(x, y, d + f.y * 0.025, wdt, size + 0.12, 0.02, board)
	else:
		bx(x, y, d, 0.04, size + 0.2, wdt + 0.08, board.darkened(0.3))
		bx(x + f.x * 0.025, y, d, 0.02, size + 0.12, wdt, board)
	_kj(text, Vector3(x + f.x * 0.04, y, d + f.y * 0.04), size, ink, yaw)


# ------------------------------------------------------------------ odalar
func _build(kind: String, seed: int) -> void:
	_clear()
	rng.seed = hash(kind) + seed
	room = Node3D.new()
	room.name = "Ic_" + kind
	add_child(room)
	body = StaticBody3D.new()
	body.collision_layer = 1
	room.add_child(body)
	seat_body = StaticBody3D.new()
	seat_body.collision_layer = SEAT_LAYER
	room.add_child(seat_body)
	mb = MB.new()
	glow_mb = MB.new()
	_room_theme = {}
	office_seat = Vector3.INF
	office_stand = Vector3.INF
	office_door = Vector3.INF
	if kind in ["weapon_shop", "pharmacy", "tailor", "scrolls", "teahouse", "inn", "home_player", "home", "bbq"] and ROOM_THEME.has(_door_vid()):
		_room_theme = ROOM_THEME[_door_vid()]
	match kind:
		"gamble": LazyFx.g("GambleHouse").interior(self, _door_vid())
		"academy": _academy(String(door.get("vid", "konoha")))
		"hokage", "kage": _kage_office(String(door.get("vid", "konoha")))
		"konsey": _council(String(door.get("vid", "konoha")))
		"zirve": _summit_hall(String(door.get("vid", "konoha")))
		"weapon_shop": _big_weapon_shop(_door_vid()) if _door_vid() in ["suna", "kiri", "kumo", "iwa"] else (_kusa_weapon_shop() if _door_vid() == "kusa" else _weapon_shop())
		"pharmacy": _big_pharmacy(_door_vid()) if _door_vid() in ["suna", "kiri", "kumo", "iwa"] else (_kusa_pharmacy() if _door_vid() == "kusa" else _pharmacy())
		"tailor": _tailor()
		"scrolls": _scrolls()
		"contract_hall": _contract_hall(String(door.get("vid", "konoha")))
		"chunin_hall": _chunin_hall()
		"secret_hq": _secret_hq(String(door.get("vid", "konoha")))
		"bbq": _bbq()
		"hospital": _hospital_full(_door_vid()) if HOSP_THEME.has(_door_vid()) else _hospital()
		"home_player": _home(true)
		"teahouse": _big_teahouse(_door_vid()) if _door_vid() in ["suna", "kiri", "kumo", "iwa"] else (_kusa_teahouse() if _door_vid() == "kusa" else _teahouse())
		"inn": _big_inn(_door_vid()) if _door_vid() in ["suna", "kiri", "kumo", "iwa"] else (_kusa_inn() if _door_vid() == "kusa" else _inn())
		"summit": _summit()
		"naka_shrine": _naka_shrine()
		"rogue_hideout": _rogue_hideout()
		"akatsuki_cave": AkatsukiCave.interior(self)
		"prison_cell": LazyFx.g("Capture").build_cell(self)
		"snake_lab": _snake_lab()
		"hozuki_keep": _hozuki_keep()
		"creator": _creator_room(String(door.get("vid", "konoha")))
		"lair_cave": _lair(false)
		"lair_lab": _lair(true)
		_: _home(false)
	var mi = MeshInstance3D.new()
	var _kb := Time.get_ticks_usec()  # KTPROF
	mi.mesh = mb.build(LazyFx.g("Props").toon())
	if OS.has_environment("KTIME"): print("KTP mesh build %.0f ms, %d kose" % [(Time.get_ticks_usec() - _kb) / 1000.0, mb.verts.size()])  # KTPROF
	room.add_child(mi)
	if not glow_mb.verts.is_empty():
		var gm = MeshInstance3D.new()
		gm.mesh = glow_mb.build()
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		gm.material_override = m
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(gm)


## Akademi sınıfları: her köyün kendi teması — duvar/zemin/vurgu renkleri, tahtadaki köy kanjisi ve sancak,
## köye özgü dekor (Konoha: yapraklar ve bitkiler; Suna: kum rengi kemerler, toprak çömlekler; Kiri: su havuzu, mavi fenerler;
## Kumo: beyaz duvar, yıldırım levhaları, ağırlıklar; Iwa: taş sütunlar, kaya duvar, kristal) ve kendi hocaları.
const ACADEMY := {
	"konoha": {"wall": Color(0.92, 0.86, 0.7), "floor": Color(0.62, 0.44, 0.28), "acc": Color(0.72, 0.16, 0.13), "kanji": "火", "board": Color(0.16, 0.26, 0.2),
		"lines": ["Mühürleri ezberlemeden jutsu olmaz!", "Bugün Kawarimi'yi tekrar edeceğiz.", "Ateşin İradesi'ni unutma."]},
	"suna": {"wall": Color(0.9, 0.78, 0.58), "floor": Color(0.7, 0.55, 0.36), "acc": Color(0.16, 0.45, 0.38), "kanji": "風", "board": Color(0.3, 0.24, 0.18),
		"lines": ["Çölde su ve chakra aynı şeydir: israf etme!", "Kum fırtınasında bile mühürlerin şaşmamalı.", "Rüzgâr gibi hızlı ol, kaya gibi sabırlı."]},
	"kiri": {"wall": Color(0.8, 0.85, 0.88), "floor": Color(0.36, 0.42, 0.46), "acc": Color(0.18, 0.38, 0.72), "kanji": "水", "board": Color(0.14, 0.2, 0.26),
		"lines": ["Sis gözünü kör eder; duyuların keskin olsun.", "Kanlı Sis günleri geride kaldı. Burada birbirimizi koruruz.", "Su, en sert taşı bile deler."]},
	"kumo": {"wall": Color(0.95, 0.95, 0.93), "floor": Color(0.5, 0.5, 0.54), "acc": Color(0.92, 0.74, 0.14), "kanji": "雷", "board": Color(0.12, 0.14, 0.18),
		"lines": ["Önce beden! Yüz şınav, sonra mühürler!", "Yıldırım tereddüt etmez — sen de etme.", "Disiplin, gücün yarısıdır."]},
	"ame": {"wall": Color(0.62, 0.64, 0.66), "floor": Color(0.32, 0.33, 0.35), "acc": Color(0.3, 0.36, 0.5), "kanji": "雨", "board": Color(0.14, 0.16, 0.18),
		"lines": ["Bu köy savaşların ortasında kaldı; ayakta kalan hayatta kalır.", "Yağmur dinmez; siz de durmayacaksınız.", "Dışarıdan gelene güvenme. Önce gözle, sonra konuş."]},
	"tani": {"wall": Color(0.74, 0.6, 0.44), "floor": Color(0.46, 0.36, 0.26), "acc": Color(0.6, 0.36, 0.16), "kanji": "谷", "board": Color(0.18, 0.15, 0.12),
		"lines": ["Vadi seni saklar ama sesini taşır. Sessiz yürü.", "Nehir hep aşağı akar; düşmanı da aşağıda bekle.", "Bu köy ateşkese güvenmez. Siz de güvenmeyin."]},
	"shimo": {"wall": Color(0.56, 0.58, 0.6), "floor": Color(0.3, 0.26, 0.22), "acc": Color(0.3, 0.42, 0.56), "kanji": "霜", "board": Color(0.12, 0.14, 0.18),
		"lines": ["Kırağı sessiz gelir; iyi bir ninja da öyle.", "Soğukta en önce parmaklar ölür. Mühürlerini sıcak tut.", "Söz verirken düşün: Shimo verdiği sözü unutmaz, bozulan sözü de."]},
	"yu": {"wall": Color(0.9, 0.86, 0.76), "floor": Color(0.55, 0.42, 0.28), "acc": Color(0.16, 0.22, 0.4), "kanji": "湯", "board": Color(0.14, 0.18, 0.16),
		"lines": ["Bu köy savaşı unuttu; ama ninja olmayı unutmadı. Yolları biz koruyoruz.", "Gücü kavga etmek için değil, kavgayı önlemek için öğreneceksiniz.", "Zor konudan kaçmak barış değildir. Bunu unutmayın."]},
	"oto": {"wall": Color(0.56, 0.55, 0.54), "floor": Color(0.3, 0.29, 0.3), "acc": Color(0.4, 0.28, 0.52), "kanji": "音", "board": Color(0.12, 0.12, 0.14),
		"lines": ["Burada kimse sana neye inanacağını söylemez; ne olabileceğini sen bulursun.", "Ses görünmez ama kemiği titretir. Tekniğin de öyle olmalı.", "Her yeteneğin bir bedeli var; bedeli ödemeyi bilen güçlenir."]},
	"taki": {"wall": Color(0.62, 0.46, 0.32), "floor": Color(0.4, 0.29, 0.19), "acc": Color(0.2, 0.5, 0.5), "kanji": "滝", "board": Color(0.14, 0.2, 0.18),
		"lines": ["Taki hiç işgal edilmedi; çünkü bizi bulamadılar. Gizlenmek de bir güçtür.", "Şelale sabrı öğretir: damla damla, taşı deler.", "Kahraman Suyu'nu kimse içmeyecek. Güç, bedelini her zaman alır."]},
	"kusa": {"wall": Color(0.82, 0.8, 0.72), "floor": Color(0.5, 0.42, 0.32), "acc": Color(0.3, 0.48, 0.26), "kanji": "草", "board": Color(0.16, 0.22, 0.17),
		"lines": ["Kusa küçük bir köy; o yüzden her birinizin ağırlığı büyük.", "Çimen eğilir ama kırılmaz. Sen de öyle ol.", "Büyük köyleri izleriz, onları okuruz; kimse bizi okuyamaz."]},
	"iwa": {"wall": Color(0.7, 0.6, 0.48), "floor": Color(0.42, 0.33, 0.26), "acc": Color(0.58, 0.22, 0.15), "kanji": "土", "board": Color(0.2, 0.17, 0.15),
		"lines": ["Taş sabırlıdır; sen de sabırlı ol.", "Sağlam temel, sağlam ninja.", "Dağ eğilmez — Iwa da eğilmez."]},
}


func _academy(vid := "konoha") -> void:
	var th: Dictionary = ACADEMY.get(vid, ACADEMY["konoha"])
	var W = 16.0; var D = 18.0; var H = 4.6   # 2026-12-02: kanondaki geniş, basamaklı sınıf (Naruto 1. bölüm: arkaya yükselen sıralar)
	var acc: Color = th["acc"]
	shell(W, D, H, th["wall"], th["floor"])
	var wood = Color(0.5, 0.35, 0.2) if vid != "kumo" else Color(0.42, 0.42, 0.46)
	# giriş: ayakkabılık + duyuru panosu
	shelf(-W * 0.5 + 0.35, 1.6, 1.6, 1.0, 1.0, [Color(0.3, 0.25, 0.2), Color(0.2, 0.2, 0.3), Color(0.45, 0.3, 0.2)], 0.4)
	bx(W * 0.5 - 0.05, 1.7, 2.0, 0.04, 1.0, 1.6, Color(0.55, 0.42, 0.28))
	for k in 5:
		bx(W * 0.5 - 0.08, 1.5 + (k % 2) * 0.35, 1.5 + k * 0.25, 0.02, 0.26, 0.2, [Color(1, 1, 0.9), Color(0.95, 0.85, 0.7), Color(0.9, 0.95, 1)][k % 3])
	# kara tahta: köy kanjisi + tebeşir mühür çizimleri; üstünde köy sancağı
	bx(0, 1.75, D - 0.05, 6.2, 1.6, 0.06, th["board"])
	bx(0, 0.9, D - 0.09, 6.4, 0.06, 0.12, wood)
	_kj(String(th["kanji"]), L(0, 1.8, D - 0.1), 0.9, Color(0.93, 0.93, 0.9))
	for k in 4:
		var x = -2.4 + k * 1.6 + (0.8 if k >= 2 else 0.0) - 0.4
		bx(x, 2.0, D - 0.1, 0.8, 0.04, 0.01, Color(0.92, 0.92, 0.9))
		bx(x, 1.6, D - 0.1, 0.45, 0.04, 0.01, Color(0.92, 0.92, 0.9))
	bx(0, 3.15, D - 0.06, 2.4, 0.9, 0.04, acc)
	bx(0, 0.5, D - 2.0, 1.8, 1.0, 0.7, wood.darkened(0.1), true)
	# BASAMAKLI SIRALAR (ref Naruto ep 1 Konoha sınıfı): tahtaya bakan, arkaya doğru 0.4 m yükselen 5 sıra; iki yan blok, ortada
	# basamaklı koridor (kapıdan öğretmen masasına yürünür: 2026-12-01 Discord'da giren oyuncu sıranın içinde kalıyordu). Sınıf
	# tahtaya doğru: tahta D tarafında, sıralar kapı tarafına (düşük d) yükselir.
	var rows := 5
	var step_h := 0.4
	for row in rows:
		var ry := float(rows - 1 - row) * step_h   # kapıya yakın sıra en yüksek
		var d = 3.2 + row * 2.1
		for col in 2:
			var x = -4.2 + col * 8.4
			if ry > 0.0:   # basamak platformu (yürünür)
				bx(x, ry * 0.5, d + 0.2, 6.4, ry, 2.1, wood.darkened(0.15), true)
				bx(x, ry - 0.01, d + 0.2 - 1.04, 6.4, 0.03, 0.04, wood.lightened(0.2))
			bx(x, ry + 0.75, d + 0.45, 6.0, 0.06, 0.5, wood.lightened(0.1))   # uzun sıra masası
			bx(x, ry + 0.38, d + 0.68, 6.0, 0.7, 0.05, wood)
			bx(x, ry + 0.42, d - 0.15, 6.0, 0.06, 0.38, wood.darkened(0.05))   # bank
			for q in 3:
				if rng.randf() < 0.7:
					var sxq: float = x - 2.0 + q * 2.0 + rng.randf_range(-0.3, 0.3)
					seat(sxq, ry + 0.42, d - 0.15, 0.6, 0.06, 0.38)   # bank oturağı: oturma düzeltmesi bankı bulur (yoksa çocuk boyu tabure kurup kalçayı bankın içine gömüyordu — 2026-12-06 Discord yasko.png)
					person("student", sxq, d - 0.15, 180.0, "", [], {"y": ry})
	# orta koridor zemin hizasında, düz (kapıdan tahtaya yürünür)
	# yan duvarlarda vurgu renginde kumaş şeritler
	for sx in [-1.0, 1.0]:
		for k in 3:
			bx(sx * (W * 0.5 - 0.06), 2.6, 4.0 + k * 4.0, 0.03, 1.4, 0.7, acc)
	# köye özgü dekor
	match vid:
		"konoha":
			plant(-W * 0.5 + 0.6, D - 0.7)
			plant(W * 0.5 - 0.6, D - 0.7)
			scroll(-4.6, 1.9, D - 0.05, 0.0, Color(0.95, 0.9, 0.8))
			scroll(4.6, 1.9, D - 0.05)
		"suna":
			for sx in [-1.0, 1.0]:   # kum rengi kemerler + toprak çömlekler
				for k in 2:
					var d = 5.0 + k * 6.0
					bx(sx * (W * 0.5 - 0.3), H * 0.5, d, 0.5, H, 0.5, Color(0.82, 0.68, 0.48), true)
					cy(sx * (W * 0.5 - 0.9), 0.4, d + 1.4, 0.6, 0.8, Color(0.7, 0.42, 0.26), 12)
					sp(sx * (W * 0.5 - 0.9), 0.85, d + 1.4, Vector3(0.45, 0.2, 0.45), Color(0.62, 0.36, 0.22))
			bx(0, 0.02, 7.0, 4.0, 0.02, 6.0, Color(0.72, 0.3, 0.2))   # halı
		"kiri":
			bx(-W * 0.5 + 1.4, 0.06, D - 2.2, 1.8, 0.1, 2.8, Color(0.3, 0.38, 0.45), true)   # su havuzu
			gl("box", -W * 0.5 + 1.4, 0.13, D - 2.2, Vector3(1.6, 0.02, 2.6), Color(0.35, 0.6, 0.85))
			for k in 3:
				paper_lantern(-4.0 + k * 4.0, H - 0.7, 3.0, Color(0.6, 0.8, 1.0))
		"kumo":
			for k in 2:   # yıldırım levhaları + ağırlıklar
				bx(-4.6 + k * 9.2, 2.2, D - 0.06, 1.2, 1.2, 0.04, Color(0.12, 0.12, 0.14))
				_kj("雷", L(-4.6 + k * 9.2, 2.2, D - 0.1), 0.8, acc)
			for k in 4:
				cy(W * 0.5 - 1.0, 0.15, 3.0 + k * 0.8, 0.3, 0.3, Color(0.25, 0.25, 0.28), 12, Vector3(0, 0, 90))
		"iwa":
			for sx in [-1.0, 1.0]:   # taş sütunlar + kristal
				for k in 2:
					cy(sx * (W * 0.5 - 0.6), H * 0.5, 5.0 + k * 6.0, 0.7, H, Color(0.5, 0.44, 0.38), 8)
			gl("box", W * 0.5 - 1.2, 1.0, D - 1.0, Vector3(0.4, 1.2, 0.4), Color(0.75, 0.55, 0.95), Vector3(0, 30, 10))
			bx(0, 0.02, 7.0, 4.0, 0.02, 6.0, Color(0.48, 0.3, 0.22))
	lamp(0, H - 0.5, 4.0, Color(1.0, 0.92, 0.8), 1.4, 11.0)
	lamp(0, H - 0.5, 11.0, Color(1.0, 0.92, 0.8), 1.4, 11.0)
	var hi: Dictionary = Progress.HOME_VILLAGES.get(vid, Progress.HOME_VILLAGES["konoha"])
	# hocalar sabit (2026-12-01 Discord: ikisi birbirinin ve duvarın içinden geçerek dolaşıyordu): ana hoca masanın arkasında oturur,
	# yardımcı hoca masanın yanında ayakta durur
	person("sitter", 0, D - 1.2, 0.0, String(hi["s1"]), th["lines"])
	act(0, D - 2.9, 2.2, "academy", "[F] Akademi hocasıyla konuş")
	act(2.3, D - 2.8, 1.8, "trainer", "[F] Yardımcı hoca: temel teknikler", {"kinds": ["academy", "taijutsu", "genjutsu"], "title": "Akademi Yardımcı Hocası"})
	person("teacher", 2.3, D - 1.7, 0.0, "Yardımcı Hoca", ["Temel teknikleri öğrenmeden ileri gidemezsin.", "Kawarimi, Henge, Bunshin: üç temel!"], {"stay": true})


## Köy temaları: [duvar, zemin, vurgu, kanji, gök (pencere), çatı silueti]
const OFFICE := {
	"konoha": [Color(0.95, 0.9, 0.78), Color(0.55, 0.38, 0.24), Color(0.72, 0.16, 0.13), "火", Color(0.55, 0.8, 1.0), Color(0.36, 0.5, 0.36)],
	"suna": [Color(0.9, 0.8, 0.62), Color(0.66, 0.5, 0.34), Color(0.16, 0.45, 0.38), "風", Color(0.98, 0.84, 0.6), Color(0.72, 0.58, 0.42)],
	"kiri": [Color(0.82, 0.86, 0.88), Color(0.36, 0.4, 0.44), Color(0.18, 0.38, 0.72), "水", Color(0.72, 0.82, 0.9), Color(0.42, 0.5, 0.56)],
	"kumo": [Color(0.95, 0.95, 0.93), Color(0.48, 0.48, 0.52), Color(0.92, 0.74, 0.14), "雷", Color(0.62, 0.78, 0.98), Color(0.5, 0.52, 0.58)],
	"iwa": [Color(0.72, 0.62, 0.5), Color(0.42, 0.32, 0.25), Color(0.58, 0.22, 0.15), "土", Color(0.95, 0.75, 0.55), Color(0.48, 0.38, 0.3)],
	"kusa": [Color(0.82, 0.8, 0.72), Color(0.46, 0.36, 0.26), Color(0.3, 0.46, 0.26), "草", Color(0.8, 0.92, 0.7), Color(0.4, 0.46, 0.34)],
	"ame": [Color(0.5, 0.52, 0.56), Color(0.26, 0.27, 0.3), Color(0.3, 0.36, 0.5), "雨", Color(0.55, 0.6, 0.66), Color(0.26, 0.28, 0.32)],
	"taki": [Color(0.6, 0.44, 0.3), Color(0.38, 0.27, 0.18), Color(0.2, 0.5, 0.5), "滝", Color(0.7, 0.9, 0.82), Color(0.36, 0.3, 0.22)],
	"oto": [Color(0.5, 0.49, 0.48), Color(0.28, 0.27, 0.28), Color(0.4, 0.28, 0.52), "音", Color(0.7, 0.62, 0.8), Color(0.3, 0.28, 0.32)],
	"yu": [Color(0.9, 0.86, 0.76), Color(0.55, 0.42, 0.28), Color(0.16, 0.22, 0.4), "湯", Color(0.98, 0.9, 0.76), Color(0.5, 0.4, 0.3)],
	"shimo": [Color(0.56, 0.58, 0.6), Color(0.3, 0.26, 0.22), Color(0.3, 0.42, 0.56), "霜", Color(0.82, 0.9, 1.0), Color(0.3, 0.3, 0.32)],
	"tani": [Color(0.74, 0.6, 0.44), Color(0.46, 0.36, 0.26), Color(0.6, 0.36, 0.16), "谷", Color(1.0, 0.86, 0.62), Color(0.5, 0.38, 0.26)],
}
const KAGE_LINES := {
	"konoha": ["Ateşin İradesi bu köyün her taşında yaşar.", "Bir ninjanın değeri, koruduğu insanlarla ölçülür.", "Kayadaki yüzlere bak... onlar da senin gibi başladı."],
	"suna": ["Çöl acımasızdır; köyümüz onun içinde bir vaha.", "Rüzgâr yön değiştirir ama Suna eğilmez.", "Kum fırtınası çıkmadan görevini bitir."],
	"kiri": ["Sis, gerçeği saklar ama yok etmez.", "Kanlı Sis günleri geride kaldı. Artık köyü birlikte kuruyoruz.", "Suyun sabrını öğren; taşı bile deler."],
	"kumo": ["Bulutların üstünde güç, disiplinle kazanılır!", "Yıldırım tek seferde düşer — sen de öyle hareket et.", "Bu köyde zayıflığa yer yok, ama yoldaşa hep yer var."],
	"iwa": ["Taş sabırlıdır; sen de sabırlı ol.", "Dağ rüzgârla eğilmez, Iwa da baskıyla.", "Sağlam temel, sağlam ninja."],
	"ame": ["Bu köy üç büyük ülkenin savaş alanıydı. Artık kimseye kapımızı açmıyoruz.", "Yağmur dinmez. Biz de dinmeyiz.", "Burada herkes bir savaşın yetimi."],
	"tani": ["Kanyonun duvarları bizim surumuz; nehir yolumuz.", "Kagerō'yu yendik; büyük köyler bize hâlâ bu yüzden güvenmez. Bırak güvenmesinler.", "Vadide yankı yalan söylemez: kim gelirse duyarız."],
	"shimo": ["Ayaz Ülkesi büyük köylerin arasında kırağı gibidir: ince, ama her şeyin üstünde.", "Bir zamanlar Konoha ile masaya oturduk; masa kanla kalktı. O taşı bu yüzden onarmadık.", "Sisimiz sıradan sis değil; içinde nefesin bile donar."],
	"yu": ["Yugakure savaşı unuttu. Biz yolcuları korur, köyleri dolaşır, kimseye kılıç çekmeyiz — mecbur kalmadıkça.", "Bir zamanlar bir çocuğumuz bu barışa öfkelenip köyü kana buladı. O günden beri barışın da bir bedeli olduğunu biliyoruz.", "Sıcak su her yarayı iyileştirmez; ama çoğunu iyileştirir."],
	"oto": ["Büyük köyler bize köy demez; laboratuvar derler. Haklılar da, ama buradan çıkan ninjalar onları korkutuyor.", "Bilgi, savaştan daha uzun yaşar.", "Ses Ülkesi'nde her mağaranın bir sahibi, her sahibin bir sırrı vardır."],
	"taki": ["Dört ülkenin ortasındayız ve kimse bu köye giremedi. Bunu şelaleye ve sabrımıza borçluyuz.", "Bir lider köyünü korumak için önce kendi korkusunu yenmeli.", "Kahraman Suyu yüz yılda bir birikir; onu isteyen her el, köyün düşmanıdır."],
	"kusa": ["Küçük köy büyük köylerin arasında ancak gözünü açık tutarak yaşar.", "Hōzuki Kalesi'nin anahtarı bizde; bu bir yük, ayrıcalık değil.", "Çimen eğilir ama kökü yerinde kalır."],
}


static func kage_name(vid: String) -> String:
	return Kage.kage_name(vid)


## Kage ofisi: köy temalı geniş oda, büyük manzara penceresi, masa, eski Kage portreleri, ANBU muhafızlar, Kage'nin kendisi
func _kage_office(vid: String) -> void:
	if vid == "kusa":
		_kusa_council(vid)   # küçük köyün kendi meclis salonu (genel Kage ofisi kalıbı değil)
		return
	if vid == "ame":
		_ame_tower(vid)      # Ame Kulesi'nin makamı (Pain'in kulesi havası)
		return
	if vid == "taki":
		_taki_residence(vid)   # Taki lider evi: ahşap salon, kürsü, ihtiyarlar köşesi
		return
	if vid == "oto":
		_oto_lab(vid)          # Oto: ağacın altındaki yeraltı sığınağı (yılan heykeli, laboratuvar)
		return
	if vid == "yu":
		_yu_hall(vid)          # Yu: ryokan tarzı meclis salonu (tatami, tokonoma, iç kaplıca küveti)
		return
	if vid == "shimo":
		_shimo_hall(vid)       # Shimo: uzun ev meclisi (büyük taş ocak, kürkler, kırağılı pencereler)
		return
	if vid == "tani":
		_tani_hall(vid)        # Tani: kanyon duvarına oyulmuş meclis mağarası
		return
	match vid:   # büyük beş köyün kendi makamları: KULE (zemin hol + koridorlu kat + en üstte makam; 2026-12-02 kullanıcı)
		"konoha":
			_konoha_tower(vid)
			return
		"suna":
			_suna_tower(vid)
			return
		"kiri":
			_kiri_tower(vid)
			return
		"kumo":
			_kumo_tower(vid)
			return
		"iwa":
			_iwa_tower(vid)
			return
	var th: Array = OFFICE.get(vid, OFFICE["konoha"])
	var wall: Color = th[0]
	var floor_c: Color = th[1]
	var acc: Color = th[2]
	var kj: String = th[3]
	var W = 18.0; var D = 15.0; var H = 5.4
	var wood = Color(0.36, 0.23, 0.13)
	var gold = Color(0.85, 0.68, 0.3)
	shell(W, D, H, wall, floor_c)
	# halı: kapıdan masaya köy renginde yol + altın kenar
	bx(0, 0.025, 6.0, 2.8, 0.02, 9.6, acc.darkened(0.1))
	for sx in [-1.0, 1.0]:
		bx(sx * 1.32, 0.03, 6.0, 0.12, 0.02, 9.6, gold)
	bx(0, 0.03, 6.0, 1.2, 0.025, 1.2, gold, false, Vector3(0, 45, 0))
	# --- arka duvar: panoramik pencere (gökyüzü + köy silueti) + çerçeve
	var sky: Color = th[4]
	var ww = 12.0
	gl("box", 0, 3.35, D - 0.03, Vector3(ww, 1.5, 0.04), sky.lightened(0.15))
	gl("box", 0, 2.0, D - 0.03, Vector3(ww, 1.3, 0.04), sky)
	var sil: Color = th[5]
	var srng = RandomNumberGenerator.new()
	srng.seed = hash(vid)
	var x = -ww * 0.5 + 0.4
	while x < ww * 0.5 - 0.4:
		var bw = srng.randf_range(0.4, 1.0)
		var bh = srng.randf_range(0.25, 0.9)
		bx(x + bw * 0.5, 1.35 + bh * 0.5, D - 0.07, bw, bh, 0.02, sil.darkened(srng.randf_range(0.0, 0.2)))
		if srng.randf() < 0.5:
			bx(x + bw * 0.5, 1.35 + bh + 0.07, D - 0.075, bw + 0.15, 0.14, 0.02, sil.darkened(0.3))
		x += bw + srng.randf_range(0.05, 0.3)
	bx(0, 1.3, D - 0.08, ww, 0.1, 0.03, sil.darkened(0.35))
	for k in 9:
		bx(-ww * 0.5 + k * ww / 8.0, 2.7, D - 0.1, 0.14, 2.9, 0.1, wood)
	for yy in [1.25, 2.7, 4.12]:
		bx(0, yy, D - 0.1, ww + 0.14, 0.12, 0.1, wood)
	bx(0, 1.0, D - 0.3, ww + 0.6, 0.12, 0.5, wood)  # pencere pervazı
	# köy amblemi + iki yanda uzun sancak
	cy(0, 4.75, D - 0.08, 1.1, 0.06, acc, 20, Vector3(90, 0, 0))
	cy(0, 4.75, D - 0.06, 1.25, 0.04, gold, 20, Vector3(90, 0, 0))
	_kj(kj, Vector3(0, 4.75, D - 0.13), 0.75, Color(0.98, 0.96, 0.9))
	for sx in [-1.0, 1.0]:
		bx(sx * 7.6, 2.7, D - 0.12, 1.3, 4.2, 0.04, acc)
		bx(sx * 7.6, 4.85, D - 0.15, 1.5, 0.1, 0.1, gold)
		bx(sx * 7.6, 0.55, D - 0.15, 1.5, 0.1, 0.1, gold)
		bx(sx * 7.6, 2.7, D - 0.15, 0.9, 3.2, 0.01, acc.lightened(0.12))
		_kj(kj, Vector3(sx * 7.6, 3.3, D - 0.17), 0.8, Color(0.98, 0.95, 0.88))
		_kj("長" if Progress.minor_leader(vid) else "影", Vector3(sx * 7.6, 2.2, D - 0.17), 0.65, Color(0.98, 0.95, 0.88))   # küçük köyün lideri Kage değil Osa (長)
	# --- masa: geniş, köy renginde ön panel; kâğıt yığınları, mühür, mürekkep, fırça, lamba
	# masa oturan Kage'ye göre (2026-11-30: 1,1 m yükseklikte ayaktaki Kage yere gömülmüş gibi görünüyordu)
	var dd = D - 3.0
	var mh = 0.78
	bx(0, mh * 0.5 - 0.02, dd, 4.4, mh - 0.04, 1.6, wood, true)
	bx(0, mh - 0.03, dd, 4.6, 0.07, 1.75, wood.lightened(0.18))
	bx(0, mh * 0.5, dd - 0.81, 3.6, mh - 0.3, 0.02, acc)
	cy(0, mh * 0.5, dd - 0.83, 0.5, 0.02, gold, 16, Vector3(90, 0, 0))
	for k in 7:
		var h = rng.randf_range(0.06, 0.22)
		bx(-1.9 + k * 0.28 + rng.randf_range(-0.04, 0.04), mh + h * 0.5, dd + rng.randf_range(-0.35, 0.3), 0.26, h, 0.34, Color(0.97, 0.95, 0.9).darkened(rng.randf_range(0.0, 0.08)))
	cy(1.3, mh + 0.06, dd - 0.2, 0.14, 0.14, Color(0.8, 0.14, 0.12))
	bx(1.75, mh + 0.02, dd - 0.1, 0.4, 0.04, 0.3, Color(0.12, 0.12, 0.14))
	cy(1.95, mh + 0.12, dd + 0.25, 0.1, 0.22, Color(0.3, 0.22, 0.15), 8)
	for k in 3:
		cy(1.92 + k * 0.03, mh + 0.3, dd + 0.25, 0.015, 0.25, Color(0.2, 0.15, 0.1), 4)
	cy(-1.9, mh + 0.22, dd + 0.4, 0.06, 0.5, Color(0.2, 0.2, 0.2), 6)
	gl("sphere", -1.9, mh + 0.52, dd + 0.4, Vector3(0.3, 0.26, 0.3), Color(1.0, 0.9, 0.7))
	lamp(-1.9, mh + 0.6, dd + 0.2, Color(1.0, 0.86, 0.6), 0.8, 4.0)
	# yüksek arkalıklı koltuk (oturak çarpışmalı: Kage oturur)
	bx(0, 0.5, D - 1.6, 1.1, 0.12, 0.9, acc.darkened(0.2), true)
	bx(0, 1.35, D - 1.15, 1.1, 1.7, 0.14, acc.darkened(0.2))
	bx(0, 2.25, D - 1.15, 1.25, 0.12, 0.2, gold)
	for sx in [-1.0, 1.0]:
		bx(sx * 0.6, 0.7, D - 1.6, 0.12, 0.5, 0.9, wood)
	# --- sol duvar: eski Kage portreleri (çerçeve, renkli arka plan, siluet, şapka, isim plakası)
	for k in 4:
		var pd = 3.4 + k * 2.6
		var px = -W * 0.5 + 0.06
		bx(px, 3.25, pd, 0.06, 1.7, 1.35, gold.darkened(0.2))
		bx(px + 0.03, 3.25, pd, 0.04, 1.5, 1.15, acc.lightened(0.35).lerp(Color(0.9, 0.88, 0.8), 0.5))
		sp(px + 0.06, 3.5, pd, Vector3(0.04, 0.42, 0.36), Color(0.25, 0.22, 0.2))
		bx(px + 0.06, 2.95, pd, 0.04, 0.5, 0.8, Color(0.92, 0.92, 0.9))
		bx(px + 0.08, 3.74, pd, 0.03, 0.12, 0.66, Color(0.95, 0.95, 0.93))
		bx(px + 0.09, 3.84, pd, 0.03, 0.1, 0.36, acc)
		bx(px + 0.05, 2.25, pd, 0.04, 0.16, 0.7, gold)
	# --- sağ duvar: parşömen rafları + çerçeveli harita
	shelf(W * 0.5 - 0.3, 4.2, 3.6, 2.2, -1.0, [Color(0.95, 0.9, 0.75), acc, Color(0.3, 0.4, 0.6), Color(0.85, 0.82, 0.7)], 0.45)
	shelf(W * 0.5 - 0.3, 10.8, 3.2, 2.2, -1.0, [Color(0.95, 0.9, 0.75), Color(0.55, 0.3, 0.25), acc], 0.45)
	var mx = W * 0.5 - 0.06
	bx(mx, 3.0, 7.5, 0.06, 1.8, 2.6, wood)
	bx(mx - 0.03, 3.0, 7.5, 0.04, 1.6, 2.4, Color(0.93, 0.87, 0.7))
	for k in 6:
		sp(mx - 0.06, 2.6 + rng.randf() * 0.8, 6.6 + rng.randf() * 1.8, Vector3(0.03, rng.randf_range(0.2, 0.45), rng.randf_range(0.3, 0.6)), [Color(0.45, 0.62, 0.35), Color(0.75, 0.62, 0.4), Color(0.4, 0.55, 0.75)][k % 3])
	# --- misafir köşesi: alçak masa, minderler, çay takımı
	low_table(-5.6, 3.6, 1.6, 1.0)
	for c in [[-6.6, 3.6], [-4.6, 3.6], [-5.6, 2.6], [-5.6, 4.6]]:
		cushion(c[0], c[1], acc.darkened(0.15))
	cy(-5.6, 0.45, 3.6, 0.18, 0.18, Color(0.3, 0.42, 0.35), 10)
	for k in 3:
		cy(-6.0 + k * 0.4, 0.41, 3.9, 0.09, 0.1, Color(0.92, 0.9, 0.85), 8)
	# --- sağ ön: görev kayıt masası (memur)
	counter(5.6, 3.4, 2.8, wood)
	for k in 5:
		cy(4.6 + k * 0.45, 1.12, 3.4, 0.12, 0.3, Color(0.95, 0.92, 0.82), 8, Vector3(0, 0, 90))
	# --- köşelerde bitki, tavanda vurgu halkası, fenerler
	for c in [[-W * 0.5 + 0.8, D - 0.9], [W * 0.5 - 0.8, D - 0.9], [-W * 0.5 + 0.8, 0.9]]:
		plant(c[0], c[1])
	cy(0, H - 0.05, D * 0.5, 4.0, 0.08, acc, 24)
	cy(0, H - 0.1, D * 0.5, 3.2, 0.08, gold, 24)
	for c in [[-4.0, 7.0], [4.0, 7.0], [-4.0, 12.0], [4.0, 12.0]]:
		paper_lantern(c[0], H - 1.0, c[1], Color(1.0, 0.88, 0.65))
	lamp(0, H - 0.6, 3.5, Color(1.0, 0.94, 0.85), 1.4, 11.0)
	lamp(0, H - 0.6, 10.5, Color(1.0, 0.94, 0.85), 1.5, 11.0)
	_office_people(vid, {"W": W, "D": D})


## Görünmez eğik çarpışma (merdiven: basamaklar görsel, üstünde yürünen düz rampa)
func ramp_col(x: float, d0: float, y0: float, d1: float, y1: float, w: float) -> void:
	var a: Vector3 = L(x, y0, d0)
	var e: Vector3 = L(x, y1, d1)
	var ln: float = a.distance_to(e)
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(w, 0.2, ln)
	cs.shape = sh
	var fwd: Vector3 = (e - a).normalized()
	var up: Vector3 = fwd.cross(Vector3.RIGHT).normalized() * -1.0
	cs.transform = Transform3D(Basis(Vector3.RIGHT, up, -fwd).orthonormalized(), (a + e) * 0.5 - up * 0.1)
	body.add_child(cs)


## ------------------------------------------------------------------ BÜYÜK BEŞ KÖYÜN KAGE MAKAMLARI (2026-12-02, kaynak: refs/kage_offices)
## Yuvarlak kuledeki makamlar "D" biçimli: ön yarı düz (giriş duvarında konsey / zirve kapıları), arka yarı kavisli duvar.
## Pencereler aydınlık cam (sahte dış manzara yok — kullanıcı Kusa'da istemedi).

## Arka yarım daire duvar: merkez (0, R), açı a: -PI/2..PI/2 (0 = tam arka). panel(a, x, d, yaw) her dilim için çağrılır
func _round_back(R: float, H: float, seg: int, panel: Callable) -> void:
	for i in seg:
		var a0 := -PI * 0.5 + PI * float(i) / seg
		var a1 := -PI * 0.5 + PI * float(i + 1) / seg
		var a := (a0 + a1) * 0.5
		var w := 2.0 * R * sin(PI * 0.5 / seg) + 0.06
		panel.call(a, sin(a) * R, R + cos(a) * R, -rad_to_deg(a), w)   # L() derinliği ters çevirir: teğet için açı eksi


## KAGE KULESİ (2026-12-02 kullanıcı: "makamlar en üst katta olur; girer girmez karşımızda Kage aşırı mantıksız; sekreter, toplantı
## odaları, koridor; tam bir bina — ileride gizlenme mekaniği gelecek"). Bina önden arkaya: ön bölge (d 0..FZ) merdiven holü, arka bölge
## (d FZ..) kat kat odalar. Zemin: giriş holü + sekreter / kayıt masası + bekleme + görev dağıtım salonu, merdiven başında muhafız.
## 1. kat: ortada koridor, iki yanda toplantı odası, jōnin bekleme odası, arşiv. 2. kat: sahanlık + kapıdan makam (kaynağa göre yapılmış
## oda; origin yukarı ve arkaya kaydırılarak kurulur). Merdivenler ön bölgede zikzak (sağdan 1. kata, soldan 2. kata).
## Eşya yerleşimi: yerel (x, y, d) + yaw (kişi yönü tanımı: 0 kapıya bakar) -> Furni yerel ekseni (+z ön) dünya dönüşümü
func fxf(x: float, y: float, d: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), L(x, y, d))


## Yuvarlak duvar halkası (silindir binalar): merkez (cx, cd), R yarıçap, y0'dan h yüksekliğinde; skip: [[açı°, yarım genişlik°]]
## açıklıkları (θ: (x, d) = (cos, sin), 270° = ön kapı). Her panel: sıva + alt lambri + lambri başlığı; win: her ikinci panelde
## pencere (ışıklı cam + ahşap kasa + kayıt + pervaz).
func ring_wall(cx: float, cd: float, R: float, y0: float, h: float, plaster: Color, wain: Color, frame: Color, skip := [], win := true, win_every := 2, nowin := []) -> void:
	var N := 44
	for i in N:
		var th := TAU * (i + 0.5) / N
		var deg := rad_to_deg(th)
		var open := false
		for s in skip:
			if absf(wrapf(deg - float(s[0]), -180.0, 180.0)) < float(s[1]):
				open = true
		if open:
			continue
		var w := 2.0 * R * sin(PI / N) + 0.06
		var yaw := deg + 90.0
		var px := cx + cos(th) * R
		var pd := cd + sin(th) * R
		var ix := cx + cos(th) * (R - 0.17)
		var idd := cd + sin(th) * (R - 0.17)
		var is_win := win and i % win_every == 0
		for s2 in nowin:   # pano / dolap asılan duvar parçası: pencere yok
			if absf(wrapf(deg - float(s2[0]), -180.0, 180.0)) < float(s2[1]):
				is_win = false
		if not is_win:
			bx(px, y0 + h * 0.5, pd, w, h, 0.3, plaster, true, Vector3(0, yaw, 0))
		else:   # pencereli panel: alt + üst sıva, iki yan söve; açıklık gerçek (dışarıda manzara), çarpışma tam panel
			var gw0 := w * 0.62
			var sw := (w - gw0) * 0.5
			var tg := Vector2(-sin(th), cos(th))   # teğet (x, d)
			bx(px, y0 + 0.7, pd, w, 1.4, 0.3, plaster, false, Vector3(0, yaw, 0))
			bx(px, y0 + (3.0 + h) * 0.5, pd, w, h - 3.0, 0.3, plaster, false, Vector3(0, yaw, 0))
			for e in [-1.0, 1.0]:
				bx(px + tg.x * e * (gw0 + sw) * 0.5, y0 + 2.2, pd + tg.y * e * (gw0 + sw) * 0.5, sw + 0.02, 1.6, 0.3, plaster, false, Vector3(0, yaw, 0))
			col_box(px, y0 + h * 0.5, pd, w, h, 0.3, Vector3(0, yaw, 0))
		bx(ix, y0 + 0.55, idd, w, 1.1, 0.05, wain, false, Vector3(0, yaw, 0))                         # lambri
		bx(cx + cos(th) * (R - 0.2), y0 + 1.12, cd + sin(th) * (R - 0.2), w, 0.06, 0.08, frame, false, Vector3(0, yaw, 0))   # lambri başlığı
		bx(cx + cos(th) * (R - 0.2), y0 + h - 0.12, cd + sin(th) * (R - 0.2), w, 0.14, 0.08, frame, false, Vector3(0, yaw, 0))   # tavan pervazı
		if is_win:
			var gw := w * 0.62
			for q in 2:
				bx(cx + cos(th) * (R - 0.19), y0 + 1.4 + q * 1.6, cd + sin(th) * (R - 0.19), gw + 0.14, 0.08, 0.07, frame, false, Vector3(0, yaw, 0))
			bx(cx + cos(th) * (R - 0.19), y0 + 2.2, cd + sin(th) * (R - 0.19), 0.05, 1.6, 0.06, frame, false, Vector3(0, yaw, 0))   # orta kayıt
			bx(cx + cos(th) * (R - 0.3), y0 + 1.34, cd + sin(th) * (R - 0.3), gw + 0.2, 0.05, 0.22, frame.lightened(0.05), false, Vector3(0, yaw, 0))   # pervaz


## Halka duvardaki kemerli kapının çevresini doldurur (2026-12-03 kullanıcı duzelt2: kapı boşluğu panel sınırına göre açıldığından
## kemere göre kaymıştı, kemerin üstü tavana kadar açıktı). ring_wall'un atladığı panellerin gerçek kenarları bulunur; kemer ayağından
## kenara yan dolgu, kemer eğrisinin üstünden tavana dikey şeritler (omuz dolgusu), hepsi kemerle aynı çerçevede.
## Kemer ölçüleri Furni.arch ile aynı (w, h, t, d, pointed).
func arch_wall_fill(cx: float, cd: float, R: float, y0: float, hh: float, deg: float, half: float, w: float, h: float, t: float, col: Color, N := 44) -> void:
	var a := deg_to_rad(deg)
	var xf := Transform3D(Basis(Vector3.UP, a + PI * 0.5), L(cx + cos(a) * R, y0, cd + sin(a) * R))
	var inv := xf.affine_inverse()
	var lo := 999.0
	var hi := -999.0
	for i in N:
		var th := 360.0 * (i + 0.5) / N
		var rel := wrapf(th - deg, -180.0, 180.0)
		if absf(rel) < half:
			lo = minf(lo, rel - 180.0 / N)
			hi = maxf(hi, rel + 180.0 / N)
	if lo > hi:
		return
	var xs := []
	for e in [lo, hi]:
		var ph := deg_to_rad(deg + e)
		xs.append((inv * L(cx + cos(ph) * R, y0, cd + sin(ph) * R)).x)
	var x_min: float = minf(xs[0], xs[1]) - 0.05
	var x_max: float = maxf(xs[0], xs[1]) + 0.05
	var ow := w * 0.5 + t   # kemer ayağının dış kenarı
	var th_d := 0.26        # halka paneliyle aynı kalınlıkta, biraz ince (yüzler panelin içinde kalsın)
	var bas := xf.basis
	for side in [[x_min, -ow], [ow, x_max]]:
		var sw: float = side[1] - side[0]
		if sw > 0.02:
			var cxl: float = (side[0] + side[1]) * 0.5
			mb.add_bevel(xf * Vector3(cxl, hh * 0.5, 0), Vector3(sw, hh, th_d), 0.0, col, bas)
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(sw, hh, th_d)
			cs.shape = sh
			cs.transform = Transform3D(bas, xf * Vector3(cxl, hh * 0.5, 0))
			body.add_child(cs)
	# omuz + üst: kemer dış eğrisinin üstünden tavana (Furni.arch sivri eğrisi: y = h + sin*rr*0.75 + 0.35*w*sin²)
	var rr := w * 0.5 + t * 0.5
	var ro := rr + t * 0.5
	var M := 16
	for k in M:
		var x0 := -ow + 2.0 * ow * float(k) / M
		var x1 := -ow + 2.0 * ow * float(k + 1) / M
		var yb := 0.0
		for xx in [x0, x1]:   # şeridin iki ucundaki eğrinin en yükseği (boşluk kalmasın)
			var c: float = clampf(xx / ro, -1.0, 1.0)
			var s := sqrt(1.0 - c * c)
			yb = maxf(yb, h + s * ro * 0.75 + 0.35 * w * s * s)
		yb -= 0.08
		if yb < hh - 0.02:
			mb.add_bevel(xf * Vector3((x0 + x1) * 0.5, (yb + hh) * 0.5, 0), Vector3(x1 - x0 + 0.01, hh - yb, th_d), 0.0, col, bas)


## Halka duvardaki düz kasalı kapının (door_frame) çevresini doldurur: atlanan panellerin gerçek kenarlarından kasaya kadar yanlar +
## kasanın üstünden tavana (2026-12-03 kullanıcı kapibozuk: Kiri 2. kat halka kapılarında kasa ile duvar arası boşluk)
func ring_door_fill(cx: float, cd: float, R: float, y0: float, hh: float, deg: float, half: float, w: float, h: float, col: Color, N := 44) -> void:
	var a := deg_to_rad(deg)
	var xf := Transform3D(Basis(Vector3.UP, a + PI * 0.5), L(cx + cos(a) * R, y0, cd + sin(a) * R))
	var inv := xf.affine_inverse()
	var lo := 999.0
	var hi := -999.0
	for i in N:
		var rel := wrapf(360.0 * (i + 0.5) / N - deg, -180.0, 180.0)
		if absf(rel) < half:
			lo = minf(lo, rel - 180.0 / N)
			hi = maxf(hi, rel + 180.0 / N)
	if lo > hi:
		return
	var xs := []
	for e in [lo, hi]:
		var ph := deg_to_rad(deg + e)
		xs.append((inv * L(cx + cos(ph) * R, y0, cd + sin(ph) * R)).x)
	var x_min: float = minf(xs[0], xs[1]) - 0.05
	var x_max: float = maxf(xs[0], xs[1]) + 0.05
	var ow := w * 0.5 + 0.12
	var th_d := 0.26
	for side in [[x_min, -ow], [ow, x_max]]:
		var sw: float = side[1] - side[0]
		if sw > 0.02:
			var c := xf * Vector3((side[0] + side[1]) * 0.5, hh * 0.5, 0)
			mb.add_bevel(c, Vector3(sw, hh, th_d), 0.0, col, xf.basis)
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(sw, hh, th_d)
			cs.shape = sh
			cs.transform = Transform3D(xf.basis, c)
			body.add_child(cs)
	var y_top := h + 0.1
	if y_top < hh:
		mb.add_bevel(xf * Vector3((x_min + x_max) * 0.5, (y_top + hh) * 0.5, 0), Vector3(x_max - x_min, hh - y_top, th_d), 0.0, col, xf.basis)


## Yalnız çarpışma, döndürülmüş kutu (görünür parçası ayrı çizilen açıklıklı duvar)
func col_box(x: float, y: float, d: float, sx: float, sy: float, sd: float, rot := Vector3.ZERO) -> void:
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(sx, sy, sd)
	cs.shape = sh
	cs.transform = Transform3D(Basis.from_euler(rot * PI / 180.0), L(x, y, d))
	body.add_child(cs)


# ------------------------------------------------------------------ pencere manzarası (2026-12-02 kullanıcı: "camlardan şehir görünsün")
## İç mekân binanın 1500 m üstünde kurulur; camdan bakınca altta şehir yok. Girişte (ekran kararıkken) gerçek binanın dört yanından
## ve altından şehir birer kez çekilir (her yönün kendi küçük görüntü alanı, yalnız istenince çizer: kare başı maliyet yok) ve odanın
## çevresine kocaman bir küpün iç yüzleri olarak konur. Oyun saati ~yarım saat ilerleyince kare başına bir yön yeniden çekilir
## (gece camdan gündüz görünmez). c: iç mekânda manzaranın merkezi (dünya), real: gerçek binanın merkezi (zemin), out: gerçek
## binanın kapıdan dışarı yönü (iç mekânda kapı dışarısı +z), r: gerçek gövde yarıçapı (kamera dış duvarın hemen önünde), eye: çekim yüksekliği
var view_req := {}
var _views: Array = []   # [{"vp": SubViewport, "cam": Camera3D, "v": iç yön}]
var _view_tod := 0.0
var _view_busy := false
const VIEW_DIRS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, -1, 0)]
const VIEW_RES := 768


func window_view(c: Vector3, real: Vector3, out: Vector3, r: float, eye: float, D := 45.0) -> void:
	view_req = {"c": c, "real": real, "out": out, "r": r, "eye": eye, "D": D}
	view_on = true


func _view_build() -> void:
	if view_req.is_empty() or room == null:
		return
	var rq := view_req
	view_req = {}
	var D: float = rq["D"]
	var o: Vector3 = rq["out"]
	var phi := atan2(o.x, o.z)
	for v in VIEW_DIRS:
		var up := Vector3.UP if absf(v.y) < 0.5 else Vector3(0, 0, -1)
		var vp := SubViewport.new()
		vp.size = Vector2i(VIEW_RES, VIEW_RES)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.msaa_3d = Viewport.MSAA_DISABLED
		room.add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 90.0
		cam.near = 0.5
		cam.far = 4000.0
		vp.add_child(cam)
		var rd: Vector3 = Basis(Vector3.UP, phi) * v
		var rup: Vector3 = Basis(Vector3.UP, phi) * up
		# kamera gerçek binanın merkezinde: gövdesi (duvar, pencere kutuları) yakın düzlemin içinde kalır, görünmez
		var cp: Vector3 = rq["real"] + Vector3.UP * float(rq["eye"])
		cam.near = (float(rq["r"]) + 1.5) if absf(v.y) < 0.5 else maxf(0.5, float(rq["eye"]) - 3.0)
		cam.global_transform = Transform3D(Basis.looking_at(rd, rup), cp)
		cam.current = true
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_fog = true
		mat.albedo_texture = vp.get_texture()
		var qm := QuadMesh.new()
		qm.size = Vector2(D * 2.0, D * 2.0)
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(mi)
		mi.global_transform = Transform3D(Basis.looking_at(v, up), (rq["c"] as Vector3) + v * D)
		_views.append({"vp": vp, "cam": cam, "v": v})
	for e in _views:
		(e["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	_view_tod = _tod()
	await get_tree().process_frame
	await get_tree().process_frame


func _tod() -> float:
	return float(Game.world.env.time_of_day) if Game.world != null and Game.world.get("env") != null else 0.5


## Her kare: saat ~yarım saat ilerlediyse yönleri kare başına birer birer yeniden çek
func _view_tick() -> void:
	if _views.is_empty() or _view_busy:
		return
	var t := _tod()
	if absf(wrapf(t - _view_tod, -0.5, 0.5)) < 0.02:
		return
	_view_tod = t
	_view_busy = true
	for e in _views.duplicate():
		if not is_instance_valid(e["vp"]):
			break
		(e["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
	_view_busy = false


## Halka döşeme parçası (galeri): θ0..θ1 arası, r0..r1 yarıçap bandı, y üst yüzey
func ring_floor(cx: float, cd: float, r0: float, r1: float, th0: float, th1: float, y: float, col: Color, top: Color) -> void:
	var n := maxi(2, int(absf(th1 - th0) / deg_to_rad(6.0)))
	for k in n:
		var a := lerpf(th0, th1, (k + 0.5) / n)
		var rm := (r0 + r1) * 0.5
		var ln := r1 * absf(th1 - th0) / n + 0.1   # dış kenara göre: geniş halkada dilim uçları arasında boşluk (koyu sivri üçgen) kalmasın
		bx(cx + cos(a) * rm, y - 0.12, cd + sin(a) * rm, ln, 0.24, r1 - r0, col, true, Vector3(0, rad_to_deg(a) + 90.0, 0))
		bx(cx + cos(a) * rm, y + 0.005, cd + sin(a) * rm, ln, 0.01, r1 - r0, top, false, Vector3(0, rad_to_deg(a) + 90.0, 0))


## KONOHA KULESİ (Hokage binası; dışı kırmızı silindir -> içi de yuvarlak; kaynak refs/furniture + refs/kage_offices).
## Zemin: iki kat yüksek yuvarlak giriş salonu (madalyon, asma fenerler, kavisli kayıt tezgâhı, bekleme), iki yandan duvara paralel
## açık merdivenler, arkada görev dağıtım salonu. 1. kat: salonu çevreleyen korkuluklu galeri + koridor; toplantı odası, jōnin
## bekleme odası, arşiv + şifre masası, ortada makam merdiveni holü. 2. kat: makam ön holü (portreler, sekreter, ANBU) -> makam.
func _konoha_tower(vid: String) -> void:
	var F = LazyFx.g("Furni")
	var _kt := Time.get_ticks_usec()  # KTPROF
	var R := 15.0
	var C := 15.0           # merkez derinliği
	var FH := 4.6
	var plaster := Color(0.93, 0.89, 0.8)
	var wain := Color(0.62, 0.42, 0.26)
	var wood := Color(0.44, 0.28, 0.16)
	var dark := Color(0.3, 0.19, 0.12)
	var floor_c := Color(0.58, 0.4, 0.25)
	var red := Color(0.72, 0.2, 0.15)
	plain_shell = true
	no_ceiling = true
	open_back = true
	round_shell = true
	shell(R * 2.0, R * 2.0, FH * 3.0, plaster, floor_c, false)
	# pencere manzarası: gerçek Hokage kulesi kapının 37 m arkasında (KageHall.konoha_tower: gövde yarıçapı 35, kapı yönü +z)
	var dp: Vector3 = door.get("out", door.get("pos", origin))
	var rc := Vector3(dp.x, 0.0, dp.z - 37.0)
	rc.y = Game.terrain_height(rc.x, rc.z)
	window_view(L(0, FH * 2.0 + 1.6, C), rc, Vector3(0, 0, 1), 35.0, 26.0)   # ufuk üst kat göz hizasında: alttan şehir yüksekten görünür
	ring_wall(0, C, R, 0.0, FH, plaster, wain, dark, [[270.0, 7.0]])
	ring_door_fill(0, C, R, 0.0, FH, 270.0, 7.0, 1.8, 2.4, plaster)   # giriş kapısı çevresindeki aralık (2026-12-03 kullanıcı: her kulede)
	ring_wall(0, C, R, FH, FH, plaster, wain, dark)
	ring_wall(0, C, R, FH * 2.0, FH, plaster, wain, dark, [[90.0, 5.0]])
	bx(0, FH * 3.0 + 0.1, C, R * 2.0, 0.2, R * 2.0, plaster.darkened(0.12), true)   # tavan
	# ---------------- döşemeler
	var AD := 12.5   # çift yükseklikli salonun arka kenarı (1. kat koridoru AD..17: 4.5 m)
	bx(0, FH - 0.12, (AD + R * 2.0) * 0.5, R * 2.0, 0.24, R * 2.0 - AD, plaster.darkened(0.3), true)
	bx(0, FH + 0.005, (AD + R * 2.0) * 0.5, R * 2.0, 0.01, R * 2.0 - AD, floor_c.lightened(0.04))
	# 2. kat: salon üç kat yüksekliğe açık (döşeme AD'den arkaya), ortada makam merdiveni boşluğu (x ±1.6, d 18..27)
	for q in [[-8.3, 13.4], [8.3, 13.4]]:
		bx(q[0], FH * 2.0 - 0.12, (AD + R * 2.0) * 0.5, q[1], 0.24, R * 2.0 - AD, plaster.darkened(0.3), true)
		bx(q[0], FH * 2.0 + 0.005, (AD + R * 2.0) * 0.5, q[1], 0.01, R * 2.0 - AD, floor_c)
	bx(0, FH * 2.0 - 0.12, (AD + 18.0) * 0.5, 3.2, 0.24, 18.0 - AD, plaster.darkened(0.3), true)
	bx(0, FH * 2.0 - 0.12, 28.5, 3.2, 0.24, 3.0, plaster.darkened(0.3), true)
	bx(0, FH * 2.0 + 0.005, (AD + 18.0) * 0.5, 3.2, 0.01, 18.0 - AD, floor_c)
	bx(0, FH * 2.0 + 0.005, 28.5, 3.2, 0.01, 3.0, floor_c)
	# tavan: ışınsal ahşap kirişler + iki halka kiriş + ortada göbek (salonun üstünde görünür, odalarda da)
	var TY := FH * 3.0 - 0.18
	for k in 12:
		var ab := TAU * k / 12.0
		var mid := Vector2(cos(ab), sin(ab)) * (R + 1.6) * 0.5
		mb.add_bevel(L(mid.x, TY, C + mid.y), Vector3(0.3, 0.34, R - 1.6), 0.04, dark, Basis(Vector3.UP, atan2(cos(ab), -sin(ab))))
	for rr2 in [6.0, 11.0]:
		for k in 36:
			var ab2 := TAU * (k + 0.5) / 36.0
			var ln2: float = 2.0 * rr2 * sin(PI / 36.0) + 0.05
			mb.add_bevel(L(cos(ab2) * rr2, TY - 0.04, C + sin(ab2) * rr2), Vector3(ln2, 0.26, 0.26), 0.03, dark.lightened(0.05), Basis(Vector3.UP, atan2(cos(ab2), -sin(ab2))))
	cy(0, TY - 0.1, C, 3.4, 0.4, dark.darkened(0.1), 24)
	cy(0, TY - 0.32, C, 2.4, 0.12, Color(0.75, 0.6, 0.3), 24)
	if OS.has_environment("KTIME"): print("KTP %s %.0f ms %d kose" % ["# ---------------- merdivenler", (Time.get_ticks_usec() - _kt) / 1000.0, mb.verts.size()])  # KTPROF
	# ---------------- merdivenler (açık ahşap, tornalı dikmeli)
	for sx in [-1.0, 1.0]:
		F.stairs(mb, fxf(sx * 9.0, 0.0, 4.5, 180.0), 2.4, AD - 4.5, FH, wood)
		ramp_col(sx * 9.0, 4.5, 0.0, AD, FH, 2.4)
	F.stairs(mb, fxf(0.0, FH, 18.0, 180.0), 2.6, 9.0, FH, wood)
	ramp_col(0.0, 18.0, FH, 27.0, FH * 2.0, 2.6)
	# salona bakan korkuluk (AD çizgisi; merdiven ağızları açık)
	var rx_end := sqrt(R * R - (AD - C) * (AD - C)) - 0.25
	railing([Vector2(-7.7, AD), Vector2(7.7, AD)], FH, wood)
	railing([Vector2(-rx_end, AD), Vector2(-10.3, AD)], FH, wood)
	railing([Vector2(10.3, AD), Vector2(rx_end, AD)], FH, wood)
	railing([Vector2(-1.5, 18.0), Vector2(-1.5, 27.0)], FH * 2.0, wood)   # makam merdiveni boşluğu korkuluğu (2. kat)
	railing([Vector2(1.5, 18.0), Vector2(1.5, 27.0)], FH * 2.0, wood)
	railing([Vector2(-1.5, 18.0), Vector2(1.5, 18.0)], FH * 2.0, wood)
	if OS.has_environment("KTIME"): print("KTP %s %.0f ms %d kose" % ["# ================= ZEMİN KAT", (Time.get_ticks_usec() - _kt) / 1000.0, mb.verts.size()])  # KTPROF
	# ================= ZEMİN KAT
	# madalyon: taş halkalar + 火
	for q in 4:
		cy(0, 0.01 + q * 0.003, 7.5, 6.0 - q * 1.3, 0.01, [Color(0.5, 0.38, 0.26), Color(0.7, 0.56, 0.38), red.darkened(0.1), Color(0.86, 0.8, 0.66)][q], 40)
	var md := Label3D.new()
	md.text = "火"
	md.font = LazyFx.g("KageAttire")._font()
	md.font_size = 96
	md.pixel_size = 1.6 / 96.0
	md.modulate = red
	md.shaded = false
	room.add_child(md)
	md.global_position = L(0, 0.03, 7.5)
	md.rotation = Vector3(-PI * 0.5, 0, 0)
	# asma fenerler (salonun tavanı = 2. kat döşemesinin altı)
	for k in 5:
		var a2 := TAU * k / 5.0
		var hx := cos(a2) * 2.2
		var hd := 7.5 + sin(a2) * 2.2
		var top := FH * 3.0 - 0.2
		var hy := FH * 2.0 - 0.6 - (k % 2) * 0.7
		_lf().tube(mb, [L(hx, top, hd), L(hx, hy + 0.02, hd)], [0.008, 0.008], Color(0.15, 0.12, 0.1), 5, 2)
		F.chochin(mb, glow_mb, fxf(hx, hy, hd), 1.6, Color(1.0, 0.86, 0.6), red)
	F.chochin(mb, glow_mb, fxf(0, FH * 2.0 - 1.6, 7.5), 2.4, Color(1.0, 0.86, 0.6), red)
	_lf().tube(mb, [L(0, FH * 3.0 - 0.2, 7.5), L(0, FH * 2.0 - 1.58, 7.5)], [0.012, 0.012], Color(0.15, 0.12, 0.1), 5, 2)
	lamp(0, FH * 2.0 - 2.0, 7.5, Color(1.0, 0.86, 0.62), 1.8, 18.0, true)
	# kavisli kayıt tezgâhı (sol ön): yay boyunca pahlı gövde parçaları + üst tabla + ön panel
	for k in 9:
		var a3 := deg_to_rad(208.0 + k * 4.2)
		var rr := 8.6
		var tx := cos(a3) * rr
		var td := C + sin(a3) * rr
		var yawc := rad_to_deg(a3) + 90.0
		mb.add_bevel(L(tx, 0.52, td), Vector3(0.7, 1.04, 0.6), 0.03, wood, Basis(Vector3.UP, deg_to_rad(yawc)))
		mb.add_bevel(L(tx, 1.07, td), Vector3(0.72, 0.06, 0.72), 0.015, wood.lightened(0.1), Basis(Vector3.UP, deg_to_rad(yawc)))
		mb.add_bevel(L(cos(a3) * (rr - 0.31), 0.55, C + sin(a3) * (rr - 0.31)), Vector3(0.55, 0.7, 0.02), 0.01, wood.lightened(0.05), Basis(Vector3.UP, deg_to_rad(yawc)))
	solid(-6.0, 0.55, 8.0, 2.4, 1.1, 4.2)
	for k in 4:   # tezgâh üstü: kâğıt yığınları, mühür kutusu, kayıt defteri
		var a5 := deg_to_rad(212.0 + k * 9.0)
		var bp: Vector3 = L(cos(a5) * 8.6, 1.1, C + sin(a5) * 8.6)
		for q in 2 + k:
			mb.add_bevel(bp + Vector3(0, q * 0.012, 0), Vector3(0.3, 0.01, 0.4), 0.002, Color(0.95, 0.94, 0.88).darkened(0.03 * (q % 3)), Basis(Vector3.UP, a5 + randf_range(-0.15, 0.15)))
	mb.add_bevel(L(-6.4, 1.15, 10.6), Vector3(0.22, 0.1, 0.16), 0.015, red.darkened(0.2), Basis(Vector3.UP, 0.4))
	var a6 := deg_to_rad(225.5)   # tezgâhın üstünde, sekreterin önünde (2026-12-07 Discord konoha.PNG: sol merdivenin basamaklarında duruyordu)
	wall_sign(cos(a6) * 8.6, 1.32, C + sin(a6) * 8.6, 50.0, "受付", Color(0.92, 0.86, 0.7), red.darkened(0.2), 0.2)
	F.chair(mb, fxf(-6.9, 0.0, 8.1, 60.0), wood, red.darkened(0.2))
	seat(-6.9, 0.0 + 0.22, 8.1, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
	person("keeper", -6.9, 8.1, 60.0, "Kule Sekreteri", ["Hokage-sama ile görüşmek mi? Önce adını yazdır.", "Görev mi istiyorsun? Arkadaki görev salonuna geç.", "Yukarı yalnız izinle çıkılır."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	F.board(mb, fxf(-11.6, 2.0, 7.0, 55.0), 1.6, 1.1, dark, 11)
	# bekleme köşesi (sağ ön): iki bank salonun ortasına bakar, andon, saksılar
	F.bench(mb, fxf(6.4, 0.0, 5.2, -50.0), 2.0, wood)
	solid(6.4, 0.25, 5.2, 1.6, 0.5, 1.6)
	F.bench(mb, fxf(7.4, 0.0, 8.8, -80.0), 2.0, wood)
	solid(7.4, 0.25, 8.8, 0.8, 0.5, 2.0)
	person("sitter", 6.3, 5.1, -50.0, "Bekleyen Ninja", ["Raporumu teslim edeceğim, sıra bekliyorum.", "Yukarıda toplantı var, herkes bekliyor."])
	F.andon(mb, glow_mb, fxf(8.6, 0.0, 6.6), 1.1)
	for q in [[4.6, 2.6, "leafy"], [-4.6, 2.6, "leafy"], [11.0, 11.2, "fern"], [-11.0, 11.2, "fern"]]:
		F.potted(mb, fxf(q[0], 0.0, q[1]), 1.5, Color(0.6, 0.34, 0.22), q[2], absi(int(q[0] * 10)))
	# kule muhafızı (merdiven ağzında, sol)
	person("keeper", -10.6, 3.6, 30.0, "Kule Muhafızı", ["Yukarı yalnız izinle çıkılır.", "Makama giden yol buradan."], {"look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 0))})
	# arka bölme duvarı (salon | görev salonu) + geniş geçit
	wall_d(C, -R, R, 0.0, FH, plaster, [0.0], 4.0)
	door_frame(0.0, C, true, 4.0, 2.9, 0.0, dark, plaster)
	wall_sign(0.0, 3.35, C - 0.16, 0.0, "任務受付", Color(0.9, 0.85, 0.7), Color(0.2, 0.12, 0.08), 0.26)
	if OS.has_environment("KTIME"): print("KTP %s %.0f ms %d kose" % ["# görev dağıtım salonu", (Time.get_ticks_usec() - _kt) / 1000.0, mb.verts.size()])  # KTPROF
	# görev dağıtım salonu (kanon: uzun masada görev memurları, karşısında ekipler)
	var md2 := 21.5
	F.table(mb, fxf(0.0, 0.0, md2), 6.0, 1.2, 0.76, wood)
	solid(0.0, 0.38, md2, 6.0, 0.76, 1.2)
	for k in 7:
		var px := -2.6 + k * 0.85
		for q in randi_range(2, 6):
			mb.add_bevel(L(px + randf_range(-0.05, 0.05), 0.77 + q * 0.012, md2 - 0.2 + randf_range(-0.05, 0.05)), Vector3(0.28, 0.01, 0.38), 0.002, Color(0.95, 0.94, 0.88).darkened(0.04 * (q % 3)), Basis(Vector3.UP, randf_range(-0.12, 0.12)))
	for k in 3:
		var cxp := -2.2 + k * 2.2
		F.chair(mb, fxf(cxp, 0.0, md2 + 0.95, 0.0), wood, red.darkened(0.2))
		seat(cxp, 0.0 + 0.22, md2 + 0.95, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
		person("sitter", cxp, md2 + 0.95, 0.0, "Görev Memuru", ["D rütbe: kayıp kedi. C rütbe: kervan korumak.", "Rapor yazmadan görev bitmez.", "Bugün çok iş var."])
	act(0, md2 - 1.4, 2.4, "mission_board", "[F] Görev masası (görev al)")
	F.rug(mb, fxf(0.0, 0.0, md2 - 0.4), 8.0, 4.0, Color(0.5, 0.14, 0.12), Color(0.86, 0.74, 0.5))
	for q in [[-5.5, 18.6], [5.5, 18.6], [-5.5, 25.4], [5.5, 25.4]]:   # salonu taşıyan sütunlar
		F.column(mb, fxf(q[0], 0.0, q[1]), FH - 0.24, 0.24, red.darkened(0.25))
		solid(q[0], FH * 0.5, q[1], 0.5, FH, 0.5)
	for q in [[-2.7, 19.8, 160.0], [-2.0, 19.3, 185.0], [-3.3, 19.2, 200.0]]:   # sıra bekleyen genin ekibi
		person("customer", q[0], q[1], q[2], "Genin", ["Sensei raporu veriyor, biz bekliyoruz.", "Bu sefer C rütbe istiyoruz!", "Yine mi kedi..."])
	for sx4 in [-1.0, 1.0]:
		F.kakejiku(mb, fxf(sx4 * 6.5, 2.4, C + 0.1, 180.0), 1.7, 0.6, Color(0.3, 0.34, 0.3), ("意志" if sx4 < 0 else "忍耐"), room)
	for k in 2:   # ekipler için banklar (masaya bakar)
		F.bench(mb, fxf(-2.4 + k * 4.8, 0.0, 17.4, 180.0), 2.2, wood, true)
		solid(-2.4 + k * 4.8, 0.25, 17.4, 2.2, 0.5, 0.6)
	F.board(mb, fxf(0.0, 2.1, 28.9, 0.0), 3.2, 1.6, dark, 12)
	wall_sign(0.0, 3.25, 28.85, 0.0, "任務", red, Color(0.98, 0.95, 0.88), 0.3)
	for q in [[-6.5, 26.4, 35.0], [6.5, 26.4, -35.0], [-9.6, 23.0, 60.0], [9.6, 23.0, -60.0]]:
		F.cabinet(mb, fxf(q[0], 0.0, q[1], q[2]), 1.2, 1.4, 0.5, wood, 2)
		solid(q[0], 0.7, q[1], 1.2, 1.4, 1.2)
	F.potted(mb, fxf(-11.8, 0.0, 17.4), 1.6, Color(0.42, 0.46, 0.52), "leafy", 7)
	F.potted(mb, fxf(11.8, 0.0, 17.4), 1.6, Color(0.42, 0.46, 0.52), "leafy", 8)
	lamp(0, FH - 0.5, md2, Color(1.0, 0.9, 0.72), 1.7, 13.0, false)
	if OS.has_environment("KTIME"): print("KTP %s %.0f ms %d kose" % ["# ================= 1. KAT", (Time.get_ticks_usec() - _kt) / 1000.0, mb.verts.size()])  # KTPROF
	# ================= 1. KAT
	var Y1 := FH
	wall_d(17.0, -R, -4.0, Y1, FH, plaster, [-9.5], 2.2)
	wall_d(17.0, 4.0, R, Y1, FH, plaster, [9.5], 2.2)
	wall_x(-4.0, 17.0, R * 2.0, Y1, FH, plaster)
	wall_x(4.0, 17.0, R * 2.0, Y1, FH, plaster, [25.0], 2.0)
	wall_d(23.0, 4.0, R, Y1, FH, plaster)
	door_frame(-9.5, 17.0, true, 2.2, 2.7, Y1, dark, Color(0.95, 0.92, 0.84), true)
	door_frame(9.5, 17.0, true, 2.2, 2.7, Y1, dark, Color(0.95, 0.92, 0.84), true)
	door_frame(4.0, 25.0, false, 2.0, 2.7, Y1, dark, Color(0.95, 0.92, 0.84), true)
	wall_sign(-9.5, Y1 + 3.2, 16.85, 0.0, "会議室", Color(0.92, 0.88, 0.76), Color(0.15, 0.1, 0.08))
	wall_sign(9.5, Y1 + 3.2, 16.85, 0.0, "上忍待機所", Color(0.92, 0.88, 0.76), Color(0.15, 0.1, 0.08))
	wall_sign(3.85, Y1 + 3.2, 25.0, -90.0, "書庫", Color(0.92, 0.88, 0.76), Color(0.15, 0.1, 0.08))
	# koridor (d AD..17): banklar, saksılar, ANBU (makam merdiveni ağzında)
	F.bench(mb, fxf(-13.0, Y1, 15.6, 90.0), 1.6, wood, true)
	solid(-13.0, Y1 + 0.25, 15.6, 0.6, 0.5, 1.6)
	F.bench(mb, fxf(13.0, Y1, 15.6, -90.0), 1.6, wood, true)
	solid(13.0, Y1 + 0.25, 15.6, 0.6, 0.5, 1.6)
	for q in [[-3.3, 16.3], [3.3, 16.3]]:
		F.potted(mb, fxf(q[0], Y1, q[1]), 1.5, Color(0.6, 0.34, 0.22), "fern", absi(int(q[0] * 3)))
	person("keeper", 2.6, 18.6, -60.0, "ANBU Muhafız", ["Makama yalnız çağrılanlar çıkar.", "Silahını kınında tut."], {"y": Y1, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 1))})
	# toplantı odası (x -15..-4, d 17..): uzun masa d boyunca, iki yanda sandalyeler, başta komutan, harita panosu
	F.table(mb, fxf(-9.5, Y1, 22.6, 90.0), 4.4, 1.4, 0.76, wood)
	F.rug(mb, fxf(-9.5, Y1, 22.6), 3.0, 6.0, Color(0.45, 0.15, 0.12), Color(0.82, 0.7, 0.46))
	F.kakejiku(mb, fxf(-12.5, Y1 + 2.0, 17.1, 180.0), 1.6, 0.6, Color(0.3, 0.32, 0.36), "忍", room)
	solid(-9.5, Y1 + 0.38, 22.6, 1.4, 0.76, 4.4)
	for k in 3:
		for sx2 in [-1.0, 1.0]:
			var cd2 := 21.2 + k * 1.4
			F.chair(mb, fxf(-9.5 + sx2 * 1.05, Y1, cd2, -90.0 * sx2), wood, Color(0.3, 0.38, 0.28))
			seat(-9.5 + sx2 * 1.05, Y1 + 0.22, cd2, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
	F.chair(mb, fxf(-9.5, Y1, 25.4, 0.0), wood, red.darkened(0.2), true)
	seat(-9.5, Y1 + 0.22, 25.4, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
	person("sitter", -9.5, 25.4, 0.0, "Komutan", ["Sınır raporları kötü.", "Hokage-sama'ya bunu iletmeliyiz."], {"y": Y1})
	person("sitter", -10.55, 22.6, 90.0, "Jōnin", ["Takımlar yorgun, ama hazır."], {"y": Y1})
	person("sitter", -8.45, 21.2, -90.0, "Jōnin", ["Kuzey sınırında iz bulduk."], {"y": Y1})
	F.board(mb, fxf(-4.18, Y1 + 1.9, 22.6, -90.0), 3.0, 1.5, dark, 13)
	for q in [[-12.6, 18.3], [-5.0, 27.6]]:
		F.potted(mb, fxf(q[0], Y1, q[1]), 1.4, Color(0.42, 0.46, 0.52), "leafy", absi(int(q[1] * 7)))
	lamp(-9.5, Y1 + FH - 0.5, 22.6, Color(1.0, 0.92, 0.75), 1.1, 9.0, false)
	# jōnin bekleme odası (x 4..15, d 17..23): karşılıklı kanepeler + sehpa + kitaplık + saksı
	F.sofa(mb, fxf(9.3, Y1, 18.6, 180.0), 2.4, Color(0.3, 0.4, 0.36), wood)
	solid(9.3, Y1 + 0.25, 18.6, 2.6, 0.5, 0.9)
	F.sofa(mb, fxf(9.3, Y1, 21.9, 0.0), 2.4, Color(0.3, 0.4, 0.36), wood)
	solid(9.3, Y1 + 0.25, 21.9, 2.6, 0.5, 0.9)
	F.table(mb, fxf(9.3, Y1, 20.25), 1.6, 0.8, 0.42, wood)
	F.rug(mb, fxf(9.3, Y1, 20.25), 3.4, 2.4, Color(0.22, 0.3, 0.26), Color(0.8, 0.72, 0.52))
	F.kakejiku(mb, fxf(7.0, Y1 + 2.0, 22.9, 0.0), 1.5, 0.55, Color(0.36, 0.3, 0.24), "", room)
	F.kakejiku(mb, fxf(11.6, Y1 + 2.0, 22.9, 0.0), 1.5, 0.55, Color(0.36, 0.3, 0.24), "火", room)
	for q in 3:
		cy(8.8 + q * 0.4, Y1 + 0.48, 20.25, 0.09, 0.09, Color(0.85, 0.82, 0.74), 10)
	person("sitter", 8.6, 21.85, 0.0, "Jōnin", ["Görev listesi gelmedi daha.", "Bir sonraki görev uzun sürecek."], {"y": Y1})
	F.bookcase(mb, fxf(5.0, Y1, 21.6, 90.0), 1.6, 2.0, 0.4, wood, 21)
	F.potted(mb, fxf(12.9, Y1, 20.2), 1.4, Color(0.6, 0.34, 0.22), "aloe", 22)
	lamp(9.3, Y1 + FH - 0.5, 20.2, Color(1.0, 0.92, 0.75), 1.0, 8.0, false)
	# arşiv + şifre masası (x 4..~11, d 23..): ada kitaplıklar (sırt sırta), duvar dibinde dosya dolapları, çalışma masası
	# kitaplık sıraları kapıya (x=4) bakar (2026-12-03 kullanıcı: sırt sırta adada biri kapıya arkasını dönüyordu)
	F.bookcase(mb, fxf(6.9, Y1, 25.4, -90.0), 2.2, 2.4, 0.42, wood, 31)
	solid(6.9, Y1 + 1.2, 25.4, 0.45, 2.4, 2.2)
	F.bookcase(mb, fxf(9.0, Y1, 25.4, -90.0), 2.2, 2.4, 0.42, wood, 32)
	solid(9.0, Y1 + 1.2, 25.4, 0.45, 2.4, 2.2)
	for q in [[5.2, 23.5], [6.5, 23.5]]:
		F.cabinet(mb, fxf(q[0], Y1, q[1], 180.0), 1.2, 1.3, 0.5, wood, 2)
		solid(q[0], Y1 + 0.65, q[1], 1.2, 1.3, 0.5)
	F.desk(mb, fxf(9.8, Y1, 27.6, 0.0), 1.8, 0.85, wood, true, 33)
	solid(9.8, Y1 + 0.38, 27.6, 1.8, 0.76, 0.85)
	F.chair(mb, fxf(9.8, Y1, 28.5, 0.0), wood, Color(0.3, 0.32, 0.42))
	seat(9.8, Y1 + 0.22, 28.5, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
	person("sitter", 9.8, 28.5, 0.0, "Şifre Uzmanı", ["Bu mesajın anahtarı bende değil...", "Düşman şifresi çözüldü sayılır."], {"y": Y1})
	F.andon(mb, glow_mb, fxf(4.7, Y1, 28.2), 1.0)
	lamp(8.0, Y1 + FH - 0.5, 26.0, Color(1.0, 0.92, 0.75), 1.0, 8.0, false)
	lamp(0, Y1 + FH - 0.5, 15.0, Color(1.0, 0.9, 0.72), 1.0, 12.0, false)
	if OS.has_environment("KTIME"): print("KTP %s %.0f ms %d kose" % ["# ================= 2. KAT", (Time.get_ticks_usec() - _kt) / 1000.0, mb.verts.size()])  # KTPROF
	# ================= 2. KAT: salona bakan galeri (d AD..17.5) + makam holü (ortada) + danışmanlar odası (sol) + Hokage kütüphanesi (sağ)
	var Y2 := FH * 2.0
	railing([Vector2(-rx_end, AD), Vector2(rx_end, AD)], Y2, wood)
	wall_d(17.5, -R, -5.0, Y2, FH, plaster, [-10.0], 2.2)
	wall_d(17.5, 5.0, R, Y2, FH, plaster, [10.0], 2.2)
	wall_x(-5.0, 17.5, R * 2.0, Y2, FH, plaster)
	wall_x(5.0, 17.5, R * 2.0, Y2, FH, plaster)
	door_frame(-10.0, 17.5, true, 2.2, 2.7, Y2, dark, Color(0.95, 0.92, 0.84), true)
	door_frame(10.0, 17.5, true, 2.2, 2.7, Y2, dark, Color(0.95, 0.92, 0.84), true)
	wall_sign(-10.0, Y2 + 3.2, 17.35, 0.0, "相談役", Color(0.92, 0.88, 0.76), Color(0.15, 0.1, 0.08))
	wall_sign(10.0, Y2 + 3.2, 17.35, 0.0, "火影書庫", Color(0.92, 0.88, 0.76), Color(0.15, 0.1, 0.08))
	# galeri: salona bakan banklar, duvarda parşömenler, saksılar
	for sx5 in [-1.0, 1.0]:
		F.bench(mb, fxf(sx5 * 7.4, Y2, 16.8, 0.0), 2.0, wood, true)
		solid(sx5 * 7.4, Y2 + 0.25, 16.8, 2.0, 0.5, 0.6)
		F.kakejiku(mb, fxf(sx5 * 13.0, Y2 + 2.1, 17.38, 0.0), 1.6, 0.6, Color(0.32, 0.3, 0.36), "", room)
		F.potted(mb, fxf(sx5 * 4.4, Y2, 16.9), 1.5, Color(0.6, 0.34, 0.22), "fern", 60 + int(sx5))
	person("sitter", 7.0, 16.8, 0.0, "Bekleyen Jōnin", ["Hokage-sama çağırdı, sıramı bekliyorum.", "Buradan bütün salon görünüyor."], {"y": Y2})
	# makam holü: duvarlarda önceki Hokage portreleri (kalın yaldız çerçeve, tuval, yüz, kırmızı isim kuşağı)
	for k in 6:
		var sxp: float = -1.0 if k < 3 else 1.0
		var pdp: float = 19.6 + (k % 3) * 2.9
		var pb: Basis = Basis(Vector3.UP, deg_to_rad(-90.0 * sxp))
		var px3: float = sxp * 4.86
		mb.add_bevel(L(px3, Y2 + 2.1, pdp), Vector3(1.1, 1.4, 0.08), 0.02, Color(0.66, 0.52, 0.26), pb)
		mb.add_bevel(L(px3 - sxp * 0.05, Y2 + 2.15, pdp), Vector3(0.9, 1.1, 0.02), 0.004, [Color(0.36, 0.3, 0.26), Color(0.3, 0.32, 0.36), Color(0.34, 0.28, 0.3)][k % 3], pb)
		mb.add_bevel(L(px3 - sxp * 0.065, Y2 + 2.32, pdp), Vector3(0.34, 0.42, 0.01), 0.004, Color(0.86, 0.74, 0.6), pb)
		mb.add_bevel(L(px3 - sxp * 0.07, Y2 + 2.56, pdp), Vector3(0.42, 0.14, 0.01), 0.004, [Color(0.85, 0.85, 0.82), Color(0.2, 0.15, 0.12), Color(0.75, 0.55, 0.25)][k % 3], pb)   # Kage şapkası / saç
		mb.add_bevel(L(px3 - sxp * 0.07, Y2 + 1.55, pdp), Vector3(0.6, 0.12, 0.01), 0.002, red, pb)
	F.desk(mb, fxf(-3.4, Y2, 27.8, 0.0), 1.5, 0.8, wood, true, 41)
	solid(-3.4, Y2 + 0.38, 27.8, 1.5, 0.76, 0.8)
	F.chair(mb, fxf(-3.4, Y2, 28.6, 0.0), wood, red.darkened(0.2))
	seat(-3.4, Y2 + 0.22, 28.6, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
	person("sitter", -3.4, 28.6, 0.0, "Makam Sekreteri", ["Hokage-sama şu an meşgul... Yine de seni bekliyor.", "Kâğıt işi hiç bitmiyor."], {"y": Y2, "look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, false))})
	for sx3 in [-1.0, 1.0]:
		person("keeper", sx3 * 2.0, 29.0, 0.0, "ANBU Muhafız", ["Hokage-sama içeride. Saygılı ol.", "...", "Masaya fazla yaklaşma."], {"y": Y2, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, int(sx3 + 1.0)))})
	F.potted(mb, fxf(4.2, Y2, 28.0), 1.6, Color(0.42, 0.46, 0.52), "leafy", 51)
	F.andon(mb, glow_mb, fxf(3.4, Y2, 27.6), 1.1)
	door_frame(0.0, R * 2.0 - 0.1, true, 1.8, 2.4, Y2, dark, red.darkened(0.2))   # makamın kapı boşluğuyla aynı ölçü
	wall_sign(0.0, Y2 + 3.5, R * 2.0 - 0.32, 0.0, "火影", Color(0.95, 0.92, 0.85), red, 0.32)
	# danışmanlar odası (x -15..-5): kilim üstünde alçak masa, minderler, yere oturan iki danışman, parşömen, dolap, andon
	F.rug(mb, fxf(-10.0, Y2, 23.5), 3.6, 4.6, Color(0.3, 0.26, 0.2), Color(0.78, 0.66, 0.42))
	# danışmanlar (kanon: konsey masasında koltukta otururlar): masa + iki yanda kolçaklı sandalyeler, çay
	F.table(mb, fxf(-10.0, Y2, 23.5, 90.0), 2.6, 1.1, 0.76, wood.darkened(0.1))
	solid(-10.0, Y2 + 0.38, 23.5, 1.1, 0.76, 2.6)
	for k in 2:
		for sx7 in [-1.0, 1.0]:
			var cdz: float = 22.9 + k * 1.2
			F.chair(mb, fxf(-10.0 + sx7 * 1.05, Y2, cdz, -90.0 * sx7), wood, Color(0.45, 0.15, 0.12), true)
			seat(-10.0 + sx7 * 1.05, Y2 + 0.22, cdz, 0.46, 0.44, 0.46)   # oturak katı
	cy(-10.2, Y2 + 0.81, 22.9, 0.09, 0.1, Color(0.82, 0.8, 0.72), 10)
	cy(-9.8, Y2 + 0.81, 24.1, 0.09, 0.1, Color(0.82, 0.8, 0.72), 10)
	person("sitter", -11.05, 22.9, 90.0, "Danışman", ["Köyün geleceği sabırla korunur.", "Genç Kage'ler hep aceleci olur."], {"y": Y2})
	person("sitter", -8.95, 24.1, -90.0, "Danışman", ["Diğer köylerle anlaşma zor ama gerekli.", "Kök birliğinden haber yok."], {"y": Y2})
	F.kakejiku(mb, fxf(-5.12, Y2 + 2.1, 23.5, -90.0), 1.8, 0.65, Color(0.28, 0.3, 0.26), "和", room)
	F.cabinet(mb, fxf(-13.0, Y2, 18.1, 180.0), 1.4, 1.2, 0.5, wood, 3)
	solid(-13.0, Y2 + 0.6, 18.1, 1.4, 1.2, 0.5)
	F.andon(mb, glow_mb, fxf(-7.0, Y2, 28.0), 1.1)
	F.potted(mb, fxf(-12.8, Y2, 26.5), 1.4, Color(0.58, 0.56, 0.52), "aloe", 61)
	lamp(-10.0, Y2 + FH - 0.6, 23.5, Color(1.0, 0.88, 0.68), 0.9, 8.0, false)
	# Hokage kütüphanesi (x 5..15): duvar boyu kitaplıklar, okuma masası + sandalyeler, kütüphaneci
	for q in [[5.25, 19.5, 90.0], [5.25, 22.1, 90.0], [5.25, 24.7, 90.0], [7.0, 17.78, 180.0], [13.0, 17.78, 180.0]]:
		F.bookcase(mb, fxf(q[0], Y2, q[1], q[2]), 2.2 if q[2] == 90.0 else 1.8, 2.5, 0.42, wood, int(q[1] * 13 + q[0]))
	solid(5.25, Y2 + 1.25, 22.1, 0.5, 2.5, 7.4)
	F.rug(mb, fxf(10.5, Y2, 23.5), 3.6, 4.4, Color(0.18, 0.24, 0.36), Color(0.82, 0.74, 0.5))
	F.table(mb, fxf(10.5, Y2, 23.5, 90.0), 3.0, 1.2, 0.76, wood)
	solid(10.5, Y2 + 0.38, 23.5, 1.2, 0.76, 3.0)
	for k in 2:
		for sx6 in [-1.0, 1.0]:
			F.chair(mb, fxf(10.5 + sx6 * 0.95, Y2, 22.8 + k * 1.4, -90.0 * sx6), wood, Color(0.22, 0.28, 0.4))
			seat(10.5 + sx6 * 0.95, Y2 + 0.22, 22.8 + k * 1.4, 0.46, 0.44, 0.46)   # oturak katı: oturan ışınla buna oturur
	person("sitter", 11.45, 22.8, -90.0, "Kütüphaneci", ["Bu raflar köyün tüm kayıtlarını tutar.", "Yasaklı parşömenler burada değil, merak etme."], {"y": Y2})
	for q in 3:
		_lf().blob(mb, L(10.4 + q * 0.12, Y2 + 0.8, 23.2 + q * 0.3), Vector3(0, 0, 1).rotated(Vector3.UP, q * 0.7), 0.4, [0.03, 0.035, 0.035, 0.03], Color(0.9, 0.84, 0.66), 10)
	F.andon(mb, glow_mb, fxf(13.6, Y2, 27.0), 1.1)
	F.potted(mb, fxf(13.4, Y2, 20.0), 1.4, Color(0.42, 0.46, 0.52), "leafy", 62)
	lamp(10.5, Y2 + FH - 0.6, 23.5, Color(1.0, 0.9, 0.72), 1.0, 9.0, false)
	lamp(0, Y2 + 3.4, 19.0, Color(1.0, 0.9, 0.72), 1.2, 14.0, false)
	if OS.has_environment("KTIME"): print("KTP %s %.0f ms %d kose" % ["# ================= makam (ken", (Time.get_ticks_usec() - _kt) / 1000.0, mb.verts.size()])  # KTPROF
	# ================= makam (kendi kurucusu; origin 2. kata ve arka kapının ardına)
	var keep_o := origin
	origin = L(0, Y2, R * 2.0)
	upper_shell = true
	_hokage_office(vid)
	upper_shell = false
	origin = keep_o


## Muhafız görünümünden silahı kaldır (içeride dövüş duruşunda beklemesin: silahlı ninja köylü kalıbında hazır duruşa geçiyordu)
## Döner merdiven (ışık kuyusunun içinde): merkez (cx, cd), y0'dan başlar, her tur `rise` yükselir, turns tur. a0: başlangıç açısı (derece,
## (x, d) = (cos, sin)); basamaklar r_in..r_out. Görsel: pahlı taş basamak + alt yüz + orta sütun + dış korkuluk. Çarpışma: her basamak
## altında eğimli döndürülmüş kutu (sarmal rampa: basamakta takılmaz).
func spiral_stair(cx: float, cd: float, y0: float, rise: float, turns: float, r_in: float, r_out: float, a0: float, stone: Color, rail: Color) -> void:
	var per := 24
	var n := int(per * turns)
	var da := TAU / per
	var rm := (r_in + r_out) * 0.5
	var step_h := rise / per
	var slope := atan2(step_h, rm * da)
	cy(cx, y0 + rise * turns * 0.5, cd, r_in * 2.0, rise * turns + 0.4, stone.darkened(0.12), 20)
	solid(cx, y0 + rise * turns * 0.5, cd, r_in * 1.4, rise * turns, r_in * 1.4)
	var top := []
	for k in n:
		var a := deg_to_rad(a0) + da * (k + 0.5)
		var y := y0 + step_h * (k + 1)
		var bas := Basis(Vector3.UP, a + PI)
		# basamak genişliği dış kenarın yayına göre (2026-12-03 kullanıcı DUZELT: ortaya göre olunca dış kenarda basamak araları açılıyordu);
		# iç uçtaki fazlalık orta sütunun içinde kalır. Alt blok bir önceki basamağa kadar iner (aradan boşluk görünmez)
		mb.add_bevel(L(cx + cos(a) * rm, y - 0.05, cd + sin(a) * rm), Vector3(r_out - r_in, 0.1, r_out * da * 1.08), 0.02, stone.lightened(0.04 * (k % 2)), bas)
		mb.add_bevel(L(cx + cos(a) * rm, y - 0.05 - step_h, cd + sin(a) * rm), Vector3(r_out - r_in - 0.06, step_h * 2.0, r_out * da * 1.0), 0.01, stone.darkened(0.15), bas)
		col_box(cx + cos(a) * rm, y - step_h * 0.5 - 0.05, cd + sin(a) * rm, r_out - r_in, 0.12, rm * da * 1.15, Vector3(-rad_to_deg(slope), rad_to_deg(a + PI), 0))
		# 2026-12-03 (kullanıcı: "korkuluk tam kapıya denk gelmiş"): kat çıkışının (a0) önünde dış korkuluk kesilir
		var exit_gap: bool = absf(wrapf(rad_to_deg(a) - a0, -180.0, 180.0)) < 22.0 and k > 2
		if exit_gap:
			if top.size() > 1:
				_lf().tube(mb, top, top.map(func(_p): return Vector2(0.045, 0.035)), rail, 8, 1, true, true)
			top = []
			continue
		if k % 2 == 0:
			_lf().limb(mb, L(cx + cos(a) * (r_out - 0.08), y, cd + sin(a) * (r_out - 0.08)), L(cx + cos(a) * (r_out - 0.08), y + 0.95, cd + sin(a) * (r_out - 0.08)), 0.022, 0.018, rail.darkened(0.1), 6, 1.0)
		top.append(L(cx + cos(a) * (r_out - 0.08), y + 0.95, cd + sin(a) * (r_out - 0.08)))
	if top.size() > 1:
		_lf().tube(mb, top, top.map(func(_p): return Vector2(0.045, 0.035)), rail, 8, 1, true, true)
	# kat sahanlıkları (kullanıcı: "merdiven çok erken bitmiş"): her tur sonunda son basamaktan kat döşemesine (dış kenarın 1 m ötesine)
	# uzanan düz taş sahanlık; basamakla döşeme arasında boşluk / basamak kalmaz
	for t in range(1, int(turns) + 1):
		var ya := y0 + rise * t
		var aa := deg_to_rad(a0) - da * 0.5
		var sl_len := 1.5   # basamak bandının dış kenarından (son 0.3 m) kat döşemesine: basamakları örtmez, eşik çıkmaz
		var sl_c := r_out + 0.45
		var sl_w := r_out * da * 3.2
		mb.add_bevel(L(cx + cos(aa) * sl_c, ya - 0.06, cd + sin(aa) * sl_c), Vector3(sl_len, 0.12, sl_w), 0.02, stone.lightened(0.06), Basis(Vector3.UP, aa + PI))
		col_box(cx + cos(aa) * sl_c, ya - 0.06, cd + sin(aa) * sl_c, sl_len, 0.12, sl_w, Vector3(0, rad_to_deg(aa + PI), 0))


## Halka parapet (galeri kenarı): r yarıçaplı, th0..th1 açı (derece) arası alçak taş korkuluk + üst taş; açıklıklar ayrı çağrıyla
func ring_parapet(cx: float, cd: float, r: float, y: float, th0: float, th1: float, col: Color, h := 0.95) -> void:
	var n := maxi(2, int(absf(th1 - th0) / 8.0))
	for k in n:
		var a := deg_to_rad(lerpf(th0, th1, (k + 0.5) / n))
		var ln := r * deg_to_rad(absf(th1 - th0)) / n + 0.04
		bx(cx + cos(a) * r, y + h * 0.5, cd + sin(a) * r, ln, h, 0.22, col, true, Vector3(0, rad_to_deg(a) + 90.0, 0))
		bx(cx + cos(a) * r, y + h + 0.04, cd + sin(a) * r, ln, 0.08, 0.32, col.lightened(0.08), false, Vector3(0, rad_to_deg(a) + 90.0, 0))


## Radyal bölme duvarı (yuvarlak binada dilim odalar): açı th (derece), r0..r1 arası
func radial_wall(cx: float, cd: float, th: float, r0: float, r1: float, y: float, h: float, col: Color) -> void:
	var a := deg_to_rad(th)
	var rm := (r0 + r1) * 0.5
	bx(cx + cos(a) * rm, y + h * 0.5, cd + sin(a) * rm, r1 - r0, h, 0.22, col, true, Vector3(0, th, 0))


## Taş bank (Suna): pahlı taş gövde + renkli minder şeridi + arka yastıklar; oturak katı. yaw: oturanın baktığı yön
## (x, d)'deki kişi / sandalyenin (tx, td)'ye bakması için yaw (kişi yönü tanımı: 0 kapıya, yani -d'ye bakar)
func _face_to(x: float, d: float, tx: float, td: float) -> float:
	return rad_to_deg(atan2(tx - x, -(td - d)))


func stone_bench(x: float, d: float, yaw: float, w: float, stone: Color, pad: Color, y := 0.0) -> void:
	var F = LazyFx.g("Furni")
	var xf := fxf(x, y, d, yaw)
	F.bev(mb, xf, Vector3(0, 0.21, 0), Vector3(w, 0.42, 0.55), 0.05, stone)
	F.bev(mb, xf, Vector3(0, 0.75, -0.26), Vector3(w, 0.6, 0.12), 0.04, stone.lightened(0.04))
	var nc := maxi(1, int(w / 0.75))
	var cw := (w - 0.08) / nc
	for k in nc:
		var cx := -w * 0.5 + 0.04 + (k + 0.5) * cw
		var pk := pad.lightened(0.06 * (k % 2))
		# oturak minderi: kalın, yumuşak köşeli, ön kenarı hafif sarkık; çevresinde biye
		F.bev(mb, xf, Vector3(cx, 0.5, 0.03), Vector3(cw - 0.03, 0.13, 0.5), 0.055, pk)
		F.bev(mb, xf, Vector3(cx, 0.5, 0.285), Vector3(cw - 0.05, 0.02, 0.012), 0.004, pk.darkened(0.25))
		F.bev(mb, xf, Vector3(cx, 0.565, 0.04), Vector3(0.012, 0.004, 0.42), 0.001, pk.darkened(0.18))   # dikiş
		# sırt yastığı: dik, arkaya yaslı, kabarık
		var bxf := xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3(cx, 0.82, -0.14))
		F.bev(mb, bxf, Vector3.ZERO, Vector3(cw - 0.06, 0.46, 0.15), 0.065, pk.lightened(0.05))
		F.bev(mb, bxf, Vector3(0, 0, 0.078), Vector3(cw - 0.18, 0.3, 0.01), 0.004, pk.darkened(0.12))
	seat(x, y + 0.24, d, w if absf(sin(deg_to_rad(yaw))) < 0.7 else 0.55, 0.48, 0.55 if absf(sin(deg_to_rad(yaw))) < 0.7 else w)


## SUNA KULESİ (Kazekage binası: dışı alçak kaide üstünde dev soğan kubbe, bantlarda yarık pencereler, kubbeli revak; build_sites.gd).
## İçi kerpiç: ortada tavana dek açık ışık kuyusu ve içinde taş orta sütunu saran döner merdiven (her kat bir tur), tepede kubbe açıklığından
## inen güneş; zeminde kuyuyu saran sivri kemerli revak, önde kavisli taş kayıt tezgâhı + minderli taş banklar, arkada görev masası;
## 1. kat galeri + kavisli iç duvar + dilim odalar (kukla atölyesi, danışmanlar meclisi, arşiv nişleri); 2. kat kubbeli orta hol +
## muhafız odası + Kazekage portreli makam holü -> makam.
func _suna_tower(vid: String) -> void:
	var F = LazyFx.g("Furni")
	var R := 16.0
	var C := 16.0
	var FH := 4.6
	var sand := Color(0.86, 0.73, 0.55)
	var sand_d := Color(0.72, 0.58, 0.42)
	var stone := Color(0.78, 0.66, 0.5)
	var wood := Color(0.48, 0.32, 0.2)
	var floor_c := Color(0.74, 0.6, 0.44)
	var teal := Color(0.16, 0.45, 0.38)   # Suna perde / arma yeşili
	var red := Color(0.62, 0.2, 0.14)
	plain_shell = true
	no_ceiling = true
	open_back = true
	round_shell = true
	shell(R * 2.0, R * 2.0, FH * 4.2, sand, floor_c, false)
	var dp: Vector3 = door.get("out", door.get("pos", origin))
	var rc := Vector3(dp.x, 0.0, dp.z - 62.0)
	rc.y = Game.terrain_height(rc.x, rc.z)
	window_view(L(0, FH * 2.0 + 1.6, C), rc, Vector3(0, 0, 1), 58.0, 30.0)
	ring_wall(0, C, R, 0.0, FH, sand, sand_d, wood, [[270.0, 7.0]])
	ring_door_fill(0, C, R, 0.0, FH, 270.0, 7.0, 1.8, 2.4, sand)
	ring_wall(0, C, R, FH, FH, sand, sand_d, wood)
	ring_wall(0, C, R, FH * 2.0, FH, sand, sand_d, wood, [[90.0, 5.0]])
	# döşemeler: 1. ve 2. kat halka (ışık kuyusu r 4.5 açık), tavan halkası + orta kubbe
	var WR := 4.6
	ring_floor(0, C, WR, R + 0.2, 0.0, TAU, FH, sand_d, floor_c.lightened(0.04))
	ring_floor(0, C, WR, R + 0.2, 0.0, TAU, FH * 2.0, sand_d, floor_c)
	ring_floor(0, C, 8.0, R + 0.2, 0.0, TAU, FH * 3.0 + 0.24, sand.darkened(0.1), sand.darkened(0.08))
	F.dome_in(mb, fxf(0, FH * 3.0, C), 8.0, 4.2, sand.lightened(0.04), 2.0)
	cy(0, FH * 3.0 + 4.25, C, 4.4, 0.3, sand_d, 24)   # kubbe açıklığı bileziği
	for k in 16:   # kubbe kaburgaları
		var ak := TAU * k / 16.0
		var pts := []
		for q in 9:
			var aa := PI * 0.5 * q / 8.0
			var rr := maxf(2.1, 8.0 * cos(aa))
			pts.append(L(cos(ak) * rr * 0.985, FH * 3.0 + 4.2 * sin(aa) - 0.05, C + sin(ak) * rr * 0.985))
		_lf().tube(mb, pts, pts.map(func(_p): return Vector2(0.12, 0.09)), sand_d, 6, 1, true, true)
	# ışık kuyusu: döner merdiven (2 tur), tepeden güneş huzmesi, dipte kum bahçesi halkaları
	spiral_stair(0, C, 0.0, FH, 2.0, 1.1, 4.3, 270.0, stone, wood)
	lamp(0, FH * 3.0 + 3.0, C, Color(1.0, 0.94, 0.8), 2.2, 22.0, true)
	for q in 3:
		cy(0, 0.012 + q * 0.002, C, 9.0 - q * 1.6, 0.01, [sand_d, floor_c.lightened(0.1), sand_d.darkened(0.05)][q], 36)
	for lv in [FH, FH * 2.0]:   # kuyu kenarı taş parapet: merdiven çıkışı (270°) açık
		ring_parapet(0, C, WR, lv, 292.0, 608.0, sand_d)   # çıkış ağzı 248-292° (sahanlık + son basamaklar)
	# ================= ZEMİN KAT
	for k in 8:   # sivri kemerli revak (kuyunun çevresi); önde giriş ve merdiven ağzı açık
		var th := 22.5 + k * 45.0
		if absf(wrapf(th - 270.0, -180.0, 180.0)) < 30.0:
			continue
		var a := deg_to_rad(th)
		# kemer tepesi 4.4 m (eskiden 5.3 m: kat 4.6 m, tepeler 1. katın zemininden kemer parçası gibi çıkıyordu — 2026-12-03 duzelt2/3)
		F.arch(mb, Transform3D(Basis(Vector3.UP, a + PI * 0.5), L(cos(a) * 7.2, 0.0, C + sin(a) * 7.2)), 2.8, 2.0, 0.5, 0.55, sand.lightened(0.03), true)
		for sx in [-1.0, 1.0]:
			var pa: float = a + sx * atan2(1.65, 7.2)
			solid(cos(pa) * 7.2, 1.3, C + sin(pa) * 7.2, 0.5, 2.6, 0.5)
	# kayıt tezgâhı (sol ön, kavisli taş) + sekreter
	for k in 9:
		var a3 := deg_to_rad(206.0 + k * 4.4)
		var tx := cos(a3) * 11.0
		var td := C + sin(a3) * 11.0
		var bb := Basis(Vector3.UP, a3 + PI * 0.5)
		mb.add_bevel(L(tx, 0.52, td), Vector3(0.92, 1.04, 0.62), 0.05, stone, bb)
		mb.add_bevel(L(tx, 1.07, td), Vector3(0.96, 0.07, 0.8), 0.02, sand_d.darkened(0.15), bb)
		mb.add_bevel(L(cos(a3) * 10.66, 0.55, C + sin(a3) * 10.66), Vector3(0.6, 0.6, 0.02), 0.01, teal, bb)
		col_box(tx, 0.55, td, 0.92, 1.1, 0.7, Vector3(0, rad_to_deg(a3 + PI * 0.5), 0))   # blok başına kendi şeklinde çarpışma
	var sa := deg_to_rad(224.0)   # sekreter tezgâhın arkasında (dış tarafta), salona bakar
	var sx0: float = cos(sa) * 12.1
	var sd0: float = C + sin(sa) * 12.1
	F.chair(mb, fxf(sx0, 0.0, sd0, 46.0), wood, red)
	seat(sx0, 0.22, sd0, 0.46, 0.44, 0.46)
	person("sitter", sx0, sd0, 46.0, "Kule Sekreteri", ["Kazekage-sama ile görüşmek mi? Önce adını yazdır.", "Görev mi istiyorsun? Arkadaki görev masasına geç.", "Kum fırtınası çıkarsa kapılar kapanır."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	for q in [[-7.6, 8.9], [-8.6, 9.6]]:
		F.jar(mb, fxf(q[0], 1.1, q[1]), 0.5, Color(0.6, 0.38, 0.26), false)
	# bekleme (sağ ön): minderli taş banklar kuyuya bakar, alçak masa, çay
	stone_bench(9.6, 7.0, -55.0, 2.6, stone, teal)
	stone_bench(11.8, 11.2, -80.0, 2.6, stone, red.lightened(0.1))
	F.low_table(mb, fxf(9.2, 0.0, 9.6), 1.2, 0.7, wood, teal, 0)
	solid(9.2, 0.17, 9.6, 1.2, 0.34, 0.7)
	for q in 2:
		cy(9.0 + q * 0.4, 0.38, 9.6, 0.08, 0.08, Color(0.85, 0.8, 0.7), 10)
	person("sitter", 9.6, 7.0, -55.0, "Bekleyen Ninja", ["Kum fırtınası dinince sınıra dönüyorum.", "Burası serin, dışarısı fırın gibi."])
	# kule muhafızı (merdiven ağzında)
	person("keeper", 3.4, 9.6, 20.0, "Kule Muhafızı", ["Yukarı yalnız izinle çıkılır.", "Merdiven kuyudan döner."], {"look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 0))})
	# görev masası (arka): uzun taş-ahşap masa, memurlar, sıra bekleyen genin, pano
	var md := 25.0
	F.table(mb, fxf(0.0, 0.0, md), 6.0, 1.2, 0.76, wood)
	solid(0.0, 0.38, md, 6.0, 0.76, 1.2)
	F.rug(mb, fxf(0.0, 0.0, md - 0.4), 8.0, 4.0, Color(0.62, 0.22, 0.14), Color(0.92, 0.78, 0.48))
	for k in 3:
		var cxp := -2.2 + k * 2.2
		F.chair(mb, fxf(cxp, 0.0, md + 0.95, 0.0), wood, teal)
		seat(cxp, 0.22, md + 0.95, 0.46, 0.44, 0.46)
		person("sitter", cxp, md + 0.95, 0.0, "Görev Memuru", ["D rütbe: kervan korumak. C rütbe: vaha haritası.", "Rapor yazmadan görev bitmez.", "Çölde görev uzun sürer."])
	for k in 7:
		var px := -2.6 + k * 0.85
		for q in randi_range(2, 5):
			mb.add_bevel(L(px + randf_range(-0.05, 0.05), 0.77 + q * 0.012, md - 0.2), Vector3(0.28, 0.01, 0.38), 0.002, Color(0.95, 0.93, 0.86).darkened(0.04 * (q % 3)), Basis(Vector3.UP, randf_range(-0.12, 0.12)))
	act(0, md - 1.4, 2.4, "mission_board", "[F] Görev masası (görev al)")
	for q in [[-2.6, md - 1.8, 170.0], [-1.9, md - 2.2, 190.0], [-3.3, md - 2.3, 200.0]]:
		person("customer", q[0], q[1], q[2], "Genin", ["Sensei raporu veriyor, biz bekliyoruz.", "Yine mi kervan...", "Bu sefer C rütbe istiyoruz!"])
	F.board(mb, fxf(0.0, 2.1, 31.0, 0.0), 3.0, 1.5, wood, 21)
	wall_sign(0.0, 3.3, 30.95, 0.0, "任務", teal, Color(0.98, 0.95, 0.88), 0.3)
	# duvar halıları + küpler + kaktüsler (pencereler arasında, salona bakar)
	for th2 in [200.0, 340.0, 20.0, 160.0]:
		var a4 := deg_to_rad(th2)
		F.wall_rug(mb, Transform3D(Basis(Vector3.UP, a4 - PI * 0.5), L(cos(a4) * (R - 0.38), 2.4, C + sin(a4) * (R - 0.38))), 1.3, 1.9, [red, teal, Color(0.5, 0.3, 0.16), red.darkened(0.2)][int(th2) % 4], Color(0.92, 0.8, 0.52))
	for th3 in [235.0, 305.0, 60.0, 120.0, 180.0, 0.0]:
		var a5 := deg_to_rad(th3)
		F.jar(mb, fxf(cos(a5) * (R - 1.0), 0.0, C + sin(a5) * (R - 1.0)), 1.6, Color(0.64, 0.4, 0.26))
		F.cactus(mb, fxf(cos(a5 + 0.12) * (R - 1.2), 0.0, C + sin(a5 + 0.12) * (R - 1.2)), 1.2, int(th3))
	lamp(-8.0, FH - 0.6, 10.0, Color(1.0, 0.86, 0.62), 1.0, 10.0, false)
	lamp(8.0, FH - 0.6, 10.0, Color(1.0, 0.86, 0.62), 1.0, 10.0, false)
	lamp(0, FH - 0.6, md, Color(1.0, 0.88, 0.66), 1.4, 12.0, false)
	# ================= 1. KAT: galeri (r 4.6..8) + kavisli iç duvar + dilim odalar
	var Y1 := FH
	ring_wall(0, C, 8.0, Y1, FH, sand, sand_d, wood, [[90.0, 9.0], [210.0, 9.0], [330.0, 9.0]], false)
	for th4 in [30.0, 150.0, 270.0]:
		radial_wall(0, C, th4, 8.0, R, Y1, FH, sand)
	for dth in [90.0, 210.0, 330.0]:
		var ad := deg_to_rad(dth)
		F.arch(mb, Transform3D(Basis(Vector3.UP, ad + PI * 0.5), L(cos(ad) * 8.0, Y1, C + sin(ad) * 8.0)), 2.2, 2.3, 0.35, 0.4, sand_d, true)
		arch_wall_fill(0, C, 8.0, Y1, FH, dth, 9.0, 2.2, 2.3, 0.35, sand)
	wall_sign(cos(deg_to_rad(90.0)) * 7.75, Y1 + 3.6, C + sin(deg_to_rad(90.0)) * 7.75, 180.0, "傀儡部隊", sand.lightened(0.1), red.darkened(0.3))
	wall_sign(cos(deg_to_rad(210.0)) * 7.8, Y1 + 3.6, C + sin(deg_to_rad(210.0)) * 7.8, 30.0, "相談役", sand.lightened(0.1), red.darkened(0.3))
	wall_sign(cos(deg_to_rad(330.0)) * 7.8, Y1 + 3.6, C + sin(deg_to_rad(330.0)) * 7.8, -30.0, "書庫", sand.lightened(0.1), red.darkened(0.3))
	person("keeper", -3.2, 11.6, 30.0, "Kum Muhafızı", ["Merdivenden yukarısı makam katı.", "Kuyudan düşen kum her gün süpürülür."], {"y": Y1, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 1))})
	# kukla atölyesi (arka dilim 30°-150°): tezgâhlar, asılı kuklalar, parça rafları, kukla ustası
	for k in 5:
		var ap := deg_to_rad(55.0 + k * 17.5)
		F.puppet(mb, Transform3D(Basis(Vector3.UP, ap - PI * 0.5), L(cos(ap) * 12.5, Y1 + 0.9, C + sin(ap) * 12.5)), 0.9, Color(0.62, 0.48, 0.32), [Color(0.33, 0.32, 0.33), Color(0.26, 0.24, 0.25), Color(0.36, 0.35, 0.33)][k % 3], k)
		_lf().tube(mb, [L(cos(ap) * 12.5, Y1 + 3.3, C + sin(ap) * 12.5), L(cos(ap) * 12.5, Y1 + FH - 0.1, C + sin(ap) * 12.5)], [0.01, 0.01], Color(0.3, 0.2, 0.12), 4, 1)
	# tezgâh + usta atölyenin içinde (2026-12-03 kullanıcı duzelt4: halka duvarın önünde, galeride kapının ağzındaydı)
	var wd := 26.2
	F.table(mb, fxf(0.0, Y1, wd, 0.0), 3.2, 1.1, 0.8, wood)
	solid(0.0, Y1 + 0.4, wd, 3.2, 0.8, 1.1)
	F.puppet(mb, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3(0, 0, 1), PI * 0.5), L(-0.6, Y1 + 0.86, wd - 0.2)), 0.7, Color(0.62, 0.48, 0.32), Color(0.2, 0.22, 0.3), 21)
	for q in 6:   # tezgâhta parçalar: kollar, eklemler, aletler
		_lf().tube(mb, [L(0.6 + q * 0.18, Y1 + 0.83, wd - 0.3), L(0.75 + q * 0.18, Y1 + 0.83, wd + 0.15)], [0.025, 0.02], Color(0.6, 0.46, 0.3), 6, 1)
	F.chair(mb, fxf(0.4, Y1, wd + 0.9, 0.0), wood, teal)
	seat(0.4, Y1 + 0.22, wd + 0.9, 0.46, 0.44, 0.46)
	person("sitter", 0.4, wd + 0.9, 0.0, "Kukla Ustası", ["Her kukla bir parça ruh ister.", "Zehirli iğne bölmesi: dikkat et, dokunma.", "Chakra ipleri incelir, ustalık kalınlaşır."], {"y": Y1})
	F.cabinet(mb, fxf(-4.8, Y1, 23.6, 150.0), 1.4, 1.6, 0.5, wood, 3)
	F.cabinet(mb, fxf(4.8, Y1, 23.6, -150.0), 1.4, 1.6, 0.5, wood, 3)
	lamp(0.0, Y1 + FH - 0.6, 24.0, Color(1.0, 0.86, 0.62), 1.0, 10.0, false)
	# danışmanlar meclisi (sol ön dilim 150°-270°): halı üstünde alçak masa, minderler, iki danışman koltukta değil yerde değil: taş seki
	F.rug(mb, fxf(-10.0, Y1, 11.0, 30.0), 3.6, 4.4, red, Color(0.92, 0.78, 0.5))
	F.table(mb, fxf(-10.0, Y1, 11.0, 120.0), 2.4, 1.0, 0.76, wood)
	solid(-10.0, Y1 + 0.38, 11.0, 0.9, 0.76, 0.9)
	for sx in [-1.0, 1.0]:
		# 2026-12-03 kullanıcı ("sandalyeye oturmuyorlar"): sandalyeler masanın iki ucunda (1.6 m), kişi ve sandalye MASAYA bakar
		var cx2: float = -10.0 + sx * 1.6 * cos(deg_to_rad(30.0))
		var cd2: float = 11.0 + sx * 1.6 * sin(deg_to_rad(30.0))
		var face: float = _face_to(cx2, cd2, -10.0, 11.0)
		F.chair(mb, fxf(cx2, Y1, cd2, face), wood, red, true)
		seat(cx2, Y1 + 0.22, cd2, 0.46, 0.44, 0.46)
		person("sitter", cx2, cd2, face, "Danışman", ["Köy rüzgâr gibidir: yönünü bilen ayakta kalır.", "Daimyō ödeneği yine kısıldı."], {"y": Y1})
	F.wall_rug(mb, Transform3D(Basis(Vector3.UP, deg_to_rad(205.0) - PI * 0.5), L(cos(deg_to_rad(205.0)) * (R - 0.38), Y1 + 2.3, C + sin(deg_to_rad(205.0)) * (R - 0.38))), 1.5, 2.1, teal, Color(0.92, 0.8, 0.52))
	F.jar(mb, fxf(-12.6, Y1, 7.4), 1.4, Color(0.6, 0.4, 0.26))
	lamp(-10.0, Y1 + FH - 0.6, 11.0, Color(1.0, 0.86, 0.62), 0.9, 9.0, false)
	# arşiv (sağ ön dilim 270°-30°): duvara oyulmuş parşömen nişleri, okuma masası, arşivci
	for k in 5:
		var an := deg_to_rad(285.0 + k * 13.0)
		var nx := cos(an) * (R - 0.5)
		var nd := C + sin(an) * (R - 0.5)
		var nb := Basis(Vector3.UP, an - PI * 0.5)
		# duvara gömülü açık raf: koyu arka pano, yan dikmeler, raf tahtaları, önde yatık parşömen demetleri
		mb.add_bevel(L(nx, Y1 + 1.55, nd), Vector3(1.7, 2.9, 0.06), 0.01, sand_d.darkened(0.4), nb)
		for sxn in [-1.0, 1.0]:
			mb.add_bevel(L(nx, Y1 + 1.55, nd) + nb * Vector3(sxn * 0.85, 0, 0.2), Vector3(0.12, 2.95, 0.42), 0.02, sand_d, nb)
		for row in 4:
			mb.add_bevel(L(nx, Y1 + 0.18 + row * 0.9, nd) + nb * Vector3(0, 0, 0.2), Vector3(1.7, 0.08, 0.42), 0.02, sand_d.lightened(0.05), nb)
			if row == 3:
				continue
			# raf gözünde parşömen ruloları: uçları odaya bakan yığın (alt sıra 6, üstte 5, en üstte 3), kapak renkleri karışık
			var covers := [Color(0.92, 0.86, 0.7), Color(0.62, 0.22, 0.14), Color(0.25, 0.42, 0.36), Color(0.85, 0.76, 0.56), Color(0.3, 0.3, 0.4)]
			for st in 3:
				var nrow: int = [6, 5, 3][st]
				for q in nrow:
					if (q * 7 + row * 3 + k + st) % 9 == 0:
						continue   # eksik rulo (alınmış)
					var off: Vector3 = nb * Vector3((q - (nrow - 1) * 0.5) * 0.11, 0.0, 0.2)
					var pc: Vector3 = L(nx, Y1 + 0.27 + row * 0.9 + st * 0.095, nd) + off
					F.scroll(mb, pc, nb * Vector3(0, 0, 1), 0.34, 0.048, covers[(q + st * 2 + row + k) % 5])
	F.table(mb, fxf(9.8, Y1, 9.6, -30.0), 2.0, 0.9, 0.76, wood)
	solid(9.8, Y1 + 0.38, 9.6, 1.6, 0.76, 1.6)
	F.chair(mb, fxf(9.3, Y1, 10.5, -30.0), wood, teal)
	seat(9.3, Y1 + 0.22, 10.5, 0.46, 0.44, 0.46)
	person("sitter", 9.3, 10.5, -30.0, "Arşivci", ["Bu nişlerde Dördüncü Kazekage'den beri her kayıt durur.", "Kum her şeyi örter; kâğıt hatırlar."], {"y": Y1})
	for q in 3:
		_lf().blob(mb, L(9.9 + q * 0.15, Y1 + 0.8, 9.4 + q * 0.2), Vector3(1, 0, 0), 0.4, [0.03, 0.035, 0.035, 0.03], Color(0.92, 0.86, 0.7), 8)
	lamp(9.0, Y1 + FH - 0.6, 9.0, Color(1.0, 0.86, 0.62), 0.9, 9.0, false)
	# ================= 2. KAT: kubbeli orta hol + muhafız odası (ön) + makam holü (arka)
	var Y2 := FH * 2.0
	ring_wall(0, C, 8.0, Y2, FH, sand, sand_d, wood, [[90.0, 9.0], [270.0, 9.0]], false)
	radial_wall(0, C, 0.0, 8.0, R, Y2, FH, sand)
	radial_wall(0, C, 180.0, 8.0, R, Y2, FH, sand)
	for dth2 in [90.0, 270.0]:
		var ad2 := deg_to_rad(dth2)
		F.arch(mb, Transform3D(Basis(Vector3.UP, ad2 + PI * 0.5), L(cos(ad2) * 8.0, Y2, C + sin(ad2) * 8.0)), 2.2, 2.3, 0.35, 0.4, sand_d, true)
		arch_wall_fill(0, C, 8.0, Y2, FH, dth2, 9.0, 2.2, 2.3, 0.35, sand)
	# muhafız odası (ön): taş banklar, silah rafı (boş askı), kum saati
	stone_bench(-9.0, 5.2, 40.0, 2.4, stone, red, Y2)
	stone_bench(9.0, 5.2, -40.0, 2.4, stone, teal, Y2)
	person("sitter", -9.0, 5.2, 40.0, "Kum Muhafızı", ["Nöbet değişimi gece yarısı.", "Kazekage-sama'nın kumu bizden önce uyanır."], {"y": Y2})
	F.cabinet(mb, fxf(-11.5, Y2, 6.4, 62.0), 2.0, 1.2, 0.5, wood, 4)   # kapının önü boş kalsın (2026-12-03 kullanıcı)
	# silah askısı (kınlı kılıçlar + kunai kutusu), Suna su kabakları, çay masası, duvar halısı
	var rk_xf := fxf(-4.6, Y2, 2.2, 20.0)
	F.bev(mb, rk_xf, Vector3(0, 0.9, 0), Vector3(1.6, 0.08, 0.3), 0.02, wood)
	F.bev(mb, rk_xf, Vector3(0, 0.45, 0), Vector3(1.6, 0.08, 0.3), 0.02, wood)
	for sxr in [-1.0, 1.0]:
		F.bev(mb, rk_xf, Vector3(sxr * 0.75, 0.6, 0), Vector3(0.08, 1.2, 0.3), 0.02, wood.darkened(0.1))
	for q in 3:
		F.bev(mb, rk_xf * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-12.0)), Vector3(-0.45 + q * 0.45, 0.8, 0.12)), Vector3.ZERO, Vector3(0.07, 1.1, 0.05), 0.02, Color(0.15, 0.13, 0.12))
	for q in 3:
		var gq := fxf(4.2 + q * 0.55, Y2, 2.4 + (q % 2) * 0.3)
		F.jar(mb, gq, 1.0 + 0.15 * q, Color(0.72, 0.58, 0.42), false)
		_lf().blob(mb, gq * Vector3(0, 0.78 * (1.0 + 0.15 * q), 0), Vector3.UP, 0.12, [0.03, 0.045, 0.03], Color(0.5, 0.35, 0.2), 6)
	# çay köşesi muhafız bankının önünde (2026-12-03 kullanıcı: merdiven kemerinin ağzındaki masa yolu kesiyordu -> kenara)
	F.low_table(mb, fxf(-7.2, Y2, 3.4, 40.0), 1.4, 0.8, wood, teal, 0)
	solid(-7.2, Y2 + 0.17, 3.4, 1.2, 0.34, 1.2)
	for q in 3:
		cy(-7.5 + q * 0.3, Y2 + 0.38, 3.4 + q * 0.2, 0.08, 0.08, Color(0.85, 0.8, 0.7), 10)
	F.rug(mb, fxf(-7.6, Y2, 4.0, 40.0), 3.4, 2.6, red.darkened(0.1), Color(0.92, 0.78, 0.5))
	F.wall_rug(mb, Transform3D(Basis(Vector3.UP, deg_to_rad(250.0) - PI * 0.5), L(cos(deg_to_rad(250.0)) * (R - 0.38), Y2 + 2.3, C + sin(deg_to_rad(250.0)) * (R - 0.38))), 1.5, 2.1, teal, Color(0.92, 0.8, 0.52))
	person("keeper", 2.6, 4.0, 200.0, "Kum Muhafızı", ["Kabakta kum taşırız: su için değil.", "Burada nöbet tutulur, sohbet edilmez."], {"y": Y2, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 0))})
	F.cactus(mb, fxf(-5.0, Y2, 3.0), 1.3, 31)
	F.cactus(mb, fxf(5.0, Y2, 3.0), 1.3, 32)
	lamp(0, Y2 + FH - 0.6, 5.0, Color(1.0, 0.86, 0.62), 0.9, 10.0, false)
	# makam holü (arka): önceki Kazekage portreleri kavisli dış duvarda, sekreter, iki muhafız, kapı
	for k in 4:
		var ap2 := deg_to_rad(55.0 + k * 23.0)
		if absf(rad_to_deg(ap2) - 90.0) < 8.0:
			continue
		var pb2 := Basis(Vector3.UP, ap2 - PI * 0.5)
		var px4 := cos(ap2) * (R - 0.35)
		var pd4 := C + sin(ap2) * (R - 0.35)
		mb.add_bevel(L(px4, Y2 + 2.1, pd4), Vector3(1.1, 1.4, 0.08), 0.02, Color(0.66, 0.52, 0.26), pb2)
		mb.add_bevel(L(cos(ap2) * (R - 0.4), Y2 + 2.15, C + sin(ap2) * (R - 0.4)), Vector3(0.9, 1.1, 0.02), 0.004, [Color(0.36, 0.3, 0.26), Color(0.3, 0.32, 0.36)][k % 2], pb2)
		mb.add_bevel(L(cos(ap2) * (R - 0.42), Y2 + 2.3, C + sin(ap2) * (R - 0.42)), Vector3(0.34, 0.42, 0.01), 0.004, Color(0.86, 0.74, 0.6), pb2)
		mb.add_bevel(L(cos(ap2) * (R - 0.43), Y2 + 2.56, C + sin(ap2) * (R - 0.43)), Vector3(0.44, 0.16, 0.01), 0.004, Color(0.85, 0.85, 0.82), pb2)
		mb.add_bevel(L(cos(ap2) * (R - 0.42), Y2 + 1.55, C + sin(ap2) * (R - 0.42)), Vector3(0.6, 0.12, 0.01), 0.002, teal, pb2)
	F.desk(mb, fxf(-4.0, Y2, 27.4, 0.0), 1.6, 0.8, wood, true, 51)
	solid(-4.0, Y2 + 0.38, 27.4, 1.6, 0.76, 0.8)
	F.chair(mb, fxf(-4.0, Y2, 28.2, 0.0), wood, teal)
	seat(-4.0, Y2 + 0.22, 28.2, 0.46, 0.44, 0.46)
	person("sitter", -4.0, 28.2, 0.0, "Makam Sekreteri", ["Kazekage-sama içeride. Kumuna dikkat et.", "Rüzgâr ülkesinden mektuplar bitmiyor."], {"y": Y2, "look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, false))})
	for sx3 in [-1.0, 1.0]:
		person("keeper", sx3 * 2.0, 30.4, 0.0, "Kum Muhafızı", ["Kazekage-sama içeride. Saygılı ol.", "..."], {"y": Y2, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, int(sx3 + 1.0)))})
		F.jar(mb, fxf(sx3 * 3.4, Y2, 29.6), 1.5, Color(0.62, 0.4, 0.26))
	door_frame(0.0, R * 2.0 - 0.1, true, 1.8, 2.4, Y2, wood.darkened(0.2), teal)
	wall_sign(0.0, Y2 + 3.5, R * 2.0 - 0.32, 0.0, "風影", Color(0.95, 0.92, 0.85), teal, 0.32)
	lamp(0, Y2 + FH - 0.6, 26.0, Color(1.0, 0.86, 0.62), 1.0, 10.0, false)
	# ================= makam (kendi kurucusu; 2. katta arka kapının ardında)
	var keep_o := origin
	origin = L(0, Y2, R * 2.0)
	upper_shell = true
	_kazekage_office(vid)
	upper_shell = false
	origin = keep_o


## Yuvarlak binada karo döşeme: merkez (cx, cd), R içinde 2 m karolar; holes: [Rect2(x0, d0, w, h)] boşluklar (avlu, merdiven).
## Karo kenarları ızgaraya oturur (x: cx-R'den, d: cd-R'den 2 m adımla) -> boşluk kenarlarını bu ızgaraya göre seç.
func floor_tiles(cx: float, cd: float, R: float, y: float, holes: Array, col: Color, top: Color) -> void:
	var n := int(ceil(R * 2.0 / 2.0)) + 1
	for i in n:
		for j in n:
			var x := cx - R + 1.0 + i * 2.0
			var d := cd - R + 1.0 + j * 2.0
			if Vector2(x - cx, d - cd).length() > R + 0.9:
				continue
			var skip := false
			for h in holes:
				if (h as Rect2).has_point(Vector2(x, d)):
					skip = true
					break
			if skip:
				continue
			bx(x, y - 0.12, d, 2.02, 0.24, 2.02, col, true)
			bx(x, y + 0.005, d, 2.0, 0.01, 2.0, top.darkened(0.04 * ((i + j) % 2)))


## KİRİ KULESİ (Mizukage binası: geniş alçak silindir, tepede 36 pencereli kızıl taç bandı, çatı bahçesi, kemerli kapı; build_sites.gd).
## İçi taş + su + koyu ahşap, simetrik çekirdek: zeminde uzun yansıma havuzu (nilüfer, basamak taşları), solda düz taş kayıt tezgâhı,
## sağda Yedi Kılıç Ustası duvarı (yedi efsanevi kılıç kendi biçimiyle), arkada görev masası, iki yanda düz taş merdiven; 1. kat havuzun
## üstünde açık avlu + korkuluklu galeri, arkada Av Ninjaları (Oinin) bürosu ve danışmanlar odası; 2. kat sık pencereli panoramik halka
## koridor + ortada tavan ışıklı taş bahçe -> Mizukage makamı.
func _kiri_tower(vid: String) -> void:
	var F = LazyFx.g("Furni")
	var R := 17.0
	var C := 17.0
	var FH := 4.8
	var stone := Color(0.62, 0.64, 0.66)
	var stone_d := Color(0.44, 0.46, 0.5)
	var plaster := Color(0.78, 0.8, 0.8)
	var wood := Color(0.26, 0.2, 0.18)
	var crown := Color(0.5, 0.27, 0.27)
	var blue := Color(0.2, 0.4, 0.55)
	var water := Color(0.12, 0.3, 0.34)
	var floor_c := Color(0.5, 0.48, 0.46)
	plain_shell = true
	no_ceiling = true
	open_back = true
	round_shell = true
	shell(R * 2.0, R * 2.0, FH * 3.0, plaster, floor_c, false)
	var dp: Vector3 = door.get("out", door.get("pos", origin))
	var rc := Vector3(dp.x, 0.0, dp.z - 50.0)
	rc.y = Game.terrain_height(rc.x, rc.z)
	window_view(L(0, FH * 2.0 + 1.6, C), rc, Vector3(0, 0, 1), 46.0, 40.0)
	ring_wall(0, C, R, 0.0, FH, plaster, stone_d, wood, [[270.0, 7.0]], true, 2, [[90.0, 8.0], [0.0, 16.0]])   # görev panosu + kılıç duvarı: pencere yok
	ring_door_fill(0, C, R, 0.0, FH, 270.0, 7.0, 1.8, 2.4, plaster)   # giriş kapısının yanlarındaki aralık (ARALIKVARKAPIDA)
	ring_wall(0, C, R, FH, FH, plaster, stone_d, wood)
	ring_wall(0, C, R, FH * 2.0, FH, plaster, crown.darkened(0.2), wood, [[90.0, 5.0]], true, 1)   # taç bandı: her panelde pencere (dıştaki 36 pencere)
	floor_tiles(0, C, R, FH, [Rect2(-5, 4, 10, 10), Rect2(-11, 14, 4, 10), Rect2(7, 14, 4, 10)], stone_d, floor_c)
	floor_tiles(0, C, R, FH * 2.0, [Rect2(-0.5, 24, 1, 8)], stone_d, floor_c)   # yalnız merdivenin üstü açık (d 24-32); iki yanı + üst sahanlık zemin
	bx(0, FH * 3.0 + 0.1, C, R * 2.0, 0.2, R * 2.0, plaster.darkened(0.15), true)
	for k in 10:   # tavan kirişleri (koyu ahşap, paralel)
		bx(-R + 1.5 + k * 3.4, FH * 3.0 - 0.15, C, 0.3, 0.3, R * 2.0, wood, false)
	# ================= ZEMİN: yansıma havuzu
	# havuz d 6-14 (2026-12-03 kullanıcı: girişte havuzun içinde doğuluyordu — giriş noktası d 4.5, havuz 3.8'de başlıyordu)
	bx(0, 0.18, 10.0, 7.0, 0.04, 8.0, water)
	bx(0, 0.2, 10.0, 6.6, 0.01, 7.6, water.lightened(0.12))
	for sx in [-1.0, 1.0]:
		bx(sx * 3.7, 0.2, 10.0, 0.5, 0.4, 8.9, stone, false)
		solid(sx * 3.7, 0.45, 10.0, 0.5, 0.9, 8.9)
	for sd in [-1.0, 1.0]:
		bx(0, 0.2, 10.0 + sd * 4.2, 7.9, 0.4, 0.5, stone, false)
		solid(0, 0.45, 10.0 + sd * 4.2, 7.9, 0.9, 0.5)
	for q in [[-1.6, 6.9, 0.5], [0.9, 7.6, 0.45], [-0.6, 9.4, 0.55], [1.5, 11.2, 0.5], [-1.2, 12.6, 0.45]]:   # basamak taşları
		cy(q[0], 0.24, q[1], q[2] * 2.0, 0.12, stone.lightened(0.1), 12)
	for q in [[2.2, 6.6, true], [-2.4, 7.4, false], [2.6, 9.8, true], [-2.1, 11.6, true], [1.0, 13.4, false], [-2.9, 13.0, false]]:
		F.lily(mb, fxf(q[0], 0.21, q[1]), 1.0, q[2])
	lamp(0, FH * 2.0 - 1.0, 9.0, Color(0.85, 0.92, 1.0), 1.6, 16.0, true)
	# kayıt tezgâhı (sol, düz taş + koyu ahşap tabla)
	F.bev(mb, fxf(-10.0, 0.0, 8.0, 90.0), Vector3(0, 0.55, 0), Vector3(4.6, 1.1, 0.8), 0.05, stone)
	F.bev(mb, fxf(-10.0, 0.0, 8.0, 90.0), Vector3(0, 1.13, 0), Vector3(4.8, 0.07, 1.0), 0.02, wood)
	for q in 4:
		F.bev(mb, fxf(-9.58, 0.0, 6.3 + q * 1.15, 90.0), Vector3(0, 0.58, 0), Vector3(0.8, 0.7, 0.02), 0.01, blue)
	solid(-10.0, 0.55, 8.0, 0.8, 1.1, 4.6)
	F.chair(mb, fxf(-11.1, 0.0, 8.0, 90.0), wood, blue)
	seat(-11.1, 0.22, 8.0, 0.46, 0.44, 0.46)
	person("sitter", -11.1, 8.0, 90.0, "Kule Sekreteri", ["Mizukage-sama ile görüşmek mi? Önce adını yazdır.", "Görev mi istiyorsun? Arkadaki görev masasına geç.", "Sis kalkınca görüş saatleri başlar."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	for q in 3:
		mb.add_bevel(L(-10.0, 1.17 + q * 0.012, 7.2), Vector3(0.3, 0.01, 0.4), 0.002, Color(0.95, 0.94, 0.9), Basis(Vector3.UP, randf_range(-0.15, 0.15)))
	# Yedi Kılıç Ustası duvarı (sağ): koyu ahşap pano, yedi levha + kılıç, üstte tabela, önde bank
	# (2026-12-03 kullanıcı anlamsiz.png: pano zeminin ortasında tek başına duruyordu -> sağ halka duvarın düz kısmına, 0° çevresi)
	F.bev(mb, fxf(16.3, 0.0, C, -90.0), Vector3(0, 2.2, 0), Vector3(8.6, 3.6, 0.2), 0.03, wood)
	for k in 7:
		var dk := C - 3.6 + k * 1.2
		F.bev(mb, fxf(16.18, 0.0, dk, -90.0), Vector3(0, 2.05, 0), Vector3(1.0, 2.6, 0.06), 0.02, wood.lightened(0.12))
		F.kiri_sword(mb, fxf(16.12, 2.05, dk, -90.0), k)
	wall_sign(16.1, 4.25, C, -90.0, "忍刀七人衆", Color(0.9, 0.92, 0.94), Color(0.12, 0.14, 0.2), 0.24)
	F.bench(mb, fxf(13.4, 0.0, C, 90.0), 2.4, wood.lightened(0.1), true)
	seat(13.4, 0.25, C, 0.6, 0.5, 2.4)
	person("sitter", 13.4, C - 0.5, 90.0, "Genç Kılıççı", ["Bir gün o kılıçlardan birini taşıyacağım.", "Kubikiribōchō kırılsa bile kan emip onarılır."])
	# kule muhafızı + görev masası (arka) + sıra bekleyen genin
	person("keeper", -6.6, 13.4, 30.0, "Kule Muhafızı", ["Yukarı yalnız izinle çıkılır.", "Havuza basma: Mizukage-sama'nın nilüferleri."], {"look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 0))})
	var md := 27.0
	F.table(mb, fxf(0.0, 0.0, md), 6.0, 1.2, 0.76, wood)
	solid(0.0, 0.38, md, 6.0, 0.76, 1.2)
	F.rug(mb, fxf(0.0, 0.0, md - 0.4), 8.0, 4.0, blue.darkened(0.2), Color(0.85, 0.88, 0.9))
	for k in 3:
		var cxp := -2.2 + k * 2.2
		F.chair(mb, fxf(cxp, 0.0, md + 0.95, 0.0), wood, blue)
		seat(cxp, 0.22, md + 0.95, 0.46, 0.44, 0.46)
		person("sitter", cxp, md + 0.95, 0.0, "Görev Memuru", ["D rütbe: ağ onarmak. C rütbe: tüccar gemisine refakat.", "Rapor yazmadan görev bitmez.", "Sis gününde görev ertelenmez."])
	for k in 7:
		var px := -2.6 + k * 0.85
		for q in randi_range(2, 5):
			mb.add_bevel(L(px + randf_range(-0.05, 0.05), 0.77 + q * 0.012, md - 0.2), Vector3(0.28, 0.01, 0.38), 0.002, Color(0.95, 0.94, 0.9).darkened(0.04 * (q % 3)), Basis(Vector3.UP, randf_range(-0.12, 0.12)))
	act(0, md - 1.4, 2.4, "mission_board", "[F] Görev masası (görev al)")
	for q in [[-2.6, md - 1.8, 170.0], [-1.9, md - 2.2, 190.0], [-3.3, md - 2.3, 200.0]]:
		person("customer", q[0], q[1], q[2], "Genin", ["Sensei raporu veriyor, biz bekliyoruz.", "Yine mi balık ağı...", "Bu sefer C rütbe istiyoruz!"])
	F.board(mb, fxf(0.0, 2.1, 33.6, 0.0), 3.0, 1.5, wood, 31)
	wall_sign(0.0, 3.3, 33.55, 0.0, "任務", blue, Color(0.95, 0.96, 0.98), 0.3)
	for sx in [-1.0, 1.0]:   # düz taş merdivenler (iki yan), ahşap korkuluk
		# arkadan öne çıkar: üst uç galeriye (d 14) varır (2026-12-03 kullanıcı: üst uç 1. kat odalarının kapısına çıkıyordu)
		F.stairs(mb, fxf(sx * 9.0, 0.0, 24.0, 0.0), 2.2, 10.0, FH, stone_d.lightened(0.1), [-1.0, 1.0])
		ramp_col(sx * 9.0, 14.0, FH, 24.0, 0.0, 2.2)
		F.potted(mb, fxf(sx * 6.4, 0.0, 14.6), 1.5, Color(0.4, 0.44, 0.5), "leafy", 70 + int(sx))
		F.potted(mb, fxf(sx * 13.0, 0.0, 22.0), 1.4, Color(0.4, 0.44, 0.5), "fern", 72 + int(sx))
	lamp(-10.0, FH - 0.6, 8.0, Color(0.9, 0.94, 1.0), 0.9, 9.0, false)
	lamp(13.0, FH - 0.6, C, Color(0.9, 0.94, 1.0), 0.9, 9.0, false)
	lamp(0, FH - 0.6, md, Color(0.95, 0.95, 1.0), 1.4, 12.0, false)
	# ================= 1. KAT: avlu galerisi + arka odalar
	var Y1 := FH
	railing([Vector2(-5, 4), Vector2(-5, 14), Vector2(5, 14), Vector2(5, 4)], Y1, wood)
	railing([Vector2(-5, 4), Vector2(5, 4)], Y1, wood)
	for sx2 in [-1.0, 1.0]:
		railing([Vector2(sx2 * 7, 14), Vector2(sx2 * 7, 24)], Y1, wood)
		railing([Vector2(sx2 * 11, 14), Vector2(sx2 * 11, 24)], Y1, wood)
		F.bench(mb, fxf(sx2 * 13.5, Y1, 9.0, -90.0 * sx2), 2.0, wood.lightened(0.1), true)
		seat(sx2 * 13.5, Y1 + 0.25, 9.0, 0.6, 0.5, 2.0)
		F.potted(mb, fxf(sx2 * 6.2, Y1, 3.2), 1.4, Color(0.4, 0.44, 0.5), "fern", 80 + int(sx2))
	person("sitter", 13.5, 9.0, -90.0, "Bekleyen Jōnin", ["Avludan su sesi gelir, sinirleri yatıştırır.", "Mizukage-sama toplantıda."], {"y": Y1})
	# oda kapıları koridor şeridinde (x ±4.5): ±9.5'te merdiven boşluğuna açılıyordu
	wall_d(24.0, -R, -2.0, Y1, FH, plaster, [-4.5], 2.2)
	wall_d(24.0, 2.0, R, Y1, FH, plaster, [4.5], 2.2)
	wall_x(-2.0, 24.0, R * 2.0, Y1, FH, plaster)
	wall_x(2.0, 24.0, R * 2.0, Y1, FH, plaster)
	door_frame(-4.5, 24.0, true, 2.2, 2.7, Y1, wood, plaster, true)
	door_frame(4.5, 24.0, true, 2.2, 2.7, Y1, wood, plaster, true)
	wall_sign(-4.5, Y1 + 3.2, 23.85, 0.0, "追い忍部隊", Color(0.9, 0.92, 0.94), Color(0.12, 0.14, 0.2))
	wall_sign(4.5, Y1 + 3.2, 23.85, 0.0, "相談役", Color(0.9, 0.92, 0.94), Color(0.12, 0.14, 0.2))
	# Av Ninjaları bürosu (sol arka): duvarda maskeler, kaçak haritası panosu, iz kayıt masası, iki av ninjası
	for k in 6:
		F.oinin_mask(mb, fxf(-2.25, Y1 + 1.6 + (k % 2) * 0.5, 25.6 + int(k / 2) * 1.6, -90.0), 1.3, [Color(0.95, 0.95, 0.93), Color(0.9, 0.92, 0.95)][k % 2])
	F.board(mb, fxf(-13.6, Y1 + 1.9, 24.25, 180.0), 3.0, 1.5, wood, 41)   # kapının üstünde değil yanında (buneorospuevladi.png)
	F.desk(mb, fxf(-9.5, Y1, 29.0, 0.0), 2.0, 0.9, wood, true, 42)
	solid(-9.5, Y1 + 0.38, 29.0, 2.0, 0.76, 0.9)
	F.chair(mb, fxf(-9.5, Y1, 29.9, 0.0), wood, blue)
	seat(-9.5, Y1 + 0.22, 29.9, 0.46, 0.44, 0.46)
	person("sitter", -9.5, 29.9, 0.0, "Av Ninjası", ["Köyün sırrını taşıyan kaçak dönmez: cesedi bile.", "Kaçakların bedenleri burada mühürlenir."], {"y": Y1, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 2))})
	person("keeper", -12.6, 27.0, 60.0, "Av Ninjası", ["İz soğumadan çıkarız.", "..."], {"y": Y1, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 1))})
	F.cabinet(mb, fxf(-14.0, Y1, 26.0, 60.0), 1.2, 1.4, 0.5, wood, 2)
	lamp(-9.5, Y1 + FH - 0.6, 28.0, Color(0.85, 0.9, 1.0), 0.9, 9.0, false)
	# danışmanlar odası (sağ arka): halı, masa, koltuklar, parşömen, saksı
	F.rug(mb, fxf(9.5, Y1, 28.5), 3.6, 4.4, blue.darkened(0.25), Color(0.82, 0.85, 0.88))
	F.table(mb, fxf(9.5, Y1, 28.5, 90.0), 2.4, 1.0, 0.76, wood)
	solid(9.5, Y1 + 0.38, 28.5, 1.0, 0.76, 2.4)
	for k in 2:
		for sx3 in [-1.0, 1.0]:
			var cdz: float = 27.9 + k * 1.2
			F.chair(mb, fxf(9.5 + sx3 * 1.05, Y1, cdz, -90.0 * sx3), wood, crown, true)
			seat(9.5 + sx3 * 1.05, Y1 + 0.22, cdz, 0.46, 0.44, 0.46)
	person("sitter", 8.45, 27.9, 90.0, "Danışman", ["Kanlı Sis günleri geride kaldı... umarım.", "Diğer köyler bize hâlâ güvenmiyor."], {"y": Y1})
	person("sitter", 10.55, 29.1, -90.0, "Danışman", ["Kaçak sayısı azalırsa ittifak mümkün.", "Kılıç ustalarının yarısı kayıp."], {"y": Y1})
	F.kakejiku(mb, fxf(14.2, Y1 + 2.1, 26.0, -60.0), 1.6, 0.6, Color(0.25, 0.3, 0.36), "霧", room)
	F.potted(mb, fxf(13.0, Y1, 31.0), 1.4, Color(0.4, 0.44, 0.5), "leafy", 90)
	lamp(9.5, Y1 + FH - 0.6, 28.5, Color(0.9, 0.92, 1.0), 0.9, 9.0, false)
	# orta koridor + makam merdiveni (2. kata)
	F.stairs(mb, fxf(0.0, Y1, 24.0, 180.0), 2.0, 8.0, FH, stone_d.lightened(0.1), [-1.0, 1.0])
	ramp_col(0.0, 24.0, Y1, 32.0, FH * 2.0, 2.0)
	lamp(0, Y1 + FH - 0.6, 14.0, Color(0.9, 0.94, 1.0), 1.0, 12.0, false)
	# ================= 2. KAT: panoramik halka koridor + ortada taş bahçe
	var Y2 := FH * 2.0
	# merdiven boşluğu korkuluğu yalnız merdivenin iki yanında; üst uçta (d 32) sahanlık iki yana ve makam kapısına açık
	# (2026-12-03 kullanıcı buneaq/beyninisikiyim: merdiven iki yanı kapalı bir oluktan kapıya çıkıyordu)
	railing([Vector2(-1.05, 24), Vector2(-1.05, 32)], Y2, wood)
	railing([Vector2(1.05, 24), Vector2(1.05, 32)], Y2, wood)
	railing([Vector2(-1.05, 24), Vector2(1.05, 24)], Y2, wood)
	ring_wall(0, C, 9.0, Y2, FH, plaster, stone_d, wood, [[0.0, 9.0], [180.0, 9.0], [270.0, 9.0]], false)
	for th in [0.0, 180.0, 270.0]:
		var at := deg_to_rad(th)
		door_frame(cos(at) * 9.0, C + sin(at) * 9.0, absf(sin(at)) > 0.5, 2.2, 2.7, Y2, wood, plaster, true)
		ring_door_fill(0, C, 9.0, Y2, FH, th, 9.0, 2.2, 2.7, plaster)
	# taş bahçe: tırmıklı kum halkaları, üç kaya, bodur çam, tavan ışığı
	for q in 4:
		cy(0, Y2 + 0.012 + q * 0.002, C, 15.0 - q * 2.6, 0.01, [Color(0.82, 0.8, 0.74), Color(0.74, 0.72, 0.66)][q % 2], 40)
	for q in [[-2.0, C - 1.5, 1.1], [2.4, C + 1.2, 0.8], [0.6, C - 3.2, 0.6]]:
		_lf().blob(mb, L(q[0], Y2 + q[2] * 0.35, q[1]), Vector3.UP, q[2] * 0.8, [q[2] * 0.4, q[2] * 0.62, q[2] * 0.55, q[2] * 0.2], stone_d.lightened(0.05), 9)
	F.potted(mb, fxf(-4.6, Y2, C + 3.0), 2.2, stone_d, "leafy", 101)
	F.potted(mb, fxf(4.4, Y2, C - 3.6), 1.9, stone_d, "fern", 102)
	bx(0, FH * 3.0 + 0.05, C, 6.0, 0.12, 6.0, Color(0.85, 0.92, 1.0))
	lamp(0, FH * 3.0 - 0.5, C, Color(0.9, 0.95, 1.0), 1.4, 12.0, true)
	stone_bench(-5.6, C - 4.6, 35.0, 2.0, stone, blue, Y2)
	person("sitter", -5.6, C - 4.6, 35.0, "Su Rahibi", ["Sessizlik sisin dilidir.", "Kum taneleri gibi sabırlı ol."], {"y": Y2})
	# halka koridor: banklar pencerelere bakar, saksılar
	for th2 in [210.0, 330.0, 150.0, 30.0]:
		var a2 := deg_to_rad(th2)
		F.bench(mb, Transform3D(Basis(Vector3.UP, a2 - PI * 0.5), L(cos(a2) * 13.0, Y2, C + sin(a2) * 13.0)), 2.0, wood.lightened(0.1), true)
		F.potted(mb, fxf(cos(a2 + 0.2) * 15.4, Y2, C + sin(a2 + 0.2) * 15.4), 1.4, Color(0.4, 0.44, 0.5), "fern", int(th2))
	# makam kapısı önü: sekreter + iki muhafız
	F.desk(mb, fxf(-4.6, Y2, 31.2, -20.0), 1.5, 0.8, wood, true, 111)
	solid(-4.6, Y2 + 0.38, 31.2, 1.5, 0.76, 0.8)
	F.chair(mb, fxf(-4.9, Y2, 32.0, -20.0), wood, blue)
	seat(-4.9, Y2 + 0.22, 32.0, 0.46, 0.44, 0.46)
	person("sitter", -4.9, 32.0, -20.0, "Makam Sekreteri", ["Mizukage-sama içeride. Sakin ol.", "Sisli günlerde ziyaretçi az olur."], {"y": Y2, "look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, false))})
	for sx4 in [-1.0, 1.0]:
		person("keeper", sx4 * 2.0, 33.2, 0.0, "Sis Muhafızı", ["Mizukage-sama içeride. Saygılı ol.", "..."], {"y": Y2, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, int(sx4 + 1.0)))})
	door_frame(0.0, R * 2.0 - 0.1, true, 1.8, 2.4, Y2, wood, crown)
	wall_sign(0.0, Y2 + 3.5, R * 2.0 - 0.32, 0.0, "水影", Color(0.95, 0.96, 0.98), blue, 0.32)
	lamp(0, Y2 + FH - 0.6, 30.0, Color(0.9, 0.94, 1.0), 1.0, 10.0, false)
	# ================= makam
	var keep_o := origin
	origin = L(0, Y2, R * 2.0)
	upper_shell = true
	_mizukage_office(vid)
	upper_shell = false
	origin = keep_o


## Duvar boyu sarmal yol (Kumo): r_in..r_out bandında, a0'dan sweep derece boyunca y0'dan y0+rise'a yükselen geniş basamaklar;
## iç kenarda korkuluk (dış kenar duvar), altında eğimli çarpışma (sarmal rampa)
func wall_spiral(cx: float, cd: float, r_in: float, r_out: float, y0: float, rise: float, a0: float, sweep: float, stone: Color, rail: Color) -> void:
	var n := maxi(8, int(rise / 0.19))
	var da := deg_to_rad(sweep) / n
	var rm := (r_in + r_out) * 0.5
	var step_h := rise / n
	var slope := atan2(step_h, rm * da)
	var top := []
	for k in n:
		var a := deg_to_rad(a0) + da * (k + 0.5)
		var y := y0 + step_h * (k + 1)
		var bas := Basis(Vector3.UP, a + PI)
		mb.add_bevel(L(cx + cos(a) * rm, y - 0.06, cd + sin(a) * rm), Vector3(r_out - r_in, 0.12, rm * da * 1.06), 0.02, stone.lightened(0.04 * (k % 2)), bas)
		mb.add_bevel(L(cx + cos(a) * (r_in + 0.1), y - step_h * 0.5 - 0.06, cd + sin(a) * (r_in + 0.1)), Vector3(0.2, step_h + 0.1, rm * da), 0.01, stone.darkened(0.15), bas)
		col_box(cx + cos(a) * rm, y - step_h * 0.5 - 0.06, cd + sin(a) * rm, r_out - r_in, 0.12, rm * da * 1.1, Vector3(-rad_to_deg(slope), rad_to_deg(a + PI), 0))
		_lf().limb(mb, L(cx + cos(a) * (r_in + 0.08), y, cd + sin(a) * (r_in + 0.08)), L(cx + cos(a) * (r_in + 0.08), y + 0.95, cd + sin(a) * (r_in + 0.08)), 0.025, 0.02, rail.darkened(0.1), 6, 1.0)
		top.append(L(cx + cos(a) * (r_in + 0.08), y + 0.95, cd + sin(a) * (r_in + 0.08)))
	if top.size() > 1:
		_lf().tube(mb, top, top.map(func(_p): return Vector2(0.05, 0.04)), rail, 8, 1, true, true)
	# alt yüz (sarmal tavanı): basamakların altını kapatan eğik kaya bant
	var under := []
	for k in n + 1:
		var a2 := deg_to_rad(a0) + da * k
		under.append(L(cx + cos(a2) * rm, y0 + step_h * k - 0.25, cd + sin(a2) * rm))


## KUMO KULESİ (Raikage binası: kaya sütununun tepesinde dev mavi "ampul", sarı balkon bantları, cam kuşak; altta kayaya oyma revak).
## İçi: zemin kayaya oyulmuş salon (kaba kaya duvar, sarı 雷 madalyonu, antrenman köşesi: halter, ağırlık sehpası, yumruk direkleri),
## duvar boyu sarmal yol (dıştaki sarmal merdivenin içi: her kat yarım tur), 1. kat ipli dövüş minderli dojo + silah odası + savaş
## odası, 2. kat boydan boya pencereli Raikage bekleme salonu (ampulün cam kuşağı) ve kubbeli tavan -> makam.
func _kumo_tower(vid: String) -> void:
	var F = LazyFx.g("Furni")
	var R := 16.0
	var C := 16.0
	var FH := 5.0
	var rock := Color(0.42, 0.42, 0.44)
	var rock_l := Color(0.58, 0.57, 0.56)
	var white := Color(0.9, 0.9, 0.88)
	var blue := Color(0.27, 0.46, 0.64)
	var yel := Color(0.93, 0.76, 0.18)
	var wood := Color(0.36, 0.26, 0.18)
	var floor_c := Color(0.5, 0.5, 0.52)
	plain_shell = true
	no_ceiling = true
	open_back = true
	round_shell = true
	shell(R * 2.0, R * 2.0, FH * 3.0 + 4.6, rock, floor_c, false)
	var dp: Vector3 = door.get("out", door.get("pos", origin))
	var top_door: bool = dp.y - Game.terrain_height(dp.x, dp.z) > 60.0
	var rc := Vector3(dp.x, 0.0, dp.z - (22.0 if top_door else 64.0))
	rc.y = Game.terrain_height(rc.x, rc.z)
	window_view(L(0, FH * 2.0 + 1.6, C), rc, Vector3(0, 0, 1), 46.0, 314.0)
	# zemin: kaya (penceresiz), üst katlar beyaz + mavi lambri; 2. kat cam kuşak (her panel pencere)
	ring_wall(0, C, R, 0.0, FH, rock, rock.darkened(0.15), rock.darkened(0.3), [[270.0, 7.0]], false)
	ring_door_fill(0, C, R, 0.0, FH, 270.0, 7.0, 1.8, 2.4, rock)
	for k in 26:   # kaba kaya yüzü: duvar dibinde ve üstünde iri kaya kütleleri
		var ak := TAU * (k + 0.5) / 26.0
		if absf(wrapf(rad_to_deg(ak) - 270.0, -180.0, 180.0)) < 12.0:
			continue
		mb.add("boulder", L(cos(ak) * (R - 0.4), 0.7 + (k % 3) * 0.3, C + sin(ak) * (R - 0.4)), Vector3(2.6, 1.8 + (k % 2) * 0.6, 1.4), rock.lightened(0.04 * (k % 3)), Vector3(0, -rad_to_deg(ak), 0), k)
		mb.add("boulder", L(cos(ak + 0.1) * (R - 0.3), FH - 0.9, C + sin(ak + 0.1) * (R - 0.3)), Vector3(2.2, 1.4, 1.0), rock.darkened(0.06), Vector3(0, -rad_to_deg(ak), 0), k + 40)
	ring_wall(0, C, R, FH, FH, white, blue.darkened(0.1), blue.darkened(0.3))
	ring_wall(0, C, R, FH * 2.0, FH, white, blue.darkened(0.1), yel.darkened(0.2), [[90.0, 5.0]], true, 1)
	# sarmal yollar: zemin -> 1. kat (300° -> 480°), 1. kat -> 2. kat (120° -> 300°)
	wall_spiral(0, C, 12.8, R - 0.15, 0.0, FH, 300.0, 180.0, rock_l, yel.darkened(0.1))
	wall_spiral(0, C, 12.8, R - 0.15, FH, FH, 120.0, 180.0, white.darkened(0.15), yel.darkened(0.1))
	# döşemeler: iç disk tam; dış bantta sarmalın üst yarısının üstü açık (baş yüksekliği), kenarı korkuluklu
	for lv in [[FH, 120.0, 394.0, 394.0, 480.0], [FH * 2.0, 300.0, 574.0, 214.0, 300.0]]:
		ring_floor(0, C, 0.05, 12.8, 0.0, TAU, lv[0], rock.darkened(0.2), floor_c.lightened(0.06))
		ring_floor(0, C, 12.8, R + 0.2, deg_to_rad(lv[1]), deg_to_rad(lv[2]), lv[0], rock.darkened(0.2), floor_c.lightened(0.06))
		var arc := []
		for q in 9:
			var aq := deg_to_rad(lerpf(lv[3], lv[4], q / 8.0))
			arc.append(Vector2(cos(aq) * 12.7, C + sin(aq) * 12.7))
		railing(arc, lv[0], yel.darkened(0.1))
	F.dome_in(mb, fxf(0, FH * 3.0, C), R + 0.2, 4.4, white.darkened(0.06), 0.0)
	cy(0, FH * 3.0 + 4.2, C, 3.0, 0.3, yel, 24)
	# ================= ZEMİN: kaya salon
	for q in 4:   # 雷 madalyonu
		cy(0, 0.01 + q * 0.003, 8.0, 6.6 - q * 1.5, 0.01, [rock.darkened(0.2), yel, blue, white][q], 40)
	var md0 := Label3D.new()
	md0.text = "雷"
	md0.font = LazyFx.g("KageAttire")._font()
	md0.font_size = 96
	md0.pixel_size = 1.5 / 96.0
	md0.modulate = blue.darkened(0.3)
	md0.shaded = false
	room.add_child(md0)
	md0.global_position = L(0, 0.03, 8.0)
	md0.rotation = Vector3(-PI * 0.5, 0, 0)
	# kayıt tezgâhı (sol ön): beyaz taş + sarı bant + mavi tabla
	F.bev(mb, fxf(-8.0, 0.0, 6.0, 60.0), Vector3(0, 0.55, 0), Vector3(4.2, 1.1, 0.8), 0.05, white)
	F.bev(mb, fxf(-8.0, 0.0, 6.0, 60.0), Vector3(0, 0.9, 0.41), Vector3(4.2, 0.12, 0.02), 0.005, yel)
	F.bev(mb, fxf(-8.0, 0.0, 6.0, 60.0), Vector3(0, 1.13, 0), Vector3(4.4, 0.07, 1.0), 0.02, blue)
	col_box(-8.0, 0.55, 6.0, 4.2, 1.1, 0.8, Vector3(0, 60.0, 0))
	var sb := fwd2(60.0)
	F.chair(mb, fxf(-8.0 - sb.x * 1.0, 0.0, 6.0 - sb.y * 1.0, 60.0), wood, blue)
	seat(-8.0 - sb.x * 1.0, 0.22, 6.0 - sb.y * 1.0, 0.46, 0.44, 0.46)
	person("sitter", -8.0 - sb.x * 1.0, 6.0 - sb.y * 1.0, 60.0, "Kule Sekreteri", ["Raikage-sama ile görüşmek mi? Önce adını yazdır.", "Görev mi istiyorsun? Arkadaki görev masasına geç.", "Yukarı sarmaldan çıkılır: nefesin yeterse."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	# antrenman köşesi (sağ ön): halter + dambıl rafı, ağırlık sehpası, üç yumruk direği, ter havlusu askısı
	F.weights(mb, fxf(6.0, 0.0, 4.0, -30.0))
	F.gym_bench(mb, fxf(8.6, 0.0, 6.6, -30.0), blue)
	seat(8.6, 0.25, 6.6, 0.4, 0.5, 1.2)
	for q in 3:
		F.makiwara(mb, fxf(10.6 + q * 1.1, 0.0, 9.0 + q * 0.9, -60.0), 1.5)
		solid(10.6 + q * 1.1, 0.75, 9.0 + q * 0.9, 0.2, 1.5, 0.2)
	person("keeper", 9.4, 8.2, -60.0, "Antrenör", ["Kumo'da kas da teknik kadar önemlidir.", "Yüz şınav, sonra konuşuruz.", "Raikage-sama her sabah burada."])
	# kule muhafızı + görev masası (arka) + genin sırası + pano
	person("keeper", -4.0, 12.0, 20.0, "Kule Muhafızı", ["Yukarı yalnız izinle çıkılır.", "Sarmal yol makama kadar döner."], {"look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 0))})
	var md := 23.0
	F.table(mb, fxf(0.0, 0.0, md), 6.0, 1.2, 0.76, wood)
	solid(0.0, 0.38, md, 6.0, 0.76, 1.2)
	F.rug(mb, fxf(0.0, 0.0, md - 0.4), 8.0, 4.0, blue.darkened(0.2), yel)
	for k in 3:
		var cxp := -2.2 + k * 2.2
		F.chair(mb, fxf(cxp, 0.0, md + 0.95, 0.0), wood, blue)
		seat(cxp, 0.22, md + 0.95, 0.46, 0.44, 0.46)
		person("sitter", cxp, md + 0.95, 0.0, "Görev Memuru", ["D rütbe: dağ yolunu temizlemek. C rütbe: kervan refakati.", "Rapor yazmadan görev bitmez.", "Fırtına uyarısı var, dikkat."])
	act(0, md - 1.4, 2.4, "mission_board", "[F] Görev masası (görev al)")
	for q in [[-2.6, md - 1.8, 170.0], [-1.9, md - 2.2, 190.0], [-3.3, md - 2.3, 200.0]]:
		person("customer", q[0], q[1], q[2], "Genin", ["Sensei raporu veriyor, biz bekliyoruz.", "Yine mi dağ yolu...", "Bu sefer C rütbe istiyoruz!"])
	F.board(mb, fxf(0.0, 2.1, 29.6, 0.0), 3.0, 1.5, wood, 61)
	wall_sign(0.0, 3.3, 29.5, 0.0, "任務", blue, white, 0.3)
	for q in [[-5.0, 14.0], [5.0, 14.0], [-10.0, 20.0], [10.0, 20.0]]:   # mangal (kaya kâse + kor)
		cy(q[0], 0.45, q[1], 0.7, 0.18, Color(0.15, 0.15, 0.16), 12)
		cy(q[0], 0.2, q[1], 0.25, 0.4, Color(0.15, 0.15, 0.16), 8)
		gl("sphere", q[0], 0.6, q[1], Vector3(0.45, 0.15, 0.45), Color(1.0, 0.55, 0.2))
	lamp(0, FH - 0.6, 8.0, Color(1.0, 0.78, 0.5), 1.4, 14.0, true)
	lamp(0, FH - 0.6, md, Color(1.0, 0.85, 0.6), 1.2, 12.0, false)
	# ================= 1. KAT: dojo (orta) + silah odası (sol) + savaş odası (sağ)
	var Y1 := FH
	F.ring_mat(mb, fxf(0.0, Y1, 16.0), 6.4, blue.darkened(0.1), yel)
	solid(0.0, Y1 + 0.06, 16.0, 6.4, 0.12, 6.4)
	for sx in [-1.0, 1.0]:
		F.bench(mb, fxf(sx * 5.2, Y1, 16.0, -90.0 * sx), 2.6, wood.lightened(0.1), true)
		seat(sx * 5.2, Y1 + 0.25, 16.0, 0.6, 0.5, 2.6)
	person("keeper", -1.2, 16.2, 90.0, "Jōnin", ["Raiton zırhı: önce siniri, sonra kası hızlandır.", "Bir daha! Yavaş kaldın."], {"y": Y1 + 0.12})
	person("keeper", 1.2, 16.0, -90.0, "Genin", ["Hah... hah... bir tur daha...", "Bu yüzden Kumo ninjaları güçlü demek."], {"y": Y1 + 0.12})
	person("sitter", 5.2, 15.4, -90.0, "Bekleyen Ninja", ["Sıra bende. Isınıyorum.", "Darbe değil ritim, diyor sensei."], {"y": Y1})
	# silah odası (sol): duvar rafı kılıçlar + kunai kutuları + zırh mankeni
	for k in 5:
		var aw := deg_to_rad(150.0 + k * 13.0)
		var wx := cos(aw) * 12.2
		var wd := C + sin(aw) * 12.2
		var wb := Basis(Vector3.UP, aw - PI * 0.5)
		mb.add_bevel(L(wx, Y1 + 1.3, wd), Vector3(1.4, 2.4, 0.12), 0.02, wood, wb)
		for q in 3:
			mb.add_bevel(L(wx, Y1 + 1.3, wd) + wb * Vector3(-0.4 + q * 0.4, 0.0, 0.1), Vector3(0.07, 1.9, 0.04), 0.01, Color(0.18, 0.18, 0.2), wb * Basis(Vector3(0, 0, 1), 0.06 * (q - 1)))
	F.cabinet(mb, fxf(-11.0, Y1, 22.0, 120.0), 1.4, 1.2, 0.5, wood, 3)
	person("keeper", -9.6, 18.6, 120.0, "Silahçı", ["Kumo kılıçları şimşeği taşır: çelik iyi olmalı.", "Kınından çıkarma, burası dojo."], {"y": Y1})
	# savaş odası (sağ): harita masası (kilim üstünde dağ/vadi lekeleri), sandalyeler, pano
	F.table(mb, fxf(9.6, Y1, 16.0, 90.0), 3.0, 1.6, 0.8, wood)
	solid(9.6, Y1 + 0.4, 16.0, 1.6, 0.8, 3.0)
	F.rug(mb, Transform3D(Basis(Vector3.UP, PI * 0.5), L(9.6, Y1 + 0.8, 16.0)), 2.6, 1.4, Color(0.45, 0.55, 0.38), Color(0.85, 0.82, 0.7))
	for q in 5:
		_lf().blob(mb, L(9.2 + randf_range(-0.4, 0.4), Y1 + 0.84, 15.4 + q * 0.3), Vector3.UP, 0.08, [0.04, 0.07, 0.02], [Color(0.85, 0.2, 0.2), blue][q % 2], 6)
	for k in 2:
		for sx2 in [-1.0, 1.0]:
			var cz: float = 15.4 + k * 1.2
			F.chair(mb, fxf(9.6 + sx2 * 1.25, Y1, cz, -90.0 * sx2), wood, blue)
			seat(9.6 + sx2 * 1.25, Y1 + 0.22, cz, 0.46, 0.44, 0.46)
	person("sitter", 8.35, 15.4, 90.0, "Komutan", ["Kuzey geçidi kar altında: Iwa oradan gelemez.", "Fırtınalı günde saldırı yok."], {"y": Y1})
	person("sitter", 10.85, 16.6, -90.0, "Algı Ninjası", ["Chakra izleri vadiden geçiyor.", "Üç kişi... hayır, dört."], {"y": Y1})
	F.board(mb, fxf(12.4, Y1 + 1.9, 12.6, -45.0), 2.8, 1.4, wood, 62)
	lamp(0, Y1 + FH - 0.6, 16.0, Color(1.0, 0.92, 0.75), 1.2, 12.0, false)
	lamp(-9.0, Y1 + FH - 0.6, 18.0, Color(1.0, 0.9, 0.7), 0.8, 8.0, false)
	lamp(9.6, Y1 + FH - 0.6, 16.0, Color(1.0, 0.9, 0.7), 0.8, 8.0, false)
	# ================= 2. KAT: cam kuşak salonu (kubbe tavan) -> makam
	var Y2 := FH * 2.0
	F.rug(mb, fxf(0.0, Y2, 12.0), 7.0, 5.0, blue.darkened(0.15), yel)
	for q in [[-2.6, 10.0, 0.0], [2.6, 10.0, 0.0], [0.0, 14.6, 180.0]]:
		F.sofa(mb, fxf(q[0], Y2, q[1], q[2]), 2.4, blue.darkened(0.05), wood)
		seat(q[0], Y2 + 0.25, q[1], 2.6, 0.5, 0.9)
	F.table(mb, fxf(0.0, Y2, 12.2), 1.6, 0.8, 0.42, wood)
	for q in 3:
		cy(-0.4 + q * 0.4, Y2 + 0.48, 12.2, 0.09, 0.09, Color(0.88, 0.86, 0.8), 10)
	person("sitter", -2.6, 10.0, 0.0, "Bekleyen Jōnin", ["Raikage-sama ağırlık kaldırırken konuşulmaz.", "Bu pencereden bütün vadi görünüyor."], {"y": Y2})
	F.weights(mb, fxf(-8.0, Y2, 20.0, 60.0))
	F.gym_bench(mb, fxf(-6.4, Y2, 22.4, 60.0), yel.darkened(0.2))
	F.desk(mb, fxf(4.0, Y2, 27.6, 0.0), 1.6, 0.8, wood, true, 71)
	solid(4.0, Y2 + 0.38, 27.6, 1.6, 0.76, 0.8)
	F.chair(mb, fxf(4.0, Y2, 28.4, 0.0), wood, blue)
	seat(4.0, Y2 + 0.22, 28.4, 0.46, 0.44, 0.46)
	person("sitter", 4.0, 28.4, 0.0, "Makam Sekreteri", ["Raikage-sama içeride. Kapıyı çalma, masayı yine kırdı.", "Yeni masa siparişi... üçüncüsü bu ay."], {"y": Y2, "look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, false))})
	for sx4 in [-1.0, 1.0]:
		person("keeper", sx4 * 2.0, 29.4, 0.0, "Şimşek Muhafızı", ["Raikage-sama içeride. Saygılı ol.", "..."], {"y": Y2, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, int(sx4 + 1.0)))})
		F.potted(mb, fxf(sx4 * 6.0, Y2, 6.0), 1.6, Color(0.42, 0.46, 0.52), "leafy", 120 + int(sx4))
	door_frame(0.0, R * 2.0 - 0.1, true, 1.8, 2.4, Y2, blue.darkened(0.3), yel)
	wall_sign(0.0, Y2 + 3.5, R * 2.0 - 0.32, 0.0, "雷影", white, blue, 0.32)
	lamp(0, Y2 + FH - 0.6, 14.0, Color(1.0, 0.95, 0.85), 1.2, 14.0, false)
	lamp(0, Y2 + FH - 0.6, 26.0, Color(1.0, 0.95, 0.85), 0.9, 9.0, false)
	# ================= makam
	var keep_o := origin
	origin = L(0, Y2, R * 2.0)
	upper_shell = true
	_raikage_office(vid)
	upper_shell = false
	origin = keep_o


## IWA KULESİ (Tsuchikage binası: kaya tepesi üstünde yukarı daralan üç kademe taş davul, pencere kuşakları, basamaklı halka koni çatı).
## İçi kademeli: zeminde ortadaki iki kat yüksek boşluğu çevreleyen sekiz oyma taş sütunlu salon, taş fenerli yol, dikili taşlı kaya
## bahçesi, arkada 土 kabartması, taş blok tezgâh, görev masası; sol duvar boyu taş merdivenle 1. kat teras halkası (boşluğa bakan taş
## parapet, Patlatma Birliği karargâhı, danışmanlar odası); terasta kirişe paralel düz merdivenle daha dar üst davul (2. kat, dış kademe
## gibi), tavanı basamaklı koni çatının içi -> Tsuchikage makamı.
func _iwa_tower(vid: String) -> void:
	var F = LazyFx.g("Furni")
	var R := 17.0
	var C := 17.0
	var R2 := 12.0
	var FH := 5.0
	var stone := Color(0.6, 0.53, 0.45)
	var stone_d := Color(0.42, 0.36, 0.3)
	var stone_l := Color(0.72, 0.66, 0.58)
	var red := Color(0.58, 0.24, 0.17)
	var wood := Color(0.36, 0.24, 0.16)
	var floor_c := Color(0.52, 0.46, 0.4)
	plain_shell = true
	no_ceiling = true
	open_back = true
	round_shell = true
	shell(R * 2.0, R * 2.0, FH * 3.0 + 5.0, stone, floor_c, false)
	var dp: Vector3 = door.get("out", door.get("pos", origin))
	var top_door: bool = dp.y - Game.terrain_height(dp.x, dp.z) > 20.0
	var rc := Vector3(dp.x, 0.0, dp.z - (34.0 if top_door else 68.0))
	rc.y = Game.terrain_height(rc.x, rc.z)
	window_view(L(0, FH * 2.0 + 1.6, C), rc, Vector3(0, 0, 1), 31.0, 92.0)
	ring_wall(0, C, R, 0.0, FH, stone, stone_d, wood, [[270.0, 7.0]])
	ring_door_fill(0, C, R, 0.0, FH, 270.0, 7.0, 1.8, 2.4, stone)
	ring_wall(0, C, R, FH, FH, stone, stone_d, wood)
	ring_wall(0, C, R2, FH * 2.0, FH, stone_l, red.darkened(0.2), wood, [[90.0, 7.0]], true, 1)
	# döşemeler: 1. kat teras halkası (r 9.5..R; merdiven 1 boşluğu dış bantta 165°-215°), 2. kat dar davul (r < R2, merdiven 2 boşluğu)
	ring_floor(0, C, 9.5, 12.5, 0.0, TAU, FH, stone_d, floor_c.lightened(0.05))
	ring_floor(0, C, 12.5, R + 0.2, deg_to_rad(215.0), deg_to_rad(532.0), FH, stone_d, floor_c.lightened(0.05))   # boşluk 172-215: merdiven üst ucu d 19 = 172°
	floor_tiles(0, C, R2, FH * 2.0, [Rect2(-2, 25, 9, 2)], stone_d, floor_c)   # merdiven 2 boşluğu (x -2..7, d 25..27)
	ring_floor(0, C, R2, R + 0.2, 0.0, TAU, FH * 2.0 - 0.02, stone_d.darkened(0.1), stone_d)   # alt kademe tavanı (dış saçak); üstü 2. kat zemininden alçak: +0.24 iken makam kapısında 24 cm eşik oluyordu
	# basamaklı koni tavan (dıştaki halka çatının içi) + tepe feneri
	for k in 6:
		var rr := R2 - k * 1.8
		var yy := FH * 3.0 + k * 0.8
		ring_floor(0, C, maxf(0.3, rr - 1.9), rr + 0.1, 0.0, TAU, yy + 0.24, stone_l.darkened(0.04 * k), stone_l.darkened(0.04 * k))
		bx(0, yy - 0.1, C, 0.01, 0.01, 0.01, stone)
		for q in 24:   # kademe alnında taş bant
			var aq := TAU * (q + 0.5) / 24.0
			bx(cos(aq) * rr, yy - 0.4, C + sin(aq) * rr, rr * TAU / 24.0 + 0.05, 0.8, 0.2, stone_l.darkened(0.08 + 0.03 * k), false, Vector3(0, rad_to_deg(aq) + 90.0, 0))
	# ================= ZEMİN: sütunlu salon
	for k in 8:   # sekiz oyma taş sütun (iki kat boyu: 2. kat davulunu taşır)
		var ap := TAU * (k + 0.5) / 8.0
		var px := cos(ap) * 8.2
		var pd := C + sin(ap) * 8.2
		F.bev(mb, fxf(px, 0.0, pd), Vector3(0, FH, 0), Vector3(1.1, FH * 2.0, 1.1), 0.08, stone)
		for yb in [0.3, FH - 0.2, FH * 2.0 - 0.3]:
			F.bev(mb, fxf(px, 0.0, pd), Vector3(0, yb, 0), Vector3(1.4, 0.4, 1.4), 0.06, stone_d)
		for yb2 in [2.0, 3.0, 7.0, 8.0]:
			F.bev(mb, fxf(px, 0.0, pd), Vector3(0, yb2, 0), Vector3(1.16, 0.08, 1.16), 0.01, red.darkened(0.1))
		solid(px, FH, pd, 1.1, FH * 2.0, 1.1)
	ring_parapet(0, C, 9.5, FH, 0.0, 360.0, stone_d)
	for q in [[-2.2, 4.5], [2.2, 4.5], [-2.2, 10.5], [2.2, 10.5]]:   # taş fenerler (ana yol)
		F.toro(mb, glow_mb, fxf(q[0], 0.0, q[1]), 1.1, stone_l)
		solid(q[0], 0.4, q[1], 0.6, 0.8, 0.6)
	lamp(0, 1.6, 7.5, Color(1.0, 0.8, 0.5), 1.0, 9.0, false)
	# kaya bahçesi (merkez): tırmıklı çakıl halkaları + dikili taşlar
	for q in 3:
		cy(0, 0.012 + q * 0.002, C, 9.0 - q * 2.2, 0.01, [stone_l, stone_l.darkened(0.08)][q % 2], 36)
	for q in [[-1.2, C - 0.6, 1.6, 0.7], [1.0, C + 1.1, 1.1, 0.5], [0.4, C - 2.2, 0.8, 0.45], [-2.4, C + 1.6, 0.6, 0.4]]:
		_lf().blob(mb, L(q[0], q[2] * 0.5, q[1]), Vector3.UP, q[2], [q[3] * 0.7, q[3], q[3] * 0.85, q[3] * 0.4], stone_d.lightened(0.05), 7)
		solid(q[0], q[2] * 0.5, q[1], q[3] * 1.4, q[2], q[3] * 1.4)
	# 土 kabartması (arka duvar)
	F.bev(mb, fxf(0.0, 2.6, C + R - 0.45, 0.0), Vector3.ZERO, Vector3(3.6, 3.6, 0.3), 0.08, stone_d)
	_kj("土", L(0.0, 2.6, C + R - 0.66), 2.4, red, 0.0)
	# kayıt tezgâhı (sağ ön): tek taş blok + ahşap tabla, arkasında sekreter
	F.bev(mb, fxf(8.5, 0.0, 6.5, -55.0), Vector3(0, 0.55, 0), Vector3(3.6, 1.1, 1.0), 0.1, stone_d)
	F.bev(mb, fxf(8.5, 0.0, 6.5, -55.0), Vector3(0, 1.12, 0), Vector3(3.8, 0.08, 1.2), 0.02, wood)
	col_box(8.5, 0.55, 6.5, 3.6, 1.1, 1.0, Vector3(0, -55.0, 0))
	var sb := fwd2(-55.0)
	F.chair(mb, fxf(8.5 - sb.x * 1.05, 0.0, 6.5 - sb.y * 1.05, -55.0), wood, red)
	seat(8.5 - sb.x * 1.05, 0.22, 6.5 - sb.y * 1.05, 0.46, 0.44, 0.46)
	person("sitter", 8.5 - sb.x * 1.05, 6.5 - sb.y * 1.05, -55.0, "Kule Sekreteri", ["Tsuchikage-sama ile görüşmek mi? Önce adını yazdır.", "Görev mi istiyorsun? Arkadaki görev masasına geç.", "Taş merdiven solda: dizlerine dikkat."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	# bekleme (sol ön): taş banklar, kil saksılar
	stone_bench(-8.6, 5.6, 55.0, 2.4, stone_d, red)
	person("sitter", -8.6, 5.6, 55.0, "Bekleyen Ninja", ["Dağdan dönen devriye rapor bekliyor.", "Kayalar soğuk ama sağlam."])
	person("keeper", -11.0, 7.4, 60.0, "Kule Muhafızı", ["Yukarı yalnız izinle çıkılır.", "Merdiven sol duvardan çıkar."], {"look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, 0))})
	# görev masası (arka) + genin sırası + pano
	var md := 27.0
	F.table(mb, fxf(0.0, 0.0, md), 6.0, 1.2, 0.76, wood)
	solid(0.0, 0.38, md, 6.0, 0.76, 1.2)
	F.rug(mb, fxf(0.0, 0.0, md - 0.4), 8.0, 4.0, red.darkened(0.1), stone_l)
	for k in 3:
		var cxp := -2.2 + k * 2.2
		F.chair(mb, fxf(cxp, 0.0, md + 0.95, 0.0), wood, red)
		seat(cxp, 0.22, md + 0.95, 0.46, 0.44, 0.46)
		person("sitter", cxp, md + 0.95, 0.0, "Görev Memuru", ["D rütbe: taş ocağında yardım. C rütbe: maden kervanı.", "Rapor yazmadan görev bitmez.", "Toprak sabırlı olanı ödüllendirir."])
	act(0, md - 1.4, 2.4, "mission_board", "[F] Görev masası (görev al)")
	for q in [[-2.6, md - 1.8, 170.0], [-1.9, md - 2.2, 190.0], [-3.3, md - 2.3, 200.0]]:
		person("customer", q[0], q[1], q[2], "Genin", ["Sensei raporu veriyor, biz bekliyoruz.", "Yine mi taş taşımak...", "Bu sefer C rütbe istiyoruz!"])
	lamp(0, FH - 0.6, md, Color(1.0, 0.85, 0.6), 1.2, 12.0, false)
	lamp(0, FH * 2.0 - 1.0, C, Color(1.0, 0.85, 0.6), 1.5, 16.0, true)
	# merdiven 1: sol duvar boyu taş merdiven (d 9 -> 19), dış tarafta korkuluk yok (duvar), iç tarafta taş parapet
	F.stairs(mb, fxf(-14.0, 0.0, 9.0, 180.0), 2.2, 9.6, FH, stone_d.lightened(0.08), [1.0])
	ramp_col(-14.0, 9.0, 0.0, 18.6, FH + 0.012, 2.2)
	# üst sahanlık: halka döşemenin eğik kenarı son basamakta 12 cm'lik eşik bırakıyordu (yürüme sondası orada takıldı)
	bx(-14.0, FH - 0.108, 19.1, 2.2, 0.24, 1.0, floor_c.lightened(0.05), true)   # d 18.6'da rampanın bittiği yerde, aynı yükseklikte başlar
	var hole := []
	for q in 7:
		var aq2 := deg_to_rad(lerpf(172.0, 215.0, q / 6.0))
		hole.append(Vector2(cos(aq2) * 12.4, C + sin(aq2) * 12.4))
	railing(hole, FH, wood)
	# ================= 1. KAT: teras halkası
	var Y1 := FH
	# bölmeler dış bantta (r 12.5+): iç halka (9.5-12.5) kesintisiz koridor (2026-12-03 kullanıcı: "iki tarafa da duvar koymuşsun")
	radial_wall(0, C, 15.0, 12.5, R, Y1, FH, stone)
	radial_wall(0, C, 90.0, 12.5, R, Y1, FH, stone)
	radial_wall(0, C, 165.0, 12.5, R, Y1, FH, stone)
	# Patlatma Birliği karargâhı (sol arka 90°-165°): kil fıçıları, sandıklar, harita panosu, masa
	var ab := deg_to_rad(127.0)
	F.board(mb, Transform3D(Basis(Vector3.UP, ab - PI * 0.5), L(cos(ab) * (R - 0.5), Y1 + 1.9, C + sin(ab) * (R - 0.5))), 2.8, 1.4, wood, 81)
	for q in 5:
		var aq3 := deg_to_rad(100.0 + q * 12.0)
		F.clay_barrel(mb, fxf(cos(aq3) * 15.2, Y1, C + sin(aq3) * 15.2), 1.2)
		solid(cos(aq3) * 15.2, Y1 + 0.35, C + sin(aq3) * 15.2, 0.6, 0.7, 0.6)
	F.table(mb, fxf(cos(ab) * 12.6, Y1, C + sin(ab) * 12.6, 37.0), 2.2, 1.0, 0.76, wood)
	solid(cos(ab) * 12.6, Y1 + 0.38, C + sin(ab) * 12.6, 1.6, 0.76, 1.6)
	for q in 4:
		_lf().blob(mb, L(cos(ab) * 12.6 + randf_range(-0.6, 0.6), Y1 + 0.84, C + sin(ab) * 12.6 + randf_range(-0.3, 0.3)), Vector3.UP, 0.1, [0.04, 0.08, 0.05], Color(0.86, 0.8, 0.7), 6)
	var cpos: Vector3 = Vector3(cos(ab) * 11.4, 0, C + sin(ab) * 11.4)
	F.chair(mb, fxf(cpos.x, Y1, cpos.z, -53.0), wood, red)
	seat(cpos.x, Y1 + 0.22, cpos.z, 0.46, 0.44, 0.46)
	person("sitter", cpos.x, cpos.z, -53.0, "Patlatma Ustası", ["Sanat patlamadır derler; ben buna mühendislik derim.", "Kil karışımı nemli kalmalı: kurursa çatlar."], {"y": Y1})
	person("keeper", cos(deg_to_rad(110.0)) * 12.0, C + sin(deg_to_rad(110.0)) * 12.0, -70.0, "Patlatma Birliği", ["Fıçılara dokunma.", "Mühür kâğıtları ayrı rafta."], {"y": Y1})
	# danışmanlar odası (sağ arka 15°-90°)
	var ac := deg_to_rad(38.0)   # merdiven 2'nin alt ucundan uzak
	F.rug(mb, fxf(cos(ac) * 13.0, Y1, C + sin(ac) * 13.0, 38.0), 3.4, 4.0, red.darkened(0.15), stone_l)
	F.table(mb, fxf(cos(ac) * 13.0, Y1, C + sin(ac) * 13.0, 128.0), 2.2, 1.0, 0.76, wood)
	solid(cos(ac) * 13.0, Y1 + 0.38, C + sin(ac) * 13.0, 1.6, 0.76, 1.6)
	for sx in [-1.0, 1.0]:
		var tp: Vector3 = Vector3(cos(ac) * 13.0, 0, C + sin(ac) * 13.0) + Vector3(cos(ac + PI * 0.5), 0, sin(ac + PI * 0.5)) * 0.95 * sx
		var yaw_c: float = rad_to_deg(-ac) + (0.0 if sx > 0 else 180.0)
		F.chair(mb, fxf(tp.x, Y1, tp.z, yaw_c), wood, red, true)
		seat(tp.x, Y1 + 0.22, tp.z, 0.46, 0.44, 0.46)
		person("sitter", tp.x, tp.z, yaw_c, "Danışman", ["Dağ gibi ol: rüzgâr eğer, kaya kalır.", "Diğer köyler hep bir şey ister."], {"y": Y1})
	F.kakejiku(mb, Transform3D(Basis(Vector3.UP, deg_to_rad(35.0) - PI * 0.5), L(cos(deg_to_rad(35.0)) * (R - 0.4), Y1 + 2.2, C + sin(deg_to_rad(35.0)) * (R - 0.4))), 1.6, 0.6, Color(0.36, 0.3, 0.24), "岩", room)
	# ön teras (bakış balkonu): fenerler, banklar
	for th in [230.0, 270.0, 310.0, 350.0]:
		var at := deg_to_rad(th)
		F.toro(mb, glow_mb, fxf(cos(at) * 15.6, Y1, C + sin(at) * 15.6), 0.9, stone_l)
	# bank boşluğa (merkeze) bakar; taş usta üstünde oturur
	var bth := deg_to_rad(250.0)
	var bpx: float = cos(bth) * 11.4
	var bpd: float = C + sin(bth) * 11.4
	var byaw: float = rad_to_deg(atan2(-bpx, -(C - bpd)))   # kişi yönü: (x, d) = (sin, -cos) -> merkeze
	F.bench(mb, fxf(bpx, Y1, bpd, byaw), 2.0, wood, true)
	seat(bpx, Y1 + 0.25, bpd, 1.4, 0.5, 1.4)
	person("sitter", bpx, bpd, byaw, "Taş Ustası", ["Bu sütunları büyükbabam oydu.", "Aşağıdaki bahçe her sabah tırmıklanır."], {"y": Y1})
	lamp(-10.0, Y1 + FH - 0.6, 26.0, Color(1.0, 0.85, 0.6), 0.9, 9.0, false)
	lamp(10.0, Y1 + FH - 0.6, 26.0, Color(1.0, 0.85, 0.6), 0.9, 9.0, false)
	# merdiven 2: arka kirişe paralel düz merdiven (x -4.5 -> 4.5, d C+11), 2. kat davuluna
	# (2026-12-03 kullanıcı: eski merdiven makam kapısının dibinden geçiyordu, üstü korkulukla kapalıydı -> kapıya çıkılamıyordu)
	F.stairs(mb, fxf(7.0, Y1, C + 9.0, -90.0), 2.0, 9.0, FH, stone_d.lightened(0.08), [-1.0, 1.0])
	col_box(2.5, Y1 + FH * 0.5 - 0.07, C + 9.0, sqrt(81.0 + FH * FH), 0.12, 2.0, Vector3(0, 0, -rad_to_deg(atan2(FH, 9.0))))   # tam boy: alt ucu zemine, üst ucu 2. kata sıfır
	railing([Vector2(-1.6, C + 8.0), Vector2(7.0, C + 8.0)], FH * 2.0, wood)
	railing([Vector2(-1.6, C + 10.0), Vector2(6.4, C + 10.0)], FH * 2.0, wood)
	# ================= 2. KAT: dar üst davul (pencere kuşağı) -> makam
	var Y2 := FH * 2.0
	F.rug(mb, fxf(0.0, Y2, C - 1.0), 6.0, 5.0, red.darkened(0.1), stone_l)
	for q in [[-2.8, C - 2.4, 30.0], [2.8, C - 2.4, -30.0]]:
		stone_bench(q[0], q[1], q[2], 2.2, stone_d, red, Y2)
	person("sitter", -2.8, C - 2.4, 30.0, "Bekleyen Jōnin", ["Tsuchikage-sama yine uçarak gitti, geri dönmesini bekliyoruz.", "Bel ağrısı mı? Sorma."], {"y": Y2})
	F.toro(mb, glow_mb, fxf(-6.0, Y2, C - 4.0), 1.0, stone_l)
	F.toro(mb, glow_mb, fxf(6.0, Y2, C - 4.0), 1.0, stone_l)
	F.desk(mb, fxf(-7.6, Y2, C + 5.0, 30.0), 1.5, 0.8, wood, true, 91)   # merdiven sahanlığının yanından çekildi
	solid(-7.6, Y2 + 0.38, C + 5.0, 1.5, 0.76, 0.8)
	F.chair(mb, fxf(-7.2, Y2, C + 5.7, 30.0), wood, red)
	seat(-7.2, Y2 + 0.22, C + 5.7, 0.46, 0.44, 0.46)
	person("sitter", -7.2, C + 5.7, 30.0, "Makam Sekreteri", ["Tsuchikage-sama içeride. Sesini yükseltme, belini tutuyor.", "Toprak ülkesinin daimyōsu yine mektup yollamış."], {"y": Y2, "look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, false))})
	for sx4 in [-1.0, 1.0]:
		person("keeper", sx4 * 2.0, C + 11.0, 0.0, "Kaya Muhafızı", ["Tsuchikage-sama içeride. Saygılı ol.", "..."], {"y": Y2, "look_extra": _no_weapon(LazyFx.g("SecretUnits").look(vid, int(sx4 + 1.0)))})
	door_frame(0.0, C + R2 - 0.1, true, 1.8, 2.4, Y2, wood, red)
	wall_sign(0.0, Y2 + 3.5, C + R2 - 0.32, 0.0, "土影", stone_l, red, 0.32)
	lamp(0, Y2 + FH - 0.6, C, Color(1.0, 0.88, 0.65), 1.2, 12.0, false)
	# ================= makam
	var keep_o := origin
	origin = L(0, Y2, C + R2)
	upper_shell = true
	_tsuchikage_office(vid)
	upper_shell = false
	origin = keep_o


func _no_weapon(lk: Dictionary) -> Dictionary:
	var o := lk.duplicate()
	o.erase("weapon_r")
	o.erase("weapon_l")
	return o


func _kage_tower(vid: String, office: Callable, OW: float, OD: float) -> void:
	var th: Array = OFFICE.get(vid, OFFICE["konoha"])
	var wall: Color = th[0]
	var floor_c: Color = th[1]
	var acc: Color = th[2]
	var kj: String = th[3]
	var W := OW
	var FZ := 8.0                 # ön merdiven bölgesi derinliği
	var D := OD + FZ
	var FH := 4.2
	var wood := Color(0.42, 0.28, 0.17) if vid != "kumo" else Color(0.34, 0.36, 0.4)
	plain_shell = true
	no_ceiling = true
	shell(W, D, FH * 2.0, wall, floor_c, false)
	# --- kat döşemeleri (merdiven boşlukları hariç)
	var sx1 := W * 0.5 - 2.0      # 1. merdiven (sağ): zemin -> 1. kat
	var sx2 := -W * 0.5 + 2.0     # 2. merdiven (sol): 1. kat -> 2. kat
	# 1. kat döşemesi: arka bölge tam + ön bölgede merdiven boşluğu (sağ x>W/2-3.4, d 1.4..7.6) dışı
	bx(0, FH - 0.12, (FZ + D) * 0.5, W, 0.24, D - FZ, wall.darkened(0.3), true)
	bx(-1.7, FH - 0.12, FZ * 0.5, W - 3.4, 0.24, FZ, wall.darkened(0.3), true)
	bx(sx1, FH - 0.12, 0.7, 3.4, 0.24, 1.4, wall.darkened(0.3), true)
	bx(0, FH + 0.005, (FZ + D) * 0.5, W, 0.01, D - FZ, floor_c.lightened(0.05))
	bx(-1.7, FH + 0.005, FZ * 0.5, W - 3.4, 0.01, FZ, floor_c.lightened(0.05))
	# 2. kat sahanlığı (ön bölge, sol merdiven boşluğu hariç) + tavan bölgesi duvarları
	bx(1.7, FH * 2.0 - 0.12, FZ * 0.5, W - 3.4, 0.24, FZ, wall.darkened(0.3), true)
	bx(sx2, FH * 2.0 - 0.12, 0.7, 3.4, 0.24, 1.4, wall.darkened(0.3), true)
	bx(1.7, FH * 2.0 + 0.005, FZ * 0.5, W - 3.4, 0.01, FZ, floor_c)
	var LH := 3.6
	for sd in [-1.0, 1.0]:
		bx(sd * (W * 0.5 + 0.1), FH * 2.0 + LH * 0.5, FZ * 0.5, 0.2, LH, FZ, wall, true)
	bx(0, FH * 2.0 + LH * 0.5, -0.1, W, LH, 0.2, wall, true)
	bx(0, FH * 2.0 + LH + 0.1, FZ * 0.5, W, 0.2, FZ, wall.darkened(0.15), true)
	# merdivenler
	var st := 16
	for k in st:
		var t := float(k) / st
		var y1 := FH * (k + 1) / float(st)
		bx(sx1, y1 * 0.5, 1.4 + 6.2 * t + 6.2 / st * 0.5, 2.8, y1, 6.2 / st, wood.darkened(0.1 if k % 2 else 0.02))
		bx(sx2, FH + y1 * 0.5, 7.6 - 6.2 * t - 6.2 / st * 0.5, 2.8, y1, 6.2 / st, wood.darkened(0.1 if k % 2 else 0.02))
	ramp_col(sx1, 1.4, 0.0, 7.6, FH, 2.8)
	ramp_col(sx2, 1.4, FH * 2.0, 7.6, FH, 2.8)   # (ramp_col derinlik artan yönde ister: ters verince eğim düz plakaya dönüyordu)
	for q in [[sx1 - 1.45, 0.0, 1.4, 7.6], [sx2 + 1.45, FH, 7.6, 1.4]]:   # merdiven korkulukları (iç yan)
		var ang := rad_to_deg(atan2(FH, 6.2)) * (1.0 if q[3] > q[2] else -1.0)
		bx(q[0], q[1] + FH * 0.5 + 0.9, 4.5, 0.08, 0.08, 7.2, wood.darkened(0.3), false, Vector3(ang, 0, 0))
	# kat boşluğu korkulukları (1. katta sağ merdiven ağzı, 2. katta sol)
	bx(sx1 - 1.5, FH + 0.5, 4.5, 0.1, 1.0, 6.2, wood.darkened(0.3), true)
	bx(sx2 + 1.5, FH * 2.0 + 0.5, 4.5, 0.1, 1.0, 6.2, wood.darkened(0.3), true)
	# =============== ZEMİN KAT: giriş holü (ön bölge) + görev salonu (arka)
	wall_d(FZ, -W * 0.5, W * 0.5, 0.0, FH, wall, [0.0], 3.0)
	bx(0, 3.4, FZ - 0.12, 3.0, 0.9, 0.04, acc)
	_kj(kj, Vector3(0, 3.4, FZ - 0.16), 0.6, Color(0.95, 0.92, 0.85))
	# sekreter / kayıt masası (sol ön)
	counter(-W * 0.5 + 3.0, 4.0, 3.4, wood)
	bx(-W * 0.5 + 3.0, 1.3, 4.0 - 0.42, 3.4, 0.4, 0.04, acc)
	_kj("受付", Vector3(-W * 0.5 + 3.0, 1.3, 4.0 - 0.46), 0.26, Color(0.95, 0.95, 0.9))
	for q in 4:
		bx(-W * 0.5 + 2.0 + q * 0.6, 1.08, 4.0 + randf_range(-0.1, 0.1), 0.4, 0.04 + q * 0.03, 0.3, Color(0.92, 0.9, 0.84))
	var tl := Kage.kage_name(vid) if not Kage.is_kage() or Progress.home() != vid else "Kage-sama"
	person("keeper", -W * 0.5 + 3.0, 4.8, 0.0, "Kule Sekreteri", ["%s ile görüşmek mi? Önce adını yazdır." % Progress.kage_title(vid), "Makam en üst katta. Merdivenden çık, muhafız seni durdurur.", "Görev mi istiyorsun? Arka salondaki görev masasına git."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	# bekleme bankları (ön orta)
	for k in 2:
		bx(-1.5 + k * 3.2, 0.45, 2.2, 2.6, 0.08, 0.5, wood)
		bx(-1.5 + k * 3.2, 0.75, 1.98, 2.6, 0.5, 0.06, wood)
	person("sitter", 1.7, 2.1, 180.0, "Bekleyen Ninja", ["Raporumu teslim edeceğim, sıra bekliyorum.", "Yukarıda toplantı var, herkes bekliyor."])
	# merdiven başı muhafızı
	person("keeper", sx1 - 3.0, 1.0, 0.0, "Kule Muhafızı", ["Yukarı yalnız izinle çıkılır.", "Makama giden yol buradan."], {"look_extra": LazyFx.g("SecretUnits").look(vid, 0)})
	# görev dağıtım salonu (arka, d FZ..D): uzun masa (görev memurları), duvarda görev panosu
	var md := FZ + 5.0
	bx(0, 0.45, md, 8.0, 0.9, 1.2, wood, true)
	bx(0, 0.92, md, 8.2, 0.06, 1.35, wood.lightened(0.12))
	for k in 6:
		bx(-3.0 + k * 1.2, 0.98, md + randf_range(-0.2, 0.2), 0.5, 0.03, 0.35, Color(0.95, 0.94, 0.88))
	for k in 3:
		person("sitter", -2.6 + k * 2.6, md + 1.0, 0.0, "Görev Memuru", ["D rütbe: kayıp kedi. C rütbe: kervan korumak.", "Rapor yazmadan görev bitmez.", "Bugün çok iş var."])
	act(0, md - 1.3, 2.4, "mission_board", "[F] Görev masası (görev al)")
	bx(0, 2.2, D - 0.08, 6.0, 1.8, 0.05, Color(0.5, 0.36, 0.22))
	for k in 10:
		bx(-2.6 + (k % 5) * 1.3, 1.8 + (k / 5) * 0.8, D - 0.12, 0.8, 0.6, 0.02, [Color(0.95, 0.92, 0.82), Color(0.9, 0.86, 0.7)][k % 2])
	for sd in [-1.0, 1.0]:
		bx(sd * (W * 0.5 - 0.06), 0.6, D * 0.5, 0.05, 1.2, D, wall.darkened(0.12))   # alt bant
	lamp(0, FH - 0.5, 4.0, Color(1.0, 0.9, 0.72), 1.2, 11.0, false)
	lamp(0, FH - 0.5, md, Color(1.0, 0.9, 0.72), 1.2, 11.0, false)
	# =============== 1. KAT: koridor (x -1.6..1.6, d FZ..D) + iki yanda odalar
	var Y1 := FH
	wall_d(FZ, -W * 0.5, W * 0.5, Y1, FH, wall, [0.0], 3.2)
	wall_x(-1.6, FZ, D, Y1, FH, wall, [FZ + OD * 0.3, FZ + OD * 0.75], 1.4)
	wall_x(1.6, FZ, D, Y1, FH, wall, [FZ + OD * 0.3, FZ + OD * 0.75], 1.4)
	wall_d(FZ + OD * 0.52, -W * 0.5, -1.6, Y1, FH, wall)
	wall_d(FZ + OD * 0.52, 1.6, W * 0.5, Y1, FH, wall)
	for q in [[-1.6, FZ + OD * 0.3, "会議室"], [1.6, FZ + OD * 0.3, "上忍待機所"], [-1.6, FZ + OD * 0.75, "書庫"], [1.6, FZ + OD * 0.75, "暗号班"]]:
		var sgn: float = 1.0 if float(q[0]) < 0.0 else -1.0
		bx(float(q[0]) + sgn * 0.11, Y1 + 2.6, float(q[1]) + 1.0, 0.03, 0.24, 0.7, Color(0.92, 0.9, 0.84))
		_kj(String(q[2]), Vector3(float(q[0]) + sgn * 0.13, Y1 + 2.6, float(q[1]) + 1.0), 0.15, Color(0.15, 0.15, 0.15))
	for k in 5:
		gl("box", 0, Y1 + FH - 0.1, FZ + 1.5 + k * (OD - 2.0) / 4.0, Vector3(0.3, 0.05, 1.0), Color(1.0, 0.95, 0.85))
	# toplantı odası (sol ön): uzun masa + sandalyeler + harita
	var r1 := FZ + OD * 0.26
	bx(-W * 0.25 - 0.8, Y1 + 0.4, r1, 2.0, 0.8, 4.6, wood, true)
	bx(-W * 0.25 - 0.8, Y1 + 0.82, r1, 2.1, 0.05, 4.8, wood.lightened(0.12))
	for k in 4:
		for sd in [-1.0, 1.0]:
			bx(-W * 0.25 - 0.8 + sd * 1.4, Y1 + 0.25, r1 - 1.7 + k * 1.15, 0.5, 0.5, 0.5, wood.darkened(0.2))
	bx(-W * 0.5 + 0.08, Y1 + 2.2, r1, 0.04, 1.4, 2.6, Color(0.86, 0.8, 0.62))
	person("sitter", -W * 0.25 - 2.2, r1 - 0.55, 90.0, "Komutan", ["Sınır raporları kötü.", "Kage-sama'ya bunu iletmeliyiz."], {"y": Y1})
	person("sitter", -W * 0.25 + 0.6, r1 + 0.6, -90.0, "Jōnin", ["Takımlar yorgun, ama hazır."], {"y": Y1})
	# jōnin bekleme odası (sağ ön): koltuklar + çay
	var r2 := FZ + OD * 0.26
	for k in 2:
		bx(W * 0.25 + 0.8, Y1 + 0.22, r2 - 1.0 + k * 2.2, 3.0, 0.44, 0.9, acc.darkened(0.3), true)   # oturak 44 cm (60'ta oturanın ayakları alt kat tavanından çıkıyordu)
		bx(W * 0.25 + 0.8, Y1 + 0.8, r2 - 1.0 + k * 2.2 + 0.4, 3.0, 0.6, 0.15, acc.darkened(0.4))
	origin.y += Y1   # yüksekliği olmayan yardımcılar (masa, raf, saksı) 1. kata
	low_table(W * 0.25 + 0.8, r2 + 0.1)
	origin.y -= Y1
	person("sitter", W * 0.25 + 0.3, r2 - 1.0, 0.0, "Jōnin", ["Görev listesi gelmedi daha.", "Bir sonraki görev uzun sürecek."], {"y": Y1, "floor_sit": false})
	# arşiv (sol arka): raflar
	origin.y += Y1
	for k in 3:
		shelf(-W * 0.5 + 2.4 + k * 2.3, FZ + OD * 0.78, 2.1, 2.6, 0.0, [Color(0.92, 0.88, 0.76), Color(0.7, 0.2, 0.15), Color(0.5, 0.42, 0.3)])
	origin.y -= Y1
	# şifre birimi (sağ arka): masalar + parşömen
	for k in 2:
		bx(W * 0.25 + 0.8, Y1 + 0.4, FZ + OD * 0.72 + k * 2.0, 3.0, 0.8, 1.0, wood, true)
		bx(W * 0.25 + 0.8, Y1 + 0.82, FZ + OD * 0.72 + k * 2.0, 3.1, 0.04, 1.1, Color(0.9, 0.86, 0.74))
	person("sitter", W * 0.25 + 0.8, FZ + OD * 0.72 - 0.9, 180.0, "Şifre Uzmanı", ["Bu mesajın anahtarı bende değil...", "Düşman şifresi çözüldü sayılır."], {"y": Y1})
	lamp(0, Y1 + FH - 0.5, FZ + 4.0, Color(1.0, 0.92, 0.75), 1.1, 10.0, false)
	lamp(0, Y1 + FH - 0.5, D - 4.0, Color(1.0, 0.92, 0.75), 1.1, 10.0, false)
	# 2. kat sahanlık muhafızı (makam kapısı önü)
	person("keeper", 3.6, 7.2, 0.0, "ANBU Muhafız", ["Kage-sama içeride. Saygılı ol.", "Silahını kınında tut."], {"y": FH * 2.0, "look_extra": LazyFx.g("SecretUnits").look(vid, 1)})
	lamp(0, FH * 2.0 + LH - 0.4, 4.0, Color(1.0, 0.9, 0.72), 1.0, 9.0, false)
	_tower_decor(vid, W, D, FZ, FH, wall, acc, wood)
	# =============== 2. KAT: makam (kendi kurucusu; origin yukarı + arkaya)
	var keep_o := origin
	origin = L(0, FH * 2.0, FZ)
	upper_shell = true
	office.call(vid)
	upper_shell = false
	origin = keep_o


## Kule katlarının köye özgü malzemesi ve süsü (makamın diliyle aynı): duvar dokusu, lambri, pencere, sancak, köyün eşyaları.
## Uygulanan yüzeyler: dış yan duvarlar (iki kat), zemin kat arka bölge, 1. kat koridor duvarları (iki yüz), giriş holü.
func _tower_decor(vid: String, W: float, D: float, FZ: float, FH: float, wall: Color, acc: Color, wood: Color) -> void:
	var H2 := FH * 2.0
	# --- 1) duvar dokusu: yan dış duvarlar boyunca (iki kat)
	for side in [-1.0, 1.0]:
		var xw: float = side * (W * 0.5 - 0.04)
		match vid:
			"kiri", "iwa":   # kesme taş blok sıraları (Kiri gri, Iwa kızıl-kahve kaya)
				var bh := 0.9 if vid == "kiri" else 0.7
				var yy := bh
				var row := 0
				while yy < H2:
					bx(xw, yy, D * 0.5, 0.03, 0.05, D, wall.darkened(0.22))
					var k := (1.1 if vid == "kiri" else 0.8) * float(row % 2)
					while k < D:
						bx(xw, yy - bh * 0.5, k, 0.03, bh, 0.05, wall.darkened(0.22))
						k += 2.2 if vid == "kiri" else 1.6
					yy += bh
					row += 1
			"suna":          # kerpiç: yuvarlatılmış köşe dikmeleri + yatay sıva bantları
				for k in int(D / 4.0) + 1:
					bx(xw, H2 * 0.5, k * 4.0, 0.35, H2, 0.45, wall.darkened(0.12))
				for yy2 in [1.0, FH + 1.0]:
					bx(xw, yy2, D * 0.5, 0.05, 0.14, D, wall.darkened(0.18))
			"kumo":          # beyaz sıva + mavi bant + taş süpürgelik
				for fy in [0.0, FH]:
					bx(xw, fy + 2.6, D * 0.5, 0.05, 0.16, D, Color(0.25, 0.45, 0.7))
					bx(xw, fy + 0.3, D * 0.5, 0.05, 0.6, D, Color(0.6, 0.6, 0.62))
			_:               # Konoha: bej lambri + ahşap dikmeler + kat pervazı
				for fy in [0.0, FH]:
					bx(xw, fy + 0.7, D * 0.5, 0.05, 1.4, D, Color(0.82, 0.72, 0.56))
					bx(xw, fy + 1.42, D * 0.5, 0.06, 0.06, D, wood)
				for k in int(D / 3.0) + 1:
					bx(side * (W * 0.5 - 0.08), H2 * 0.5, k * 3.0, 0.16, H2, 0.16, wood)
		# --- 2) yan duvar pencereleri (aydınlık, iki kat), köyün pencere tipiyle
		for fy in [0.0, FH]:
			var pd := FZ + 3.0
			while pd < D - 2.0:
				match vid:
					"suna":
						cy(xw - side * 0.02, fy + 2.3, pd, 1.2, 0.12, wall.darkened(0.2), 18, Vector3(0, 0, 90))
						gl("cyl", xw - side * 0.08, fy + 2.3, pd, Vector3(0.95, 0.03, 0.95), Color(1.0, 0.92, 0.72), Vector3(0, 0, 90))
					"iwa":
						gl("box", xw - side * 0.02, fy + 2.3, pd, Vector3(0.03, 2.0, 0.35), Color(1.0, 0.92, 0.76))
					"kumo":
						gl("box", xw - side * 0.02, fy + 2.1, pd, Vector3(0.03, 1.8, 2.2), Color(0.92, 0.96, 1.0))
						for q in 3:
							bx(xw - side * 0.05, fy + 2.1, pd - 1.1 + q * 1.1, 0.05, 1.8, 0.08, Color(0.3, 0.33, 0.38))
					"kiri":
						gl("box", xw - side * 0.02, fy + 2.2, pd, Vector3(0.03, 1.4, 1.6), Color(0.84, 0.9, 0.94))
						for yq in [1.5, 2.9]:
							bx(xw - side * 0.05, fy + yq, pd, 0.06, 0.1, 1.7, wall.darkened(0.3))
					_:
						gl("box", xw - side * 0.02, fy + 2.2, pd, Vector3(0.03, 1.2, 1.6), Color(1.0, 0.95, 0.82))
						for q in 4:
							bx(xw - side * 0.05, fy + 2.2, pd - 0.8 + q * 0.53, 0.04, 1.2, 0.04, wood)
						bx(xw - side * 0.05, fy + 2.2, pd, 0.04, 0.04, 1.6, wood)
				pd += 5.0
	# --- 3) 1. kat koridoru: duvar alt bandı, sancaklar, banklar, bitkiler, lambalar
	var Y1 := FH
	var OD := D - FZ
	var doors := [FZ + OD * 0.3, FZ + OD * 0.75]   # _kage_tower koridor kapı merkezleri (genişlik 1.4): bant ve sancak kapıyı kapatmasın
	for sx in [-1.0, 1.0]:
		var cur := FZ
		for dc in doors + [D + 0.7]:
			var a0: float = float(dc) - 0.75
			if a0 > cur + 0.05:
				bx(sx * 1.55, Y1 + 0.5, (cur + a0) * 0.5, 0.04, 1.0, a0 - cur, wall.darkened(0.15))
			cur = float(dc) + 0.75
		var k2 := FZ + 2.0
		var n := 0
		while k2 < D - 1.0:
			var clear := true
			for dc in doors:
				if absf(k2 + 0.9 - float(dc)) < 1.1:
					clear = false
			if n % 2 == 0 and clear:
				bx(sx * 1.52, Y1 + 2.4, k2 + 0.9, 0.03, 1.2, 0.5, acc)
			k2 += 2.6
			n += 1
	origin.y += Y1
	plant(-1.0, D - 0.6)
	plant(1.0, D - 0.6)
	origin.y -= Y1
	for k in 4:
		gl("box", 0, Y1 + FH - 0.08, FZ + 2.0 + k * (D - FZ - 3.0) / 3.0, Vector3(0.4, 0.05, 1.2), Color(1.0, 0.95, 0.85))
	# --- 4) giriş holü + arka salon: köyün kendine özgü eşyaları
	match vid:
		"konoha":   # bitkiler + eski Hokage portreleri (arka salon yan duvarı) + kırmızı-beyaz sancak
			for c in [[-W * 0.5 + 0.7, 0.8], [W * 0.5 - 4.0, 7.3]]:
				plant(c[0], c[1])
			for k in 4:
				bx(-W * 0.5 + 0.1, 2.6, FZ + 3.0 + k * 3.2, 0.05, 1.6, 1.2, Color(0.5, 0.36, 0.2))
				bx(-W * 0.5 + 0.13, 2.6, FZ + 3.0 + k * 3.2, 0.03, 1.4, 1.0, Color(0.8, 0.76, 0.66))
		"suna":     # toprak çömlekler + kum rengi kemerler + kilim
			for k in 3:
				cy(-W * 0.5 + 1.0, 0.45, FZ + 2.0 + k * 4.0, 0.8, 0.9, Color(0.7, 0.42, 0.26), 12)
				sp(-W * 0.5 + 1.0, 0.95, FZ + 2.0 + k * 4.0, Vector3(0.6, 0.25, 0.6), Color(0.62, 0.36, 0.22))
			bx(0, 0.015, 4.0, 5.0, 0.02, 3.2, Color(0.62, 0.24, 0.16))
			for q in 3:
				bx(0, 0.03, 3.0 + q * 1.0, 4.8, 0.01, 0.14, Color(0.9, 0.78, 0.42))
		"kiri":     # su havuzu + mavi fenerler
			bx(-W * 0.5 + 2.2, 0.15, FZ + 5.0, 2.6, 0.3, 4.0, wall.darkened(0.3), true)
			gl("box", -W * 0.5 + 2.2, 0.31, FZ + 5.0, Vector3(2.3, 0.02, 3.7), Color(0.35, 0.6, 0.85))
			for k in 3:
				paper_lantern(-4.0 + k * 4.0, FH - 0.8, 4.0, Color(0.6, 0.8, 1.0))
		"kumo":     # yıldırım levhaları + ağırlık rafı
			for k in 2:
				bx(-4.0 + k * 8.0, 2.6, FZ - 0.14, 1.1, 1.1, 0.04, Color(0.12, 0.12, 0.14))
				_kj("雷", Vector3(-4.0 + k * 8.0, 2.6, FZ - 0.18), 0.7, acc)
			for k in 4:
				cy(W * 0.5 - 1.0, 0.15, FZ + 3.0 + k * 0.8, 0.3, 0.3, Color(0.25, 0.25, 0.28), 12, Vector3(0, 0, 90))
		"iwa":      # kaya sütunlar + kristal
			for c in [[-5.0, FZ + 3.0], [5.0, FZ + 3.0], [-5.0, D - 3.0], [5.0, D - 3.0]]:
				cy(c[0], FH * 0.5, c[1], 0.9, FH, wall.darkened(0.15), 8)
			for q in 5:
				var a := TAU * q / 5.0
				gl("box", W * 0.5 - 1.4 + cos(a) * 0.3, 0.6, FZ + 2.0 + sin(a) * 0.3, Vector3(0.18, 1.0, 0.18), Color(0.7, 0.85, 1.0), Vector3(cos(a) * 18.0, 0, sin(a) * 18.0))


## HOKAGE MAKAMI (ref Hokages_office.png + Hokage_Residence.png): yuvarlak kulenin tepesi; masanın arkasında kat boyu, kalın
## sütunlarla bölünmüş geniş pencereler, alt kısmı krem-bej lambri; önü 影 + yaprak armalı ağır ahşap masa, üstünde ve önünde evrak
## yığınları, yüksek arkalıklı mavi koltuk; yanlarda parşömen dolapları, yasak parşömen sandığı, eski Hokage portreleri.
func _hokage_office(vid: String) -> void:
	var R := 10.0
	var W := 2.0 * R
	var D := 2.0 * R
	var H := 6.0
	var tan := Color(0.82, 0.72, 0.56)
	var cream := Color(0.92, 0.86, 0.74)
	var wood := Color(0.42, 0.24, 0.14)
	var red := Color(0.72, 0.16, 0.13)
	plain_shell = true
	if view_on:   # kulede pencere manzarası var: yarım yuvarlak cam bandın arkasında kare duvar olmasın
		open_back = true
		side_d = R
	shell(W, D, H, cream, Color(0.55, 0.4, 0.26), false)
	for side in [-1.0, 1.0]:   # giriş duvarının lambrisi: kapı boşluğunun (1.8 m) iki yanı (eskiden tek parça kapının altını kapatıyordu)
		bx(side * ((W - 0.1) * 0.25 + 0.5), 0.65, 0.06, (W - 0.1) * 0.5 - 1.0, 1.3, 0.05, tan)
	for side in [-1.0, 1.0]:
		bx(side * (R - 0.05), 0.65, R * 0.5, 0.1, 1.3, R, tan)
	# ref: alt yarı düz bej duvar (1.6 m), üstü neredeyse kesintisiz geniş cam bandı, aralarda ince sütun; tepede koyu saçak bandı
	_round_back(R, H, 14, func(a: float, x: float, d: float, yaw: float, w: float) -> void:
		var win: bool = absf(a) < 1.25
		bx(x, 0.8, d, w, 1.6, 0.3, tan, true, Vector3(0, yaw, 0))
		bx(x, H - 0.3, d, w, 0.6, 0.3, tan.darkened(0.25), false, Vector3(0, yaw, 0))
		if win and view_on:   # gerçek açıklık: dışarıda şehir manzarası; görünmez çarpışma camın yerinde
			col_box(x, (1.6 + H - 0.6) * 0.5, d, w, H - 2.2, 0.3, Vector3(0, yaw, 0))
			bx(x, 1.62, d - cos(a) * 0.08, w, 0.06, 0.3, tan.darkened(0.12), false, Vector3(0, yaw, 0))   # pervaz
		elif win:
			gl("box", x, (1.6 + H - 0.6) * 0.5, d, Vector3(w - 0.08, H - 2.2, 0.06), Color(0.82, 0.92, 1.0), Vector3(0, yaw, 0))
			bx(x, 1.62, d - cos(a) * 0.08, w, 0.06, 0.3, tan.darkened(0.12), false, Vector3(0, yaw, 0))
		else:
			bx(x, (1.6 + H - 0.6) * 0.5, d, w, H - 2.2, 0.3, tan, true, Vector3(0, yaw, 0))
		var ae := a + PI * 0.5 / 14.0   # ince sütun (dilim kenarında)
		bx(sin(ae) * (R - 0.1), H * 0.5, R + cos(ae) * (R - 0.1), 0.3, H, 0.3, tan.darkened(0.1), true, Vector3(0, -rad_to_deg(ae), 0)))
	# masa: ağır ahşap, ön panelde 影 + yaprak arması (krem levha), evrak yığınları
	var dd := D - 4.2
	bx(0, 0.55, dd, 5.6, 1.1, 1.6, wood, true)   # ref: geniş, ağır masa
	bx(0, 1.13, dd, 5.8, 0.06, 1.75, wood.lightened(0.12))
	bx(0, 0.57, dd - 0.82, 4.4, 0.9, 0.03, Color(0.86, 0.72, 0.46))
	_kj("影", Vector3(-1.4, 0.6, dd - 0.85), 0.65, Color(0.25, 0.16, 0.1))
	_kj("彡", Vector3(1.4, 0.6, dd - 0.85), 0.65, Color(0.25, 0.16, 0.1))
	for q in 8:   # yaprak arması: spiral
		var t := float(q) / 7.0
		bx(cos(t * 5.0) * 0.26 * (1.0 - t * 0.5), 0.6 + sin(t * 5.0) * 0.24 * (1.0 - t * 0.5), dd - 0.85, 0.07, 0.07, 0.02, red)
	for st in [[-1.6, dd + 0.1, 5], [1.5, dd + 0.2, 4], [-2.8, dd - 1.2, 6], [2.9, dd - 1.0, 5]]:
		for q in int(st[2]):
			bx(st[0] + randf_range(-0.04, 0.04), (1.1 if absf(float(st[1]) - dd) < 0.5 else 0.0) + 0.06 + q * 0.12, st[1], 0.6, 0.11, 0.42, [Color(0.85, 0.85, 0.82), Color(0.55, 0.62, 0.5), Color(0.62, 0.62, 0.66)][q % 3])
	kage_chair(D - 2.4, 0.56, Color(0.24, 0.16, 0.12), Color(0.3, 0.2, 0.15))   # makam koltuğu: koyu deri
	# yanlar: parşömen dolapları + yasak parşömen sandığı + portreler
	var goods := [Color(0.9, 0.86, 0.74), Color(0.7, 0.2, 0.15), Color(0.85, 0.8, 0.6)]
	shelf(-R + 0.5, 4.5, 3.0, 2.6, -1.0, goods)
	shelf(R - 0.5, 4.5, 3.0, 2.6, 1.0, goods)
	bx(R - 1.4, 0.45, 8.6, 1.6, 0.9, 1.0, wood.darkened(0.2), true)
	bx(R - 1.4, 0.92, 8.6, 1.7, 0.06, 1.1, red)
	_kj("禁", Vector3(R - 1.4, 0.55, 8.05), 0.4, Color(0.95, 0.85, 0.5))
	for k2 in 4:   # eski Hokage portreleri (giriş duvarı iç yüzü)
		var px := -6.0 + k2 * 4.0
		if absf(px) < 2.0:
			continue
		# makam holündeki portrelerle aynı yapı: yaldız çerçeve, koyu tuval, yüz, Kage şapkası / saç, kırmızı isim kuşağı (eskiden boş bej kart)
		mb.add_bevel(L(px, 3.6, 0.12), Vector3(1.3, 1.7, 0.08), 0.02, Color(0.66, 0.52, 0.26))
		mb.add_bevel(L(px, 3.65, 0.17), Vector3(1.08, 1.36, 0.02), 0.004, [Color(0.36, 0.3, 0.26), Color(0.3, 0.32, 0.36), Color(0.34, 0.28, 0.3), Color(0.32, 0.3, 0.34)][k2])
		mb.add_bevel(L(px, 3.86, 0.185), Vector3(0.4, 0.5, 0.01), 0.004, Color(0.86, 0.74, 0.6))
		mb.add_bevel(L(px, 4.15, 0.19), Vector3(0.5, 0.16, 0.01), 0.004, [Color(0.85, 0.85, 0.82), Color(0.2, 0.15, 0.12), Color(0.75, 0.55, 0.25), Color(0.85, 0.85, 0.82)][k2])   # Kage şapkası / saç
		mb.add_bevel(L(px, 3.1, 0.19), Vector3(0.72, 0.14, 0.01), 0.002, red)
	for c in [[-4.0, 6.0], [4.0, 6.0], [0.0, 14.0]]:
		paper_lantern(c[0], H - 1.3, c[1])
	lamp(0, H - 1.2, 8.0, Color(1.0, 0.86, 0.62), 1.3, 14.0)
	lamp(0, H - 1.2, 15.0, Color(0.92, 0.96, 1.0), 1.1, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": 0.0, "desk_d": dd, "seat_d": D - 2.4, "anbu_x": 3.6,
		"adv": Vector2(2.6, D - 3.4), "envoy": Vector2(4.6, D - 5.6), "pet_d": 11.0, "ev_d": 9.6,
		"sq_d": 4.0, "dept_d": 4.0, "fushin_d": 2.6, "clerk": Vector2(5.0, 3.0), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(5.0, 2.2, 3.0, wood)


## KAZEKAGE MAKAMI (ref Kazekage_Office.png): kum rengi kerpiç yuvarlak oda, kavisli duvar boyunca yeşil camlı yuvarlak lombar
## pencereler (kalın kerpiç çerçeve), tavanda floresan tüpler; kahve örtülü uzun masa, kitap / evrak, bardak, sivri yapraklı bitki
## (aloe) taş saksıda; arkada büyük 風 dairesi.
func _kazekage_office(vid: String) -> void:
	var R := 10.0
	var W := 2.0 * R
	var D := 2.0 * R
	var H := 5.6
	var sand := Color(0.6, 0.48, 0.48)   # ref: mora çalan kum rengi
	var sand_d := sand.darkened(0.2)
	plain_shell = true
	side_d = R        # yarım yuvarlak arka: düz yan duvar ön yarıda biter
	open_back = true  # kare arka duvar yok: lombarlardan dışarısı (şehir manzarası) görünsün
	shell(W, D, H, sand, Color(0.5, 0.4, 0.34), false)
	_round_back(R, H, 16, func(a: float, x: float, d: float, yaw: float, w: float) -> void:
		# 2026-12-03 kullanıcı ("dışarı görünecek"): lombar GERÇEK açıklık (diğer kulelerin ring_wall'u gibi); arkadaki şehir manzarası
		# camdan görünür. Duvar paneli boşluğun çevresinde parça parça, çarpışma tam panel.
		var tg := Vector2(cos(a), -sin(a))   # duvar teğeti yerel (x, d)
		var WC := 2.7    # lombar merkezi yüksekliği
		var WR := 0.66   # açıklık yarıçapı
		bx(x, (WC - WR) * 0.5, d, w, WC - WR, 0.4, sand, false, Vector3(0, yaw, 0))
		bx(x, (WC + WR + H) * 0.5, d, w, H - WC - WR, 0.4, sand, false, Vector3(0, yaw, 0))
		var sw := (w * 0.5 - WR)
		for e in [-1.0, 1.0]:
			bx(x + tg.x * e * (WR + sw * 0.5), WC, d + tg.y * e * (WR + sw * 0.5), sw + 0.02, WR * 2.0, 0.4, sand, false, Vector3(0, yaw, 0))
		col_box(x, H * 0.5, d, w, H, 0.4, Vector3(0, yaw, 0))
		# ref: her lombar duvara oyulmuş kemerli nişin içinde. Niş arka yüzü yalnız açıklığın çevresinde (alt, yanlar), kemer tepesi
		# açıklığın ÜSTÜNDE yarım daire (eski dolu disk camın üst yarısını örtüyordu)
		var dn := d - cos(a) * 0.21
		var xn := x - sin(a) * 0.21
		var nw := w * 0.78
		var dark := sand_d.darkened(0.25)
		bx(xn, (1.3 + WC - WR) * 0.5, dn, nw, WC - WR - 1.3, 0.03, dark, false, Vector3(0, yaw, 0))
		for e in [-1.0, 1.0]:
			var ss := nw * 0.5 - WR
			bx(xn + tg.x * e * (WR + ss * 0.5), WC + 0.2, dn + tg.y * e * (WR + ss * 0.5), ss, WR * 2.0 + 0.4, 0.03, dark, false, Vector3(0, yaw, 0))
		for k in 6:   # kemer tepesi: açıklığın üstünde yarım daire (yatay dilimler)
			var y0 := WC + WR + 0.2 + k * (nw * 0.5) / 6.0
			var hw := sqrt(maxf(0.0, pow(nw * 0.5, 2) - pow((k + 0.5) * (nw * 0.5) / 6.0, 2)))
			bx(xn, y0 + (nw * 0.5) / 12.0, dn, hw * 2.0, (nw * 0.5) / 6.0 + 0.01, 0.03, dark, false, Vector3(0, yaw, 0))
		bx(xn - sin(a) * 0.12, 1.3, dn - cos(a) * 0.12, w * 0.86, 0.12, 0.3, sand_d, false, Vector3(0, yaw, 0))
		for sx in [-1.0, 1.0]:   # niş kenar sütunçukları
			# duvar teğeti yerel (x, d)'de (cos a, -sin a): eski işaret ters (cos a, +sin a) idi -> kenar nişlerde sütunçuk duvardan kopup havada duruyordu
			bx(xn + cos(a) * sx * w * 0.42, 2.5, dn - sin(a) * sx * w * 0.42, 0.14, 2.6, 0.2, sand.lightened(0.06), false, Vector3(0, yaw, 0))
		# lombar çerçevesi: kalın kerpiç HALKA (16 parça; içi açık)
		var din := d - cos(a) * 0.3
		var xin := x - sin(a) * 0.3
		for k in 16:
			var t := TAU * (k + 0.5) / 16.0
			var rr := WR + 0.12
			var off := Vector2(cos(t), sin(t)) * rr
			bx(xin + tg.x * off.x, WC + off.y, din + tg.y * off.x, 2.0 * rr * sin(PI / 16.0) + 0.04, 0.24, 0.16, sand_d, false, Vector3(0, yaw, rad_to_deg(t) + 90.0))
		bx(xin, 1.4, din, w * 0.9, 0.12, 0.2, sand_d, false, Vector3(0, yaw, 0)))
	for q in 5:   # floresan tüpler (tavan, yarıçap boyunca)
		var aa := -1.0 + q * 0.5
		gl("box", sin(aa) * 5.5, H - 0.1, R + cos(aa) * 5.5, Vector3(0.14, 0.06, 3.2), Color(0.95, 0.98, 1.0), Vector3(0, -rad_to_deg(aa), 0))
	# arkada 風 dairesi (masanın üstünde, duvara yakın)
	cy(0, 4.4, D - 0.5, 2.2, 0.08, Color(0.25, 0.45, 0.38), 24, Vector3(90, 0, 0))
	_kj("風", Vector3(0, 4.4, D - 0.56), 1.3, Color(0.92, 0.9, 0.82))
	# masa: kahve örtülü uzun masa (örtü önden sarkar), kitaplar, bardak, aloe
	var dd := D - 4.0
	bx(0, 0.5, dd, 5.0, 1.0, 1.4, Color(0.42, 0.3, 0.24), true)
	bx(0, 1.02, dd, 5.2, 0.04, 1.6, Color(0.36, 0.22, 0.18))
	bx(0, 0.75, dd - 0.82, 4.6, 0.55, 0.03, Color(0.34, 0.2, 0.16))
	for st in [[-1.4, 3], [1.1, 4], [1.9, 2]]:
		for q in int(st[1]):
			bx(st[0], 1.1 + q * 0.1, dd + randf_range(-0.2, 0.2), 0.7, 0.09, 0.5, [Color(0.3, 0.3, 0.36), Color(0.55, 0.58, 0.62), Color(0.36, 0.4, 0.5)][q % 3])
	cy(-0.4, 1.12, dd - 0.2, 0.14, 0.2, Color(0.5, 0.56, 0.6), 8)
	sp(2.5, 1.45, dd + 0.1, Vector3(0.9, 0.75, 0.9), Color(0.42, 0.45, 0.42))   # ref: iri yuvarlak taş saksı (masanın üstünde)
	for q in 12:
		var aq := TAU * q / 12.0
		bx(2.5 + cos(aq) * 0.18, 2.3, dd + 0.1 + sin(aq) * 0.18, 0.1, 1.3, 0.03, Color(0.4, 0.58, 0.38), false, Vector3(cos(aq) * 28.0, -rad_to_deg(aq), sin(aq) * 28.0))
	kage_chair(D - 2.5, 0.56, Color(0.5, 0.42, 0.34), Color(0.72, 0.6, 0.42), 1.5)   # kum rengi makam koltuğu
	# yanlarda büyük saksı bitkileri + dosya dolapları
	for side in [-1.0, 1.0]:
		cy(side * (R - 1.4), 0.4, 6.0, 0.8, 0.8, Color(0.5, 0.6, 0.62), 10)
		for q in 7:
			var aq2 := TAU * q / 7.0
			bx(side * (R - 1.4) + cos(aq2) * 0.15, 1.3, 6.0 + sin(aq2) * 0.15, 0.1, 1.2, 0.04, Color(0.32, 0.52, 0.34), false, Vector3(cos(aq2) * 20.0, -rad_to_deg(aq2), sin(aq2) * 20.0))
		shelf(side * (R - 0.5), 2.6, 2.6, 2.2, side, [Color(0.8, 0.72, 0.56), Color(0.4, 0.5, 0.42)])
	lamp(0, H - 0.6, 8.0, Color(0.95, 0.98, 1.0), 1.3, 14.0)
	lamp(0, H - 0.6, 15.0, Color(0.95, 0.98, 1.0), 1.1, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": 0.0, "desk_d": dd, "seat_d": D - 2.5, "anbu_x": 3.6,
		"adv": Vector2(2.8, D - 3.4), "envoy": Vector2(4.8, D - 5.6), "pet_d": 11.0, "ev_d": 9.6,
		"sq_d": 4.0, "dept_d": 4.0, "fushin_d": 2.6, "clerk": Vector2(5.0, 3.0), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(5.0, 2.2, 3.0, Color(0.42, 0.3, 0.24))


## MİZUKAGE MAKAMI (ref Mizukages_Office.png): iri kesme taş bloklu gri duvarlar, sarı kenarlı mavi halı, masanın arkasında köye
## bakan aydınlık cam duvar ve üstünde mor perde kavisleri, ortada yeşil 契 parşömeni; önü 影 + su armalı yarım ay masa, mor
## koltuklu bekleme köşesi + alçak sehpa, iki yanda çift kapaklı dolaplar, dünya haritası tablosu, köşede saksı ağaç, yuvarlak tavan lambaları.
func _mizukage_office(vid: String) -> void:
	var W := 20.0
	var D := 18.0
	var H := 6.0
	var stone := Color(0.72, 0.72, 0.74)
	var blue := Color(0.42, 0.52, 0.7)
	var purple := Color(0.5, 0.3, 0.56)
	plain_shell = true
	open_back = true   # 2026-12-03 "dışarı görünecek": arka duvar cam açıklığın çevresinde elle (camdan köy manzarası)
	shell(W, D, H, stone, blue, false)
	bx(-(W * 0.5 + 5.0) * 0.5 - 0.1, H * 0.5, D + 0.1, W * 0.5 - 5.0 + 0.2, H, 0.2, stone, true)
	bx((W * 0.5 + 5.0) * 0.5 + 0.1, H * 0.5, D + 0.1, W * 0.5 - 5.0 + 0.2, H, 0.2, stone, true)
	bx(0, 0.5, D + 0.1, 10.0, 1.0, 0.2, stone, true)
	bx(0, (4.8 + H) * 0.5, D + 0.1, 10.0, H - 4.8, 0.2, stone, true)
	col_box(0, 2.9, D + 0.1, 10.0, 3.8, 0.2)
	for side in [-1.0, 1.0]:   # kesme taş blok çizgileri (yan + ön duvar)
		var yy := 0.9
		var row := 0
		while yy < H:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.03, 0.05, D, stone.darkened(0.25))
			var k := 1.1 * float(row % 2)
			while k < D:
				bx(side * (W * 0.5 - 0.03), yy - 0.45, k, 0.03, 0.9, 0.05, stone.darkened(0.25))
				k += 2.2
			yy += 0.9
			row += 1
	for yy2 in [0.9, 1.8, 2.7, 3.6, 4.5, 5.4]:   # ön duvar derzleri: kapı boşluğunda kesik (2026-12-05 bunudala.png: kapıdan iki çizgi geçiyordu)
		if yy2 < 2.7:
			for sx3 in [-1.0, 1.0]:
				bx(sx3 * (W * 0.5 + 1.2) * 0.5, yy2, 0.03, W * 0.5 - 1.2, 0.05, 0.03, stone.darkened(0.25))
		else:
			bx(0, yy2, 0.03, W, 0.05, 0.03, stone.darkened(0.25))
	for sx in [-1.0, 1.0]:   # halının sarı kenarı
		bx(sx * (W * 0.5 - 1.6), 0.02, D * 0.5, 0.18, 0.02, D - 1.0, Color(0.86, 0.7, 0.3))
	bx(0, 0.02, D - 4.6, W - 3.0, 0.02, 0.18, Color(0.86, 0.7, 0.3))
	# arka cam duvar + mor perde kavisleri + yeşil 契 parşömeni
	for q in 5:
		bx(-5.0 + q * 2.5, 2.9, D - 0.1, 0.18, 3.8, 0.12, Color(0.3, 0.32, 0.36))
	for sw in [-1.0, 1.0]:   # ref: iki sarkık kumaş kavisi (zincir eğrisi) + yanlarda dökülen perde uçları
		for q in 14:
			var t0 := float(q) / 14.0
			var t1 := float(q + 1) / 14.0
			var x0: float = sw * (0.4 + t0 * 4.8)
			var x1: float = sw * (0.4 + t1 * 4.8)
			var y0 := 5.0 - sin(t0 * PI) * 1.0
			var y1 := 5.0 - sin(t1 * PI) * 1.0
			bx((x0 + x1) * 0.5, (y0 + y1) * 0.5, D - 0.3, absf(x1 - x0) + 0.05, 0.42, 0.12, purple.lightened(0.04 * float(q % 2)), false, Vector3(0, 0, rad_to_deg(atan2(y1 - y0, x1 - x0))))
		bx(sw * 5.3, 3.9, D - 0.3, 0.55, 2.4, 0.14, purple.darkened(0.08))
		bx(sw * 5.3, 2.6, D - 0.32, 0.4, 0.4, 0.14, purple.darkened(0.15), false, Vector3(0, 0, 20.0 * sw))
	bx(0, 5.3, D - 0.25, 1.4, 1.3, 0.05, Color(0.2, 0.22, 0.24))
	bx(0, 5.3, D - 0.28, 1.2, 1.1, 0.03, Color(0.45, 0.72, 0.45))
	_kj("契", Vector3(0, 5.3, D - 0.31), 0.8, Color(0.12, 0.12, 0.12))
	# yarım ay masa: 影 + su arması (üç dalgalı çizgi)
	var dd := D - 3.4
	bx(0, 0.12, D - 2.8, 9.0, 0.24, 5.6, Color(0.38, 0.46, 0.62), true)   # ref: masanın durduğu alçak kürsü + sarı kenar
	bx(0, 0.25, D - 5.55, 9.0, 0.02, 0.12, Color(0.86, 0.7, 0.3))
	# kürsüye basamak: 24 cm'lik düz kenar yürüyeni durduruyordu (erişim taraması: Mizukage'nin yanına çıkılamıyor)
	bx(0, 0.06, D - 5.9, 9.0, 0.12, 0.6, Color(0.34, 0.42, 0.58))
	col_box(0, 0.07, D - 5.92, 9.0, 0.1, 0.72, Vector3(rad_to_deg(atan2(0.24, 0.64)), 0, 0))
	cy(0, 0.5, dd, 3.6, 1.0, Color(0.44, 0.3, 0.2), 20)
	cy(0, 1.03, dd, 3.8, 0.06, Color(0.52, 0.38, 0.26), 20)
	bx(0, 0.55, dd - 1.72, 1.6, 0.7, 0.28, Color(0.55, 0.82, 0.8))   # ön yüz d dd-1.86: masanın (r 1.8) önünde
	_kj("影", Vector3(-0.38, 0.55, dd - 1.875), 0.4, Color(0.12, 0.2, 0.3))
	for q in 3:
		bx(0.22 + q * 0.16, 0.55, dd - 1.87, 0.06, 0.4, 0.02, Color(0.12, 0.2, 0.3), false, Vector3(0, 0, 18))
	kage_chair(D - 1.7, 0.61, Color(0.2, 0.2, 0.24), purple.darkened(0.2), 1.8, 1.1)   # koyu çerçeve, mor döşeme (kürsüde)
	# bekleme köşesi: mor koltuklar + alçak sehpa + dünya haritası
	var wx := -6.0
	var wd := 6.0
	for c in [[wx - 1.6, wd, 90.0], [wx, wd - 1.6, 0.0]]:
		var yawc: float = c[2]
		bx(c[0], 0.3, c[1], 2.4 if yawc == 0.0 else 0.9, 0.6, 0.9 if yawc == 0.0 else 2.4, purple, true)
		bx(c[0] - (0.38 if yawc != 0.0 else 0.0), 0.8, c[1] - (0.38 if yawc == 0.0 else 0.0), 2.4 if yawc == 0.0 else 0.18, 0.8, 0.18 if yawc == 0.0 else 2.4, purple.darkened(0.12))
	bx(wx, 0.3, wd, 1.4, 0.06, 0.9, Color(0.2, 0.18, 0.18))
	for sx2 in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(wx + sx2 * 0.6, 0.15, wd + sz * 0.38, 0.06, 0.3, 0.06, Color(0.2, 0.18, 0.18))
	bx(-W * 0.5 + 0.08, 2.8, wd, 0.05, 1.3, 1.8, Color(0.5, 0.42, 0.3))
	bx(-W * 0.5 + 0.1, 2.8, wd, 0.03, 1.1, 1.6, Color(0.85, 0.82, 0.7))
	for q in 6:
		bx(-W * 0.5 + 0.12, 2.5 + randf() * 0.6, wd - 0.6 + randf() * 1.2, 0.02, randf_range(0.15, 0.35), randf_range(0.2, 0.5), Color(0.5, 0.6, 0.45))
	# çift kapaklı dolaplar (iki yan duvar) + saksı ağaç + yuvarlak tavan lambaları
	for side in [-1.0, 1.0]:
		for c2 in [11.0, 14.0]:
			bx(side * (W * 0.5 - 0.35), 1.5, c2, 0.6, 3.0, 1.6, Color(0.5, 0.36, 0.42), true)
			bx(side * (W * 0.5 - 0.66), 1.6, c2, 0.02, 0.5, 0.04, Color(0.85, 0.72, 0.3))
			bx(side * (W * 0.5 - 0.66), 1.5, c2, 0.02, 2.8, 0.03, Color(0.3, 0.2, 0.26))
	cy(W * 0.5 - 1.4, 0.4, 3.0, 0.9, 0.8, Color(0.62, 0.62, 0.6), 10)
	sp(W * 0.5 - 1.4, 1.9, 3.0, Vector3(1.4, 2.2, 1.4), Color(0.3, 0.5, 0.3))
	for c3 in [[-4.0, 5.0], [4.0, 5.0], [-4.0, 12.0], [4.0, 12.0]]:
		gl("cyl", c3[0], H - 0.05, c3[1], Vector3(0.7, 0.06, 0.7), Color(0.98, 0.98, 0.95))
	lamp(0, H - 1.0, 7.0, Color(0.96, 0.98, 1.0), 1.3, 14.0)
	lamp(0, H - 1.0, 14.0, Color(0.96, 0.98, 1.0), 1.1, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": 0.0, "desk_d": dd, "seat_d": D - 1.7, "anbu_x": 3.4,
		"adv": Vector2(2.8, D - 2.6), "envoy": Vector2(4.8, D - 4.8), "pet_d": 9.0, "ev_d": 7.6,
		"sq_d": 3.8, "dept_d": 3.8, "fushin_d": 2.6, "clerk": Vector2(5.0, 3.0), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(5.0, 2.2, 3.0, Color(0.5, 0.36, 0.42))


## RAİKAGE MAKAMI (ref Raikages_Office_Inside.png): Kumo'nun en yüksek kulesinin tepesi; arka yarım daire boydan boya ızgaralı cam,
## mavi halı, kırmızı kanepe + gri alçak sehpa, halter sehpası + halter + dambıllar, tavandan kum torbası; koltuğun arkasında 筋 tablosu,
## Raikage'nin ağır masası (sık sık kırdığı).
func _raikage_office(vid: String) -> void:
	var R := 11.0
	var W := 2.0 * R
	var D := 2.0 * R
	var H := 7.0
	var white := Color(0.88, 0.88, 0.86)
	var steel := Color(0.3, 0.33, 0.38)
	plain_shell = true
	side_d = R
	open_back = true   # ızgaralı cam gerçek açıklık: arkada Kumo'nun kayalıkları (pencere manzarası)
	shell(W, D, H, white, Color(0.36, 0.52, 0.66), false)
	_round_back(R, H, 18, func(a: float, x: float, d: float, yaw: float, w: float) -> void:
		var back: bool = absf(a) < 0.12
		if back:   # koltuğun arkası: dolu duvar + 筋 tablosu
			bx(x, H * 0.5, d, w + 0.2, H, 0.3, white, true, Vector3(0, yaw, 0))
		else:
			bx(x, 0.25, d, w, 0.5, 0.3, steel, true, Vector3(0, yaw, 0))
			# ref: sıcak turuncu cam (aşağısı koyu turuncu, yukarısı açık), kalın koyu çerçeveler
			col_box(x, H * 0.5, d, w, H, 0.3, Vector3(0, yaw, 0))
			for hy in [H * 0.25, H * 0.5, H * 0.75]:
				bx(x, hy, d, w, 0.2, 0.18, steel.darkened(0.3), false, Vector3(0, yaw, 0))
		var ae := a + PI * 0.5 / 18.0
		bx(sin(ae) * R, H * 0.5, R + cos(ae) * R, 0.3, H, 0.26, steel.darkened(0.3), true, Vector3(0, -rad_to_deg(ae), 0)))
	bx(0, 4.0, D - 0.28, 1.6, 2.2, 0.06, Color(0.85, 0.8, 0.66))
	_kj("筋", Vector3(0, 4.0, D - 0.32), 1.4, Color(0.1, 0.1, 0.1))
	# masa: ağır, koyu; masa üstü evrak; Raikage koltuğu
	var dd := D - 3.6
	bx(0, 0.55, dd, 5.0, 1.1, 1.6, Color(0.24, 0.2, 0.18), true)
	bx(0, 1.13, dd, 5.2, 0.06, 1.75, Color(0.34, 0.28, 0.24))
	_kj("雷", Vector3(0, 0.6, dd - 0.82), 0.7, Color(0.92, 0.78, 0.2))
	for q in 4:
		bx(-1.5 + q * 1.0, 1.2, dd, 0.5, 0.05 + 0.04 * q, 0.4, Color(0.9, 0.9, 0.88))
	kage_chair(D - 2.0, 0.61, Color(0.22, 0.22, 0.26), Color(0.7, 0.62, 0.36), 2.0, 1.3)   # geniş koyu metal koltuk, altın döşeme
	# kırmızı kanepe + gri sehpa (sol önde)
	var cx := -5.5
	var cd := 7.5
	bx(cx - 1.6, 0.35, cd, 1.0, 0.7, 3.0, Color(0.72, 0.2, 0.18), true)
	bx(cx - 2.0, 0.95, cd, 0.22, 0.9, 3.0, Color(0.62, 0.16, 0.14))
	for sz in [-1.0, 1.0]:
		bx(cx - 1.6, 0.8, cd + sz * 1.45, 1.0, 0.3, 0.2, Color(0.62, 0.16, 0.14))
	bx(cx, 0.32, cd, 1.6, 0.64, 1.0, Color(0.55, 0.56, 0.58), true)
	# halter sehpası + halter + dambıllar (sağda)
	var gx := 5.5
	var gd := 9.0
	bx(gx, 0.4, gd, 0.6, 0.12, 2.4, Color(0.5, 0.6, 0.44), true)
	for sz in [-1.0, 1.0]:
		bx(gx, 0.2, gd + sz * 1.0, 0.5, 0.4, 0.1, steel)
	for sx in [-1.0, 1.0]:
		bx(gx + sx * 0.45, 0.8, gd + 0.9, 0.08, 1.0, 0.08, steel)
	cy(gx, 1.3, gd + 0.9, 0.06, 2.2, Color(0.7, 0.72, 0.75), 8, Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		cy(gx + sx * 1.0, 1.3, gd + 0.9, 0.8, 0.14, Color(0.2, 0.2, 0.22), 14, Vector3(0, 0, 90))
	for q in 3:
		var dpx := gx + 1.6 + q * 0.5
		cy(dpx, 0.12, gd - 1.4, 0.06, 0.4, Color(0.7, 0.72, 0.75), 8, Vector3(0, 0, 90))
		for sx in [-1.0, 1.0]:
			cy(dpx + sx * 0.18, 0.12, gd - 1.4, 0.24, 0.08, Color(0.2, 0.2, 0.22), 10, Vector3(0, 0, 90))
	bx(gx - 1.2, H - 1.0, gd - 3.0, 0.04, 2.0, 0.04, Color(0.2, 0.2, 0.22))   # kum torbası
	cy(gx - 1.2, H - 2.9, gd - 3.0, 0.7, 1.8, Color(0.55, 0.3, 0.2), 12)
	lamp(0, H - 1.2, 8.0, Color(1.0, 0.92, 0.76), 1.3, 15.0)
	lamp(0, H - 1.2, 16.0, Color(1.0, 0.92, 0.76), 1.2, 13.0, false)
	_office_people(vid, {"W": W, "D": D, "y": 0.0, "desk_d": dd, "seat_d": D - 2.0, "anbu_x": 3.8,
		"adv": Vector2(2.8, D - 3.0), "envoy": Vector2(4.8, D - 5.4), "pet_d": 12.0, "ev_d": 10.6,
		"sq_d": 4.0, "dept_d": 4.0, "fushin_d": 2.6, "clerk": Vector2(5.0, 3.0), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(5.0, 2.2, 3.0, Color(0.24, 0.2, 0.18))


## TSUCHIKAGE MAKAMI (KAYNAK BULUNAMADI — Narutopedia'da makamın iç görüntüsü yok; Iwagakure'nin kayaya oyulmuş kuleleri ve köyün
## taş-kızıl dilinden tasarlandı): kaba yontulmuş kaya blokları (düzensiz), kalın kaya sütunlar, arkada dar ve yüksek yarık pencereler,
## taştan oyma masa (önünde 土 kabartma), kızıl 土影 sancağı, kaya bonsai, duvar oyuklarında yağ kandilleri, kızıl halı.
func _tsuchikage_office(vid: String) -> void:
	var R := 10.0
	var W := 2.0 * R
	var D := 2.0 * R
	var H := 7.0
	var rock := Color(0.56, 0.46, 0.36)
	var red := Color(0.6, 0.24, 0.16)
	plain_shell = true
	side_d = R
	open_back = true   # yarıklardan dışarısı görünsün (kare arka duvar yok)
	shell(W, D, H, rock, Color(0.42, 0.36, 0.3), false)
	_round_back(R, H, 14, func(a: float, x: float, d: float, yaw: float, w: float) -> void:
		var slit: bool = absf(a) < 1.2 and int(round(a * 10.0)) % 4 == 0
		var rc := rock.darkened(randf() * 0.1)
		if slit:   # dar yüksek yarık GERÇEK açıklık (y 1.8..5.0, 0.5 m): kayanın ardında Iwa'nın kanyonu görünür
			var tg := Vector2(cos(a), -sin(a))
			bx(x, 0.9, d, w, 1.8, 0.6, rc, false, Vector3(0, yaw, 0))
			bx(x, (5.0 + H) * 0.5, d, w, H - 5.0, 0.6, rc, false, Vector3(0, yaw, 0))
			var sw := (w - 0.5) * 0.5
			for e in [-1.0, 1.0]:
				bx(x + tg.x * e * (0.25 + sw * 0.5), 3.4, d + tg.y * e * (0.25 + sw * 0.5), sw + 0.02, 3.2, 0.6, rc, false, Vector3(0, yaw, 0))
			col_box(x, H * 0.5, d, w, H, 0.6, Vector3(0, yaw, 0))
		else:
			bx(x, H * 0.5, d, w, H, 0.6, rc, true, Vector3(0, yaw, 0))
		for q in (0 if slit else 3):   # düzensiz kaya çıkıntıları (yarığın önünü kapatmasın)
			bx(x - sin(a) * 0.35, randf_range(0.6, H - 0.6), d - cos(a) * 0.35, w * randf_range(0.3, 0.7), randf_range(0.6, 1.4), 0.3, rock.darkened(randf_range(0.0, 0.2)), false, Vector3(randf_range(-6, 6), yaw, randf_range(-6, 6))))
	for side in [-1.0, 1.0]:
		for q in 8:
			bx(side * (R - 0.25), randf_range(0.6, H - 0.6), randf_range(0.8, R), 0.4, randf_range(0.6, 1.6), randf_range(0.8, 2.0), rock.darkened(randf_range(0.05, 0.2)))
		for c in [3.0, 8.0]:   # kaya sütunlar (solda balkonu taşır)
			cy(side * (7.9 if side < 0.0 else 6.5), H * 0.5, c, 1.2, H, rock.darkened(0.12), 8)
	# taş masa + 土 + kızıl sancak + kaya bonsai + kandiller
	var dd := D - 4.0
	bx(0, 0.55, dd, 4.6, 1.1, 1.6, rock.darkened(0.18), true)
	bx(0, 1.13, dd, 4.8, 0.08, 1.7, rock.lightened(0.05))
	_kj("土", Vector3(0, 0.6, dd - 0.82), 0.7, red.darkened(0.2))
	kage_chair(D - 2.4, 0.56, rock.darkened(0.25), red.darkened(0.2), 1.7)   # taş taht, kızıl döşeme
	bx(0, 4.6, D - 0.7, 1.6, 3.2, 0.05, red)
	_kj("土\n影", Vector3(0, 4.6, D - 0.74), 0.9, Color(0.95, 0.88, 0.7))
	cy(-3.0, 0.5, dd + 0.4, 0.9, 1.0, rock.darkened(0.25), 10)
	for q in 4:
		bx(-3.0 + randf_range(-0.2, 0.2), 1.3 + q * 0.18, dd + 0.4, 0.6 - q * 0.1, 0.3, 0.5, rock.lightened(0.05))
	sp(-3.0, 2.2, dd + 0.4, Vector3(0.9, 0.5, 0.9), Color(0.3, 0.42, 0.26))
	for c in [[-R + 0.7, 5.0], [R - 0.7, 5.0], [-R + 0.7, 11.0], [R - 0.7, 11.0]]:   # duvara asılı yağ kandili (demir kase + alev)
		var sxc: float = signf(c[0])
		bx(c[0] - sxc * 0.15, 2.3, c[1], 0.5, 0.08, 0.08, Color(0.2, 0.18, 0.16))
		cy(c[0] - sxc * 0.35, 2.3, c[1], 0.34, 0.14, Color(0.24, 0.2, 0.17), 10)
		gl("sphere", c[0] - sxc * 0.35, 2.48, c[1], Vector3(0.14, 0.24, 0.14), Color(1.0, 0.68, 0.32))
		lamp(c[0] - sxc * 0.8, 2.6, c[1], Color(1.0, 0.66, 0.34), 0.9, 7.0, false)
	bx(0, 0.025, 9.0, 3.0, 0.02, 10.0, red.darkened(0.1))
	lamp(0, H - 1.4, 8.0, Color(1.0, 0.8, 0.55), 1.7, 16.0)
	lamp(0, H - 1.4, 15.0, Color(1.0, 0.8, 0.55), 1.5, 14.0, false)
	_office_people(vid, {"W": W, "D": D, "y": 0.0, "desk_d": dd, "seat_d": D - 2.4, "anbu_x": 3.6,
		"adv": Vector2(2.6, D - 3.4), "envoy": Vector2(4.6, D - 5.6), "pet_d": 11.0, "ev_d": 9.6,
		"sq_d": 4.0, "dept_d": 4.0, "fushin_d": 2.6, "clerk": Vector2(5.0, 3.0), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(5.0, 2.2, 3.0, rock.darkened(0.2))


## TANI MECLİS MAĞARASI (kaynak yok; Nehirler Ülkesi'nin vadi köyü + Kagerō baskını): kanyon duvarına oyulmuş yüksek salon —
## kaba kumtaşı duvarlar (düzensiz bloklar), ağır ahşap payanda ve kirişler; arkada yontulmuş kaya kürsü ve liderin oturağı, üstünde
## 谷 oyması; ortada zemine oyulmuş, gerçek su akan nehir kanalı (Nehirler Ülkesi) ve üstünde küçük taş köprü; sağda vadi ve nehir
## haritası masası; sol duvarda Kagerō'dan alınmış yırtık sancaklar (köyün "zaferi"); duvar oyuklarında yağ kandilleri.
func _tani_hall(vid: String) -> void:
	var W := 24.0
	var D := 28.0
	var H := 9.0
	var sand := Color(0.66, 0.52, 0.38)
	var tw := Color(0.34, 0.23, 0.15)
	plain_shell = true
	shell(W, D, H, sand, Color(0.48, 0.38, 0.28), false)
	for side in [-1.0, 1.0]:   # düzensiz kaya blokları
		for q in 26:
			bx(side * (W * 0.5 - rng.randf_range(0.05, 0.35)), rng.randf_range(0.5, H - 0.5), rng.randf_range(0.5, D - 0.5), 0.5, rng.randf_range(0.8, 2.2), rng.randf_range(1.0, 2.6), sand.darkened(rng.randf_range(0.0, 0.18)))
	for q in 16:
		bx(rng.randf_range(-W * 0.5, W * 0.5), H - rng.randf_range(0.1, 0.5), rng.randf_range(0.5, D - 0.5), rng.randf_range(1.2, 3.0), 0.6, rng.randf_range(1.2, 3.0), sand.darkened(rng.randf_range(0.05, 0.2)))
	for dd_ in [5.0, 11.0, 17.0, 23.0]:   # ahşap payandalar + kirişler
		for sx in [-1.0, 1.0]:
			bx(sx * (W * 0.5 - 1.0), H * 0.5, dd_, 0.6, H, 0.6, tw, true)
		bx(0, H - 0.8, dd_, W - 1.0, 0.6, 0.6, tw)
	# zemine oyulmuş su kanalı (sol-sağ boyunca) + taş köprü
	var cd := 9.0
	bx(0, 0.02, cd, W - 2.0, 0.02, 1.6, Color(0.36, 0.3, 0.24))
	bx(0, 0.04, cd, W - 2.0, 0.02, 1.2, Color(0.3, 0.52, 0.56))
	for sz in [-1.0, 1.0]:
		bx(0, 0.08, cd + sz * 0.85, W - 2.0, 0.16, 0.2, sand.darkened(0.2))
	bx(0, 0.25, cd, 3.0, 0.18, 2.2, sand.darkened(0.1), true)
	# kaya kürsü + oturak + 谷 oyması
	var DY := 0.8
	bx(0, 0.4, D - 4.0, 10.0, 0.8, 5.0, sand.darkened(0.12), true)
	for st in 2:
		bx(0, 0.2 + st * 0.2, D - 6.8 + st * 0.3, 4.0, 0.2 + st * 0.2, 0.8, sand.darkened(0.08))
	bx(0, DY + 0.35, D - 2.8, 1.8, 0.7, 1.1, sand.darkened(0.2), true)
	bx(0, DY + 1.3, D - 2.3, 1.8, 2.0, 0.3, sand.darkened(0.2))
	bx(0, DY + 0.72, D - 2.8, 1.6, 0.05, 0.9, Color(0.66, 0.4, 0.22))
	_kj("谷", Vector3(0, 6.0, D - 0.1), 2.0, Color(0.32, 0.18, 0.1))
	var dd := D - 4.6
	low_table(0, dd + 0.4, 2.0, 0.8)
	# harita masası (sağ): vadi + nehir çizgileri
	bx(7.0, 0.85, 14.0, 2.4, 0.1, 4.4, tw.lightened(0.1))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(7.0 + sx * 1.0, 0.42, 14.0 + sz * 2.0, 0.16, 0.84, 0.16, tw)
	bx(7.0, 0.91, 14.0, 2.2, 0.01, 4.2, Color(0.86, 0.78, 0.6))
	for q in 7:
		bx(7.0 + sin(q * 0.9) * 0.5, 0.92, 12.2 + q * 0.6, 0.12, 0.01, 0.7, Color(0.3, 0.5, 0.62), false, Vector3(0, 30.0 * sin(q * 1.3), 0))
	# Kagerō sancakları (sol duvar): yırtık turuncu-kırmızı bezler, 陽炎
	for q in 3:
		var bd2 := 12.0 + q * 3.2
		bx(-W * 0.5 + 0.5, 4.8, bd2, 0.1, 0.1, 1.8, tw)
		bx(-W * 0.5 + 0.5, 3.6, bd2, 0.04, 2.4, 1.5, Color(0.78, 0.36, 0.16).darkened(0.1 * q))
		bx(-W * 0.5 + 0.5, 2.3, bd2 + 0.4, 0.04, 0.4, 0.6, Color(0.78, 0.36, 0.16).darkened(0.1 * q))   # yırtık uç
		_kj("陽炎", Vector3(-W * 0.5 + 0.56, 3.8, bd2), 0.4, Color(0.98, 0.9, 0.7))
	# duvar oyuklarında kandiller
	for c in [[-W * 0.5 + 0.6, 4.0], [W * 0.5 - 0.6, 4.0], [-W * 0.5 + 0.6, 20.0], [W * 0.5 - 0.6, 20.0]]:
		bx(c[0], 2.4, c[1], 0.5, 0.6, 0.6, Color(0.16, 0.12, 0.1))
		gl("sphere", c[0], 2.35, c[1], Vector3(0.12, 0.18, 0.12), Color(1.0, 0.7, 0.35))
		lamp(c[0] * 0.9, 2.5, c[1], Color(1.0, 0.68, 0.36), 0.8, 7.0, false)
	lamp(0, H - 2.0, 8.0, Color(1.0, 0.8, 0.55), 1.2, 13.0)
	lamp(0, H - 2.0, 20.0, Color(1.0, 0.8, 0.55), 1.1, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": DY, "desk_d": dd, "seat_d": D - 2.8, "anbu_x": 3.4,
		"adv": Vector2(2.6, D - 4.0), "envoy": Vector2(4.6, D - 6.6), "pet_d": 18.5, "ev_d": 17.0,
		"sq_d": 4.6, "dept_d": 4.6, "fushin_d": 2.6, "clerk": Vector2(4.0, 3.2), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(4.0, 2.4, 3.0, tw)


## SHIMO MECLİS UZUN EVİ (kaynak yok; Ayaz Ülkesi + kırağı köyü + Itachi Shinden'in kanlı ittifak görüşmesi): koyu katranlı ahşap,
## kalın kirişli yüksek salon; arkada boydan büyük taş ocak (yanan ateş), önünde liderin kürk serili kürsüsü; ortada uzun harita
## masası (Ayaz Ülkesi + komşular, üstünde kırık mühürlü antlaşma tomarı); yanlarda kürk serili banklar, duvarlarda kırağılı
## pencereler, mızrak / senbon rafı; tavandan zincirli demir fenerler.
func _shimo_hall(vid: String) -> void:
	var W := 24.0
	var D := 28.0
	var H := 8.0
	var tar := Color(0.3, 0.24, 0.2)
	var stone := Color(0.5, 0.52, 0.55)
	plain_shell = true
	shell(W, D, H, tar, Color(0.3, 0.25, 0.2), false)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.06), 0.7, D * 0.5, 0.12, 1.4, D, stone)
		for q in 3:
			bx(side * (W * 0.5 - 0.12), 0.25 + q * 0.45, D * 0.5, 0.02, 0.04, D, stone.darkened(0.25))
		var k := 0.0
		while k <= D:
			bx(side * (W * 0.5 - 0.2), H * 0.5, k, 0.4, H, 0.4, tar.darkened(0.25), true)
			k += 4.0
		for wd_ in [6.0, 14.0, 22.0]:
			gl("box", side * (W * 0.5 - 0.08), 2.8, wd_, Vector3(0.03, 1.4, 1.8), Color(0.82, 0.9, 1.0))
			bx(side * (W * 0.5 - 0.12), 2.1, wd_, 0.12, 0.14, 2.0, Color(0.92, 0.96, 1.0))   # pencere dibi kırağı
			bx(side * (W * 0.5 - 0.12), 2.8, wd_, 0.06, 1.4, 0.08, tar.darkened(0.3))
	for dd_ in [4.0, 8.0, 12.0, 16.0, 20.0, 24.0]:
		bx(0, H - 0.4, dd_, W, 0.5, 0.5, tar.darkened(0.3))
	# büyük taş ocak (arka duvar)
	bx(0, 2.6, D - 0.8, 6.0, 5.2, 1.6, stone, true)
	bx(0, 1.2, D - 1.62, 3.4, 2.2, 0.1, Color(0.08, 0.06, 0.05))
	gl("box", 0, 0.7, D - 1.5, Vector3(2.6, 0.9, 0.3), Color(1.0, 0.48, 0.16))
	for q in 4:
		bx(-0.9 + q * 0.6, 0.35, D - 1.4, 0.18, 0.18, 1.0, Color(0.32, 0.22, 0.14), false, Vector3(0, 20.0 * q, 0))
	bx(0, 5.6, D - 0.8, 4.0, 0.3, 1.8, stone.darkened(0.15))
	bx(0, 6.8, D - 0.5, 2.0, 2.4, 1.0, stone.darkened(0.08))
	lamp(0, 1.4, D - 2.6, Color(1.0, 0.55, 0.22), 1.6, 12.0)
	# kürsü + kürk + liderin oturağı
	var DY := 0.4
	bx(0, 0.2, D - 4.4, 10.0, 0.4, 3.6, tar.darkened(0.1), true)
	bx(0, DY + 0.02, D - 4.2, 3.4, 0.04, 2.4, Color(0.86, 0.84, 0.8))
	bx(0, DY + 0.25, D - 3.4, 1.4, 0.5, 0.9, tar.lightened(0.05), true)
	bx(0, DY + 0.9, D - 3.0, 1.4, 1.3, 0.16, tar.lightened(0.05))
	var dd := D - 5.4
	# uzun harita masası (ortada)
	bx(0, 0.85, 13.0, 3.0, 0.12, 9.0, tar.lightened(0.08))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(sx * 1.3, 0.42, 13.0 + sz * 4.2, 0.2, 0.84, 0.2, tar.darkened(0.2))
	bx(0, 0.92, 13.0, 2.6, 0.01, 6.0, Color(0.86, 0.8, 0.64))
	for q in 8:
		bx(rng.randf_range(-1.0, 1.0), 0.93, 13.0 + rng.randf_range(-2.6, 2.6), 0.02, 0.01, rng.randf_range(0.6, 1.6), Color(0.3, 0.42, 0.56), false, Vector3(0, rng.randf() * 180.0, 0))
	cy(0.6, 0.96, 15.4, 0.14, 0.9, Color(0.9, 0.86, 0.74), 8, Vector3(0, 0, 90))   # antlaşma tomarı
	bx(0.6, 0.96, 15.4, 0.16, 0.16, 0.06, Color(0.7, 0.12, 0.1))                     # kırık mühür
	for sx in [-1.0, 1.0]:   # kürk serili banklar
		bx(sx * 2.4, 0.4, 13.0, 0.7, 0.8, 8.0, tar)
		bx(sx * 2.4, 0.82, 13.0, 0.8, 0.06, 8.2, Color(0.82, 0.8, 0.76))
	# mızrak / senbon rafı (sağ duvar)
	bx(W * 0.5 - 0.5, 1.8, 9.0, 0.3, 0.12, 3.0, tar.darkened(0.2))
	for q in 7:
		bx(W * 0.5 - 0.6, 1.6, 7.8 + q * 0.4, 0.05, 3.0, 0.05, Color(0.62, 0.66, 0.7))
	# zincirli demir fenerler
	for c in [[-5.0, 6.0], [5.0, 6.0], [-5.0, 18.0], [5.0, 18.0]]:
		bx(c[0], H - 1.2, c[1], 0.04, 2.0, 0.04, Color(0.2, 0.2, 0.22))
		bx(c[0], H - 2.4, c[1], 0.5, 0.6, 0.5, Color(0.2, 0.2, 0.22))
		gl("box", c[0], H - 2.4, c[1], Vector3(0.36, 0.44, 0.36), Color(1.0, 0.76, 0.42))
	lamp(0, H - 2.0, 8.0, Color(1.0, 0.78, 0.5), 1.0, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": DY, "desk_d": dd, "seat_d": D - 3.4, "anbu_x": 3.6,
		"adv": Vector2(2.6, D - 4.4), "envoy": Vector2(4.6, D - 6.6), "pet_d": 19.5, "ev_d": 18.0,
		"sq_d": 5.0, "dept_d": 5.0, "fushin_d": 2.6, "clerk": Vector2(4.0, 3.2), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(4.0, 2.4, 3.0, tar)


## YU MECLİS SALONU (kaynak: Narutopedia "kaplıca otelleriyle dolu köy" — ryokan iç mimarisi): geniş tatami salon, açık ahşap
## dikmeler ve çıtalı tavan, iki yanda aydınlık shoji duvarlar; arkada tokonoma (湯 parşömeni + ikebana) önünde liderin alçak
## masası ve minderi; sağda yarım duvar arkasında ahşap (hinoki) iç kaplıca küveti ve üstünde buhar; solda çay köşesi (alçak masa,
## demlik, fincanlar); duvarda Sıcak Su Ülkesi yol haritası (köyün işi: turist yollarını korumak), kapı yanında patates sepetleri.
func _yu_hall(vid: String) -> void:
	var W := 24.0
	var D := 26.0
	var H := 6.5
	var tim := Color(0.52, 0.38, 0.24)
	plain_shell = true
	shell(W, D, H, Color(0.9, 0.86, 0.76), Color(0.55, 0.42, 0.28), false)
	for side in [-1.0, 1.0]:
		var k := 0.0
		while k <= D:
			bx(side * (W * 0.5 - 0.1), H * 0.5, k, 0.24, H, 0.24, tim)
			k += 2.6
		for wd_ in [5.0, 11.0, 17.0]:
			gl("box", side * (W * 0.5 - 0.06), 2.2, wd_, Vector3(0.02, 2.4, 3.6), Color(0.98, 0.92, 0.76))
			for q in 6:
				bx(side * (W * 0.5 - 0.09), 2.2, wd_ - 1.5 + q * 0.6, 0.04, 2.4, 0.04, tim)
			for yy in [1.4, 2.2, 3.0]:
				bx(side * (W * 0.5 - 0.09), yy, wd_, 0.04, 0.04, 3.6, tim)
		bx(side * (W * 0.5 - 0.06), 0.45, D * 0.5, 0.08, 0.9, D, tim.lightened(0.06))
	for q in int(D / 1.0):
		bx(0, H - 0.1, q * 1.0, W, 0.05, 0.08, tim.lightened(0.12))
	for dd_ in [6.5, 13.0, 19.5]:
		bx(0, H - 0.3, dd_, W, 0.4, 0.3, tim)
	tatami(-7.6, 3.0, 17, 10)
	# tokonoma: arka duvarda girintili niş, parşömen + ikebana
	bx(0, 0.15, D - 0.9, 5.0, 0.3, 1.6, tim.darkened(0.2), true)
	bx(0, H * 0.5, D - 0.05, 5.4, H, 0.08, Color(0.82, 0.76, 0.62))
	bx(0, 3.1, D - 0.12, 1.3, 2.4, 0.03, Color(0.95, 0.93, 0.86))
	bx(0, 4.35, D - 0.14, 1.4, 0.08, 0.06, tim.darkened(0.3))
	bx(0, 1.85, D - 0.14, 1.4, 0.08, 0.06, tim.darkened(0.3))
	_kj("湯", Vector3(0, 3.2, D - 0.15), 1.0, Color(0.15, 0.12, 0.1))
	cy(1.6, 0.5, D - 0.9, 0.3, 0.4, Color(0.3, 0.32, 0.36), 8)
	for q in 5:
		bx(1.6 + rng.randf_range(-0.2, 0.2), 1.0, D - 0.9, 0.04, 0.9, 0.04, Color(0.3, 0.48, 0.24), false, Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)))
	sp(1.5, 1.4, D - 0.9, Vector3(0.18, 0.18, 0.18), Color(0.95, 0.55, 0.6))
	# liderin alçak masası + minder
	var DY := 0.06
	var dd := D - 3.6
	low_table(0, dd, 2.2, 1.0)
	cushion(0, D - 2.4, Color(0.16, 0.22, 0.4))
	for k in 3:
		bx(-0.6 + k * 0.6, 0.39, dd, 0.36, 0.02, 0.48, Color(0.94, 0.92, 0.85))
	# iç kaplıca küveti (sağ, yarım duvar arkasında)
	var bxp := 7.5
	var bdp := 15.0
	bx(bxp - 3.4, 0.6, bdp, 0.2, 1.2, 6.0, tim)   # yarım duvar
	bx(bxp, 0.4, bdp, 5.0, 0.8, 4.4, Color(0.72, 0.56, 0.36), true)    # hinoki küvet
	bx(bxp, 0.72, bdp, 4.4, 0.04, 3.8, Color(0.5, 0.74, 0.72))
	for q in 6:
		gl("box", bxp + rng.randf_range(-1.6, 1.6), 1.6 + rng.randf() * 1.2, bdp + rng.randf_range(-1.2, 1.2), Vector3(0.9, 0.9, 0.04), Color(1.0, 1.0, 1.0, 0.12))
	bx(bxp - 2.4, 0.6, bdp + 2.6, 0.5, 0.4, 0.5, Color(0.72, 0.56, 0.36))   # kova
	# çay köşesi (sol)
	low_table(-7.0, 12.0, 1.4, 1.0)
	for c in [[-7.0, 11.0], [-7.0, 13.0], [-8.2, 12.0], [-5.8, 12.0]]:
		cushion(c[0], c[1], Color(0.5, 0.3, 0.22))
	cy(-7.0, 0.46, 12.0, 0.22, 0.2, Color(0.24, 0.26, 0.24), 8)
	for q in 3:
		cy(-7.3 + q * 0.3, 0.42, 11.7, 0.08, 0.08, Color(0.88, 0.86, 0.8), 6)
	# yol haritası (sol duvar)
	bx(-W * 0.5 + 0.1, 2.6, 19.5, 0.04, 1.8, 2.6, Color(0.88, 0.8, 0.62))
	for q in 6:
		bx(-W * 0.5 + 0.12, 2.0 + rng.randf() * 1.2, 18.5 + rng.randf() * 2.0, 0.02, 0.04, rng.randf_range(0.6, 1.4), Color(0.6, 0.3, 0.2), false, Vector3(rng.randf_range(-40, 40), 0, 0))
	for q in 4:
		sp(-W * 0.5 + 0.13, 2.0 + rng.randf() * 1.2, 18.5 + rng.randf() * 2.0, Vector3(0.1, 0.1, 0.03), Color(0.2, 0.4, 0.6))
	# kapı yanında patates sepetleri
	for c in [[-3.6, 1.6], [-4.4, 2.2]]:
		cy(c[0], 0.25, c[1], 0.7, 0.5, Color(0.6, 0.46, 0.26), 10)
		for q in 5:
			sp(c[0] + rng.randf_range(-0.2, 0.2), 0.52, c[1] + rng.randf_range(-0.2, 0.2), Vector3(0.16, 0.12, 0.13), Color(0.62, 0.48, 0.3))
	for c in [[-6.0, 6.0], [6.0, 6.0], [-6.0, 19.0], [6.0, 19.0]]:
		paper_lantern(c[0], H - 1.3, c[1])
	lamp(0, H - 1.0, 8.0, Color(1.0, 0.84, 0.6), 1.3, 13.0)
	lamp(0, H - 1.0, 19.0, Color(1.0, 0.84, 0.6), 1.2, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": DY, "desk_d": dd, "seat_d": D - 2.4, "anbu_x": 3.2,
		"adv": Vector2(2.4, D - 3.0), "envoy": Vector2(4.4, D - 5.2), "pet_d": 15.5, "ev_d": 14.0,
		"sq_d": 5.0, "dept_d": 5.0, "fushin_d": 2.6, "clerk": Vector2(4.0, 3.2), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(4.0, 2.4, 3.0, tim)


## OTO SIĞINAĞI (ref refs/oto/Kusagakure_Hideout.png: "içeride çok sayıda oda ve gözlerinde mum yanan dev bir kıvrık yılan heykeli";
## Narutopedia: tüm sığınaklarda laboratuvar). Uzun yeraltı salonu: kaba kesme taş duvarlar + kemerli tavan kirişleri, arkada duvar
## boyu kıvrık taş yılan başı (iki gözünde mum), önünde ahşap korkuluklu kürsü ve liderin taht minderi; iki yanda laboratuvar
## masaları (cam kavanozlar, yeşil sıvı tüpleri, parşömenler), yan duvarda demir parmaklıklı hücre nişleri; mum ışığı, loş.
func _oto_lab(vid: String) -> void:
	var W := 24.0
	var D := 30.0
	var H := 8.0
	var st := Color(0.44, 0.42, 0.41)
	var dk := Color(0.2, 0.19, 0.2)
	var wood := Color(0.32, 0.22, 0.15)
	plain_shell = true
	shell(W, D, H, st, Color(0.25, 0.24, 0.25), false)
	for side in [-1.0, 1.0]:   # kesme taş sıraları
		var yy := 0.5
		var row := 0
		while yy < H - 0.3:
			var k := 0.6 * float(row % 2)
			while k < D:
				bx(side * (W * 0.5 - 0.04), yy, k + 0.6, 0.05, 0.05, 1.15, st.darkened(0.2))
				k += 1.2
			bx(side * (W * 0.5 - 0.04), yy, D * 0.5, 0.04, 0.06, D, st.darkened(0.25))
			yy += 0.6
			row += 1
	for dd_ in [4.0, 10.0, 16.0, 22.0]:   # kemer kirişleri
		bx(0, H - 0.3, dd_, W, 0.6, 0.8, st.darkened(0.15))
		for sx in [-1.0, 1.0]:
			bx(sx * (W * 0.5 - 0.5), H * 0.5, dd_, 1.0, H, 0.9, st.darkened(0.1), true)
	# zemin taş levhalar
	var zx := -W * 0.5
	while zx < W * 0.5:
		bx(zx, 0.012, D * 0.5, 0.04, 0.01, D, dk)
		zx += 1.5
	var zd := 0.0
	while zd < D:
		bx(0, 0.013, zd, W, 0.01, 0.04, dk)
		zd += 1.5
	# arka duvar: dev kıvrık yılan başı (göz çukurlarında mum) — kabartma taş halkalar + baş
	var sk := Color(0.36, 0.3, 0.27)
	for ring_ in 3:   # duvara yaslı kıvrık gövde: kesintisiz kalın halkalar (her halka içe ve öne), sırtında pul sırası
		var rr := 4.8 - ring_ * 1.3
		var th := 1.9 - ring_ * 0.25
		for q in 56:
			var a := TAU * q / 56.0
			var px := sin(a) * rr * 1.55
			var py := 3.2 + cos(a) * rr * 0.62 - ring_ * 0.2
			var pd := D - 1.3 - ring_ * 0.9
			sp(px, py, pd, Vector3(th, th, th * 0.9), sk.darkened(0.04 * float(ring_)))
			if q % 2 == 0:
				bx(px, py + th * 0.42, pd, 0.5, 0.12, 0.6, sk.darkened(0.25), false, Vector3(0, 0, -rad_to_deg(a) * 0.0))
	# baş: halkaların ortasından öne uzanan uzun, yassı yılan başı (ağzı kapalı), üstte iki göz çukurunda mum
	var hd_ := D - 5.2
	sp(0, 3.4, hd_ + 1.2, Vector3(2.6, 2.4, 3.0), sk.darkened(0.06))     # boyun
	sp(0, 3.7, hd_, Vector3(3.8, 2.2, 5.6), sk)                        # kafa
	sp(0, 3.4, hd_ - 2.2, Vector3(2.8, 1.5, 3.0), sk.lightened(0.04))  # burun
	bx(0, 3.05, hd_ - 1.2, 3.0, 0.08, 4.4, Color(0.12, 0.08, 0.07))    # ağız çizgisi
	for sx in [-1.0, 1.0]:
		sp(sx * 1.25, 4.55, hd_ - 0.2, Vector3(1.1, 0.7, 1.3), Color(0.08, 0.06, 0.05))   # göz çukuru
		cy(sx * 1.25, 4.6, hd_ - 0.2, 0.16, 0.36, Color(0.92, 0.9, 0.8), 6)
		gl("sphere", sx * 1.25, 4.88, hd_ - 0.2, Vector3(0.12, 0.2, 0.12), Color(1.0, 0.7, 0.3))
		lamp(sx * 1.25, 5.0, hd_ - 0.8, Color(1.0, 0.6, 0.28), 1.0, 7.0, false)
		bx(sx * 1.4, 4.9, hd_ - 0.1, 1.4, 0.35, 1.8, sk.darkened(0.2), false, Vector3(0, 0, -14 * sx))   # kaş sırtı
		sp(sx * 0.5, 3.6, hd_ - 3.55, Vector3(0.18, 0.12, 0.12), Color(0.1, 0.08, 0.07))               # burun deliği
	for q in 6:   # kafa üstü pullar
		bx(0, 4.75, hd_ + 1.6 - q * 0.65, 1.6 - q * 0.12, 0.1, 0.5, sk.darkened(0.18))
	# kürsü + ahşap korkuluk (ref) + taht minderi + alçak masa
	var DY := 0.5
	bx(0, 0.25, D - 7.0, 12.0, 0.5, 5.0, st.darkened(0.12), true)
	for sx in [-1.0, 1.0]:
		bx(sx * 6.0, 1.1, D - 7.0, 0.12, 1.2, 5.0, wood)
		bx(sx * 6.0, 1.7, D - 7.0, 0.16, 0.1, 5.2, wood.lightened(0.1))
		for k in 4:
			bx(sx * 6.0, 1.1, D - 9.0 + k * 1.3, 0.14, 1.2, 0.14, wood)
	cushion(0, D - 6.0, Color(0.36, 0.26, 0.48))
	var dd := D - 7.6
	bx(0, DY + 0.34, dd, 2.4, 0.06, 0.9, wood)
	for k in 3:
		bx(-0.7 + k * 0.7, DY + 0.4, dd, 0.4, 0.03, 0.5, Color(0.9, 0.86, 0.76))
	# laboratuvar masaları (iki yan): kavanozlar, yeşil sıvı tüpleri
	for side in [-1.0, 1.0]:
		for k in 2:
			var tx: float = side * 7.0
			var td := 7.0 + k * 7.0
			bx(tx, 0.9, td, 2.0, 0.08, 4.0, Color(0.5, 0.5, 0.5))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					bx(tx + sx * 0.9, 0.45, td + sz * 1.9, 0.08, 0.9, 0.08, dk)
			for q in 6:
				var jx: float = tx + rng.randf_range(-0.7, 0.7)
				var jd := td - 1.6 + q * 0.6
				if q % 2 == 0:
					cy(jx, 1.12, jd, 0.32, 0.38, Color(0.75, 0.85, 0.82), 8)
					sp(jx, 1.05, jd, Vector3(0.2, 0.2, 0.2), [Color(0.4, 0.3, 0.32), Color(0.5, 0.55, 0.4), Color(0.3, 0.3, 0.42)][q % 3])
				else:
					gl("box", jx, 1.2, jd, Vector3(0.1, 0.5, 0.1), Color(0.45, 0.95, 0.5))
			# masanın üstünde büyük cam tüp (dev kavanoz)
			cy(side * 10.6, 1.4, td, 1.4, 2.8, Color(0.62, 0.78, 0.74), 12)
			gl("box", side * 10.6, 1.2, td, Vector3(0.9, 2.2, 0.9), Color(0.3, 0.8, 0.55))
			cy(side * 10.6, 2.9, td, 1.5, 0.2, dk, 12)
	# hücre nişleri (sol duvar, ön): demir parmaklıklar
	for k in 2:
		var cd := 2.6 + k * 0.0
		var cx := -W * 0.5 + 1.0
		bx(cx, 1.4, cd + k * 3.0, 0.1, 2.8, 2.6, Color(0.1, 0.09, 0.1))
		for q in 7:
			bx(cx + 0.9, 1.4, cd + k * 3.0 - 1.2 + q * 0.4, 0.06, 2.8, 0.06, Color(0.3, 0.3, 0.32))
	# tavandan sarkan mor bezler + mumluklar
	for sx in [-1.0, 1.0]:
		bx(sx * 4.0, H - 1.6, D - 9.0, 1.4, 2.6, 0.04, Color(0.36, 0.26, 0.48))
		_kj("音", Vector3(sx * 4.0, H - 1.6, D - 9.04), 0.8, Color(0.92, 0.9, 0.95))
	for c in [[-4.0, 3.0], [4.0, 3.0], [-4.0, 12.0], [4.0, 12.0], [-3.0, 19.0], [3.0, 19.0]]:
		cy(c[0], 1.0, c[1], 0.3, 2.0, dk, 8)
		cy(c[0], 2.08, c[1], 0.12, 0.25, Color(0.92, 0.9, 0.82), 6)
		gl("sphere", c[0], 2.28, c[1], Vector3(0.1, 0.16, 0.1), Color(1.0, 0.72, 0.35))
	lamp(0, 2.6, 6.0, Color(1.0, 0.66, 0.36), 1.1, 12.0)
	lamp(0, 2.6, 16.0, Color(1.0, 0.66, 0.36), 1.0, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": DY, "desk_d": dd, "seat_d": D - 6.0, "anbu_x": 3.5,
		"adv": Vector2(2.6, D - 7.4), "envoy": Vector2(4.6, D - 9.6), "pet_d": 15.0, "ev_d": 13.5,
		"sq_d": 5.0, "dept_d": 5.0, "fushin_d": 2.6, "clerk": Vector2(4.0, 3.2), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(4.0, 2.4, 3.0, wood)


## TAKI LİDER EVİ (ref refs/taki/Takigakure_Head_Residence.png dış; iç: Narutopedia "spartan, masa sandalye yok, lider zeminde
## yükseltilmiş kürsüde oturur" + Shippuden kareleri _tmp/vs/v_taki_00: ihtiyarların deri koltuklu toplantı masası, Fū'nun kitaplıklı,
## demir çaydanlıklı ahşap odası). Büyük tek salon: sıcak tahta duvar + dikmeler + tavan kirişleri, ortada tatami, arkada
## iki basamaklı kürsü (minder + alçak yazı masası + 滝 parşömeni + iki yanda su bitkisi), solda ihtiyarlar köşesi (karşılıklı
## deri koltuklar, kâğıtlı alçak masa), sağda gömme ocak (irori) + asılı demir çaydanlık, sağ duvarda kitaplık, girişte
## bambu oluktan taş tekneye akan su (shishi-odoshi: şelale köyü), çıtalı pencerelerden yeşil orman ışığı.
func _taki_residence(vid: String) -> void:
	var W := 26.0
	var D := 28.0
	var H := 7.5
	var wood := Color(0.58, 0.42, 0.28)
	var post := Color(0.3, 0.2, 0.13)
	var teal := Color(0.2, 0.5, 0.5)
	plain_shell = true
	shell(W, D, H, wood, Color(0.36, 0.26, 0.17), false)
	for side in [-1.0, 1.0]:
		var yy := 0.5
		while yy < H - 0.3:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.02, 0.04, D, post.lightened(0.15))
			yy += 0.5
		var k := 0.0
		while k <= D:
			bx(side * (W * 0.5 - 0.1), H * 0.5, k, 0.22, H, 0.26, post)
			k += 3.5
		for wd_ in [6.0, 13.0, 20.0]:   # çıtalı pencereler
			gl("box", side * (W * 0.5 - 0.05), 2.2, wd_, Vector3(0.03, 1.4, 2.0), Color(0.62, 0.84, 0.64))
			for q in 8:
				bx(side * (W * 0.5 - 0.1), 2.2, wd_ - 1.0 + (q + 0.5) * 0.25, 0.06, 1.4, 0.06, post)
			for yy2 in [1.45, 2.95]:
				bx(side * (W * 0.5 - 0.1), yy2, wd_, 0.12, 0.1, 2.15, post)
	var xx := -W * 0.5
	while xx <= W * 0.5:
		bx(xx, H - 0.2, D * 0.5, 0.3, 0.4, D, post)
		xx += 3.25
	for dd_ in [7.0, 14.0, 21.0]:
		bx(0, H - 0.5, dd_, W, 0.35, 0.3, post.darkened(0.1))
	# zemin tahta çizgileri + ortada tatami
	var zx := -W * 0.5
	while zx < W * 0.5:
		bx(zx, 0.012, D * 0.5, 0.03, 0.01, D, post.lightened(0.1))
		zx += 0.6
	tatami(-2.85, 8.0, 7, 6)
	# kürsü: iki basamak, minder + alçak yazı masası + 滝 parşömeni
	var DY := 0.6
	bx(0, 0.15, D - 3.6, 14.0, 0.3, 7.2, post.lightened(0.05), true)
	bx(0, 0.45, D - 3.0, 12.0, 0.3, 6.0, wood.darkened(0.1), true)
	bx(0, DY + 0.02, D - 2.6, 4.0, 0.04, 2.6, Color(0.78, 0.74, 0.5))
	cushion(0, D - 1.6, teal.darkened(0.2))
	var dd := D - 3.0
	bx(0, DY + 0.34, dd, 2.6, 0.06, 0.9, post)
	for sx in [-1.0, 1.0]:
		bx(sx * 1.2, DY + 0.16, dd, 0.08, 0.32, 0.8, post)
	for k in 4:
		bx(-0.9 + k * 0.6, DY + 0.4, dd + rng.randf_range(-0.2, 0.2), 0.35, 0.03, 0.45, Color(0.93, 0.9, 0.82))
	bx(0, 3.6, D - 0.06, 2.2, 3.4, 0.04, Color(0.93, 0.9, 0.8))
	bx(0, 5.35, D - 0.1, 2.4, 0.1, 0.1, post)
	bx(0, 1.85, D - 0.1, 2.4, 0.1, 0.1, post)
	_kj("滝", Vector3(0, 3.8, D - 0.12), 1.6, Color(0.12, 0.12, 0.15))
	for sx in [-1.0, 1.0]:
		cy(sx * 5.2, DY + 0.35, D - 1.2, 0.8, 0.7, Color(0.45, 0.42, 0.38))
		for q in 5:
			bx(sx * 5.2 + rng.randf_range(-0.2, 0.2), DY + 1.2, D - 1.2 + rng.randf_range(-0.2, 0.2), 0.06, 1.4, 0.06, Color(0.3, 0.5, 0.26), false, Vector3(rng.randf_range(-15, 15), 0, rng.randf_range(-15, 15)))
	# ihtiyarlar köşesi (sol): karşılıklı deri koltuklar + kâğıtlı alçak masa + halı
	var ex := -8.2
	var ed := 12.0
	bx(ex, 0.02, ed, 6.0, 0.02, 7.0, Color(0.22, 0.26, 0.36))
	bx(ex, 0.4, ed, 2.4, 0.08, 3.4, Color(0.48, 0.4, 0.26))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(ex + sx * 1.05, 0.2, ed + sz * 1.55, 0.08, 0.4, 0.08, post)
	for k in 4:
		bx(ex + rng.randf_range(-0.7, 0.7), 0.45, ed - 1.2 + k * 0.8, 0.45, 0.01, 0.6, Color(0.95, 0.94, 0.9))
	var leather := Color(0.42, 0.2, 0.14)
	for sx in [-1.0, 1.0]:
		var sxx: float = ex + sx * 2.3
		bx(sxx, 0.3, ed, 1.0, 0.6, 3.6, leather, true)
		bx(sxx + sx * 0.45, 0.85, ed, 0.3, 1.0, 3.6, leather.darkened(0.1))
		for sz in [-1.0, 1.0]:
			bx(sxx, 0.7, ed + sz * 1.75, 1.0, 0.35, 0.26, leather.darkened(0.15))
	# gömme ocak (sağ): taş çerçeve, kül, kor, tavandan zincirle asılı demir çaydanlık, çevresinde minderler
	var ix := 7.5
	var idd := 11.0
	bx(ix, 0.06, idd, 1.8, 0.12, 1.8, Color(0.4, 0.38, 0.34))
	bx(ix, 0.08, idd, 1.3, 0.1, 1.3, Color(0.26, 0.24, 0.22))
	gl("box", ix, 0.14, idd, Vector3(0.5, 0.04, 0.5), Color(1.0, 0.42, 0.15))
	bx(ix, (H + 1.2) * 0.5, idd, 0.04, H - 1.2, 0.04, Color(0.15, 0.14, 0.13))
	sp(ix, 1.0, idd, Vector3(0.6, 0.42, 0.6), Color(0.14, 0.14, 0.15))
	cy(ix, 1.26, idd, 0.2, 0.1, Color(0.14, 0.14, 0.15))
	bx(ix + 0.36, 1.08, idd, 0.3, 0.06, 0.06, Color(0.14, 0.14, 0.15), false, Vector3(0, 0, 30))
	for c in [[ix - 1.4, idd], [ix + 1.4, idd], [ix, idd - 1.4], [ix, idd + 1.4]]:
		cushion(c[0], c[1], Color(0.5, 0.28, 0.2))
	lamp(ix, 1.2, idd, Color(1.0, 0.55, 0.25), 0.8, 5.0, false)
	# kitaplık (sağ duvar)
	var books := [Color(0.5, 0.2, 0.15), Color(0.2, 0.32, 0.45), Color(0.55, 0.48, 0.3), Color(0.25, 0.4, 0.25), Color(0.9, 0.88, 0.8)]
	shelf(W * 0.5 - 0.4, 18.5, 3.2, 2.4, 1.0, books)
	shelf(W * 0.5 - 0.4, 22.2, 3.2, 2.4, 1.0, books)
	# girişte su oluğu: bambu oluktan taş tekneye akan su (şelale köyü)
	var wx := -W * 0.5 + 2.2
	var wd2 := 3.2
	bx(wx, 0.35, wd2, 1.6, 0.7, 1.0, Color(0.48, 0.48, 0.44), true)
	bx(wx, 0.66, wd2, 1.3, 0.04, 0.75, Color(0.3, 0.6, 0.62))
	cy(wx - 0.9, 1.5, wd2, 0.12, 0.08, Color(0.6, 0.6, 0.35), 8, Vector3(0, 0, 80))
	bx(wx - 1.05, 0.9, wd2, 0.1, 1.2, 0.1, Color(0.55, 0.55, 0.32))
	gl("box", wx - 0.55, 1.05, wd2, Vector3(0.05, 0.8, 0.05), Color(0.7, 0.9, 0.95))
	for k in 6:
		sp(wx + rng.randf_range(-1.0, 1.0), 0.1, wd2 + rng.randf_range(0.6, 1.0), Vector3(0.35, 0.2, 0.3), Color(0.45, 0.46, 0.42))
	# kağıt fenerler
	for c in [[-6.0, 6.0], [6.0, 6.0], [-6.0, 18.0], [6.0, 18.0]]:
		paper_lantern(c[0], H - 1.4, c[1])
	lamp(0, H - 1.2, 8.0, Color(1.0, 0.82, 0.55), 1.3, 14.0)
	lamp(0, H - 1.2, 21.0, Color(1.0, 0.82, 0.55), 1.2, 12.0, false)
	_office_people(vid, {"W": W, "D": D, "y": DY, "desk_d": dd, "seat_d": D - 1.6, "anbu_x": 4.0,
		"adv": Vector2(2.6, D - 2.4), "envoy": Vector2(4.8, D - 4.6), "pet_d": 17.5, "ev_d": 16.0,
		"sq_d": 6.0, "dept_d": 6.0, "fushin_d": 2.6, "clerk": Vector2(4.0, 3.6), "council_door": Vector2(-5.5, 1.1), "summit_door": Vector2(5.5, 1.1)})
	counter(4.0, 2.8, 3.0, post.lightened(0.1))


## AME KULESİ MAKAMI (ref: anime ep 127-133 — Amegakure'nin yüzlü kulesi; Pain'in "tanrı", Konan'ın "melek" olduğu din devleti,
## sanayi köyü, hiç dinmeyen yağmur): koyu metal duvarlar, ızgaralı metal zemin, duvar boyu borular, tavandan kablolar; arkada yağmurun
## süzüldüğü yüksek dar pencereler (buzlu, dışarı görünmez), iki basamaklı kürsüde liderin koltuğu ve arkasında kabartma Ame arması;
## kürsünün önünde kâğıt çiçek adakları ve mumlar (Konan'ın kâğıt çiçekleri), iki yanda soğuk beyaz lambalar.
func _ame_tower(vid: String) -> void:
	var W := 24.0
	var D := 26.0
	var H := 9.0
	var metal := Color(0.28, 0.3, 0.33)
	var dmet := Color(0.18, 0.19, 0.21)
	var pipe := Color(0.36, 0.38, 0.41)
	var acc := Color(0.3, 0.36, 0.5)
	plain_shell = true
	shell(W, D, H, metal, Color(0.22, 0.23, 0.25), false)
	for k in int(W / 0.6):   # ızgara zemin
		bx(-W * 0.5 + k * 0.6, 0.012, D * 0.5, 0.04, 0.01, D, dmet)
	for k in int(D / 1.2):
		bx(0, 0.013, k * 1.2, W, 0.01, 0.05, dmet)
	for side in [-1.0, 1.0]:   # duvar panelleri (perçinli dikey levhalar) + yatay borular
		var k2 := 0.0
		while k2 < D:
			bx(side * (W * 0.5 - 0.06), H * 0.5, k2, 0.1, H, 0.12, dmet)
			for q in 4:
				cy(side * (W * 0.5 - 0.1), 1.0 + q * 2.0, k2 + 0.18, 0.07, 0.04, pipe, 6, Vector3(0, 0, 90))
			k2 += 2.4
		for yy in [1.4, 2.0, 6.5]:
			cy(side * (W * 0.5 - 0.35), yy, D * 0.5, 0.32 if yy > 2.0 else 0.2, D, pipe.darkened(0.1 if yy < 2.0 else 0.0), 8, Vector3(90, 0, 0))
	for k in 5:   # tavan boruları + sarkan kablolar
		cy(-8.0 + k * 4.0, H - 0.5, D * 0.5, 0.36, D, pipe, 8, Vector3(90, 0, 0))
	for k in 8:
		var cx := rng.randf_range(-10.0, 10.0)
		var cd := rng.randf_range(3.0, 22.0)
		var ln := rng.randf_range(1.5, 3.5)
		bx(cx, H - ln * 0.5, cd, 0.04, ln, 0.04, Color(0.1, 0.1, 0.11))   # tavandan sarkar (eskiden tavanın 0.5 altında boşlukta başlıyordu)
	# arka duvar: yüksek dar pencereler, yağmur süzülür (buzlu ışık + koyu çizgiler)
	for k in 5:
		var px := -8.0 + k * 4.0
		gl("box", px, 4.6, D - 0.08, Vector3(1.4, 6.2, 0.03), Color(0.55, 0.6, 0.66))
		for q in 9:
			var sx2 := px - 0.6 + rng.randf() * 1.2
			bx(sx2, 4.6 + rng.randf_range(-2.0, 2.0), D - 0.11, 0.025, rng.randf_range(0.6, 2.2), 0.01, Color(0.32, 0.36, 0.42))
		for yy in [1.45, 7.75]:
			bx(px, yy, D - 0.13, 1.6, 0.14, 0.08, dmet)
		for sx3 in [-1.0, 1.0]:
			bx(px + sx3 * 0.75, 4.6, D - 0.13, 0.1, 6.4, 0.08, dmet)
	# kürsü (iki basamak) + koltuk + kabartma Ame arması
	var DY := 0.6
	bx(0, 0.15, 21.0, 16.0, 0.3, 10.0, dmet, true)
	bx(0, 0.45, 21.5, 15.0, 0.3, 9.0, metal.darkened(0.1), true)
	bx(0, DY + 0.5, D - 1.6, 1.4, 0.14, 1.0, dmet, true)
	bx(0, DY + 1.6, D - 1.1, 1.4, 2.4, 0.18, dmet)
	bx(0, DY + 2.85, D - 1.1, 1.7, 0.2, 0.3, acc.darkened(0.2))
	for k in 4:   # Ame arması: dört dikey çizgi (kabartma)
		bx(-1.2 + k * 0.8, 6.6, D - 0.14, 0.26, 2.6, 0.12, acc.lightened(0.1))
	bx(0, 6.6, D - 0.1, 4.0, 3.4, 0.05, dmet.darkened(0.2))
	# masa (kürsüde)
	var dd := D - 3.2
	bx(0, DY + 0.38, dd, 4.2, 0.76, 1.4, dmet, true)
	bx(0, DY + 0.78, dd, 4.4, 0.06, 1.55, metal.lightened(0.05))
	for k in 5:
		bx(-1.6 + k * 0.42, DY + 0.86, dd + rng.randf_range(-0.3, 0.3), 0.3, rng.randf_range(0.06, 0.18), 0.36, Color(0.9, 0.9, 0.88))
	# kâğıt çiçek adakları + mumlar (kürsünün önü)
	for k in 7:
		var fx := -5.0 + k * 1.65
		bx(fx, 0.7, 15.6, 0.9, 0.08, 0.5, dmet)
		for q in 4:
			sp(fx + rng.randf_range(-0.3, 0.3), 0.82, 15.6 + rng.randf_range(-0.15, 0.15), Vector3(0.14, 0.08, 0.14), [Color(0.95, 0.95, 0.97), Color(0.6, 0.66, 0.9)][q % 2])
		cy(fx + 0.35, 0.82, 15.4, 0.06, 0.18, Color(0.95, 0.93, 0.85), 6)
		gl("sphere", fx + 0.35, 0.95, 15.4, Vector3(0.05, 0.08, 0.05), Color(1.0, 0.8, 0.45))
	# soğuk beyaz lambalar
	for c in [[-9.0, 6.0], [9.0, 6.0], [-9.0, 16.0], [9.0, 16.0]]:
		cy(c[0], H - 1.4, c[1], 0.5, 0.2, dmet, 10)
		bx(c[0], H - 0.65, c[1], 0.05, 1.3, 0.05, dmet)   # tavana asma çubuğu (lamba havada uçuyordu)
		gl("box", c[0], H - 1.52, c[1], Vector3(0.4, 0.03, 0.4), Color(0.85, 0.9, 1.0))
	lamp(0, H - 1.0, 8.0, Color(0.82, 0.88, 1.0), 1.4, 16.0, false)
	lamp(0, H - 1.0, 20.0, Color(0.82, 0.88, 1.0), 1.4, 14.0)
	_office_people(vid, {"W": W, "D": D, "y": DY, "desk_d": dd, "seat_d": D - 1.6, "anbu_x": 4.5,
		"adv": Vector2(2.8, D - 2.6), "envoy": Vector2(5.2, D - 4.4), "pet_d": 18.0, "ev_d": 16.8,
		"sq_d": 6.0, "dept_d": 6.0, "fushin_d": 2.6, "clerk": Vector2(7.0, 3.8), "council_door": Vector2(-6.0, 1.1), "summit_door": Vector2(6.0, 1.1)})
	counter(7.0, 3.0, 3.6, dmet)


## KUSA KÖY MECLİSİ (2026-12-02 kullanıcı: "generic Kage binası kullanma; köyün en büyük binası, devleti oradan yönetiyoruz; dışarıyı
## görecek, köyün atmosferine uygun büyük geniş odalar, merdivenler"). Kaynak yok (animede iç mekânı görünmedi): Kusa'nın beton +
## ahşap + yeşil dili. İki kat yüksekliğinde salon: alt katta giriş holü, görev kayıt tezgâhı, iki sıra beton sütun, iki yanda
## takım liderleri / sorumlular; ortadan geniş merdiven üst kattaki Osa makamına çıkar; iki yanda balkonlar; pencerelerden köy (ilüzyon).
func _kusa_council(vid: String) -> void:
	var W := 30.0
	var D := 34.0
	var H := 11.0
	var UY := 5.2          # üst kat yüksekliği
	var UD := 22.0         # üst katın başladığı derinlik
	var con := Color(0.8, 0.78, 0.71)
	var con_d := Color(0.6, 0.57, 0.5)
	var wood := Color(0.4, 0.27, 0.17)
	var grn := Color(0.3, 0.46, 0.26)
	var gold := Color(0.82, 0.68, 0.36)
	shell(W, D, H, con, Color(0.5, 0.4, 0.3), false)
	# --- alt kat: giriş holü halısı, yeşil yol, sütunlar
	bx(0, 0.025, 7.0, 4.0, 0.02, 10.0, grn.darkened(0.1))
	for sx in [-1.0, 1.0]:
		bx(sx * 1.9, 0.03, 7.0, 0.14, 0.02, 10.0, gold)
	for row in [-1.0, 1.0]:
		for k in 4:
			var pd := 4.5 + k * 5.0
			bx(row * 7.5, H * 0.5, pd, 1.0, H, 1.0, con_d, true)   # iki kat boyu: tavana kadar (yarıda biten başlıklar havada blok gibiydi)
			bx(row * 7.5, 0.2, pd, 1.4, 0.4, 1.4, con_d.darkened(0.15))
			bx(row * 7.5, H - 0.3, pd, 1.4, 0.6, 1.4, con_d.lightened(0.05))
	# --- büyük merdiven: ortada, d 12 -> 22 (5.2 m), 8 m geniş; iki yanında korkuluk
	var steps := 18
	for k in steps:
		var t := float(k) / steps
		var sy := UY * (k + 1) / float(steps)
		var sd := 12.0 + 10.0 * t
		bx(0, sy * 0.5, sd + 10.0 / steps * 0.5, 8.0, sy, 10.0 / steps, con.darkened(0.06 if k % 2 else 0.0))
		bx(0, sy + 0.01, sd + 10.0 / steps * 0.5, 7.6, 0.02, 10.0 / steps * 0.9, grn.darkened(0.15))   # basamak halısı
	ramp_col(0, 12.0, 0.0, UD, UY, 8.0)
	# merdiven yanları: eğimle aynı açıda tek parça beton yanak + üstünde ahşap küpeşte (çarpışmalı)
	var slope := rad_to_deg(atan2(UY, 10.0))
	var sl := sqrt(UY * UY + 100.0)
	for sx in [-1.0, 1.0]:
		bx(sx * 4.15, UY * 0.5 - 0.1, 17.0, 0.35, 0.9, sl, con_d, true, Vector3(slope, 0, 0))
		bx(sx * 4.15, UY * 0.5 + 0.75, 17.0, 0.3, 0.12, sl, wood, false, Vector3(slope, 0, 0))
		for k in 5:   # küpeşte dikmeleri
			var t2 := (k + 0.5) / 5.0
			bx(sx * 4.15, UY * t2 + 0.55, 12.0 + 10.0 * t2, 0.1, 0.6, 0.1, wood)
	# --- üst kat (makam): d 22..34 tam genişlik + iki yanda balkon (d 4..22, 4 m)
	bx(0, UY - 0.15, (UD + D) * 0.5, W, 0.3, D - UD, con.darkened(0.12), true)
	bx(0, UY + 0.01, (UD + D) * 0.5, W - 0.4, 0.02, D - UD - 0.2, Color(0.46, 0.34, 0.22))
	for sx in [-1.0, 1.0]:
		bx(sx * (W * 0.5 - 2.0), UY - 0.15, 13.0, 4.0, 0.3, 18.0, con.darkened(0.12), true)
		# balkon korkuluğu (iç kenar) + üst kat ön korkuluğu (merdiven boşluğu hariç)
		bx(sx * (W * 0.5 - 4.05), UY + 0.5, 13.0, 0.12, 1.0, 18.0, wood, true)
		bx(sx * 9.6, UY + 0.5, UD + 0.05, 11.0, 1.0, 0.12, wood, true)
		for k in 7:
			bx(sx * (W * 0.5 - 4.05), UY + 1.04, 4.5 + k * 2.9, 0.16, 0.1, 0.16, wood.darkened(0.2))
	# --- iç tasarım (2026-12-02 kullanıcı: "arka planlar olmamış, adam gibi iç tasarım yap, dışarı görünmesin"): dışarı bakan
	# pencere yok; buzlu kâğıt (shoji) pencereler içeriden ışıklı, iki katta koyu ahşap lambri + pervaz, kat kuşağı, duvar fenerleri,
	# makamın arkasında oyma ahşap paravan + 草 asma parşömen + Çimen Ülkesi haritası + eski Osa portreleri, alt katta sancaklar.
	var wain := Color(0.33, 0.21, 0.13)
	var trim := gold.darkened(0.3)
	var paper := Color(0.98, 0.93, 0.82)
	for side in [-1.0, 1.0]:
		var wx: float = side * (W * 0.5 - 0.05)
		for fy in [0.0, UY]:
			bx(wx, fy + 0.6, D * 0.5, 0.06, 1.2, D, wain)
			bx(wx, fy + 1.24, D * 0.5, 0.1, 0.08, D, trim)
		bx(wx, UY - 0.1, D * 0.5, 0.14, 0.4, D, wood)   # kat kuşağı
	bx(0, UY + 0.6, D - 0.05, W, 1.2, 0.06, wain)
	bx(0, UY + 1.24, D - 0.07, W, 0.08, 0.1, trim)
	for sx in [-1.0, 1.0]:   # giriş duvarı lambrisi (kapının iki yanı)
		bx(sx * (W * 0.25 + 0.5), 0.6, 0.12, W * 0.5 - 2.0, 1.2, 0.06, wain)
	# shoji pencere: ışıklı kâğıt + ahşap kafes + kalın çerçeve (yan duvarlar, iki kat)
	var shoji := func(side: float, pd: float, y0: float, y1: float, wd: float) -> void:
		var wx: float = side * (W * 0.5 - 0.08)
		var hh: float = y1 - y0
		gl("box", wx, (y0 + y1) * 0.5, pd, Vector3(0.03, hh, wd), paper)
		var k := 0.0
		while k <= wd + 0.01:
			bx(wx - side * 0.04, (y0 + y1) * 0.5, pd - wd * 0.5 + k, 0.05, hh, 0.05, wood)
			k += wd / 4.0
		var yy := y0
		while yy <= y1 + 0.01:
			bx(wx - side * 0.04, yy, pd, 0.05, 0.05, wd, wood)
			yy += hh / 5.0
		bx(wx - side * 0.06, y1 + 0.1, pd, 0.12, 0.2, wd + 0.3, wood.darkened(0.2))
		bx(wx - side * 0.06, y0 - 0.1, pd, 0.12, 0.2, wd + 0.3, wood.darkened(0.2))
	for side in [-1.0, 1.0]:
		for pd in [6.0, 18.0]:
			shoji.call(side, pd, 1.6, 4.0, 2.8)
		for pd in [9.0, 16.0, 27.5, 31.5]:
			shoji.call(side, pd, UY + 1.6, UY + 4.4, 2.6)
	# arka duvar üst bandı: yüksek shoji şeridi (arma ortada kalsın diye iki parça)
	for sx in [-1.0, 1.0]:
		var cx: float = sx * 7.5
		gl("box", cx, H - 1.6, D - 0.08, Vector3(10.0, 1.2, 0.03), paper)
		for k in 11:
			bx(cx - 5.0 + k * 1.0, H - 1.6, D - 0.12, 0.05, 1.2, 0.05, wood)
		for yy in [H - 2.2, H - 1.6, H - 1.0]:
			bx(cx, yy, D - 0.12, 10.2, 0.06, 0.05, wood)
	# Osa'nın arkası: oyma ahşap paravan (kafesli) + ortada 草 asma parşömen
	var scr_c := Color(0.42, 0.27, 0.16)
	bx(0, UY + 2.6, D - 0.1, 8.4, 4.2, 0.08, scr_c.darkened(0.25))
	for k in 9:   # kafes: dikey + yatay çıtalar
		bx(-4.0 + k * 1.0, UY + 2.6, D - 0.16, 0.08, 4.0, 0.05, scr_c)
	for k in 5:
		bx(0, UY + 0.8 + k * 0.9, D - 0.16, 8.2, 0.08, 0.05, scr_c)
	bx(0, UY + 4.75, D - 0.18, 8.8, 0.25, 0.12, wood.darkened(0.3))
	bx(0, UY + 0.45, D - 0.18, 8.8, 0.25, 0.12, wood.darkened(0.3))
	bx(0, UY + 2.75, D - 0.22, 1.9, 3.4, 0.03, Color(0.95, 0.92, 0.84))   # asma parşömen
	bx(0, UY + 2.75, D - 0.21, 2.1, 3.6, 0.02, grn.darkened(0.2))
	cy(0, UY + 4.5, D - 0.24, 0.1, 2.3, Color(0.2, 0.14, 0.1), 8, Vector3(0, 0, 90))
	cy(0, UY + 1.0, D - 0.24, 0.12, 2.3, Color(0.2, 0.14, 0.1), 8, Vector3(0, 0, 90))
	_kj("草", Vector3(0, UY + 3.1, D - 0.25), 1.5, Color(0.12, 0.12, 0.12))
	_kj("隠", Vector3(0, UY + 1.8, D - 0.25), 0.7, Color(0.12, 0.12, 0.12))
	# sol: Çimen Ülkesi haritası (parşömen, yeşil ova, mavi nehir, köy ve köprü işaretleri)
	var mpx := -7.6
	bx(mpx, UY + 2.7, D - 0.1, 3.6, 2.6, 0.08, wood)
	bx(mpx, UY + 2.7, D - 0.15, 3.3, 2.3, 0.03, Color(0.9, 0.84, 0.68))
	for q in [[-0.8, 0.3, 1.0, 0.7], [0.6, -0.2, 1.2, 0.8], [-0.2, -0.6, 0.9, 0.4], [0.9, 0.6, 0.7, 0.5]]:
		sp(mpx + q[0], UY + 2.7 + q[1], D - 0.17, Vector3(q[2], q[3], 0.01), Color(0.56, 0.68, 0.45))
	bx(mpx + 0.1, UY + 2.7, D - 0.18, 0.08, 2.1, 0.01, Color(0.4, 0.55, 0.72), false, Vector3(0, 0, 18))
	cy(mpx - 0.1, UY + 2.75, D - 0.19, 0.22, 0.02, Color(0.72, 0.2, 0.16), 10, Vector3(90, 0, 0))   # Kusagakure
	for q in [[-1.1, 1.3], [0.9, 1.0]]:   # köprüler
		bx(mpx + q[0] * 0.6, UY + 2.7 + q[1] * 0.6, D - 0.19, 0.25, 0.06, 0.01, Color(0.3, 0.2, 0.15))
	# sağ: eski Osa portreleri (3 çerçeve)
	for k in 3:
		var px: float = 6.0 + k * 1.7
		bx(px, UY + 2.9, D - 0.1, 1.3, 1.7, 0.08, gold.darkened(0.25))
		bx(px, UY + 2.9, D - 0.15, 1.1, 1.5, 0.03, grn.lightened(0.35).lerp(Color(0.9, 0.88, 0.8), 0.5))
		sp(px, UY + 3.15, D - 0.18, Vector3(0.36, 0.42, 0.04), Color(0.25, 0.22, 0.2))
		bx(px, UY + 2.6, D - 0.18, 0.75, 0.5, 0.03, Color(0.9, 0.9, 0.88))
		bx(px, UY + 2.0, D - 0.16, 0.7, 0.14, 0.03, gold)
	# duvar fenerleri (sütun aralarında, iki kat)
	for side in [-1.0, 1.0]:
		for pd in [3.0, 12.0, 24.0]:
			bx(side * (W * 0.5 - 0.2), 3.3, pd, 0.3, 0.1, 0.3, wood)
			gl("box", side * (W * 0.5 - 0.25), 3.0, pd, Vector3(0.26, 0.5, 0.26), Color(1.0, 0.86, 0.6))
		for pd in [12.5, 24.5, 29.5]:
			bx(side * (W * 0.5 - 0.2), UY + 3.3, pd, 0.3, 0.1, 0.3, wood)
			gl("box", side * (W * 0.5 - 0.25), UY + 3.0, pd, Vector3(0.26, 0.5, 0.26), Color(1.0, 0.86, 0.6))
	# alt kat: yan duvarlarda yeşil sancaklar (pencere araları) + giriş duvarında köyün arması
	for side in [-1.0, 1.0]:
		var wx2: float = side * (W * 0.5 - 0.1)
		bx(wx2, 3.1, 12.0, 0.04, 3.6, 1.4, grn)
		_kj("草" if side < 0 else "長", Vector3(wx2 - side * 0.05, 3.6, 12.0), 0.8, Color(0.96, 0.94, 0.88))
	# --- makam: masa (üst kat), koltuk, arkasında 草 arması + sancaklar
	var dd := D - 3.0
	var mh := 0.78
	bx(0, UY + mh * 0.5 - 0.02, dd, 4.8, mh - 0.04, 1.7, wood, true)
	bx(0, UY + mh - 0.03, dd, 5.0, 0.07, 1.85, wood.lightened(0.18))
	bx(0, UY + mh * 0.5, dd - 0.86, 4.0, mh - 0.3, 0.02, grn)
	for k in 6:
		var hgt := rng.randf_range(0.06, 0.2)
		bx(-2.0 + k * 0.32, UY + mh + hgt * 0.5, dd + rng.randf_range(-0.3, 0.3), 0.28, hgt, 0.34, Color(0.97, 0.95, 0.9))
	cy(1.6, UY + mh + 0.06, dd - 0.2, 0.14, 0.14, Color(0.3, 0.46, 0.26))
	bx(0, UY + 0.5, D - 1.6, 1.2, 0.12, 0.9, grn.darkened(0.25), true)
	bx(0, UY + 1.45, D - 1.15, 1.2, 1.9, 0.14, grn.darkened(0.25))
	bx(0, UY + 2.45, D - 1.15, 1.35, 0.12, 0.2, gold)
	cy(0, H - 0.6, D - 0.2, 1.5, 0.06, grn, 24, Vector3(90, 0, 0))
	cy(0, H - 0.6, D - 0.17, 1.7, 0.04, gold, 24, Vector3(90, 0, 0))
	_kj("草", Vector3(0, H - 0.6, D - 0.26), 1.0, Color(0.96, 0.94, 0.88))
	for sx in [-1.0, 1.0]:
		bx(sx * 12.6, UY + 2.6, D - 0.15, 1.4, 4.0, 0.04, grn)
		_kj("草", Vector3(sx * 12.6, UY + 3.4, D - 0.19), 0.8, Color(0.96, 0.94, 0.88))
		_kj("長", Vector3(sx * 12.6, UY + 2.2, D - 0.19), 0.65, Color(0.96, 0.94, 0.88))
		shelf(sx * (W * 0.5 - 0.35), 25.5, 3.4, 2.2, -sx, [Color(0.95, 0.9, 0.75), grn, Color(0.55, 0.3, 0.25)], 0.45)   # arşiv rafları (üst kat)
		plant(sx * 9.0, 0.9)
	# üst katta toplantı köşesi (alçak masa + minderler) — sol
	for c in [[-9.0, 28.0]]:
		bx(c[0], UY + 0.34, c[1], 2.4, 0.06, 1.2, wood)
		for q in [[-1.6, 0.0], [1.6, 0.0], [0.0, -1.0], [0.0, 1.0]]:
			bx(c[0] + q[0], UY + 0.05, c[1] + q[1], 0.55, 0.1, 0.55, grn.darkened(0.1))
	# alt kat: görev kayıt tezgâhı (giriş sağı), bekleme bankları (sol)
	counter(9.0, 3.6, 4.0, wood)
	for k in 6:
		cy(7.6 + k * 0.5, 1.12, 3.6, 0.12, 0.3, Color(0.95, 0.92, 0.82), 8, Vector3(0, 0, 90))
	for k in 2:
		bx(-9.5, 0.45, 4.0 + k * 3.0, 3.2, 0.1, 0.8, wood)
	# merdivenin altı: arşiv kapısı + raflar (ölü alan kalmasın)
	shelf(0, UD + 6.0, 8.0, 3.0, 0.0, [Color(0.95, 0.9, 0.75), grn, Color(0.85, 0.82, 0.7)], 0.5)
	# ışıklar: iki katı aydınlatan asma fenerler + avize halkası
	cy(0, H - 0.08, 15.0, 5.0, 0.1, grn, 28)
	cy(0, H - 0.14, 15.0, 4.2, 0.1, gold, 28)
	for c in [[-5.0, 6.0], [5.0, 6.0], [-5.0, 18.0], [5.0, 18.0], [-6.0, 28.0], [6.0, 28.0]]:
		paper_lantern(c[0], H - 2.2 if c[1] < UD else H - 1.6, c[1], Color(1.0, 0.9, 0.7))
	lamp(0, H - 1.0, 7.0, Color(1.0, 0.94, 0.85), 2.0, 16.0, false)
	lamp(0, H - 1.0, 18.0, Color(1.0, 0.94, 0.85), 1.8, 16.0, false)
	lamp(0, H - 1.0, 29.0, Color(1.0, 0.94, 0.85), 1.8, 14.0)   # makam: gölgeli
	# insanlar ve masa işleri: ortak makam işleyişi (masa üst katta)
	_office_people(vid, {"W": W, "D": D, "y": UY, "desk_d": dd, "seat_d": D - 1.6, "anbu_x": 5.0,
		"adv": Vector2(2.8, D - 2.4), "envoy": Vector2(5.4, D - 4.2), "pet_d": UD + 3.6, "ev_d": UD + 2.0,
		"sq_d": 6.0, "dept_d": 6.0, "fushin_d": 2.6, "clerk": Vector2(9.0, 4.5), "council_door": Vector2(-6.0, 1.1), "summit_door": Vector2(6.0, 1.1)})


## Makamın insanları ve masa işleri (Kage ofisi + küçük köy meclisi aynı işleyiş): lay = yerleşim (W, D; meclis salonu kendi
## noktalarını verir: üst kattaki masa, alt kattaki takımlar / sorumlular). "y" = makam katının yüksekliği.
## Makamın gerçek masa / koltuk / kapı noktaları (dünya): Kage masasına oturma (KageOffice), takımın çıkışı. Her makam farklı
## yerde ve kulede üst katta (2026-12-02): sabit derinlik varsayımı yerine buradan okunur.
var office_seat := Vector3.INF
var office_stand := Vector3.INF
var office_door := Vector3.INF
func _office_people(vid: String, lay: Dictionary) -> void:
	var W: float = float(lay["W"])
	var D: float = float(lay["D"])
	var y: float = float(lay.get("y", 0.0))
	office_seat = L(0, y, float(lay.get("seat_d", D - 1.6)))
	office_stand = L(1.45, y + 0.05, float(lay.get("desk_d", D - 3.0)) - 1.1)
	office_door = L(0, 0.0, 0.5)
	var dk_: float = float(lay.get("desk_d", D - 3.0))   # masa merkezi
	var P := func(k: String, dv: Vector2) -> Vector2:
		return lay.get(k, dv)
	# --- insanlar: Kage (oyuncu bu köyün Kage'si değilse), ANBU muhafızlar, memur
	var title = Progress.kage_title(vid)
	var player_is_kage = Kage.is_kage() and Progress.home() == vid
	var kn = kage_name(vid)
	if player_is_kage:
		var adv: Vector2 = P.call("adv", Vector2(2.4, D - 2.2))
		person("keeper", adv.x, adv.y, -30.0, "Kıdemli Danışman", ["Masan seni bekliyor, %s-sama." % title, "Konsey raporları masanın sağında.", "Bugün üç diplomatik mektup geldi."], {"look_extra": advisor_look(vid), "y": y})
		act(adv.x, adv.y, 2.2, "clan_report", "[F] Danışmandan klanların durumunu dinle", {"vid": vid, "y": y})
		var env: Vector2 = P.call("envoy", Vector2(4.2, D - 3.4))
		person("guard", env.x, env.y, -60.0, "Diplomasi Elçisi", ["Mektuplar mühürlü, yol azığı hazır."], {"look_extra": envoy_look(vid), "y": y})
		act(env.x, env.y, 1.6, "envoy", "[F] Elçi gönder", {"vid": vid, "y": y})
		# konsey salonunun kapısı: giriş duvarında, ana kapının solunda (2026-11-30 kullanıcı: yan duvarda rafın / portrelerin
		# arkasında kalıyordu, önünde sorumlular duruyordu)
		var cd_: Vector2 = P.call("council_door", Vector2(-4.5, 1.1))
		act(cd_.x, cd_.y, 1.5, "council_door", "[F] Konsey salonuna geç", {"vid": vid})
		bx(cd_.x, 1.25, 0.06, 1.6, 2.5, 0.08, Color(0.34, 0.22, 0.13))
		bx(cd_.x, 1.25, 0.1, 1.4, 2.3, 0.04, OFFICE.get(vid, OFFICE["konoha"])[2])
		# klan sözcüleri: derdi olan klanların temsilcileri masanın önünde sıra bekler (kayıttaki gerçek kişiler)
		# makamda aynı anda en çok 3 kişi bekler (sözcü + olay habercisi); kalanlar sırayla, biri çözülünce gelir
		var ws: Array = LazyFx.g("ClanIssues").waiting(vid).slice(0, 3)
		for wi in ws.size():
			var wv: Dictionary = ws[wi]
			var wx: float = (float(wi) - (ws.size() - 1) * 0.5) * 1.7
			person("guard", wx, float(lay.get("pet_d", D - 8.2)), 180.0, "%s" % String(wv["who"]), [String(wv["title"])], {"look_extra": _whole(wv["look"]), "y": y})   # ayakta bekler (eğilen hareketle yere gömülmüş gibi görünüyordu)
			act(wx, float(lay.get("pet_d", D - 8.2)), 1.4, "petition", "[F] %s ile görüş" % String(wv["who"]), {"vid": vid, "clan": wv["clan"], "iid": wv["iid"], "who": wv["who"], "y": y})
		# olayı getirenler (ikinci sıra), takım liderleri (sol duvar), sorumlular (sağ duvar): masa işleri insanlarla yürür
		var KO = LazyFx.g("KageOffice")
		var evs: Array = (Kage.st()["events"] as Array).slice(0, maxi(0, 3 - ws.size()))
		for ei in evs.size():
			var ev: Dictionary = evs[ei]
			var rp: Dictionary = KO.reporter(ev)
			var ex: float = (float(ei) - (evs.size() - 1) * 0.5) * 1.7
			person("guard", ex, float(lay.get("ev_d", D - 9.8)), 180.0, String(rp["who"]), [String(ev["title"])], {"look_extra": rp["look"], "y": y})
			act(ex, float(lay.get("ev_d", D - 9.8)), 1.3, "event_talk", "[F] %s ile görüş" % String(rp["who"]), {"eid": int(ev["id"]), "y": y})
		var rs: Array = KO.ready_squads().slice(0, 4)
		for si in rs.size():
			var sq: Dictionary = Kage.st()["squads"][rs[si]]
			var sd: float = float(lay.get("sq_d", 8.4)) + si * 1.3
			person("guard", -W * 0.5 + 1.0, sd, 90.0, "%s — %s" % [String(sq["members"][0]["name"]), String(sq["name"])], [], {"look_extra": KO.leader_look(sq), "squad_i": rs[si]})
			act(-W * 0.5 + 1.0, sd, 0.9, "squad_talk", "[F] %s ile görüş (takım lideri)" % String(sq["members"][0]["name"]), {"i": rs[si]})
		var di := 0
		for dk in KO.DEPTS:
			var dpz: float = float(lay.get("dept_d", 8.0)) + di * 1.25
			var dlk: Dictionary = KO._civ_look({"akademi": "jonin", "hastane": "medic", "savunma": "jonin", "pazar": "merchant", "istihbarat": "jonin"}[dk], vid, di % 2 == 1)
			person("guard", W * 0.5 - 1.0, dpz, -90.0, String(KO.DEPTS[dk][0]), [], {"look_extra": dlk})
			act(W * 0.5 - 1.0, dpz, 0.8, "dept_talk", "[F] %s ile görüş" % String(KO.DEPTS[dk][0]), {"id": dk})
			di += 1
		# İmar Sorumlusu (Fushin Bugyō): köy yatırımları (KageInvest) — giriş sol köşede, planlar elinde
		person("guard", -W * 0.5 + 1.2, float(lay.get("fushin_d", 2.2)), 90.0, "İmar Sorumlusu", [], {"look_extra": KO._civ_look("worker", vid, false)})
		act(-W * 0.5 + 1.2, float(lay.get("fushin_d", 2.2)), 1.0, "fushin", "[F] İmar Sorumlusu ile görüş (köy yatırımları)", {"vid": vid})
	else:
		person("sitter", 0, float(lay.get("seat_d", D - 1.6)), 0.0, kn, KAGE_LINES.get(vid, KAGE_LINES["konoha"]), {"look_extra": LazyFx.g("KageAttire").look(vid), "kage_vid": vid, "y": y})   # koltuğunda oturur
		if Kage.is_kage() and Progress.home() != vid and vid in LazyFx.g("WorldRelations").GREAT:   # başka köyün Kage'si olarak ziyaret
			act(1.9, dk_ - 1.3, 1.3, "kage_audience", "[F] %s ile diplomatik görüşme" % kn, {"vid": vid, "y": y})
	var masks = ["anbu_kedi", "anbu_kurt", "anbu_kus", "anbu_ayi"]
	for sx in [-1.0, 1.0]:
		var mk = masks[(absi(hash(vid)) + int(sx + 1.0)) % masks.size()]
		if player_is_kage:
			act(sx * float(lay.get("anbu_x", 4.6)), float(lay.get("seat_d", D - 1.6)) + 0.4, 2.0, "anbu_report", "[F] ANBU komutanıyla konuş", {"vid": vid, "y": y})
		person("guard", sx * float(lay.get("anbu_x", 4.6)), float(lay.get("seat_d", D - 1.6)) + 0.4, sx * 25.0, "ANBU Muhafız", ["...", "%s-sama'nın güvenliği bizden sorulur." % title, "Masaya fazla yaklaşma."],
			{"look_extra": anbu_look(mk, absi(hash(vid)) + int(sx + 1.0), vid), "y": y})
	var clerk = "Raporlar sıraya kondu, efendim." if player_is_kage else "%s seni bekliyor; görevleri bizzat dağıtır." % kn
	# görev masasında köyün üniformalı chūnin'i oturur (kanon: Iruka / Izumo / Kotetsu); 2026-11-30 kullanıcı: "neden köylü?"
	var clk: Vector2 = P.call("clerk", Vector2(5.6, 4.3))
	person("keeper", clk.x, clk.y, 0.0, "Görev Kayıt Memuru", [clerk, "Raporunu teslim etmeyi unutma.", "Bugün D-rank çok, kediler yine kaçmış..."],
		{"look_extra": _whole(LazyFx.g("Outfits").uniform("chunin", vid))})
	if LazyFx.g("KageSummit").here(vid):   # zirve bu köyde: kulenin zirve salonu açık
		# zirve salonunun kapısı: giriş duvarında, ana kapının sağında
		var sdr: Vector2 = P.call("summit_door", Vector2(4.5, 1.1))
		act(sdr.x, sdr.y, 1.5, "summit_door", "[F] Zirve salonuna geç", {"vid": vid})
		bx(sdr.x, 1.25, 0.06, 1.6, 2.5, 0.08, Color(0.34, 0.22, 0.13))
		bx(sdr.x, 1.25, 0.1, 1.4, 2.3, 0.04, Color(0.95, 0.94, 0.9))
	var lbl = "[F] Kage masana geç" if player_is_kage else "[F] %s ile konuş (görevler)" % kn
	act(0, dk_ - 2.2, 2.8, "mission_board", lbl, {"giver": kn, "vid": vid, "kage_office": true, "fixed": player_is_kage, "y": y})   # masa yerinde kalır: önündeki sözcü sırasına yapışıp masa açılmaz oluyordu


## Konsey salonu (Kage kulesi): uzun masa, iki yanda klan başlarının sandalyeleri, başta Kage koltuğu, iki köy büyüğü,
## duvarlarda konsey klanlarının sancakları. Toplantı ClanCouncil.open_meeting (Kage koltuğuna oturunca).
func _council(vid: String) -> void:
	var th: Array = OFFICE.get(vid, OFFICE["konoha"])
	var wall: Color = th[0]
	var floor_c: Color = th[1]
	var acc: Color = th[2]
	var kj: String = th[3]
	var W = 15.0; var D = 20.0; var H = 5.6
	var wood = Color(0.33, 0.21, 0.12)
	var gold = Color(0.85, 0.68, 0.3)
	shell(W, D, H, wall, floor_c)
	bx(0, 0.025, 10.5, 4.2, 0.02, 13.0, acc.darkened(0.15))   # masanın altında köy renginde halı
	# uzun masa (çarpışmalı) + masa üstü: belgeler, mürekkep, çay
	bx(0, 0.74, 10.5, 2.2, 0.08, 10.0, wood, true)
	for sx in [-1.0, 1.0]:
		for dd in [6.0, 15.0]:
			bx(sx * 0.95, 0.37, dd, 0.12, 0.74, 0.12, wood.darkened(0.2), true)
	for k in 7:
		bx(randf_range(-0.6, 0.6), 0.79, 6.5 + k * 1.3, 0.45, 0.01, 0.32, Color(0.93, 0.9, 0.8), false, Vector3(0, randf_range(-12, 12), 0))
	# sandalyeler: iki yanda üçer (6 klan), başta Kage koltuğu; oturak çarpışmalı (oturan kişi kalçasını oturağa yerleştirir)
	var seats: Array = []
	for i in 3:
		for sx in [-1.0, 1.0]:
			seats.append([sx * 1.75, 7.5 + i * 2.4, sx])
	for st in seats:
		var x: float = st[0]
		var dd: float = st[1]
		bx(x, 0.45, dd, 0.55, 0.06, 0.55, wood, true)
		bx(x + float(st[2]) * 0.3, 0.95, dd, 0.06, 1.0, 0.55, wood.darkened(0.1))
		for lx in [-0.22, 0.22]:
			for lz in [-0.22, 0.22]:
				bx(x + lx, 0.22, dd + lz, 0.05, 0.44, 0.05, wood.darkened(0.25))
	var kd = 16.6
	bx(0, 0.5, kd, 0.8, 0.08, 0.7, acc.darkened(0.2), true)
	bx(0, 1.25, kd + 0.35, 0.8, 1.5, 0.08, acc.darkened(0.3))
	bx(0, 2.05, kd + 0.36, 0.95, 0.1, 0.1, gold)
	# arka duvar: köy amblemi, iki yanda sancak; yan duvarlarda konsey klanlarının sancakları
	cy(0, 4.3, D - 0.08, 1.2, 0.06, acc, 20, Vector3(90, 0, 0))
	_kj(kj, Vector3(0, 4.3, D - 0.13), 0.8, Color(0.98, 0.96, 0.9))
	var CC = LazyFx.g("ClanCouncil")
	var ms: Array = CC.members(vid) if Kage.is_kage() and Progress.home() == vid else []
	for i in ms.size():
		var sx2: float = -1.0 if i % 2 == 0 else 1.0
		var bd: float = 7.5 + int(i / 2) * 2.4
		bx(sx2 * (W * 0.5 - 0.06), 3.0, bd, 0.04, 2.2, 1.0, acc.lightened(0.1 * (i % 3)))
	lamp(0, H - 0.6, 8.0, Color(1.0, 0.94, 0.85), 1.4, 12.0)
	lamp(0, H - 0.6, 14.0, Color(1.0, 0.94, 0.85), 1.4, 12.0)
	# insanlar: konsey klanlarının başları sandalyelerinde, iki köy büyüğü Kage koltuğunun iki yanında
	for i in mini(ms.size(), seats.size()):
		var st2: Array = seats[i]
		var face: float = 90.0 if float(st2[2]) < 0.0 else -90.0   # masaya dönük (facing = 180 + yüz; solda +x'e bakar)
		person("sitter", float(st2[0]), float(st2[1]), face, String(ms[i]["who"]), [], {"look_extra": _whole(ms[i]["look"]), "council_clan": ms[i]["clan"]})
	for sx3 in [-1.0, 1.0]:
		person("sitter", sx3 * 1.75, kd - 1.6, sx3 * 90.0 * -1.0, "Köy Büyüğü", ["Konsey köyün hafızasıdır.", "Acele karar, uzun pişmanlık."], {"council_elder": true})
		bx(sx3 * 1.75, 0.45, kd - 1.6, 0.55, 0.06, 0.55, wood, true)
	if Kage.is_kage() and Progress.home() == vid:
		act(0, kd - 0.6, 1.6, "council_seat", "[F] Kage koltuğuna otur", {"vid": vid})
	act(2.2, 0.9, 1.4, "office_back", "[F] Kage makamına dön", {"vid": vid})


## Zirve salonu (ev sahibi köyün Kage kulesi): köy renklerinde yuvarlak masa, beş Kage koltuğu, her koltuğun arkasında o köyün
## sancağı, arka duvarda ev sahibinin amblemi. Zirve ayrıntısı KageSummit.
func _summit_hall(host: String) -> void:
	var th: Array = OFFICE.get(host, OFFICE["konoha"])
	var wall: Color = th[0]
	var floor_c: Color = th[1]
	var acc: Color = th[2]
	var W = 20.0; var D = 19.0; var H = 6.4
	var wood = Color(0.33, 0.21, 0.12)
	var gold = Color(0.85, 0.68, 0.3)
	shell(W, D, H, wall, floor_c)
	var c = D * 0.55
	cy(0, 0.03, c, 13.0, 0.02, acc.darkened(0.15), 40)   # masanın altında köy renginde yuvarlak halı
	cy(0, 0.76, c, 7.6, 0.08, wood, 40)                  # yuvarlak masa
	cy(0, 0.38, c, 2.2, 0.74, wood.darkened(0.25), 16)
	cy(0, 0.81, c, 1.8, 0.01, gold, 24)                  # ortada altın mühür
	_kj(th[3], Vector3(0, 0.82, c), 0.8, acc.darkened(0.3))
	var KJ := {"konoha": ["火", Color(0.85, 0.3, 0.15)], "kiri": ["水", Color(0.25, 0.55, 0.85)], "kumo": ["雷", Color(0.85, 0.8, 0.25)], "iwa": ["土", Color(0.55, 0.4, 0.25)], "suna": ["風", Color(0.4, 0.75, 0.55)]}
	var order: Array = LazyFx.g("KageSummit").SEAT_ORDER
	for i in 5:
		var a = TAU * i / 5.0 + PI
		var x = sin(a) * 4.9
		var d = c + cos(a) * 4.9
		bx(x, 0.5, d, 0.62, 0.06, 0.62, wood, true)   # oturak (çarpışmalı)
		bx(x + sin(a) * 0.34, 1.05, d + cos(a) * 0.34, 0.66, 1.1, 0.07, wood.darkened(0.1), false, Vector3(0, -rad_to_deg(a), 0))
		for lx in [-0.24, 0.24]:
			for lz in [-0.24, 0.24]:
				bx(x + lx, 0.24, d + lz, 0.05, 0.48, 0.05, wood.darkened(0.25))
		var fx = sin(a) * 8.2
		var fd = c + cos(a) * 8.2
		var kv: Array = KJ.get(order[i], ["忍", acc])
		cy(fx, 2.0, fd, 0.1, 4.0, Color(0.3, 0.22, 0.14))
		bx(fx, 2.9, fd, 1.1, 2.0, 0.05, kv[1], false, Vector3(0, -rad_to_deg(a), 0))
	_kj(th[3], Vector3(0, 4.4, D - 0.13), 1.6, acc)
	for k in 3:
		lamp(-5.0 + k * 5.0, H - 0.6, c, Color(1.0, 0.94, 0.85), 1.4, 12.0)
	person("guard", -W * 0.5 + 1.6, 2.0, -40.0, "ANBU Muhafız", ["Zirve süresince salon mühürlüdür."], {"look_extra": anbu_look("anbu_kedi", absi(hash(host)), host)})
	person("guard", W * 0.5 - 1.6, 2.0, 40.0, "ANBU Muhafız", ["Kage'lerin güvenliği ev sahibi köyden sorulur."], {"look_extra": anbu_look("anbu_kurt", absi(hash(host)) + 1, host)})
	if LazyFx.g("KageSummit").here(host):
		_summit_people(c, 4.9, 0.56, [], true)
	act(2.2, 0.9, 1.4, "office_back", "[F] Kage makamına dön", {"vid": host})


## Zirve masasındaki Kage'ler (SEAT_ORDER sırasıyla); oyuncunun koltuğunda [F] Otur
const SUMMIT_IRON_ANG := [180.0, 112.0, 248.0, 52.0, 308.0]   # Demir: ön ortada biri, yanlarda ikişer (arka Mifune)
func _summit_people(c: float, r: float, _seat_top: float, angs := [], guards := false) -> void:
	var KS = LazyFx.g("KageSummit")
	var order: Array = KS.SEAT_ORDER
	for s in KS.seated():
		var i: int = order.find(String(s["vid"]))
		var a = deg_to_rad(float(angs[i])) if not angs.is_empty() else TAU * i / 5.0 + PI
		if s.get("player", false):
			act(sin(a) * r, c + cos(a) * r, 1.5, "summit_seat", "[F] Koltuğuna otur ve zirveyi aç", {"vid": s["vid"]})
			continue
		_summit_one(s, c, r, a, guards)


## Bir Kage'yi koltuğuna oturt (arkasında köyünden iki koruma; kanon: Kage zirveye iki korumayla gelir)
func _summit_one(s: Dictionary, c: float, r: float, a: float, guards: bool) -> void:
	var vid := String(s["vid"])
	if guards:
		for gs in [-1.0, 1.0]:
			var gx = sin(a) * (r + 1.3) + cos(a) * gs * 0.75
			var gd = c + cos(a) * (r + 1.3) - sin(a) * gs * 0.75
			person("guard", gx, gd, -rad_to_deg(a), Lang.t("%s Muhafız") % LazyFx.g("WorldRelations").vn(vid), ["..."], {"look_extra": _whole(_summit_guard_look(vid, gs > 0.0))})
	person("sitter", sin(a) * r, c + cos(a) * r, -rad_to_deg(a), String(s["who"]), [], {"look_extra": _whole(s["look"]), "summit_kage": vid, "kage_vid": vid})


static func _summit_guard_look(vid: String, f: bool) -> Dictionary:
	return ClanWorld.clan_look("", "jonin", vid, f, "adult")


## Zirve salonunda bir koltuğun yeri: [masa merkezi derinliği, yarıçap, açı]
static func summit_seat(host: String, vid: String) -> Array:
	var i: int = LazyFx.g("KageSummit").SEAT_ORDER.find(vid)
	if host == "tetsu":
		return [24.0 * 0.52, 4.6 + 1.1, deg_to_rad(float(SUMMIT_IRON_ANG[maxi(i, 0)]))]
	return [19.0 * 0.55, 4.9, TAU * maxi(i, 0) / 5.0 + PI]


var arriving := 0   # salona yürüyerek giren Kage sayısı (zirve hepsi oturunca açılır)


## Kage zirveye vardı: korumalarıyla salonun kapısından girer, masanın çevresinden dolaşıp koltuğuna oturur
## (2026-11-30 kullanıcı: "Kage'ler ne ara geldi"; artık salonda gözünün önünde gelirler)
func summit_arrive(vid: String, host: String) -> void:
	if room == null or inside == "":
		return
	var sp := summit_seat(host, vid)
	var c: float = sp[0]
	var r: float = sp[1]
	var a: float = sp[2]
	var R2 := r + 2.3   # masanın ve oturan korumaların dışından dolaş
	var path: Array = [L(0, 0.05, 2.6)]
	var delta := wrapf(a - PI, -PI, PI)
	var steps := maxi(1, int(ceil(absf(delta) / 0.4)))
	for k in steps + 1:
		var t := PI + delta * float(k) / float(steps)
		path.append(L(sin(t) * R2, 0.05, c + cos(t) * R2))
	path.append(L(sin(a) * r, 0.05, c + cos(a) * r))
	var s := {"vid": vid, "who": Kage.kage_name(vid), "look": LazyFx.g("KageAttire").look(vid)}
	var room0 := room
	arriving += 1
	var ks: Array = []
	for k in 3:
		var v := Villager.new()
		v.role = "walker"
		v.interior = true
		v.display_override = String(s["who"]) if k == 0 else Lang.t("%s Muhafız") % LazyFx.g("WorldRelations").vn(vid)
		v.look_extra = _whole(s["look"]) if k == 0 else _whole(_summit_guard_look(vid, k == 2))
		v.lines_override = ["..."]
		room.add_child(v)
		if k == 0:
			LazyFx.g("KageAttire").hat(v.model, vid)
		var p0: Vector3 = L((k - 1) * 0.8, 0.05, 0.9 - (0.0 if k == 0 else 0.9))
		v.global_position = p0
		v.home = p0
		v.goal = path[0]
		ks.append(v)
	Sfx.play("step", ks[0].global_position, 0.8)
	var wi := 0
	var t0 := 0.0
	var best_d := INF
	var best_t := 0.0
	while t0 < 30.0:
		await get_tree().create_timer(0.25).timeout
		t0 += 0.25
		if room != room0 or not is_instance_valid(ks[0]):
			arriving = maxi(0, arriving - 1)
			return
		var kp: Vector3 = ks[0].global_position
		var dd := Vector2(kp.x - path[wi].x, kp.z - path[wi].z).length()
		if dd < best_d - 0.25:
			best_d = dd
			best_t = t0
		elif t0 - best_t > 1.5:
			# takıldı (masa / koltuk / koruma köşesi): ara noktaya geç, korumalar arkasında (eskiden 45 sn duvara yürüyordu,
			# zirve başlamıyordu)
			ks[0].global_position = path[wi]
			for k in [1, 2]:
				if is_instance_valid(ks[k]):
					ks[k].global_position = path[wi] + (path[maxi(0, wi - 1)] - path[wi]).normalized() * 1.1 + Vector3((k * 2 - 3) * 0.6, 0, 0)
			kp = path[wi]
			dd = 0.0
		if dd < 0.8:
			wi += 1
			best_d = INF
			best_t = t0
			if wi >= path.size():
				break
		ks[0].goal = path[wi]
		ks[0].wait = 0.0
		for k in [1, 2]:   # korumalar Kage'nin bir adım arkasında, iki yanında
			var bk: Vector3 = (kp - path[maxi(0, wi - 1)])
			bk.y = 0.0
			bk = -bk.normalized() if bk.length() > 0.1 else Vector3.BACK
			ks[k].goal = kp + bk * 1.2 + bk.cross(Vector3.UP) * (0.7 if k == 1 else -0.7)
			ks[k].wait = 0.0
	for v in ks:
		if is_instance_valid(v):
			v.queue_free()
	if room == room0:
		_summit_one(s, c, r, a, true)
	arriving = maxi(0, arriving - 1)


## Kıdemli danışman (kanon: Homura / Koharu gibi köy büyüğü): büyüklerin uzun cübbesi, yaşlı, beyaz saç (gerçek set)
static func advisor_look(vid: String) -> Dictionary:
	var base: Dictionary = CharacterModel.default_look()
	var f: bool = absi(hash(vid + "danisman")) % 2 == 0
	base["gender"] = "f" if f else "m"
	base["age"] = "adult"
	base["face_mark"] = "kırışık"
	base["years"] = 68.0
	base["hair"] = Color(0.86, 0.86, 0.88)
	var lk: Dictionary = LazyFx.g("Outfits").wear_set(base, "set_suna_rojo" if f else "set_nidaime_koromo")
	lk["band"] = null
	lk["whole"] = true
	return lk


## Diplomasi elçisi: köyün kendi jōnin takımı (elçiler jōnin'dir)
static func envoy_look(vid: String) -> Dictionary:
	var sid: String = {"konoha": "set_jonin", "suna": "set_suna_jonin", "kiri": "set_kiri_jonin", "kumo": "set_kumo_jonin", "iwa": "set_iwa_jonin"}.get(vid, "set_jonin")
	var base: Dictionary = CharacterModel.default_look()
	base["gender"] = "m" if absi(hash(vid + "elci")) % 3 else "f"
	base["village"] = vid if vid in ["konoha", "suna", "kiri", "kumo", "iwa"] else "konoha"   # alın bandı simgesi (yoksa varsayılan Konoha: Kiri elçisinde Konoha bandı)
	var lk: Dictionary = LazyFx.g("Outfits").wear_set(base, sid)
	lk["whole"] = true
	return lk


## ANBU muhafız görünüşü: oyundaki gerçek ANBU takımlarından biri (Gear.ANBU_SETS; eski elle yazılmış gri yelek yerine) + maske
## vid verilirse o köyün kendi ANBU takımı + maskesi (SecretUnits.look; 2026-12-05 kullanıcı: "Kage'lerin arkasındaki ANBU'lar köye özgü değil").
## vid yoksa (köysüz sahne) eski genel takım + verilen maske.
static func anbu_look(mask: String, pick: int, vid := "") -> Dictionary:
	if vid != "":
		var vl: Dictionary = LazyFx.g("SecretUnits").look(vid, pick)
		vl["gender"] = "f" if pick % 3 == 0 else "m"
		vl["whole"] = true
		return vl
	var sets: Array = Gear.ANBU_SETS.filter(func(s): return s != "set_anbu_byakue")
	var base: Dictionary = CharacterModel.default_look()
	base["gender"] = "f" if pick % 3 == 0 else "m"
	var lk: Dictionary = LazyFx.g("Outfits").wear_set(base, String(sets[pick % sets.size()]))
	lk["face_style"] = mask
	lk["facegear"] = Color(0.96, 0.96, 0.94)
	lk["band"] = null
	lk["whole"] = true
	return lk


## Gerçek kişinin görünüşü olduğu gibi (rol kalıbı — nöbetçi pantolonu, yaşlı kıyafeti — üstüne sızmasın)
func _whole(lk: Dictionary) -> Dictionary:
	var o := lk.duplicate()
	o["whole"] = true
	return o


## İç mekân kanjisi (ön yüzü kapıya bakar)
## Demir Kalesi zirve salonu: yuvarlak taş masa, beş Kage koltuğu ve arkalarında köy kanjili sancaklar,
## samuray muhafızlar, generalin kürsüsü (görev masası)
func _summit() -> void:
	# Demir Ülkesi Beş Kage Zirvesi salonu (ref: refs/kage_summit — anime 197. bölüm): loş, sisli taş salon; ortası boş halka
	# biçiminde büyük ahşap masa, Kage'ler halkanın dışında yüksek arkalıklı koltuklarda, her Kage'nin arkasında iki koruma,
	# arka tarafta halkanın içinde Mifune'nin ayrı kürsüsü; masanın ortasında yerde açık renkli ışık dairesi.
	var W = 26.0; var D = 24.0; var H = 8.0
	var stone = Color(0.3, 0.32, 0.35)
	var wood = Color(0.52, 0.4, 0.28)
	shell(W, D, H, stone.lightened(0.08), stone.darkened(0.15), false)
	var c = D * 0.52
	cy(0, 0.02, c, 6.4, 0.02, Color(0.86, 0.86, 0.82), 40)   # ortadaki ışık dairesi
	# halka masa: 26 dilim; arkada (Mifune'nin önü) açıklık
	var R = 4.6
	var n = 26
	for k in n:
		var ang = TAU * (k + 0.5) / n
		if absf(wrapf(ang, -PI, PI)) < 0.42:
			continue
		var x = sin(ang) * R
		var d = c + cos(ang) * R
		bx(x, 0.76, d, 1.25, 0.08, R * TAU / n + 0.06, wood, true, Vector3(0, -rad_to_deg(ang), 0))   # derinlik ekseni ters (L: -d): dönüş eksi
		bx(x, 0.4, d, 1.05, 0.72, R * TAU / n + 0.04, wood.darkened(0.3), true, Vector3(0, -rad_to_deg(ang), 0))
	# Mifune'nin kürsüsü: halkanın içinde, arkada kavisli küçük masa
	bx(0, 0.86, c + 2.6, 2.6, 0.08, 0.9, wood)
	bx(0, 0.43, c + 2.6, 2.4, 0.86, 0.7, wood.darkened(0.3), true)
	bx(0, 0.5, c + 3.5, 0.62, 0.06, 0.62, wood.darkened(0.2), true)
	bx(0, 1.25, c + 3.84, 0.66, 1.5, 0.07, wood.darkened(0.25))
	# Kage koltukları: halkanın dışında, yüksek arkalık
	for ad in SUMMIT_IRON_ANG:
		var a = deg_to_rad(ad)
		var x = sin(a) * (R + 1.1)
		var d = c + cos(a) * (R + 1.1)
		bx(x, 0.5, d, 0.66, 0.07, 0.66, wood.darkened(0.15), true)
		bx(x + sin(a) * 0.36, 1.35, d + cos(a) * 0.36, 0.72, 1.75, 0.08, wood.darkened(0.25), false, Vector3(0, -rad_to_deg(a), 0))
		for lx in [-0.26, 0.26]:
			for lz in [-0.26, 0.26]:
				bx(x + lx, 0.24, d + lz, 0.06, 0.48, 0.06, wood.darkened(0.35))
	# duvarlar: kalın taş sütunlar ve kabartma halkalar (ref: arka duvardaki girdap kabartmaları)
	for k in 8:
		var x = -W * 0.5 + 1.6 + (k % 4) * (W - 3.2) / 3.0
		var d = 2.0 if k < 4 else D - 1.0
		cy(x, H * 0.5, d, 1.5, H, stone.darkened(0.1), 14)
	for k in 3:
		cy(-6.0 + k * 6.0, 4.6, D - 0.12, 3.2, 0.1, stone.lightened(0.05), 24, Vector3(90, 0, 0))
		cy(-6.0 + k * 6.0, 4.6, D - 0.16, 2.0, 0.1, stone.darkened(0.12), 24, Vector3(90, 0, 0))
	# loş ışık: yukarıdan masaya düşen soğuk ışık, köşeler karanlık
	lamp(0, H - 1.0, c, Color(0.92, 0.95, 1.0), 2.2, 14.0)
	lamp(0, 3.0, c + 4.0, Color(1.0, 0.92, 0.8), 0.6, 6.0)
	person("guard", -W * 0.5 + 2.4, D - 2.6, 120.0, "Samuray Muhafız", ["Bu salonda kılıçlar kınında kalır.", "Demir Ülkesi tarafsızdır."])
	person("guard", W * 0.5 - 2.4, D - 2.6, -120.0, "Samuray Muhafız", ["Kage'ler buraya barış için gelir.", "Generalimiz zirveyi yönetir."])
	if LazyFx.g("KageSummit").here("tetsu"):   # savaş zamanı zirvesi tarafsız Demir'de
		person("sitter", 0, c + 3.5, 180.0, "Samuray Generali Mifune", ["Zirveyi tarafsız Demir Ülkesi yönetir."])
		_summit_people(c, R + 1.1, 0.57, SUMMIT_IRON_ANG, true)
	else:
		person("keeper", 0, c + 3.4, 180.0, "Samuray Generali Takenouchi", ["Demir Ülkesi'ne hoş geldin ninja.", "Zirve zamanı gelince Kage'ler bu masada buluşur.", "Görev mi arıyorsun? Samuraylar da iş verir."])
		act(0, c + 1.6, 2.2, "mission_board", "[F] Samuray Generali (görevler)")


func _kj(text: String, p: Vector3, size: float, col: Color, yaw := 0.0) -> void:
	var l = Label3D.new()
	l.text = text
	l.font = LazyFx.g("KageAttire")._font()
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	room.add_child(l)
	l.global_position = L(p.x, p.y, p.z)
	l.rotation.y = deg_to_rad(yaw)  # Label3D +Z yönüne bakar: yaw 0 kapıdan bakana dönük (kişi yönü tanımıyla aynı; yan duvarda ±90)


func _weapon_shop() -> void:
	var W = 9.0; var D = 9.0; var H = 3.4
	shell(W, D, H, Color(0.86, 0.8, 0.68), Color(0.5, 0.36, 0.24))
	counter(0, D - 2.6, 5.0, Color(0.42, 0.28, 0.17))
	# arka duvar silah raflı panolar: gerçek silah modelleri
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.05), 1.7, D * 0.5, 0.05, 2.2, D - 2.0, Color(0.38, 0.26, 0.16))
	var wids = ["kunai", "tanto", "katana", "musta", "tonfa", "yelpaze"]
	for k in 6:
		var wm = CharacterModel.weapon_mesh(wids[k])
		var mi = MeshInstance3D.new()
		mi.mesh = wm
		room.add_child(mi)
		var side = -1.0 if k < 3 else 1.0
		var d = 2.2 + (k % 3) * 2.0
		mi.global_position = L(side * (W * 0.5 - 0.15), 1.9, d)
		mi.rotation = Vector3(0, PI * 0.5 * side, PI * 0.5)
	# kunai/shuriken kutuları tezgâhta
	for k in 5:
		bx(-2.0 + k * 1.0, 1.12, D - 2.6, 0.6, 0.12, 0.4, Color(0.3, 0.3, 0.33))
		for q in 3:
			cy(-2.2 + k * 1.0 + q * 0.18, 1.2, D - 2.6, 0.1, 0.02, Color(0.75, 0.77, 0.8), 4)
	# zırh mankeni + varil içinde sopalar
	for x in [-W * 0.5 + 1.2, W * 0.5 - 1.2]:
		cy(x, 0.75, D - 1.0, 0.1, 1.5, Color(0.35, 0.25, 0.15), 6)
		bx(x, 1.3, D - 1.0, 0.6, 0.6, 0.35, Color(0.38, 0.48, 0.28))
		sp(x, 1.75, D - 1.0, Vector3(0.25, 0.28, 0.25), Color(0.85, 0.8, 0.7))
	cy(2.8, 0.45, 1.6, 0.6, 0.9, Color(0.45, 0.3, 0.18))
	for k in 5:
		cy(2.7 + (k % 3) * 0.12, 1.1, 1.55 + (k / 3) * 0.15, 0.05, 1.4, Color(0.35, 0.25, 0.15), 5, Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)))
	scroll(0, 2.3, D - 0.05, 0.0, Color(0.9, 0.85, 0.75))
	lamp(0, H - 0.5, 3.0, Color(1.0, 0.85, 0.6), 1.3, 9.0)
	lamp(0, H - 0.5, 7.0, Color(1.0, 0.85, 0.6), 1.2, 9.0)
	person("keeper", 0, D - 1.7, 0.0, "Silahçı Tetsuo", ["Bu kunailer Demir Ülkesi çeliği!", "Katana mı? Önce Chunin ol evlat.", "Patlayıcı etiketleri yeni geldi."])
	person("customer", -2.4, 3.5, -60.0)
	act(0, D - 3.4, 2.2, "shop_weapons", "[F] Silahçıyla konuş (alet, silah, zırh)")


func _pharmacy() -> void:
	var W = 8.0; var D = 8.0; var H = 3.3
	shell(W, D, H, Color(0.95, 0.94, 0.9), Color(0.6, 0.48, 0.34))
	counter(0, D - 2.4, 4.0, Color(0.55, 0.42, 0.28))
	shelf(0, D - 0.3, 6.0, 2.2, 0.0, [Color(0.4, 0.75, 0.45), Color(0.85, 0.85, 0.9), Color(0.75, 0.4, 0.3), Color(0.9, 0.8, 0.4), Color(0.45, 0.55, 0.8)])
	shelf(-W * 0.5 + 0.3, D * 0.5 - 0.5, 3.0, 1.6, 1.0, [Color(0.6, 0.45, 0.3), Color(0.35, 0.6, 0.35), Color(0.85, 0.82, 0.7)])
	# kurutulmuş otlar tavandan
	for k in 7:
		var x = -2.4 + k * 0.8
		bx(x, H - 0.45, 2.2, 0.02, 0.5, 0.02, Color(0.3, 0.25, 0.2))
		sp(x, H - 0.8, 2.2, Vector3(0.25, 0.35, 0.25), Color(0.35, 0.55, 0.25).darkened(rng.randf_range(0, 0.3)))
	# havan + terazi tezgâhta
	cy(-1.2, 1.15, D - 2.4, 0.3, 0.2, Color(0.5, 0.5, 0.52))
	bx(1.0, 1.15, D - 2.4, 0.5, 0.06, 0.06, Color(0.75, 0.62, 0.3))
	cy(0.78, 1.1, D - 2.4, 0.18, 0.03, Color(0.75, 0.62, 0.3))
	cy(1.22, 1.1, D - 2.4, 0.18, 0.03, Color(0.75, 0.62, 0.3))
	lamp(0, H - 0.5, 3.5, Color(1.0, 0.95, 0.85), 1.3, 9.0)
	person("keeper", 0, D - 1.6, 0.0, "Eczacı Yumi", ["Asker hapları çok güçlü, dikkatli kullan.", "Merhem yaralara iyi gelir.", "Taze şifalı otlar geldi!"])
	act(0, D - 3.2, 2.2, "shop_items", "[F] Eczacıyla konuş (merhem, haplar)")


## Kusa'nın gizli birliği Tenrō-shū: Hōzuki-jō'nun bekçileri (Narutopedia: kaleyi Kusagakure yönetir, mahkûmlar Tenrō mührüyle
## tutulur). Karargâhta kalenin maketi (göl, ada, sur, kızıl fener), mahkûm kayıt defterleri, Tenrō alevli mangallar, duvarda zincirler.
func _tenro_hq_extra(W: float, D: float, H: float, acc: Color) -> void:
	# kale maketi (masanın yanında küçük kaide)
	var mx := 3.6
	var md := D * 0.5 + 2.2
	bx(mx, 0.45, md, 1.6, 0.9, 1.6, Color(0.3, 0.22, 0.16), true)
	cy(mx, 0.93, md, 1.4, 0.04, Color(0.3, 0.42, 0.52), 20)                  # göl
	cy(mx, 1.0, md, 0.7, 0.14, Color(0.36, 0.34, 0.32), 14)                  # ada
	cy(mx, 1.12, md, 0.55, 0.12, Color(0.5, 0.48, 0.45), 12)                 # sur
	bx(mx, 1.28, md, 0.28, 0.3, 0.28, Color(0.2, 0.22, 0.26))                # kale
	gl("sphere", mx, 1.5, md, Vector3(0.12, 0.14, 0.12), Color(1.0, 0.42, 0.12))   # kızıl fener
	# mahkûm kayıt defterleri (sol duvar, kalın ciltler)
	for r in 3:
		for k in 9:
			bx(-W * 0.5 + 0.35, 0.5 + r * 0.6, 1.5 + k * 0.32, 0.36, 0.42, 0.26, [Color(0.5, 0.16, 0.12), Color(0.28, 0.22, 0.18), Color(0.4, 0.3, 0.2)][(k + r) % 3])
	# Tenrō alevli mangallar (kapının iki yanı)
	for sx in [-1.0, 1.0]:
		cy(sx * 3.2, 0.5, 1.4, 0.6, 1.0, Color(0.25, 0.24, 0.24), 10)
		gl("sphere", sx * 3.2, 1.08, 1.4, Vector3(0.26, 0.34, 0.26), Color(1.0, 0.36, 0.1))
		lamp(sx * 3.2, 1.6, 1.4, Color(1.0, 0.45, 0.2), 0.8, 6.0, false)
	# duvarda zincirler (sağ duvar)
	for k in 3:
		for q in 10:
			var yy := H - 0.6 - q * 0.22
			bx(W * 0.5 - 0.1, yy, 2.5 + k * 1.4, 0.04, 0.16 if q % 2 == 0 else 0.06, 0.06 if q % 2 == 0 else 0.16, Color(0.38, 0.36, 0.35))


## Gizli birlik karargâhı: loş taş salon, ortada harita masası (görev dosyaları, işaretli harita), duvarda maske rafı ve köyün kanjisi,
## silah dolabı, dosya rafları; maskeli muhafızlar ve birlik komutanı (konuşunca birliğin görev panosu / seçmeler)
func _secret_hq(vid: String) -> void:
	var u = LazyFx.g("SecretUnits").of(vid)
	var W = 18.0; var D = 16.0; var H = 4.2   # 2026-12-02: büyütüldü (brifing alanı, sorgu odası, arşiv)
	shell(W, D, H, Color(u["wall"]).lightened(0.15), Color(0.22, 0.2, 0.2), false)
	var acc: Color = u["acc"]
	# harita masası + harita + dosyalar + mumlar
	bx(0, 0.9, D * 0.5, 4.0, 0.12, 2.4, Color(0.3, 0.2, 0.14), true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(sx * 1.8, 0.45, D * 0.5 + sz * 1.0, 0.15, 0.9, 0.15, Color(0.22, 0.15, 0.1))
	bx(0, 0.97, D * 0.5, 3.4, 0.01, 1.9, Color(0.86, 0.8, 0.62))
	for k in 6:
		bx(-1.2 + (k % 3) * 1.1, 0.98, D * 0.5 - 0.5 + (k / 3) * 0.9, 0.12, 0.01, 0.12, acc)   # işaret iğneleri
	for k in 3:
		bx(-1.6 + k * 0.4, 1.0 + k * 0.02, D * 0.5 + 0.75, 0.32, 0.03, 0.42, Color(0.75, 0.68, 0.5))   # dosyalar
	for sx in [-1.0, 1.0]:
		cy(sx * 1.6, 1.08, D * 0.5 - 0.8, 0.08, 0.18, Color(0.95, 0.92, 0.82))
		lamp(sx * 1.6, 1.3, D * 0.5 - 0.8, Color(1.0, 0.7, 0.35), 0.9, 5.0)
	# arka duvar: köyün kanjisi + maske rafı
	_kj(String(u["kanji"]), Vector3(0, 2.7, D - 0.12), 0.9, acc)   # (_kj kendisi L() uygular: önceden iki kez çevrilip odanın dışına düşüyordu)
	if vid == "kusa":
		_tenro_hq_extra(W, D, H, acc)
	for k in 8:
		var x = -3.5 + k * 1.0
		bx(x, 1.7, D - 0.2, 0.7, 0.04, 0.3, Color(0.3, 0.22, 0.15))
		sp(x, 1.95, D - 0.25, Vector3(0.32, 0.4, 0.12), Color(0.95, 0.95, 0.93))
		bx(x - 0.06, 1.98, D - 0.32, 0.06, 0.12, 0.01, acc)
	# silah dolabı (sol) + dosya rafları (sağ)
	shelf(-W * 0.5 + 0.3, D * 0.5, 4.0, 2.0, 1.0, [Color(0.6, 0.62, 0.66), Color(0.5, 0.5, 0.55), Color(0.3, 0.3, 0.32)])
	shelf(W * 0.5 - 0.3, D * 0.5, 4.0, 2.0, -1.0, [Color(0.75, 0.68, 0.5), Color(0.7, 0.62, 0.45), Color(0.8, 0.74, 0.58)])
	lamp(0, H - 0.4, D * 0.5, Color(0.85, 0.85, 1.0), 0.9, 10.0)
	var masks: Array = u["mask"]
	for sx in [-1.0, 1.0]:
		person("guard", sx * 3.2, 2.0, 0.0, "%s Muhafızı" % u["name"], ["...", "Kimliğimizi sorma.", "Burada konuşulan burada kalır."],
			{"look_extra": LazyFx.g("SecretUnits").look(vid, 0 if sx < 0 else 1)})
	person("keeper", 0, D * 0.5 + 2.0, 180.0, "%s Komutanı" % u["name"], ["%s'nın görevleri kayıtlara geçmez." % u["name"], "Maskeni takmadan konuşma.", "Gölgede kal, köyü koru."],
		{"look_extra": LazyFx.g("SecretUnits").look(vid, 2)})
	act(0, D * 0.5 + 0.8, 2.2, "anbu", "[F] %s Komutanıyla konuş (görevler / seçmeler)" % u["name"])
	# --- BRİFİNG (sol ön): pano + sıralar (görev öncesi toplanma)
	bx(-W * 0.5 + 0.06, 2.0, 3.0, 0.05, 1.6, 3.2, Color(0.2, 0.2, 0.22))
	for q in 6:
		bx(-W * 0.5 + 0.1, 1.6 + (q % 2) * 0.6, 1.8 + q * 0.45, 0.02, 0.4, 0.3, Color(0.9, 0.88, 0.8))
	for row in 2:
		bx(-W * 0.5 + 3.0 + row * 1.4, 0.42, 3.0, 0.4, 0.08, 3.0, Color(0.3, 0.24, 0.2))
	# --- SORGU ODASI (sağ arka; ref Konoha Sorgu ve İşkence birimi): camla ayrılmış kare oda, ortada sandalye + tavandan tek lamba
	var ix: float = W * 0.5 - 3.0
	var idd: float = D - 3.0
	wall_x(ix - 3.0, D - 6.0, D, 0.0, H, Color(u["wall"]).darkened(0.1), [D - 3.0], 1.2)
	wall_d(D - 6.0, ix - 3.0, W * 0.5, 0.0, H, Color(u["wall"]).darkened(0.1))
	gl("box", ix - 3.0, 1.7, D - 4.6, Vector3(0.03, 1.0, 1.6), Color(0.55, 0.62, 0.66))   # gözlem camı
	bx(ix, 0.45, idd, 0.6, 0.9, 0.6, Color(0.3, 0.3, 0.32), true)
	bx(ix, 1.2, idd + 0.28, 0.6, 0.9, 0.06, Color(0.3, 0.3, 0.32))
	bx(ix, H - 0.6, idd, 0.04, 1.2, 0.04, Color(0.15, 0.15, 0.16))
	cy(ix, H - 1.25, idd, 0.5, 0.2, Color(0.2, 0.2, 0.22), 10)
	lamp(ix, H - 1.4, idd, Color(1.0, 0.96, 0.85), 1.0, 5.0, false)
	person("guard", ix - 1.2, idd - 1.2, 45.0, "Sorgu Uzmanı", ["Burada herkes eninde sonunda konuşur.", "Korku, en iyi sorgu aracıdır."], {"look_extra": LazyFx.g("SecretUnits").look(vid, 1)})
	# --- ARŞİV KORİDORU (sol arka): sıra sıra kayıt rafları
	for k in 3:
		shelf(-W * 0.5 + 2.4 + k * 1.6, D - 2.5, 3.0, 2.4, 0.0, [Color(0.75, 0.68, 0.5), Color(0.6, 0.55, 0.42), Color(0.85, 0.8, 0.66)])
	lamp(-W * 0.5 + 3.0, H - 0.4, 3.0, Color(0.85, 0.85, 1.0), 0.7, 7.0, false)


## Parşömenci: duvar boyu bölmeli raflarda dürülü parşömenler (element renkli), tezgâhta açık parşömen + fırça + mürekkep,
## tavandan asılı mühür kâğıtları, köşede parşömen sepetleri; satıcı tezgâhın arkasında
## Ölüm Ormanı kulesinin ön eleme salonu (referans: Chūnin Sınavı ön elemeleri): gri-yeşil karo zemin, arka duvardan çıkan
## pullu yeşil kollar ve Koç mührü yapan dev eller, önünde yarım daire kürsü; iki yanda korkuluklu balkonlar, üstte yüksek pencereler.
const HALL_W := 32.0
const HALL_D := 40.0
func _chunin_hall() -> void:
	var W = HALL_W; var D = HALL_D; var H = 15.0
	shell(W, D, H, Color(0.62, 0.64, 0.6), Color(0.56, 0.6, 0.55), false)
	# karo derzleri
	var tile = Color(0.44, 0.48, 0.44)
	for i in range(1, int(W / 4.0)):
		bx(-W * 0.5 + i * 4.0, 0.012, D * 0.5, 0.06, 0.006, D, tile)
	for j in range(1, int(D / 4.0)):
		bx(0, 0.013, j * 4.0, W, 0.006, 0.06, tile)
	# yüksek pencereler (iki yan duvar)
	for side in [-1.0, 1.0]:
		for k in 6:
			bx(side * (W * 0.5 - 0.06), 11.5, 4.0 + k * 6.0, 0.05, 2.6, 3.4, Color(0.78, 0.86, 0.9))
			bx(side * (W * 0.5 - 0.08), 11.5, 4.0 + k * 6.0, 0.05, 2.7, 0.15, Color(0.3, 0.3, 0.3))
	# balkonlar: iki yanda 6 m yükseklikte, korkuluklu (katılımcılar buradan izler)
	var bal = Color(0.5, 0.52, 0.5)
	for side in [-1.0, 1.0]:
		var x = side * (W * 0.5 - 2.0)
		bx(x, 6.0, D * 0.45, 4.0, 0.4, D * 0.8, bal, true)
		bx(x - side * 2.0, 7.0, D * 0.45, 0.08, 0.08, D * 0.8, Color(0.25, 0.25, 0.27))   # korkuluk
		var rcs = CollisionShape3D.new()   # korkuluk çarpışması (yalnız çarpışma, görünmez)
		var rsh = BoxShape3D.new()
		rsh.size = Vector3(0.12, 1.0, D * 0.8)
		rcs.shape = rsh
		rcs.position = L(x - side * 2.0, 6.7, D * 0.45)
		body.add_child(rcs)
		for k in 20:
			bx(x - side * 2.0, 6.6, D * 0.05 + k * (D * 0.8 / 19.0), 0.06, 0.8, 0.06, Color(0.25, 0.25, 0.27))
		for k in 3:   # balkon altı payandalar
			bx(x - side * 1.6, 3.0, D * 0.15 + k * D * 0.3, 0.5, 6.0, 0.5, bal.darkened(0.15), true)
	# arka duvar: kürsü (yarım daire, iki basamak)
	for k in 14:
		var a = PI * k / 13.0
		bx(cos(a) * 6.5, 0.3, D - 1.0 - sin(a) * 4.0, 2.6, 0.6, 2.6, Color(0.58, 0.6, 0.56), true, Vector3(0, rad_to_deg(a), 0))
	bx(0, 0.3, D - 1.0, 13.0, 0.6, 2.0, Color(0.58, 0.6, 0.56), true)
	# dev heykel: iki kol arka duvardan çıkıp ortada Koç mührü yapar (pullu yeşil kollar, ten rengi eller)
	var sleeve = Color(0.3, 0.42, 0.34)
	var skin = Color(0.72, 0.6, 0.46)
	for side in [-1.0, 1.0]:
		var sh = L(side * 13.0, 9.0, D - 0.2)
		var el = L(side * 9.0, 6.0, D - 7.0)
		var wr = L(side * 2.6, 7.0, D - 9.5)
		LazyFx.g("Loft").tube(mb, [sh, el, wr], [3.2, 2.9, 2.1], sleeve, 16, 4)
		for q in 9:   # pullu kol: halka halka koyu bantlar
			var t = q / 8.0
			var pp = sh.lerp(el, t * 2.0) if t < 0.5 else el.lerp(wr, (t - 0.5) * 2.0)
			var nx = (el - sh).normalized() if t < 0.5 else (wr - el).normalized()
			var rr = lerpf(3.25, 2.15, t)
			LazyFx.g("Loft").tube(mb, [pp - nx * 0.18, pp + nx * 0.18], [rr, rr], sleeve.darkened(0.25), 14, 1)
	# eller: avuçlar birbirine kenetli, işaret + orta parmaklar yukarıda (Koç mührü)
	var hc = L(0, 9.6, D - 10.0)
	mb.add("box", hc, Vector3(5.6, 5.0, 3.0), skin)   # kenetli avuçlar (referans: insanın birkaç katı)
	mb.add("box", hc + Vector3(0, -2.2, 0), Vector3(5.0, 1.6, 3.3), skin.darkened(0.08))   # kenetli alt parmaklar
	for k in 2:
		var fx = -0.8 + k * 1.6
		LazyFx.g("Loft").tube(mb, [hc + Vector3(fx, 2.2, 0), hc + Vector3(fx, 6.0, 0.1), hc + Vector3(fx, 8.2, 0.2)], [0.85, 0.8, 0.62], skin, 10, 2)   # iki parmak yukarı
	for sx in [-1.0, 1.0]:
		LazyFx.g("Loft").tube(mb, [hc + Vector3(sx * 2.6, 0.4, -1.1), hc + Vector3(sx * 1.8, 2.0, -1.6)], [0.75, 0.62], skin, 10, 1)   # başparmaklar
	lamp(0, H - 1.0, D * 0.3, Color(0.95, 0.97, 1.0), 2.2, 26.0)
	lamp(0, H - 1.0, D * 0.75, Color(0.95, 0.97, 1.0), 2.2, 26.0)
	lamp(0, 6.0, D - 10.0, Color(1.0, 0.92, 0.8), 1.4, 14.0)
	# gözetmen kürsüde, katılımcılar balkonlarda
	person("teacher", 0, D - 2.0, 0.0, "Ön Eleme Gözetmeni", ["Bire bir. Kaybeden elenir.", "Ölüm yok — gerekirse maçı ben durdururum."])
	var names = ["Kenta", "Mio", "Daichi", "Aoi", "Ren", "Hana", "Sora", "Yui", "Ryō", "Emi"]
	for k in 10:
		var side = -1.0 if k % 2 == 0 else 1.0
		person("teacher", side * (W * 0.5 - 2.6), 5.0 + (k / 2) * 6.5, -90.0 * side, "%s (aday)" % names[k], ["Sıradaki maç kimin?", "Rakibini iyi incele."], {"y": 6.2, "wander_r": 0.0, "stay": true})


## Sözleşme salonu: yerde mürekkeple çizilmiş dev çağırma çemberi, sözleşme parşömeni rafları, mühür kâğıtları, usta
func _contract_hall(vid: String) -> void:
	var W = 11.0; var D = 11.0; var H = 3.8
	shell(W, D, H, Color(0.42, 0.3, 0.22), Color(0.35, 0.25, 0.18))
	var ink = Color(0.08, 0.06, 0.06)
	# çağırma çemberi: iç içe halkalar + ışınsal yazı çizgileri (kuchiyose formülü)
	for ring in [[2.6, 0.05], [2.2, 0.035], [1.0, 0.04]]:
		for k in 40:
			var a0 = TAU * k / 40.0
			bx(cos(a0) * ring[0], 0.012, 5.5 + sin(a0) * ring[0], ring[0] * 0.17, 0.004, ring[1], ink, false, Vector3(0, rad_to_deg(a0) + 90.0, 0))
	for k in 16:
		var a1 = TAU * k / 16.0
		bx(cos(a1) * 1.6, 0.013, 5.5 + sin(a1) * 1.6, 0.035, 0.004, 1.0, ink, false, Vector3(0, rad_to_deg(a1) + 90.0, 0))
	# arka duvar: dev sözleşme parşömeni (imza satırları)
	bx(0, 2.0, D - 0.15, 4.4, 2.4, 0.04, Color(0.93, 0.88, 0.74))
	cy(0, 3.25, D - 0.2, 0.18, 4.8, Color(0.5, 0.32, 0.2), 10, Vector3(0, 0, 90))
	cy(0, 0.8, D - 0.2, 0.18, 4.8, Color(0.5, 0.32, 0.2), 10, Vector3(0, 0, 90))
	for row in 6:
		bx(-1.6 + row * 0.62, 2.0, D - 0.18, 0.06, 2.0, 0.01, ink)   # dikey yazı sütunları
		bx(-1.6 + row * 0.62, 1.05, D - 0.18, 0.18, 0.18, 0.012, Color(0.7, 0.1, 0.08))   # kan imzası (parmak izi)
	# yan raflar: sarılı sözleşme parşömenleri
	for side in [-1.0, 1.0]:
		for row in 3:
			bx(side * (W * 0.5 - 0.3), 0.7 + row * 0.8, 5.5, 0.5, 0.05, 6.0, Color(0.38, 0.26, 0.17))
			for k in 8:
				cy(side * (W * 0.5 - 0.35), 0.85 + row * 0.8, 3.0 + k * 0.7, 0.16, 0.42, Color(0.9, 0.85, 0.7), 8, Vector3(0, 0, 90))
	for k in 9:   # tavandan sarkan mühür kâğıtları
		var x = -4.0 + k * 1.0
		bx(x, H - 0.55, 2.4, 0.22, 0.6, 0.01, Color(0.96, 0.9, 0.7))
		bx(x, H - 0.5, 2.4, 0.08, 0.3, 0.012, Color(0.75, 0.12, 0.1))
	counter(0, D - 2.6, 3.4, Color(0.4, 0.27, 0.18))
	bx(0, 1.13, D - 2.6, 1.4, 0.01, 0.55, Color(0.95, 0.92, 0.82))   # açık sözleşme
	cy(0.95, 1.15, D - 2.6, 0.12, 0.08, Color(0.08, 0.08, 0.1))   # mürekkep kabı
	paper_lantern(-3.0, H - 0.6, D - 3.0)
	paper_lantern(3.0, H - 0.6, D - 3.0)
	lamp(0, H - 0.5, 4.0, Color(1.0, 0.85, 0.65), 1.3, 10.0)
	person("keeper", 0, D - 1.8, 0.0, "Sözleşme Ustası", ["Bir hayvanla kan bağı kurmak ömürlük bir yemindir.", "Parmağını kanat, adını yaz, mührünü bas.",
		"Çağırdığın hayvan seni efendisi değil, ortağı sayar."])
	act(0, D - 3.4, 2.4, "contract_keeper", "[F] Sözleşme Ustasıyla konuş", {"village": vid})


func _scrolls() -> void:
	var W = 9.0; var D = 8.0; var H = 3.4
	shell(W, D, H, Color(0.92, 0.86, 0.72), Color(0.5, 0.36, 0.24))
	var cols = [Color(0.85, 0.3, 0.2), Color(0.25, 0.5, 0.85), Color(0.35, 0.65, 0.35), Color(0.65, 0.5, 0.3), Color(0.9, 0.82, 0.35), Color(0.92, 0.9, 0.82)]
	for side in [-1.0, 1.0]:
		for row in 4:
			for k in 6:
				var d = 1.5 + k * 0.9
				bx(side * (W * 0.5 - 0.3), 0.6 + row * 0.62, d, 0.5, 0.04, 0.85, Color(0.42, 0.28, 0.18))   # raf tahtası
				for j in 3:
					cy(side * (W * 0.5 - 0.35), 0.75 + row * 0.62, d - 0.25 + j * 0.25, 0.14, 0.42, cols[(row * 3 + k + j) % cols.size()], 8, Vector3(0, 0, 90))
	counter(0, D - 2.4, 4.4, Color(0.48, 0.32, 0.2))
	bx(-0.6, 1.13, D - 2.4, 1.2, 0.01, 0.55, Color(0.95, 0.92, 0.82))   # açık parşömen
	for k in 4:
		bx(-0.9 + k * 0.2, 1.14, D - 2.4, 0.08, 0.005, 0.3, Color(0.1, 0.1, 0.12))   # yazı satırları
	cy(0.9, 1.15, D - 2.4, 0.12, 0.08, Color(0.08, 0.08, 0.1))   # mürekkep kabı
	bx(1.15, 1.17, D - 2.4, 0.02, 0.02, 0.32, Color(0.55, 0.4, 0.25), false, Vector3(0, 30, 0))   # fırça
	for k in 7:   # tavandan sarkan mühür kâğıtları
		var x = -3.0 + k * 1.0
		bx(x, H - 0.55, 3.0, 0.22, 0.6, 0.01, Color(0.96, 0.9, 0.7))
		bx(x, H - 0.5, 3.0, 0.08, 0.3, 0.012, Color(0.75, 0.12, 0.1))
	for sx in [-1.0, 1.0]:   # köşede parşömen sepetleri
		cy(sx * 2.8, 0.35, 1.2, 0.8, 0.7, Color(0.62, 0.48, 0.3), 10)
		for j in 4:
			cy(sx * 2.8 + (j - 1.5) * 0.15, 0.85, 1.2, 0.12, 0.6, cols[j], 8, Vector3(15 * (j - 1.5), 0, 0))
	paper_lantern(-2.0, H - 0.6, D - 3.0)
	paper_lantern(2.0, H - 0.6, D - 3.0)
	lamp(0, H - 0.5, 3.5, Color(1.0, 0.9, 0.7), 1.2, 9.0)
	person("keeper", 0, D - 1.6, 0.0, "Parşömenci Hōzan", ["Her parşömen bir elementin sırrını taşır.", "Doğana uymayan parşömeni okumak boşa emektir.", "Mürekkep kurumadan dokunma!"])
	act(0, D - 3.2, 2.2, "shop_scrolls", "[F] Parşömenciyle konuş (element jutsu parşömenleri)")


func _tailor() -> void:
	var W = 9.0; var D = 9.0; var H = 3.4
	shell(W, D, H, Color(0.96, 0.9, 0.84), Color(0.58, 0.42, 0.3))
	counter(1.5, D - 2.5, 3.6, Color(0.5, 0.35, 0.22))
	# kumaş topları rafı (renkli silindirler yatay)
	var cols = [Color(0.95, 0.5, 0.12), Color(0.15, 0.2, 0.33), Color(0.38, 0.48, 0.28), Color(0.75, 0.15, 0.15), Color(0.35, 0.25, 0.45), Color(0.85, 0.82, 0.75), Color(0.15, 0.4, 0.45), Color(0.12, 0.12, 0.14)]
	for r in 3:
		bx(-W * 0.5 + 0.3, 0.6 + r * 0.7, D * 0.5, 0.5, 0.05, D - 2.0, Color(0.45, 0.31, 0.19))
		for k in 8:
			cy(-W * 0.5 + 0.35, 0.78 + r * 0.7, 1.6 + k * 0.75, 0.3, 0.6, cols[(k + r * 3) % cols.size()], 10, Vector3(0, 0, 90))
	# mankenler (giydirilmiş ninja kıyafetleri)
	for k in 3:
		var x = 0.6 + k * 1.3
		var c: Color = cols[k * 2]
		cy(x, 0.5, 2.6, 0.1, 1.0, Color(0.35, 0.25, 0.15), 6)
		cy(x, 0.1, 2.6, 0.5, 0.1, Color(0.35, 0.25, 0.15), 10)
		bx(x, 1.35, 2.6, 0.62, 0.7, 0.34, c)
		bx(x, 0.95, 2.6, 0.55, 0.25, 0.3, c.darkened(0.3))
		for sx in [-1.0, 1.0]:
			bx(x + sx * 0.38, 1.3, 2.6, 0.14, 0.62, 0.16, c)
		sp(x, 1.85, 2.6, Vector3(0.24, 0.28, 0.24), Color(0.9, 0.85, 0.75))
	# masa: makas + kumaş
	bx(1.5, 1.08, D - 2.5, 1.2, 0.02, 0.6, Color(0.85, 0.3, 0.3))
	scroll(-1.5, 2.3, D - 0.05, 0.0, Color(0.95, 0.88, 0.8))
	lamp(0, H - 0.5, 3.0, Color(1.0, 0.9, 0.75), 1.3, 9.0)
	lamp(0, H - 0.5, 7.0, Color(1.0, 0.9, 0.75), 1.1, 9.0)
	person("keeper", 1.5, D - 1.6, 0.0, "Terzi Kaede", ["Her ninjanın kendine özgü bir stili olmalı!", "Bu yelek kumaşı kunai'ye dayanır.", "Renk mi? Dilediğin rengi boyarım."])
	person("customer", -1.2, 4.0, 90.0)
	act(1.5, D - 3.3, 2.2, "tailor", "[F] Terziyle konuş (kıyafet ve zırh)")


func _bbq() -> void:
	var W = 12.0; var D = 12.0; var H = 3.4
	shell(W, D, H, Color(0.86, 0.74, 0.58), Color(0.42, 0.3, 0.2))
	var seat_cols = [Color(0.7, 0.2, 0.15), Color(0.6, 0.18, 0.14)]
	for row in 2:
		for col in 3:
			var x = -3.5 + col * 3.5
			var d = 3.4 + row * 3.6
			# ızgaralı masa: masa + ortada ızgara + kızgın kömür parıltısı + duman
			bx(x, 0.72, d, 1.6, 0.08, 1.2, Color(0.35, 0.22, 0.12), true)
			cy(x, 0.78, d, 0.5, 0.06, Color(0.2, 0.2, 0.22), 12)
			gl("cyl", x, 0.8, d, Vector3(0.42, 0.02, 0.42), Color(1.0, 0.45, 0.15))
			for q in 4:
				bx(x - 0.15 + q * 0.1, 0.83, d, 0.06, 0.02, 0.18, Color(0.55, 0.25, 0.2))
			for sx in [-1.0, 1.0]:
				bench(x, d + sx * 0.95, 1.6)
			_smoke(x, 0.9, d)
			var c1 := rng.randf() < 0.7
			var c2 := rng.randf() < 0.5
			if row == 1 and col == 2 and pair_seats.is_empty():   # son masa: hiç boş masa kalmadıysa boş kalır (arkadaş oyuncuyla odanın ortasına / banka gömülüyordu)
				c1 = false
				c2 = false
			if c1:
				person("customer", x - 0.4, d - 0.95, 0.0, "", [], {"eat_mode": true})
			if c2:
				person("customer", x + 0.4, d + 0.95, 180.0, "", [], {"eat_mode": true})
			if not c1 and not c2:   # boş masa: karşılıklı iki bank (arkadaşla yemek)
				pair_seats.append({"a": L(x - 0.3, 0.05, d - 0.95), "fa": PI, "b": L(x + 0.3, 0.05, d + 0.95), "fb": 0.0})
	# mutfak tezgâhı + davul fenerler
	counter(0, D - 1.0, 6.0, Color(0.4, 0.26, 0.15))
	for k in 4:
		paper_lantern(-4.5 + k * 3.0, H - 0.7, 1.6, Color(1.0, 0.55, 0.35))
	lamp(0, H - 0.6, 4.0, Color(1.0, 0.7, 0.45), 1.4, 11.0)
	lamp(0, H - 0.6, 9.0, Color(1.0, 0.7, 0.45), 1.2, 11.0)
	person("keeper", 0, D - 0.4, 0.0, "Garson", ["Yakiniku seti hazır! Taze sığır eti!", "Bir porsiyon daha mı?", "Akimichi'ler gelince et yetmiyor!"])
	act(0, D - 1.9, 2.4, "bbq", "[F] Barbekü (Yakiniku) ye — 80 Ryō")


func _smoke(x: float, y: float, d: float) -> void:
	var p = GPUParticles3D.new()
	p.amount = 10
	p.lifetime = 2.2
	var pm = ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, 0.15, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var grad = Gradient.new()
	grad.set_color(0, Color(0.85, 0.85, 0.85, 0.35))
	grad.set_color(1, Color(0.9, 0.9, 0.9, 0.0))
	var gt = GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q = QuadMesh.new()
	q.size = Vector2(0.4, 0.4)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	room.add_child(p)
	p.global_position = L(x, y, d)


## Kapının köyü (oda köye özel mi: Kusa). Köy dükkân kapılarında "vid" olmayabilir: kapının konumundan
func _door_vid() -> String:
	var v := String(door.get("vid", ""))
	if v != "":
		return v
	var dp = door.get("out", door.get("pos", null))
	if dp is Vector3:
		return String(LazyFx.g("VillageFall").vid_at(dp, 1.1))
	return ""


## Kurutulmuş ot demeti (tavandan sarkar): ip + bağ + aşağı sarkan ince saplar (top değil)
func herb_bundle(x: float, y: float, d: float, col: Color) -> void:
	bx(x, y + 0.2, d, 0.015, 0.4, 0.015, Color(0.3, 0.25, 0.2))
	bx(x, y - 0.02, d, 0.09, 0.05, 0.09, Color(0.55, 0.45, 0.3))
	for q in 7:
		var ox := rng.randf_range(-0.07, 0.07)
		var oz := rng.randf_range(-0.07, 0.07)
		var ln := rng.randf_range(0.25, 0.42)
		bx(x + ox, y - 0.05 - ln * 0.5, d + oz, 0.025, ln, 0.025, col.darkened(rng.randf() * 0.2), false, Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12)))
		sp(x + ox * 1.3, y - 0.1 - ln, d + oz * 1.3, Vector3(0.06, 0.07, 0.06), col.lightened(0.05))


## Kusa ev duvarı: dikey eski tahtalar (ton farkı + koyu derz), küçük kafesli pencere (ref ep 431)
func _kusa_planks(W: float, D: float, H: float) -> void:
	var base := Color(0.4, 0.4, 0.32)
	for side in [-1.0, 1.0]:
		var k := 0.4
		while k < D:
			bx(side * (W * 0.5 - 0.03), H * 0.5, k, 0.03, H, 0.04, base.darkened(0.35))
			k += rng.randf_range(0.28, 0.4)
	var x := -W * 0.5 + 0.3
	while x < W * 0.5:
		bx(x, H * 0.5, D - 0.03, 0.04, H, 0.03, base.darkened(0.35))
		x += rng.randf_range(0.28, 0.4)
	for k in int(D / 0.35):   # zemin tahta derzleri
		bx(0, 0.012, 0.2 + k * 0.35, W, 0.01, 0.02, Color(0.22, 0.2, 0.15))
	# küçük kafesli pencere (arka duvar): buzlu ışık + 3x3 çıta
	gl("box", -W * 0.25, 1.8, D - 0.05, Vector3(1.1, 0.9, 0.02), Color(0.82, 0.86, 0.8))
	for q in 4:
		bx(-W * 0.25 - 0.55 + q * 0.367, 1.8, D - 0.08, 0.05, 0.95, 0.04, Color(0.25, 0.22, 0.17))
		bx(-W * 0.25, 1.35 + q * 0.3, D - 0.08, 1.15, 0.05, 0.04, Color(0.25, 0.22, 0.17))
	# kirişler (koyu, eski)
	for k in int(D / 1.8) + 1:
		bx(0, H - 0.1, 0.4 + k * 1.8, W, 0.18, 0.16, Color(0.28, 0.24, 0.18))


## KUSA ÇAY EVİ (kaynakta iç mekân yok; kusa-card dili: yıpranmış beton alt duvar + ahşap üst, bambu bölmeler, Çimen Ülkesi'nin
## şifalı otları / yeşil çayı): tezgâhta çaydanlıklar ve matcha kâseleri, tavandan kurutulmuş ot demetleri, bambu oturma bölmeleri,
## yeşil noren, duvarda 草 armalı çay levhası, buzlu pencereler.
func _kusa_teahouse() -> void:
	var W := 12.0
	var D := 11.0
	var H := 3.4
	var con := Color(0.62, 0.6, 0.53)
	var wood := Color(0.42, 0.3, 0.2)
	var bamboo := Color(0.62, 0.66, 0.38)
	var grn := Color(0.3, 0.46, 0.26)
	plain_shell = true
	shell(W, D, H, Color(0.78, 0.72, 0.58), Color(0.42, 0.32, 0.22), false)
	for side in [-1.0, 1.0]:   # alt duvar beton (lekeli), üstü ahşap pervaz
		bx(side * (W * 0.5 - 0.05), 0.65, D * 0.5, 0.06, 1.3, D, con)
		bx(side * (W * 0.5 - 0.07), 1.33, D * 0.5, 0.08, 0.1, D, wood)
		for k in 3:
			bx(side * (W * 0.5 - 0.09), 0.5, 2.0 + k * 3.5, 0.02, rng.randf_range(0.4, 0.8), rng.randf_range(0.6, 1.2), con.darkened(0.2))
	bx(0, 0.65, D - 0.05, W, 1.3, 0.06, con)
	for k in int(W / 0.5) + 1:   # bambu tavan çıtaları
		bx(-W * 0.5 + k * 0.5, H - 0.08, D * 0.5, 0.1, 0.08, D, bamboo.darkened(0.15))
	# tezgâh + çaydanlıklar + matcha kâseleri + bambu çırpıcılar
	counter(0, D - 1.8, 5.0, wood)
	for k in 3:
		cy(-1.6 + k * 1.6, 1.22, D - 1.8, 0.36, 0.3, Color(0.25, 0.25, 0.27), 12)
		cy(-1.6 + k * 1.6, 1.42, D - 1.8, 0.12, 0.08, Color(0.25, 0.25, 0.27), 8)
	for k in 6:
		cy(-2.2 + k * 0.85, 1.1, D - 1.45, 0.2, 0.1, Color(0.45, 0.55, 0.36) if k % 2 else Color(0.82, 0.78, 0.68), 10)
	shelf(0, D - 0.3, 6.0, 2.0, 0.0, [Color(0.36, 0.5, 0.3), Color(0.62, 0.52, 0.36), Color(0.8, 0.78, 0.7), Color(0.28, 0.4, 0.26)])
	# tavandan kurutulmuş ot demetleri
	for k in 9:
		var x := -4.0 + k * 1.0
		herb_bundle(x, H - 0.6, 3.0, Color(0.42, 0.5, 0.28))
	# bambu bölmeli oturma yerleri (sol): alçak masa + minder; (sağ) bank + arkadaş oturağı
	for k in 3:
		var d := 2.2 + k * 2.3
		low_table(-3.6, d, 1.3, 0.8)
		cushion(-4.6, d, grn.darkened(0.1))
		cushion(-2.6, d, grn.darkened(0.1))
		# bambu paravan (masalar arası): sık dikey kamışlar + üst / alt kiriş
		for q in 22:
			cy(-5.4 + q * 0.15, 0.7, d + 1.15, 0.06, 1.4, bamboo.darkened(0.08 * (q % 3)), 6)
		for yy in [0.12, 1.38]:
			bx(-3.8, yy, d + 1.15, 3.3, 0.06, 0.08, bamboo.darkened(0.25))
		bench(3.6, d, 1.9)
		if rng.randf() < 0.55 and (k < 2 or not pair_seats.is_empty()):   # son bank: hiç boş bank kalmadıysa boş kalır
			person("customer", 3.6, d - 0.35, 0.0, "", [], {"eat_mode": true})
		else:
			pair_seats.append({"a": L(3.2, 0.05, d - 0.35), "fa": PI, "b": L(4.0, 0.05, d - 0.35), "fb": PI})
	# yeşil noren (kapı) + 草 armalı çay levhası + buzlu pencereler
	for k in 3:
		bx(-0.6 + k * 0.6, 2.05, 0.18, 0.56, 0.7, 0.03, grn)
	_kj("茶", Vector3(-0.6, 2.05, 0.2), 0.3, Color(0.95, 0.93, 0.86))
	bx(3.0, 2.3, D - 0.08, 1.6, 0.7, 0.05, wood.darkened(0.2))
	_kj("草茶", Vector3(3.0, 2.3, D - 0.12), 0.4, Color(0.92, 0.88, 0.72))
	for side in [-1.0, 1.0]:
		gl("box", side * (W * 0.5 - 0.08), 2.1, 6.0, Vector3(0.02, 1.0, 2.4), Color(0.9, 0.9, 0.82))
		for q in 5:
			bx(side * (W * 0.5 - 0.1), 2.1, 4.8 + q * 0.6, 0.04, 1.0, 0.04, wood)
	plant(W * 0.5 - 0.5, D - 0.5)
	plant(-W * 0.5 + 0.5, D - 0.5)
	paper_lantern(-3.6, H - 0.7, 4.5, Color(1.0, 0.82, 0.55))
	paper_lantern(3.6, H - 0.7, 4.5, Color(1.0, 0.82, 0.55))
	lamp(0, H - 0.5, 4.5, Color(1.0, 0.84, 0.62), 1.4, 11.0)
	person("keeper", 0, D - 1.0, 0.0, "Çay Evi Sahibi", ["Çimen Ülkesi'nin otlarıyla demlenmiş yeşil çay; başka yerde bulamazsın.", "Yolcular buradan geçer, haberler buradan yayılır.", "Otur biraz, kulağın açık olsun."])
	act(0, D - 2.7, 2.2, "teahouse", "[F] Ot çayı ve tatlı (20 Ryō)")


## BÜYÜK KÖYLERİN ÇAY EVİ / LOKANTASI VE HANI (2026-12-02): kanonda bu köylerin dükkân içi yok (Narutopedia yalnız dış görünüş) →
## her köyün kaynaklı mimarisinden (kerpiç kubbe / ıslak tahta liman / beyaz sıva kule / kaya oyma) ve yaşamından ayrı düzen.
func _big_teahouse(vid: String) -> void:
	_room_theme = {}
	match vid:
		"suna": _suna_teahouse()
		"kiri": _kiri_teahouse()
		"kumo": _kumo_teahouse()
		_: _iwa_teahouse()


func _big_inn(vid: String) -> void:
	_room_theme = {}
	match vid:
		"suna": _suna_inn()
		"kiri": _kiri_inn()
		"kumo": _kumo_inn()
		_: _iwa_inn()


## SUNA ÇAY SALONU: çöl evi — kalın kerpiç, yerde kilimler ve minderler (sandalye yok), bakır tepsili alçak yuvarlak sofralar,
## tavanda güneşi kesen gergin bezler, tezgâhta kömür mangalında bakır çaydanlık, su testileri, rüzgâr bacası yarığından ışık.
func _suna_teahouse() -> void:
	var W := 12.0
	var D := 11.0
	var H := 3.6
	var mud := Color(0.8, 0.66, 0.48)
	var dark := Color(0.62, 0.48, 0.34)
	var copper := Color(0.72, 0.42, 0.24)
	plain_shell = true
	shell(W, D, H, mud, Color(0.66, 0.54, 0.38), false)
	for side in [-1.0, 1.0]:   # kerpiç duvarın kalın yuvarlak köşeleri + duvar dibi oturma sekisi + lombarlar
		cy(side * (W * 0.5 - 0.25), H * 0.5, 0.3, 0.7, H, dark, 10)
		cy(side * (W * 0.5 - 0.25), H * 0.5, D - 0.3, 0.7, H, dark, 10)
		bx(side * (W * 0.5 - 0.45), 0.22, D * 0.5, 0.9, 0.44, D - 1.6, dark, true)
		for k in 4:
			bx(side * (W * 0.5 - 0.45), 0.47, 2.0 + k * 2.3, 0.8, 0.08, 0.8, [Color(0.62, 0.22, 0.16), Color(0.82, 0.6, 0.24), Color(0.3, 0.36, 0.5)][k % 3])
		for k in 3:
			cy(side * (W * 0.5 - 0.02), 2.4, 2.4 + k * 3.0, 0.9, 0.18, dark.darkened(0.15), 16, Vector3(0, 0, 90))
			gl("cyl", side * (W * 0.5 - 0.1), 2.4, 2.4 + k * 3.0, Vector3(0.66, 0.03, 0.66), Color(1.0, 0.9, 0.66), Vector3(0, 0, 90))
	# tavanda gergin gölge bezleri (ortası sarkık: üç parça)
	for k in 3:
		var dd := 2.0 + k * 3.2
		for q in 3:
			bx(-W * 0.33 + q * W * 0.33, H - 0.35 + [0.0, -0.18, 0.0][q], dd, W * 0.36, 0.02, 2.4, [Color(0.86, 0.78, 0.6), Color(0.72, 0.36, 0.22), Color(0.86, 0.78, 0.6)][k % 3], false, Vector3(0, 0, [8.0, 0.0, -8.0][q]))
	gl("box", 0, H - 0.05, D * 0.5, Vector3(3.0, 0.05, 0.4), Color(1.0, 0.95, 0.8))   # rüzgâr bacası yarığı
	# kilimler + bakır tepsili alçak yuvarlak sofralar + minderler
	for t in [[-2.4, 3.0], [2.4, 3.0], [-2.4, 6.6], [2.4, 6.6]]:
		bx(t[0], 0.012, t[1], 3.0, 0.02, 2.4, [Color(0.6, 0.2, 0.15), Color(0.32, 0.3, 0.46)][int(t[1]) % 2])
		for q in 4:
			bx(t[0], 0.026, t[1] - 0.9 + q * 0.6, 2.9, 0.008, 0.1, Color(0.9, 0.76, 0.4))
		cy(t[0], 0.12, t[1], 0.3, 0.24, dark.darkened(0.2), 8)
		cy(t[0], 0.26, t[1], 1.1, 0.04, copper, 18)
		for q in 3:
			cy(t[0] - 0.25 + q * 0.25, 0.32, t[1] + 0.2, 0.07, 0.1, Color(0.86, 0.6, 0.3), 8)
		cy(t[0] + 0.2, 0.3, t[1] - 0.25, 0.28, 0.04, Color(0.9, 0.86, 0.76), 12)
		for q in 5:   # hurma
			sp(t[0] + 0.12 + (q % 3) * 0.08, 0.33, t[1] - 0.25 + (q / 3) * 0.08, Vector3(0.06, 0.04, 0.04), Color(0.38, 0.2, 0.1))
		for a in 4:
			var ang := TAU * a / 4.0 + PI * 0.25
			cushion(t[0] + cos(ang) * 0.95, t[1] + sin(ang) * 0.95, [Color(0.7, 0.3, 0.18), Color(0.82, 0.62, 0.3)][a % 2])
	person("sitter", -3.3, 3.0, 90.0, "Kervan Tüccarı", ["Rüzgâr Ülkesi'nin baharatını getirdim; çölü üç günde geçtik.", "Burada çay acı içilir, tatlıyı hurma verir."], {"floor_sit": true})
	person("sitter", 1.5, 6.6, -90.0, "Suna Ninjası", ["Kum fırtınası dinince göreve çıkacağız.", "Gölgede bir bardak çay, en iyi dinlenme."], {"floor_sit": true})
	pair_seats.append({"a": L(2.4, 0.05, 2.1), "fa": 0.0, "b": L(2.4, 0.05, 3.9), "fb": PI})
	# tezgâh: kerpiç bank + kömür mangalı + bakır çaydanlık + bardaklar
	bx(0, 0.5, D - 1.4, 5.0, 1.0, 0.8, dark, true)
	bx(0, 1.02, D - 1.4, 5.2, 0.06, 0.9, Color(0.5, 0.36, 0.24))
	bx(-1.6, 1.12, D - 1.4, 0.8, 0.14, 0.6, Color(0.22, 0.2, 0.2))
	for q in 6:
		sp(-1.85 + (q % 3) * 0.25, 1.2, D - 1.5 + (q / 3) * 0.2, Vector3(0.12, 0.06, 0.12), Color(0.95, 0.4, 0.12))
	gl("box", -1.6, 1.21, D - 1.4, Vector3(0.6, 0.02, 0.4), Color(1.0, 0.5, 0.15))
	cy(-1.6, 1.36, D - 1.4, 0.34, 0.3, copper, 12)
	cy(-1.42, 1.44, D - 1.4, 0.05, 0.18, copper, 6, Vector3(0, 0, -50))
	for q in 5:
		cy(0.4 + q * 0.4, 1.12, D - 1.3, 0.08, 0.12, Color(0.86, 0.6, 0.3), 8)
	for k in 4:   # büyük toprak su testileri
		cy(-W * 0.5 + 1.6 + k * 0.7, 0.45, D - 0.45, 0.6, 0.9, Color(0.7, 0.44, 0.28), 12)
		sp(-W * 0.5 + 1.6 + k * 0.7, 0.92, D - 0.45, Vector3(0.36, 0.2, 0.36), Color(0.66, 0.4, 0.26))
	bx(2.6, 2.4, D - 0.08, 2.0, 0.7, 0.05, Color(0.5, 0.3, 0.2))
	_kj("砂茶", Vector3(2.6, 2.4, D - 0.12), 0.4, Color(0.96, 0.86, 0.6))
	lamp(0, H - 0.7, 3.5, Color(1.0, 0.82, 0.55), 1.3, 11.0)
	lamp(0, H - 0.7, 7.5, Color(1.0, 0.78, 0.5), 1.1, 10.0, false)
	person("keeper", 0, D - 0.9, 0.0, "Çay Ustası", ["Kumda demlenen çay: acı, sıcak, susuzluğu keser.", "Dışarısı fırın gibi; içeride gölge bedava, çay 20 Ryō.", "Kervanlar ne zaman gelir, kim gelir: hepsini bu salonda duyarsın."])
	act(0, D - 2.5, 2.2, "teahouse", "[F] Çöl çayı ve hurma (20 Ryō)")


## KIRİ LİMAN LOKANTASI: ıslak koyu tahta, uzun L tezgâh + tabureler (usta tezgâh arkasında), buz üstünde balık dizisi, canlı balık
## teknesi, tavanda ağ ve cam şamandıralar, yuvarlak lombarlardan sisli deniz ışığı, mavi fenerler.
func _kiri_teahouse() -> void:
	var W := 12.0
	var D := 10.0
	var H := 3.3
	var plank := Color(0.34, 0.36, 0.38)
	var wood := Color(0.4, 0.32, 0.26)
	plain_shell = true
	shell(W, D, H, Color(0.6, 0.66, 0.7), Color(0.26, 0.3, 0.33), false)
	for side in [-1.0, 1.0]:
		var yy := 0.3
		while yy < H:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.04, 0.05, D, plank.darkened(0.2))
			yy += 0.32
		for k in 3:
			cy(side * (W * 0.5 - 0.02), 2.0, 2.0 + k * 3.0, 0.8, 0.14, Color(0.5, 0.42, 0.3), 16, Vector3(0, 0, 90))
			gl("cyl", side * (W * 0.5 - 0.08), 2.0, 2.0 + k * 3.0, Vector3(0.6, 0.03, 0.6), Color(0.78, 0.86, 0.9), Vector3(0, 0, 90))
	var cd := D - 2.2
	bx(-0.6, 0.5, cd, 8.0, 1.0, 0.7, wood, true)
	bx(-0.6, 1.03, cd, 8.2, 0.06, 0.85, wood.lightened(0.15))
	bx(3.4, 0.5, cd - 2.4, 0.7, 1.0, 4.2, wood, true)
	bx(3.4, 1.03, cd - 2.4, 0.85, 0.06, 4.4, wood.lightened(0.15))
	bx(-0.6, 1.12, cd + 0.15, 5.0, 0.1, 0.4, Color(0.86, 0.92, 0.96))   # buz yatağı
	for k in 9:
		var x := -2.8 + k * 0.55
		sp(x, 1.22, cd + 0.15, Vector3(0.4, 0.08, 0.12), [Color(0.6, 0.65, 0.72), Color(0.86, 0.5, 0.42), Color(0.5, 0.56, 0.6)][k % 3])
		bx(x - 0.22, 1.22, cd + 0.15, 0.08, 0.1, 0.12, Color(0.4, 0.45, 0.5))
	gl("box", -0.6, 1.4, cd - 0.05, Vector3(5.0, 0.4, 0.02), Color(0.8, 0.9, 0.95))
	for k in 7:
		stool(-3.8 + k * 1.0, cd - 0.85, Color(0.3, 0.38, 0.46))
	for k in 3:
		stool(2.55, cd - 1.2 - k * 1.2, Color(0.3, 0.38, 0.46))
	for k in [1, 4]:
		person("customer", -3.8 + k * 1.0, cd - 0.85, 0.0, "", [], {"eat_mode": true})
	pair_seats.append({"a": L(-1.8, 0.05, cd - 0.85), "fa": PI, "b": L(-0.8, 0.05, cd - 0.85), "fb": PI})
	# canlı balık teknesi + kasalar
	bx(-W * 0.5 + 1.6, 0.4, 2.6, 2.2, 0.8, 1.4, wood.darkened(0.2), true)
	gl("box", -W * 0.5 + 1.6, 0.81, 2.6, Vector3(2.0, 0.02, 1.2), Color(0.3, 0.55, 0.72))
	for k in 3:
		sp(-W * 0.5 + 1.1 + k * 0.5, 0.75, 2.5 + k * 0.15, Vector3(0.3, 0.07, 0.09), Color(0.45, 0.5, 0.56))
	for k in 3:
		bx(-W * 0.5 + 1.0 + k * 0.7, 0.2, 5.2, 0.6, 0.4, 0.45, wood.lightened(0.05))
	# tavanda balık ağı + cam şamandıralar
	bx(0, H - 0.25, D * 0.45, W * 0.7, 0.01, 3.0, Color(0.32, 0.34, 0.3))
	for q in 8:
		bx(-W * 0.35 + q * W * 0.1, H - 0.27, D * 0.45, 0.02, 0.02, 3.0, Color(0.22, 0.24, 0.2))
	for q in 5:
		sp(-3.0 + q * 1.5, H - 0.45, D * 0.45 + (q % 2) * 0.8, Vector3(0.26, 0.26, 0.26), [Color(0.4, 0.7, 0.6), Color(0.35, 0.55, 0.8)][q % 2])
	for k in 6:   # menü tahtaları
		bx(-3.0 + k * 0.8, 2.3, D - 0.08, 0.6, 0.9, 0.04, Color(0.86, 0.82, 0.7))
	bx(2.8, 2.5, D - 0.08, 1.4, 0.6, 0.05, Color(0.2, 0.28, 0.36))
	_kj("霧", Vector3(2.8, 2.5, D - 0.12), 0.4, Color(0.8, 0.9, 1.0))
	for k in 3:
		paper_lantern(-3.0 + k * 3.0, H - 0.7, 3.5, Color(0.6, 0.78, 1.0))
	lamp(0, H - 0.5, 4.0, Color(0.85, 0.92, 1.0), 1.2, 11.0)
	lamp(-1.0, H - 0.6, cd, Color(1.0, 0.85, 0.65), 1.0, 7.0, false)
	person("keeper", -0.6, D - 1.4, 0.0, "Balık Ustası", ["Sabah ağdan çıktı, akşam tabağında.", "Sis kalkmadan tekneler dönmez; bugün taze.", "Kılıç ustaları da buraya gelir, tezgâhın ucuna otururlar."])
	act(-0.6, cd - 1.6, 2.2, "teahouse", "[F] Taze balık ve çay (20 Ryō)")


## KUMO BULUT SALONU: beyaz sıva, iki kademeli zemin (arka kademe yükseltilmiş, basamaklı, demir korkuluk), arka duvar boydan boya
## bulut manzaralı geniş cam, yuvarlak taş masalar + tabureler, köşede sıcak taş ısıtıcı, mavi bant.
func _kumo_teahouse() -> void:
	var W := 12.0
	var D := 12.0
	var H := 3.8
	var white := Color(0.92, 0.92, 0.9)
	var stone := Color(0.56, 0.57, 0.6)
	var blue := Color(0.25, 0.45, 0.7)
	plain_shell = true
	shell(W, D, H, white, Color(0.58, 0.6, 0.64), false)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.04), 2.7, D * 0.5, 0.05, 0.16, D, blue)
		bx(side * (W * 0.5 - 0.04), 0.3, D * 0.5, 0.05, 0.6, D, stone)
	var TZ := 7.0   # arka kademe (d 7..12, 0.5 m)
	bx(0, 0.25, (TZ + D) * 0.5, W, 0.5, D - TZ, stone.darkened(0.1), true)
	bx(0, 0.51, (TZ + D) * 0.5, W, 0.02, D - TZ, Color(0.5, 0.52, 0.56))
	for k in 2:   # orta basamaklar
		bx(0, 0.125 + k * 0.125, TZ - 0.5 + k * 0.25 + 0.125, 2.4, 0.25 + k * 0.25, 0.25, stone, true)
	for sx in [-1.0, 1.0]:   # kademe kenarı demir korkuluk (basamak boşluğu hariç)
		bx(sx * 3.6, 1.5, TZ, 4.8, 0.05, 0.05, Color(0.25, 0.27, 0.3))
		for q in 6:
			bx(sx * (1.4 + q * 0.9), 1.0, TZ, 0.04, 1.0, 0.04, Color(0.25, 0.27, 0.3))
	gl("box", 0, 2.3, D - 0.06, Vector3(W - 1.0, 2.4, 0.03), Color(0.86, 0.92, 1.0))
	for k in 6:
		bx(-W * 0.5 + 0.5 + k * (W - 1.0) / 5.0, 2.3, D - 0.1, 0.16, 2.5, 0.08, Color(0.2, 0.22, 0.26))
	for yq in [1.08, 3.52]:
		bx(0, yq, D - 0.1, W - 0.8, 0.14, 0.08, Color(0.2, 0.22, 0.26))
	for q in 7:   # camın ardında bulut kümeleri
		sp(-4.5 + q * 1.5, 1.6 + (q % 3) * 0.3, D + 1.5, Vector3(1.6, 0.6, 0.5), Color(1.0, 1.0, 1.0))
	for t in [[-3.5, 2.6, 0.0], [0.0, 3.8, 0.0], [3.5, 2.6, 0.0], [-3.5, 9.5, 0.5], [0.0, 10.2, 0.5], [3.5, 9.5, 0.5]]:
		var ty: float = t[2]
		cy(t[0], ty + 0.36, t[1], 0.4, 0.72, stone.darkened(0.15), 8)
		cy(t[0], ty + 0.75, t[1], 1.2, 0.08, stone.lightened(0.1), 16)
		cy(t[0] + 0.15, ty + 0.84, t[1], 0.12, 0.1, Color(0.9, 0.9, 0.88), 8)
		for a in 3:
			var ang := TAU * a / 3.0
			cy(t[0] + cos(ang) * 0.9, ty + 0.22, t[1] + sin(ang) * 0.9, 0.42, 0.44, stone, 8)
	person("customer", -2.6, 2.6, 0.0, "", [], {"eat_mode": true})
	person("sitter", 3.05, 10.28, 180.0, "Kumo Ninjası", ["Buradan bulutların üstü görünür; ilk kez gelen hep cama yapışır.", "Sabah antrenmanından sonra burada sıcak süt içilir."], {"y": 0.5})
	pair_seats.append({"a": L(0.9, 0.05, 3.8), "fa": -PI * 0.5, "b": L(-0.9, 0.05, 3.8), "fb": PI * 0.5})
	# sağ duvar tezgâh + sol köşede sıcak taş ısıtıcı
	bx(W * 0.5 - 0.7, 0.5, 3.8, 1.0, 1.0, 4.0, stone.darkened(0.15), true)
	bx(W * 0.5 - 0.7, 1.03, 3.8, 1.1, 0.06, 4.2, Color(0.3, 0.32, 0.36))
	for q in 4:
		cy(W * 0.5 - 0.7, 1.12, 2.4 + q * 0.9, 0.18, 0.12, Color(0.92, 0.92, 0.9), 10)
	cy(-W * 0.5 + 1.0, 0.5, 5.2, 1.0, 1.0, Color(0.3, 0.3, 0.32), 10)
	for q in 7:
		sp(-W * 0.5 + 0.8 + (q % 3) * 0.2, 1.05, 5.0 + (q / 3) * 0.2, Vector3(0.22, 0.14, 0.2), Color(0.36, 0.36, 0.38))
	gl("cyl", -W * 0.5 + 1.0, 0.98, 5.2, Vector3(0.8, 0.02, 0.8), Color(1.0, 0.5, 0.2))
	bx(-2.0, 3.0, 1.2, 1.0, 1.0, 0.05, Color(0.12, 0.12, 0.14))   # tavandan asılı yıldırım levhası (kapıdan görünür)
	bx(-2.0, 3.6, 1.2, 0.03, 0.3, 0.03, Color(0.3, 0.3, 0.3))
	_kj("雷", Vector3(-2.0, 3.0, 1.15), 0.6, Color(0.95, 0.85, 0.3))
	lamp(0, H - 0.5, 4.0, Color(0.95, 0.97, 1.0), 1.3, 12.0)
	lamp(0, H - 0.5, 9.5, Color(1.0, 0.92, 0.8), 1.1, 10.0, false)
	person("keeper", W * 0.5 - 0.3, 3.8, -90.0, "Salon Sahibi", ["Dağ havası acıktırır! Sıcak süt, et çorbası, çay: ne istersen.", "Üst kademede cam kenarı boşsa kap, manzara bedava.", "Bulutların üstündeki tek çay salonu burası."])
	act(W * 0.5 - 1.9, 3.8, 2.2, "teahouse", "[F] Sıcak süt ve çorba (20 Ryō)")


## IWA KAYA MEYHANESİ: düzensiz kaya duvarlar, tavandan sarkıtlar, ortada taş ocak üstünde üç ayaklı demirde asılı kazan, taş levha
## masalar + kütük tabureler, kalın ahşap tavan kirişleri, duvar oyuklarında yağ kandilleri.
func _iwa_teahouse() -> void:
	var W := 12.0
	var D := 11.0
	var H := 3.4
	var rock := Color(0.52, 0.44, 0.36)
	var beam := Color(0.36, 0.25, 0.17)
	plain_shell = true
	shell(W, D, H, rock, Color(0.4, 0.34, 0.28), false)
	for side in [-1.0, 1.0]:
		for k in 9:   # düzensiz kaya çıkıntıları
			var hh := rng.randf_range(0.8, H)
			bx(side * (W * 0.5 - 0.2 - rng.randf() * 0.15), hh * 0.5, 0.6 + k * 1.25, rng.randf_range(0.3, 0.6), hh, rng.randf_range(0.9, 1.4), rock.darkened(rng.randf_range(0.05, 0.25)), false, Vector3(0, rng.randf_range(-12, 12), rng.randf_range(-4, 4)))
		for k in 3:   # duvar oyuğunda yağ kandili
			var dd2 := 2.0 + k * 3.3
			bx(side * (W * 0.5 - 0.45), 1.7, dd2, 0.3, 0.5, 0.6, Color(0.2, 0.17, 0.14))
			cy(side * (W * 0.5 - 0.45), 1.5, dd2, 0.16, 0.08, Color(0.55, 0.4, 0.22), 8)
			gl("sphere", side * (W * 0.5 - 0.45), 1.6, dd2, Vector3(0.08, 0.12, 0.08), Color(1.0, 0.7, 0.3))
	for k in 4:
		bx(0, H - 0.2, 1.5 + k * 2.8, W, 0.3, 0.3, beam)
	for q in 12:   # sarkıtlar
		var l := rng.randf_range(0.2, 0.55)
		bx(rng.randf_range(-W * 0.4, W * 0.4), H - l * 0.5, rng.randf_range(1.5, D - 1.0), 0.14, l, 0.14, rock.darkened(0.1), false, Vector3(rng.randf_range(-6, 6), rng.randf_range(0, 90), 0))
	# ortada taş ocak + üç ayaklı demirde asılı kazan
	cy(0, 0.2, 5.0, 1.8, 0.4, rock.darkened(0.25), 10, Vector3.ZERO)
	for q in 8:
		var a := TAU * q / 8.0
		sp(cos(a) * 0.85, 0.42, 5.0 + sin(a) * 0.85, Vector3(0.34, 0.24, 0.3), rock.darkened(0.15))
	for q in 5:
		bx(rng.randf_range(-0.3, 0.3), 0.45, 5.0 + rng.randf_range(-0.3, 0.3), 0.5, 0.08, 0.08, Color(0.3, 0.2, 0.12), false, Vector3(0, q * 36.0, 0))
	gl("sphere", 0, 0.55, 5.0, Vector3(0.6, 0.3, 0.6), Color(1.0, 0.55, 0.2))
	for q in 3:
		var a := TAU * q / 3.0
		bx(cos(a) * 0.55, 1.05, 5.0 + sin(a) * 0.55, 0.05, 1.3, 0.05, Color(0.2, 0.2, 0.22), false, Vector3(sin(a) * 18.0, 0, -cos(a) * 18.0))
	sp(0, 1.0, 5.0, Vector3(0.55, 0.45, 0.55), Color(0.18, 0.18, 0.2))
	solid(0, 0.4, 5.0, 2.0, 0.8, 2.0)   # ocak çarpışması (içinden geçilmesin)
	# taş levha masalar + kütük tabureler
	for t in [[-3.6, 2.6], [3.6, 2.6], [-3.6, 7.4], [3.6, 7.4]]:
		for sx in [-0.7, 0.7]:
			bx(t[0] + sx, 0.35, t[1], 0.35, 0.7, 0.6, rock.darkened(0.2), true)
		bx(t[0], 0.75, t[1], 2.2, 0.12, 1.0, rock.lightened(0.08), true)
		for q in 2:
			cy(t[0] - 0.4 + q * 0.8, 0.86, t[1], 0.14, 0.12, Color(0.6, 0.5, 0.38), 8)
		for sx in [-0.6, 0.6]:
			for sz in [-0.8, 0.8]:
				cy(t[0] + sx, 0.22, t[1] + sz, 0.45, 0.44, beam.lightened(0.1), 10)
	person("customer", -3.0, 1.8, 0.0, "", [], {"eat_mode": true})
	person("sitter", 4.2, 8.2, 180.0, "Madenci", ["Kayayı delmekten kollarım koptu; bir kâse çorba, bir kupa sıcak çay.", "Iwa'da laf az, iş çok."])
	pair_seats.append({"a": L(-4.2, 0.05, 6.6), "fa": 0.0, "b": L(-3.0, 0.05, 6.6), "fb": 0.0})
	# arka: kaya tezgâh + raflarda kupalar
	bx(0, 0.5, D - 1.3, 5.0, 1.0, 0.8, rock.darkened(0.15), true)
	bx(0, 1.03, D - 1.3, 5.2, 0.08, 0.95, beam)
	shelf(0, D - 0.3, 5.0, 2.2, 0.0, [Color(0.6, 0.5, 0.38), Color(0.45, 0.36, 0.28), Color(0.7, 0.62, 0.5)])
	bx(3.6, 2.6, D - 0.1, 1.2, 0.6, 0.05, Color(0.6, 0.24, 0.16))
	_kj("岩", Vector3(3.6, 2.6, D - 0.14), 0.4, Color(0.95, 0.88, 0.75))
	lamp(0, 1.4, 5.0, Color(1.0, 0.6, 0.3), 1.6, 9.0)
	lamp(0, H - 0.6, D - 2.0, Color(1.0, 0.78, 0.5), 1.0, 8.0, false)
	person("keeper", 0, D - 0.9, 0.0, "Meyhaneci", ["Kazanda dağ keçisi çorbası kaynıyor; taşlı yolu tırmanan herkes buraya düşer.", "Kaya gibi sağlam olacaksın, kaya gibi doyacaksın.", "Kuleden kemik suyu siparişi geldiği olur; Tsuchikage'lerin sırtı hep ağrır."])
	act(0, D - 2.4, 2.2, "teahouse", "[F] Kazan çorbası ve çay (20 Ryō)")


## SUNA HANI (kervansaray): ortada üstü açık avlu (kum, kuyu, hurma ağacı, gökyüzü ışığı), revak sütunları, iki yanda kemerli perdeli
## odalar (kerpiç yatak sekisi + kilim), girişte kervan kayıt tezgâhı, eğer yığını, harita.
func _suna_inn() -> void:
	var W := 16.0
	var D := 15.0
	var H := 3.6
	var mud := Color(0.8, 0.66, 0.48)
	var dark := Color(0.62, 0.48, 0.34)
	plain_shell = true
	shell(W, D, H, mud, Color(0.66, 0.54, 0.38), false)
	bx(0, 0.01, 8.5, 5.6, 0.02, 6.0, Color(0.86, 0.74, 0.52))   # avlu kumu
	cy(0, 0.4, 8.0, 1.3, 0.8, dark, 14)
	solid(0, 0.4, 8.0, 1.3, 0.8, 1.3)
	gl("cyl", 0, 0.81, 8.0, Vector3(1.0, 0.02, 1.0), Color(0.3, 0.5, 0.62))
	for sx in [-0.6, 0.6]:
		bx(sx, 1.4, 8.0, 0.1, 1.2, 0.1, Color(0.4, 0.3, 0.2))
	bx(0, 2.0, 8.0, 1.4, 0.1, 0.1, Color(0.4, 0.3, 0.2))
	cy(2.0, 1.5, 10.2, 0.3, 3.0, Color(0.48, 0.36, 0.24), 8)   # hurma
	for q in 7:
		var a := TAU * q / 7.0
		bx(2.0 + cos(a) * 0.7, 3.0, 10.2 + sin(a) * 0.7, 1.4, 0.04, 0.3, Color(0.36, 0.52, 0.26), false, Vector3(0, -rad_to_deg(a), -25.0))
	gl("box", 0, H + 0.02, 8.5, Vector3(5.6, 0.02, 6.0), Color(1.0, 0.96, 0.86))
	for side in [-1.0, 1.0]:
		for k in 3:
			cy(side * 2.9, H * 0.5, 6.0 + k * 2.4, 0.45, H, dark, 10)
	# yan odalar (x |4.2..8|): kemerli giriş + perde + yatak sekisi
	for side in [-1.0, 1.0]:
		wall_x(side * 4.2, 4.0, D, 0.0, H, mud, [6.6, 11.6], 1.4)
		wall_d(4.0, minf(side * 4.2, side * W * 0.5), maxf(side * 4.2, side * W * 0.5), 0.0, H, mud)
		wall_d(9.1, minf(side * 4.2, side * W * 0.5), maxf(side * 4.2, side * W * 0.5), 0.0, H, mud)
		for dd in [6.6, 11.6]:
			bx(side * 4.2, 2.45, dd, 0.24, 0.3, 1.5, dark)
			bx(side * 4.34, 1.6, dd - 0.45, 0.02, 1.6, 0.5, [Color(0.6, 0.22, 0.16), Color(0.3, 0.34, 0.52)][int(dd) % 2])   # yana toplanmış perde
			var rx: float = side * 6.4
			bx(rx, 0.25, dd, 2.2, 0.5, 2.4, dark, true)
			bx(rx, 0.52, dd, 2.0, 0.06, 2.2, Color(0.86, 0.8, 0.7))
			bx(rx, 0.56, dd - 0.4, 1.8, 0.05, 1.0, [Color(0.66, 0.26, 0.18), Color(0.82, 0.62, 0.28)][int(dd) % 2])
			cy(side * 4.8, 0.3, dd + 1.0, 0.4, 0.6, Color(0.7, 0.44, 0.28), 10)
			cy(side * (W * 0.5 - 0.02), 2.4, dd, 0.7, 0.16, dark.darkened(0.15), 14, Vector3(0, 0, 90))
			gl("cyl", side * (W * 0.5 - 0.09), 2.4, dd, Vector3(0.5, 0.03, 0.5), Color(1.0, 0.9, 0.66), Vector3(0, 0, 90))
			lamp(rx, H - 0.8, dd, Color(1.0, 0.8, 0.5), 0.8, 5.0, false)
	counter(-W * 0.5 + 2.4, 2.2, 2.6, dark.darkened(0.1))
	bx(-2.0, 2.0, 0.1, 2.0, 1.2, 0.05, Color(0.88, 0.8, 0.62))   # kervan yolu haritası (giriş duvarı, içeriden)
	for q in 3:
		bx(W * 0.5 - 1.4, 0.2 + q * 0.28, 2.0, 1.2, 0.26, 0.8, [Color(0.5, 0.3, 0.18), Color(0.62, 0.22, 0.16), Color(0.4, 0.26, 0.16)][q])
	bx(0, 2.6, D - 0.08, 2.2, 0.7, 0.05, Color(0.5, 0.3, 0.2))
	_kj("砂ノ宿", Vector3(0, 2.6, D - 0.12), 0.4, Color(0.96, 0.86, 0.6))
	person("keeper", -W * 0.5 + 2.4, 3.0, 180.0, "Kervansaray Sahibi", ["Kervanlar avluda konaklar; kum bol, gölge az.", "Bir gece 30 Ryō, kuyunun suyu bedava.", "Kum fırtınası çıkarsa kapıları kapatırız, kimse dışarı çıkamaz."])
	person("sitter", 1.0, 8.0, -90.0, "Kervancı", ["Rüzgâr Ülkesi'nin sınırından geldik.", "Avlunun serinliği gibisi yok."], {"floor_sit": true})
	lamp(0, H - 0.6, 2.5, Color(1.0, 0.82, 0.55), 1.2, 10.0)
	lamp(0, H - 0.4, 8.5, Color(1.0, 0.96, 0.86), 1.3, 11.0, false)
	act(-W * 0.5 + 2.4, 1.4, 2.2, "inn_sleep", "[F] Kervansaray sahibiyle konuş (yemek, oda)")


## KIRİ HANI: gemi kamarası gibi liman hanı — ortada dar koridor (halat korkuluk), iki yanda ahşap bölmeli kamaralar (ranza + lombar +
## sandık), girişte tayfa panosu, çapa, fıçılar, mavi fenerler.
func _kiri_inn() -> void:
	var W := 12.0
	var D := 15.0
	var H := 3.2
	var plank := Color(0.38, 0.36, 0.34)
	var wood := Color(0.42, 0.33, 0.26)
	plain_shell = true
	shell(W, D, H, Color(0.6, 0.64, 0.68), Color(0.3, 0.32, 0.34), false)
	for side in [-1.0, 1.0]:
		var yy := 0.32
		while yy < H:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.04, 0.05, D, plank.darkened(0.2))
			yy += 0.32
	counter(3.2, 2.6, 3.0, wood)
	bx(W * 0.5 - 0.06, 1.8, 2.6, 0.05, 1.3, 2.2, wood.darkened(0.2))   # tayfa panosu
	for k in 6:
		bx(W * 0.5 - 0.1, 1.55 + (k % 2) * 0.5, 1.8 + (k / 2) * 0.6, 0.02, 0.36, 0.42, Color(0.9, 0.88, 0.8))
	cy(-W * 0.5 + 1.0, 0.9, 2.0, 0.12, 1.8, Color(0.25, 0.27, 0.3), 8)   # çapa
	bx(-W * 0.5 + 1.0, 1.6, 2.0, 0.9, 0.1, 0.1, Color(0.25, 0.27, 0.3))
	for sx in [-1.0, 1.0]:
		bx(-W * 0.5 + 1.0 + sx * 0.35, 0.25, 2.0, 0.5, 0.1, 0.1, Color(0.25, 0.27, 0.3), false, Vector3(0, 0, sx * 40.0))
	for k in 3:
		cy(-W * 0.5 + 0.8 + k * 0.7, 0.45, 3.8, 0.6, 0.9, wood.darkened(0.1), 12)
		for yb in [0.15, 0.75]:
			cy(-W * 0.5 + 0.8 + k * 0.7, yb, 3.8, 0.63, 0.05, Color(0.3, 0.3, 0.32), 12)
	wall_d(5.0, -W * 0.5, W * 0.5, 0.0, H, Color(0.5, 0.48, 0.45), [0.0], 2.2)
	for side in [-1.0, 1.0]:
		wall_x(side * 1.1, 5.0, D, 0.0, H, wood, [6.6, 9.9, 13.2], 1.0)
		for k in 2:
			wall_d(8.25 + k * 3.3, minf(side * 1.1, side * W * 0.5), maxf(side * 1.1, side * W * 0.5), 0.0, H, wood)
		for k in 3:
			var dd := 6.6 + k * 3.3
			var rx: float = side * (W * 0.5 - 1.0)
			for yb in [0.35, 1.55]:   # iki katlı ranza
				bx(rx, yb, dd, 1.6, 0.12, 2.6, wood.lightened(0.05), true)
				bx(rx, yb + 0.12, dd, 1.5, 0.1, 2.5, Color(0.88, 0.9, 0.92))
				bx(rx, yb + 0.2, dd - 0.6, 1.5, 0.06, 1.2, [Color(0.25, 0.35, 0.55), Color(0.55, 0.3, 0.28)][k % 2])
			for zz in [-1.2, 1.2]:
				bx(rx - side * 0.75, 1.2, dd + zz, 0.1, 2.4, 0.1, wood.darkened(0.2))
			cy(side * (W * 0.5 - 0.02), 2.4, dd, 0.5, 0.12, Color(0.5, 0.42, 0.3), 14, Vector3(0, 0, 90))
			gl("cyl", side * (W * 0.5 - 0.08), 2.4, dd, Vector3(0.36, 0.02, 0.36), Color(0.78, 0.86, 0.92), Vector3(0, 0, 90))
			bx(side * 2.0, 0.2, dd + 0.9, 0.6, 0.4, 0.45, wood)
			lamp(side * 3.0, H - 0.6, dd, Color(0.7, 0.82, 1.0), 0.7, 4.0, false)
		bx(side * 1.0, 1.0, (5.0 + D) * 0.5, 0.04, 0.04, D - 5.0, Color(0.7, 0.6, 0.42))   # halat korkuluk
	for k in 3:
		paper_lantern(0, H - 0.6, 6.6 + k * 3.3, Color(0.6, 0.78, 1.0))
	lamp(1.0, H - 0.5, 2.5, Color(0.88, 0.94, 1.0), 1.2, 10.0)
	lamp(0, H - 0.5, 10.0, Color(0.8, 0.88, 1.0), 1.0, 10.0, false)
	person("keeper", 3.2, 3.4, 180.0, "Han Sahibi", ["Tayfa da ninja da aynı ranzada uyur; sis kimin kim olduğunu sormaz.", "Bir gece 30 Ryō. Gürültü yapma, aşağıda tekneler var.", "Liman sisi kalkınca gemiler gider; o zamana kadar burada kal."])
	person("sitter", -1.6, 3.8, 90.0, "Tayfa", ["Üç gündür sis var, tekne kalkmıyor.", "Kiri'de çok konuşanın dili uzun yaşamaz."], {"floor_sit": true})
	act(3.2, 1.8, 2.2, "inn_sleep", "[F] Han sahibiyle konuş (yemek, oda)")


## KUMO HANI: kule hanı — duvara gömülü üst üste yatak oyukları (3 sütun x 2 kat, taş çerçeve, perde, demir merdiven), ortada büyük
## yuvarlak taş masa, arkada geniş cam + bulutlar, girişte ağırlık rafı ve tırmanış halatları (dağ köyü).
func _kumo_inn() -> void:
	var W := 14.0
	var D := 13.0
	var H := 4.6
	var white := Color(0.92, 0.92, 0.9)
	var stone := Color(0.56, 0.57, 0.6)
	var blue := Color(0.25, 0.45, 0.7)
	plain_shell = true
	shell(W, D, H, white, Color(0.56, 0.58, 0.62), false)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.04), 0.3, D * 0.5, 0.05, 0.6, D, stone)
		bx(side * (W * 0.5 - 0.05), H - 0.3, D * 0.5, 0.05, 0.16, D, blue)
		for k in 3:
			var dd := 4.6 + k * 2.8
			var xw: float = side * (W * 0.5 - 0.9)
			for lv in 2:
				var yb := 0.55 + lv * 1.7
				bx(xw, yb - 0.1, dd, 1.6, 0.2, 2.2, stone, true)
				bx(xw, yb + 1.25, dd, 1.6, 0.2, 2.4, stone)
				for zz in [-1.15, 1.15]:
					bx(xw, yb + 0.55, dd + zz, 1.6, 1.5, 0.2, stone.darkened(0.08), true)
				bx(xw, yb + 0.06, dd, 1.5, 0.12, 2.0, Color(0.9, 0.92, 0.94))
				bx(xw + side * 0.2, yb + 0.15, dd + 0.6, 1.0, 0.08, 0.8, [blue, Color(0.85, 0.72, 0.3)][(k + lv) % 2])
				bx(xw - side * 0.8, yb + 0.6, dd - 0.6, 0.02, 1.2, 0.9, [blue.lightened(0.3), Color(0.9, 0.9, 0.86)][lv])   # yarı çekili perde
			for q in 7:   # üst oyuğa demir merdiven
				bx(side * (W * 0.5 - 1.85), 0.3 + q * 0.32, dd + 0.95, 0.5, 0.04, 0.04, Color(0.28, 0.3, 0.34))
			for sx in [-0.25, 0.25]:
				bx(side * (W * 0.5 - 1.85) + sx, 1.2, dd + 0.95, 0.04, 2.4, 0.04, Color(0.28, 0.3, 0.34))
	cy(0, 0.36, 7.5, 0.8, 0.72, stone.darkened(0.15), 10)
	cy(0, 0.76, 7.5, 2.6, 0.1, stone.lightened(0.12), 20)
	solid(0, 0.4, 7.5, 2.2, 0.8, 2.2)
	for a in 6:
		var ang := TAU * a / 6.0
		cy(cos(ang) * 1.75, 0.22, 7.5 + sin(ang) * 1.75, 0.45, 0.44, stone, 8)
	for q in 4:
		cy(-0.6 + q * 0.4, 0.86, 7.4, 0.12, 0.12, Color(0.92, 0.92, 0.9), 8)
	gl("box", 0, 2.6, D - 0.06, Vector3(5.0, 2.4, 0.03), Color(0.86, 0.92, 1.0))
	for k in 4:
		bx(-2.5 + k * 1.666, 2.6, D - 0.1, 0.14, 2.5, 0.08, Color(0.2, 0.22, 0.26))
	for q in 4:
		sp(-2.0 + q * 1.4, 2.0 + (q % 2) * 0.4, D + 1.2, Vector3(1.4, 0.5, 0.4), Color(1.0, 1.0, 1.0))
	counter(-3.0, 2.2, 2.6, Color(0.3, 0.32, 0.36))
	for k in 4:   # ağırlık diskleri + bar
		cy(3.2 + k * 0.5, 0.2, 1.6, 0.36, 0.12, Color(0.25, 0.25, 0.28), 12, Vector3(90, 0, 0))
	bx(4.0, 0.45, 1.6, 2.2, 0.05, 0.4, Color(0.3, 0.32, 0.36))
	for k in 3:   # tırmanış halatları (tavandan)
		cy(5.0 + k * 0.25, H * 0.5, 2.6, 0.05, H - 0.6, Color(0.72, 0.6, 0.4), 6)
	bx(0, 3.6, D - 0.1, 1.2, 0.8, 0.05, Color(0.12, 0.12, 0.14))
	_kj("雲", Vector3(0, 3.6, D - 0.14), 0.55, Color(0.9, 0.94, 1.0))
	lamp(0, H - 0.6, 3.0, Color(0.95, 0.97, 1.0), 1.3, 12.0)
	lamp(0, H - 0.6, 8.5, Color(1.0, 0.92, 0.8), 1.2, 12.0, false)
	person("keeper", -3.0, 3.0, 180.0, "Han Sahibi", ["Yataklar duvarda, ayağını basacağın yer ortada: dağda yer dar.", "Bir gece 30 Ryō. Üst oyuğa demir merdivenle çık.", "Sabah erkenden herkes kalkar; Kumo'da tembel uyumaz."])
	person("sitter", 1.75, 7.5, -90.0, "Dağcı", ["Kuleler arası köprüden düşen olmadı mı hiç? Oldu.", "Bulutların üstünde uyumak tuhaf ama güzel."])
	act(-3.0, 1.4, 2.2, "inn_sleep", "[F] Han sahibiyle konuş (yemek, oda)")


## IWA HANI: taş han — kesme taş duvar + kızıl bant, ağır tavan kirişleri, arka boyunca ısıtılan taş seki (ön yüzünde ocak ağızları,
## üstünde yan yana yer yatakları), ortada demir soba + kütük tabureler, girişte kazma / kask askısı (madenci yolcular).
func _iwa_inn() -> void:
	var W := 14.0
	var D := 13.0
	var H := 3.6
	var rock := Color(0.55, 0.47, 0.38)
	var beam := Color(0.34, 0.24, 0.16)
	plain_shell = true
	shell(W, D, H, rock, Color(0.42, 0.35, 0.28), false)
	for side in [-1.0, 1.0]:
		var yy := 0.6
		var row := 0
		while yy < H - 0.2:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.03, 0.05, D, rock.darkened(0.22))
			var k := 0.75 * float(row % 2)
			while k < D:
				bx(side * (W * 0.5 - 0.03), yy - 0.3, k, 0.03, 0.6, 0.05, rock.darkened(0.22))
				k += 1.5
			yy += 0.6
			row += 1
		bx(side * (W * 0.5 - 0.05), H - 0.35, D * 0.5, 0.06, 0.18, D, Color(0.6, 0.24, 0.16))
	for k in 5:
		bx(0, H - 0.22, 1.2 + k * 2.7, W, 0.34, 0.36, beam)
	# ısıtılan taş seki (d 9..13, 0.6 m) + ocak ağızları + yer yatakları
	bx(0, 0.3, 11.0, W - 0.4, 0.6, 3.8, rock.darkened(0.12), true)
	bx(0, 0.61, 11.0, W - 0.5, 0.02, 3.7, Color(0.62, 0.54, 0.42))
	for k in 3:
		bx(-4.5 + k * 4.5, 0.25, 9.08, 0.6, 0.4, 0.05, Color(0.12, 0.1, 0.1))
		gl("box", -4.5 + k * 4.5, 0.2, 9.06, Vector3(0.45, 0.25, 0.02), Color(1.0, 0.45, 0.15))
	for k in 5:
		var x := -5.2 + k * 2.6
		bx(x, 0.7, 11.2, 1.1, 0.14, 2.2, Color(0.9, 0.88, 0.82))
		bx(x, 0.8, 10.8, 1.12, 0.06, 1.3, [Color(0.6, 0.26, 0.18), Color(0.4, 0.36, 0.3), Color(0.5, 0.42, 0.22)][k % 3])
		bx(x, 0.82, 12.0, 0.5, 0.12, 0.3, Color(0.86, 0.82, 0.72))
	for k in 3:   # sekiye basamak
		bx(-2.25 + k * 2.25, 0.15, 8.85, 1.0, 0.3, 0.3, rock.darkened(0.2), true)
	person("sitter", 2.6, 10.6, 180.0, "Yolcu", ["Taş sıcak, dışarısı buz; Iwa'nın en iyi icadı bu seki.", "Yarın dağ geçidinden aşağı ineceğim."], {"y": 0.62, "floor_sit": true})
	# ortada demir soba + oturma köşesi
	cy(0, 0.5, 6.0, 0.8, 1.0, Color(0.2, 0.2, 0.22), 12)
	solid(0, 0.5, 6.0, 0.8, 1.0, 0.8)
	cy(0, 2.3, 6.0, 0.2, 2.6, Color(0.22, 0.22, 0.24), 8)
	gl("box", 0, 0.45, 5.59, Vector3(0.3, 0.25, 0.02), Color(1.0, 0.5, 0.18))
	for a in 4:
		var ang := TAU * a / 4.0 + PI * 0.25
		cy(cos(ang) * 1.5, 0.22, 6.0 + sin(ang) * 1.5, 0.45, 0.44, beam.lightened(0.1), 10)
	# giriş: taş tezgâh + kazma / kask askısı
	bx(3.5, 0.5, 2.4, 3.0, 1.0, 0.8, rock.darkened(0.15), true)
	bx(3.5, 1.03, 2.4, 3.2, 0.08, 0.95, beam)
	bx(-W * 0.5 + 0.1, 1.9, 2.4, 0.06, 0.1, 2.4, beam)
	for k in 3:
		bx(-W * 0.5 + 0.25, 1.5, 1.6 + k * 0.8, 0.05, 0.8, 0.05, beam.lightened(0.1))
		bx(-W * 0.5 + 0.25, 1.15, 1.6 + k * 0.8, 0.06, 0.06, 0.5, Color(0.4, 0.42, 0.44))
	for k in 2:
		sp(-W * 0.5 + 0.35, 2.15, 1.8 + k * 1.2, Vector3(0.3, 0.2, 0.3), Color(0.62, 0.5, 0.2))
	bx(0, 2.4, D - 0.1, 1.4, 0.6, 0.05, Color(0.6, 0.24, 0.16))
	_kj("岩宿", Vector3(0, 2.4, D - 0.14), 0.4, Color(0.95, 0.88, 0.75))
	lamp(0, 1.4, 6.0, Color(1.0, 0.62, 0.32), 1.4, 9.0)
	lamp(2.5, H - 0.6, 2.5, Color(1.0, 0.8, 0.52), 1.1, 9.0, false)
	lamp(0, H - 0.6, 11.0, Color(1.0, 0.76, 0.48), 1.0, 10.0, false)
	person("keeper", 3.5, 3.2, 180.0, "Han Sahibi", ["Kazmanı askıya as, kaskını çıkar; içerisi sıcak.", "Bir gece 30 Ryō. Sekide yer bulursan sırtın sabaha kadar ısınır.", "Dağ yolu karla kapandıysa üç gün burada kalırsın, alışkınız."])
	act(3.5, 1.6, 2.2, "inn_sleep", "[F] Han sahibiyle konuş (yemek, oda)")


## Duvarda / sehpada gerçek silah modeli (CharacterModel.weapon_mesh): [id, x, y, d, rot derece]
func _wall_weapon(id: String, x: float, y: float, d: float, rot: Vector3) -> void:
	var mi = MeshInstance3D.new()
	mi.mesh = CharacterModel.weapon_mesh(id)
	room.add_child(mi)
	mi.global_position = L(x, y, d)
	mi.rotation = rot * PI / 180.0


## BÜYÜK KÖYLERİN SİLAH DÜKKÂNI / ECZANESİ (2026-12-02): her köyün kanon silah / ilaç kültüründen ayrı düzen
func _big_weapon_shop(vid: String) -> void:
	_room_theme = {}
	match vid:
		"suna": _suna_weapon_shop()
		"kiri": _kiri_weapon_shop()
		"kumo": _kumo_weapon_shop()
		_: _iwa_weapon_shop()


func _big_pharmacy(vid: String) -> void:
	_room_theme = {}
	match vid:
		"suna": _suna_pharmacy()
		"kiri": _kiri_pharmacy()
		"kumo": _kumo_pharmacy()
		_: _iwa_pharmacy()


## SUNA SİLAHÇISI: kukla ustalarının ve zehir uzmanlarının köyü (Narutopedia: Suna kuklacılık + zehir) — yarısı dükkân yarısı kukla
## atölyesi: tezgâhta sökülmüş kukla kolları / eklemler, duvarda büyük savaş yelpazesi ve senbon / üfleme borusu, zehir şişesi rafı,
## kerpiç duvar, lombar.
func _suna_weapon_shop() -> void:
	var W := 10.0
	var D := 10.0
	var H := 3.4
	var mud := Color(0.8, 0.66, 0.48)
	var dark := Color(0.6, 0.46, 0.32)
	var wood := Color(0.5, 0.36, 0.22)
	plain_shell = true
	shell(W, D, H, mud, Color(0.64, 0.52, 0.36), false)
	for side in [-1.0, 1.0]:
		cy(side * (W * 0.5 - 0.25), H * 0.5, 0.3, 0.6, H, dark, 10)
		cy(side * (W * 0.5 - 0.25), H * 0.5, D - 0.3, 0.6, H, dark, 10)
		cy(side * (W * 0.5 - 0.02), 2.5, D * 0.5, 0.8, 0.16, dark.darkened(0.15), 16, Vector3(0, 0, 90))
		gl("cyl", side * (W * 0.5 - 0.09), 2.5, D * 0.5, Vector3(0.6, 0.03, 0.6), Color(1.0, 0.9, 0.66), Vector3(0, 0, 90))
	# arka duvar: büyük savaş yelpazesi (açık) + iki yanında senbon / üfleme borusu panosu
	bx(0, 2.0, D - 0.08, 3.2, 1.8, 0.05, wood.darkened(0.2))
	_wall_weapon("temari_ogi_3", 0, 2.0, D - 0.2, Vector3(90, 0, 0))
	for k in 3:
		_wall_weapon(["senbon", "fukiya", "ikiz_hancer"][k], -3.2, 1.5 + k * 0.5, D - 0.15, Vector3(0, 90, 0))
		_wall_weapon(["kunai", "yelpaze", "senbon"][k], 3.2, 1.5 + k * 0.5, D - 0.15, Vector3(0, 90, 0))
	counter(0, D - 2.4, 5.0, wood)
	# zehir rafı (sol duvar): yeşil-mor şişeler + kafatası etiketli kutular
	shelf(-W * 0.5 + 0.3, 4.0, 3.0, 2.2, 1.0, [Color(0.4, 0.7, 0.3), Color(0.5, 0.3, 0.6), Color(0.3, 0.55, 0.45), Color(0.8, 0.8, 0.5)])
	for k in 4:
		_wall_weapon("doku_sise", -1.6 + k * 0.3, 1.14, D - 2.4, Vector3.ZERO)
	# kukla atölyesi (sağ): iş tezgâhı üstünde sökülmüş kukla — gövde, kollar, eklem küreleri, tahta kafa; duvarda asılı kukla kolları
	var tx := W * 0.5 - 1.4
	bx(tx, 0.45, 4.0, 1.4, 0.9, 2.6, wood, true)
	bx(tx, 0.92, 4.0, 1.5, 0.06, 2.7, wood.lightened(0.12))
	bx(tx, 1.08, 4.4, 0.36, 0.26, 0.7, Color(0.62, 0.46, 0.3))
	sp(tx, 1.15, 3.6, Vector3(0.22, 0.26, 0.22), Color(0.82, 0.72, 0.6))
	for q in 3:
		bx(tx - 0.4 + q * 0.4, 1.0, 4.9, 0.08, 0.06, 0.55, Color(0.62, 0.46, 0.3))
		sp(tx - 0.4 + q * 0.4, 1.01, 4.6, Vector3(0.08, 0.08, 0.08), Color(0.4, 0.4, 0.42))
	for k in 4:   # duvarda asılı kukla kolları (eklemli)
		var dd := 2.6 + k * 0.7
		bx(W * 0.5 - 0.08, 2.4, dd, 0.06, 0.06, 0.06, Color(0.3, 0.3, 0.32))
		bx(W * 0.5 - 0.12, 2.0, dd, 0.08, 0.7, 0.08, Color(0.62, 0.46, 0.3))
		sp(W * 0.5 - 0.12, 1.62, dd, Vector3(0.09, 0.09, 0.09), Color(0.4, 0.4, 0.42))
		bx(W * 0.5 - 0.12, 1.3, dd, 0.07, 0.55, 0.07, Color(0.62, 0.46, 0.3))
	for q in 6:   # tavana uzanan chakra iplikleri gibi askı ipleri
		bx(tx - 0.5 + q * 0.2, H - 0.8, 4.0, 0.01, 1.6, 0.01, Color(0.8, 0.85, 0.9))
	lamp(0, H - 0.5, 3.0, Color(1.0, 0.85, 0.6), 1.3, 9.0)
	lamp(tx, H - 0.6, 4.0, Color(1.0, 0.9, 0.7), 1.0, 6.0, false)
	person("keeper", 0, D - 1.6, 0.0, "Kuklacı Silahçı", ["Kunai mı, zehir mi, kukla mı? Suna'da üçü aynı dükkânda.", "Zehirli senbonun panzehirini de al; kendi elini çizen az değil.", "Kukla gövdesi siparişle olur; eklemler bir ayda biter."])
	person("customer", -1.8, 3.4, -60.0)
	act(0, D - 3.2, 2.2, "shop_weapons", "[F] Silahçıyla konuş (alet, silah, zırh)")


## KIRİ KILIÇ DÜKKÂNI: Yedi Kılıç Ustası'nın köyü — arka duvar boydan boya kılıç rafı (katana, nodachi, wakizashi, kama), yan
## duvarda bileği taşı çarkı + su teknesi, ıslak koyu tahta, sisli lombar, deniz mavisi şerit.
func _kiri_weapon_shop() -> void:
	var W := 10.0
	var D := 10.0
	var H := 3.4
	var plank := Color(0.36, 0.38, 0.4)
	var wood := Color(0.36, 0.3, 0.26)
	plain_shell = true
	shell(W, D, H, Color(0.62, 0.68, 0.72), Color(0.28, 0.32, 0.35), false)
	for side in [-1.0, 1.0]:
		var yy := 0.3
		while yy < H:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.04, 0.05, D, plank.darkened(0.2))
			yy += 0.34
		bx(side * (W * 0.5 - 0.04), 1.05, D * 0.5, 0.05, 0.08, D, Color(0.25, 0.45, 0.65))
	# kılıç duvarı: üç kat yatay askı + kılıçlar
	bx(0, 1.8, D - 0.08, W - 1.0, 2.6, 0.05, wood.darkened(0.25))
	var blades := ["katana", "nodachi", "wakizashi", "katana", "kama", "tanto"]
	for r in 3:
		bx(0, 0.9 + r * 0.8, D - 0.14, W - 1.4, 0.04, 0.06, wood)
		for k in 2:
			_wall_weapon(blades[r * 2 + k], -2.0 + k * 4.0, 1.0 + r * 0.8, D - 0.2, Vector3(0, 90, 0))
	counter(0, D - 2.4, 4.6, wood)
	for k in 3:   # tezgâhta kınlar
		bx(-1.4 + k * 1.4, 1.12, D - 2.4, 1.0, 0.06, 0.08, Color(0.12, 0.14, 0.18))
	# sol: bileği taşı çarkı (ayaklı) + su teknesi
	var gx := -W * 0.5 + 1.4
	for sx in [-0.35, 0.35]:
		bx(gx + sx, 0.45, 3.0, 0.1, 0.9, 0.1, wood)
	cy(gx, 0.95, 3.0, 0.8, 0.14, Color(0.52, 0.5, 0.48), 18, Vector3(0, 0, 90))
	bx(gx, 0.95, 3.0, 0.9, 0.04, 0.04, Color(0.3, 0.3, 0.32))
	bx(gx, 0.25, 4.4, 1.0, 0.5, 0.7, wood.darkened(0.1), true)
	gl("box", gx, 0.51, 4.4, Vector3(0.9, 0.02, 0.6), Color(0.3, 0.5, 0.62))
	# sağ: kılıç sehpası (açık kılıç, kınında kılıç) + 刀 levhası
	bx(W * 0.5 - 1.2, 0.5, 4.0, 0.9, 1.0, 1.8, wood, true)
	_wall_weapon("nodachi", W * 0.5 - 1.2, 1.05, 4.0, Vector3(0, 0, 90))
	bx(W * 0.5 - 0.1, 2.5, 4.0, 0.04, 0.6, 1.0, Color(0.2, 0.28, 0.36))
	_kj("刀", Vector3(0, 3.05, D - 0.16), 0.32, Color(0.8, 0.9, 1.0))
	lamp(0, H - 0.5, 3.0, Color(0.85, 0.92, 1.0), 1.3, 9.0)
	lamp(0, H - 0.5, D - 1.5, Color(1.0, 0.9, 0.75), 1.0, 7.0, false)
	person("keeper", 0, D - 1.6, 0.0, "Kılıç Ustası", ["Bu köyde kılıç bir ninjanın adıdır; kötü çelik satmam.", "Yedi kılıcın her biri tek; ben yalnız onların gölgesini döverim.", "Kılıcını tuzlu suda bırakma, pas tutar."])
	person("customer", 2.2, 3.4, 40.0)
	act(0, D - 3.2, 2.2, "shop_weapons", "[F] Silahçıyla konuş (alet, silah, zırh)")


## KUMO DEMİRCİSİ: chakra akıtılan bıçakların köyü (Narutopedia: Kumo chakra bıçakları) — ortada canlı demirci ocağı + örs + körük,
## duvarda chakra bıçakları ve tekko, beyaz sıva + taş süpürgelik + mavi bant, ağırlık disklerinden tezgâh ayağı.
func _kumo_weapon_shop() -> void:
	var W := 10.0
	var D := 10.0
	var H := 3.8
	var white := Color(0.9, 0.9, 0.88)
	var stone := Color(0.55, 0.56, 0.6)
	var metal := Color(0.3, 0.32, 0.36)
	plain_shell = true
	shell(W, D, H, white, Color(0.5, 0.52, 0.56), false)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.04), 2.7, D * 0.5, 0.05, 0.16, D, Color(0.25, 0.45, 0.7))
		bx(side * (W * 0.5 - 0.04), 0.3, D * 0.5, 0.05, 0.6, D, stone)
	# ocak (sol arka): taş gövde + kor + davlumbaz, önünde örs, yanında körük
	var fx := -W * 0.5 + 1.6
	var fd := D - 1.8
	bx(fx, 0.5, fd, 2.0, 1.0, 1.6, stone.darkened(0.2), true)
	gl("box", fx, 1.01, fd, Vector3(1.4, 0.02, 1.0), Color(1.0, 0.45, 0.12))
	for q in 8:
		sp(fx - 0.5 + (q % 4) * 0.33, 1.06, fd - 0.3 + (q / 4) * 0.5, Vector3(0.18, 0.08, 0.16), Color(0.95, 0.35, 0.1))
	bx(fx, 2.6, fd, 1.6, 0.3, 1.2, metal, false, Vector3(0, 0, 0))
	cy(fx, 3.2, fd, 0.4, 1.0, metal, 8)
	bx(fx + 1.8, 0.35, fd - 0.4, 0.5, 0.7, 0.4, metal.darkened(0.2), true)
	bx(fx + 1.8, 0.75, fd - 0.4, 0.8, 0.12, 0.28, metal)
	bx(fx + 1.85, 0.85, fd - 0.4, 0.6, 0.04, 0.05, Color(0.9, 0.5, 0.2))   # örsün üstünde kızgın bıçak
	bx(fx, 0.5, fd - 1.4, 1.0, 0.4, 0.5, Color(0.45, 0.32, 0.22))   # körük
	lamp(fx, 1.5, fd, Color(1.0, 0.5, 0.2), 1.4, 7.0, false)   # odada tek gölgeli ışık (tavan lambası) yeter
	# sağ duvar: chakra bıçakları + tekko + tantō
	bx(W * 0.5 - 0.08, 1.8, 4.5, 0.05, 1.8, 4.0, metal.darkened(0.3))
	var arms := ["chakra_bicak", "chakra_bicak_sol", "tekko", "tanto", "kunai_to", "katana"]
	for k in 6:
		_wall_weapon(arms[k], W * 0.5 - 0.18, 1.2 + (k % 2) * 0.9, 3.0 + (k / 2) * 1.4, Vector3(-90, 0, 0))
	# ön: ağırlık disklerinden ayaklı tezgâh
	bx(1.0, 1.0, 4.2, 3.6, 0.08, 0.9, metal)
	for sx in [-1.5, 1.5]:
		for q in 4:
			cy(1.0 + sx, 0.12 + q * 0.22, 4.2, 0.6, 0.2, Color(0.2, 0.2, 0.22), 14)
	for k in 4:
		_wall_weapon(["kunai", "kunai", "shinobigote", "tekko"][k], -0.2 + k * 0.8, 1.06, 4.2, Vector3(0, 90, 0))
	bx(0, 3.0, D - 0.08, 1.0, 1.0, 0.05, Color(0.12, 0.12, 0.14))
	_kj("雷刃", Vector3(0, 3.0, D - 0.12), 0.36, Color(0.95, 0.85, 0.3))
	lamp(1.0, H - 0.5, 3.5, Color(0.95, 0.97, 1.0), 1.3, 10.0)
	person("keeper", fx + 1.8, fd - 1.0, 0.0, "Demirci", ["Chakra akıtılan çelik başka dövülür; şimşek doğası bıçağı yarar.", "Ocağa yaklaşma, kor sıçrar!", "Tekko'yu yumruğuna göre ayarlarım; ağırlık kaldırmadan gelme."])
	person("customer", 2.4, 3.0, 30.0)
	act(1.0, 3.2, 2.2, "shop_weapons", "[F] Demirciyle konuş (alet, silah, zırh)")


## IWA SİLAHÇISI: kaya köyünün ağır silahları ve patlayıcıları (Narutopedia: Iwa patlayıcı birlikleri) — kaya duvar, taş raflarda
## savaş çekici / balta / kanabō, patlayıcı etiket fıçıları (kırmızı uyarı bandı), kazma ve maden lambası, kalın kirişler.
func _iwa_weapon_shop() -> void:
	var W := 10.0
	var D := 10.0
	var H := 3.4
	var rock := Color(0.54, 0.46, 0.38)
	var beam := Color(0.34, 0.24, 0.16)
	plain_shell = true
	shell(W, D, H, rock, Color(0.4, 0.34, 0.28), false)
	for side in [-1.0, 1.0]:
		for k in 7:
			var hh := rng.randf_range(0.8, H)
			bx(side * (W * 0.5 - 0.15 - rng.randf() * 0.1), hh * 0.5, 0.6 + k * 1.45, rng.randf_range(0.2, 0.45), hh, rng.randf_range(1.0, 1.5), rock.darkened(rng.randf_range(0.05, 0.25)))
	for k in 4:
		bx(0, H - 0.2, 1.2 + k * 2.6, W, 0.28, 0.3, beam)
	# arka duvar: taş raf üstünde ağır silahlar (dikey yaslanmış)
	bx(0, 0.4, D - 0.5, W - 1.4, 0.8, 0.7, rock.darkened(0.2), true)
	var heavy := ["savas_cekici", "ono", "kanabo", "konbo", "ono", "savas_cekici"]
	for k in 6:
		_wall_weapon(heavy[k], -3.2 + k * 1.28, 0.85, D - 0.45, Vector3(-80, 0, 0))   # sapı rafta, başı yukarıda duvara yaslı
	counter(0, D - 2.4, 4.6, beam)
	for k in 3:
		_wall_weapon("patlayici_kunai", -1.0 + k * 1.0, 1.13, D - 2.4, Vector3(0, 90, 0))
	# patlayıcı fıçıları (sol): kırmızı bantlı, üstlerinde etiket destesi
	for k in 3:
		var bxp := -W * 0.5 + 1.0 + k * 0.75
		cy(bxp, 0.45, 2.6, 0.62, 0.9, Color(0.4, 0.28, 0.18), 12)
		cy(bxp, 0.6, 2.6, 0.64, 0.12, Color(0.75, 0.15, 0.12), 12)
		bx(bxp, 0.93, 2.6, 0.2, 0.05, 0.12, Color(0.95, 0.9, 0.75))
	bx(-W * 0.5 + 0.1, 2.2, 2.6, 0.04, 0.6, 1.8, Color(0.75, 0.15, 0.12))
	_kj("爆", Vector3(-W * 0.5 + 1.75, 0.55, 2.27), 0.3, Color(0.95, 0.9, 0.75))   # ortadaki fıçının önünde
	# sağ: kazma askısı + maden lambası
	for k in 3:
		_wall_weapon("kama", W * 0.5 - 0.2, 1.2 + (k % 2) * 0.4, 2.6 + k * 0.9, Vector3(-90, 0, 0))
	cy(W * 0.5 - 0.5, 2.0, 5.6, 0.2, 0.3, Color(0.3, 0.3, 0.32), 8)
	gl("sphere", W * 0.5 - 0.5, 2.0, 5.6, Vector3(0.1, 0.12, 0.1), Color(1.0, 0.75, 0.35))
	bx(0, 2.7, D - 0.1, 1.0, 0.6, 0.05, Color(0.6, 0.24, 0.16))
	_kj("岩", Vector3(0, 2.7, D - 0.14), 0.4, Color(0.95, 0.88, 0.75))
	lamp(0, H - 0.6, 3.0, Color(1.0, 0.78, 0.5), 1.3, 9.0)
	lamp(W * 0.5 - 0.8, 2.0, 5.6, Color(1.0, 0.72, 0.38), 0.8, 5.0, false)
	person("keeper", 0, D - 1.6, 0.0, "Silahçı", ["Iwa'da silah ağır olur; kolun kaldıramıyorsa önce kaya taşı.", "Patlayıcı etiketleri ateşten uzak tut, dükkânı uçurursun.", "Bu çekiçle kale kapısı kırılır."])
	person("customer", 2.0, 3.6, 40.0)
	act(0, D - 3.2, 2.2, "shop_weapons", "[F] Silahçıyla konuş (alet, silah, zırh)")


## SUNA ECZANESİ: çöl şifacısı + zehir / panzehir (kanon: Suna zehir uzmanları) — duvar boyu küçük çekmeceli ilaç dolabı, kurutulmuş
## kaktüs ve çöl otları, damıtma düzeneği (cam balon + bakır boru), toprak kavanozlar, kerpiç.
func _suna_pharmacy() -> void:
	var W := 9.0
	var D := 8.0
	var H := 3.3
	var mud := Color(0.82, 0.7, 0.52)
	var wood := Color(0.5, 0.36, 0.22)
	plain_shell = true
	shell(W, D, H, mud, Color(0.64, 0.52, 0.36), false)
	# arka duvar: çekmeceli ilaç dolabı (8x5)
	bx(0, 1.25, D - 0.3, W - 1.6, 2.5, 0.5, wood, true)
	for r in 5:
		for c in 8:
			bx(-3.15 + c * 0.9, 0.35 + r * 0.45, D - 0.56, 0.82, 0.38, 0.03, wood.lightened(0.08))
			sp(-3.15 + c * 0.9, 0.35 + r * 0.45, D - 0.59, Vector3(0.05, 0.05, 0.03), Color(0.7, 0.6, 0.3))
	counter(0, D - 2.2, 4.0, wood)
	# damıtma düzeneği (tezgâhta): cam balon + bakır boru + toplama kabı + alttaki kandil
	gl("sphere", -1.2, 1.3, D - 2.2, Vector3(0.36, 0.36, 0.36), Color(0.55, 0.8, 0.5))
	bx(-0.7, 1.45, D - 2.2, 0.9, 0.04, 0.04, Color(0.72, 0.42, 0.24), false, Vector3(0, 0, -20))
	cy(-0.25, 1.2, D - 2.2, 0.16, 0.22, Color(0.85, 0.85, 0.82), 10)
	gl("sphere", -1.2, 1.08, D - 2.2, Vector3(0.08, 0.1, 0.08), Color(1.0, 0.6, 0.2))
	# kurutulmuş kaktüs dilimleri + otlar (tavandan) + toprak kavanozlar (yerde)
	for k in 8:
		var x := -3.0 + k * 0.85
		bx(x, H - 0.4, 2.4, 0.02, 0.4, 0.02, Color(0.3, 0.25, 0.2))
		sp(x, H - 0.7, 2.4, Vector3(0.22, 0.32, 0.08), [Color(0.45, 0.58, 0.32), Color(0.62, 0.56, 0.3)][k % 2])
	for k in 5:
		cy(-W * 0.5 + 0.7, 0.3, 1.6 + k * 0.7, 0.45, 0.6, Color(0.7, 0.44, 0.28), 10)
		cy(-W * 0.5 + 0.7, 0.64, 1.6 + k * 0.7, 0.3, 0.06, Color(0.5, 0.36, 0.22), 10)
	for k in 3:   # panzehir şişeleri (sağ sehpa)
		_wall_weapon("gedokuyaku", W * 0.5 - 0.8, 0.98, 2.6 + k * 0.4, Vector3.ZERO)
	bx(W * 0.5 - 0.8, 0.45, 3.0, 0.8, 0.9, 1.6, wood, true)
	cy(W * 0.5 - 0.02, 2.3, 4.0, 0.8, 0.16, Color(0.6, 0.46, 0.32), 16, Vector3(0, 0, 90))
	gl("cyl", W * 0.5 - 0.09, 2.3, 4.0, Vector3(0.6, 0.03, 0.6), Color(1.0, 0.9, 0.66), Vector3(0, 0, 90))
	lamp(0, H - 0.5, 3.0, Color(1.0, 0.88, 0.66), 1.3, 9.0)
	person("keeper", 0, D - 1.5, 0.0, "Çöl Şifacısı", ["Kum akrebinin zehrinin panzehiri burada; Suna'nın zehrini Suna çözer.", "Kaktüs özü yarayı kapatır, susuzluğu da alır.", "Damıtma bitmeden şişeye dokunma."])
	act(0, D - 3.0, 2.2, "shop_items", "[F] Şifacıyla konuş (merhem, haplar)")


## KIRİ ECZANESİ: deniz şifacısı — yosun ve deniz otu kurutma ipleri, cam kavanozlarda deniz canlıları / yosun, tuz çanakları,
## mavi cam şişeler, ıslak tahta, sisli lombar.
func _kiri_pharmacy() -> void:
	var W := 9.0
	var D := 8.0
	var H := 3.2
	var plank := Color(0.36, 0.38, 0.4)
	var wood := Color(0.38, 0.32, 0.27)
	plain_shell = true
	shell(W, D, H, Color(0.64, 0.7, 0.74), Color(0.3, 0.34, 0.36), false)
	for side in [-1.0, 1.0]:
		var yy := 0.3
		while yy < H:
			bx(side * (W * 0.5 - 0.03), yy, D * 0.5, 0.04, 0.05, D, plank.darkened(0.2))
			yy += 0.34
		cy(side * (W * 0.5 - 0.02), 2.1, D * 0.5, 0.7, 0.14, Color(0.5, 0.42, 0.3), 16, Vector3(0, 0, 90))
		gl("cyl", side * (W * 0.5 - 0.08), 2.1, D * 0.5, Vector3(0.5, 0.03, 0.5), Color(0.78, 0.86, 0.9), Vector3(0, 0, 90))
	# arka: cam kavanoz rafı (yosun, deniz yıldızı, kabuk)
	bx(0, 1.1, D - 0.3, W - 1.6, 2.2, 0.45, wood, true)
	for r in 3:
		bx(0, 0.5 + r * 0.7, D - 0.55, W - 1.7, 0.04, 0.4, wood.lightened(0.1))
		for c in 7:
			var x := -3.0 + c * 1.0
			gl("cyl", x, 0.72 + r * 0.7, D - 0.55, Vector3(0.26, 0.36, 0.26), [Color(0.45, 0.7, 0.62), Color(0.5, 0.62, 0.8), Color(0.66, 0.78, 0.6)][(c + r) % 3])
			sp(x, 0.7 + r * 0.7, D - 0.55, Vector3(0.12, 0.12, 0.05), [Color(0.85, 0.45, 0.35), Color(0.3, 0.5, 0.35), Color(0.9, 0.85, 0.75)][(c * 2 + r) % 3])
	counter(0, D - 2.2, 4.0, wood)
	for k in 3:   # tuz çanakları
		cy(-1.2 + k * 1.2, 1.1, D - 2.2, 0.36, 0.08, Color(0.85, 0.85, 0.82), 12)
		sp(-1.2 + k * 1.2, 1.15, D - 2.2, Vector3(0.28, 0.06, 0.28), Color(0.96, 0.96, 0.96))
	for k in 6:   # tavanda kuruyan deniz otu şeritleri
		bx(-2.5 + k * 1.0, H - 0.3, 2.6, 0.02, 0.02, 2.4, Color(0.3, 0.28, 0.24))
		for q in 4:
			bx(-2.5 + k * 1.0, H - 0.65, 1.8 + q * 0.55, 0.03, 0.65, 0.16, Color(0.22, 0.36, 0.26).lightened(0.05 * q))
	for k in 4:
		gl("cyl", -W * 0.5 + 0.7, 0.3, 1.6 + k * 0.5, Vector3(0.22, 0.6, 0.22), Color(0.3, 0.5, 0.8))
	lamp(0, H - 0.5, 3.0, Color(0.85, 0.92, 1.0), 1.3, 9.0)
	person("keeper", 0, D - 1.5, 0.0, "Deniz Şifacısı", ["Deniz otu kanı durdurur; tuz yarayı temizler.", "Sisli günlerde öksürük şurubu bitiyor, erken gel.", "Bu kavanozdakiler zehirli; elleme."])
	act(0, D - 3.0, 2.2, "shop_items", "[F] Şifacıyla konuş (merhem, haplar)")


## KUMO ECZANESİ: dağ şifacısı — ısıtma taşı ve masaj sehpası (dövüş köyü: kas / kemik), duvarda kemik şeması, dağ otu demetleri,
## beyaz sıva + mavi bant, tezgâhta sargı ruloları ve süt şişeleri.
func _kumo_pharmacy() -> void:
	var W := 9.0
	var D := 8.0
	var H := 3.4
	var white := Color(0.92, 0.92, 0.9)
	var stone := Color(0.56, 0.57, 0.6)
	plain_shell = true
	shell(W, D, H, white, Color(0.56, 0.58, 0.62), false)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.04), 2.6, D * 0.5, 0.05, 0.16, D, Color(0.25, 0.45, 0.7))
		bx(side * (W * 0.5 - 0.04), 0.3, D * 0.5, 0.05, 0.6, D, stone)
	shelf(0, D - 0.3, 6.0, 2.2, 0.0, [Color(0.92, 0.92, 0.9), Color(0.5, 0.62, 0.4), Color(0.85, 0.75, 0.45), Color(0.4, 0.55, 0.8)])
	counter(0, D - 2.2, 4.0, Color(0.3, 0.32, 0.36))
	for k in 4:   # sargı ruloları + süt şişeleri
		cy(-1.5 + k * 0.5, 1.12, D - 2.2, 0.16, 0.14, Color(0.96, 0.96, 0.94), 10, Vector3(90, 0, 0))
		cy(0.6 + k * 0.3, 1.18, D - 2.2, 0.1, 0.26, Color(0.95, 0.95, 0.93), 8)
	# sağ: masaj / tedavi sehpası + ısıtma taşları
	bx(W * 0.5 - 1.2, 0.4, 3.4, 1.0, 0.8, 2.2, stone.darkened(0.1), true)
	bx(W * 0.5 - 1.2, 0.82, 3.4, 0.9, 0.06, 2.0, Color(0.9, 0.9, 0.88))
	for q in 3:
		sp(W * 0.5 - 1.2, 0.9, 2.8 + q * 0.5, Vector3(0.18, 0.08, 0.14), Color(0.25, 0.25, 0.27))
	# sol duvar: kemik şeması (iskelet çizimi: kafa, omurga, kaburgalar, kollar)
	var sx0 := -W * 0.5 + 0.07
	bx(sx0, 1.8, 3.6, 0.03, 1.8, 1.0, Color(0.92, 0.88, 0.76))
	sp(sx0 + 0.02, 2.5, 3.6, Vector3(0.02, 0.18, 0.15), Color(0.3, 0.28, 0.25))
	bx(sx0 + 0.02, 1.85, 3.6, 0.01, 0.9, 0.03, Color(0.3, 0.28, 0.25))
	for q in 4:
		bx(sx0 + 0.02, 2.15 - q * 0.12, 3.6, 0.01, 0.02, 0.36 - q * 0.04, Color(0.3, 0.28, 0.25))
	for s2 in [-1.0, 1.0]:
		bx(sx0 + 0.02, 2.0, 3.6 + s2 * 0.25, 0.01, 0.6, 0.02, Color(0.3, 0.28, 0.25), false, Vector3(s2 * 20.0, 0, 0))
	for k in 6:
		bx(-2.5 + k * 1.0, H - 0.4, 2.2, 0.02, 0.4, 0.02, Color(0.3, 0.25, 0.2))
		sp(-2.5 + k * 1.0, H - 0.7, 2.2, Vector3(0.24, 0.34, 0.24), Color(0.45, 0.55, 0.3))
	lamp(0, H - 0.5, 3.0, Color(0.95, 0.97, 1.0), 1.3, 9.0)
	person("keeper", 0, D - 1.5, 0.0, "Dağ Şifacısı", ["Kırık kemik mi, yırtık kas mı? Kumo'da ikisi de her gün gelir.", "Isıtma taşını sırtına koy, sabaha kalkarsın.", "Sütünü iç; kemik süt ister."])
	person("patient", W * 0.5 - 1.2, 3.4, 0.0, "Yaralı Ninja", ["Antrenmanda omzum çıktı... ama kazandım."])
	act(0, D - 3.0, 2.2, "shop_items", "[F] Şifacıyla konuş (merhem, haplar)")


## IWA ECZANESİ: maden şifacısı — kaya oyuğu raflarında mineral ve kristal tozları, taş havan ve değirmen taşı, toz kavanozları,
## kaya duvar, kalın kiriş, kandil ışığı.
func _iwa_pharmacy() -> void:
	var W := 9.0
	var D := 8.0
	var H := 3.3
	var rock := Color(0.55, 0.47, 0.38)
	var beam := Color(0.34, 0.24, 0.16)
	plain_shell = true
	shell(W, D, H, rock, Color(0.42, 0.35, 0.28), false)
	for k in 3:
		bx(0, H - 0.2, 1.2 + k * 2.8, W, 0.28, 0.3, beam)
	# arka: kayaya oyulmuş raf gözleri (3x5) + kristal / mineral
	bx(0, 1.25, D - 0.25, W - 1.0, 2.5, 0.4, rock.darkened(0.15), true)
	for r in 3:
		for c in 5:
			var x := -3.0 + c * 1.5
			bx(x, 0.5 + r * 0.8, D - 0.46, 1.2, 0.6, 0.02, Color(0.18, 0.15, 0.12))
			if (r + c) % 2 == 0:
				for q in 3:
					gl("box", x - 0.3 + q * 0.3, 0.45 + r * 0.8, D - 0.5, Vector3(0.08, 0.3, 0.08), [Color(0.7, 0.85, 1.0), Color(0.9, 0.6, 0.85), Color(0.75, 0.95, 0.75)][q], Vector3(0, 0, -15 + q * 15))
			else:
				for q in 3:
					cy(x - 0.3 + q * 0.3, 0.35 + r * 0.8, D - 0.5, 0.18, 0.24, [Color(0.6, 0.5, 0.4), Color(0.75, 0.7, 0.6), Color(0.5, 0.42, 0.35)][q], 8)
	counter(0, D - 2.2, 4.0, beam)
	cy(-1.2, 1.14, D - 2.2, 0.36, 0.2, Color(0.4, 0.4, 0.42), 12)   # taş havan
	bx(-1.1, 1.3, D - 2.2, 0.06, 0.3, 0.06, Color(0.4, 0.4, 0.42), false, Vector3(0, 0, 25))
	# değirmen taşı (sol): iki yuvarlak taş + kol
	cy(-W * 0.5 + 1.2, 0.35, 3.0, 1.0, 0.7, rock.darkened(0.15), 14)
	cy(-W * 0.5 + 1.2, 0.8, 3.0, 0.9, 0.2, rock.darkened(0.25), 14)
	bx(-W * 0.5 + 1.2, 1.1, 3.0, 0.05, 0.4, 0.05, beam)
	solid(-W * 0.5 + 1.2, 0.45, 3.0, 1.0, 0.9, 1.0)
	for k in 4:
		cy(W * 0.5 - 0.6, 0.3, 1.8 + k * 0.6, 0.4, 0.6, Color(0.6, 0.5, 0.36), 10)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.3), 1.8, 5.0, 0.3, 0.4, 0.5, Color(0.2, 0.17, 0.14))
		gl("sphere", side * (W * 0.5 - 0.3), 1.75, 5.0, Vector3(0.08, 0.12, 0.08), Color(1.0, 0.7, 0.3))
	lamp(0, H - 0.6, 3.0, Color(1.0, 0.8, 0.52), 1.3, 9.0)
	person("keeper", 0, D - 1.5, 0.0, "Maden Şifacısı", ["Taş tozu ciğere iner; madenciye bu şurup.", "Kristal tozu zehri bağlar, ama azı ilaç çoğu zehir.", "Değirmen taşı sabahtan beri dönüyor; havan senin."])
	act(0, D - 3.0, 2.2, "shop_items", "[F] Şifacıyla konuş (merhem, haplar)")


## BÜYÜK KÖYLERİN EVİ (oturma kısmı): tatami / tokonoma yerine köyün ev kültürü — Suna kilim + minder + testi, Kiri tatami + ağ +
## lombar (deniz evi), Kumo yüksek yatak + masa-sandalye + ağırlık, Iwa taş ocak (irori) + taş seki. Konoha/Kusa eski düzen.
func _home_culture(vid: String, W: float, D: float, H: float) -> void:
	match vid:
		"suna":
			bx(0, 0.012, D * 0.5 + 0.5, 3.2, 0.02, 2.4, Color(0.6, 0.2, 0.15))
			for q in 4:
				bx(0, 0.026, D * 0.5 - 0.4 + q * 0.6, 3.1, 0.008, 0.1, Color(0.9, 0.76, 0.4))
			cy(0, 0.12, D * 0.5 + 0.5, 0.3, 0.24, Color(0.5, 0.36, 0.22), 8)
			cy(0, 0.26, D * 0.5 + 0.5, 1.0, 0.04, Color(0.72, 0.42, 0.24), 18)
			for a in 4:
				var ang := TAU * a / 4.0
				cushion(cos(ang) * 0.95, D * 0.5 + 0.5 + sin(ang) * 0.85, [Color(0.7, 0.3, 0.18), Color(0.82, 0.62, 0.3)][a % 2])
			for k in 3:
				cy(W * 0.5 - 0.6, 0.4, D - 0.6 - k * 0.7, 0.5, 0.8, Color(0.7, 0.44, 0.28), 12)
			bx(W * 0.25, 1.8, D - 0.06, 1.4, 1.0, 0.03, Color(0.82, 0.6, 0.3))   # duvar halısı
			for q in 3:
				bx(W * 0.25, 1.5 + q * 0.3, D - 0.08, 1.3, 0.05, 0.01, Color(0.6, 0.2, 0.15))
		"kiri":
			tatami(-W * 0.5 + 0.6, 2.6, int(W / 0.95) - 1, 2)
			low_table(0, D * 0.5 + 0.5)
			for a in 4:
				var ang := a * PI * 0.5
				cushion(sin(ang) * 0.95, D * 0.5 + 0.5 + cos(ang) * 0.75, Color(0.25, 0.4, 0.55))
			bx(-W * 0.5 + 0.06, 1.7, D * 0.5, 0.02, 1.2, 2.0, Color(0.42, 0.44, 0.36))   # duvarda ağ
			for q in 5:
				bx(-W * 0.5 + 0.08, 1.2 + q * 0.25, D * 0.5, 0.01, 0.02, 2.0, Color(0.3, 0.32, 0.26))
			sp(-W * 0.5 + 0.15, 1.3, D * 0.5 + 0.6, Vector3(0.2, 0.2, 0.2), Color(0.35, 0.6, 0.7))
			bx(W * 0.25, 1.5, D - 0.06, 1.0, 0.4, 0.03, Color(0.35, 0.3, 0.26))   # kürek
			cy(W * 0.25 + 0.6, 1.5, D - 0.1, 0.2, 0.9, Color(0.35, 0.3, 0.26), 6, Vector3(0, 0, 90))
		"kumo":
			bx(0, 0.4, D * 0.5 + 0.5, 1.6, 0.06, 1.0, Color(0.35, 0.37, 0.4))   # masa
			for sx in [-0.7, 0.7]:
				for sz in [-0.4, 0.4]:
					bx(sx, 0.2, D * 0.5 + 0.5 + sz, 0.06, 0.4, 0.06, Color(0.3, 0.32, 0.36))
			bx(0, 0.75, D * 0.5 + 0.5, 1.6, 0.06, 1.0, Color(0.45, 0.47, 0.5), true)
			for sx in [-1.2, 1.2]:   # tabure
				cy(sx, 0.22, D * 0.5 + 0.5, 0.42, 0.44, Color(0.55, 0.56, 0.6), 8)
			for k in 3:   # yerde ağırlıklar
				cy(W * 0.5 - 0.8, 0.12, 2.4 + k * 0.5, 0.42, 0.14, Color(0.22, 0.22, 0.24), 12, Vector3(90, 0, 0))
			bx(W * 0.25, 1.9, D - 0.06, 0.9, 0.9, 0.03, Color(0.12, 0.12, 0.14))
			_kj("雷", Vector3(W * 0.25, 1.9, D - 0.1), 0.5, Color(0.95, 0.85, 0.3))
		"iwa":
			var rock := Color(0.5, 0.42, 0.34)
			bx(0, 0.06, D * 0.5 + 0.5, 1.4, 0.12, 1.4, rock.darkened(0.2))   # irori: taş çerçeve + kül + kor + asılı çaydanlık
			bx(0, 0.13, D * 0.5 + 0.5, 1.0, 0.02, 1.0, Color(0.6, 0.58, 0.54))
			gl("sphere", 0, 0.15, D * 0.5 + 0.5, Vector3(0.4, 0.08, 0.4), Color(1.0, 0.5, 0.2))
			bx(0, H * 0.5 + 0.4, D * 0.5 + 0.5, 0.04, H - 0.9, 0.04, Color(0.25, 0.2, 0.15))
			sp(0, 0.75, D * 0.5 + 0.5, Vector3(0.36, 0.28, 0.36), Color(0.18, 0.18, 0.2))
			for a in 4:
				var ang := a * PI * 0.5
				cushion(sin(ang) * 1.05, D * 0.5 + 0.5 + cos(ang) * 1.05, Color(0.5, 0.35, 0.25))
			bx(-W * 0.5 + 0.6, 0.25, D * 0.5, 1.0, 0.5, D - 3.0, rock, true)   # taş seki (duvar boyu)
			lamp(0, 0.5, D * 0.5 + 0.5, Color(1.0, 0.55, 0.25), 0.8, 5.0, false)


## KUSA HANI (yolcular ve diplomatlar köyü: Kusa büyük köylerin arasında, gözlemci / diplomat — Narutopedia): lobi (kayıt tezgâhı,
## yolcu panosu, Çimen Ülkesi haritası), ortada koridor ve iki yanında sürgülü kapılı tatami odalar.
func _kusa_inn() -> void:
	var W := 14.0
	var D := 14.0
	var H := 3.4
	var wood := Color(0.42, 0.3, 0.2)
	var con := Color(0.64, 0.62, 0.55)
	var paper := Color(0.96, 0.93, 0.84)
	plain_shell = true
	shell(W, D, H, Color(0.8, 0.75, 0.62), Color(0.45, 0.34, 0.23), false)
	for side in [-1.0, 1.0]:
		bx(side * (W * 0.5 - 0.05), 0.55, D * 0.5, 0.06, 1.1, D, con)
	# lobi (d 0..5): kayıt tezgâhı, anahtar panosu, yolcu panosu, harita, bekleme minderleri
	counter(-3.5, 2.6, 3.0, wood)
	bx(-3.5, 1.9, 3.45, 1.8, 0.9, 0.04, wood.darkened(0.2))
	for k in 10:
		cy(-4.2 + (k % 5) * 0.35, 1.7 + (k / 5) * 0.35, 3.42, 0.05, 0.12, Color(0.75, 0.62, 0.3))
	bx(W * 0.5 - 0.06, 1.8, 2.5, 0.05, 1.3, 2.4, wood)   # yolcu panosu (sağ duvar)
	for k in 7:
		bx(W * 0.5 - 0.1, 1.55 + (k % 2) * 0.5, 1.5 + k * 0.3, 0.02, 0.36, 0.26, paper.darkened(rng.randf() * 0.1))
	bx(-W * 0.5 + 0.06, 1.9, 2.5, 0.05, 1.4, 2.0, Color(0.86, 0.8, 0.66))   # Çimen Ülkesi haritası
	for q in [[0.3, -0.4, 0.8], [-0.4, 0.3, 0.6], [0.2, 0.5, 0.5]]:
		sp(-W * 0.5 + 0.1, 1.9 + q[1], 2.5 + q[0], Vector3(0.01, q[2] * 0.6, q[2]), Color(0.52, 0.66, 0.44))
	cy(-W * 0.5 + 0.11, 1.95, 2.4, 0.16, 0.01, Color(0.72, 0.2, 0.16), 10, Vector3(0, 0, 90))
	low_table(2.5, 3.5, 1.2, 0.8)
	cushion(1.6, 3.5)
	cushion(3.4, 3.5)
	# koridor (x -1.2..1.2, d 5..14) + iki yanda sürgülü kapılı odalar (her yanda 2)
	wall_d(5.0, -W * 0.5, W * 0.5, 0.0, H, Color(0.8, 0.75, 0.62), [0.0], 2.4)
	for side in [-1.0, 1.0]:
		var wx: float = side * 1.2
		for k in 2:   # shoji sürgülü kapı yüzü (geçilmez duvar parçası; oda içi görünsün diye açık kanat)
			var dd := 7.0 + k * 4.2
			bx(wx, H * 0.5, dd - 1.2, 0.1, H, 1.6, Color(0.8, 0.75, 0.62), true)
			bx(wx, H * 0.5, dd + 1.6, 0.1, H, 1.2, Color(0.8, 0.75, 0.62), true)
			gl("box", wx, 1.2, dd + 0.4, Vector3(0.03, 2.2, 0.9), paper)   # açık shoji kanadı
			for q in 4:
				bx(wx, 0.3 + q * 0.6, dd + 0.4, 0.05, 0.04, 0.9, wood)
			# odanın içi: tatami + futon + alçak masa + fener
			var rx: float = side * 4.2
			for q in 3:
				for r in 2:
					bx(rx - 1.3 + q * 1.3, 0.04, dd - 0.6 + r * 1.6, 1.25, 0.06, 1.55, Color(0.72, 0.7, 0.48).darkened(0.03 * ((q + r) % 2)))
			bx(rx + 0.6, 0.14, dd + 0.2, 1.0, 0.12, 2.0, Color(0.95, 0.95, 0.97))
			bx(rx + 0.6, 0.22, dd - 0.2, 1.02, 0.05, 1.2, [Color(0.35, 0.48, 0.32), Color(0.55, 0.3, 0.3), Color(0.3, 0.38, 0.55)][(k + int(side + 1.0)) % 3])
			low_table(rx - 1.0, dd + 0.6, 0.8, 0.6)
			paper_lantern(rx, H - 0.6, dd, Color(1.0, 0.84, 0.6))
		wall_d(9.1, -W * 0.5 if side < 0.0 else 1.2, -1.2 if side < 0.0 else W * 0.5, 0.0, H, Color(0.8, 0.75, 0.62))   # odalar arası
	paper_lantern(0, H - 0.6, 8.0, Color(1.0, 0.84, 0.6))
	paper_lantern(0, H - 0.6, 12.0, Color(1.0, 0.84, 0.6))
	lamp(-2.0, H - 0.6, 2.5, Color(1.0, 0.82, 0.58), 1.3, 10.0)
	lamp(0, H - 0.6, 10.0, Color(1.0, 0.82, 0.58), 1.1, 10.0, false)
	person("keeper", -3.5, 3.4, 0.0, "Han Sahibi", ["Yolcular ve elçiler hep buradan geçer; kimin kim olduğunu bilirim ama söylemem.", "Bir gece 30 Ryō.", "Büyük köylerin elçileri dün akşam geldi... sessiz ol."])
	person("sitter", 1.6, 3.5, 90.0, "Yolcu", ["Iwa'dan Ame'ye giderken uğradım.", "Kusalılar az konuşur ama her şeyi duyar."], {"floor_sit": true})
	act(-3.5, 1.8, 2.2, "inn_sleep", "[F] Han sahibiyle konuş (yemek, oda)")


## KUSA SİLAH DÜKKÂNI: beton atölye (lekeli duvar, metal raflar), köşede küçük demirci ocağı + örs, duvarda gerçek silah modelleri,
## zincirli orak / kunai varilleri, şifalı ot zehri şişeleri (Çimen Ülkesi otları).
func _kusa_weapon_shop() -> void:
	var W := 10.0
	var D := 10.0
	var H := 3.6
	var con := Color(0.6, 0.58, 0.52)
	var metal := Color(0.4, 0.42, 0.44)
	plain_shell = true
	shell(W, D, H, con, Color(0.42, 0.4, 0.36), false)
	for k in 6:   # duvar lekeleri
		bx(-W * 0.5 + 0.05, rng.randf_range(0.8, 2.6), rng.randf_range(1.0, D - 1.0), 0.02, rng.randf_range(0.5, 1.2), rng.randf_range(0.5, 1.4), con.darkened(0.2))
	counter(0, D - 2.8, 5.0, Color(0.36, 0.3, 0.26))
	for side in [-1.0, 1.0]:   # metal raf çerçeveleri
		bx(side * (W * 0.5 - 0.1), 1.8, D * 0.5 - 0.5, 0.08, 2.6, D - 3.0, metal)
		for q in 3:
			bx(side * (W * 0.5 - 0.3), 0.8 + q * 0.8, D * 0.5 - 0.5, 0.4, 0.05, D - 3.0, metal.lightened(0.05))
	var wids = ["kunai", "tanto", "katana", "musta", "tonfa", "yelpaze"]
	for k in 6:
		var wm = CharacterModel.weapon_mesh(wids[k])
		if wm == null:
			continue
		var mi = MeshInstance3D.new()
		mi.mesh = wm
		room.add_child(mi)
		var side = -1.0 if k < 3 else 1.0
		mi.global_position = L(side * (W * 0.5 - 0.42), 1.75, 2.4 + (k % 3) * 1.8)   # rafın önünde (çerçevenin arkasında kalıyordu)
		mi.rotation = Vector3(0, PI * 0.5 * side, PI * 0.5)
	# demirci ocağı + örs (sağ ön köşe)
	bx(W * 0.5 - 1.2, 0.6, 1.5, 1.6, 1.2, 1.4, Color(0.35, 0.3, 0.28), true)
	gl("box", W * 0.5 - 1.2, 1.25, 1.5, Vector3(0.9, 0.12, 0.7), Color(1.0, 0.45, 0.15))
	bx(W * 0.5 - 1.2, 2.6, 1.5, 0.8, 1.6, 0.8, Color(0.3, 0.28, 0.27))   # baca
	bx(W * 0.5 - 2.8, 0.4, 2.2, 0.5, 0.8, 0.4, Color(0.2, 0.2, 0.22), true)
	bx(W * 0.5 - 2.8, 0.85, 2.2, 0.9, 0.12, 0.35, Color(0.25, 0.25, 0.27))
	# kunai varilleri + zehir şişeleri (tezgâhta)
	for k in 2:
		cy(-W * 0.5 + 1.3 + k * 0.9, 0.45, 1.4, 0.6, 0.9, Color(0.4, 0.3, 0.2))
		for q in 6:
			cy(-W * 0.5 + 1.15 + k * 0.9 + (q % 3) * 0.12, 1.05, 1.35 + (q / 3) * 0.15, 0.04, 0.3, Color(0.7, 0.72, 0.75), 4)
	for k in 6:
		cy(-2.0 + k * 0.7, 1.15, D - 2.6, 0.14, 0.24, [Color(0.36, 0.5, 0.3), Color(0.5, 0.3, 0.45), Color(0.4, 0.42, 0.25)][k % 3], 8)
	lamp(0, H - 0.5, 4.0, Color(1.0, 0.88, 0.7), 1.3, 10.0)
	lamp(W * 0.5 - 1.2, 1.6, 1.5, Color(1.0, 0.5, 0.2), 0.8, 5.0, false)
	person("keeper", 0, D - 1.9, 0.0, "Silahçı", ["Kunai de satarım, zehir de. Çimen Ülkesi'nin otları iyi zehir olur.", "Zincirli orak mı? Kusa'nın en sevdiği silah.", "Bileyi taşı ocağın yanında, kendin bile."])
	act(0, D - 3.6, 2.2, "shop_weapons", "[F] Silahçıyla konuş (alet, silah, zırh)")


## KUSA ECZANESİ (Çimen Ülkesi şifalı otlarla dolu): duvar boyu yüzlerce küçük çekmeceli ilaç dolabı (hyakumi-dansu), tavandan
## kuruyan otlar, havan + terazi, cam kavanozlarda kökler, kaynayan ot kazanı.
func _kusa_pharmacy() -> void:
	var W := 9.0
	var D := 9.0
	var H := 3.4
	var wood := Color(0.42, 0.3, 0.2)
	plain_shell = true
	shell(W, D, H, Color(0.78, 0.74, 0.62), Color(0.42, 0.33, 0.24), false)
	# çekmeceli ilaç dolabı (arka duvar boyunca): 10 x 6 çekmece, pirinç tutamaklar
	bx(0, 1.4, D - 0.3, 7.0, 2.8, 0.5, wood.darkened(0.1), true)
	for r in 6:
		for c in 10:
			bx(-3.15 + c * 0.7, 0.35 + r * 0.42, D - 0.56, 0.64, 0.36, 0.02, wood.lightened(0.08 * ((r + c) % 2)))
			cy(-3.15 + c * 0.7, 0.35 + r * 0.42, D - 0.58, 0.05, 0.02, Color(0.78, 0.62, 0.3), 6, Vector3(90, 0, 0))
	counter(0, D - 2.2, 4.4, wood)
	cy(-1.4, 1.15, D - 2.2, 0.32, 0.2, Color(0.5, 0.5, 0.52))   # havan
	bx(1.2, 1.15, D - 2.2, 0.5, 0.06, 0.06, Color(0.75, 0.62, 0.3))   # terazi
	cy(0.98, 1.1, D - 2.2, 0.18, 0.03, Color(0.75, 0.62, 0.3))
	cy(1.42, 1.1, D - 2.2, 0.18, 0.03, Color(0.75, 0.62, 0.3))
	for k in 8:   # cam kavanozlar (sol duvar rafı)
		cy(-W * 0.5 + 0.35, 0.9 + (k / 4) * 0.7, 2.0 + (k % 4) * 0.6, 0.26, 0.4, Color(0.75, 0.85, 0.8))
		sp(-W * 0.5 + 0.35, 0.85 + (k / 4) * 0.7, 2.0 + (k % 4) * 0.6, Vector3(0.18, 0.18, 0.18), [Color(0.5, 0.36, 0.22), Color(0.4, 0.55, 0.3), Color(0.7, 0.6, 0.4)][k % 3])
	bx(-W * 0.5 + 0.35, 0.65, 2.9, 0.4, 0.04, 2.4, wood)
	bx(-W * 0.5 + 0.35, 1.35, 2.9, 0.4, 0.04, 2.4, wood)
	for k in 10:   # tavandan kuruyan otlar
		var x := -3.6 + k * 0.8
		herb_bundle(x, H - 0.6, 2.4, Color(0.4, 0.5, 0.26))
	# kaynayan ot kazanı (sağ köşe)
	cy(W * 0.5 - 1.0, 0.35, 1.5, 0.9, 0.5, Color(0.3, 0.3, 0.32), 12)
	gl("box", W * 0.5 - 1.0, 0.62, 1.5, Vector3(0.6, 0.02, 0.6), Color(0.55, 0.7, 0.4))
	lamp(0, H - 0.5, 4.0, Color(1.0, 0.94, 0.8), 1.3, 9.0)
	person("keeper", 0, D - 1.5, 0.0, "Eczacı", ["Her çekmecede başka bir ot; Çimen Ülkesi'nin ormanı burada.", "Asker hapını burada kendimiz yaparız.", "Merhem taze, yaraya iyi gelir."])
	act(0, D - 3.0, 2.2, "shop_items", "[F] Eczacıyla konuş (merhem, haplar)")


## İç duvar (x sabit, d0..d1) kapı boşluklarıyla: doors = kapı merkezlerinin d'leri (1.4 m geniş, 2.3 m yüksek, üstü lento)
func wall_x(x: float, d0: float, d1: float, y0: float, h: float, col: Color, doors: Array = [], dw := 1.4) -> void:
	var cuts: Array = doors.duplicate()
	cuts.sort()
	var cur := d0
	for dc in cuts:
		var a0: float = float(dc) - dw * 0.5
		if a0 > cur + 0.05:
			bx(x, y0 + h * 0.5, (cur + a0) * 0.5, 0.18, h, a0 - cur, col, true)
		bx(x, y0 + (h + 2.3) * 0.5, float(dc), 0.18, h - 2.3, dw, col, true)   # lento
		cur = float(dc) + dw * 0.5
	if d1 > cur + 0.05:
		bx(x, y0 + h * 0.5, (cur + d1) * 0.5, 0.18, h, d1 - cur, col, true)


## İç duvar (d sabit, x0..x1) kapı boşluklarıyla: doors = kapı merkezlerinin x'leri
func wall_d(d: float, x0: float, x1: float, y0: float, h: float, col: Color, doors: Array = [], dw := 1.4) -> void:
	var cuts: Array = doors.duplicate()
	cuts.sort()
	var cur := x0
	for dc in cuts:
		var a0: float = float(dc) - dw * 0.5
		if a0 > cur + 0.05:
			bx((cur + a0) * 0.5, y0 + h * 0.5, d, a0 - cur, h, 0.18, col, true)
		bx(float(dc), y0 + (h + 2.3) * 0.5, d, dw, h - 2.3, 0.18, col, true)
		cur = float(dc) + dw * 0.5
	if x1 > cur + 0.05:
		bx((cur + x1) * 0.5, y0 + h * 0.5, d, x1 - cur, h, 0.18, col, true)


## HŌZUKİ-JŌ EFENDİSİNİN DAİRESİ (Blood Prison / Narutopedia): kaleyi Kusagakure yönetir; efendi (aruji: Mui, Mujō) mahkûmların
## chakrasını Tenrō mührüyle tutar. Kutu (Gokuraku no Hako), efendinin odasındaki KİTAPLIĞIN arkasından inilen yer altı laboratuvarında.
## Laboratuvar aynı katta, odanın görünmez yanında (x +40) kurulur: oda sistemi zeminin altına inen oyuncuyu girişe geri atıyor;
## kitaplık oyuncuyu oraya geçirir, laboratuvarın taş merdiveni yukarı (daireye) döner.
func _hozuki_keep() -> void:
	var W := 16.0
	var D := 14.0
	var H := 4.6
	var stone := Color(0.4, 0.38, 0.37)
	var dwood := Color(0.26, 0.17, 0.12)
	var red := Color(1.0, 0.42, 0.14)
	plain_shell = true
	shell(W, D, H, stone, Color(0.3, 0.22, 0.16), false)
	for side in [-1.0, 1.0]:   # taş derz şeritleri + ahşap kiriş dikmeleri
		for k in 5:
			bx(side * (W * 0.5 - 0.05), 0.9 + k * 0.85, D * 0.5, 0.04, 0.05, D, stone.darkened(0.2))
		for k in 4:
			bx(side * (W * 0.5 - 0.12), H * 0.5, 1.5 + k * 3.6, 0.24, H, 0.3, dwood)
		gl("box", side * (W * 0.5 - 0.08), 2.4, 7.0, Vector3(0.03, 1.6, 2.4), Color(0.95, 0.88, 0.72))   # shoji
		for q in 4:
			bx(side * (W * 0.5 - 0.12), 2.4, 5.8 + q * 0.8, 0.05, 1.6, 0.05, dwood)
	for k in 5:
		bx(0, H - 0.15, 1.5 + k * 3.0, W, 0.25, 0.3, dwood)
	# efendinin masası + koltuğu, arkada kızıl fener (hōzuki) arması, mahkûm defteri rafları, kale planı
	bx(0, 0.4, D - 3.0, 3.6, 0.8, 1.3, dwood, true)
	bx(0, 0.82, D - 3.0, 3.8, 0.06, 1.4, dwood.lightened(0.12))
	for k in 5:
		bx(-1.4 + k * 0.4, 0.92, D - 3.0, 0.32, 0.12, 0.4, Color(0.92, 0.88, 0.78))
	bx(0, 0.5, D - 1.6, 1.1, 0.12, 0.9, dwood.darkened(0.2), true)
	bx(0, 1.3, D - 1.15, 1.1, 1.6, 0.14, dwood.darkened(0.2))
	gl("sphere", 0, 3.3, D - 0.4, Vector3(1.4, 1.7, 0.4), red)   # dev kızıl fener arması
	_kj("鬼灯", Vector3(0, 3.3, D - 0.62), 0.5, Color(0.2, 0.08, 0.05))
	shelf(-W * 0.5 + 0.3, 10.0, 3.6, 2.2, 1.0, [Color(0.92, 0.88, 0.78), Color(0.45, 0.32, 0.22), Color(0.7, 0.2, 0.15)])
	bx(-4.5, 2.4, D - 0.08, 2.4, 1.6, 0.05, Color(0.86, 0.8, 0.66))   # kale planı (göl, ada, sur)
	cy(-4.5, 2.4, D - 0.11, 1.2, 0.01, Color(0.4, 0.55, 0.7), 18, Vector3(90, 0, 0))
	cy(-4.5, 2.4, D - 0.12, 0.6, 0.01, Color(0.45, 0.42, 0.38), 14, Vector3(90, 0, 0))
	# KİTAPLIK (gizli merdivenin kapısı)
	bx(5.2, 1.3, D - 0.35, 2.6, 2.6, 0.6, dwood, true)
	for r in 4:
		for k in 7:
			bx(4.1 + k * 0.36, 0.5 + r * 0.6, D - 0.55, 0.22, rng.randf_range(0.3, 0.45), 0.25, [Color(0.55, 0.2, 0.15), Color(0.3, 0.35, 0.25), Color(0.6, 0.52, 0.36)][(k + r) % 3])
	act(5.2, D - 1.4, 1.5, "hozuki_bookcase", "[F] Kitaplığa bak", {"down": true})
	for c in [[-5.0, 4.0], [5.0, 4.0], [-5.0, 9.5]]:
		paper_lantern(c[0], H - 1.0, c[1], red)
	lamp(0, H - 0.6, 6.0, Color(1.0, 0.7, 0.45), 1.6, 12.0)
	lamp(0, H - 0.6, D - 2.0, Color(1.0, 0.6, 0.35), 1.0, 8.0, false)
	# efendi (oyuncu Kusa'nın Osa'sı değilse): Tenrō klanının başı
	var me_master: bool = Kage.is_kage() and Progress.home() == "kusa"   # kale Kusa'nın
	if not me_master:
		var CF = LazyFx.g("ClanFolk")
		var hd: Dictionary = CF.head("kusa", "tenro")
		var nm: String = CF.pname(hd, "tenro") if not hd.is_empty() else "Hōzuki-jō Efendisi"
		person("sitter", 0, D - 1.6, 0.0, nm, ["Bu kale Kusagakure'nindir. Mahkûmların chakrası Tenrō mührümle bağlı.", "Kaçmaya çalışanın bedeni küle döner. Kural kuraldır.", "Burada saklanan şey... seni ilgilendirmez."])
	person("guard", -3.0, 2.0, 0.0, "Kale Muhafızı", ["Efendi seni bekliyordu.", "Mahkûmlar avluda; gün batımında hücrelerine dönerler."])
	# ---------------- YER ALTI LABORATUVARI (aynı kat, x +40): taş oda, mühür dairesi, kaidede kutu, zincirler
	var LX := 40.0
	var lab := Color(0.28, 0.27, 0.27)
	bx(LX, -0.1, 7.0, 16.4, 0.2, 14.4, lab.darkened(0.2), true)                       # zemin
	bx(LX, 6.1, 7.0, 16.4, 0.2, 14.4, lab.darkened(0.3), true)                        # tavan
	for side in [-1.0, 1.0]:
		bx(LX + side * 8.1, 3.0, 7.0, 0.2, 6.0, 14.4, lab, true)
	bx(LX, 3.0, 14.1, 16.4, 6.0, 0.2, lab, true)
	bx(LX, 3.0, -0.1, 16.4, 6.0, 0.2, lab, true)
	for k in 6:   # taş blok derzleri
		bx(LX, 0.6 + k * 0.9, 13.98, 16.0, 0.05, 0.04, lab.darkened(0.25))
	# taş merdiven (yukarı karanlığa çıkar: daireye dönüş)
	for k in 8:
		bx(LX - 5.5, 0.15 + k * 0.3, 1.0 + k * 0.45, 2.4, 0.3 + k * 0.6, 0.45, lab.lightened(0.05))
	bx(LX - 5.5, 4.8, 4.6, 2.6, 2.4, 1.2, Color(0.03, 0.03, 0.03))   # karanlık merdiven ağzı
	act(LX - 5.5, 1.2, 1.6, "hozuki_bookcase", "[F] Merdivenden yukarı çık", {"down": false})
	# mühür dairesi (yerde, kızıl ışıklı halkalar + 8 kol)
	cy(LX, 0.02, 8.0, 7.0, 0.02, Color(0.18, 0.05, 0.04), 40)
	gl("box", LX, 0.03, 8.0, Vector3(0.1, 0.01, 6.6), Color(0.9, 0.2, 0.12))
	gl("box", LX, 0.03, 8.0, Vector3(6.6, 0.01, 0.1), Color(0.9, 0.2, 0.12))
	for k in 24:
		var a := TAU * k / 24.0
		gl("box", LX + cos(a) * 3.3, 0.03, 8.0 + sin(a) * 3.3, Vector3(0.9, 0.01, 0.08), Color(0.85, 0.18, 0.1), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	# kaide + kutu (koyu cilalı ahşap, altın bantlar, mühür kâğıtları), dört köşeden zincir
	bx(LX, 0.5, 8.0, 2.2, 1.0, 2.2, lab.lightened(0.08), true)
	bx(LX, 1.75, 8.0, 1.5, 1.5, 1.5, Color(0.12, 0.08, 0.07), true)
	for yy in [1.2, 2.3]:
		bx(LX, yy, 8.0, 1.56, 0.1, 1.56, Color(0.78, 0.6, 0.25))
	for q in [[0.0, -0.77], [0.77, 0.0], [-0.77, 0.0], [0.0, 0.77]]:
		var rotq := Vector3(0, 90.0 if absf(q[0]) > 0.1 else 0.0, 0)
		bx(LX + q[0], 1.75, 8.0 + q[1], 0.32, 0.9, 0.02, Color(0.95, 0.93, 0.86), false, rotq)
		bx(LX + q[0], 1.6, 8.0 + q[1], 0.06, 0.4, 0.025, Color(0.7, 0.12, 0.1), false, rotq)
	for c in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:   # zincirler: kutunun köşesinden yerdeki dairenin kenarına halka halka iner
		var a3 := Vector3(LX + c[0] * 0.78, 1.3, 8.0 + c[1] * 0.78)
		var e3 := Vector3(LX + c[0] * 3.1, 0.06, 8.0 + c[1] * 3.1)
		var nl := 16
		for q in nl:
			var t3 := (q + 0.5) / nl
			var pq := a3.lerp(e3, t3) + Vector3(0, -sin(t3 * PI) * 0.35, 0)   # hafif sarkma
			if q % 2 == 0:
				bx(pq.x, pq.y, pq.z, 0.16, 0.06, 0.06, Color(0.4, 0.38, 0.36))
			else:
				bx(pq.x, pq.y, pq.z, 0.06, 0.16, 0.06, Color(0.32, 0.3, 0.29))
		bx(e3.x, 0.08, e3.z, 0.4, 0.16, 0.4, Color(0.3, 0.28, 0.27))   # yere çakılı halka
	act(LX, 6.3, 2.2, "hozuki_box", "[F] Kutuya yaklaş")
	lamp(LX, 4.5, 8.0, Color(1.0, 0.45, 0.28), 2.6, 14.0)
	lamp(LX + 5.0, 4.0, 3.0, Color(1.0, 0.6, 0.4), 1.2, 10.0, false)
	for c in [[LX - 6.5, 12.5], [LX + 6.5, 12.5], [LX + 6.5, 2.0]]:
		paper_lantern(c[0], 3.8, c[1], Color(1.0, 0.42, 0.14))
	gl("sphere", LX, 2.7, 8.0, Vector3(0.3, 0.3, 0.3), Color(1.0, 0.4, 0.2))


## KUSAGAKURE HASTANESİ (2026-12-02; kaynak anime ep 431 Karin geçmişi, kusa-card): uzun soluk yeşil-gri koridor, tavanda floresan,
## duvar tutamağı, kapı tabelaları, bekleme bankları; loş koğuş (yeşilimsi karo, beyaz çarşaflı demir yatak, büyük parlak buzlu
## pencere); beyaz önlüklü + beyaz şapkalı hekimlerin tedavi odası; savaş köyü: koğuşlar ve bekleme yeri yaralıyla dolu.
## İki kat: zemin (hol, koridor, koğuş, ilaç deposu, tedavi, ameliyathane, merdiven holü), üst (tıbbi ninja birliği, yoğun bakım).
func _kusa_hospital() -> void:
	_hospital_full("kusa")


## Tam hastane temaları (2026-12-02: büyük köyler de Kusa hastanesinin iki katlı, koridorlu, merdivenli yapısını alır; her köy kendi
## sıvası / karosu / pencere tipi / tabela rengi / konuşmalarıyla). win: frosted (buzlu cam), porthole (Suna yuvarlak lombar),
## slit (Iwa taş yarık), wide (Kumo geniş aydınlık cam)
const HOSP_THEME := {
	"kusa": {"wall": Color(0.8, 0.82, 0.76), "low": Color(0.55, 0.6, 0.52), "tile": Color(0.58, 0.6, 0.54), "acc": Color(0.32, 0.46, 0.3), "win": "frosted",
		"title": "Kusagakure Hekimi", "herb": "Şifalı otlar Çimen Ülkesi'nden; başka yerde bulamazsın.", "doc_war": "Chakra'n yetmiyorsa ısırtmayı denerler, ama ben karşıyım."},
	"konoha": {"wall": Color(0.95, 0.95, 0.93), "low": Color(0.7, 0.8, 0.72), "tile": Color(0.78, 0.76, 0.7), "acc": Color(0.72, 0.16, 0.13), "win": "frosted",
		"title": "Konoha Hastanesi Hekimi", "herb": "Nara ormanının geyik boynuzundan ilaç yapılır; en iyisi bizde.", "doc_war": "Tıbbi ninjanın ilk kuralı: takım ölmeden tıbbi ninja ölmez."},
	"suna": {"wall": Color(0.86, 0.76, 0.62), "low": Color(0.66, 0.54, 0.4), "tile": Color(0.72, 0.6, 0.46), "acc": Color(0.25, 0.45, 0.38), "win": "porthole",
		"title": "Suna Hastanesi Hekimi", "herb": "Çölde su değerli; serumu bile hesapla veririz.", "doc_war": "Zehir mi? Kum köyünde panzehir ustası çoktur."},
	"kiri": {"wall": Color(0.78, 0.82, 0.84), "low": Color(0.42, 0.5, 0.56), "tile": Color(0.5, 0.56, 0.6), "acc": Color(0.2, 0.4, 0.66), "win": "frosted",
		"title": "Kiri Hastanesi Hekimi", "herb": "Deniz yosunu merhemi; yaraya iyi gelir.", "doc_war": "Kanlı Sis günlerinde bu koğuşlar hiç boşalmazdı."},
	"kumo": {"wall": Color(0.95, 0.95, 0.94), "low": Color(0.36, 0.5, 0.72), "tile": Color(0.7, 0.72, 0.76), "acc": Color(0.88, 0.72, 0.15), "win": "wide",
		"title": "Kumo Hastanesi Hekimi", "herb": "Dağ otları rüzgârda kurur; tozunu da yutarsın.", "doc_war": "Kırık kemik mi? Kumo'da bu yaralanma sayılmaz."},
	"iwa": {"wall": Color(0.72, 0.64, 0.54), "low": Color(0.5, 0.36, 0.28), "tile": Color(0.52, 0.46, 0.4), "acc": Color(0.6, 0.24, 0.16), "win": "slit",
		"title": "Iwa Hastanesi Hekimi", "herb": "Kaya tuzu ve maden suyu: Iwa'nın ilacı.", "doc_war": "Patlamadan gelen yaralar en kötüsü."},
}


func _hospital_full(vid: String) -> void:
	var th: Dictionary = HOSP_THEME.get(vid, HOSP_THEME["kusa"])
	var W := 26.0
	var D := 34.0
	var FH := 3.8          # kat yüksekliği
	var H := FH * 2.0
	var wallc: Color = th["wall"]
	var lowc: Color = th["low"]
	var tile: Color = th["tile"]
	var metal := Color(0.62, 0.64, 0.66)
	var sheet := Color(0.96, 0.96, 0.95)
	var wood := Color(0.4, 0.3, 0.22)
	plain_shell = true
	shell(W, D, H, wallc, tile, false)
	# karo derzleri (zemin kat)
	for k in int(W / 0.8):
		bx(-W * 0.5 + k * 0.8, 0.012, D * 0.5, 0.03, 0.01, D, tile.darkened(0.15))
	for k in int(D / 0.8):
		bx(0, 0.013, k * 0.8, W, 0.01, 0.03, tile.darkened(0.15))
	# --- üst kat döşemesi (merdiven boşluğu hariç: x 9.6..13, d 24..33.6)
	bx(-1.8, FH - 0.12, D * 0.5, W - 3.6 + 0.0, 0.24, D, wallc.darkened(0.3), true)        # x -13..9.4
	bx(11.3, FH - 0.12, 12.0, 3.4, 0.24, 24.0, wallc.darkened(0.3), true)                   # x 9.6..13, d 0..24
	bx(11.3, FH - 0.12, 33.8, 3.4, 0.24, 0.4, wallc.darkened(0.3), true)
	bx(-1.8, FH + 0.005, D * 0.5, W - 3.6, 0.01, D, tile.lightened(0.05))
	bx(11.3, FH + 0.005, 12.0, 3.4, 0.01, 24.0, tile.lightened(0.05))
	# --- duvar alt bandı (iki kat, dış duvarlar)
	for fy in [0.0, FH]:
		for side in [-1.0, 1.0]:
			bx(side * (W * 0.5 - 0.04), fy + 0.6, D * 0.5, 0.06, 1.2, D, lowc)
		bx(0, fy + 0.6, D - 0.04, W, 1.2, 0.06, lowc)
	# ================================================================= ZEMİN KAT
	# hol (d 0..8) | duvar d=8 (koridor girişi x -2..2 açık, çift kanat kapı kasası)
	wall_d(8.0, -W * 0.5, W * 0.5, 0.0, FH, wallc, [0.0], 4.0)
	# koridor x -2..2 (d 8..34): iki yan duvar kapılı
	wall_x(-2.0, 8.0, D, 0.0, FH, wallc, [12.0, 27.0])        # sol: koğuş, ilaç deposu
	wall_x(2.0, 8.0, D, 0.0, FH, wallc, [11.0, 19.0, 28.5], 1.4)    # sağ: tedavi, ameliyathane, merdiven holü
	wall_d(21.0, -W * 0.5, -2.0, 0.0, FH, wallc)              # koğuş / depo arası
	wall_d(16.0, 2.0, W * 0.5, 0.0, FH, wallc)                # tedavi / ameliyathane arası
	wall_d(23.0, 2.0, W * 0.5, 0.0, FH, wallc, [5.5], 2.0)    # ameliyathane / merdiven holü (holden de geçiş)
	# koridor duvarı tutamağı + alt bant
	for side in [-1.0, 1.0]:
		bx(side * 1.93, 0.9, (8.0 + D) * 0.5, 0.08, 0.06, D - 8.0, metal)
		bx(side * 1.95, 0.55, (8.0 + D) * 0.5, 0.04, 1.1, D - 8.0, lowc)
	# kapı tabelaları (koridor)
	for q in [[-2.0, 12.0, "病室"], [-2.0, 27.0, "薬局"], [2.0, 11.0, "診察室"], [2.0, 19.0, "手術室"]]:
		var sx: float = 1.0 if float(q[0]) < 0.0 else -1.0
		bx(float(q[0]) + sx * 0.11, 2.55, float(q[1]) + 1.0, 0.03, 0.22, 0.55, Color(0.92, 0.92, 0.88))
		_kj(String(q[2]), Vector3(float(q[0]) + sx * 0.13, 2.55, float(q[1]) + 1.0), 0.16, Color(0.15, 0.15, 0.15))
	# tavan floresanları (iki kat, koridor + odalar)
	for fy in [FH, H]:
		for k in 9:
			gl("box", 0, fy - 0.08, 9.5 + k * 2.8, Vector3(0.3, 0.06, 1.3), Color(0.92, 0.98, 1.0))
	for c in [[-8.0, 2.5], [-8.0, 6.0], [7.0, 2.5], [7.0, 6.0], [-7.5, 11.0], [-7.5, 15.0], [-7.5, 19.0], [-7.5, 25.0], [-7.5, 30.0], [7.5, 11.0], [7.5, 19.5], [7.5, 28.0]]:
		gl("box", c[0], FH - 0.08, c[1], Vector3(1.3, 0.06, 0.3), Color(0.92, 0.98, 1.0))
		gl("box", c[0], H - 0.08, c[1], Vector3(1.3, 0.06, 0.3), Color(0.92, 0.98, 1.0))
	# --- HOL: resepsiyon (sol), bekleme bankları + yaralılar (sağ), acil sedye
	counter(-8.0, 3.0, 4.2, Color(0.82, 0.84, 0.8))
	bx(-8.0, 1.3, 3.42, 4.2, 0.4, 0.04, th["acc"])
	_kj("受付", Vector3(-8.0, 1.3, 3.46), 0.26, Color(0.95, 0.95, 0.9))
	for row in 2:
		for k in 2:
			var bxp := 6.0 + k * 3.4
			var bdp := 2.2 + row * 1.9
			bx(bxp, 0.45, bdp, 3.0, 0.08, 0.5, wood)
			bx(bxp, 0.75, bdp + 0.25, 3.0, 0.5, 0.06, wood)
			for sx in [-1.0, 1.0]:
				bx(bxp + sx * 1.35, 0.22, bdp, 0.08, 0.44, 0.45, metal)
	# acil sedye (yakının yaralıysa burada yatar: KinDrama yatağı L(3.42, 0.73, 6.6))
	bx(3.6, 0.45, 6.6, 2.0, 0.12, 0.95, metal, true)
	bx(3.6, 0.58, 6.6, 1.95, 0.14, 0.9, sheet)
	bx(4.35, 0.7, 6.6, 0.4, 0.12, 0.6, Color(1, 1, 1))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(3.6 + sx * 0.92, 0.22, 6.6 + sz * 0.42, 0.05, 0.44, 0.05, metal)
	# ilan panosu (hol, sol duvar)
	bx(-W * 0.5 + 0.06, 1.9, 6.0, 0.05, 1.2, 1.8, wood)
	for k in 5:
		bx(-W * 0.5 + 0.1, 1.7 + (k % 2) * 0.4, 5.3 + k * 0.32, 0.02, 0.32, 0.26, Color(0.95, 0.93, 0.85))
	plant(-W * 0.5 + 0.7, 0.9)
	plant(W * 0.5 - 0.7, 0.9)
	# --- KOĞUŞ (x -13..-2, d 8..21): iki sıra demir yatak, büyük buzlu pencereler (dış duvar), kalabalık
	var beds: Array = []
	for col in [-10.4, -5.0]:
		for k in 5:
			beds.append(Vector2(col, 9.6 + k * 2.3))
	for bp in beds:
		bx(bp.x, 0.45, bp.y, 2.0, 0.1, 0.95, metal, true)
		bx(bp.x, 0.57, bp.y, 1.95, 0.14, 0.9, sheet.darkened(randf() * 0.05))
		bx(bp.x - 0.75, 0.69, bp.y, 0.4, 0.12, 0.6, Color(1, 1, 1))   # yastık (baş -x)
		bx(bp.x - 1.02, 0.85, bp.y, 0.05, 0.8, 0.95, metal)          # baş demiri
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				bx(bp.x + sx * 0.92, 0.22, bp.y + sz * 0.42, 0.05, 0.44, 0.05, metal)
	for k in 3:   # koğuş pencereleri (ışıklı, dışarı görünmez) — köyün pencere tipiyle
		var pd := 10.5 + k * 4.0
		match String(th["win"]):
			"porthole":   # Suna: kalın kerpiç çerçeveli yuvarlak lombar
				cy(-W * 0.5 + 0.1, 2.1, pd, 1.5, 0.16, lowc, 18, Vector3(0, 0, 90))
				gl("cyl", -W * 0.5 + 0.2, 2.1, pd, Vector3(1.15, 0.04, 1.15), Color(0.95, 0.9, 0.72), Vector3(0, 0, 90))
			"slit":       # Iwa: taşta dar yüksek yarıklar
				for q in 2:
					gl("box", -W * 0.5 + 0.08, 2.2, pd - 0.6 + q * 1.2, Vector3(0.03, 2.4, 0.35), Color(1.0, 0.94, 0.8))
					bx(-W * 0.5 + 0.1, 0.95, pd - 0.6 + q * 1.2, 0.2, 0.12, 0.55, lowc)
			"wide":       # Kumo: neredeyse duvar boyu aydınlık cam
				gl("box", -W * 0.5 + 0.08, 2.0, pd, Vector3(0.03, 2.6, 3.4), Color(0.92, 0.96, 1.0))
				for q in 4:
					bx(-W * 0.5 + 0.12, 2.0, pd - 1.7 + q * 1.13, 0.05, 2.6, 0.08, metal)
			_:
				gl("box", -W * 0.5 + 0.08, 2.1, pd, Vector3(0.03, 2.0, 2.6), Color(0.9, 0.95, 0.96))
				for q in 3:
					bx(-W * 0.5 + 0.12, 2.1, pd - 1.3 + q * 1.3, 0.05, 2.0, 0.08, metal)
				bx(-W * 0.5 + 0.12, 2.1, pd, 0.05, 0.08, 2.6, metal)
	# kalabalık köyün GERÇEK durumuna bağlı (2026-12-02 kullanıcı: "savaş belirli değil"): Kusa savaştaysa koğuş taşar, yer yatakları dolar,
	# konuşmalar cepheyi anlatır; barışta birkaç sıradan hasta
	var war: bool = not (LazyFx.g("WorldRelations").wars_of(vid) as Array).is_empty()
	var w_lines := ["Cepheden getirdiler... yarım bıraktık savaşı.", "Hekim yetişemiyor, herkes bekliyor.", "Yatak yok, koridorda yatanlar var."]
	var p_lines := ["Görevde bileğimi burktum.", "Tıbbi ninjalar iyi bakıyor.", "Yarın taburcu olurum herhalde."]
	var pi := 0
	for bi in beds.size():
		var bp: Vector2 = beds[bi]
		if bi < 4:
			var sick: Dictionary = WorldDay.patient(vid, bi)
			if not sick.is_empty():
				person("patient", bp.x - 0.15, bp.y, -90.0, String(sick["name"]), WorldDay.lines(sick, "hasta"), {"look_extra": WorldDay.dress(sick, "hasta")["look_extra"]})
				continue
		if (war and bi % 3 != 2) or (not war and bi % 4 == 1):
			person("patient", bp.x - 0.15, bp.y, -90.0, "Yaralı Ninja" if war else "Hasta", w_lines if war else p_lines)
			pi += 1
	for k in (3 if war else 0):   # yer yatakları: savaşta koğuş taşar
		var mx := -11.2 + k * 2.6
		bx(mx, 0.05, 20.3, 1.9, 0.1, 0.8, Color(0.75, 0.74, 0.7))
		if k != 1:
			person("patient", mx - 0.15, 20.3, -90.0, "Yaralı Ninja", ["Yatak yok... burası da olur."])
	person("nurse", -7.6, 14.0, 90.0, "Hemşire", ["Yatak kalmadı, yere serin!", "Sargı bezi bitmek üzere."] if war else ["Ziyaret saati akşama kadar.", "Ateşi düştü, iyiye gidiyor."], {"wander_r": 3.0, "look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	# --- İLAÇ DEPOSU (x -13..-2, d 21..34): raflar, şişeler
	shelf(-W * 0.5 + 0.3, 24.5, 4.0, 2.2, 1.0, [Color(0.95, 0.95, 0.95), Color(0.5, 0.75, 0.55), Color(0.8, 0.4, 0.35), Color(0.55, 0.62, 0.8)])
	shelf(-W * 0.5 + 0.3, 30.0, 4.0, 2.2, 1.0, [Color(0.92, 0.9, 0.85), Color(0.6, 0.45, 0.3), Color(0.5, 0.75, 0.55)])
	shelf(-7.5, D - 0.35, 5.0, 2.2, 0.0, [Color(0.95, 0.95, 0.95), Color(0.75, 0.6, 0.4), Color(0.5, 0.6, 0.75)])
	counter(-6.0, 26.0, 3.0, Color(0.82, 0.84, 0.8))
	person("keeper", -6.0, 26.8, 180.0, "Eczacı", [String(th["herb"]), "Asker hapı tükendi, cepheye gitti hepsi." if war else "Asker hapı yeni geldi, rafta."])
	# --- TEDAVİ ODASI (x 2..13, d 8..16): muayene masası, cam dolaplar, serum askıları, beyaz önlüklü hekim
	bx(7.5, 0.45, 12.0, 2.0, 0.9, 0.8, Color(0.85, 0.87, 0.85), true)
	bx(7.5, 0.93, 12.0, 2.0, 0.06, 0.8, sheet)
	for k in 2:   # cam dolaplar (dış duvar)
		bx(W * 0.5 - 0.35, 1.2, 9.6 + k * 1.6, 0.6, 2.4, 1.4, Color(0.85, 0.87, 0.85), true)
		gl("box", W * 0.5 - 0.66, 1.4, 9.6 + k * 1.6, Vector3(0.02, 1.6, 1.2), Color(0.75, 0.88, 0.9))
	for c in [[5.6, 10.0], [9.4, 14.0]]:   # serum askıları
		cy(c[0], 1.0, c[1], 0.05, 2.0, metal, 6)
		bx(c[0], 2.0, c[1], 0.4, 0.04, 0.04, metal)
		bx(c[0] + 0.15, 1.8, c[1], 0.12, 0.25, 0.06, Color(0.85, 0.92, 0.95))
	var doc_lk: Dictionary = LazyFx.g("KageOffice")._civ_look("medic", vid, false)
	doc_lk["top"] = Color(0.95, 0.95, 0.93)   # beyaz önlük (ref ep 431)
	person("nurse", 6.2, 11.0, 90.0, "Hekim", (["Sıradaki!", "Cepheden yine yaralı geldi.", String(th["doc_war"])] if war else ["Sıradaki!", "Dikişler iyi kapanmış.", "Antrenmanda biraz yavaş ol."]), {"look_extra": _whole(doc_lk)})
	person("sitter", 7.5, 12.0, 180.0, "Bandajlı Ninja", ["Kunai saplandı... hâlâ yanıyor."] if war else ["Antrenmanda kolumu kestim, aptalca."])
	act(6.2, 10.2, 1.8, "trainer", "[F] Hekim: tıbbi jutsu öğren", {"kinds": ["hospital"], "title": String(th["title"])})
	# --- AMELİYATHANE (x 2..13, d 16..23): masa, büyük yuvarlak lamba, yeşil karo duvar, alet arabası
	bx(7.5, 0.5, 19.5, 2.2, 1.0, 0.9, metal, true)
	bx(7.5, 1.02, 19.5, 2.1, 0.06, 0.85, Color(0.4, 0.6, 0.55))
	cy(7.5, FH - 0.6, 19.5, 1.2, 0.3, Color(0.9, 0.9, 0.88), 16)
	gl("box", 7.5, FH - 0.78, 19.5, Vector3(0.9, 0.04, 0.9), Color(1.0, 1.0, 0.95))
	bx(W * 0.5 - 0.06, 1.4, 19.5, 0.06, 2.8, 7.0, Color(0.42, 0.6, 0.54))   # yeşil karo duvar
	bx(4.6, 0.5, 18.0, 0.8, 0.06, 0.5, metal)
	bx(4.6, 0.85, 18.0, 0.8, 0.06, 0.5, metal)
	for k in 4:
		bx(4.4 + k * 0.12, 0.9, 18.0, 0.04, 0.02, 0.25, Color(0.85, 0.85, 0.85))
	# --- MERDİVEN HOLÜ (x 2..13, d 23..34): merdiven x 9.8..12.8, d 24 -> 33.4 (3.8 m)
	var st := 16
	for k in st:
		var t := float(k) / st
		var sy := FH * (k + 1) / float(st)
		var sd := 24.0 + 9.4 * t
		bx(11.3, sy * 0.5, sd + 9.4 / st * 0.5, 3.0, sy, 9.4 / st, wallc.darkened(0.12 if k % 2 else 0.05))
	ramp_col(11.3, 24.0, 0.0, 33.4, FH, 3.0)
	bx(9.75, FH * 0.5 + 0.5, 28.7, 0.1, 0.1, 10.4, metal, false, Vector3(rad_to_deg(atan2(FH, 9.4)), 0, 0))   # küpeşte
	bx(9.75, FH + 0.5, 28.7, 0.1, 1.0, 9.6, metal, true)   # üst kat boşluk korkuluğu
	# ================================================================= ÜST KAT (y = FH)
	wall_d(8.0 + 0.0, -W * 0.5, W * 0.5, FH, FH, wallc, [0.0], 4.0)
	wall_x(-2.0, 8.0, D, FH, FH, wallc, [12.0, 25.0])
	wall_x(2.0, 8.0, 23.0, FH, FH, wallc, [14.0])
	wall_d(21.0, -W * 0.5, -2.0, FH, FH, wallc)
	for side in [-1.0, 1.0]:
		bx(side * 1.93, FH + 0.9, (8.0 + D) * 0.5, 0.08, 0.06, D - 8.0, metal)
	# üst hol (d 0..8): bekleme
	for k in 3:
		bx(-6.0 + k * 3.4, FH + 0.45, 3.0, 3.0, 0.08, 0.5, wood)
		bx(-6.0 + k * 3.4, FH + 0.75, 2.75, 3.0, 0.5, 0.06, wood)
	# TIBBİ NİNJA BİRLİĞİ (x -13..-2, d 8..21): masalar, parşömen rafı, anatomi levhası
	for k in 2:
		bx(-9.0 + k * 4.0, FH + 0.4, 13.0, 2.4, 0.8, 1.1, wood, true)
		bx(-9.0 + k * 4.0, FH + 0.82, 13.0, 2.5, 0.05, 1.2, wood.lightened(0.15))
	shelf(-W * 0.5 + 0.3, 17.0, 5.0, 2.2, 1.0, [Color(0.95, 0.9, 0.75), Color(0.3, 0.46, 0.26), Color(0.85, 0.82, 0.7)])
	bx(-7.5, FH + 2.0, 20.88, 2.0, 1.4, 0.04, Color(0.92, 0.9, 0.82))   # anatomi levhası
	sp(-7.5, FH + 2.2, 20.84, Vector3(0.35, 0.5, 0.02), Color(0.75, 0.45, 0.4))
	person("keeper", -7.0, 11.0, 0.0, "Tıbbi Birlik Başı", ["Chakra kontrolü kusursuz olmalı.", "Bu köyde tıbbi ninja hep eksik." if not war else "Savaş bitmeden ara yok bize."], {"y": FH})
	act(-7.0, 11.8, 1.8, "trainer", "[F] Tıbbi Birlik: tıbbi jutsu öğren", {"kinds": ["hospital"], "title": "Tıbbi Ninja Birliği", "y": FH})
	# YOĞUN BAKIM (x -13..-2, d 21..34)
	for k in 4:
		var yd2 := 23.0 + k * 2.6
		bx(-7.5, FH + 0.45, yd2, 2.0, 0.1, 0.95, metal, true)
		bx(-7.5, FH + 0.57, yd2, 1.95, 0.14, 0.9, sheet)
		bx(-8.25, FH + 0.69, yd2, 0.4, 0.12, 0.6, Color(1, 1, 1))
		cy(-9.2, FH + 1.0, yd2 + 0.5, 0.05, 2.0, metal, 6)
		if k % 2 == 0 and (war or k == 0):
			person("patient", -7.65, yd2, -90.0, "Ağır Yaralı" if war else "Hasta", ["..."], {"y": FH})
	# PERSONEL ODASI (x 2..9.6, d 8..23): uzun masa
	bx(5.8, FH + 0.4, 15.0, 1.4, 0.8, 6.0, wood, true)
	for k in 4:
		bx(4.6, FH + 0.25, 12.8 + k * 1.5, 0.5, 0.5, 0.5, wood.darkened(0.2))
		bx(7.0, FH + 0.25, 12.8 + k * 1.5, 0.5, 0.5, 0.5, wood.darkened(0.2))
	# ışıklar (gölgesiz; tek gölgeli shell spotu)
	for c in [[0.0, 5.0, 0.0], [-7.5, 14.0, 0.0], [7.5, 16.0, 0.0], [0.0, 26.0, 0.0], [-7.5, 16.0, FH], [3.0, 22.0, FH]]:
		lamp(c[0], c[2] + FH - 0.4, c[1], Color(1.0, 0.99, 0.92), 1.1, 9.0, false)
	person("keeper", -8.0, 3.9, 0.0, "Resepsiyon Hemşiresi", ["Yaralı mısın? Sıra var ama bakarız.", "Cepheden yine yaralı geldi..." if war else "Bugün sakin, şükür."], {"look_extra": _whole(LazyFx.g("KageOffice")._civ_look("medic", vid, true))})
	act(-8.0, 2.1, 2.2, "hospital", "[F] Hastane: iyileş (ücretsiz)")
	for c in ([[6.0, 2.2], [9.4, 4.1], [5.0, 4.1]] if war else [[6.0, 2.2]]):
		person("sitter", c[0], c[1] - 0.1, 180.0, "Yaralı" if war else "Bekleyen", ["Sıra ne zaman bize gelecek...", "Kolum hissizleşti."] if war else ["Randevum vardı.", "Sırada bekliyorum."])
	LazyFx.g("KinDrama").ward(self)


func _hospital() -> void:
	var W = 13.0; var D = 13.0; var H = 3.6
	shell(W, D, H, Color(0.97, 0.97, 0.95), Color(0.75, 0.75, 0.72))
	# resepsiyon
	counter(-3.5, 2.8, 3.0, Color(0.85, 0.85, 0.82))
	bx(-3.5, 2.6, 2.8 + 0.42, 3.0, 0.4, 0.04, Color(0.75, 0.25, 0.22))
	# yataklar + perdeler
	for k in 4:
		var d = 4.5 + k * 2.1
		var x = 3.6
		bx(x, 0.45, d, 2.0, 0.12, 0.95, Color(0.55, 0.55, 0.6), true)
		bx(x, 0.58, d, 1.95, 0.14, 0.9, Color(0.97, 0.97, 0.98))
		bx(x + 0.75, 0.7, d, 0.4, 0.12, 0.6, Color(1, 1, 1))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				bx(x + sx * 0.92, 0.22, d + sz * 0.42, 0.05, 0.44, 0.05, Color(0.6, 0.6, 0.65))
		bx(x - 1.3, 1.6, d + 0.9, 0.04, 2.6, 0.04, Color(0.7, 0.7, 0.72))
		bx(x - 1.3, 1.5, d + 0.6, 0.02, 1.8, 0.65, Color(0.78, 0.88, 0.9))
		var sick: Dictionary = WorldDay.patient(String(door.get("vid", WorldDay.village_of(origin))), k)
		if not sick.is_empty():
			person("patient", x - 1.15, d, -90.0, String(sick["name"]), WorldDay.lines(sick, "hasta"), {"look_extra": WorldDay.dress(sick, "hasta")["look_extra"]})
		elif k % 2 == 0:
			person("patient", x - 1.15, d, -90.0, "Hasta", ["Bir görevde kolumu kırdım...", "Tıbbi ninjalar mucize yaratıyor."])
	shelf(-W * 0.5 + 0.3, 8.5, 4.0, 1.6, 1.0, [Color(0.95, 0.95, 0.95), Color(0.5, 0.75, 0.55), Color(0.8, 0.4, 0.35)])
	for k in 3:
		plant(-W * 0.5 + 0.6 + k * 0.0, 4.5 + k * 0.0)
	lamp(0, H - 0.5, 3.5, Color(0.95, 0.98, 1.0), 1.4, 12.0)
	lamp(0, H - 0.5, 9.5, Color(0.95, 0.98, 1.0), 1.4, 12.0)
	person("keeper", -3.5, 3.6, 0.0, "Resepsiyon Hemşiresi", ["Yaralı mısın? Hemen bakalım.", "Lütfen koridorda koşmayın!"])
	person("nurse", 0.5, 7.0, 90.0, "Tıbbi Ninja", ["Chakra dolaşımın düzgün.", "Dinlenmen lazım."], {"wander_r": 3.0})
	act(-3.5, 1.9, 2.2, "hospital", "[F] Hastane: iyileş (ücretsiz)")
	act(0.5, 6.0, 1.8, "trainer", "[F] Tıbbi ninja: tıbbi jutsu öğren", {"kinds": ["hospital"], "title": "Tıbbi Ninja Eğitmeni"})
	LazyFx.g("KinDrama").ward(self)   # yaralı yakının bu hastanede yatıyorsa yatağında


func _home(player_home: bool) -> void:
	var W = 8.0 + rng.randf_range(-1.0, 1.0); var D = 8.0 + rng.randf_range(-1.0, 1.5); var H = 3.0
	var walls = [Color(0.94, 0.9, 0.8), Color(0.9, 0.86, 0.74), Color(0.96, 0.93, 0.86)]
	var kusa_home := _door_vid() == "kusa"
	if kusa_home:   # ref ep 431 (Karin'in evi): eski, koyu, yeşilimsi ahşap tahta duvar ve zemin
		walls = [Color(0.42, 0.42, 0.33), Color(0.38, 0.39, 0.31), Color(0.45, 0.44, 0.35)]
	shell(W, D, H, walls[rng.randi() % walls.size()], Color(0.36, 0.33, 0.25) if kusa_home else Color(0.6, 0.45, 0.3), not kusa_home)
	if kusa_home:
		_kusa_planks(W, D, H)
	# giriş basamağı (genkan) + tatami odası (büyük dört köyde kendi ev kültürü: _home_culture)
	bx(0, 0.06, 1.0, 1.8, 0.12, 1.2, Color(0.45, 0.42, 0.4))
	var hv := _door_vid()
	if hv in ["suna", "kiri", "kumo", "iwa"]:
		_home_culture(hv, W, D, H)
	else:
		_home_japanese(W, D)
	_home_rest(player_home, W, D, H)


## Konoha / Kusa / küçük köy evinin oturma kısmı: tatami, alçak masa, minderler, tokonoma
func _home_japanese(W: float, D: float) -> void:
	tatami(-W * 0.5 + 0.6, 2.6, int(W / 0.95) - 1, 2)
	low_table(0, D * 0.5 + 0.5)
	for k in 4:
		var a = k * PI * 0.5
		cushion(sin(a) * 0.95, D * 0.5 + 0.5 + cos(a) * 0.75, [Color(0.55, 0.2, 0.22), Color(0.2, 0.3, 0.55), Color(0.3, 0.5, 0.3)][k % 3])
	cy(0.2, 0.42, D * 0.5 + 0.5, 0.12, 0.14, Color(0.3, 0.45, 0.35))  # çaydanlık
	# tokonoma: parşömen + vazo
	bx(W * 0.25, 0.1, D - 0.35, 1.6, 0.2, 0.6, Color(0.45, 0.3, 0.18))
	scroll(W * 0.25, 1.6, D - 0.05, 0.0, [Color(0.95, 0.93, 0.86), Color(0.9, 0.85, 0.95)][rng.randi() % 2])
	cy(W * 0.25 + 0.5, 0.4, D - 0.35, 0.2, 0.4, Color(0.3, 0.4, 0.6))
	sp(W * 0.25 + 0.5, 0.75, D - 0.35, Vector3(0.3, 0.35, 0.3), Color(0.85, 0.35, 0.45))


func _home_rest(player_home: bool, W: float, D: float, H: float) -> void:
	# dolap + çekmeceler
	bx(-W * 0.5 + 0.4, 0.8, D - 1.0, 0.7, 1.6, 1.4, Color(0.48, 0.32, 0.19), true)
	for k in 3:
		bx(-W * 0.5 + 0.77, 0.35 + k * 0.5, D - 1.0, 0.02, 0.06, 0.5, Color(0.25, 0.18, 0.1))
	paper_lantern(0, H - 0.6, D * 0.5)
	lamp(0, H - 0.8, D * 0.5, Color(1.0, 0.82, 0.55), 1.2, 9.0)
	if player_home:
		# futon yatak + çalışma masası + bitki (oyuncunun evi)
		bx(W * 0.5 - 1.2, 0.1, 3.0, 1.1, 0.2, 2.1, Color(0.95, 0.95, 0.98), true)
		bx(W * 0.5 - 1.2, 0.22, 2.6, 1.12, 0.06, 1.4, Color(0.25, 0.4, 0.7))
		bx(W * 0.5 - 1.2, 0.24, 3.8, 0.6, 0.12, 0.35, Color(1, 1, 1))
		low_table(-W * 0.5 + 1.2, D - 2.4, 1.0, 0.6)
		bx(-W * 0.5 + 1.2, 0.42, D - 2.4, 0.4, 0.04, 0.3, Color(0.95, 0.93, 0.85))
		plant(W * 0.5 - 0.5, D - 0.6)
		act(W * 0.5 - 1.2, 3.0, 1.6, "bed", "[F] Uyu (sabaha kadar, kaydet)")
		HomeLife.furnish(self, W, D, H)   # eş + ev hayatı sahneleri (mutfak, çift yatak, çocuk futonları)
		act(-W * 0.5 + 1.2, D - 2.4, 1.4, "home_note", "[F] Masadaki notlara bak")
		# örgüt masası: görünür yazı masası (harita, parşömen, mühür, duvarda örgüt sancağı) — kullanıcı: "evde neyde olduğu belli değil"
		var ox = -W * 0.5 + 0.75
		var oz = D - 4.2
		bx(ox, 0.72, oz, 0.7, 0.06, 1.3, Color(0.36, 0.24, 0.15), true)
		for tz in [-0.55, 0.55]:
			bx(ox, 0.35, oz + tz, 0.6, 0.7, 0.06, Color(0.28, 0.19, 0.12))
		bx(ox + 0.02, 0.757, oz, 0.5, 0.008, 0.8, Color(0.88, 0.82, 0.64))   # harita
		bx(ox + 0.05, 0.765, oz - 0.15, 0.06, 0.012, 0.06, Color(0.65, 0.12, 0.1))   # mühür
		bx(ox + 0.1, 0.77, oz + 0.3, 0.05, 0.05, 0.3, Color(0.9, 0.86, 0.72), false, Vector3(90, 0, 0))   # dürülü parşömen
		bx(-W * 0.5 + 0.06, 1.75, oz, 0.03, 1.0, 0.7, Color(0.18, 0.16, 0.2))   # duvarda örgüt sancağı
		bx(-W * 0.5 + 0.08, 1.8, oz, 0.01, 0.3, 0.3, Color(0.8, 0.2, 0.15))
		act(ox + 0.6, oz, 1.4, "org_table", "[F] Örgüt masası (kur / yönet)")
		# akademiye başlamamış çocukların evde yaşar (mezun olunca dost kaydına geçip köyde gezerler)
		var ki = 0
		for kid in Game.profile.get("children", []):
			if kid.get("grad", false) or LazyFx.g("KidLife").stage(kid) == "bebek" or LazyFx.g("KidLife").at_school(kid):
				continue   # bebek beşikte; akademi öğrencisi gündüz okulda
			var fem = String(kid.get("gender", "m")) == "f"
			person("kid", -1.4 + ki * 1.1, 3.2 + (ki % 2) * 0.8, 0.0, String(kid["name"]),
				["%s! Bugün ne yaptın? Bana da shuriken atmayı öğret!" % ("Anne" if String(Game.profile.get("gender", "m")) == "f" else "Baba"),
				"Büyüyünce senin gibi ninja olacağım!", "Akademiye ne zaman başlayacağım?" if not fem else "Saçımı senin gibi yapar mısın?"], {"wander_r": 1.2, "look_extra": LazyFx.g("KidLife").look(kid, "child")})
			ki += 1
	else:
		var fam = rng.randi_range(1, 3)
		person("sitter", 0.95, D * 0.5 + 0.5, 90.0, "Ev Sahibi", ["Hoş geldin! Çay ister misin?", "Ninjalar köyü koruduğu için huzurluyuz.", "Oğlum da akademiye gidiyor."], {"floor_sit": true})
		if fam > 1:
			person("sitter", -0.95, D * 0.5 + 0.5, -90.0, "", [], {"floor_sit": true})
		if fam > 2:
			person("kid", 1.5, 3.0, 0.0, "", [], {"wander_r": 1.5})


## Odanın içinde başka bir noktaya geç (ör. Naka Tapınağı'nın gizli salonu): kararıp açılır, duvar-geçme koruması sıfırlanır
func goto_local(x: float, d: float, yaw_deg: float, title := "") -> void:
	if busy or inside == "":
		return
	busy = true
	await _fade(1.0)
	_teleport(L(x, 0.05, d), yaw_deg)
	_safe.clear()
	_room_for_cam.call_deferred()
	await _fade(0.0)
	if title != "":
		title_lbl.text = title
		var tw = create_tween()
		tw.tween_property(title_lbl, "modulate:a", 1.0, 0.3)
		tw.tween_interval(1.4)
		tw.tween_property(title_lbl, "modulate:a", 0.0, 0.6)
	busy = false


## Uchiha yelpazesi (uchiwa) arması: üstü kırmızı, altı beyaz daire + sap. Yatay ince şeritlerle (daire kirişleri) çizilir.
func _uchiwa(x: float, y: float, d: float, r: float, face_side := 0.0) -> void:
	var n = 12
	for k in n:
		var yy = r * (1.0 - (k + 0.5) / n)
		var w = 2.0 * sqrt(maxf(0.0, r * r - yy * yy))
		var hh = r / n + 0.004
		if face_side == 0.0:
			bx(x, y + yy, d, w, hh, 0.04, Color(0.78, 0.1, 0.1))
			bx(x, y - yy, d, w, hh, 0.04, Color(0.96, 0.95, 0.92))
		else:
			bx(x, y + yy, d, 0.04, hh, w, Color(0.78, 0.1, 0.1))
			bx(x, y - yy, d, 0.04, hh, w, Color(0.96, 0.95, 0.92))
	if face_side == 0.0:
		bx(x, y - r - r * 0.35, d, r * 0.22, r * 0.7, 0.05, Color(0.35, 0.22, 0.14))
	else:
		bx(x, y - r - r * 0.35, d, 0.05, r * 0.7, r * 0.22, Color(0.35, 0.22, 0.14))


## Yılan Ustasının yer altı laboratuvarı (Yılan Yolu): mum ışıklı taş dehliz -> deney salonu. Yeşil parlayan numune
## tüpleri (içinde karanlık siluetler), taş ameliyat masası, parşömen ve kavanoz rafları, tavandan sarkan deri değiştirmiş
## yılan kabukları, dipte çöreklenmiş taş yılan sunağı; usta masasının başında.
func _snake_lab() -> void:
	var W = 14.0; var D = 30.0; var H = 5.5
	var stone = Color(0.24, 0.22, 0.27)
	bx(0, -0.1, D * 0.5, W + 1.0, 0.2, D + 1.0, Color(0.2, 0.19, 0.22), true)
	for i in 7:
		for j in 15:
			bx(-W * 0.5 + (i + 0.5) * W / 7.0, 0.005, (j + 0.5) * D / 15.0, W / 7.0 - 0.05, 0.01, D / 15.0 - 0.05, Color(0.22, 0.21, 0.24).darkened(rng.randf_range(0.0, 0.15)))
	bx(-W * 0.5 - 0.3, H * 0.5, D * 0.5, 0.6, H, D + 0.6, stone, true)
	bx(W * 0.5 + 0.3, H * 0.5, D * 0.5, 0.6, H, D + 0.6, stone, true)
	bx(0, H * 0.5, D + 0.3, W + 1.2, H, 0.6, stone, true)
	bx(0, H * 0.5, -0.3, W + 1.2, H, 0.6, stone, true)
	bx(0, H + 0.2, D * 0.5, W + 1.2, 0.4, D + 1.2, stone.darkened(0.3), true)
	for k in 10:   # kemer kaburgaları
		var d = 1.5 + k * 3.0
		for sx in [-1.0, 1.0]:
			bx(sx * (W * 0.5 - 0.25), H * 0.5, d, 0.5, H, 0.6, stone.lightened(0.05))
		bx(0, H - 0.25, d, W, 0.5, 0.6, stone.lightened(0.05))
	act(0, 0.9, 1.8, "exit", "[F] Yukarı çık")
	# mumlu duvar rafları
	for k in 8:
		var d = 3.0 + k * 3.2
		for sx in [-1.0, 1.0]:
			bx(sx * (W * 0.5 - 0.5), 1.2, d, 0.4, 0.08, 0.9, Color(0.3, 0.22, 0.15))
			cy(sx * (W * 0.5 - 0.5), 1.38, d, 0.08, 0.28, Color(0.92, 0.9, 0.82))
			gl("sphere", sx * (W * 0.5 - 0.5), 1.6, d, Vector3(0.07, 0.12, 0.07), Color(1.0, 0.75, 0.35))
		if k % 2 == 0:
			lamp(0, 3.2, d, Color(0.85, 0.65, 0.4), 0.9, 8.0)
	# numune tüpleri (iki sıra), içinde karanlık siluetler
	for k in 5:
		var d = 11.0 + k * 3.0
		for sx in [-1.0, 1.0]:
			var x = sx * 4.3
			cy(x, 0.15, d, 1.5, 0.3, Color(0.25, 0.25, 0.28))
			cy(x, 3.3, d, 1.5, 0.3, Color(0.25, 0.25, 0.28))
			gl("cyl", x, 1.75, d, Vector3(1.25, 2.9, 1.25), Color(0.22, 0.62, 0.4))
			# içteki karanlık silüet camın koridora bakan yüzünde (cam opak parlak: içine konunca görünmüyordu)
			var fx = x - sx * 0.64
			gl("box", fx, 1.5, d, Vector3(0.02, 1.2, 0.34), Color(0.06, 0.16, 0.1))
			gl("sphere", fx, 2.3, d, Vector3(0.02, 0.34, 0.3), Color(0.06, 0.16, 0.1))
			gl("box", fx, 1.7, d, Vector3(0.02, 0.12, 0.7), Color(0.06, 0.16, 0.1))
			for q in 3:   # kabarcıklar
				gl("sphere", fx - sx * 0.01, 0.9 + q * 0.7, d + 0.35 - q * 0.2, Vector3(0.02, 0.08, 0.08), Color(0.6, 1.0, 0.75))
		lamp(0, 2.0, d, Color(0.4, 1.0, 0.6), 0.7, 6.0)
	# taş ameliyat masası + aletler
	bx(0, 0.85, 8.0, 2.4, 0.18, 1.1, Color(0.5, 0.5, 0.52), true)
	for sx in [-1.0, 1.0]:
		bx(sx * 1.0, 0.42, 8.0, 0.25, 0.84, 0.9, Color(0.38, 0.38, 0.4))
	for k in 4:
		bx(-0.6 + k * 0.4, 0.96, 7.5, 0.06, 0.02, 0.3, Color(0.8, 0.82, 0.85))
	# parşömen/kavanoz rafları
	shelf(-W * 0.5 + 0.4, 25.0, 4.0, 2.4, 1.0, [Color(0.75, 0.68, 0.5), Color(0.55, 0.75, 0.5), Color(0.6, 0.4, 0.55)])
	shelf(W * 0.5 - 0.4, 25.0, 4.0, 2.4, -1.0, [Color(0.4, 0.7, 0.45), Color(0.75, 0.68, 0.5), Color(0.45, 0.4, 0.5)])
	# tavandan sarkan yılan kabukları
	for k in 4:   # ince, soluk, kıvrık deri şeritleri
		var x = -3.0 + k * 2.0
		for q in 7:
			bx(x + sin(q * 0.8 + k) * 0.12, H - 0.35 - q * 0.32, 4.5 + k * 0.5, 0.09, 0.34, 0.015, Color(0.78, 0.76, 0.66).darkened(q * 0.03), false, Vector3(0, 0, sin(q * 1.3) * 10.0))
	# dipte çöreklenmiş taş yılan sunağı + mor ışık
	for k in 4:
		cy(0, 0.3 + k * 0.45, D - 2.2, 3.8 - k * 0.7, 0.45, Color(0.42, 0.38, 0.48))
	sp(0, 2.4, D - 2.6, Vector3(0.9, 0.7, 1.3), Color(0.45, 0.41, 0.5))
	for sx in [-1.0, 1.0]:
		gl("sphere", sx * 0.35, 2.55, D - 3.2, Vector3(0.18, 0.1, 0.1), Color(1.0, 0.82, 0.12))
	lamp(0, 3.5, D - 3.0, Color(0.7, 0.35, 1.0), 1.4, 10.0)
	# usta masasının başında
	bx(0, 0.8, D - 6.0, 3.0, 0.12, 1.3, Color(0.3, 0.2, 0.13), true)
	bx(0, 0.87, D - 6.0, 2.2, 0.02, 0.9, Color(0.86, 0.8, 0.64))
	var pid = String(door.get("path", "yilan"))
	var M: Dictionary = LegendPaths.PATHS.get(pid, {}).get("mentor", {})
	person("keeper", 0, D - 4.8, 180.0, "%s\n%s" % [M.get("name", "Usta"), M.get("title", "")], ["Merak... ne güzel bir koku.", "Yılanlar bedelini ödeyene sırrını açar."], {"look_extra": M.get("look", {})})
	act(0, D - 7.6, 2.4, "path_mentor", "[F] %s ile konuş" % String(M.get("title", "Usta")), {"path": pid})


## Kaçak sığınağı (mağara): ortada ateş çukuru ve yer yatakları; duvar oyuklarında kara pazar tezgâhları (fenerli),
## dipte simsarın masası (harita, Bingo Kitabı sayfaları); çalıntı sandıklar, kurutulan av, su küpü. Kaçaklar ateş başında.
## Kaçak Sığınağı (büyük mağara): dar giriş tüneli -> geniş kaya salonu (doğal sütunlar, sarkıtlar, iplerle sarkan fenerler),
## ortada gerçek alevli kamp ateşi + kütük banklar, sol duvarda tenteli kara pazar tezgâhları, sağda yatakhane + erzak,
## dipte yükseltilmiş kürsüde Yeraltı Simsarı (bacaklı masa, Bingo panosu). Kaya süsleri duvarın DIŞINA konur (en çok ~1.7 m taşar),
## NPC/tezgâhlar duvardan en az 3 m içeride: kimse kayanın içinde durmaz.
const CAVE_W := 30.0
const CAVE_D := 52.0
const CAVE_H := 13.0
func _rogue_hideout() -> void:
	var W = CAVE_W; var D = CAVE_D; var H = CAVE_H
	var rock = Color(0.33, 0.31, 0.3)
	var rock_d = Color(0.24, 0.22, 0.22)
	var wood = Color(0.42, 0.29, 0.18)
	var wood_d = Color(0.3, 0.2, 0.12)
	var cloth = [Color(0.45, 0.16, 0.16), Color(0.2, 0.25, 0.35), Color(0.32, 0.3, 0.22), Color(0.3, 0.18, 0.32)]
	# ---- zemin, duvar ve tavan çarpışması
	bx(0, -0.1, D * 0.5, W + 4.0, 0.2, D + 4.0, Color(0.27, 0.25, 0.23), true)
	for i in 70:   # zeminde açık/koyu toprak lekeleri
		bx(rng.randf_range(-W * 0.45, W * 0.45), 0.003, rng.randf_range(1.0, D - 1.0), rng.randf_range(1.5, 4.0), 0.006, rng.randf_range(1.5, 4.0),
			Color(0.27, 0.25, 0.23).lightened(rng.randf_range(-0.05, 0.04)), false, Vector3(0, rng.randf_range(0, 90), 0))
	bx(-W * 0.5 - 0.5, H * 0.5, D * 0.5, 1.0, H, D + 2.0, rock, true)
	bx(W * 0.5 + 0.5, H * 0.5, D * 0.5, 1.0, H, D + 2.0, rock, true)
	bx(0, H * 0.5, D + 0.5, W + 2.0, H, 1.0, rock, true)
	bx(0, H * 0.5, -0.6, W + 2.0, H, 1.0, rock, true)
	bx(0, H + 0.5, D * 0.5, W + 2.0, 1.0, D + 2.0, rock_d, true)
	# ---- giriş tüneli: ilk 8 m yalnız 8 m genişlik (iki yanda kaya kütlesi, çarpışmalı)
	for side in [-1.0, 1.0]:
		bx(side * (4.0 + (W * 0.5 - 4.0) * 0.5), H * 0.5, 4.0, W * 0.5 - 4.0, H, 8.0, rock, true)
		for k in 26:   # tünel duvarı kaya yumrularıyla kaplı (düz kutu görünmesin)
			var ts = rng.randf_range(1.8, 3.2)
			sp(side * (4.0 + ts * 0.5 - rng.randf_range(0.5, 0.9)), rng.randf_range(0.4, 5.6), rng.randf_range(0.0, 8.0), Vector3(ts, ts * rng.randf_range(0.8, 1.3), ts), rock.darkened(rng.randf() * 0.25), 7)
		sp(side * 9.0, 4.0, 8.3, Vector3(9.0, 9.0, 1.4), rock.darkened(0.1), 7)   # tünel ağzının salon tarafı
	bx(0, 5.8, 4.0, 8.0, 0.6, 8.0, rock_d, true)   # tünel tavanı (salon tavanından alçak)
	for k in 6:
		sp(rng.randf_range(-3.5, 3.5), 5.4, rng.randf_range(0.5, 7.5), Vector3(rng.randf_range(1.2, 2.2), 0.8, rng.randf_range(1.2, 2.2)), rock_d, 6)
	gl("box", 0, 1.8, -0.05, Vector3(4.2, 3.6, 0.05), Color(0.95, 0.9, 0.75))   # dışarıdan gün ışığı
	act(0, 0.9, 1.8, "exit", "[F] Dışarı çık")
	# örgüt masası salonun ortasında, görünür masa + harita (eskiden giriş tünelinde görünmez bir noktaydı: kullanıcı "yönetim kısmı yok")
	bx(0, 0.75, 13.5, 2.4, 0.1, 1.2, wood, true)
	for tx in [-1.05, 1.05]:
		for tz in [-0.5, 0.5]:
			bx(tx, 0.35, 13.5 + tz, 0.1, 0.7, 0.1, wood_d)
	bx(0, 0.81, 13.5, 1.6, 0.012, 0.9, Color(0.86, 0.8, 0.62))
	bx(0.3, 0.83, 13.4, 0.08, 0.04, 0.08, Color(0.6, 0.15, 0.12))
	act(0, 12.6, 1.8, "org_table", "[F] Örgüt masası (yönetim)")
	# kendi örgütün varsa üyeleri sığınakta (kayıttaki gerçek kişiler)
	var PO = LazyFx.g("PlayerOrg")
	if PO.exists():
		var oms: Array = PO.members().slice(0, 6)
		for oi in oms.size():
			var op: Dictionary = oms[oi]
			var olk: Dictionary = WorldPeople.look_of(op).duplicate()
			olk["whole"] = true
			person("guard", -3.0 + (oi % 3) * 3.0, 9.0 + int(oi / 3) * 2.2, 180.0, String(op["name"]), ["..."], {"look_extra": olk})
	# ---- salon duvarları: kaya yumruları duvarın dışında merkezli (içeri en çok ~1.7 m taşar)
	for i in 150:
		var side = -1.0 if i % 2 == 0 else 1.0
		var s = rng.randf_range(2.4, 4.4)
		sp(side * (W * 0.5 + s * 0.5 - rng.randf_range(0.6, 1.7)), rng.randf_range(0.6, H - 0.5), rng.randf_range(8.0, D), Vector3(s, s * rng.randf_range(0.8, 1.4), s), rock.darkened(rng.randf() * 0.3), 7)
	for i in 50:   # arka duvar
		var s2 = rng.randf_range(2.4, 4.2)
		sp(rng.randf_range(-W * 0.5, W * 0.5), rng.randf_range(0.6, H - 0.5), D + s2 * 0.5 - rng.randf_range(0.6, 1.4), Vector3.ONE * s2, rock.darkened(rng.randf() * 0.3), 7)
	# ---- tavan: kubbe kayaları + sarkıtlar
	for i in 40:
		sp(rng.randf_range(-W * 0.5, W * 0.5), H - rng.randf_range(0.0, 0.8), rng.randf_range(8.0, D), Vector3(rng.randf_range(3.0, 6.0), 2.0, rng.randf_range(3.0, 6.0)), rock_d.darkened(rng.randf() * 0.2), 7)
	for i in 34:
		var tx = rng.randf_range(-W * 0.45, W * 0.45)
		var tz = rng.randf_range(10.0, D - 2.0)
		var tl = rng.randf_range(1.2, 3.4)
		sp(tx, H - 0.4 - tl * 0.5, tz, Vector3(rng.randf_range(0.35, 0.7), tl, rng.randf_range(0.35, 0.7)), rock.darkened(0.15), 5)   # sarkıt
		sp(tx, H - 0.5 - tl, tz, Vector3(0.15, 0.4, 0.15), rock.lightened(0.05), 4)   # sivri uç
	# ---- doğal taş sütunlar (çarpışmalı)
	for c in [[-4.6, 16.0], [6.2, 19.0], [-4.6, 37.0], [6.6, 39.5]]:   # pazar koridorunu (x<-7) ve ateş çemberini kapatmasın
		var px: float = c[0]; var pz: float = c[1]
		for k in 6:
			var yy = k * H / 5.0
			var w2 = 1.6 + absf(k - 2.5) * 0.45   # ortası ince, tavana ve zemine doğru genişler
			sp(px + rng.randf_range(-0.2, 0.2), yy, pz + rng.randf_range(-0.2, 0.2), Vector3(w2, H / 4.0, w2), rock.darkened(rng.randf() * 0.2), 7)
		var cc = CollisionShape3D.new()
		var csh = CylinderShape3D.new()
		csh.radius = 0.95
		csh.height = H
		cc.shape = csh
		cc.position = L(px, H * 0.5, pz)
		body.add_child(cc)
	# ---- iplerle sarkan kâğıt fenerler (koridor boyunca)
	for k in 7:
		for sx in [-1.0, 1.0]:
			var fx = sx * 3.2
			var fz = 10.0 + k * 5.5
			var fy = rng.randf_range(4.0, 5.0)
			bx(fx, (fy + H) * 0.5 + 0.3, fz, 0.03, H - fy - 0.6, 0.03, Color(0.25, 0.2, 0.15))
			paper_lantern(fx, fy, fz, Color(1.0, 0.6, 0.28) if (k + int(sx)) % 3 else Color(1.0, 0.35, 0.25))
	# ---- kamp ateşi (salonun ortası)
	var FZ = 23.0
	for k in 10:
		var a = TAU * k / 10.0
		sp(cos(a) * 1.25, 0.18, FZ + sin(a) * 1.25, Vector3(0.6, 0.38, 0.55), Color(0.42, 0.4, 0.38).darkened(rng.randf() * 0.2), 6)
	bx(0, 0.03, FZ, 1.9, 0.05, 1.9, Color(0.12, 0.1, 0.09))   # kül
	for k in 4:   # çapraz yığılmış kütükler
		cy(0, 0.28 + k * 0.05, FZ, 0.24, 1.7, Color(0.36, 0.24, 0.14).darkened(k * 0.05), 7, Vector3(0, k * 45.0, 75.0 + k * 8.0))
	gl("sphere", 0, 0.2, FZ, Vector3(1.2, 0.25, 1.2), Color(1.0, 0.42, 0.1))   # kor yatağı
	_cave_fire(0, 0.3, FZ, 1.0)
	lamp(0, 1.6, FZ, Color(1.0, 0.55, 0.22), 2.6, 16.0)
	for k in 4:   # banklar: ateşin çevresinde teğet duran yontma kalas + iki kütük ayak
		var a2 = TAU * k / 4.0 + 0.4
		var lx = cos(a2) * 3.4
		var lz = FZ + sin(a2) * 3.4
		var yaw = rad_to_deg(a2) + 180.0   # kalasın uzun ekseni (yerel z) çembere teğet
		bx(lx, 0.42, lz, 0.5, 0.12, 2.2, wood, false, Vector3(0, yaw, 0))   # çarpışmasız: oturan kişiyi tepesine itip havada oturtuyordu
		for e in [-0.75, 0.75]:
			cy(lx - sin(a2) * e, 0.18, lz + cos(a2) * e, 0.36, 0.36, wood_d, 8)
	# kazan (2026-12-14: kaçağın yemek yeri): ateşin üstünde üç ayaklı sehpaya asılı demir kazan, boş bankta oturup çorba içilir
	for k in 3:
		var at3 = TAU * k / 3.0
		cy(cos(at3) * 0.55, 0.85, FZ + sin(at3) * 0.55, 0.05, 1.8, wood_d, 5, Vector3(-sin(at3) * 17.0, 0, cos(at3) * 17.0))   # ayaklar tepede kazanın üstünde birleşir
	cy(0, 0.95, FZ, 0.34, 0.36, Color(0.16, 0.15, 0.15), 12)
	cy(0, 1.135, FZ, 0.3, 0.02, Color(0.52, 0.38, 0.22), 12)   # çorbanın yüzü
	cy(0, 1.45, FZ, 0.025, 0.62, Color(0.2, 0.19, 0.18), 5)   # sehpanın tepesinden inen asma zinciri
	var sa = TAU * 2 / 4.0 + 0.4   # boş bank (iki kaçak 0. ve 1. bankta)
	act(cos(sa) * 2.2, FZ + sin(sa) * 2.2, 1.6, "rogue_stew", "[F] Kazandan bir kâse çorba (20 Ryō)",
		{"seats": [L(cos(sa) * 3.4, 0.0, FZ + sin(sa) * 3.4)], "seat_face": atan2(cos(sa), -sin(sa))})
	for k in 2:   # iki kaçak banka oturmuş, ateşe bakıyor
		var a3 = TAU * k / 4.0 + 0.4
		person("sitter", cos(a3) * 3.1, FZ + sin(a3) * 3.1, rad_to_deg(a3) - 90.0, "Kaçak", ["Burada kimse geçmişini sormaz.", "Sığınakta ateş küçük yanar; duman ele verir.", "Av ninjaları bu mağarayı hâlâ bulamadı."])
	# ---- kara pazar: sol duvarda tenteli tezgâhlar (Orgs.ROGUE_STALLS)
	var stalls: Array = Orgs.ROGUE_STALLS
	for i in stalls.size():
		var st: Array = stalls[i]
		var sz = 12.5 + i * 7.0
		var cx = -W * 0.5 + 5.6         # tezgâh (duvardan 5.6 m)
		var kx = cx - 1.0               # satıcı tezgâhın hemen arkasında: etkileşim satıcıya bağlanır, önden (≈1.9 m) konuşulabilsin
		var tone: Color = cloth[i % cloth.size()]
		# bacaklı tezgâh: üst tabla + ön pano + 4 bacak
		bx(cx, 1.0, sz, 1.1, 0.08, 3.4, wood, true)
		bx(cx + 0.5, 0.55, sz, 0.06, 0.8, 3.3, wood_d)
		for q in 4:
			cy(cx + (0.45 if q % 2 else -0.45), 0.48, sz + (1.55 if q < 2 else -1.55), 0.1, 0.96, wood_d, 6)
		# tente: arka iki direk + öne eğik kumaş çatı + noren şeritleri
		for q in 2:
			cy(kx - 1.0, 1.5, sz + (1.7 if q else -1.7), 0.14, 3.0, wood_d, 6)
			cy(cx + 0.9, 1.25, sz + (1.7 if q else -1.7), 0.1, 2.5, wood_d, 6)
		bx((kx - 1.0 + cx + 0.9) * 0.5, 2.85, sz, 3.4, 0.06, 3.8, tone, false, Vector3(0, 0, -12))
		for q in 5:
			bx(cx + 1.0, 2.25, sz - 1.4 + q * 0.7, 0.03, 0.75, 0.55, tone.lightened(0.15) if q % 2 else tone)
		paper_lantern(cx + 1.0, 2.0, sz + 1.95, Color(1.0, 0.62, 0.3))
		lamp(cx + 0.5, 2.2, sz, Color(1.0, 0.65, 0.35), 1.0, 7.0)
		_stall_goods(String(st[0]), cx, sz)
		# satıcının arkasında mal sandıkları
		for q in 3:
			bx(kx - 1.3, 0.35 + (q % 2) * 0.7, sz - 1.0 + q * 0.9, 0.7, 0.7, 0.8, wood.darkened(0.1 * q), true)
		person("keeper", kx, sz, 90.0, ["Kara Terzi", "Kara Silahçı", "Kara Parşömenci", "Sözleşme Ustası", "Kara Cerrah"][i % 5],
			["Para peşin, soru yok.", "Ne arıyorsan bende var... fiyatı da var.", "Av-ninjası görürsen bilmiyorum de."])
		act(cx + 1.4, sz, 2.6, String(st[0]), String(st[1]))
	# ---- yatakhane (sağ duvar): palet üstünde şilte + yastık + battaniye, aralarında perde bölmeler
	for k in 5:
		var bz = 12.0 + k * 3.0
		var bxx = W * 0.5 - 3.6
		bx(bxx, 0.12, bz, 2.4, 0.24, 1.3, wood_d, true)                       # palet
		bx(bxx, 0.3, bz, 2.2, 0.14, 1.1, Color(0.86, 0.82, 0.72))           # şilte
		bx(bxx + 0.85, 0.42, bz, 0.4, 0.12, 0.8, Color(0.92, 0.9, 0.85))    # yastık
		bx(bxx - 0.35, 0.39, bz, 1.4, 0.06, 1.12, cloth[(k + 1) % cloth.size()])   # battaniye
		if k < 4:
			bx(bxx, 1.0, bz + 1.5, 2.6, 2.0, 0.04, Color(0.5, 0.42, 0.32))   # perde bölme
			cy(bxx - 1.3, 1.1, bz + 1.5, 0.08, 2.2, wood_d, 5)
	lamp(W * 0.5 - 4.0, 2.4, 18.0, Color(1.0, 0.6, 0.3), 0.8, 7.0)
	# ---- erzak: sandık + fıçı yığınları, silah askısı
	for k in 7:
		var ez = 30.0 + (k % 4) * 1.1
		bx(W * 0.5 - 3.2 - (k / 4) * 1.1, 0.45, ez, 0.95, 0.9, 0.95, wood.darkened(rng.randf() * 0.2), true, Vector3(0, rng.randf_range(-8, 8), 0))
	for k in 3:
		cy(W * 0.5 - 5.6, 0.55, 30.5 + k * 1.2, 0.9, 1.1, Color(0.4, 0.27, 0.16), 10)
		cy(W * 0.5 - 5.6, 0.85, 30.5 + k * 1.2, 0.95, 0.06, Color(0.2, 0.2, 0.22), 10)
	bx(W * 0.5 - 3.4, 1.2, 37.5, 0.2, 2.4, 2.6, wood_d)   # silah askısı
	for k in 4:
		bx(W * 0.5 - 3.25, 1.3, 36.6 + k * 0.6, 0.04, 1.9, 0.06, Color(0.75, 0.76, 0.8), false, Vector3(0, 0, 8))
	# ---- Yeraltı Simsarı: dipte yükseltilmiş kürsü
	var BZ = 46.0
	bx(0, 0.25, BZ + 1.5, 11.0, 0.5, 8.0, wood_d, true)
	# kürsüye rampa (oyuncu basamak çıkamaz): 14° eğimli ahşap rampa, üstünde basamak çizgileri
	bx(0, 0.14, BZ - 3.5, 4.0, 0.2, 2.15, wood, true, Vector3(14, 0, 0))
	for k in 3:
		bx(0, 0.1 + k * 0.125 + 0.13, BZ - 4.2 + k * 0.6, 4.02, 0.02, 0.06, wood_d, false, Vector3(14, 0, 0))
	# masa (bacaklı) + üstünde harita, mum, Bingo kâğıtları
	bx(0, 1.28, BZ, 3.0, 0.1, 1.4, wood, true)
	for q in 4:
		cy((1.35 if q % 2 else -1.35), 0.89, BZ + (0.6 if q < 2 else -0.6), 0.12, 0.78, wood_d, 6)
	bx(0, 1.34, BZ, 1.8, 0.02, 1.0, Color(0.86, 0.8, 0.64))
	for k in 3:
		bx(-1.1 + k * 0.5, 1.345, BZ - 0.35, 0.36, 0.01, 0.28, Color(0.95, 0.92, 0.82))
	cy(1.2, 1.45, BZ + 0.4, 0.08, 0.2, Color(0.95, 0.93, 0.85), 6)
	gl("sphere", 1.2, 1.6, BZ + 0.4, Vector3(0.05, 0.09, 0.05), Color(1.0, 0.75, 0.3))
	# sandalye
	bx(0, 0.95, BZ + 1.4, 0.8, 0.08, 0.7, wood)
	bx(0, 1.45, BZ + 1.72, 0.8, 1.0, 0.07, wood)
	for q in 4:
		cy((0.33 if q % 2 else -0.33), 0.72, BZ + 1.4 + (0.28 if q < 2 else -0.28), 0.07, 0.45, wood_d, 5)
	# arkada Bingo panosu: çerçeve + iğnelenmiş aranan kâğıtları (bazılarının üstü kırmızı çarpı)
	var PZ = D - 0.9
	bx(0, 3.0, PZ, 5.6, 3.2, 0.12, wood_d)
	bx(0, 3.0, PZ - 0.07, 5.2, 2.8, 0.02, Color(0.55, 0.45, 0.32))
	for r in 2:
		for c2 in 5:
			var px2 = -2.0 + c2 * 1.0
			var py2 = 3.7 - r * 1.35
			bx(px2, py2, PZ - 0.09, 0.8, 1.05, 0.01, Color(0.93, 0.9, 0.8))
			bx(px2, py2 + 0.15, PZ - 0.1, 0.5, 0.45, 0.01, Color(0.35, 0.3, 0.28))   # yüz resmi
			if (r * 5 + c2) % 3 == 0:
				bx(px2, py2, PZ - 0.11, 0.9, 0.06, 0.01, Color(0.8, 0.1, 0.1), false, Vector3(0, 0, 45))
				bx(px2, py2, PZ - 0.11, 0.9, 0.06, 0.01, Color(0.8, 0.1, 0.1), false, Vector3(0, 0, -45))
	for sx in [-1.0, 1.0]:
		paper_lantern(sx * 3.6, 3.2, BZ + 2.5, Color(1.0, 0.55, 0.25))
		bx(sx * 4.6, 2.2, BZ + 3.8, 1.0, 3.6, 0.04, Color(0.4, 0.12, 0.12))   # sancak
	lamp(0, 2.6, BZ, Color(1.0, 0.6, 0.3), 1.4, 9.0)
	person("keeper", 0, BZ + 1.3, 0.0, "Yeraltı Simsarı", ["Kaçaklar için iş hep vardır.", "Ödülü yüksek olanın riski de yüksek.", "Bandını çizdiysen, geri dönüş yok."], {"y": 0.5})
	act(0, BZ - 1.2, 4.2, "rogue_broker", "[F] Yeraltı Simsarı (kaçak işleri, rütbe, dinlen)")
	# iş panosu: simsarın solunda, ayaklı tahta pano; üstünde iğneli iş kâğıtları
	var JX = -7.5
	var JZ = BZ - 1.0
	for sx in [-1.25, 1.25]:
		bx(JX + sx, 1.3, JZ, 0.14, 2.6, 0.14, wood_d, true)
	bx(JX, 1.75, JZ, 2.7, 1.6, 0.08, wood, true)
	bx(JX, 2.6, JZ, 2.9, 0.1, 0.16, wood_d)
	for k in 6:
		var jx = JX - 0.85 + (k % 3) * 0.85
		var jy = 2.15 - (k / 3) * 0.75
		bx(jx, jy, JZ - 0.05, 0.6, 0.62, 0.01, Color(0.9, 0.86, 0.72).darkened((k % 2) * 0.08), false, Vector3(0, 0, (k % 3 - 1) * 4.0))
		bx(jx, jy + 0.12, JZ - 0.056, 0.4, 0.04, 0.005, Color(0.2, 0.15, 0.12))
		bx(jx, jy - 0.02, JZ - 0.056, 0.44, 0.03, 0.005, Color(0.3, 0.25, 0.2))
		bx(jx, jy - 0.14, JZ - 0.056, 0.3, 0.03, 0.005, Color(0.3, 0.25, 0.2))
		sp(jx, jy + 0.27, JZ - 0.07, Vector3(0.06, 0.06, 0.06), Color(0.7, 0.12, 0.1), 6)
	lamp(JX, 3.1, JZ - 1.2, Color(1.0, 0.65, 0.35), 0.8, 6.0)
	act(JX, JZ - 1.3, 2.6, "rogue_board", "[F] İş panosu")
	lamp(0, 6.0, 12.0, Color(0.9, 0.6, 0.4), 0.7, 14.0)   # giriş tarafı genel ışık


## Tezgâhın malı (işine göre)
func _stall_goods(kind: String, cx: float, sz: float) -> void:
	match kind:
		"rogue_tailor":   # katlanmış kumaş yığınları + askıda yelek
			for q in 4:
				for h in 3:
					bx(cx, 1.1 + h * 0.09, sz - 1.2 + q * 0.75, 0.6, 0.08, 0.5, [Color(0.2, 0.2, 0.25), Color(0.5, 0.15, 0.15), Color(0.3, 0.35, 0.28), Color(0.6, 0.55, 0.45)][(q + h) % 4])
			bx(cx - 1.4, 2.0, sz + 1.2, 0.08, 0.9, 0.6, Color(0.38, 0.45, 0.32))
		"rogue_weapons":   # kunai tablası + duvara dayalı kılıçlar
			bx(cx, 1.07, sz - 0.6, 0.7, 0.04, 1.2, Color(0.2, 0.15, 0.1))
			for q in 6:
				bx(cx - 0.15 + (q % 2) * 0.3, 1.1, sz - 1.05 + (q / 2) * 0.4, 0.06, 0.02, 0.3, Color(0.7, 0.72, 0.76))
			for q in 3:
				bx(cx - 0.2, 1.4, sz + 0.5 + q * 0.35, 0.05, 0.8, 0.05, Color(0.78, 0.8, 0.84), false, Vector3(0, 0, 15))
				bx(cx - 0.2, 1.02 + 0.06, sz + 0.5 + q * 0.35, 0.08, 0.2, 0.08, Color(0.15, 0.12, 0.12))
		"rogue_scrolls":   # dikey parşömen rafı + tablada açık parşömenler
			for q in 3:
				for h in 3:
					cy(cx - 0.1, 1.12 + h * 0.13, sz - 1.0 + q * 0.4, 0.12, 0.55, [Color(0.9, 0.85, 0.7), Color(0.75, 0.6, 0.4), Color(0.85, 0.3, 0.25)][(q + h) % 3], 8, Vector3(0, 0, 90))
			bx(cx, 1.05, sz + 0.9, 0.7, 0.01, 0.9, Color(0.93, 0.9, 0.78))
		"rogue_summoner":   # sözleşme parşömenleri: yatay rulolar + açık büyük parşömen
			for q in 4:
				cy(cx, 1.12, sz - 1.2 + q * 0.32, 0.14, 0.7, Color(0.85, 0.8, 0.65), 8, Vector3(0, 0, 90))
			bx(cx, 1.05, sz + 0.8, 0.8, 0.01, 1.0, Color(0.92, 0.88, 0.75))
			bx(cx, 1.06, sz + 0.8, 0.4, 0.01, 0.4, Color(0.6, 0.1, 0.1))
		"rogue_surgeon":   # kavanozlar + alet tablası
			for q in 5:
				gl("cyl", cx - 0.1, 1.2, sz - 1.2 + q * 0.4, Vector3(0.22, 0.3, 0.22), Color(0.45, 0.8, 0.6, 0.85))
				cy(cx - 0.1, 1.37, sz - 1.2 + q * 0.4, 0.24, 0.04, Color(0.3, 0.25, 0.2), 8)
			bx(cx + 0.1, 1.06, sz + 0.9, 0.6, 0.02, 0.8, Color(0.85, 0.85, 0.82))
		_:
			for q in 4:
				bx(cx, 1.18, sz - 0.9 + q * 0.6, 0.4, 0.26, 0.4, Color(0.6, 0.55, 0.45))


## Sürekli yanan kamp ateşi: alev dilleri (eklemeli, sarı->turuncu->kırmızı, yukarı süzülür) + kıvılcımlar. Odaya bağlı (çıkınca silinir)
func _cave_fire(x: float, y: float, d: float, s: float) -> void:
	var p = L(x, y, d)
	var fl = FX.burst(p, {"amount": 36, "life": 0.9, "explosive": 0.0, "tex": FX.tex_flame, "size": 0.95 * s, "radius": 0.35 * s,
		"vmin": 0.6, "vmax": 1.4, "dir": Vector3.UP, "spread": 12.0, "gravity": Vector3(0, 1.2, 0), "damp": 0.5, "smin": 0.6, "smax": 1.1,
		"angle_min": -12.0, "angle_max": 12.0, "scale_curve": [[0.0, 0.5], [0.3, 1.0], [1.0, 0.15]],
		"colors": [Color(1.0, 0.95, 0.6, 0.0), Color(1.0, 0.8, 0.3, 0.95), Color(1.0, 0.45, 0.1, 0.8), Color(0.8, 0.15, 0.05, 0.0)], "parent": room})
	var sk = FX.burst(p + Vector3.UP * 0.3, {"amount": 14, "life": 1.6, "explosive": 0.0, "tex": FX.tex_spark, "size": 0.12 * s, "radius": 0.3 * s,
		"vmin": 1.0, "vmax": 2.6, "dir": Vector3.UP, "spread": 25.0, "gravity": Vector3(0, 0.6, 0), "damp": 0.3,
		"colors": [Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.5, 0.1, 0.0)], "parent": room})
	for e in [fl, sk]:
		if e:
			e.one_shot = false
			e.global_position = p


## Naka Tapınağı (kanon): Uchiha'nın koruyucu tanrısının tapınağı. Ana salonda sağdan yedinci tataminin altında,
## ortasında Sharingan oyulu mühür taşıyla kapatılmış gizli toplantı yeri; orada yalnız belirli dōjutsu ile okunan
## taş tablet durur (Altı Yol'un Bilgesi yazdı; Sharingan/Mangekyō kısmen, Rinnegan tamamen okur).
## Gizli salon odanın yanına (x=+30) kurulur: iç mekân koruması odanın 3 m altını "dışarı" sayar.
const NAKA_X := 30.0
func _naka_shrine() -> void:
	var W = 14.0; var D = 16.0; var H = 5.6
	var wood = Color(0.3, 0.19, 0.12)
	shell(W, D, H, Color(0.82, 0.76, 0.64), Color(0.36, 0.24, 0.15), false)
	# yedi sütun tatami (dört sıra); oyuncu içeri bakarken sağ = +x, yedinci sağdan = en sol sütun
	tatami(-2.85, 4.6, 7, 4)
	# iki sıra kırmızı sütun
	for sx in [-1.0, 1.0]:
		for k in 4:
			cy(sx * 4.8, H * 0.5, 2.5 + k * 3.6, 0.42, H, Color(0.62, 0.12, 0.1), 12)
	# sunak: yükseltilmiş kürsü, arkada büyük uchiwa arması, iki yanda mum ve tütsü, önde sunu tepsileri
	bx(0, 0.25, D - 1.6, 8.0, 0.5, 2.6, wood, true)
	bx(0, 0.52, D - 1.6, 8.2, 0.05, 2.8, wood.lightened(0.15))
	_uchiwa(0, 3.3, D - 0.15, 1.15)
	for sx in [-1.0, 1.0]:
		for k in 3:
			cy(sx * (1.8 + k * 0.5), 0.75, D - 1.2, 0.07, 0.4, Color(0.95, 0.93, 0.85))
			gl("sphere", sx * (1.8 + k * 0.5), 1.0, D - 1.2, Vector3(0.06, 0.1, 0.06), Color(1.0, 0.75, 0.35))
		lamp(sx * 2.4, 1.4, D - 1.4, Color(1.0, 0.7, 0.4), 1.0, 6.0)
		cy(sx * 1.0, 0.62, D - 2.2, 0.35, 0.18, Color(0.55, 0.45, 0.3))   # tütsü kabı
		bx(sx * 0.4, 0.6, D - 2.4, 0.5, 0.06, 0.35, Color(0.7, 0.55, 0.3))   # sunu tepsisi
	# yan duvarlarda Uchiha armaları ve asılı şimenava ipi
	for sx in [-1.0, 1.0]:
		_uchiwa(sx * (W * 0.5 - 0.15), 3.1, D * 0.5, 0.6, sx)
	bx(0, H - 0.6, D - 3.0, 8.0, 0.14, 0.14, Color(0.85, 0.8, 0.6))
	for k in 5:
		bx(-3.2 + k * 1.6, H - 0.95, D - 3.0, 0.08, 0.6, 0.02, Color(0.98, 0.98, 0.98))   # shide kâğıtları
	paper_lantern(-3.0, H - 1.2, 3.0, Color(1.0, 0.75, 0.5))
	paper_lantern(3.0, H - 1.2, 3.0, Color(1.0, 0.75, 0.5))
	lamp(0, H - 0.6, D * 0.5, Color(1.0, 0.8, 0.55), 1.1, 12.0)
	person("keeper", 3.6, D - 3.6, 180.0, "Tapınak Bekçisi", ["Burası klanımızın koruyucu tanrısının yeri.", "Uchiha'nın kökü bu tapınaktan gelir.", "Sessiz ol; ataların burada dinlenir."])
	# sağdan yedinci tatami (en sol sütun, üçüncü sıra): altında mühür taşı
	act(-2.85, 8.4, 1.9, "naka_tatami", "[F] Sağdan yedinci tatami")
	# ---- gizli toplantı salonu (yer altı görünümlü taş oda)
	var X = NAKA_X
	var SW = 12.0; var SD = 15.0; var SH = 4.4
	var stone = Color(0.3, 0.29, 0.3)
	bx(X, -0.1, SD * 0.5, SW + 0.4, 0.2, SD + 0.4, Color(0.25, 0.24, 0.25), true)
	for i in 8:
		for j in 10:
			bx(X - SW * 0.5 + (i + 0.5) * SW / 8.0, 0.005, (j + 0.5) * SD / 10.0, SW / 8.0 - 0.05, 0.01, SD / 10.0 - 0.05,
				Color(0.3, 0.29, 0.3).darkened(rng.randf_range(0.0, 0.18)))
	bx(X - SW * 0.5 - 0.3, SH * 0.5, SD * 0.5, 0.6, SH, SD + 0.6, stone, true)
	bx(X + SW * 0.5 + 0.3, SH * 0.5, SD * 0.5, 0.6, SH, SD + 0.6, stone, true)
	bx(X, SH * 0.5, SD + 0.3, SW + 1.2, SH, 0.6, stone, true)
	bx(X, SH * 0.5, -0.3, SW + 1.2, SH, 0.6, stone, true)
	bx(X, SH + 0.2, SD * 0.5, SW + 1.2, 0.4, SD + 1.2, stone.darkened(0.2), true)
	# duvarlarda kaba taş blok dokusu
	for sx in [-1.0, 1.0]:
		for k in 9:
			for q in 3:
				bx(X + sx * (SW * 0.5 - 0.02), 0.6 + q * 1.4, 0.8 + k * 1.6 + (q % 2) * 0.8, 0.05, 1.3, 1.5, stone.lightened(rng.randf_range(-0.08, 0.1)))
	# giriş: yukarı çıkan taş merdiven
	# merdiven sol köşede, duvara dayalı (girişte kameranın önünü kapatmasın)
	for k in 6:
		bx(X - SW * 0.5 + 1.2, 0.15 + k * 0.3, 2.4 - k * 0.35, 2.0, 0.3 + k * 0.6, 0.35, Color(0.38, 0.36, 0.36), false)
	act(X - SW * 0.5 + 1.2, 3.0, 1.6, "naka_up", "[F] Merdivenden tapınağa çık")
	# meşaleler
	for sx in [-1.0, 1.0]:
		for k in 3:
			var dd = 3.0 + k * 4.5
			bx(X + sx * (SW * 0.5 - 0.15), 2.2, dd, 0.12, 0.5, 0.12, Color(0.25, 0.16, 0.1))
			gl("sphere", X + sx * (SW * 0.5 - 0.2), 2.55, dd, Vector3(0.18, 0.3, 0.18), Color(1.0, 0.6, 0.2))
			lamp(X + sx * (SW * 0.5 - 0.6), 2.6, dd, Color(1.0, 0.62, 0.3), 1.2, 7.0)
	# toplantı minderleri (yarım daire)
	for k in 7:
		var a = PI * (0.15 + 0.7 * k / 6.0)
		cushion(X + cos(a) * 3.6, 8.5 - sin(a) * 2.2, Color(0.35, 0.12, 0.12))
	# TAŞ TABLET: kaba kenarlı dikilitaş, yüzünde oyulmuş yazı sütunları, arkada Uchiha arması
	var tz = SD - 1.6
	bx(X, 0.3, tz, 4.2, 0.6, 1.6, Color(0.34, 0.33, 0.33), true)
	bx(X, 2.6, tz, 3.0, 4.0, 0.55, Color(0.48, 0.47, 0.46), true)
	bx(X, 4.65, tz, 2.6, 0.2, 0.5, Color(0.48, 0.47, 0.46))
	# dikey yazı sütunları: her karakter 2-4 ince oyuk fırça çizgisi (kare ızgara QR kodu gibi duruyordu)
	var ink = Color(0.3, 0.29, 0.29)
	for k in 9:
		var cx = X - 1.2 + k * 0.3
		for q in 11:
			if rng.randf() > 0.88:
				continue
			var cyy = 4.1 - q * 0.29
			for st in rng.randi_range(2, 4):
				var horiz = rng.randf() < 0.5
				var ox = rng.randf_range(-0.06, 0.06); var oy = rng.randf_range(-0.07, 0.07)
				var ln = rng.randf_range(0.07, 0.16)
				bx(cx + ox, cyy + oy, tz - 0.285, ln if horiz else 0.022, 0.022 if horiz else ln, 0.02, ink, false, Vector3(0, 0, rng.randf_range(-25.0, 25.0)))
	# kenarları yontulmuş: köşelerde kırık parçalar
	for e in [[-1.45, 4.5], [1.45, 4.4], [-1.48, 0.9], [1.46, 1.6], [0.0, 4.62]]:
		bx(X + e[0], e[1], tz, 0.25, 0.3, 0.6, Color(0.42, 0.41, 0.4), false, Vector3(0, 0, rng.randf_range(-30.0, 30.0)))
	_uchiwa(X, 3.4, SD - 0.05, 0.9)
	act(X, tz - 1.6, 1.8, "naka_tablet", "[F] Taş tableti oku")


func _teahouse() -> void:
	var W = 10.0; var D = 9.0; var H = 3.2
	shell(W, D, H, Color(0.93, 0.86, 0.72), Color(0.5, 0.36, 0.22))
	counter(0, D - 1.6, 4.0, Color(0.45, 0.3, 0.18))
	# vitrinde renkli dango şişleri
	for k in 6:
		var x = -1.5 + k * 0.6
		bx(x, 1.18, D - 1.6, 0.02, 0.32, 0.02, Color(0.8, 0.7, 0.5))
		for q in 3:
			sp(x, 1.1 + q * 0.09, D - 1.6, Vector3(0.09, 0.09, 0.09), [Color(1.0, 0.75, 0.8), Color(1, 1, 0.95), Color(0.6, 0.85, 0.5)][q])
	for k in 3:
		var d = 2.4 + k * 1.7
		low_table(-2.8, d, 1.2, 0.8)
		cushion(-3.7, d)
		cushion(-1.9, d)
		bench(2.8, d, 1.8)
		if rng.randf() < 0.6 and (k < 2 or not pair_seats.is_empty()):   # son bank: hiç boş bank kalmadıysa boş kalır (arkadaşla yemekte oturacak yer hep olsun)
			person("customer", 2.8, d - 0.35, 0.0, "", [], {"eat_mode": true})
		else:   # boş bank: yan yana iki yer (arkadaşla çay)
			pair_seats.append({"a": L(2.4, 0.05, d - 0.35), "fa": PI, "b": L(3.2, 0.05, d - 0.35), "fb": PI})
	paper_lantern(-2.8, H - 0.6, 3.0, Color(1.0, 0.75, 0.5))
	paper_lantern(2.8, H - 0.6, 5.0, Color(1.0, 0.75, 0.5))
	scroll(-3.5, 1.8, D - 0.05, 0.0, Color(0.95, 0.9, 0.8))
	plant(W * 0.5 - 0.5, D - 0.5)
	lamp(0, H - 0.5, 4.0, Color(1.0, 0.82, 0.6), 1.3, 10.0)
	person("keeper", 0, D - 0.9, 0.0, "Çay Evi Sahibi", ["Üç renkli dango, en sevilenimiz!", "Yeşil çay taze demlendi.", "Görevden döndün mü? Otur biraz."])
	act(0, D - 2.5, 2.2, "teahouse", "[F] Dango ve çay (20 Ryō)")


func _inn() -> void:
	var W = 12.0; var D = 11.0; var H = 3.4
	shell(W, D, H, Color(0.9, 0.84, 0.7), Color(0.48, 0.34, 0.22))
	counter(-3.0, 3.0, 2.8, Color(0.42, 0.28, 0.17))
	bx(-3.0, 1.12, 3.0, 0.5, 0.08, 0.35, Color(0.92, 0.9, 0.85))
	# anahtar panosu
	bx(-3.0, 1.9, 3.0 + 0.9, 1.6, 0.8, 0.04, Color(0.45, 0.3, 0.18))
	for k in 8:
		cy(-3.6 + (k % 4) * 0.4, 1.7 + (k / 4) * 0.35, 3.0 + 0.86, 0.05, 0.12, Color(0.75, 0.62, 0.3))
	# shoji bölmeli misafir odası (sağ): tatami + futon
	tatami(1.0, 4.0, 5, 3)
	for k in 3:
		bx(1.2 + k * 1.6, 0.12, 6.0, 0.9, 0.12, 2.0, Color(0.95, 0.95, 0.98))
		bx(1.2 + k * 1.6, 0.2, 5.5, 0.92, 0.05, 1.2, [Color(0.6, 0.25, 0.3), Color(0.25, 0.35, 0.6), Color(0.35, 0.5, 0.35)][k])
	for k in 5:
		bx(0.6, 1.0, 3.7 + k * 1.2, 0.05, 2.0, 1.1, Color(1.0, 0.97, 0.9))
		bx(0.6, 1.0, 3.7 + k * 1.2 - 0.57, 0.08, 2.0, 0.05, Color(0.4, 0.27, 0.16))
	# lobi: alçak masa + yastıklar + bitki
	low_table(-3.0, 7.5)
	cushion(-3.9, 7.5)
	cushion(-2.1, 7.5)
	plant(-W * 0.5 + 0.6, D - 0.6)
	scroll(-3.0, 1.9, D - 0.05, 0.0, Color(0.95, 0.92, 0.85))
	for k in 3:
		paper_lantern(-4.5 + k * 4.5, H - 0.6, D * 0.5)
	lamp(-2, H - 0.6, 4.0, Color(1.0, 0.82, 0.58), 1.3, 11.0)
	lamp(3, H - 0.6, 7.0, Color(1.0, 0.82, 0.58), 1.1, 10.0)
	person("keeper", -3.0, 3.8, 0.0, "Han Sahibi", ["Yorgun yolcuya sıcak oda!", "Kaplıcamız yok ama futonlarımız yumuşak.", "Bir gece 30 Ryō."])
	person("sitter", -3.9, 7.5, 90.0, "Yolcu", ["Suna'dan geldim, yol çok uzundu.", "Bu köyde yemekler harika."], {"floor_sit": true})
	act(-3.0, 2.1, 2.2, "inn_sleep", "[F] Han sahibiyle konuş (yemek, oda)")


# ------------------------------------------------------------------ karakter yaratma odası
## Karakter yaratma ekranının arka planı: köyün renklerinde bir shinobi evi (oyuncu odanın ortasında durur).
## Köy değişince oda yeniden kurulur. Dönüş: karakterin duracağı nokta.
func show_room(vid: String) -> Vector3:
	if inside != "":
		return origin
	if room == null or String(room.get_meta("creator_vid", "")) != vid:
		var v = Game.village("konoha")
		var p = Game.from_map(Vector2(v["x"], v["y"]))
		origin = Vector3(p.x, Game.terrain_height(p.x, p.z) + ALT + 300.0, p.z)
		door = {"vid": vid}
		_build("creator", 0)
		room.set_meta("creator_vid", vid)
	return L(0, 0, 4.6)


func hide_room() -> void:
	if inside == "" and room and room.has_meta("creator_vid"):
		_clear()
		door = {}


func _creator_room(vid: String) -> void:
	var th: Dictionary = ACADEMY.get(vid, ACADEMY["konoha"])
	var W = 10.0; var D = 9.0; var H = 3.4
	var wood = Color(0.36, 0.24, 0.15)
	var acc: Color = th["acc"]
	shell(W, D, H, th["wall"], th["floor"])
	tatami(-W * 0.5 + 0.55, 2.6, 10, 3)
	# tokonoma: yükseltilmiş niş, köy kanjili büyük parşömen, kılıç sehpası
	bx(0, 0.1, D - 0.45, 2.8, 0.2, 0.8, wood)
	bx(0, 1.75, D - 0.04, 3.0, 3.1, 0.02, th["wall"].darkened(0.08))
	for sx in [-1.0, 1.0]:
		bx(sx * 1.5, H * 0.5, D - 0.1, 0.14, H, 0.14, wood)
	bx(0, 3.15, D - 0.1, 3.14, 0.14, 0.14, wood)
	bx(0, 1.95, D - 0.07, 1.0, 1.9, 0.02, Color(0.95, 0.92, 0.84))
	bx(0, 2.93, D - 0.09, 1.12, 0.06, 0.06, Color(0.25, 0.16, 0.1))
	bx(0, 0.98, D - 0.09, 1.12, 0.06, 0.06, Color(0.25, 0.16, 0.1))
	_kj(String(th["kanji"]), Vector3(0, 2.05, D - 0.1), 0.85, Color(0.08, 0.07, 0.08))
	# kılıç sehpası + katana
	for sx in [-1.0, 1.0]:
		bx(sx * 0.45, 0.42, D - 0.45, 0.06, 0.45, 0.22, Color(0.12, 0.1, 0.1))
		bx(sx * 0.45, 0.66, D - 0.45, 0.08, 0.04, 0.24, Color(0.12, 0.1, 0.1))
	var km = MeshInstance3D.new()
	km.mesh = CharacterModel.weapon_mesh("katana")
	room.add_child(km)
	km.global_position = L(-0.3, 0.68, D - 0.45)
	km.rotation = Vector3(0, PI * 0.5, 0)   # silahlar +Z boyunca: yatay, yassı yüzü kameraya
	sp(-0.95, 0.35, D - 0.4, Vector3(0.18, 0.3, 0.18), Color(0.3, 0.38, 0.6))   # vazo
	sp(-0.95, 0.62, D - 0.4, Vector3(0.32, 0.28, 0.32), Color(0.85, 0.45, 0.55))
	# köy sancakları (tokonomanın iki yanında)
	var sym = StandardMaterial3D.new()
	sym.albedo_texture = CharacterModel.symbol_texture(vid, false)
	sym.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sym.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for sx in [-1.0, 1.0]:
		var x = sx * 2.25
		bx(x, 3.0, D - 0.08, 0.95, 0.05, 0.05, Color(0.2, 0.14, 0.1))
		bx(x, 2.0, D - 0.06, 0.8, 1.9, 0.02, acc)
		bx(x, 1.02, D - 0.06, 0.8, 0.08, 0.025, acc.darkened(0.35))
		var q = QuadMesh.new()
		q.size = Vector2(0.55, 0.55 * 0.4)
		q.material = sym
		var qi = MeshInstance3D.new()
		qi.mesh = q
		room.add_child(qi)
		qi.global_position = L(x, 2.35, D - 0.08)
	# sol arka: silah duvarı (gerçek silah modelleri)
	bx(-3.75, 1.65, D - 0.06, 1.9, 1.7, 0.04, wood.darkened(0.25))
	var wl = ["katana", "kunai", "tanto", "kunai"]
	for k in wl.size():
		var wm = MeshInstance3D.new()
		wm.mesh = CharacterModel.weapon_mesh(wl[k])
		room.add_child(wm)
		wm.global_position = L(-3.75 - (0.3 if wl[k] == "katana" else 0.0), 2.25 - k * 0.36, D - 0.12)
		wm.rotation = Vector3(0, PI * 0.5, 0)
		bx(-4.5, 2.25 - k * 0.36, D - 0.1, 0.06, 0.06, 0.06, Color(0.15, 0.12, 0.1))
		bx(-3.0, 2.25 - k * 0.36, D - 0.1, 0.06, 0.06, 0.06, Color(0.15, 0.12, 0.1))
	for k in 3:   # shuriken
		cy(-4.3 + k * 0.5, 1.02, D - 0.1, 0.22, 0.02, Color(0.6, 0.62, 0.66), 4, Vector3(90, 0, 45))
	# sağ arka: parşömen rafı
	shelf(3.75, D - 0.35, 1.9, 2.1, 0.0, [Color(0.9, 0.85, 0.7), Color(0.75, 0.25, 0.2), Color(0.3, 0.4, 0.6), Color(0.85, 0.8, 0.6)])
	for k in 4:
		cy(3.3 + k * 0.3, 2.45, D - 0.35, 0.12, 0.5, [Color(0.92, 0.88, 0.75), Color(0.7, 0.2, 0.18)][k % 2], 8, Vector3(90, 0, 0))
	# sağ: yelek mankeni
	var mx = 3.6; var md = 6.2
	cy(mx, 0.03, md, 0.5, 0.06, wood, 10)
	cy(mx, 0.75, md, 0.06, 1.4, wood, 6)
	bx(mx, 1.25, md, 0.5, 0.6, 0.3, Color(0.38, 0.48, 0.28))
	bx(mx, 1.62, md, 0.56, 0.12, 0.32, Color(0.32, 0.4, 0.24))
	sp(mx, 1.8, md, Vector3(0.2, 0.24, 0.2), Color(0.85, 0.78, 0.65))
	bx(mx, 1.84, md + 0.0, 0.22, 0.05, 0.22, acc.darkened(0.2))
	# sol: alçak masa, parşömen, mürekkep, mum + minderler
	low_table(-3.0, 5.6, 1.3, 0.8)
	bx(-3.05, 0.39, 5.6, 0.6, 0.012, 0.3, Color(0.95, 0.92, 0.82))
	cy(-3.4, 0.4, 5.55, 0.07, 0.05, Color(0.1, 0.1, 0.12))
	cy(-2.6, 0.44, 5.7, 0.06, 0.12, Color(0.95, 0.93, 0.85))
	gl("sphere", -2.6, 0.53, 5.7, Vector3(0.04, 0.07, 0.04), Color(1.0, 0.75, 0.35))
	lamp(-2.6, 0.7, 5.7, Color(1.0, 0.7, 0.4), 0.8, 3.5)
	cushion(-3.0, 4.9, acc.darkened(0.2))
	plant(-4.4, D - 1.4)
	# ışıklar: tavan fenerleri + tokonoma
	paper_lantern(-2.2, H - 0.65, 4.6)
	paper_lantern(2.2, H - 0.65, 4.6)
	lamp(0, H - 0.6, 4.6, Color(1.0, 0.82, 0.58), 0.9, 10.0)
	lamp(0, 2.6, D - 1.6, Color(1.0, 0.86, 0.66), 0.7, 6.0)
	lamp(0, 1.8, 2.0, Color(0.95, 0.9, 0.85), 0.5, 6.0)


## 2026-12-13 Discord (coz.png): akademide Henge görevinden sonra oyuncu gökteki bej bir düzlükte kaldı — oda kaydı boşalmış
## ama oyuncu oda yüksekliğinde (kapının ALT metre üstünde). Neden ne olursa olsun: oda yokken oyuncu son kapının tam üstünde,
## oda yüksekliğindeyse kapının önüne indirilir. Kamui boyutu / zihin dünyası bu tanıma girmez.
func _strand_check(dt: float) -> void:
	_strand_t += dt
	if _strand_t < 1.0:
		return
	_strand_t = 0.0
	if door.is_empty() or TailedBeasts.mind != null or Game.has_meta("kamui_space"):
		return
	var pp: Vector3 = Game.player.global_position
	var op: Vector3 = door.get("out", door.get("pos", pp))
	if pp.y < Game.terrain_height(pp.x, pp.z) + ALT - 200.0 or Vector2(pp.x - op.x, pp.z - op.z).length() > 80.0:
		return
	push_warning("Interiors: oda yokken oda yüksekliğinde kalan oyuncu kapıya indirildi (%s)" % str(pp))
	_clear()
	var q := _exit_floor(op)
	q.y += 0.05
	_teleport(q, entry_yaw + 180.0)
	_rain(true)
