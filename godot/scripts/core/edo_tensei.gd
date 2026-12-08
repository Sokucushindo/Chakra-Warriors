extends Node
## Edo Tensei: Kuchiyose bölümünden yönetilen diriltilmiş beden sözleşmesi (2026-12-08, Discord isteği).
## Kanon: ölünün DNA'sı + canlı bir kurban (kap) gerekir; diriltilen kendi görünüşü, gücü ve teknikleriyle gelir; kâğıt
## külüne dağılsa da yeniden birleşir. Oyun kuralı: bir beden bir kez kurbanla bağlanınca her çağrıda aynı beden gelir
## (yeni kurban gerekmez); her dağılış kabı yıpratır (VESSEL kez), kap tükenince beden yok olur, yeni kurban gerekir.
## Oyuncu istediği bedeni Kuchiyose sekmesinden kendisi yok edebilir (erken değiştirmek için).
## DNA: güçlü, isimli bir rakibi öldürünce (enemy.gd -> add_dna). Tabut yuvaları ◀ ▶ ile seçilir (Pain yollarıyla aynı düzen).

const SLOTS := 3
const VESSEL := 3          # kap kaç dağılışa dayanır
const ARCHIVE_MAX := 12
const LIFE := 40.0         # bir çağrının sahada kalma süresi (sn); sonra tabutuna döner, kap kalır
const ASH_T := 3.0         # kül olup yeniden birleşme süresi
const EDO_SKIN := Color(0.66, 0.63, 0.6)
const EDO_SCLERA := Color(0.16, 0.14, 0.14)
const COL := Color(0.85, 0.75, 0.6)

static var out := {}       # yuva -> Enemy
static var _node: Node = null


static func ensure() -> void:
	if _node == null or not is_instance_valid(_node):
		_node = new()
		_node.name = "EdoTensei"
		Game.add_child(_node)


static func data() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("edo"):
		pr["edo"] = {"dna": [], "slots": {}, "vessel": {}, "wear": {}, "seq": 0}
	return pr["edo"]


static func body(id: int) -> Dictionary:
	for b in data()["dna"]:
		if int(b["id"]) == id:
			return b
	return {}


static func slot_id(i: int) -> int:
	return int(data()["slots"].get(str(i), 0))


static func vessel(id: int) -> int:
	return int(data()["vessel"].get(str(id), 0))


static func wear_id(i: int) -> String:
	return String(data()["wear"].get(str(i), ""))


static func set_wear(i: int, sid: String) -> void:
	if sid == "":
		data()["wear"].erase(str(i))
	else:
		data()["wear"][str(i)] = sid
	recall(i)


## Ölen güçlü rakibin DNA'sı (tam beden kaydı: görünüş, güç, teknikler)
static func add_dna(e: Node) -> void:
	if not (e is Enemy) or not (e.arch.get("look") is Dictionary) or e.has_meta("edo_id") or e.has_meta("pain_path"):
		return
	var d := data()
	var nm := String(e.display_name)
	var a: Dictionary = LazyFx.g("SixPaths")._clean(e.arch)
	for k in ["world_person", "bingo_id", "auto_lv", "legend", "boss"]:
		a.erase(k)
	a["no_world"] = true
	a["respawn"] = false
	a["xp"] = 0
	a["ryo"] = 0
	var dna: Array = d["dna"]
	for b in dna:
		if String(b["name"]) == nm:   # aynı kişi: kayıt tazelenir (kimlik, yuva, kap aynı kalır)
			b["level"] = int(e.level)
			b["arch"] = var_to_str(a)
			return
	if dna.size() >= ARCHIVE_MAX:   # dolu: yuvada olmayan en eski DNA bırakılır
		var used := []
		for i in SLOTS:
			used.append(slot_id(i))
		for j in dna.size():
			if not int(dna[j]["id"]) in used:
				dna.remove_at(j)
				break
	d["seq"] = int(d["seq"]) + 1
	dna.append({"id": int(d["seq"]), "name": nm, "level": int(e.level), "arch": var_to_str(a)})
	for i in SLOTS:   # boş tabut varsa oraya konur
		if body(slot_id(i)).is_empty():
			d["slots"][str(i)] = int(d["seq"])
			break
	if "kuchiyose_edo_tensei" in Game.profile.get("learned", []):
		Hud.msg(LazyFx.g("Lang").t("Edo Tensei: %s'in DNA'sı alındı (%d / %d).") % [nm, dna.size(), ARCHIVE_MAX], COL, 4.0)


## Yuvaya DNA ata (0 = boş). Kap bedene bağlıdır: beden başka yuvaya geçse de kabı onunla gider.
static func assign(i: int, id: int) -> void:
	var d := data()
	for j in SLOTS:
		if j != i and id != 0 and slot_id(j) == id:
			d["slots"].erase(str(j))
			recall(j)
	if id == 0:
		d["slots"].erase(str(i))
	else:
		d["slots"][str(i)] = id
	recall(i)


## Bedeni yok et: kap çözülür (DNA arşivde kalır; yeniden çağırmak için yeni kurban gerekir)
static func destroy(id: int) -> void:
	data()["vessel"].erase(str(id))
	for i in SLOTS:
		if slot_id(i) == id:
			recall(i)


## DNA'yı arşivden tamamen sil (Discord 23shot): beden çözülür, tabut boşalır, kayıt gider (yer açılır)
static func forget(id: int) -> void:
	destroy(id)
	var d := data()
	for i in SLOTS:
		if slot_id(i) == id:
			d["slots"].erase(str(i))
	var dna: Array = d["dna"]
	for j in range(dna.size() - 1, -1, -1):
		if int(dna[j]["id"]) == id:
			dna.remove_at(j)


static func assigned() -> Array:
	var o := []
	for i in SLOTS:
		if not body(slot_id(i)).is_empty():
			o.append(i)
	return o


## Kurban bekleyen ilk yuvanın bedeni (0 = yok)
static func first_unbound() -> int:
	for i in assigned():
		if vessel(slot_id(i)) <= 0:
			return slot_id(i)
	return 0


static func bind(id: int) -> void:
	data()["vessel"][str(id)] = VESSEL


static func ready_slots() -> Array:
	var o := []
	for i in assigned():
		if vessel(slot_id(i)) > 0 and _alive(i) == null:
			o.append(i)
	return o


static func _alive(i: int) -> Enemy:
	var e = out.get(i)
	if e != null and is_instance_valid(e) and not e.dead:
		return e
	return null


static func count_out() -> int:
	var n := 0
	for i in SLOTS:
		if _alive(i) != null:
			n += 1
	return n


## Tabutuna geri döner (kap kalır)
static func recall(i: int) -> void:
	var e := _alive(i)
	out.erase(i)
	if e == null:
		return
	e.set_meta("edo_gone", true)
	e.remove_from_group("fighters")
	e.collision_layer = 0
	var K = LazyFx.g("KensumFXA")
	K._dust(LazyFx.g("PathJutsu").get_pinst(), e.global_position, 1.6, 7, Color(0.62, 0.56, 0.48, 0.9), 0.7)
	var tw = e.create_tween()
	tw.tween_property(e, "global_position:y", e.global_position.y - 2.2, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(e.queue_free)


static func recall_all() -> void:
	for i in SLOTS:
		recall(i)


## Bedeni sahaya çıkar: kendi kalıbı (teknikleri, gücü), seçilen kıyafet, Edo teni
static func spawn(i: int, c: Node3D, at: Vector3) -> Enemy:
	var rec := body(slot_id(i))
	if rec.is_empty():
		return null
	var a = str_to_var(String(rec["arch"]))
	if not (a is Dictionary):
		return null
	a = (a as Dictionary).duplicate(true)
	a["name"] = "Edo · %s" % rec["name"]
	a["no_world"] = true
	a["respawn"] = false
	var sid := wear_id(i)
	if sid != "" and sid in LazyFx.g("SixPaths").wear_choices() and a.get("look") is Dictionary:
		var vil = a["look"].get("village")
		a["look"] = LazyFx.g("Outfits").wear_set(a["look"], sid)   # kimlik (saç, yüz) kalır, kıyafet setten
		if vil != null:
			a["look"]["village"] = vil
	if a.get("look") is Dictionary:
		a["look"]["skin"] = EDO_SKIN
	var e := Enemy.new()
	e.setup(a)
	e.team = c.team
	e.set_meta("respawn", false)
	e.set_meta("teammate", true)
	e.set_meta("edo_id", int(rec["id"]))
	e.set_meta("edo_slot", i)
	e.set_meta("edo_until", Time.get_ticks_msec() / 1000.0 + LIFE)
	c.get_tree().current_scene.add_child(e)
	e.global_position = at
	e.home = at
	if e.nameplate:
		e.nameplate.modulate = COL
	out[i] = e
	ensure()
	return e


## Enemy.die'dan: Edo bedeni ölmez — kâğıt külüne dağılır, kap yıpranır; kap biterse beden yok olur. true = ölüm işlendi.
static func on_down(e: Enemy, _info: Dictionary) -> bool:
	if e.has_meta("edo_ash") or e.has_meta("edo_gone"):
		return true
	var id := int(e.get_meta("edo_id"))
	var left := vessel(id) - 1
	var nm := String(body(id).get("name", e.display_name))
	var at := e.global_position
	_flake_burst(at, 40)
	if left <= 0:
		data()["vessel"].erase(str(id))
		out.erase(int(e.get_meta("edo_slot", -1)))
		e.set_meta("edo_gone", true)
		e.dead = true
		e.remove_from_group("fighters")
		e.collision_layer = 0
		e.model.visible = false
		if e.nameplate:
			e.nameplate.visible = false
		Combat.popup_text(at + Vector3.UP * 2.4, LazyFx.g("Lang").t("%s: kap dağıldı, beden yok oldu") % nm, COL)
		Hud.msg(LazyFx.g("Lang").t("Edo Tensei: %s'in kabı yok oldu. Yeniden diriltmek için yeni bir kurban gerek.") % nm, COL, 5.0)
		e.get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(e): e.queue_free())
		return true
	data()["vessel"][str(id)] = left
	e.set_meta("edo_ash", true)
	e.hp = e.max_hp
	e.model.visible = false
	e.collision_layer = 0
	e.remove_from_group("fighters")
	if e.nameplate:
		e.nameplate.visible = false
	e.process_mode = Node.PROCESS_MODE_DISABLED
	Combat.popup_text(at + Vector3.UP * 2.4, LazyFx.g("Lang").t("Kül oldu... yeniden birleşiyor (kap %d / %d)") % [left, VESSEL], COL)
	e.get_tree().create_timer(ASH_T).timeout.connect(func():
		if not is_instance_valid(e) or e.has_meta("edo_gone"):
			return
		e.remove_meta("edo_ash")
		e.process_mode = Node.PROCESS_MODE_INHERIT
		e.model.visible = true
		e.collision_layer = 4
		e.add_to_group("fighters")
		if e.nameplate:
			e.nameplate.visible = true
		_flake_burst(e.global_position, 30, true))
	return true


## Kâğıt-kül pulları (Edo Tensei'nin kendi pulları, kensum_fx_a): dağılırken bedeni saran pullar kopar, birleşirken sarmal döner
static func _flake_burst(p: Vector3, n: int, inward := false) -> void:
	var K = LazyFx.g("KensumFXA")
	var pj = LazyFx.g("PathJutsu").get_pinst()
	if inward:
		K._flake_swirl(pj, p, int(n * 0.4))
	else:
		K._flakes(pj, p, 1.8, n)


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in SLOTS:
		var e := _alive(i)
		if e == null:
			continue
		# Edo gözü: kara göz akı (model hazır olunca bir kez)
		if not e.has_meta("edo_eyes") and e.model is CharacterModel and e.model.sclera_mat != null:
			e.model.sclera_mat.set_shader_parameter("tint_r", EDO_SCLERA)
			e.model.sclera_mat.set_shader_parameter("tint_l", EDO_SCLERA)
			e.set_meta("edo_eyes", true)
		if now >= float(e.get_meta("edo_until", now + 1.0)) and not e.has_meta("edo_ash"):
			recall(i)
			continue
		_command(e, i)


## Kuchiyose komutları (J: Saldır -> Koru -> Bekle -> Takip, Summon.command_of) Edo bedenlerinde de geçer:
##  Saldır: kilitlediğin hedefe / yakındaki düşmana; Koru: yalnız sana 10 m yaklaşanla dövüşür; Bekle: bulunduğu yerde nöbet,
##  9 m'ye gireni karşılar; Takip: dövüşmez, peşinden gelir. Dövüş yokken yanında durur (gezinmez); çok uzaksa kül olup yanında birleşir.
static func _command(e: Enemy, i: int) -> void:
	var pl = Game.player
	if pl == null or e.has_meta("edo_ash"):
		return
	e.set_meta("post", true)   # boşta gezinmez: dinlendiği yerde durur
	var cmd := Summon.command_of(pl)
	var pp: Vector3 = pl.global_position
	var off := Vector3(cos(i * 2.1 + 2.2), 0, sin(i * 2.1 + 2.2)) * 3.5
	var rest: Vector3 = pp + off
	if cmd == "bekle":
		if not e.has_meta("edo_hold"):
			e.set_meta("edo_hold", e.global_position)
		rest = e.get_meta("edo_hold")
	elif e.has_meta("edo_hold"):
		e.remove_meta("edo_hold")
	e.home = rest
	var t = e.target
	var t_ok: bool = t != null and is_instance_valid(t) and not t.is_dead()
	match cmd:
		"takip":
			t_ok = false
		"koru":
			if not t_ok or t.global_position.distance_to(pp) > 10.0:
				var n = Combat.nearest_enemy(pl, 8.0)
				t_ok = n != null
				t = n
		"bekle":
			if not t_ok or t.global_position.distance_to(rest) > 14.0:
				t_ok = false
				for f in e.get_tree().get_nodes_in_group("fighters"):
					if Combat.hostile(e, f) and not f.is_dead() and f.global_position.distance_to(rest) < 9.0:
						t = f
						t_ok = true
						break
		_:
			var lt = pl.combat.lock_target if pl.combat else null
			if lt != null and is_instance_valid(lt) and not lt.is_dead() and Combat.hostile(e, lt):
				t = lt
				t_ok = true
	if t_ok:
		if e.target != t:
			e.target = t
			e.state = "chase"
		return
	if e.target != null:
		e.target = null
		e.state = "idle"
	if cmd != "bekle" and e.global_position.distance_to(pp) > 60.0:
		var q: Vector3 = rest
		q.y = Game.jutsu_floor_at(q).y
		_flake_burst(e.global_position + Vector3.UP, 14)
		e.global_position = q
		_flake_burst(q + Vector3.UP, 14, true)
	e.wander_to = rest
