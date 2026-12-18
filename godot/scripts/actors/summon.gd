class_name Summon
extends Fighter
const MeshArr = preload("res://scripts/core/mesh_arr.gd")
## Kuchiyose ile çağrılan hayvan. Sözleşme + kademe + tanım (Contracts.DEFS) ile kurulur.
## Roller: scout (düşmanları işaretler), tracker (hedefe iz), healer (oyuncuyu iyileştirir), binder (bağlar),
## fighter / pack / wind / staff / tank / genjutsu / giant / giant_healer. Dev olanlara [F] ile binilir.

var contract = "kurbağa"
var tier = 1
var def := {}
var owner_f: Node3D = null
var scale_m = 1.0
var life = 60.0
var cd = 1.0
var special_cd = 1.0   # imza tekniği çağrılır çağrılmaz (hedef menzildeyse)
var combo_cd = 0.0
var tgt: Node3D = null
var parts := {}
var anim_t = 0.0
var hop_t = -1.0
var mounted = false
var bl: Node = null   # Blender modelli çağrı: hareket ve teknik sürücüsü (summon_bl.gd)
var bubble: Label3D
var bubble_t = 0.0
var trail: Array = []          # yılan: baş izi (gövde segmentleri takip eder)
var markers := {}
var mount_prompt = false
var hold_pos := Vector3.INF   # "Bekle" komutunda nöbet yeri
var cmd_label: Label3D


## ------------------------------------------------------------------ Kuchiyose komut sistemi
## Komutlar (sahibin meta'sı summon_cmd): saldir (kilitli hedef ya da en yakın düşman), koru (sahibin yanında, ona
## yaklaşanlara saldırır), bekle (bulunduğu yerde nöbet, yalnız yakına gelenle dövüşür), takip (dövüşmez, peşinden gelir).
## Oyuncu: [J] komutu değiştirir, [U] bütün çağrılar imza tekniğini hemen kilitli hedefe kullanır. Düşman çağrıları saldırır.
const CMDS := ["saldir", "koru", "bekle", "takip"]
const CMD_NAMES := {"saldir": "Saldır", "koru": "Koru", "bekle": "Bekle", "takip": "Takip"}


static func command_of(owner: Node) -> String:
	return String(owner.get_meta("summon_cmd")) if owner and is_instance_valid(owner) and owner.has_meta("summon_cmd") else "saldir"


static func issue_next(owner: Node3D) -> void:
	var cur = command_of(owner)
	var nxt = CMDS[(CMDS.find(cur) + 1) % CMDS.size()]
	owner.set_meta("summon_cmd", nxt)
	var n = 0
	for s in owner.get_tree().get_nodes_in_group("summons"):
		if s.get("owner_f") == owner and not s.dead:
			n += 1
			s.hold_pos = s.global_position
			s.tgt = null
			s.show_cmd()
	for d in owner.get_tree().get_nodes_in_group("ninken"):
		if d.get("owner_f") == owner:
			n += 1
			d.set_meta("hold_pos", d.global_position)
	for b in owner.get_tree().get_nodes_in_group("fighters"):   # Mangekyō ile çağrılmış canavar da aynı komutu dinler
		if b is TailedBeast and b.ally_owner == owner and not b.dead:
			n += 1
			b.hold_pos = b.global_position
			b.show_cmd()
	for b in owner.get_tree().get_nodes_in_group("fighters"):   # Edo Tensei bedenleri de çağrı gibi komut dinler (EdoTensei._command)
		if b.has_meta("edo_id") and not b.has_meta("edo_ash") and not b.dead:
			n += 1
			b.remove_meta("edo_hold")
	Hud.msg("Çağrı komutu: %s%s" % [CMD_NAMES[nxt], "" if n > 0 else " (çağrın yok)"], Color(1.0, 0.85, 0.5))


static func order_special(owner: Node3D) -> void:
	for b in owner.get_tree().get_nodes_in_group("fighters"):   # müttefik canavar: hemen Bijūdama (hedefi varsa)
		if b is TailedBeast and b.ally_owner == owner and not b.dead and b.atk == "" and b._foe() != null:
			b._begin("ball", 0.0)
	for s in owner.get_tree().get_nodes_in_group("summons"):
		if s.get("owner_f") == owner and not s.dead:
			var lt = owner.combat.lock_target if owner is Player and owner.combat else null
			if lt and is_instance_valid(lt) and not lt.is_dead():
				s.tgt = lt
			if s.tgt == null:
				s.tgt = Combat.nearest_enemy(s, 40.0 + s.height * 2.0)
			if s.tgt:
				s.special_cd = 0.0
				s.say("Anlaşıldı!", 1.2)


func show_cmd() -> void:
	if cmd_label == null:
		cmd_label = Label3D.new()
		cmd_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cmd_label.font_size = 42
		cmd_label.fixed_size = true   # ekrandaki boyu hep aynı: dev çağrının yanında yazı ekrana sığmıyordu
		cmd_label.pixel_size = 0.0007
		cmd_label.visibility_range_end = 70.0 + height * 5.0
		cmd_label.outline_size = 10
		cmd_label.no_depth_test = true
		cmd_label.modulate = Color(1.0, 0.85, 0.5)
		add_child(cmd_label)
	cmd_label.position = Vector3(0, height * 1.05 + 0.3, 0)
	cmd_label.text = "[%s]" % CMD_NAMES[command_of(owner_f)]
	cmd_label.visible = true
	var tw = cmd_label.create_tween()
	tw.tween_interval(2.5)
	tw.tween_callback(func(): cmd_label.visible = false)



func _ready() -> void:
	look = null
	var h: float = def.get("h", 2.0) * scale_m
	var length: float = def.get("len", 0.0) * scale_m
	var long_body = length > h * 1.5
	radius = clampf((length * 0.22 if long_body else h * 0.45), 0.25, 18.0)
	height = h
	if owner_f is Player:
		max_hp = def.get("hp", 200.0) * (1.0 + float(Game.profile.get("level", 1)) * 0.03) * (1.0 + LazyFx.g("Stats").skill(Game.profile, "summon_power") + LazyFx.g("Mastery").get_v(Game.profile, "kuchiyose") * 0.01)
	else:
		# düşman çağrısı: oyuncunun hasarıyla ölçeklenir (eskiden tanım canının tamamı + sahibin seviyesi: öldürülemiyordu)
		var plv = float(Game.profile.get("level", 1))
		max_hp = def.get("hp", 200.0) * 0.25 * (1.0 + plv * 0.03)
	hp = max_hp
	life = LazyFx.g("Contracts").TIER_LIFE[tier] * (1.0 + clampf(LazyFx.g("Contracts").mastery(contract) / 300.0, 0.0, 0.5))
	add_to_group("fighters")
	add_to_group("summons")
	collision_layer = 4
	collision_mask = 1 | 4
	if h >= 1.0:
		var cs = CollisionShape3D.new()
		var cap = CapsuleShape3D.new()
		cap.radius = radius
		cap.height = maxf(h, radius * 2.0 + 0.1)
		cs.shape = cap
		cs.position.y = cap.height * 0.5
		add_child(cs)
	parts = LazyFx.g("SummonModels").build(def.get("model", ""), h, length)
	add_child(parts["root"])
	if parts["anim"] == "bl":
		bl = load("res://scripts/actors/summon_bl.gd").new()
		add_child(bl)
		bl.setup(self)
	else:
		parts["root"].scale = Vector3.ONE * 0.05
		parts["root"].create_tween().tween_property(parts["root"], "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	get_tree().create_timer(0.45).timeout.connect(_make_solid)   # büyüme bitince: gövde katı olur (içinden geçilmez)
	if def.get("role", "") == "staff" and (owner_f is Player or owner_f is Enemy):
		_become_staff()
	# ortak jutsu: sahibi element jutsusu atınca katıl
	if owner_f is Player and Jutsu.has_signal("jutsu_cast"):
		Jutsu.jutsu_cast.connect(_on_owner_cast)


func _on_owner_cast(caster: Node, jid: String) -> void:
	if caster != owner_f or dead or global_position.distance_to(caster.global_position) > 60.0:
		return
	var j: Dictionary = Data.jutsu.get(jid, {})
	var el = String(j.get("element", ""))
	if el == "":
		var els: Array = j.get("elements", [])
		el = String(els[0]) if not els.is_empty() else ""
	if el != "":
		get_tree().create_timer(0.25).timeout.connect(combo.bind(el))


func is_dead() -> bool:
	return dead


func say(text: String, dur := 3.0) -> void:
	if bubble == null:
		bubble = Label3D.new()
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.font_size = 56
		bubble.fixed_size = true
		bubble.pixel_size = 0.0006
		bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bubble.width = 1100.0
		bubble.visibility_range_end = 70.0 + height * 5.0
		bubble.outline_size = 12
		bubble.modulate = Color(1, 0.97, 0.88)
		bubble.outline_modulate = Color(0.08, 0.06, 0.06)
		bubble.no_depth_test = true
		add_child(bubble)
	bubble.position = Vector3(0, height * 1.15 + 0.6, 0)
	bubble.text = "%s: %s" % [Lang.t(String(def.get("name", ""))).split(" (")[0], Lang.t(text)]   # Label3D kendisi çevirmez: çağrılar İngilizcede Türkçe konuşuyordu
	bubble.visible = true
	bubble_t = dur


## Uzun gövdeli dev çağrılar (yılan hükümdarı: 70 m, çöreklenir): isabet yalnız merkez kapsülde sayılıyordu,
## gövdeye/kafaya vuruşlar ıskalıyordu ("yılan ölmüyor"). Gövdenin kapladığı silindir + kafa (ağız) bölgesi
func hit_test(point: Vector3, extra: float) -> bool:
	if parts.has("segs"):
		return bl.seg_hit(point, extra)
	var base = global_position
	var length: float = float(def.get("len", 0.0)) * scale_m
	var reach = maxf(radius, length * 0.32)
	if point.y >= base.y - 2.0 and point.y <= base.y + height * 1.3:
		if Vector2(point.x - base.x, point.z - base.z).length() <= reach + extra:
			return true
	if parts.has("mouth") and parts.has("root"):
		var mp: Vector3 = (parts["root"] as Node3D).global_transform * (parts["mouth"] as Vector3)
		if point.distance_to(mp) <= height * 0.5 + extra:
			return true
	return false


func take_hit(info: Dictionary) -> void:
	if dead or (bl != null and bl.under):   # toprağın altındayken vurulamaz
		return
	var dmg: float = info.get("dmg", 5.0)
	if def.get("role", "") == "tank":
		dmg *= 0.5
	if bl != null:
		dmg *= bl.guard   # kabuğuna kapanmış
	hp -= dmg
	Combat.damage_number(global_position + Vector3.UP * (height + 0.5), dmg, Color(1, 0.8, 0.5))
	# Chikushōdō Çok Başlı Dev Köpek (kanon): her darbe aldığında bölünüp çoğalır (aile en çok 4)
	if def.get("split", false) and dmg > 0.0 and hp > 0.0 and owner_f != null and is_instance_valid(owner_f):
		var fam = int(owner_f.get_meta("rin_dogs", 1))
		if fam < 4:
			owner_f.set_meta("rin_dogs", fam + 1)
			var cl = Summon.new()
			cl.contract = contract
			cl.tier = tier
			cl.def = def
			cl.owner_f = owner_f
			cl.team = team
			cl.scale_m = scale_m
			get_tree().current_scene.add_child(cl)
			cl.global_position = global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * (radius * 2.0 + 1.0)
			cl.life = life
			cl.hp = maxf(hp, cl.max_hp * 0.5)
			Combat.popup_text(global_position + Vector3.UP * (height + 1.0), "Bölündü!", Color(0.8, 0.7, 1.0))
			FX.smoke_puff(cl.global_position + Vector3.UP * height * 0.5, maxf(1.0, height * 0.3), 14)
	if bl != null:
		if dmg > max_hp * 0.02:
			bl.hurt()
	elif parts.has("root"):
		var r: Node3D = parts["root"]
		var tw = r.create_tween()
		tw.tween_property(r, "position:y", 0.15 * clampf(height, 0.5, 4.0), 0.06)
		tw.tween_property(r, "position:y", 0.0, 0.12)
	if hp <= 0.0:
		dismiss()


## Geri gönder (duman), oyuncu biniyorsa indir
func dismiss() -> void:
	if dead:
		return
	dead = true
	if def.get("split", false) and owner_f != null and is_instance_valid(owner_f):
		owner_f.set_meta("rin_dogs", maxi(0, int(owner_f.get_meta("rin_dogs", 1)) - 1))
	_dismount()
	for k in markers:
		if is_instance_valid(markers[k]):
			markers[k].queue_free()
	if not (hp <= 0.0 and bl != null and bl.burst_out()):
		FX.smoke_puff(global_position + Vector3.UP * height * 0.5, maxf(1.2, height * 0.35), 20 + int(height * 2))
	Sfx.play("poof", global_position, clampf(1.5 - height * 0.04, 0.6, 1.5))
	if owner_f is Player and def.get("role", "") == "staff":
		Game.profile["equip"].erase("_staff_tmp")
	queue_free()


func _physics_process(dt: float) -> void:
	if Game.paused or dead:
		return
	if owner_f != null and not is_instance_valid(owner_f):
		owner_f = null   # çağıran öldü/silindi: silinmiş nesneye erişme (release'te çökme), çağrılan da gider
		dismiss()
		return
	life -= dt
	cd -= dt
	special_cd -= dt
	combo_cd -= dt
	bubble_t -= dt
	if bubble and bubble_t <= 0.0:
		bubble.visible = false
	if not is_instance_valid(owner_f):   # çağıran yok oldu: çağrı çözülür (eskiden her karede hata basıyordu)
		queue_free()
		return
	if owner_f is Player:
		var up = LazyFx.g("Contracts").TIER_UPKEEP[tier] * dt * maxf(0.2, 1.0 + LazyFx.g("Stats").skill(Game.profile, "summon_cost"))
		owner_f.chakra = maxf(0.0, owner_f.chakra - up)
		var cs: Dictionary = Game.profile.get("contracts", {}).get(contract, {})
		cs["mastery"] = float(cs.get("mastery", 0.0)) + dt
		if owner_f.chakra <= 0.0 and up > 0.0:
			say("Chakran bitti, gidiyorum!", 2.0)
			life = minf(life, 0.5)
	# çağıran ölünce sözleşme hayvanı da duman olup gider
	if life <= 0.0 or (owner_f != null and (not is_instance_valid(owner_f) or (owner_f.has_method("is_dead") and owner_f.is_dead()))):
		dismiss()
		return
	if bl != null and bl.ride_host():   # Katsuyu parçası yaralının omzunda
		pass
	elif bl != null and bl.locked():   # vuruş / teknik sürerken yerinde durur
		velocity = Vector3(0.0, velocity.y - 32.0 * dt, 0.0) if not def.get("fly", false) else Vector3.ZERO
		move_and_slide()
		_ground()
	elif mounted:
		_ride(dt)
	else:
		_ai(dt)
	_animate(dt)
	_follow_solids()
	_unstick(dt)
	if mounted:
		_seat_rider()
	_mount_check()


# ------------------------------------------------------------------ katı gövde
## Büyük çağrı (Manda yılanı, kurbağa, sümüklü böcek...) içinden geçilmez: modelin büyük parçaları dünya katmanında, parçanın
## KENDİ üçgenlerinden katı yüzey olur (kural: çarpışma görselin şeklinden, görünmez duvar yok); gövde ölçeksizdir, ölçek üçgenlere
## işlenir ve her fizik karesinde parçayı izler (kuyruklu canavarlardaki BeastRig çarpıştırıcılarıyla aynı izleme). Oyuncu üstüne
## çıkabilir, duvar koşusu yapabilir; çağrının kendi gövdesi bunlara takılmaz.
var _solids: Array = []   # [parça, gövde]
## Katı şekil önbelleği (tür + boy + parça): modelden yüz okumak (ekran kartından geri okuma) ve Jolt'un çarpışma ağacını
## kurması dev çağrıda 15-30 ms sürüyordu; aynı türün sonraki çağrıları hazır şekli paylaşır (Jolt ağacı şekil başına bir kez kurulur)
static var _shape_cache := {}
func _make_solid() -> void:
	if dead or not is_inside_tree() or height < 2.0 or not visible or parts.is_empty() or (bl != null and not bl.solid()):
		return
	if parts.has("segs"):   # kıvrılan gövde: parçalar kemiklerden
		for e in bl.solids():
			_add_solid(e[0], e[1])
		_follow_solids()
		return
	var list := []
	var all_mi: Array = (parts["root"] as Node).find_children("*", "MeshInstance3D", true, false)
	for idx in all_mi.size():
		var mi: MeshInstance3D = all_mi[idx]
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var sz: Vector3 = mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale()
		if sz.length() < 1.4:
			continue
		list.append([mi, sz, idx])   # idx: modeldeki sırası (düğüm adları her kurulumda değişir)
	list.sort_custom(func(a, b): return (a[1] as Vector3).length() > (b[1] as Vector3).length())
	for e in list.slice(0, 14):
		var mi: MeshInstance3D = e[0]
		var sc: Vector3 = mi.global_transform.basis.get_scale()
		# anahtarda ölçek yok: çene / gövde animasyonu ölçeği birkaç % oynatıyor, şekil zaten o anki pozdan alınıyordu (ilk kurulan kullanılır)
		var key := "%s|%.2f|%.2f|%s" % [def.get("model", ""), height, float(def.get("len", 0.0)) * scale_m, e[2]]
		var sh: ConcavePolygonShape3D = _shape_cache.get(key)
		if sh == null:
			var faces: PackedVector3Array = mi.mesh.get_faces()
			if faces.is_empty():
				continue
			if not sc.is_equal_approx(Vector3.ONE):
				faces = Transform3D(Basis.from_scale(sc), Vector3.ZERO) * faces
			sh = ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			sh.backface_collision = true
			if _shape_cache.size() > 120:
				_shape_cache.clear()
			_shape_cache[key] = sh
		var cs := CollisionShape3D.new()
		cs.shape = sh
		_add_solid(mi, cs)
	_follow_solids()


func _add_solid(part: Node3D, cs: CollisionShape3D) -> void:
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.top_level = true
		b.sync_to_physics = false
		b.add_child(cs)
		add_child(b)
		add_collision_exception_with(b)
		# çağıran kendi hayvanının gövdesinden geçer (2026-12-03: dev yılan sarmalı çağıranı 11 m duvarlı halkanın içine hapsediyordu;
		# binerken zaten çarpışmasız). Düşmanlar için gövde katı kalır.
		if is_instance_valid(owner_f) and owner_f is CharacterBody3D:
			owner_f.add_collision_exception_with(b)
		_solids.append([part, b])


## İÇİNDE SIKIŞMA (2026-12-03, oyuncu: "dev yılanın gövdesinin içinde kalıyorum; çağırınca ya da kafasından inince"): dev çağrının
## gövdesi kendi şeklinden katı (sarmal yılan halkası, iç yüzler de katı). Biri gövdenin İÇİNDE kalırsa (çağrı üstüne doğdu, inişte
## yanına bırakıldı, hayvan üstüne kıvrıldı) o kişi gövdeye çarpmaz, dışarı çıkınca (0.3 sn temiz) yeniden katı olur. Oyuncu ve NPC aynı.
var _ghost := {}   # dövüşçü -> temiz geçen süre
var _ghost_t := 0.0


func _unstick(dt: float) -> void:
	if _solids.is_empty():
		return
	_ghost_t -= dt
	if _ghost_t <= 0.0:
		_ghost_t = 0.25
		var reach: float = float(radius) * 2.0 + float(height) + 6.0
		for f in get_tree().get_nodes_in_group("fighters"):
			if f == self or not f is CharacterBody3D or _ghost.has(f) or not is_instance_valid(f):
				continue
			if f.global_position.distance_to(global_position) > reach:
				continue
			if _inside(f):
				for e in _solids:
					if is_instance_valid(e[1]):
						f.add_collision_exception_with(e[1])
				_ghost[f] = 0.0
	for f in _ghost.keys():
		if not is_instance_valid(f):
			_ghost.erase(f)
			continue
		if f == owner_f and mounted:
			continue
		_ghost[f] = 0.0 if _inside(f) else float(_ghost[f]) + dt
		if float(_ghost[f]) > 0.3:
			for e in _solids:
				if is_instance_valid(e[1]):
					f.remove_collision_exception_with(e[1])
			_ghost.erase(f)


## Dövüşçünün kendi çarpışma şekli şu an çağrının katı gövdesiyle kesişiyor mu
func _inside(f: CharacterBody3D) -> bool:
	var cs: CollisionShape3D = null
	for ch in f.get_children():
		if ch is CollisionShape3D and ch.shape and not ch.disabled:
			cs = ch
			break
	if cs == null:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cs.shape
	q.transform = cs.global_transform
	q.collision_mask = 1
	q.exclude = [f.get_rid()]
	var mine := {}
	for e in _solids:
		if is_instance_valid(e[1]):
			mine[e[1].get_rid()] = true
	for h in get_world_3d().direct_space_state.intersect_shape(q, 16):
		if mine.has(h["rid"]):
			return true
	return false


func _follow_solids() -> void:
	for e in _solids:
		var mi = e[0]
		var b = e[1]
		if not is_instance_valid(mi) or not is_instance_valid(b):
			continue
		var gt: Transform3D = mi.global_transform
		var want := Transform3D(gt.basis.orthonormalized(), gt.origin)
		if want.origin.distance_squared_to(b.global_position) > 0.0004 or want.basis.z.dot(b.global_transform.basis.z) < 0.9999:
			b.global_transform = want


# ------------------------------------------------------------------ yapay zekâ
func _ai(dt: float) -> void:
	var role: String = def.get("role", "fighter")
	var fly: bool = def.get("fly", false)
	if not fly:
		velocity.y -= 32.0 * dt
	# komut: hedef seçimi sahibin emrine göre
	var cmd = command_of(owner_f) if owner_f is Player else "saldir"
	var lt = owner_f.combat.lock_target if owner_f is Player and owner_f.combat else null
	if cmd == "takip":
		tgt = null
	elif cmd == "koru" and owner_f:
		if tgt == null or not is_instance_valid(tgt) or tgt.is_dead() or tgt.global_position.distance_to(owner_f.global_position) > 10.0:
			tgt = Combat.nearest_enemy(owner_f, 8.0)   # sahibine yaklaşan
	elif cmd == "bekle":
		if hold_pos == Vector3.INF:
			hold_pos = global_position
		if tgt == null or not is_instance_valid(tgt) or tgt.is_dead() or tgt.global_position.distance_to(hold_pos) > 12.0 + height:
			tgt = null
			for f in get_tree().get_nodes_in_group("fighters"):
				if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(hold_pos) < 9.0 + height:
					tgt = f
					break
	else:
		if lt and is_instance_valid(lt) and not lt.is_dead() and Combat.hostile(self, lt):
			tgt = lt   # kilitlediğin hedefe saldır
		elif tgt == null or not is_instance_valid(tgt) or tgt.is_dead():
			tgt = Combat.nearest_enemy(self, 30.0 + height * 2.0)
	if bl != null and special_cd <= 0.0 and bl.busy == "" and bl.care() != "":   # yaralı dost: hedef olmasa da şifa / koruma
		special_cd = _special_cd()
		_special()
		return
	var wish = Vector3.ZERO
	var spd: float = def.get("speed", 9.0)
	var keep = 5.0 + height * 0.5
	if role in ["scout", "tracker", "healer", "genjutsu", "tank"] and owner_f:
		# yanında dur, görevini yap
		var v = owner_f.global_position + owner_f.face_dir() * -2.0 + Vector3(2, 0, 0) - global_position
		v.y = 0
		if v.length() > 2.5:
			wish = v.normalized() * spd * minf(1.0, v.length() / 4.0)
		_support(role, dt)
	elif tgt:
		var v = tgt.global_position - global_position
		v.y = 0
		facing = atan2(-v.x, -v.z)
		if v.length() > (radius + tgt.radius + 1.5 + height * 0.25 if bl == null or bl.reach() <= 0.0 else bl.reach()):
			wish = v.normalized() * spd
		elif cd <= 0.0:
			cd = _attack_cd()
			_attack()
		if special_cd <= 0.0 and v.length() < 30.0 + height:
			special_cd = _special_cd()
			_special()
	elif cmd == "bekle" and hold_pos != Vector3.INF:
		var v = hold_pos - global_position
		v.y = 0
		if v.length() > 1.5:
			wish = v.normalized() * spd
	elif owner_f:
		var v = owner_f.global_position - global_position
		v.y = 0
		if v.length() > (keep * 0.6 if cmd in ["koru", "takip"] else keep):
			wish = v.normalized() * spd
	# aynı çağıranın hayvanları üst üste binmez: gövdeleri kadar aralık tutarlar (eskiden hepsi sahibinin dibinde iç içe duruyordu)
	var sep := Vector3.ZERO
	for o in get_tree().get_nodes_in_group("summons"):
		if o == self or not is_instance_valid(o) or o.dead or o.owner_f != owner_f:
			continue
		var dv: Vector3 = global_position - o.global_position
		dv.y = 0.0
		var need: float = (body_span() + float(o.body_span())) * 0.6 + 2.0
		if dv.length() < need:
			if dv.length() < 0.05:
				dv = Vector3(cos(float(get_instance_id() % 628) * 0.01), 0, sin(float(get_instance_id() % 628) * 0.01))
			sep += dv.normalized() * (need - dv.length())
	if sep != Vector3.ZERO:
		wish += sep.limit_length(1.0) * spd * (0.6 if tgt else 1.6)
	if wish.length() > 0.1 and (sep == Vector3.ZERO or tgt == null):
		facing = lerp_angle(facing, atan2(-wish.x, -wish.z), minf(1.0, dt * 6.0))
	velocity.x = wish.x
	velocity.z = wish.z
	if fly:
		var gh = Game.jutsu_floor_at(global_position).y
		var want = gh + (2.0 + height * 0.6 if tgt == null else 1.0 + height * 0.3)
		velocity.y = clampf((want - global_position.y) * 2.0, -10.0, 10.0)
	move_and_slide()
	_ground()
	if not fly and height >= 5.0 and not String(def.get("model", "")).begins_with("snake") and not String(def.get("model", "")).begins_with("slug"):
		LazyFx.g("GiantSteps").track(self, height, facing, height * 0.2, "web" if String(def.get("model", "")).begins_with("toad") else "paw", owner_f)


func _ground() -> void:
	if def.get("fly", false) and not mounted:
		return
	var g = Game.jutsu_floor_at(global_position).y
	if global_position.y < g or (is_on_floor() == false and global_position.y - g < 0.3):
		global_position.y = g
		velocity.y = 0


## Destek rolleri: işaretle, iyileştir, iz sür, genjutsu
func _support(role: String, dt: float) -> void:
	match role:
		"scout":
			if cd <= 0.0:
				cd = 1.0
				for f in get_tree().get_nodes_in_group("fighters"):
					if Combat.hostile(owner_f, f) and not f.is_dead() and f.global_position.distance_to(global_position) < 70.0:
						_mark(f, Color(1.0, 0.85, 0.3))
				if tgt and special_cd <= 0.0 and tgt.global_position.distance_to(global_position) < 18.0:
					special_cd = 4.0
					if bl != null:
						_special()
					else:
						_water_gun(tgt)
		"tracker":
			if cd <= 0.0:
				cd = 2.0
				var far = Combat.nearest_enemy(self, 160.0)
				if far:
					_mark(far, Color(1.0, 0.6, 0.3))
					if special_cd <= 0.0:
						special_cd = 6.0
						say("Kokusu buradan geliyor!", 2.0)
				elif Missions.has_marker and special_cd <= 0.0:
					special_cd = 10.0
					say("Hedefin izi pusulanın gösterdiği yönde!", 2.5)
		"healer":
			if bl != null:
				bl.seek_host()
			elif owner_f and owner_f.hp < owner_f.max_hp:
				owner_f.hp = minf(owner_f.max_hp, owner_f.hp + 6.0 * dt * (1.0 + tier))
				if cd <= 0.0:
					cd = 1.5
					FX.aura(owner_f, Color(0.5, 1.0, 0.6), 0.6, Vector3(0, 0.9, 0), 0.8)
		"genjutsu":
			if cd <= 0.0 and tgt and tgt.global_position.distance_to(global_position) < 20.0:
				cd = 6.0
				_special()
		"tank":
			if owner_f:
				Buffs.add("summon_tank", 1.5, {"armor": 0.75})
	# destek çağrıları da imza tekniğini kullanır (iz sürücü, tank, şifacı değil)
	if role in ["tracker", "tank"] and special_cd <= 0.0 and tgt and is_instance_valid(tgt) and not tgt.is_dead() and tgt.global_position.distance_to(global_position) < 25.0:
		special_cd = 8.0
		_special()


func _mark(f: Node3D, col: Color) -> void:
	var id = f.get_instance_id()
	if markers.has(id) and is_instance_valid(markers[id]):
		return
	var l = Label3D.new()
	l.text = "▼"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.002
	l.font_size = 52
	l.modulate = col
	l.outline_size = 8
	f.add_child(l)
	l.position = Vector3(0, f.height + 0.8, 0)
	markers[id] = l


func _front(d := 0.0) -> Vector3:
	return global_position + face_dir() * (radius + 1.0 + d) + Vector3.UP * height * 0.4


## Temel saldırı: türe göre
var attack_anim_t = 0.0
var skill_anim_t = 0.0   # imza tekniği duruşu
## Çağrıya özel teknik hareketi: rear = şahlanıp ön ayakla döver · spin = kendi ekseninde fırıl döner (kabuk / orak) · charge = başı eğip yere basarak hücum
## spit = geri yaslanıp öne püskürtür · howl = başı göğe kaldırıp ulur/çeker · pounce = yere sinip fırlar · slash = yana açılıp geniş savurur
const SKILL_STYLE = {"toad_small": "spit", "toad_mid": "slash", "toad_boss": "slash", "slug_frag": "howl", "slug_acid": "spit", "slug_queen": "rear",
	"dog_small": "howl", "dog_pack": "pounce", "dog_giant": "pounce", "wolf_giant": "howl", "wolf3_giant": "howl", "cat_small": "pounce", "cat_giant": "howl",
	"turtle_small": "spin", "turtle_giant": "rear", "weasel_trio": "spin", "salamander": "spit", "spider": "rear", "baku": "howl",
	"hozuki_hound": "spit", "rin_rhino": "charge", "rin_ox": "charge", "rin_panda": "rear", "rin_chameleon": "spit", "rin_dog": "howl", "rin_centipede": "rear", "rin_crab": "spit"}


## Vuruş aralığı: küçük çağrı ~2 sn, dev çağrı ~4 sn (eskiden 1.2-3 sn: "her saniye vuruyor")
func _attack_cd() -> float:
	return clampf(2.0 + height * 0.12, 2.0, 4.0)


func _special_cd() -> float:
	return 12.0 + height * 0.3


func _attack() -> void:
	attack_anim_t = 0.7   # prosedürel modeller de saldırı pozunu kullanır (şahin pençeleri vb.)
	if parts.get("player") and parts["player"].has_animation(parts["anims"]["attack"]):
		parts["player"].play(parts["anims"]["attack"], 0.1)
	for sa in parts["root"].find_children("SnakeAnim*", "", true, false):   # yılan: ısırma atılışı
		sa.bite()
	# denge: çağrılar tek başına kuyruklu canavar kesiyordu — seviye çarpanı ve taban düşürüldü, dev hedeflere yarı hasar
	# çağrılan, oyuncunun jutsu gücüyle yarı oranda büyür (yüksek seviyede işe yaramaz kalmasın, tek başına da savaşı bitirmesin)
	# sürü çağrıları (gelincik üçlüsü, köpek sürüsü): üye başına hasar sürü büyüklüğünün kareköküne bölünür
	var dmg: float = def.get("dmg", 20.0) * 0.4 / sqrt(maxf(1.0, float(def.get("count", 1)))) * (1.0 + float(Game.profile.get("level", 1)) * 0.025) * (1.0 + LazyFx.g("Stats").skill(Game.profile, "summon_power") + LazyFx.g("Stats").skill(Game.profile, "squad") + LazyFx.g("Mastery").get_v(Game.profile, "kuchiyose") * 0.01)
	if tgt != null and is_instance_valid(tgt) and (tgt.has_method("hit_test") or tgt.get("arch") is Dictionary and (tgt.arch as Dictionary).has("style")):
		dmg *= 0.5
	if bl != null:
		bl.attack(dmg)
		return
	var model: String = def.get("model", "")
	var pt = _front(height * 0.15)
	if model.begins_with("toad"):
		hop_t = 0.0  # zıpla ve ez
		get_tree().create_timer(0.45).timeout.connect(func():
			if dead:
				return
			var at = _front(height * 0.1)
			FX.impact(at, Color(1, 0.8, 0.5), clampf(height * 0.25, 0.6, 4.0))
			var inf = {"dmg": dmg, "knock": 8.0 + height, "launch": 3.0 + height * 0.3, "kind": "heavy", "hitstop": 0.06, "dir": face_dir()}
			if height > 4.0:   # dev kurbağa: iniş önündeki bütün alanı ezer
				Combat.hit_zone(self, global_position, face_dir(), radius + height * 0.9, 70.0, height, inf)
			else:
				Combat.hit_sphere(self, at, 1.5 + height * 0.35, inf)
			Sfx.play("boom" if height > 5.0 else "punch", at, clampf(1.3 - height * 0.03, 0.5, 1.3))
			if Game.world and height > 5.0:
				Game.world.env.add_shake(clampf(height * 0.05, 0.2, 1.5)))
	elif model.begins_with("snake") or model == "salamander":
		var inf = {"dmg": dmg, "knock": 6.0, "kind": "heavy", "stun": 0.6, "dir": face_dir()}
		if height > 4.0:
			Combat.hit_zone(self, global_position, face_dir(), radius + height * 0.9, 40.0, height, inf)
		else:
			Combat.hit_sphere(self, pt, 1.2 + height * 0.3, inf)
		FX.hit_spark(pt, Color(0.75, 0.5, 1.0), clampf(height * 0.2, 0.6, 3.0))
		if tgt:
			tgt.apply_status("slow", 3.0)
		Sfx.play("whoosh", pt, 0.7)
	elif model.begins_with("slug"):
		_acid(pt, dmg)
	else:
		var inf = {"dmg": dmg, "knock": 4.0 + height * 0.5, "kind": "light" if height < 2.0 else "heavy", "dir": face_dir()}
		if height > 4.0:
			Combat.hit_zone(self, global_position, face_dir(), radius + height * 0.8, 60.0, height, inf)
		else:
			Combat.hit_sphere(self, pt, 1.0 + height * 0.3, inf)
		FX.hit_spark(pt, Color(1, 0.9, 0.7), clampf(height * 0.2, 0.5, 3.0))
		Sfx.play("punch", pt)


## İmza teknikleri: her çağrı kendi tekniğini çağrıldıktan hemen sonra (ilk özel bekleme ~1 sn) ve aralıklarla kullanır.
## Tekniğin adı ekrana yazılır (oyuncu ne olduğunu görsün)
const SIG_NAME := {"hozuki_hound": "Sōtō Kaen", "toad_small": "Suiton: Kurbağa Tükürüğü", "toad_mid": "Dil Kamçısı", "toad_boss": "Suiton: Teppōdama", "snake_swarm": "Sen'ei Jashu",
	"snake_giant": "Yılan Sarması", "snake_boss": "Hükümdarın Sarması", "slug_acid": "Zesshi Nensan (Asit Püskürtme)", "slug_queen": "Bölünme: Şifa Dalgası",
	"hawk_small": "Keskin Göz", "hawk_mount": "Kanat Fırtınası", "hawk_giant": "Gök Kasırgası", "dog_small": "Ninken Takibi", "dog_pack": "Doton: Ninken Tuzağı",
	"wolf_giant": "Çift Çene Saldırısı", "dog_giant": "Ninken Isırığı", "baku": "Baku: Her Şeyi Emen Nefes", "monkey_small": "Maymun Atlayışı", "crow_flock": "Karga Yanılsaması", "salamander": "Zehir Sisi",
	"turtle_small": "Kabuk Kalkanı", "turtle_giant": "Ada Kabuğu: Dönen Kale", "weasel_trio": "Kamaitachi no Jutsu", "cat_small": "Kedi Pençesi",
	"cat_giant": "Kedi Ruhu Alevi", "spider": "Kumo Shibari (Örümcek Ağı)"}


func _special() -> void:
	if bl != null:
		if not bl.special(float(def.get("dmg", 20.0)) * 0.6):
			special_cd = 0.4   # süren hareket bitince yeniden dener
		return
	skill_anim_t = 1.0
	for sa in parts["root"].find_children("SnakeAnim*", "", true, false):   # yılan: teknikte de başını geri çekip atılır
		sa.bite()
	var model: String = def.get("model", "")
	var role: String = def.get("role", "")
	var nm = String(def.get("sig_name", SIG_NAME.get(model, "")))
	if nm != "":
		var sig_col: Color = LazyFx.g("Contracts").DEFS[contract]["color"] if LazyFx.g("Contracts").DEFS.has(contract) else Color(0.8, 0.5, 0.3)
		Combat.popup_text(global_position + Vector3.UP * (height + 1.2), nm + "!", sig_col.lightened(0.35))
	var dmg: float = def.get("dmg", 20.0) * 0.6
	match model:
		"rin_rhino", "rin_ox":   # Chikushōdō: boynuzlu hücum — öne yıkarak koşar
			var dir = face_dir()
			var to = global_position + dir * (8.0 + height)
			to.y = Game.jutsu_floor_at(to).y
			var tw = create_tween()
			tw.tween_property(self, "global_position", to, 0.45).set_trans(Tween.TRANS_QUAD)
			for k in 4:
				get_tree().create_timer(0.1 * k).timeout.connect(func():
					if not dead:
						Combat.hit_sphere(self, global_position + dir * height * 0.6 + Vector3.UP * height * 0.4, height * 0.6, {"dmg": dmg * 0.5, "knock": 22.0, "launch": 5.0, "kind": "heavy", "dir": dir})
						FX.dust(global_position, 1.2))
		"rin_crab":   # Suiton: Haran Banshō — ağızdan dalga dalga köpük kabarcıkları, yolundakileri savurur
			var dir = face_dir()
			var mo = global_position + Vector3.UP * height * 0.5 + dir * height * 0.8
			for k in 6:
				get_tree().create_timer(0.08 * k).timeout.connect(func():
					if dead:
						return
					VFX.puffs(mo + dir * k * 1.5, {"amount": 22, "life": 0.9, "size": 0.9, "radius": 1.2, "vmin": 6, "vmax": 12, "dir": dir, "spread": 25.0, "add": false,
						"colors": [Color(0.95, 0.98, 1, 0.9), Color(0.7, 0.85, 1, 0.6), Color(0.7, 0.85, 1, 0)]})
					Combat.hit_sphere(self, mo + dir * (2.0 + k * 2.0), 2.4, {"dmg": dmg * 0.25, "knock": 12.0, "launch": 2.0, "kind": "heavy", "element": "suiton", "dir": dir}))
		"rin_centipede":   # yere dalıp hedefin altından fırlar
			if tgt:
				var at = tgt.global_position
				FX.dust(global_position, 2.0)
				global_position = at - face_dir() * 2.0
				FX.dust(global_position, 2.5)
				VFX.debris(at, Color(0.5, 0.42, 0.32), 14, 8.0, 0.4)
				Combat.hit_sphere(self, at + Vector3.UP, height * 0.9, {"dmg": dmg, "knock": 10.0, "launch": 9.0, "kind": "heavy"})
		"rin_panda":   # iki pençeyle yere vurur
			Combat.hit_sphere(self, _front(height * 0.3), height * 0.7, {"dmg": dmg, "knock": 14.0, "launch": 6.0, "kind": "heavy"})
			VFX.cracks(_front(0.0), height * 0.8)
		"toad_mid":
			if tgt:  # dil ile yakala ve çek
				var from = global_position + Vector3.UP * height * 0.5
				VFX.bolt(from, tgt.global_position + Vector3.UP, Color(0.95, 0.45, 0.55), 0.18, 0.3, 0)
				var v = global_position - tgt.global_position
				tgt.velocity = v.normalized() * minf(25.0, v.length() * 2.0) + Vector3.UP * 3.0
				tgt.apply_status("stun", 1.0)
		"toad_small":
			if tgt:   # küçük su mermisi: hasarı az, hedefi kısa süre sersemletir
				_water_gun(tgt, 0.7)
				tgt.apply_status("slow", 1.5)
		"toad_boss":
			_boss_toad_n += 1
			match _boss_toad_n % 3:
				1:
					_water_gun(tgt, 3.0)
				2:
					_toad_oil(tgt)
				0:
					_toad_blade(tgt)
		"snake_swarm":
			if tgt:   # yılanlar kollardan fırlayıp bağlar
				for k in 4:
					var a = TAU * k / 4.0
					VFX.bolt(global_position + Vector3(cos(a), 0.3, sin(a)), tgt.global_position + Vector3.UP, Color(0.55, 0.35, 0.75), 0.12, 0.4, 0)
				tgt.apply_status("bind", 2.0)
				Combat.hit_sphere(self, tgt.global_position + Vector3.UP, 1.2, {"dmg": dmg * 0.5, "knock": 0.0, "kind": "light"})
		"snake_giant", "snake_boss":
			if tgt:  # sarma: uzun bağlama, çevresinde dönen halkalar
				tgt.apply_status("bind", 2.5 + tier)
				Combat.hit_sphere(self, tgt.global_position + Vector3.UP, 2.0 + height * 0.2, {"dmg": dmg * 0.6, "knock": 0.0, "kind": "light"})
				for k in 3:
					FX.ring(tgt.global_position + Vector3.UP * (0.5 + k * 0.6), Color(0.6, 0.4, 0.8), 1.6 + height * 0.1, 0.8, false)
		"slug_acid":
			if tgt:   # dilinden yere asit püskürtür, değdiği yer erir
				var at = tgt.global_position
				for k in 5:
					_acid(at + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)), dmg * 0.4)
		"slug_queen":
			_split_heal()
		"hawk_small":
			if tgt:
				_mark(tgt, Color(1.0, 0.85, 0.3))
				tgt.apply_status("slow", 2.0)
		"hawk_mount", "hawk_giant":
			_gust()
		"baku":
			_baku_inhale()
		"hozuki_hound":
			LazyFx.g("TenroClanFX").hound_breath(self, tgt, dmg)   # iki ağızdan ateş (kanon)
		"dog_small":
			if tgt:   # izini sürüp topuğundan ısırır
				_mark(tgt, Color(1.0, 0.6, 0.3))
				tgt.apply_status("slow", 2.5)
				Combat.hit_sphere(self, tgt.global_position + Vector3.UP * 0.4, 1.2, {"dmg": dmg * 0.6, "knock": 2.0, "kind": "light"})
		"wolf_giant", "dog_giant", "dog_pack":
			if tgt:   # köpekler yerden fırlayıp ısırır ve tutar
				var at = tgt.global_position
				for k in 6:
					var q = at + Vector3(cos(k * 1.05), 0, sin(k * 1.05)) * 1.4
					VFX.debris(q, Color(0.5, 0.42, 0.32), 6, 6.0)
				FX.ring(at + Vector3.UP * 0.2, Color(0.55, 0.45, 0.35), 3.0, 0.4)
				tgt.apply_status("bind", 2.0)
				Combat.hit_sphere(self, at + Vector3.UP, 1.8, {"dmg": dmg * 0.7, "knock": 0.0, "kind": "heavy"})
		"monkey_small":
			if tgt:   # havaya sıçrayıp tepeden tekme
				var land = tgt.global_position
				var from = global_position
				var tw = create_tween()
				tw.tween_method(func(x: float):
					if is_instance_valid(self):
						global_position = from.lerp(land, x) + Vector3.UP * sin(x * PI) * 4.0, 0.0, 1.0, 0.5)
				tw.tween_callback(func():
					Combat.hit_sphere(self, land + Vector3.UP, 1.8, {"dmg": dmg * 1.2, "knock": 10.0, "launch": 5.0, "kind": "heavy"})
					FX.impact(land + Vector3.UP * 0.5, Color(1, 0.85, 0.5), 1.0))
		"crow_flock":
			_crow_genjutsu()
		"salamander":
			_poison_mist(global_position + face_dir() * 6.0, 10.0 + height)
		"turtle_small", "turtle_giant":
			_shell(model == "turtle_giant")
		"weasel_trio":
			for i in 3:
				var d = face_dir().rotated(Vector3.UP, (i - 1) * 0.3)
				for k in 5:
					Combat.hit_sphere(self, global_position + Vector3.UP + d * (2.0 + k * 2.5), 1.4, {"dmg": dmg * 0.6, "knock": 6.0, "kind": "light", "element": "fuuton", "dir": d})
				FX.ring(global_position + Vector3.UP + d * 7.0, Color(0.85, 1.0, 0.9), 3.0, 0.3, false, d)
			FX.speed_lines(global_position + Vector3.UP, face_dir())
			Sfx.play("wind", global_position, 1.3)
		"cat_small":
			if tgt:   # üç pençe izi
				for k in 3:
					get_tree().create_timer(k * 0.12).timeout.connect(func():
						if is_instance_valid(tgt) and is_instance_valid(self):
							Combat.hit_sphere(self, tgt.global_position + Vector3.UP, 1.2, {"dmg": dmg * 0.45, "knock": 2.0, "kind": "light"})
							FX.hit_spark(tgt.global_position + Vector3.UP, Color(1, 0.9, 0.7), 0.8))
		"cat_giant":
			if tgt:
				Combat.hit_sphere(self, tgt.global_position + Vector3.UP, 4.0, {"dmg": dmg * 0.8, "knock": 10.0, "kind": "heavy", "element": "katon"})
				FX.impact(tgt.global_position + Vector3.UP, Color(0.35, 0.6, 1.0), 2.5)
				VFX.embers(tgt.global_position + Vector3.UP, Color(0.4, 0.65, 1.0), 20, 6.0, 1.0)
		"spider":
			if tgt:
				tgt.apply_status("bind", 3.0)
				for k in 6:
					var a = TAU * k / 6.0
					VFX.bolt(tgt.global_position + Vector3(cos(a) * 2.2, 0.2, sin(a) * 2.2), tgt.global_position + Vector3.UP * 1.2, Color(0.95, 0.95, 0.9), 0.06, 0.8, 0)
				FX.ring(tgt.global_position + Vector3.UP * 0.5, Color(0.95, 0.95, 0.9), 2.5, 0.6)
		_:
			if role == "fighter" and tgt:
				_attack()


## Karga sürüsü: hedefin çevresinde kargalar dağılır, göz göze gelen sersemler (genjutsu)
func _crow_genjutsu() -> void:
	var c = tgt.global_position if tgt else global_position + face_dir() * 6.0
	for f in get_tree().get_nodes_in_group("fighters"):
		if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(c) < 8.0:
			f.apply_status("stun", 2.0)
	FX.burst(c + Vector3.UP * 1.5, {"amount": 40, "life": 1.2, "add": false, "size": 0.45, "vmin": 3, "vmax": 8,
		"colors": [Color(0.06, 0.06, 0.08, 1), Color(0.1, 0.1, 0.12, 0)]})
	FX.ring(c + Vector3.UP * 1.6, Color(0.75, 0.1, 0.15), 3.5, 0.5, false)


## Kaplumbağa: sahibinin önünde kabuk kalkanı (hasar azaltma); dev olanı kabuğuna çekilip dönerek çarpar
func _shell(giant: bool) -> void:
	if owner_f:
		Buffs.add("summon_tank", 5.0, {"armor": 0.5})
		FX.ring(owner_f.global_position + Vector3.UP * 1.0, Color(0.4, 0.7, 0.5), 2.4, 0.6, false)
	if giant:
		var o = global_position
		var tw = create_tween()
		tw.tween_property(parts["root"], "rotation:y", parts["root"].rotation.y + TAU * 2.0, 1.2)
		for k in 5:
			get_tree().create_timer(k * 0.24).timeout.connect(func():
				if is_instance_valid(self):
					Combat.hit_sphere(self, global_position + Vector3.UP * height * 0.4, radius + height * 0.3, {"dmg": def.get("dmg", 40.0) * 0.5, "knock": 16.0, "launch": 4.0, "kind": "heavy"})
					FX.ring(o + Vector3.UP * 0.4, Color(0.4, 0.6, 0.45), radius + height * 0.6, 0.3))


var _boss_toad_n := 0


## Dev kurbağa: Gamayudan — ağızdan kalın yağ seli; yere yağ gölü (içindekiler yavaşlar, ateşle tutuşur)
func _toad_oil(t: Node3D) -> void:
	if t == null:
		return
	Combat.popup_text(global_position + Vector3.UP * (height + 0.6), "Gamayudan!", Color(1, 0.8, 0.35))
	var from = global_position + (parts["root"].transform.basis * parts.get("mouth", Vector3.UP)) if parts.has("root") else global_position
	var dir = (t.global_position + Vector3.UP - from).normalized()
	for k in 10:
		Combat.hit_sphere(self, from + dir * (1.5 + k * 2.5), 1.6 + height * 0.06, {"dmg": 14.0, "knock": 9.0, "kind": "heavy", "dir": dir})
	FX.burst(from, {"amount": 60, "life": 0.9, "add": false, "size": 1.0 + height * 0.05, "vmin": 14, "vmax": 24, "dir": dir, "spread": 9.0,
		"colors": [Color(0.95, 0.78, 0.3, 0.95), Color(0.75, 0.55, 0.18, 0)]})
	Sfx.play("water", from, 0.6)
	var at = t.global_position
	var pool = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 5.0; cm.bottom_radius = 5.0; cm.height = 0.05
	pool.mesh = cm
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.58, 0.18, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool.material_override = mat
	get_tree().current_scene.add_child(pool)
	pool.global_position = Vector3(at.x, Game.jutsu_floor_at(at).y + 0.04, at.z)
	var tw = pool.create_tween()
	for k in 12:
		tw.tween_callback(func():
			for f in get_tree().get_nodes_in_group("fighters"):
				if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(pool.global_position) < 5.0:
					f.apply_status("slow", 1.0))
		tw.tween_interval(0.5)
	tw.tween_callback(pool.queue_free)


## Dev kurbağa: belindeki dev kılıçla geniş yatay savuruş
func _toad_blade(t: Node3D) -> void:
	Combat.popup_text(global_position + Vector3.UP * (height + 0.6), "Kurbağa Kılıcı!", Color(0.85, 0.9, 1.0))
	var dir = face_dir() if t == null else (t.global_position - global_position).normalized()
	attack_anim_t = 0.7
	get_tree().create_timer(0.3).timeout.connect(func():
		if dead:
			return
		Combat.hit_zone(self, global_position, dir, radius + height * 1.4, 80.0, height * 0.6, {"dmg": def.get("dmg", 20.0) * 0.9, "knock": 18.0, "launch": 5.0, "kind": "heavy", "dir": dir})
		var c = global_position + Vector3.UP * height * 0.4
		for k in 9:   # beyaz yay izi
			var a = deg_to_rad(-80.0 + k * 20.0)
			var q = c + dir.rotated(Vector3.UP, a) * (radius + height * 1.1)
			FX.burst(q, {"amount": 6, "life": 0.3, "add": true, "size": 0.8 + height * 0.04, "vmin": 1, "vmax": 3, "dir": Vector3.UP, "spread": 30.0,
				"colors": [Color(0.95, 0.97, 1.0, 0.9), Color(0.7, 0.8, 1.0, 0)]})
		Sfx.play("whoosh", c, 0.5)
		if Game.world:
			Game.world.env.add_shake(clampf(height * 0.04, 0.2, 1.0)))


func _water_gun(t: Node3D, scale := 1.0) -> void:
	if t == null:
		return
	var from = global_position + (parts["root"].transform.basis * parts.get("mouth", Vector3.UP)) if parts.has("root") else global_position
	var dir = (t.global_position + Vector3.UP - from).normalized()
	for k in 8:
		Combat.hit_sphere(self, from + dir * (1.0 + k * 2.0 * scale), 0.8 * scale, {"dmg": 10.0 * scale, "knock": 5.0 * scale, "kind": "light", "element": "suiton", "dir": dir})
	FX.burst(from, {"amount": 18, "life": 0.5, "add": false, "size": 0.4 * scale, "vmin": 10, "vmax": 18, "dir": dir, "spread": 6.0,
		"colors": [Color(0.6, 0.85, 1.0, 0.9), Color(0.5, 0.75, 1.0, 0)]})
	Sfx.play("water", from, 1.2)


func _acid(at: Vector3, dmg: float) -> void:
	Combat.hit_sphere(self, at, 1.5 + height * 0.3, {"dmg": dmg, "knock": 3.0, "kind": "light", "element": "suiton"})
	for f in get_tree().get_nodes_in_group("fighters"):
		if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(at) < 2.0 + height * 0.3:
			f.apply_status("slow", 3.0)
	FX.burst(at, {"amount": 26, "life": 0.7, "add": false, "size": 0.5, "vmin": 2, "vmax": 6, "gravity": Vector3(0, -8, 0),
		"colors": [Color(0.6, 0.95, 0.3, 1), Color(0.4, 0.8, 0.2, 0)]})
	Sfx.play("water", at, 0.7)


func _split_heal() -> void:
	# kraliçe: küçük parçalara bölünüp herkesi iyileştirir
	if owner_f == null:
		return
	say("Bölünüyorum! Herkes iyileşsin!", 2.5)
	# parçalar peş peşe kopar (her biri ayrı karede kurulur: altısı birden tek karede ~21 ms takılma yapıyordu)
	for i in 6:
		get_tree().create_timer(0.05 * i).timeout.connect(func():
			if dead or not is_instance_valid(owner_f):
				return
			var s = Summon.new()
			s.contract = contract
			s.tier = 0
			s.def = LazyFx.g("Contracts").DEFS[contract]["tiers"][0]
			s.owner_f = owner_f
			s.team = team
			get_tree().current_scene.add_child(s)
			s.life = 12.0
			s.global_position = global_position + Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * (radius + 2.0))
	if owner_f:
		owner_f.hp = minf(owner_f.max_hp, owner_f.hp + owner_f.max_hp * 0.25)
		FX.aura(owner_f, Color(0.5, 1, 0.6), 1.2, Vector3(0, 0.9, 0), 1.5)


## Baku (kanon): ağzını açıp önündeki her şeyi içine çeker; çekilenler rüzgârla yıpranır, sonunda ısırılır
func _baku_inhale() -> void:
	Sfx.play("wind", global_position, 0.6)
	var rng_m = 24.0 + height
	for k in 16:
		get_tree().create_timer(k * 0.15).timeout.connect(func():
			if not is_instance_valid(self) or is_dead():
				return
			var dir = face_dir()
			var mouth = global_position + dir * (height * 1.6) + Vector3.UP * height * 0.4
			FX.speed_lines(mouth + dir * rng_m * 0.5, -dir)
			if k % 4 == 0:
				FX.ring(mouth + dir * (rng_m * (1.0 - k / 16.0)), Color(0.85, 0.95, 1.0), 4.0 + height * 0.4, 0.35, false, -dir)
			for f in get_tree().get_nodes_in_group("fighters"):
				if not Combat.hostile(self, f) or f.is_dead():
					continue
				var to: Vector3 = f.global_position - mouth
				if to.length() > rng_m or to.normalized().dot(dir) < 0.35:
					continue
				var pull = minf(to.length(), 2.4)
				f.global_position -= to.normalized() * pull
				if k % 4 == 3:
					f.take_hit({"dmg": def.get("dmg", 30.0) * 0.18, "knock": 0.0, "kind": "light", "element": "fuuton", "attacker": self})
				if k == 15 and to.length() < height * 0.9 + 2.0:
					f.take_hit({"dmg": def.get("dmg", 30.0) * 0.9, "knock": 14.0, "launch": 5.0, "kind": "heavy", "dir": dir, "attacker": self}))


func _gust() -> void:
	var c = global_position + face_dir() * (6.0 + height)
	for f in get_tree().get_nodes_in_group("fighters"):
		if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(c) < 6.0 + height * 0.8:
			var d = (f.global_position - global_position).normalized()
			f.take_hit({"dmg": def.get("dmg", 30.0) * 0.7, "knock": 18.0, "launch": 6.0, "kind": "heavy", "element": "fuuton", "dir": d})
	FX.ring(c, Color(0.85, 0.95, 1.0), 6.0 + height * 0.6, 0.5)
	Sfx.play("wind", c, 0.8)


func _poison_mist(at: Vector3, r: float) -> void:
	FX.burst(at + Vector3.UP * 2.0, {"amount": 60, "life": 4.0, "add": false, "size": 3.0, "vmin": 0.5, "vmax": 2.0, "gravity": Vector3(0, 0.3, 0),
		"colors": [Color(0.55, 0.35, 0.65, 0.6), Color(0.4, 0.25, 0.5, 0)]})
	var hits = func():
		for f in get_tree().get_nodes_in_group("fighters"):
			if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(at) < r:
				f.apply_status("slow", 2.0)
				f.take_hit({"dmg": 6.0, "knock": 0.0, "kind": "light"})
	for k in 4:
		get_tree().create_timer(0.5 + k).timeout.connect(hits)


# ------------------------------------------------------------------ ortak jutsu (oyuncunun elementiyle)
func combo(el: String) -> void:
	if combo_cd > 0.0 or dead:
		return
	var model: String = def.get("model", "")
	var t = tgt if tgt else Combat.nearest_enemy(self, 60.0)
	var from = global_position + parts["root"].transform.basis * parts.get("mouth", Vector3.UP * height * 0.5)
	var dir = owner_f.cam_forward() if (t == null and owner_f is Player) else ((t.global_position + Vector3.UP - from).normalized() if t else face_dir())
	var name = ""
	if bl != null and (model.begins_with("slug") and el == "suiton" or model == "salamander" and el == "fuuton" or model in ["hawk_giant", "hawk_mount"] and el == "fuuton"):
		# çağıranın elementi hayvanın kendi tekniğini güçlendirir (asit + su, zehir sisi + rüzgâr, kanat + rüzgâr)
		var a: String = "zesshi" if el == "suiton" else ("dokugiri" if model == "salamander" else ("kaza_firtina" if model == "hawk_mount" else "kanat"))
		if model == "slug_frag" or not bl.special(float(def.get("dmg", 20.0)) * 1.1, a):
			return
		name = {"zesshi": "Zesshi Nensan Dalgası (Asit + Su)", "dokugiri": "Zehirli Sis Fırtınası (Rüzgar + Sis)", "kanat": "Şahin Kasırgası (Rüzgar)", "kaza_firtina": "Şahin Kasırgası (Rüzgar)"}[a]
	elif model.begins_with("toad") and tier >= 1 and el == "katon":
		name = "Gamayu Endan (Kurbağa Yağı Ateş Mermisi)"
		for k in 14:
			Combat.hit_sphere(self, from + dir * (2.0 + k * 3.0), 2.0 + height * 0.12, {"dmg": 30.0 + height * 4.0, "knock": 10.0, "kind": "heavy", "element": "katon", "dir": dir})
		FX.burst(from + dir * 2.0, {"amount": 80, "life": 1.0, "size": 2.0 + height * 0.1, "vmin": 20, "vmax": 34, "dir": dir, "spread": 8.0,
			"colors": [Color(1.0, 0.85, 0.3, 1), Color(1.0, 0.35, 0.05, 0.9), Color(0.3, 0.1, 0.05, 0)]})
		Sfx.play("fire", from, 0.6)
	elif model.begins_with("slug") and el == "suiton":
		name = "Zesshi Nensan Dalgası (Asit + Su)"
		for k in 10:
			_acid(from + dir * (3.0 + k * 3.0), 25.0 + height * 2.0)
	elif model.begins_with("hawk") and el == "fuuton":
		name = "Şahin Kasırgası (Rüzgar)"
		_gust()
		for k in 10:
			Combat.hit_sphere(self, from + dir * (3.0 + k * 3.0), 3.0, {"dmg": 25.0, "knock": 16.0, "launch": 8.0, "kind": "heavy", "element": "fuuton", "dir": dir})
		FX.speed_lines(from, dir)
	elif (model.begins_with("dog") or model == "wolf_giant") and el == "doton":
		name = "Doton: Tsuiga (Toprak İz Dişleri)"
		var at = t.global_position if t else from + dir * 10.0
		for f in get_tree().get_nodes_in_group("fighters"):
			if Combat.hostile(self, f) and not f.is_dead() and f.global_position.distance_to(at) < 6.0:
				f.apply_status("bind", 3.5)
				f.take_hit({"dmg": 30.0, "knock": 2.0, "kind": "heavy", "element": "doton"})
		FX.ring(at, Color(0.6, 0.45, 0.3), 6.0, 0.6)
	elif model == "salamander" and el == "fuuton":
		name = "Zehirli Sis Fırtınası (Rüzgar + Sis)"
		_poison_mist(from + dir * 12.0, 22.0)
	elif model.begins_with("snake") and el in ["katon", "raiton"]:
		name = "Yılan Ateş Saldırısı" if el == "katon" else "Yılan Şimşek Isırığı"
		if t:
			t.take_hit({"dmg": 45.0 + height * 3.0, "knock": 12.0, "kind": "heavy", "element": el, "stun": 1.0})
	if name != "":
		combo_cd = 8.0
		Combat.popup_text(global_position + Vector3.UP * (height + 1.5), "ORTAK JUTSU: " + name, Color(1.0, 0.85, 0.4))
		Hud.msg("Ortak jutsu: %s" % name, Color(1.0, 0.85, 0.4))


# ------------------------------------------------------------------ maymun kral: elmas asa
func _become_staff() -> void:
	# önce Maymun Kral görünür, sahibine döner ve konuşur; sonra dumanla elmas asaya dönüşüp ele geçer
	say(String(def.get("lines", ["Elmas asaya dönüşüyorum!"]).pick_random()), 2.2)
	await get_tree().create_timer(1.8).timeout
	if dead or not is_instance_valid(owner_f):
		return
	bl.to_staff()   # gövdesi sopaya toplanır (24. kare), o anda çağıranın eline geçer
	await get_tree().create_timer(0.8).timeout
	if dead or not is_instance_valid(owner_f):
		return
	Sfx.play("metal", global_position, 0.8)
	if not owner_f is Player:   # yapay zekâ çağırdıysa asa onun eline geçer (oyuncuyla aynı süre)
		var KF = LazyFx.g("KongoFX")
		var old = KF.arm_npc(owner_f, true)
		visible = false
		collision_layer = 0
		get_tree().create_timer(minf(life, 45.0)).timeout.connect(func():
			if is_instance_valid(owner_f) and owner_f.hp > 0.0:
				KF.arm_npc(owner_f, false, old)
			dismiss())
		return
	var pr = Game.profile
	LazyFx.g("Gear").ensure(pr)
	var prev_r = pr["equip"].get("sag", -1)
	var uid = LazyFx.g("Gear").grant(pr, "kongo_asa", "", null, null, {"_tmp": true})
	pr["equip"]["sag"] = uid
	LazyFx.g("Gear").apply_look(pr)
	if Game.player:
		Game.player.rebuild_model()
		await get_tree().process_frame
		if Game.player and Game.player.model:
			Game.player.model.set_drawn(true, false)   # asa elde (kınında/sırtta değil)
	Hud.msg("Maymun Kral elmas asaya dönüştü: asa vuruşta uzar.", Color(0.95, 0.8, 0.35))
	visible = false
	collision_layer = 0
	get_tree().create_timer(minf(life, 45.0)).timeout.connect(func():
		# süre bitti: asa yeniden maymuna döner, sahibinin silahı geri gelir
		var g = LazyFx.g("Gear").find(pr, uid)
		if not g.is_empty():
			pr["gear"].erase(g)
		pr["equip"].erase("sag")
		if prev_r != null and int(prev_r) >= 0 and not LazyFx.g("Gear").find(pr, int(prev_r)).is_empty():
			pr["equip"]["sag"] = int(prev_r)
		LazyFx.g("Gear").apply_look(pr)
		if Game.player:
			Game.player.rebuild_model()
		dismiss())


# ------------------------------------------------------------------ binme
func _mount_check() -> void:
	if not def.get("mount", false) or not owner_f is Player or dead:
		return
	var pl: Player = owner_f
	var near = pl.global_position.distance_to(global_position) < radius + 3.0 + height * 0.2
	if near and not mounted and not mount_prompt:
		mount_prompt = true
		Combat.popup_text(global_position + Vector3.UP * (height + 1.0), "[F] Bin", Color(1, 0.9, 0.6))
	if not near:
		mount_prompt = false


func _unhandled_input(e: InputEvent) -> void:
	if dead or not def.get("mount", false) or not owner_f is Player:
		return
	if e.is_action_pressed("interact"):
		var pl: Player = owner_f
		if mounted:
			_dismount()
			get_viewport().set_input_as_handled()
		elif pl.global_position.distance_to(global_position) < radius + 3.0 + height * 0.2:
			var bc = pl.combat.modes.cloak if pl.combat and pl.combat.modes else null
			if bc != null and String(bc.ride_id) != "":
				return   # kuyruklu canavarın tepesindeyken hayvana binilmez (önce canavardan in)
			_mount(pl)
			get_viewport().set_input_as_handled()
	elif mounted and e.is_action_pressed("attack"):
		get_viewport().set_input_as_handled()
		if cd > 0.0:   # binerken de bekleme süresi geçerli (eskiden her tık cd'yi sıfırlıyordu: sınırsız vuruş)
			return
		cd = _attack_cd() * 0.8
		tgt = Combat.nearest_enemy(self, 30.0 + height * 2.0, owner_f.cam_forward(), 0.3)
		_attack()
	elif mounted and e.is_action_pressed("guard"):
		get_viewport().set_input_as_handled()
		if special_cd > 0.0:   # imza tekniği beklemesiz atılıyordu (spam)
			Hud.msg("%s: imza tekniği %.0f sn sonra hazır." % [def.get("name", "Çağrı"), special_cd], Color(0.85, 0.85, 0.8))
			return
		special_cd = _special_cd()
		tgt = Combat.nearest_enemy(self, 40.0 + height * 2.0, owner_f.cam_forward(), 0.3)
		_special()


func _mount(pl: Player) -> void:
	mounted = true
	_seat = Vector3.INF
	pl.set_meta("riding", self)
	_ride_cam(pl, true)
	say(def["lines"].pick_random(), 2.5)


func _dismount() -> void:
	if not mounted:
		return
	mounted = false
	if owner_f is Player and is_instance_valid(owner_f):
		_ride_cam(owner_f, false)
		owner_f.remove_meta("riding")
		owner_f.global_position = global_position + face_dir().rotated(Vector3.UP, PI * 0.5) * (radius + 1.5)
		owner_f.velocity = Vector3.UP * 6.0


## Binekte kamera: hayvanın boyuna göre uzak ve yüksek, tekerle boyuna göre yakınlaştırma; inince eski haline döner
func _ride_cam(pl: Player, on: bool) -> void:
	if on:
		pl.set_meta("ride_cam", [pl.cam_dist, pl.cam_lift, pl.cam_range, pl.cam_giant, pl.collision_mask])
		pl.collision_mask = 0   # binekteyken bineğin gövdesine sürtünmez (duvar koşusu / tutunma / zıplama pozu tetikleniyordu)
		var hh = maxf(2.0, height)
		pl.cam_range = Vector2(3.5, maxf(14.0, hh * 3.0))   # en yakında: kafadaki karakterinin arkasından
		pl.cam_dist = clampf(hh * 1.7 + 4.0, 6.0, pl.cam_range.y)
		pl.cam_lift = hh * 0.35
		pl.cam_giant = hh > 6.0
	elif pl.has_meta("ride_cam"):
		var sv: Array = pl.get_meta("ride_cam")
		pl.cam_dist = sv[0]
		pl.cam_lift = sv[1]
		pl.cam_range = sv[2]
		pl.cam_giant = sv[3]
		if sv.size() > 4:
			pl.collision_mask = sv[4]
		pl.remove_meta("ride_cam")


## Binildiğinde oyuncu yön verir; uçanlar Space ile yükselir, Ctrl ile alçalır
var _seat := Vector3.INF


var _seat_head := Vector3.INF
var _seat_space: Node3D = null   # koltuğun ölçüldüğü düğüm (büzülüp uzayan gövde: binici yüzeyle birlikte oynar)
var _seat_snake = null


## Gövdenin yatay kapladığı uzunluk (m): boğumlu uzun gövdeler (çıyan, yılan) boylarından çok daha uzundur
var _span := -1.0
func body_span() -> float:
	if _span < 0.0:
		_span = height
		var root = parts.get("root")
		if root != null and is_instance_valid(root):
			var inv: Transform3D = (root as Node3D).global_transform.affine_inverse()
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for mi in (root as Node3D).find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null:
					continue
				var ab: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
				lo = Vector3(minf(lo.x, ab.position.x), 0, minf(lo.z, ab.position.z))
				hi = Vector3(maxf(hi.x, ab.end.x), 0, maxf(hi.z, ab.end.z))
			if lo.x < 1e8:
				_span = clampf(maxf(hi.x - lo.x, hi.z - lo.z), height * 0.6, height * 6.0)
	return _span


static func head_top_of(hd) -> Vector3:
	if hd == null or not is_instance_valid(hd):
		return Vector3.INF
	var tris := _local_tris(hd)
	if tris["v"].size() < 9:
		return Vector3.INF
	var bg: AABB = tris["big"]
	return _stand_point(tris, bg.position.z + bg.size.z * 0.15, bg.end.z - bg.size.z * 0.15)   # (bijū: kafa düğümündeki ölçü ağları)


## Düğümün (ve çocuklarının) ağ üçgenleri, düğümün kendi uzayında. Dönen: {"v": köşeler (3'er 3'er), "big": en büyük ağın kutusu,
## "all": hepsinin kutusu}
static func _local_tris(nd: Node3D, space: Node3D = null, shown_only := false, min_frac := 0.0) -> Dictionary:
	var inv: Transform3D = (space if space != null else nd).global_transform.affine_inverse()
	var parts_v: Array = []   # [kutu hacmi, köşe başlangıcı, köşe sonu]
	var out := PackedVector3Array()
	var cands: Array = nd.find_children("*", "MeshInstance3D", true, false)
	if nd is MeshInstance3D:
		cands.append(nd)
	var big := AABB()
	var big_v := -1.0
	var all := AABB()
	var first := true
	for mi in cands:
		if mi.mesh == null or not mi.visible or (shown_only and not mi.is_visible_in_tree()):
			continue
		var xf: Transform3D = inv * mi.global_transform
		var n0 := out.size()
		for si in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr = MeshArr.get_arrays(mi.mesh, si)
			var vv = arr[Mesh.ARRAY_VERTEX]
			if vv == null:
				continue
			var ix = arr[Mesh.ARRAY_INDEX]
			if ix != null and (ix as PackedInt32Array).size() >= 3:
				for k in ix:
					out.append(xf * vv[k])
			else:
				for k in range(0, vv.size() - vv.size() % 3):
					out.append(xf * vv[k])
		if out.size() - n0 < 3:
			continue
		var ab := AABB(out[n0], Vector3.ZERO)
		for k in range(n0, out.size()):
			ab = ab.expand(out[k])
		all = ab if first else all.merge(ab)
		first = false
		parts_v.append([ab.get_volume(), n0, out.size()])
		if ab.get_volume() > big_v:
			big_v = ab.get_volume()
			big = ab
	if min_frac > 0.0 and parts_v.size() > 1:
		# en büyük ağın hacminin min_frac'ından küçük parçalar atılır: üstüne basılacak yüzey gövdedir, pipo / çivi / boynuz değil
		var keep := PackedVector3Array()
		for pv in parts_v:
			if float(pv[0]) >= big_v * min_frac:
				keep.append_array(out.slice(int(pv[1]), int(pv[2])))
		out = keep
	return {"v": out, "big": big, "all": all}


## (x, z) düşey çizgisinin üçgenlere değdiği en üst nokta; değmiyorsa -INF
static func _top_at(v: PackedVector3Array, x: float, z: float) -> float:
	var top := -INF
	for i in range(0, v.size() - 2, 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		if (a.x < x and b.x < x and c.x < x) or (a.x > x and b.x > x and c.x > x) or (a.z < z and b.z < z and c.z < z) or (a.z > z and b.z > z and c.z > z):
			continue
		var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(d) < 1e-9:
			continue
		var w0 := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
		var w1 := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
		var w2 := 1.0 - w0 - w1
		if w0 < -0.001 or w1 < -0.001 or w2 < -0.001:
			continue
		top = maxf(top, a.y * w0 + b.y * w1 + c.y * w2)
	return top


## Ayakta durulacak nokta: simetri ekseninde (x = 0; ağ belirgin kaymışsa en büyük ağın ortası), z0..z1 aralığında
## EN YÜKSEK GENİŞ yüzey. "Geniş" = çevresindeki dört noktada da (sağ, sol, ön, arka) yakın yükseklikte yüzey var:
## hortum, kuyruk, boynuz, anten, pipo gibi ince çıkıntılar elenir, kafatası / sırt gibi basılabilir yüzey seçilir.
## ceil = bu yüksekliğin üstündeki yüzeyler sayılmaz (kafanın üstüne sarkan kabuk dikeni, kuyruk).
static func _stand_point(tris: Dictionary, z0: float, z1: float, ceil := INF, strict := false) -> Vector3:
	var v: PackedVector3Array = tris["v"]
	var big: AABB = tris["big"]
	var all: AABB = tris["all"]
	var cx := 0.0
	if absf(all.get_center().x) > all.size.x * 0.2:   # gövde bütünüyle yana kaymışsa (simetrik değilse) onun ortası
		cx = all.get_center().x
	var w := maxf(minf(big.size.x, absf(z1 - z0)) * 0.07, 0.12)
	var best := Vector3.INF
	var best_s := -INF
	for k in 25:
		var z := lerpf(z0, z1, k / 24.0)
		var y := _top_at(v, cx, z)
		if y < -1e20 or y > ceil:
			continue
		var lo := y
		for o in [Vector2(w, 0), Vector2(-w, 0), Vector2(0, w), Vector2(0, -w)]:
			var y2 := _top_at(v, cx + o.x, z + o.y)
			lo = minf(lo, y2 if y2 <= ceil else y)
		if lo < -1e20 or y - lo > w * 1.2:   # çevresi boş ya da dik: ince çıkıntı
			continue
		# ortaya yakın olan hafifçe yeğlenir (aynı yükseklikte iki yer varsa kafanın ortası)
		var sc := lo - absf(z - (z0 + z1) * 0.5) * 0.05
		if sc > best_s:
			best_s = sc
			best = Vector3(cx, y, z)
	if best != Vector3.INF or strict:
		return best
	for k in 25:   # geniş yüzey yok: orta eksendeki herhangi bir yüzey
		var z := lerpf(z0, z1, k / 24.0)
		var y := _top_at(v, cx, z)
		if y > -1e20 and y <= ceil and (best == Vector3.INF or y > best.y):
			best = Vector3(cx, y, z)
	return best if best != Vector3.INF else Vector3(cx, all.end.y, (z0 + z1) * 0.5)


## Binme noktası (kök uzayında): görsel mesh köşelerinden en üst %12'lik bandın ortası, yüzeyin hemen üstü
func _seat_local() -> Vector3:
	var head_only = def.get("seat") is String and def["seat"] == "head"   # kabuğu bitkili kaplumbağa: kafanın üstü
	if def.has("seat") and not head_only:   # tepede bacak eklemi olanlar: elle verilen nokta (boy oranı)
		var sv: Vector3 = def["seat"]
		return Vector3(sv.x * height, sv.y * height, sv.z * height)
	var root: Node3D = parts["root"]
	var inv = root.global_transform.affine_inverse()
	var pts := PackedVector3Array()
	var top = -1e9
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var xf = inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr = MeshArr.get_arrays(mi.mesh, si)
			var vv = arr[Mesh.ARRAY_VERTEX]
			if vv == null:
				continue
			var step = maxi(1, (vv as PackedVector3Array).size() / 4000)
			for k in range(0, vv.size(), step):
				var q = xf * vv[k]
				pts.append(q)
				top = maxf(top, q.y)
	if pts.is_empty():
		return Vector3(0, height * 0.95, 0)
	if head_only:
		# modelin ön ucu (-Z) bandındaki noktalar
		var zmin = 1e9
		for q in pts:
			zmin = minf(zmin, q.z)
		var front := PackedVector3Array()
		top = -1e9
		for q in pts:
			if q.z < zmin + height * 0.22:
				front.append(q)
				top = maxf(top, q.y)
		pts = front
	var band = maxf(0.15, height * 0.12)
	var sum = Vector3.ZERO
	var n = 0
	for q in pts:
		if q.y >= top - band:
			sum += q
			n += 1
	var c = sum / maxi(n, 1)
	return Vector3(c.x, lerpf(c.y, top, 0.35), c.z)   # boynuz/diken uçları değil, kafa/sırt yüzeyi


func _ride(dt: float) -> void:
	var pl: Player = owner_f
	var wish = pl.wish_dir()
	var spd: float = def.get("speed", 10.0) * 1.3
	if wish.length() > 0.1:
		facing = lerp_angle(facing, atan2(-wish.x, -wish.z), minf(1.0, dt * 4.0))
	velocity.x = wish.x * spd
	velocity.z = wish.z * spd
	if def.get("fly", false):
		var vy = 0.0
		if Input.is_action_pressed("jump"):
			vy = 9.0
		elif Input.is_action_pressed("leap"):
			vy = -9.0
		velocity.y = vy
		var gh = Game.jutsu_floor_at(global_position).y
		if global_position.y < gh + 1.0:
			global_position.y = gh + 1.0
	else:
		velocity.y -= 32.0 * dt
		if wish.length() > 0.1 and def.get("model", "").begins_with("toad") and hop_t < 0.0:
			hop_t = 0.0
	move_and_slide()
	_ground()
	if not def.get("fly", false) and height >= 5.0 and not String(def.get("model", "")).begins_with("snake") and not String(def.get("model", "")).begins_with("slug"):
		LazyFx.g("GiantSteps").track(self, height, facing, height * 0.2, "web" if String(def.get("model", "")).begins_with("toad") else "paw", owner_f)
	# oyuncu sırtta / başta: modelin gerçek tepe yüzeyine oturur (eskiden sabit yükseklik gövdenin içine düşüyor, karakter kayboluyordu)
	# binici kafanın tam tepesinde, ayakları kafaya basar (kanon: çağıran çağrısının başında durur). Nokta kafa düğümünün kendi
	# uzayında: kafa sallanır / eğilirken ayaklar yüzeyden ayrılmaz (eskiden gövde uzayında sabit noktaydı: sırtta ya da havada kalıyordu)
	if _seat == Vector3.INF:
		_seat = _seat_local()
		_seat_head = Vector3.INF
		_seat_space = null
		_seat_snake = null
		var hd = parts.get("head")
		var rootn: Node3D = parts["root"]
		var sas: Array = rootn.find_children("SnakeAnim*", "", true, false)
		if not sas.is_empty() and is_instance_valid(sas[0].holder):
			# yılan: baş gölgelendiricide sallanır; durma noktası dinlenme ağında ağzın hemen gerisinde ölçülür, her kare aynı formülle taşınır
			_seat_snake = sas[0]
			var tr := _local_tris(_seat_snake.holder, null, true, 0.03)
			_seat_head = _seat_snake.head_top_rest(tr["v"], tr["all"])
		elif hd != null and is_instance_valid(hd) and hd != rootn:
			# ayrı kafa düğümü: bütün gövdenin üçgenleri kafa uzayına alınır (kafanın kendi ağı yalnız anten / göz olabilir),
			# kafa ağının ileri-geri aralığında, kafa kutusunun üstünü aşmayan en yüksek geniş yüzey
			# ayrı kafa düğümü: önce kafanın kendi ağında geniş bir yüzey aranır (kafayla birlikte döner). Kafa ağı yalnız
			# anten / göz / yüz çizgisiyse (sümüklüböcek) kafanın bulunduğu yerde gövdenin yüzeyine basılır.
			var trh := _local_tris(hd, null, true)
			var got := Vector3.INF
			if trh["v"].size() >= 9:
				var hb: AABB = trh["big"]
				got = _stand_point(trh, hb.position.z + hb.size.z * 0.15, hb.end.z - hb.size.z * 0.15, INF, true)
			if got != Vector3.INF:
				_seat_head = got
			else:
				# gövde tek parça ve nefesle büzülüp uzuyorsa ölçü o parçanın kendi uzayında alınır (yoksa binici havada kalır)
				var segs: Array = parts.get("segments", [])
				var sp: Node3D = rootn
				if segs.size() == 1 and is_instance_valid(segs[0]):
					sp = segs[0]
					_seat_space = sp
				var tra := _local_tris(rootn, sp, true, 0.03)
				var hp: Vector3 = sp.global_transform.affine_inverse() * (hd as Node3D).global_position
				var span: float = (tra["all"] as AABB).size.z * 0.06
				if tra["v"].size() >= 9:
					_seat = _stand_point(tra, hp.z - span, hp.z + span)
		else:
			# kafası ayrı olmayan gövde: ön yarıdaki (ön = -Z) en yüksek geniş yüzey = kafatası
			var tr2 := _local_tris(rootn, null, true, 0.03)
			if tr2["v"].size() >= 9:
				var ab: AABB = tr2["all"]
				if parts.get("head_at") is Array:   # başı gövdeyle tek ağ ama sırttan alçakta: baş bölgesinin tepesi
					var ha: Array = parts["head_at"]
					var hc0: Vector3 = ha[0]
					_seat = _stand_point(tr2, hc0.z - float(ha[1]) * 0.5, hc0.z + float(ha[1]) * 0.5, hc0.y + float(ha[1]) * 1.2)
				else:
					_seat = _stand_point(tr2, ab.position.z + ab.size.z * 0.02, ab.position.z + ab.size.z * 0.5)
	_seat_rider()


## Biniciyi durma noktasına koyar. Hayvanın o adımdaki hareketi (_animate: gövde dönüşü, kafa sallanması, sıçrama) bittikten
## SONRA da çağrılır: eskiden yalnız hareketten önce konuyordu, binici kafanın bir önceki yerinde kalıp titriyor / kafanın
## içine girip çıkıyordu (kuyruklu canavarda ölçülen aynı gecikme).
func _seat_rider() -> void:
	var pl: Player = owner_f
	if pl == null or not is_instance_valid(pl) or _seat == Vector3.INF:
		return
	if parts.has("saddle"):
		pl.global_position = (parts["saddle"] as Node3D).global_position   # sırt kemiğiyle birlikte oynar
	elif _seat_snake != null and is_instance_valid(_seat_snake) and _seat_head != Vector3.INF:
		pl.global_position = _seat_snake.holder.global_transform * _seat_snake.deform(_seat_head)
	elif _seat_head != Vector3.INF and parts.get("head") != null and is_instance_valid(parts["head"]):
		pl.global_position = (parts["head"] as Node3D).global_transform * _seat_head
	else:
		var root: Node3D = _seat_space if (_seat_space != null and is_instance_valid(_seat_space)) else parts["root"]
		pl.global_position = root.global_transform * _seat
	pl.velocity = Vector3.ZERO
	pl.facing = facing
	pl.ride_cam_lift(maxf(2.0, height) * (0.35 if bl == null else 0.75))   # başta durur: kamera hayvanın sırtının üstünden görsün


# ------------------------------------------------------------------ prosedürel animasyon
func _animate(dt: float) -> void:
	# ağırlık (2026-11-29): dev çağrının temposu boyunun kareköküyle yavaşlar (20 m kurbağa ~0.4x); 3 m altı eski hızında
	var ts := 1.0   # 2026-11-29 kullanıcı: eski hız geri
	anim_t += dt * ts
	var root: Node3D = parts["root"]
	root.rotation.y = facing
	var moving = Vector2(velocity.x, velocity.z).length() > 0.5
	if parts["anim"] != "model":
		attack_anim_t = maxf(0.0, attack_anim_t - dt)
	var strike = 0.0   # < 0 geri çekiş, > 0 atılış
	if attack_anim_t > 0.0 and parts["anim"] != "model":
		var ap2 = 1.0 - attack_anim_t / 0.7
		strike = -sin(ap2 / 0.3 * PI) * 0.45 if ap2 < 0.3 else sin((ap2 - 0.3) / 0.7 * PI)
	var air = hop_t < 0.0 and not def.get("fly", false) and global_position.y - Game.ground_height(global_position.x, global_position.z) > maxf(0.6, height * 0.2)   # gerçekten havada (zeminden yüksekte)
	match parts["anim"]:
		"bl":
			bl.tick(dt, moving)
		"model":  # hazır modelin kendi animasyonları
			var ap: AnimationPlayer = parts.get("player")
			if ap:
				ap.speed_scale = clampf(ts * 1.15, 0.55, 1.0)   # hazır modelin kendi yürüyüşü de ağır
			if ap and attack_anim_t <= 0.0:
				var want = parts["anims"]["move"] if moving else parts["anims"]["idle"]
				if ap.current_animation != want and ap.has_animation(want):
					ap.play(want, 0.25)
			attack_anim_t -= dt
		"static":  # animasyonsuz hayran modeli: nefes + yürürken sallanma
			var sfn: Node3D = parts.get("sf")
			if sfn:
				var br = 1.0 + sin(anim_t * 1.6) * 0.015
				sfn.scale = Vector3(1.0, br, 1.0)
				sfn.rotation.z = sin(anim_t * 8.0) * 0.05 if moving else lerpf(sfn.rotation.z, 0.0, dt * 4.0)
				sfn.position.y = absf(sin(anim_t * 8.0)) * height * 0.04 if moving else 0.0
		"hop":
			if hop_t >= 0.0:
				hop_t += dt / clampf(0.4 + height * 0.03, 0.4, 0.9)
				var k = clampf(hop_t, 0.0, 1.0)
				root.position.y = sin(k * PI) * height * 0.35
				for l in parts["legs"]:
					l.rotation.x = -sin(k * PI) * 0.8
				if hop_t >= 1.0:
					hop_t = -1.0
			elif moving and not mounted:
				hop_t = 0.0
			else:
				root.position.y = sin(anim_t * 2.0) * height * 0.012  # nefes
				for i in parts["legs"].size():
					var hl: Node3D = parts["legs"][i]
					var want = sin(anim_t * 1.1 + i * 1.9) * 0.05
					if i % 2 == 0:   # kollar
						if strike != 0.0:
							want = -strike * 0.95
						elif i == 0 and fposmod(anim_t, 10.0) < 1.4:   # ara sıra elini kaldırıp indirir
							want = -sin(fposmod(anim_t, 10.0) / 1.4 * PI) * 0.7
					hl.rotation.x = lerpf(hl.rotation.x, want, 0.3)
		"slither":
			var segs: Array = parts["segments"]
			var amp = clampf(height * 0.35, 0.3, 4.0)
			for i in segs.size():
				var s: Node3D = segs[i]
				s.position.x = sin(anim_t * (6.0 if moving else 1.5) - i * 0.55) * amp * (float(i) / segs.size() + 0.15)
			if parts["head"]:
				parts["head"].position.y = height * 1.1 + sin(anim_t * 1.3) * height * 0.08
		"crawl":
			var b: Node3D = parts["segments"][0]
			var sq = sin(anim_t * (5.0 if moving else 1.2))
			b.scale = Vector3(1.0 - sq * 0.04 - strike * 0.08, 1.0 + sq * 0.05 - maxf(strike, 0.0) * 0.1, 1.0 + sq * 0.06 + strike * 0.22)   # teknikte büzülüp öne uzar
			if parts["head"]:
				parts["head"].rotation.x = sin(anim_t * 1.7) * 0.15
		"fly":
			var flap = sin(anim_t * (9.0 if height < 2.0 else 4.0))
			for i in parts["wings"].size():
				var w: Node3D = parts["wings"][i]
				w.rotation.z = ((flap * 0.6) if moving else (0.55 + flap * 0.4)) * (1.0 if i == 0 else -1.0)
				w.rotation.y = (0.0 if moving else 0.3) * (1.0 if i == 0 else -1.0)
			root.position.y = flap * height * 0.05
			if parts.has("tilt"):
				var tl: Node3D = parts["tilt"]
				tl.rotation.x = lerpf(tl.rotation.x, -0.45 * maxf(strike, 0.0) if (moving or strike > 0.0) else 0.75, 0.12)
				if parts["head"]:   # baş hep karşıya bakar; dururken hafif sağa sola döner
					(parts["head"] as Node3D).rotation.x = -tl.rotation.x * 0.9
					(parts["head"] as Node3D).rotation.y = 0.0 if moving else sin(anim_t * 0.7) * 0.35
			# ayaklar: uçarken geriye toplanır; saldırıda pençeler öne uzanıp açılır, dururken hafif salınır
			var grab = clampf(attack_anim_t * 2.0, 0.0, 1.0) if "attack_anim_t" in self else 0.0
			for i in parts["legs"].size():
				var lg: Node3D = parts["legs"][i]
				var tuck = 0.9 if moving else -0.6   # dururken pençeler öne uzanır
				lg.rotation.x = lerpf(tuck, -0.9, grab) + sin(anim_t * 3.0 + i) * 0.08
		"walk":
			var sw = sin(anim_t * (9.0 if moving else 0.0))
			var paw = fposmod(anim_t + 3.0, 9.0)   # dururken ara sıra ön patiyle yeri eşeler
			for i in parts["legs"].size():
				var rx = sw * 0.5 * (1.0 if i % 2 == 0 else -1.0) * (1.0 if i < 2 else -1.0)
				if air:   # sıçrayış: ön bacaklar ileri, arkalar geri
					rx = -0.75 if i < 2 else 0.75
				elif strike != 0.0 and i < 2:   # pençe darbesi
					rx = -strike * (0.85 if i == 0 else 0.5)
				elif not moving:
					rx = sin(anim_t * 1.1 + i * 1.7) * 0.03
					if i == 0 and paw < 1.2:
						rx = -absf(sin(paw / 1.2 * PI * 3.0)) * 0.45
				var lgn: Node3D = parts["legs"][i]
				lgn.rotation.x = lerpf(lgn.rotation.x, rx, 0.4)
			if parts["tail"]:
				parts["tail"].rotation.y = sin(anim_t * (7.0 if moving else 2.2)) * (0.35 if moving else 0.22)
				parts["tail"].rotation.x = sin(anim_t * 1.3) * 0.08 - maxf(strike, 0.0) * 0.3
			if not air:
				root.position.y = absf(sw) * height * 0.025 if moving else sin(anim_t * 1.8) * height * 0.008
		"biped":
			var sw = sin(anim_t * (8.0 if moving else 1.0))
			var scr = fposmod(anim_t + 2.0, 8.0)   # dururken ara sıra göğsünü kaşır
			for i in parts["legs"].size():
				var rx = sw * (0.6 if moving else 0.07) * (1.0 if i == 0 else -1.0)
				if air:
					rx = -2.3 + i * 0.3
				elif strike != 0.0:   # bir kol geriden kalkıp öne iner, diğeri dengeler
					rx = -strike * 1.9 if i == 0 else strike * 0.5
				elif not moving and i == 1 and scr < 1.3:
					rx = -1.0 + sin(anim_t * 16.0) * 0.14
				var arm: Node3D = parts["legs"][i]
				arm.rotation.x = lerpf(arm.rotation.x, rx, 0.4)
			if not air:
				root.position.y = absf(sw) * height * 0.04 if moving else sin(anim_t * 1.6) * height * 0.006
			if parts["tail"]:
				parts["tail"].rotation.y = sin(anim_t * 2.0) * 0.3
		"flock":
			for i in parts["segments"].size():
				var n: Node3D = parts["segments"][i]
				n.position.y = (1.5 + sin(anim_t * 2.0 + i) * 0.6) if def.get("fly", false) else 0.0
				n.rotation.y = sin(anim_t * 1.5 + i * 1.3) * 0.8 * (1.0 - maxf(strike, 0.0))   # teknikte hepsi hedefe dönüp dalar
				n.rotation.x = lerpf(n.rotation.x, -maxf(strike, 0.0) * 0.6, 0.4)
		"hound":   # Hōzuki bekçi köpeği (SummonModels.hound_anim)
			LazyFx.g("SummonModels").hound_anim(self, parts, dt, anim_t, moving, strike, air, skill_anim_t)
		"spider":
			for i in parts["legs"].size():
				var rx = sin(anim_t * (12.0 if moving else 1.3) + i * 0.8) * (0.25 if moving else 0.07)
				if strike != 0.0 and i < 2:   # ön bacaklar kalkıp saplanır
					rx = -strike * 0.9
				elif air:
					rx = 0.5
				parts["legs"][i].rotation.x = lerpf(parts["legs"][i].rotation.x, rx, 0.4)
	# saldırı / teknik: gövde önce geri çekilir, sonra hedefe atılır (hazır model ve yılan gölgelendiricisi kendi hareketini yapar)
	if parts["anim"] in ["walk", "hop", "biped", "spider", "crawl", "flock", "hound"]:
		var fwd = Vector3(-sin(facing), 0, -cos(facing))
		var reach = strike * height * (0.1 if parts["anim"] == "biped" else 0.2)
		root.position.x = lerpf(root.position.x, fwd.x * reach, 0.45)
		root.position.z = lerpf(root.position.z, fwd.z * reach, 0.45)
		root.rotation.x = lerpf(root.rotation.x, -strike * (0.12 if parts["anim"] == "biped" else 0.2), 0.45)
	# imza tekniği: önce toplanıp yükselir (şahlanma / kollar havada / kanatlar ardına kadar açık), sonra tekniği bırakıp iner
	if skill_anim_t > 0.0 and not parts["anim"] in ["model", "shader", "static"]:
		skill_anim_t = maxf(0.0, skill_anim_t - dt)
		var pose = clampf((1.0 - skill_anim_t) / 0.3 if skill_anim_t > 0.7 else skill_anim_t / 0.7, 0.0, 1.0)
		var heavy = String(def.get("model", "")) in ["turtle_small", "turtle_giant", "rin_rhino", "rin_ox", "rin_panda", "salamander", "toad_boss", "toad_mid", "baku", "dog_giant", "iwahibiki"]
		match parts["anim"]:
			"fly":
				for i in parts["wings"].size():
					var w2: Node3D = parts["wings"][i]
					w2.rotation.z = lerpf(w2.rotation.z, 1.05 * (1.0 if i == 0 else -1.0), pose)
				if parts.has("tilt"):
					(parts["tilt"] as Node3D).rotation.x = lerpf((parts["tilt"] as Node3D).rotation.x, 0.95, pose * 0.5)
			"biped":
				for i in parts["legs"].size():
					var a2: Node3D = parts["legs"][i]
					a2.rotation.x = lerpf(a2.rotation.x, -2.5 + sin(anim_t * 22.0 + i * PI) * 0.25, pose)   # kollar havada, göğüs döver
				root.rotation.x = lerpf(root.rotation.x, 0.16 * pose, 0.5)
			"flock":
				for i in parts["segments"].size():   # uçan sürü yükselir; yerdeki sürü (yılanlar) öne atılır
					if def.get("fly", false):
						(parts["segments"][i] as Node3D).position.y += pose * 1.2
					else:
						(parts["segments"][i] as Node3D).rotation.x = -pose * 0.35
			_:
				var style: String = SKILL_STYLE.get(String(def.get("model", "")), "rear")
				var rel = clampf((0.7 - skill_anim_t) / 0.25, 0.0, 1.0)   # 0 = toplanma, 1 = bırakış
				var paw = false
				match style:
					"spin":
						root.rotation.y = facing + (1.0 - skill_anim_t) * TAU * 3.0
						root.position.y += pose * height * 0.12
					"charge":
						root.rotation.x = lerpf(root.rotation.x, -0.24 * pose, 0.5)
						for i in parts["legs"].size():
							(parts["legs"][i] as Node3D).rotation.x = sin(anim_t * 20.0 + i * PI * 0.5) * 0.7 * pose
					"spit":
						root.rotation.x = lerpf(root.rotation.x, lerpf(0.3, -0.22, rel) * pose, 0.5)
						root.position.y += (1.0 - rel) * pose * height * 0.05
					"howl":
						root.rotation.x = lerpf(root.rotation.x, 0.45 * pose, 0.5)
					"pounce":
						root.rotation.x = lerpf(root.rotation.x, lerpf(-0.3, 0.4, rel) * pose, 0.5)
						root.position.y += lerpf(-0.1, 0.25, rel) * pose * maxf(height, 1.6)
						paw = rel > 0.5
					"slash":
						root.rotation.y = facing + lerpf(0.9, -0.9, rel) * pose
						root.rotation.x = lerpf(root.rotation.x, -0.12 * pose, 0.5)
						if parts["legs"].size() > 0:
							(parts["legs"][0] as Node3D).rotation.x = lerpf((parts["legs"][0] as Node3D).rotation.x, -1.4, pose)
					_:
						root.rotation.x = lerpf(root.rotation.x, (0.2 if heavy else 0.32) * pose, 0.5)   # şahlanır
						root.position.y += pose * height * (0.07 if heavy else 0.03)
						paw = true
				if paw:
					for i in mini(2, parts["legs"].size()):
						var f2: Node3D = parts["legs"][i]
						f2.rotation.x = lerpf(f2.rotation.x, -0.95 + sin(anim_t * 14.0 + i * PI) * 0.2, pose)   # ön ayaklar havayı döver
				if parts["tail"] and style != "spin":
					(parts["tail"] as Node3D).rotation.x = lerpf((parts["tail"] as Node3D).rotation.x, -0.5, pose)
