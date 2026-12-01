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
	"home_player": "Senin Evin", "home": "Bir Ev", "teahouse": "Dango ve Çay Evi", "inn": "Han (Ryokan)",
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


func _fade(to: float, dur := 0.35) -> void:
	var tw = create_tween()
	tw.tween_property(fade, "color:a", to, dur)
	await tw.finished


func _teleport(pos: Vector3, yaw_deg: float) -> void:
	var pl = Game.player
	if pl == null:
		return
	pl.global_position = pos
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
	_build(kind, int(it.get("seed", 0)))
	inside = kind
	_teleport(origin + Vector3(0, 0.05, -2.4), 0.0)
	_room_for_cam.call_deferred()
	if kind.begins_with("lair_"):
		Missions.lair_room(origin)
	_rain(false)
	title_lbl.text = Lang.t(TITLES.get(kind, "İç Mekân"))   # İngilizce oyunda oda başlığı Türkçe kalıyordu
	if kind in ["hokage", "kage"]:
		title_lbl.text = Lang.t("Kusa Köy Meclisi — Osa'nın Ofisi") if String(it.get("vid", "")) == "kusa" else Lang.t("%s Kulesi — Kage Ofisi") % Progress.kage_title(String(it.get("vid", "konoha")))
	elif kind == "hospital" and it.has("vid"):
		title_lbl.text = Lang.t("%s Hastanesi") % String(Game.village(String(it["vid"])).get("name", "Konoha"))
	elif kind == "academy":
		title_lbl.text = Lang.t("%s Ninja Akademisi") % String(Game.village(String(it.get("vid", "konoha"))).get("name", "Konoha"))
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
	title_lbl.text = {"konsey": Lang.t("Konsey Salonu"), "zirve": Lang.t("Kage Zirvesi Salonu")}.get(kind, (Lang.t("Kusa Köy Meclisi — Osa'nın Ofisi") if vid == "kusa" else Lang.t("%s Kulesi — Kage Ofisi") % Progress.kage_title(vid)))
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
	if pair_seats.is_empty() or pl == null:
		return false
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


func _process(_dt: float) -> void:
	if inside == "" or Game.player == null:
		return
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


func cy(x: float, y: float, d: float, dia: float, h: float, col: Color, seg := 10, rot := Vector3.ZERO) -> void:
	mb.add("cyl", L(x, y, d), Vector3(dia, h, dia), col, rot, seg)


func sp(x: float, y: float, d: float, s: Vector3, col: Color, seg := 8) -> void:
	mb.add("sphere", L(x, y, d), s, col, Vector3.ZERO, seg)


## Parlayan (ışık saçan) parça: pencere, fener kâğıdı, ateş
func gl(kind: String, x: float, y: float, d: float, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	glow_mb.add(kind, L(x, y, d), s, col, rot, 10)


func lamp(x: float, y: float, d: float, col := Color(1.0, 0.78, 0.5), energy := 1.3, rng_ := 9.0) -> void:
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_
	l.omni_attenuation = 1.2
	l.shadow_enabled = true   # iç mekânda eşya / karakter gölgesi (oda başına birkaç lamba: ucuz)
	l.shadow_blur = 0.8   # 1.5: lamba gölgesinin kenarı noktalı desene dönüşüyordu
	l.shadow_bias = 0.06
	room.add_child(l)
	l.global_position = L(x, y, d)


func act(x: float, d: float, radius: float, kind: String, label: String, data := {}) -> void:
	var it = {"pos": L(x, 0, d), "radius": radius, "kind": kind, "label": label, "interior": true}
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
		if k in ["council_clan", "council_elder", "summit_kage", "squad_i"]:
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
func shell(W: float, D: float, H: float, wall := Color(0.93, 0.88, 0.76), floor_col := Color(0.62, 0.44, 0.28), windows := true) -> void:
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
	bx(-W * 0.5 - 0.1, H * 0.5, D * 0.5, 0.2, H, D + 0.4, wall, true)
	bx(W * 0.5 + 0.1, H * 0.5, D * 0.5, 0.2, H, D + 0.4, wall, true)
	bx(0, H * 0.5, D + 0.1, W + 0.4, H, 0.2, wall, true)
	var dw = 1.8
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
	gl("box", 0, 1.2, -0.25, Vector3(dw, 2.4, 0.05), Color(1.0, 0.92, 0.75))
	# noren perdesi
	for k in 3:
		bx(-0.6 + k * 0.6, 2.05, 0.18, 0.56, 0.7, 0.03, Color(0.15, 0.25, 0.5))
	# tavan + kirişler
	bx(0, H + 0.1, D * 0.5, W + 0.4, 0.2, D + 0.4, wall.darkened(0.15), true)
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
	## Duvar parşömeni (kakemono). side: 0 = arka duvar, ±1 = yan duvar
	if side == 0.0:
		bx(x, y, d, 0.7, 1.4, 0.03, col)
		bx(x, y + 0.72, d - 0.02, 0.8, 0.06, 0.06, Color(0.3, 0.2, 0.12))
		bx(x, y - 0.72, d - 0.02, 0.8, 0.06, 0.06, Color(0.3, 0.2, 0.12))
		bx(x, y + 0.15, d - 0.02, 0.08, 0.6, 0.01, Color(0.1, 0.1, 0.12))
	else:
		bx(x, y, d, 0.03, 1.4, 0.7, col)
		bx(x - side * 0.02, y + 0.15, d, 0.01, 0.6, 0.08, Color(0.1, 0.1, 0.12))


func paper_lantern(x: float, y: float, d: float, col := Color(1.0, 0.85, 0.6)) -> void:
	bx(x, y + 0.45, d, 0.03, 0.3, 0.03, Color(0.2, 0.15, 0.1))
	cy(x, y + 0.28, d, 0.3, 0.05, Color(0.15, 0.12, 0.1))
	gl("sphere", x, y, d, Vector3(0.42, 0.5, 0.42), col)
	cy(x, y - 0.26, d, 0.26, 0.05, Color(0.15, 0.12, 0.1))


func plant(x: float, d: float) -> void:
	cy(x, 0.2, d, 0.45, 0.4, Color(0.55, 0.35, 0.25))
	sp(x, 0.65, d, Vector3(0.7, 0.6, 0.7), Color(0.28, 0.55, 0.3))
	sp(x + 0.1, 0.95, d - 0.1, Vector3(0.45, 0.4, 0.45), Color(0.35, 0.62, 0.32))


func shelf(x: float, d: float, w: float, h: float, side: float, goods: Array, depth := 0.45) -> void:
	## side: ±1 yan duvara dayalı (x yönünde derinlik), 0 = arka duvar
	var wood = Color(0.45, 0.31, 0.19)
	var rows = int(h / 0.55)
	for r in rows + 1:
		var y = 0.15 + r * 0.55
		if side == 0.0:
			bx(x, y, d, w, 0.05, depth, wood)
		else:
			bx(x, y, d, depth, 0.05, w, wood)
		if r < rows:
			var cnt = int(w / 0.28)
			for k in cnt:
				var col: Color = goods[(k + r * 3) % goods.size()]
				var o = -w * 0.5 + (k + 0.5) * w / cnt
				var hh = rng.randf_range(0.18, 0.4)
				if side == 0.0:
					if k % 3 == 0:
						cy(x + o, y + 0.03 + hh * 0.5, d, 0.14, hh, col, 8)
					else:
						bx(x + o, y + 0.03 + hh * 0.5, d, 0.2, hh, 0.25, col)
				else:
					if k % 3 == 0:
						cy(x, y + 0.03 + hh * 0.5, d + o, 0.14, hh, col, 8)
					else:
						bx(x, y + 0.03 + hh * 0.5, d + o, 0.25, hh, 0.2, col)
	if side == 0.0:
		for sx in [-0.5, 0.5]:
			bx(x + sx * w, 0.15 + rows * 0.55 * 0.5, d, 0.06, rows * 0.55 + 0.1, depth, wood)
	else:
		for sx in [-0.5, 0.5]:
			bx(x, 0.15 + rows * 0.55 * 0.5, d + sx * w, depth, rows * 0.55 + 0.1, 0.06, wood)


func counter(x: float, d: float, w: float, col := Color(0.5, 0.34, 0.2)) -> void:
	bx(x, 0.5, d, w, 1.0, 0.7, col, true)
	bx(x, 1.03, d, w + 0.1, 0.06, 0.82, col.lightened(0.15))


func low_table(x: float, d: float, w := 1.4, dd := 0.9) -> void:
	var c = Color(0.38, 0.24, 0.14)
	bx(x, 0.34, d, w, 0.06, dd, c)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bx(x + sx * (w * 0.5 - 0.08), 0.16, d + sz * (dd * 0.5 - 0.08), 0.06, 0.32, 0.06, c)


func cushion(x: float, d: float, col := Color(0.55, 0.2, 0.22)) -> void:
	bx(x, 0.05, d, 0.55, 0.1, 0.55, col)


func tatami(x0: float, d0: float, cols: int, rows: int) -> void:
	for i in cols:
		for j in rows:
			var x = x0 + i * 0.95
			var d = d0 + j * 1.9
			bx(x, 0.03, d, 0.93, 0.05, 1.88, Color(0.78, 0.74, 0.5))
			bx(x, 0.035, d - 0.9, 0.93, 0.055, 0.06, Color(0.2, 0.25, 0.2))
			bx(x, 0.035, d + 0.9, 0.93, 0.055, 0.06, Color(0.2, 0.25, 0.2))


func bench(x: float, d: float, w: float, along_x := true) -> void:
	var c = Color(0.45, 0.3, 0.18)
	if along_x:
		bx(x, 0.45, d, w, 0.06, 0.42, c)
		for sx in [-1.0, 1.0]:
			bx(x + sx * (w * 0.5 - 0.1), 0.22, d, 0.08, 0.44, 0.36, c)
	else:
		bx(x, 0.45, d, 0.42, 0.06, w, c)
		for sz in [-1.0, 1.0]:
			bx(x, 0.22, d + sz * (w * 0.5 - 0.1), 0.36, 0.44, 0.08, c)


func stool(x: float, d: float, col := Color(0.7, 0.18, 0.15)) -> void:
	cy(x, 0.45, d, 0.42, 0.08, col, 12)
	cy(x, 0.22, d, 0.08, 0.44, Color(0.25, 0.25, 0.27), 6)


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
	mb = MB.new()
	glow_mb = MB.new()
	match kind:
		"academy": _academy(String(door.get("vid", "konoha")))
		"hokage", "kage": _kage_office(String(door.get("vid", "konoha")))
		"konsey": _council(String(door.get("vid", "konoha")))
		"zirve": _summit_hall(String(door.get("vid", "konoha")))
		"weapon_shop": _weapon_shop()
		"pharmacy": _pharmacy()
		"tailor": _tailor()
		"scrolls": _scrolls()
		"contract_hall": _contract_hall(String(door.get("vid", "konoha")))
		"chunin_hall": _chunin_hall()
		"secret_hq": _secret_hq(String(door.get("vid", "konoha")))
		"bbq": _bbq()
		"hospital": _hospital()
		"home_player": _home(true)
		"teahouse": _teahouse()
		"inn": _inn()
		"summit": _summit()
		"naka_shrine": _naka_shrine()
		"rogue_hideout": _rogue_hideout()
		"akatsuki_cave": AkatsukiCave.interior(self)
		"prison_cell": LazyFx.g("Capture").build_cell(self)
		"snake_lab": _snake_lab()
		"creator": _creator_room(String(door.get("vid", "konoha")))
		"lair_cave": _lair(false)
		"lair_lab": _lair(true)
		_: _home(false)
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(LazyFx.g("Props").toon())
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
	"kusa": {"wall": Color(0.82, 0.8, 0.72), "floor": Color(0.5, 0.42, 0.32), "acc": Color(0.3, 0.48, 0.26), "kanji": "草", "board": Color(0.16, 0.22, 0.17),
		"lines": ["Kusa küçük bir köy; o yüzden her birinizin ağırlığı büyük.", "Çimen eğilir ama kırılmaz. Sen de öyle ol.", "Büyük köyleri izleriz, onları okuruz; kimse bizi okuyamaz."]},
	"iwa": {"wall": Color(0.7, 0.6, 0.48), "floor": Color(0.42, 0.33, 0.26), "acc": Color(0.58, 0.22, 0.15), "kanji": "土", "board": Color(0.2, 0.17, 0.15),
		"lines": ["Taş sabırlıdır; sen de sabırlı ol.", "Sağlam temel, sağlam ninja.", "Dağ eğilmez — Iwa da eğilmez."]},
}


func _academy(vid := "konoha") -> void:
	var th: Dictionary = ACADEMY.get(vid, ACADEMY["konoha"])
	var W = 13.0; var D = 15.0; var H = 3.8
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
	# öğrenci sıraları: iki yan sütun, ortada kapıdan öğretmen masasına boş koridor (2026-12-01 Discord: giren oyuncu ortadaki sıranın içinde kalıyordu)
	for row in 4:
		for col in 2:
			var x = -3.4 + col * 6.8
			var d = 3.6 + row * 2.3
			bx(x, 0.75, d + 0.35, 2.6, 0.06, 0.5, wood.lightened(0.1))
			bx(x, 0.38, d + 0.35, 2.4, 0.7, 0.05, wood)
			bench(x, d - 0.15, 2.4)
			if rng.randf() < 0.75:
				person("student", x + rng.randf_range(-0.7, 0.7), d - 0.15, 180.0)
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
}
const KAGE_LINES := {
	"konoha": ["Ateşin İradesi bu köyün her taşında yaşar.", "Bir ninjanın değeri, koruduğu insanlarla ölçülür.", "Kayadaki yüzlere bak... onlar da senin gibi başladı."],
	"suna": ["Çöl acımasızdır; köyümüz onun içinde bir vaha.", "Rüzgâr yön değiştirir ama Suna eğilmez.", "Kum fırtınası çıkmadan görevini bitir."],
	"kiri": ["Sis, gerçeği saklar ama yok etmez.", "Kanlı Sis günleri geride kaldı. Artık köyü birlikte kuruyoruz.", "Suyun sabrını öğren; taşı bile deler."],
	"kumo": ["Bulutların üstünde güç, disiplinle kazanılır!", "Yıldırım tek seferde düşer — sen de öyle hareket et.", "Bu köyde zayıflığa yer yok, ama yoldaşa hep yer var."],
	"iwa": ["Taş sabırlıdır; sen de sabırlı ol.", "Dağ rüzgârla eğilmez, Iwa da baskıyla.", "Sağlam temel, sağlam ninja."],
	"kusa": ["Küçük köy büyük köylerin arasında ancak gözünü açık tutarak yaşar.", "Hōzuki Kalesi'nin anahtarı bizde; bu bir yük, ayrıcalık değil.", "Çimen eğilir ama kökü yerinde kalır."],
}


static func kage_name(vid: String) -> String:
	return Kage.kage_name(vid)


## Kage ofisi: köy temalı geniş oda, büyük manzara penceresi, masa, eski Kage portreleri, ANBU muhafızlar, Kage'nin kendisi
func _kage_office(vid: String) -> void:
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
		_kj("長" if vid == "kusa" else "影", Vector3(sx * 7.6, 2.2, D - 0.17), 0.65, Color(0.98, 0.95, 0.88))   # küçük köyün lideri Kage değil Osa (長)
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
	# --- insanlar: Kage (oyuncu bu köyün Kage'si değilse), ANBU muhafızlar, memur
	var title = Progress.kage_title(vid)
	var player_is_kage = Kage.is_kage() and Progress.home() == vid
	var kn = kage_name(vid)
	if player_is_kage:
		person("keeper", 2.4, D - 2.2, -30.0, "Kıdemli Danışman", ["Masan seni bekliyor, %s-sama." % title, "Konsey raporları masanın sağında.", "Bugün üç diplomatik mektup geldi."], {"look_extra": advisor_look(vid)})
		act(2.4, D - 2.2, 2.2, "clan_report", "[F] Danışmandan klanların durumunu dinle", {"vid": vid})
		person("guard", 4.2, D - 3.4, -60.0, "Diplomasi Elçisi", ["Mektuplar mühürlü, yol azığı hazır."], {"look_extra": envoy_look(vid)})
		act(4.2, D - 3.4, 1.6, "envoy", "[F] Elçi gönder", {"vid": vid})
		# konsey salonunun kapısı: giriş duvarında, ana kapının solunda (2026-11-30 kullanıcı: yan duvarda rafın / portrelerin
		# arkasında kalıyordu, önünde sorumlular duruyordu)
		act(-4.5, 1.1, 1.5, "council_door", "[F] Konsey salonuna geç", {"vid": vid})
		bx(-4.5, 1.25, 0.06, 1.6, 2.5, 0.08, Color(0.34, 0.22, 0.13))
		bx(-4.5, 1.25, 0.1, 1.4, 2.3, 0.04, OFFICE.get(vid, OFFICE["konoha"])[2])
		# klan sözcüleri: derdi olan klanların temsilcileri masanın önünde sıra bekler (kayıttaki gerçek kişiler)
		# makamda aynı anda en çok 3 kişi bekler (sözcü + olay habercisi); kalanlar sırayla, biri çözülünce gelir
		var ws: Array = LazyFx.g("ClanIssues").waiting(vid).slice(0, 3)
		for wi in ws.size():
			var wv: Dictionary = ws[wi]
			var wx: float = (float(wi) - (ws.size() - 1) * 0.5) * 1.7
			person("guard", wx, D - 8.2, 180.0, "%s" % String(wv["who"]), [String(wv["title"])], {"look_extra": _whole(wv["look"])})   # ayakta bekler (eğilen hareketle yere gömülmüş gibi görünüyordu)
			act(wx, D - 8.2, 1.4, "petition", "[F] %s ile görüş" % String(wv["who"]), {"vid": vid, "clan": wv["clan"], "iid": wv["iid"], "who": wv["who"]})
		# olayı getirenler (ikinci sıra), takım liderleri (sol duvar), sorumlular (sağ duvar): masa işleri insanlarla yürür
		var KO = LazyFx.g("KageOffice")
		var evs: Array = (Kage.st()["events"] as Array).slice(0, maxi(0, 3 - ws.size()))
		for ei in evs.size():
			var ev: Dictionary = evs[ei]
			var rp: Dictionary = KO.reporter(ev)
			var ex: float = (float(ei) - (evs.size() - 1) * 0.5) * 1.7
			person("guard", ex, D - 9.8, 180.0, String(rp["who"]), [String(ev["title"])], {"look_extra": rp["look"]})
			act(ex, D - 9.8, 1.3, "event_talk", "[F] %s ile görüş" % String(rp["who"]), {"eid": int(ev["id"])})
		var rs: Array = KO.ready_squads().slice(0, 4)
		for si in rs.size():
			var sq: Dictionary = Kage.st()["squads"][rs[si]]
			var sd: float = 8.4 + si * 1.3
			person("guard", -W * 0.5 + 1.0, sd, 90.0, "%s — %s" % [String(sq["members"][0]["name"]), String(sq["name"])], [], {"look_extra": KO.leader_look(sq), "squad_i": rs[si]})
			act(-W * 0.5 + 1.0, sd, 0.9, "squad_talk", "[F] %s ile görüş (takım lideri)" % String(sq["members"][0]["name"]), {"i": rs[si]})
		var di := 0
		for dk in KO.DEPTS:
			var dpz: float = 8.0 + di * 1.25
			var dlk: Dictionary = KO._civ_look({"akademi": "jonin", "hastane": "medic", "savunma": "jonin", "pazar": "merchant", "istihbarat": "jonin"}[dk], vid, di % 2 == 1)
			person("guard", W * 0.5 - 1.0, dpz, -90.0, String(KO.DEPTS[dk][0]), [], {"look_extra": dlk})
			act(W * 0.5 - 1.0, dpz, 0.8, "dept_talk", "[F] %s ile görüş" % String(KO.DEPTS[dk][0]), {"id": dk})
			di += 1
		# İmar Sorumlusu (Fushin Bugyō): köy yatırımları (KageInvest) — giriş sol köşede, planlar elinde
		person("guard", -W * 0.5 + 1.2, 2.2, 90.0, "İmar Sorumlusu", [], {"look_extra": KO._civ_look("worker", vid, false)})
		act(-W * 0.5 + 1.2, 2.2, 1.0, "fushin", "[F] İmar Sorumlusu ile görüş (köy yatırımları)", {"vid": vid})
	else:
		person("sitter", 0, D - 1.6, 0.0, kn, KAGE_LINES.get(vid, KAGE_LINES["konoha"]), {"look_extra": LazyFx.g("KageAttire").look(vid), "kage_vid": vid})   # koltuğunda oturur
		if Kage.is_kage() and Progress.home() != vid and vid in LazyFx.g("WorldRelations").GREAT:   # başka köyün Kage'si olarak ziyaret
			act(1.9, D - 4.3, 1.3, "kage_audience", "[F] %s ile diplomatik görüşme" % kn, {"vid": vid})
	var masks = ["anbu_kedi", "anbu_kurt", "anbu_kus", "anbu_ayi"]
	for sx in [-1.0, 1.0]:
		var mk = masks[(absi(hash(vid)) + int(sx + 1.0)) % masks.size()]
		if player_is_kage:
			act(sx * 4.6, D - 1.2, 2.0, "anbu_report", "[F] ANBU komutanıyla konuş", {"vid": vid})
		person("guard", sx * 4.6, D - 1.2, sx * 25.0, "ANBU Muhafız", ["...", "%s-sama'nın güvenliği bizden sorulur." % title, "Masaya fazla yaklaşma."],
			{"look_extra": anbu_look(mk, absi(hash(vid)) + int(sx + 1.0))})
	var clerk = "Raporlar sıraya kondu, efendim." if player_is_kage else "%s seni bekliyor; görevleri bizzat dağıtır." % kn
	# görev masasında köyün üniformalı chūnin'i oturur (kanon: Iruka / Izumo / Kotetsu); 2026-11-30 kullanıcı: "neden köylü?"
	person("keeper", 5.6, 4.3, 0.0, "Görev Kayıt Memuru", [clerk, "Raporunu teslim etmeyi unutma.", "Bugün D-rank çok, kediler yine kaçmış..."],
		{"look_extra": _whole(LazyFx.g("Outfits").uniform("chunin", vid))})
	if LazyFx.g("KageSummit").here(vid):   # zirve bu köyde: kulenin zirve salonu açık
		# zirve salonunun kapısı: giriş duvarında, ana kapının sağında
		act(4.5, 1.1, 1.5, "summit_door", "[F] Zirve salonuna geç", {"vid": vid})
		bx(4.5, 1.25, 0.06, 1.6, 2.5, 0.08, Color(0.34, 0.22, 0.13))
		bx(4.5, 1.25, 0.1, 1.4, 2.3, 0.04, Color(0.95, 0.94, 0.9))
	var lbl = "[F] Kage masana geç" if player_is_kage else "[F] %s ile konuş (görevler)" % kn
	act(0, D - 5.2, 2.8, "mission_board", lbl, {"giver": kn, "vid": vid, "kage_office": true, "fixed": player_is_kage})   # masa yerinde kalır: önündeki sözcü sırasına yapışıp masa açılmaz oluyordu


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
	person("guard", -W * 0.5 + 1.6, 2.0, -40.0, "ANBU Muhafız", ["Zirve süresince salon mühürlüdür."], {"look_extra": anbu_look("anbu_kedi", absi(hash(host)))})
	person("guard", W * 0.5 - 1.6, 2.0, 40.0, "ANBU Muhafız", ["Kage'lerin güvenliği ev sahibi köyden sorulur."], {"look_extra": anbu_look("anbu_kurt", absi(hash(host)) + 1)})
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
static func anbu_look(mask: String, pick: int) -> Dictionary:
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


func _kj(text: String, p: Vector3, size: float, col: Color) -> void:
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
	l.rotation.y = 0.0  # Label3D +Z yönüne bakar: kapıdan bakana dönük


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


## Gizli birlik karargâhı: loş taş salon, ortada harita masası (görev dosyaları, işaretli harita), duvarda maske rafı ve köyün kanjisi,
## silah dolabı, dosya rafları; maskeli muhafızlar ve birlik komutanı (konuşunca birliğin görev panosu / seçmeler)
func _secret_hq(vid: String) -> void:
	var u = LazyFx.g("SecretUnits").of(vid)
	var W = 12.0; var D = 11.0; var H = 3.8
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
	_kj(String(u["kanji"]), L(0, 2.7, D - 0.12), 0.9, acc)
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
	shell(W, D, H, walls[rng.randi() % walls.size()], Color(0.6, 0.45, 0.3))
	# giriş basamağı (genkan) + tatami odası
	bx(0, 0.06, 1.0, 1.8, 0.12, 1.2, Color(0.45, 0.42, 0.4))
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
		act(-W * 0.5 + 1.2, D - 4.2, 1.2, "org_table", "[F] Örgüt masası")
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
	act(2.6, 4.0, 1.2, "org_table", "[F] Örgüt masası")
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
	act(-2.85, 8.4, 1.3, "naka_tatami", "[F] Sağdan yedinci tatami")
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
		if rng.randf() < 0.6:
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
