extends RefCounted
## Kaçak yakalanma ve hapis (2026-12-01; kullanıcının verdiği öneri, "güzel yap, detaylı yap, uğraş").
##  · Yakalanma: kaçak oyuncu av ninjasına / köyün ninjasına yenilince bir ihtimalle ölmez, yakalanır (Progress.on_player_died).
##    Silah, sırt / kafa eşyası, para, hap ve merhem müsadere edilir (kayıtta: profile["confiscated"]).
##  · Taşıma: zincirli, muhafızların arasında en yakın hapishaneye sürüklenir. Uyanma ölçeği + süreli tuşlar (QTE): başarı ölçeği
##    doldurur; kaçırmak muhafız darbesi + ölçek düşer. 0'a inerse bayılır (yolun bir kısmı atlanır); ikinci kez 0 -> hücrede uyanır.
##    Ölçek dolarsa zinciri kırar, silahsız muhafızlarla dövüşür; yenerse eşya çantasını alıp kaçar. Bilerek zor.
##  · Hücre: Uyu (gün geçer), Gardiyanı çağır (yalvar / genjutsu / Sharingan), Kaçmayı dene (başarısızlık bitkinlik; çok olursa ölüm).
##    Günler geçtikçe zayıflar; çok kalırsa ölür (kalıcı ölüm: çocuk varsa yol ona geçer). Kaçınca eşyalar köydeki kanıt deposunda.
const QTE_ACTIONS := ["jump", "interact", "attack", "guard", "dash"]
const QTE_WIN := 1.25          # tuşa basma süresi (sn)
const METER_START := 30.0
const QTE_GAIN := 16.0
const QTE_LOSS := 20.0
const WALK := 140.0            # sahnede yürünen yol (m); sonrası günlerce süren yolculuk (karartma)
const DAY_T := 240.0           # hücrede bir gün (gerçek sn; uyumak bir günü atlar)
const WEAK_DAY := 5            # bu günden sonra zayıflama (can tavanı düşer)
const DEATH_DAY := 8           # bu gün dolunca ölür
const EXHAUST_MAX := 5         # kaçma denemesi bitkinliği

static var phase := ""          # "", "transport", "fight", "free"
static var guards: Array = []
static var meter := METER_START
static var faints := 0
static var qte := {}
static var _qte_next := 3.0
static var walked := 0.0
static var dir := Vector3.FORWARD
static var ui: CanvasLayer = null
static var chain: MeshInstance3D = null
static var bag := {}
static var _cell_t := 0.0
static var _held := {}


static func H():
	return LazyFx.g("HozukiCastle")


static func hz() -> bool:
	return String(D().get("vid", "")) == "hozuki"


## Hapishane yeri: köyün kendisi ya da Hōzuki-jō (harita koordinatı, ad, yarıçap)
static func _site(vid: String) -> Dictionary:
	return H().site() if vid == "hozuki" else Game.village(vid)


## Muhafızların köyü (Hōzuki'yi Kusagakure yönetir)
static func _gvid(vid: String) -> String:
	return "kusa" if vid == "hozuki" else vid


static func alarm_hozuki() -> bool:
	return Game.now() < float(D().get("alarm_until", 0.0))


static var _tenro_t := 0.0
static var _tenro_next := 420.0
static var _tenro: Array = []
const GRASS := Vector2(-11380.0, 4410.0)   # Çimen Ülkesi merkezi (harita), yarıçap 4400


## Tenrō-shū: Çimen Ülkesi'nde dolaşan kaçağın peşine düşen Kusa gizli birliği (Mui'nin klanı). Tenrō damgası vurup
## Hōzuki-jō'ya götürürler (yakalanma ihtimali av-ninjasından yüksek: işleri bu)
static func _tenro_tick(dt: float) -> void:
	_tenro = _tenro.filter(func(e): return is_instance_valid(e) and not e.dead)
	for e in _tenro:   # yakındaysa damgayı vurmak ister (yakın menzil teknik)
		var pl0 = Game.player
		if pl0 and e.global_position.distance_to(pl0.global_position) < 9.0 and not pl0.has_meta("tenro") and not e.has_meta("force_jutsu"):
			e.set_meta("force_jutsu", "katon_tenro")
	if not Orgs.is_rogue() or phase != "" or bool(D().get("in", false)) or not _tenro.is_empty():
		return
	if Missions.quiet() or (Interiors.inst and Interiors.inst.inside != ""):
		return
	var pl = Game.player
	var m := Game.to_map(pl.global_position)
	if m.distance_to(GRASS) > 4400.0 or m.distance_to(GRASS) < 700.0:
		return   # yalnız Çimen Ülkesi topraklarında; Kusagakure'nin içinde değil
	_tenro_t += dt
	if _tenro_t < _tenro_next:
		return
	_tenro_t = 0.0
	_tenro_next = randf_range(480.0, 900.0)
	var SU = LazyFx.g("SecretUnits")
	Hud.banner(L().t("TENRŌ-SHŪ"), L().t("Kusagakure'nin gözcüleri izini buldu. Hōzuki-jō'nun damgacıları geliyor!"), Color(0.85, 0.45, 0.25))
	for i in 2:
		var a: Dictionary = Enemy.archetype("rogue", i)
		var fem := randf() < 0.3
		a["name"] = "%s — Tenrō-shū" % String((ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random())
		a["respawn"] = false
		a["element"] = "katon"
		LazyFx.g("Stats").npc_ninja(a, randi_range(72, 86) + Orgs.rogue_rank() * 4, 1.3)
		var js: Array = a.get("jutsu", [])
		if not "katon_tenro" in js:
			js.append("katon_tenro")
		a["jutsu"] = js
		a["look"] = SU.look("kusa", i)
		a["look"]["gender"] = "f" if fem else "m"
		a["look"]["village"] = "kusa"
		a["look"]["band_style"] = "head"
		var e := Enemy.new()
		e.setup(a)
		e.set_meta("tenro", true)
		e.set_meta("faction", "kusa")
		pl.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(pl.global_position + Vector3(cos(i * 2.6), 0, sin(i * 2.6)) * 28.0, 12.0)
		e.global_position = q
		e.home = q
		e.team = "enemy"
		e.target = pl
		e.state = "chase"
		_tenro.append(e)


static func L():
	return LazyFx.g("Lang")


static func D() -> Dictionary:
	if not Game.profile.has("prison"):
		Game.profile["prison"] = {}
	return Game.profile["prison"]


# ================================================================== yakalanma
## Progress.on_player_died: kaçak + seni yenen yasanın adamıysa yakalanır mı? (true: ölüm sahnesinin uyanışı bizde)
static func should_capture() -> String:
	if not Orgs.is_rogue() or Game.player == null or phase != "" or (Interiors.inst != null and Interiors.inst.inside != ""):
		return ""
	if bool(Game.profile.get("ironman", false)):
		return ""
	var best = null
	var bd := 40.0
	for f in Game.player.get_tree().get_nodes_in_group("fighters"):
		if not f is Enemy or f.dead:
			continue
		var fac := String(f.get_meta("faction", ""))
		if not (f.has_meta("hunter_nin") or f.has_meta("tenro") or fac in Combat.LAW):
			continue
		var dd: float = f.global_position.distance_to(Game.player.global_position)
		if dd < bd:
			bd = dd
			best = f
	if best == null:
		return ""
	if randf() > (0.95 if best.has_meta("tenro") else 0.7):
		return ""   # her zaman değil: bazen ölü sanıp bırakırlar (Tenrō-shū'nun işi yakalamak: neredeyse hep)
	if best.has_meta("tenro"):
		return "hozuki"   # Kusa'nın Tenrō-shū'su: doğrudan Hōzuki Kalesi
	var fac2 := String(best.get_meta("faction", ""))
	if best.has_meta("hunter_nin"):
		fac2 = String(Orgs.flags().get("rogue_from", fac2))   # av-ninjası kaçtığın köyün adamı: oranın hapishanesi
	if Orgs.rogue_rank() >= 3:
		return "hozuki"   # S-rank aranan (adı her yere yayılmış): en büyük hapishaneye, Hōzuki Kalesi'ne
	return fac2 if fac2 in ["konoha", "suna", "kiri", "kumo", "iwa"] else _nearest_village(Game.player.global_position)


static func _nearest_village(p: Vector3) -> String:
	var best := "konoha"
	var bd := 1e12
	for v in ["konoha", "suna", "kiri", "kumo", "iwa"]:
		var vd: Dictionary = Game.village(v)
		if vd.is_empty():
			continue
		var d := Game.from_map(Vector2(float(vd["x"]), float(vd["y"]))).distance_to(p)
		if d < bd:
			bd = d
			best = v
	return best


## Ölüm sahnesinin karanlığında çağrılır: müsadere, zincir, muhafızlar, yola çıkış
static func begin(vid: String) -> void:
	var pl = Game.player
	var d := D()
	d.clear()
	d["vid"] = vid
	_confiscate()
	pl.hp = pl.max_hp * 0.35
	pl.input_locked = 9999.0
	phase = "transport"
	meter = METER_START
	faints = 0
	walked = 0.0
	qte = {}
	_qte_next = 3.5
	var v: Dictionary = _site(vid)
	var to := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	dir = Vector3(to.x - pl.global_position.x, 0, to.z - pl.global_position.z).normalized()
	if dir.length() < 0.5:
		dir = Vector3.FORWARD
	_spawn_guards(_gvid(vid))
	_ui_make()
	_chain_make()
	if vid == "hozuki":
		Hud.banner(L().t("YAKALANDIN"), L().t("Kusagakure'nin gardiyanları seni zincire vurdu; silahların ve eşyaların alındı. Hōzuki-jō'ya götürülüyorsun: oradan dönen pek olmaz."), Color(0.85, 0.35, 0.3))
	else:
		Hud.banner(L().t("YAKALANDIN"), L().t("%s ninjaları seni zincire vurdu; silahların ve eşyaların alındı. Hapishaneye götürülüyorsun.") % String(v.get("name", vid)), Color(0.85, 0.35, 0.3))


static func _confiscate() -> void:
	var pr: Dictionary = Game.profile
	var eq: Dictionary = pr.get("equip", {})
	var keep := {}
	for s in ["sag", "sirt", "kafa"]:
		if eq.has(s):
			keep[s] = eq[s]
			eq.erase(s)
	var inv: Dictionary = pr.get("inventory", {})
	var inv_keep := {}
	for k in ["salve", "pill", "kunai", "shuriken"]:
		if int(inv.get(k, 0)) > 0:
			inv_keep[k] = inv[k]
			inv[k] = 0
	# geri alınmamış eski müsadere varsa üstüne eklenir (ikinci yakalanma ilkini silmesin)
	var old: Dictionary = pr.get("confiscated", {})
	for s0 in old.get("equip", {}):
		if not keep.has(s0):
			keep[s0] = old["equip"][s0]
	for k0 in old.get("inv", {}):
		inv_keep[k0] = int(inv_keep.get(k0, 0)) + int(old["inv"][k0])
	pr["confiscated"] = {"equip": keep, "inv": inv_keep, "ryo": int(pr.get("ryo", 0)) + int(old.get("ryo", 0)), "vid": String(D().get("vid", ""))}
	pr["ryo"] = 0
	LazyFx.g("Gear").apply_look(pr)
	if Game.player:
		Game.player.rebuild_model()


## Eşyalar geri (kaçışta çanta, kanıt deposu ya da dostun getirdiği)
static func restore() -> void:
	var pr: Dictionary = Game.profile
	var c: Dictionary = pr.get("confiscated", {})
	if c.is_empty():
		return
	var eq: Dictionary = pr.get("equip", {})
	for s in c.get("equip", {}):
		eq[s] = c["equip"][s]
	var inv: Dictionary = pr.get("inventory", {})
	for k in c.get("inv", {}):
		inv[k] = int(inv.get(k, 0)) + int(c["inv"][k])
	pr["ryo"] = int(pr.get("ryo", 0)) + int(c.get("ryo", 0))
	pr.erase("confiscated")
	LazyFx.g("Gear").apply_look(pr)
	if Game.player:
		Game.player.rebuild_model()
	Hud.banner(L().t("EŞYALARIN"), L().t("Silahların, eşyaların ve paran yeniden sende."), Color(0.6, 0.9, 0.6))


static func _spawn_guards(vid: String) -> void:
	_free_guards()
	var pl = Game.player
	for i in 3:
		var a: Dictionary = Orgs._village_arch(vid, i, "jonin" if i == 0 else "chunin")
		a["respawn"] = false
		a["name"] = L().t("Muhafız") if i > 0 else L().t("Muhafız Başı")
		LazyFx.g("Stats").npc_ninja(a, maxi(40, int(Game.profile.get("level", 30))) * (1 if i > 0 else 1), 1.0)
		var e := Enemy.new()
		e.setup(a)
		pl.get_tree().current_scene.add_child(e)
		var off: Vector3 = [dir * 3.0, -dir * 2.5 + dir.cross(Vector3.UP) * 1.6, -dir * 2.5 - dir.cross(Vector3.UP) * 1.6][i]
		var at: Vector3 = pl.global_position + off
		at.y = Game.ground_height(at.x, at.z) + 0.1
		e.global_position = at
		e.home = at
		e.team = "neutral"
		e.set_meta("faction", vid)
		e.set_meta("escort", true)
		guards.append(e)


static func _free_guards() -> void:
	for g in guards:
		if is_instance_valid(g) and not g.dead:
			g.queue_free()
	guards = []


# ================================================================== taşıma
static func tick(dt: float) -> void:
	if Game.profile.is_empty() or Game.player == null:
		return
	match phase:
		"transport":
			_transport(dt)
		"fight":
			_fight(dt)
	H().tick(dt)
	_tenro_tick(dt)
	if not yard.is_empty():
		_yard_tick(dt)
		return
	if Interiors.inst != null and Interiors.inst.inside == "prison_cell":
		_cell_tick(dt)
	else:
		_hozuki_out_tick(dt)


static func _transport(dt: float) -> void:
	var pl = Game.player
	guards = guards.filter(func(g): return is_instance_valid(g) and not g.dead)
	if guards.is_empty():
		_to_fight_end()
		return
	var lead: Enemy = guards[0]
	# yürüyüş: önde muhafız başı, oyuncu zincirle arkasında sürüklenir, iki muhafız iki yanda
	walked += 2.3 * dt
	var front: Vector3 = lead.global_position + dir * 4.0
	lead.wander_to = front
	lead.home = front
	for k in range(1, guards.size()):
		var side := dir.cross(Vector3.UP) * (1.6 if k == 1 else -1.6)
		var g: Enemy = guards[k]
		g.wander_to = pl.global_position + side - dir * 1.2
		g.home = g.wander_to
	var want: Vector3 = lead.global_position - dir * 2.6
	want.y = Game.ground_height(want.x, want.z)
	pl.global_position = pl.global_position.lerp(want, clampf(dt * 3.0, 0.0, 1.0))
	pl.velocity = Vector3.ZERO
	pl.yaw = rad_to_deg(atan2(-dir.x, -dir.z))
	if pl.model:
		pl.model.play("walk", 0.2, 0.7)
		pl.model.overlay.set_pose("seal", 1.0)   # bilekler önde, zincirli
	_chain_update(lead)
	# QTE
	if qte.is_empty():
		_qte_next -= dt
		if _qte_next <= 0.0:
			qte = {"a": String(QTE_ACTIONS.pick_random()), "t": QTE_WIN}
	else:
		qte["t"] = float(qte["t"]) - dt
		var hit := ""
		for a in QTE_ACTIONS:   # basış kenarını kendimiz izleriz (bu işlev her kare çağrılmayabilir; just_pressed kaçıyordu)
			var now := Input.is_action_pressed(a)
			if now and not bool(_held.get(a, false)):
				hit = a
			_held[a] = now
		if hit == String(qte["a"]):
			meter = minf(100.0, meter + QTE_GAIN)
			Combat.popup_text(pl.global_position + Vector3.UP * 2.2, L().t("Kendine geliyorsun..."), Color(0.7, 0.95, 1.0))
			qte = {}
			_qte_next = randf_range(2.2, 4.0)
		elif hit != "" or float(qte["t"]) <= 0.0:
			_qte_fail(lead)
	_ui_update()
	if meter >= 100.0:
		_break_free()
		return
	if meter <= 0.0:
		_faint()
		return
	if walked >= WALK:
		_long_road()


static func _qte_fail(lead: Enemy) -> void:
	var pl = Game.player
	meter = maxf(0.0, meter - QTE_LOSS)
	qte = {}
	_qte_next = randf_range(2.0, 3.6)
	pl.hp = maxf(1.0, pl.hp - pl.max_hp * 0.04)
	Combat.popup_text(pl.global_position + Vector3.UP * 2.2, L().t("Muhafız sana vurdu!"), Color(1.0, 0.5, 0.4))
	Sfx.play("hit", pl.global_position, 0.9, 0.7)
	if Game.world:
		Game.world.env.add_shake(0.3)


## Bayıldın: yolun bir kısmı atlanır; ikinci kez -> doğrudan hücrede uyanırsın
static func _faint() -> void:
	faints += 1
	if faints >= 2:
		Hud.banner(L().t("BAYILDIN"), L().t("Gözlerini açtığında taş bir hücrenin soğuk zeminindesin..."), Color(0.75, 0.5, 0.5))
		_to_prison()
		return
	Hud.banner(L().t("BAYILDIN"), L().t("Kendine geldiğinde yolun epey ilerisindesin. Bir daha bayılırsan hücrede uyanacaksın."), Color(0.75, 0.5, 0.5))
	var pl = Game.player
	var jump: Vector3 = dir * 60.0
	for g in guards:
		if is_instance_valid(g):
			g.global_position += jump
			g.global_position.y = Game.ground_height(g.global_position.x, g.global_position.z) + 0.1
	pl.global_position += jump
	pl.global_position.y = Game.ground_height(pl.global_position.x, pl.global_position.z)
	walked += 60.0
	meter = METER_START * 0.7


## Sahnedeki yol bitti: günlerce süren yolculuk -> hücre
static func _long_road() -> void:
	Hud.banner(L().t("YOLCULUK"), L().t("Kafile günlerce yürüdü. Kaçacak fırsat bulamadın."), Color(0.75, 0.6, 0.5))
	_to_prison()


## Ölçek doldu: zinciri kırarsın; muhafızlar saldırır, silahsız dövüşürsün
static func _break_free() -> void:
	var pl = Game.player
	phase = "fight"
	pl.input_locked = 0.0
	if pl.model:
		pl.model.overlay.set_pose("seal", 0.0)
	_chain_free()
	_ui_free()
	Hud.banner(L().t("ZİNCİRİ KIRDIN"), L().t("Muhafızlar silahlarına sarıldı! Eşyaların muhafız başının çantasında."), Color(1.0, 0.7, 0.3))
	if Game.world:
		Game.world.env.add_shake(0.6)
	Sfx.play("hit_heavy", pl.global_position, 0.8)
	for g in guards:
		if is_instance_valid(g) and not g.dead:
			g.team = "enemy"
			g.target = pl
			g.state = "chase"


static func _fight(_dt: float) -> void:
	guards = guards.filter(func(g): return is_instance_valid(g) and not g.dead)
	if guards.is_empty():
		_to_fight_end()


## Muhafızlar yenildi: muhafız başının çantası yerde ([F] eşyalarını al)
static func _to_fight_end() -> void:
	phase = "free"
	_ui_free()
	_chain_free()
	var pl = Game.player
	pl.input_locked = 0.0
	var at: Vector3 = pl.global_position + dir * 2.0
	at.y = Game.ground_height(at.x, at.z)
	var b := MB.new()
	b.add("sphere", Vector3(0, 0.25, 0), Vector3(0.7, 0.5, 0.55), Color(0.42, 0.32, 0.2), Vector3.ZERO, 10)
	b.add("cyl", Vector3(0, 0.55, 0), Vector3(0.18, 0.12, 0.18), Color(0.3, 0.22, 0.14), Vector3.ZERO, 8)
	var mi := MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	pl.get_tree().current_scene.add_child(mi)
	mi.global_position = at
	bag = {"pos": at + Vector3.UP * 0.4, "radius": 2.5, "kind": "confiscated_bag", "label": L().t("[F] Eşyalarını al"), "node": mi}
	Interact.add(bag)
	Hud.banner(L().t("KURTULDUN"), L().t("Muhafızlar yerde. Çantadaki eşyalarını al ve uzaklaş."), Color(0.6, 0.9, 0.6))
	Orgs.add_infamy(40)


static func take_bag() -> void:
	if bag.is_empty():
		return
	if is_instance_valid(bag.get("node")):
		(bag["node"] as Node).queue_free()
	Interact.items.erase(bag)
	bag = {}
	phase = ""
	restore()


# ================================================================== hücre
static func _to_prison() -> void:
	var pl = Game.player
	_ui_free()
	_chain_free()
	_free_guards()
	phase = ""
	var d := D()
	d["day"] = 0
	d["fails"] = 0
	d["in"] = true
	_cell_t = 0.0
	pl.input_locked = 0.0
	if pl.model:
		pl.model.overlay.set_pose("seal", 0.0)
	var vid := String(d.get("vid", "konoha"))
	var v: Dictionary = _site(vid)
	var out: Vector3
	if vid == "hozuki":
		out = H().shore_pos()
	else:
		var c := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
		out = Missions.open_ground(c + Vector3(30, 0, 30), 30.0)
	pl.respawn(out)
	if Interiors.inst:
		Interiors.inst.enter({"pos": out, "out": out, "room": "prison_cell", "kind": "enter", "vid": _gvid(vid)})
	if vid == "hozuki":
		d["solitary"] = 0
		Hud.banner(L().t("HŌZUKI-JŌ"), L().t("Efendinin Katon: Ten no Rō mührü bedenine kazındı: chakran kilitli. 23. Kural: kaçmaya kalkan disiplin hücresine atılır."), Color(0.9, 0.5, 0.3))
	else:
		Hud.banner(L().t("HAPİSHANE"), L().t("%s hapishanesi. Gün geçtikçe zayıflayacaksın: bir yol bul.") % String(v.get("name", vid)), Color(0.7, 0.55, 0.5))


## Hücre (Interiors "prison_cell"): taş duvarlar, demir parmaklık, saman yatak, kova, tavan penceresinden ışık; koridorda gardiyan
static func build_cell(I) -> void:
	var stone := Color(0.46, 0.45, 0.43)
	var iron := Color(0.2, 0.2, 0.22)
	var W := 6.0
	var Dp := 9.0
	var H := 3.4
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	# kendi taş kabuğu (ortak kabuk ahşap ev: tahta döşeme, kiriş, shoji): çarpışma büyük kutular, görsel taş bloklar
	I.bx(0, -0.1, Dp * 0.5, W + 0.6, 0.2, Dp + 0.6, stone.darkened(0.35), true)
	I.bx(-W * 0.5 - 0.15, H * 0.5, Dp * 0.5, 0.3, H, Dp + 0.6, stone.darkened(0.2), true)
	I.bx(W * 0.5 + 0.15, H * 0.5, Dp * 0.5, 0.3, H, Dp + 0.6, stone.darkened(0.2), true)
	I.bx(0, H * 0.5, Dp + 0.15, W + 0.6, H, 0.3, stone.darkened(0.2), true)
	I.bx(0, H * 0.5, -0.15, W + 0.6, H, 0.3, stone.darkened(0.2), true)
	I.bx(0, H + 0.15, Dp * 0.5, W + 0.6, 0.3, Dp + 0.6, stone.darkened(0.45), true)
	# döşeme taşları (düzensiz boy, aralarında koyu derz)
	var z := 0.0
	while z < Dp - 0.01:
		var dz := minf(rng.randf_range(0.7, 1.1), Dp - z)
		var x := -W * 0.5
		while x < W * 0.5 - 0.01:
			var dx := minf(rng.randf_range(0.7, 1.3), W * 0.5 - x)
			I.bx(x + dx * 0.5, 0.01, z + dz * 0.5, dx - 0.05, 0.03, dz - 0.05, stone.darkened(rng.randf_range(0.12, 0.32)))
			x += dx
		z += dz
	# duvar blokları (kaydırmalı sıralar); alt sıralar rutubetten koyu
	var rows := int(H / 0.42)
	for side in [-1.0, 1.0]:
		for r in rows:
			var y := 0.21 + r * 0.42
			var zz := -0.4 * float(r % 2)
			while zz < Dp:
				var ln := rng.randf_range(0.8, 1.2)
				var z0 := maxf(zz, 0.0)
				var z1 := minf(zz + ln, Dp)
				if z1 - z0 > 0.1:
					var col := stone.darkened(rng.randf_range(0.0, 0.18) + (0.18 if r < 2 else 0.0))
					I.bx(side * (W * 0.5 - 0.02), y, (z0 + z1) * 0.5, 0.06, 0.38, z1 - z0 - 0.04, col)
				zz += ln
	for wall_z in [Dp - 0.02, 0.02]:
		for r in rows:
			var y2 := 0.21 + r * 0.42
			var xx := -W * 0.5 - 0.45 * float(r % 2)
			while xx < W * 0.5:
				var ln2 := rng.randf_range(0.8, 1.2)
				var x0 := maxf(xx, -W * 0.5)
				var x1 := minf(xx + ln2, W * 0.5)
				if x1 - x0 > 0.1:
					I.bx((x0 + x1) * 0.5, y2, wall_z, x1 - x0 - 0.04, 0.38, 0.06, stone.darkened(rng.randf_range(0.0, 0.18) + (0.18 if r < 2 else 0.0)))
				xx += ln2
	# rutubet izleri: pencere altından akan koyu şerit + köşelerde yosun
	I.bx(0.1, 1.5, Dp - 0.06, 0.35, 1.7, 0.02, Color(0.2, 0.22, 0.2))
	for cx in [-W * 0.5 + 0.1, W * 0.5 - 0.1]:
		I.bx(cx, 0.1, Dp - 0.5, 0.06, 0.2, 1.0, Color(0.22, 0.3, 0.18))
	# tavan kirişleri: kalın, koyu ahşap
	for k in 4:
		I.bx(0, H - 0.15, 0.8 + k * 2.4, W, 0.26, 0.3, Color(0.22, 0.16, 0.1))
	# parmaklıklar: hücre (arka 5 m) ile koridor (ön 4 m) arası; üst + alt kuşak, ortada kilitli kapı
	var bz := 4.0
	for k in 15:
		var bxp := -W * 0.5 + 0.2 + k * (W - 0.4) / 14.0
		I.cy(bxp, H * 0.5, bz, 0.07, H, iron, 8)
	for yb in [0.08, 1.2, H - 0.12]:
		I.bx(0, yb, bz, W, 0.1, 0.1, iron)
	I.bx(0.62, 1.15, bz - 0.1, 0.2, 0.26, 0.14, Color(0.3, 0.26, 0.2))   # kilit
	var cs := CollisionShape3D.new()   # parmaklıkların çarpışması (çubuklar sık: geçilmez)
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(W, H, 0.2)
	cs.shape = bsh
	cs.position = I.L(0, H * 0.5, bz)
	I.body.add_child(cs)
	# saman yatak: tahta çerçeve + topak topak saman
	I.bx(-1.9, 0.08, 7.3, 1.1, 0.16, 2.1, Color(0.3, 0.22, 0.14), true)
	for q in 9:
		I.sp(-1.9 + rng.randf_range(-0.4, 0.4), 0.2, 6.4 + q * 0.22, Vector3(rng.randf_range(0.4, 0.6), 0.16, 0.35), Color(0.72, 0.62, 0.36).darkened(rng.randf_range(0.0, 0.2)), 6)
	# kova, kırık tabak, duvara çakılı zincir halkası + yerde zincir
	I.cy(2.2, 0.28, 8.2, 0.36, 0.5, Color(0.36, 0.26, 0.16), 10)
	I.cy(2.2, 0.54, 8.2, 0.38, 0.04, iron, 10)
	I.cy(1.4, 0.03, 6.6, 0.28, 0.03, Color(0.6, 0.55, 0.48), 10)
	I.cy(W * 0.5 - 0.1, 0.55, 6.0, 0.16, 0.05, iron, 10, Vector3(0, 0, 90))
	for q in 6:
		I.cy(W * 0.5 - 0.25 - q * 0.17, 0.05 if q > 1 else 0.3 - q * 0.12, 6.0 + q * 0.06, 0.09, 0.03, iron, 8, Vector3(0, q * 50.0, 90.0 if q % 2 else 0.0))
	# arka duvarda yüksek, parmaklıklı küçük pencere (dışarıdan soğuk ışık)
	I.bx(0, H - 0.65, Dp - 0.05, 0.8, 0.45, 0.02, Color(0.85, 0.9, 1.0))
	for k in 3:
		I.bx(-0.25 + k * 0.25, H - 0.65, Dp - 0.08, 0.04, 0.45, 0.04, iron)
	I.lamp(0, H - 0.8, Dp - 1.0, Color(0.7, 0.78, 0.95), 0.9, 7.0)
	# koridor: duvar meşalesi (sıcak), gardiyanın masası
	I.cy(-W * 0.5 + 0.25, 2.0, 1.6, 0.06, 0.5, Color(0.3, 0.2, 0.1), 6, Vector3(0, 0, -25))
	I.sp(-W * 0.5 + 0.35, 2.3, 1.6, Vector3(0.14, 0.22, 0.14), Color(1.0, 0.6, 0.2), 6)
	I.lamp(-W * 0.5 + 0.6, 2.3, 1.6, Color(1.0, 0.65, 0.35), 1.6, 8.0)
	I.bx(2.0, 0.4, 1.2, 1.2, 0.8, 0.7, Color(0.36, 0.25, 0.15), true)
	I.cy(1.8, 0.86, 1.2, 0.1, 0.12, Color(0.7, 0.66, 0.6), 8)
	if hz():   # Hōzuki: arka duvarda Ten no Rō mühür kâğıtları (kırmızı mürekkep), kapı üstünde 23. Kural levhası
		for k in 3:
			var fx := -1.2 + k * 1.2
			I.bx(fx, 1.7, Dp - 0.05, 0.42, 1.0, 0.02, Color(0.93, 0.9, 0.8))
			I.bx(fx, 1.7, Dp - 0.065, 0.36, 0.94, 0.005, Color(0.7, 0.1, 0.08).lerp(Color(0.93, 0.9, 0.8), 0.85))   # kenar çerçevesi
			I.bx(fx, 1.7, Dp - 0.07, 0.04, 0.8, 0.01, Color(0.7, 0.1, 0.08))   # ortadan inen mühür çizgisi
			for q in 4:   # yatay fırça darbeleri (tek renk mürekkep)
				I.bx(fx + (0.04 if q % 2 else -0.04), 2.0 - q * 0.17, Dp - 0.07, 0.24 - q * 0.03, 0.035, 0.01, Color(0.7, 0.1, 0.08))
			I.cy(fx, 1.32, Dp - 0.07, 0.17, 0.01, Color(0.7, 0.1, 0.08), 12, Vector3(90, 0, 0))   # altta yuvarlak damga
		I.bx(0, H - 0.45, 0.06, 2.4, 0.5, 0.04, Color(0.2, 0.15, 0.1))
	# koridorda gardiyan
	I.person("guard", 0.6, 2.0, 180.0, L().t("Gardiyan"), ["...", "Kıpırdama.", "Kaçmayı aklından bile geçirme."], {"look_extra": _guard_look()})
	# hücre içi işler
	I.act(-1.9, 7.3, 1.4, "prison_sleep", L().t("[F] Uyu (bir gün geçer)"))
	I.act(-0.6, 4.6, 1.2, "prison_guard", L().t("[F] Gardiyanı çağır"))
	I.act(0.62, 4.6, 1.2, "prison_escape", L().t("[F] Kaçmayı dene (parmaklıkları zorla)"))
	if hz():   # Hōzuki-jō: mahkûmlar gündüz avluya çıkar (kanon), mühür yüzünden chakra yok
		I.act(1.8, 5.6, 1.1, "prison_yard", L().t("[F] Avlu saatine çık (gündüz)"))
	if Game.player:   # hücrenin içinde (girişin parmaklıkların dışına düşmesin)
		var pl = Game.player
		pl.get_tree().create_timer(0.6).timeout.connect(func():
			if is_instance_valid(pl) and Interiors.inst and Interiors.inst.inside == "prison_cell":
				pl.global_position = Interiors.inst.L(0, 0.1, 6.8))
		var mates := npc_inmates(String(D().get("vid", "")))
		if not mates.is_empty():   # aynı hapishanede yatan gerçek dünya kaçağı (AI eşitliği: onlar da yakalanıyor)
			var q: Dictionary = mates.pick_random()
			pl.get_tree().create_timer(4.0).timeout.connect(func():
				if Interiors.inst and Interiors.inst.inside == "prison_cell":
					Hud.msg(L().t("Yan hücreden bir ses: «Ben %s... %d gündür buradayım. Sen de mi kaçaksın?»") % [String(q["name"]), npc_day(q) + 1], Color(0.8, 0.8, 0.9), 7.0))


static func _guard_look() -> Dictionary:
	var vid := _gvid(String(D().get("vid", "konoha")))
	var lk: Dictionary = LazyFx.g("Outfits").uniform("chunin", vid)
	lk["whole"] = true
	return lk


static func _cell_tick(dt: float) -> void:
	# hücrede kal: giriş ışınlaması koridora koyuyordu; parmaklıkların dışına düşen oyuncu içeri alınır (kaçış yalnız yollarla)
	var pl = Game.player
	if bool(D().get("in", false)) and pl != null:
		var o: Vector3 = Interiors.inst.origin
		var dd: float = o.z - pl.global_position.z
		if dd < 4.4 or absf(pl.global_position.x - o.x) > 2.9:
			pl.global_position = Interiors.inst.L(0, 0.1, 6.8)
			pl.velocity = Vector3.ZERO
		Interact.items = Interact.items.filter(func(it): return not (it.get("interior", false) and String(it.get("kind", "")) == "exit"))
	if hz() and pl != null and pl.has_method("apply_status"):
		pl.apply_status("sealed", 1.0)   # Ten no Rō: hücrede chakra yoğrulamaz (taijutsu serbest)
	_cell_t += dt
	if _cell_t >= DAY_T:
		_cell_t = 0.0
		_pass_day()


static func _pass_day() -> void:
	var d := D()
	d["day"] = int(d.get("day", 0)) + 1
	var day := int(d["day"])
	var pl = Game.player
	if day >= WEAK_DAY:   # kuru ekmek, pis su: beden çöker
		pl.max_hp = maxf(40.0, pl.max_hp * 0.85)
		pl.hp = minf(pl.hp, pl.max_hp)
		Hud.msg(L().t("Gün %d: Açlık ve rutubet seni tüketiyor. Bedenin zayıflıyor.") % day, Color(1.0, 0.5, 0.4), 6.0)
	else:
		Hud.msg(L().t("Gün %d: Hücrede bir gün daha.") % day, Color(0.8, 0.75, 0.7), 4.0)
	if day == DEATH_DAY - 2:
		Hud.banner(L().t("TEHLİKE"), L().t("Bu hücrede çok kalırsan öleceksin. Bir yol bul."), Color(1.0, 0.4, 0.35))
	if day >= DEATH_DAY:
		_die("hapishanede açlık ve hastalıktan öldü")
		return
	_rescue_roll(day)


static func sleep() -> void:
	var pl = Game.player
	pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.2)
	if Game.world:
		Game.world.env.time_of_day = fposmod(Game.world.env.time_of_day + 0.5, 1.0)
	Hud.banner(L().t("UYUDUN"), L().t("Saman yatakta kıvrılıp uyudun."), Color(0.7, 0.7, 0.85))
	_cell_t = 0.0
	_pass_day()


static func guard_talk() -> void:
	var opts := []
	opts.append({"label": L().t("Yalvar / ikna et"), "cb": func(): _guard_try("talk")})
	if int((Game.profile.get("confiscated", {}) as Dictionary).get("ryo", 0)) > 0:
		opts.append({"label": L().t("Rüşvet sözü ver (el konan paran onun olur)"), "cb": func(): _guard_try("bribe")})
	var gen: bool = LazyFx.g("Mastery").get_v(Game.profile, "genjutsu") >= 25.0
	if hz():
		if gen or _eye_best() in [1, 4, 5]:
			Hud.msg(L().t("Ten no Rō: chakran mühürlü; genjutsu da göz tekniği de çalışmaz."), Color(1.0, 0.6, 0.4), 5.0)
	else:
		if gen:
			opts.append({"label": L().t("Genjutsu ile kandır"), "cb": func(): _guard_try("genjutsu")})
		if _eye_best() in [1, 4, 5]:
			opts.append({"label": L().t("Sharingan ile gözlerine bak"), "cb": func(): _guard_try("sharingan")})
	opts.append({"label": L().t("Vazgeç"), "cb": func(): pass})
	Hud.dialog(L().t("Gardiyan"), L().t("\"Ne var? Sesini kes ve otur.\""), opts)


## Takılı en güçlü Sharingan türü (1 Sharingan, 4 Mangekyō, 5 Ebedi; yoksa 0)
static func _eye_best() -> int:
	var best := 0
	for sl in ["sag_goz", "sol_goz"]:
		var g: Dictionary = LazyFx.g("Gear").equipped(Game.profile, sl)
		if g.is_empty():
			continue
		var k: int = EyeSurgery.eye_kind_of(g)
		if k in [1, 4, 5]:
			best = maxi(best, k)
	return best


static func _guard_try(how: String) -> void:
	var ch := 0.0
	match how:
		"talk":
			ch = 0.08 + clampf(float(Game.profile.get("level", 1)) * 0.001, 0.0, 0.1)
		"genjutsu":
			ch = 0.25 + LazyFx.g("Mastery").get_v(Game.profile, "genjutsu") * 0.005
		"sharingan":
			ch = 0.75 if _eye_best() in [4, 5] else 0.5
		"bribe":
			var ry := int((Game.profile.get("confiscated", {}) as Dictionary).get("ryo", 0))
			ch = clampf(0.1 + ry / 40000.0, 0.1, 0.55)
	if randf() < ch:
		if how == "bribe":   # yozlaşmış subay: kanıt deposundaki paran onun
			(Game.profile["confiscated"] as Dictionary)["ryo"] = 0
		var line: String = {"bribe": "\"Depodaki keseni ben alırım. Gece nöbet değişiminde kapı açık kalacak; gerisi seni ilgilendirir.\"", "talk": "\"...Tamam, tamam. Sesini çıkarma; arka kapıdan çık ve beni hiç görmedin.\"", "genjutsu": "Gardiyanın gözleri bulanıklaşıyor. Anahtarı çevirip kenara çekiliyor.", "sharingan": "Gardiyanın gözlerinde tomoe dönüyor. Kapıyı açıp sessizce önünden çekiliyor."}[how]
		Hud.dialog(L().t("Gardiyan"), L().t(line), [])
		escape_out(false)
		return
	if how == "bribe" and hz():
		_solitary(L().t("Subay rüşvet teklifini efendiye bildirdi."))
		return
	var fail: String = {"bribe": "\"Beni satın alabileceğini mi sandın? Otur yerine.\"", "talk": "\"Yalvarmaya devam et. Belki eğlenirim.\"", "genjutsu": "Gardiyan başını sallayıp kendine geliyor: \"Kai! Bir daha dene de görelim.\"", "sharingan": "Gardiyan gözlerini kapatıp arkasını dönüyor: \"Gözlerine bakmam!\""}[how]
	Hud.dialog(L().t("Gardiyan"), L().t(fail), [])


static func escape_try() -> void:
	var d := D()
	var pl = Game.player
	var M = LazyFx.g("Mastery")
	var ch: float = 0.06 + M.get_v(Game.profile, "taijutsu") * 0.002 + M.get_v(Game.profile, "dayaniklilik") * 0.0015
	ch *= clampf(pl.hp / maxf(1.0, pl.max_hp), 0.3, 1.0)
	if randf() < ch:
		Hud.banner(L().t("KAÇTIN"), L().t("Parmaklıklar yerinden oynadı; arasından sıyrıldın."), Color(0.6, 0.9, 0.6))
		escape_out(true)
		return
	if hz():
		_solitary(L().t("Parmaklıklar yerinden oynamadı; siren çaldı, gardiyanlar copla geldi."))
		return
	d["fails"] = int(d.get("fails", 0)) + 1
	var f := int(d["fails"])
	pl.hp = maxf(1.0, pl.hp - pl.max_hp * 0.12)
	if f >= EXHAUST_MAX:
		_die("hapishaneden kaçmaya çalışırken bitkinlikten öldü")
		return
	Hud.msg(L().t("Parmaklıklar yerinden oynamadı. Bitkinlik %d/%d.") % [f, EXHAUST_MAX], Color(1.0, 0.55, 0.45), 5.0)


## Hōzuki-jō 23. Kural (kanon): kaçma girişimi / sorun çıkaran disiplin hücresine; 1. 3 gün, 2. 5 gün, 3. bir hafta, 4. kalıcı.
## Disiplin hücresinde günler karanlıkta geçer (açlık işler); kalıcı ceza = o hücreden çıkılmaz (ölüm)
static func _solitary(why: String) -> void:
	var d := D()
	var pl = Game.player
	d["solitary"] = int(d.get("solitary", 0)) + 1
	var n := int(d["solitary"])
	pl.hp = maxf(1.0, pl.hp - pl.max_hp * 0.15)
	if n >= 4:
		Hud.banner(L().t("23. KURAL"), L().t("Dördüncü ihlal: kalıcı disiplin hücresi. Bir daha gün ışığı görmedin."), Color(1.0, 0.35, 0.3))
		_die("Hōzuki-jō'nun disiplin hücresinde öldü")
		return
	var days: int = [3, 5, 7][n - 1]
	Hud.banner(L().t("23. KURAL"), "%s %s" % [why, L().t("%d gün disiplin hücresi (ihlal %d/4).") % [days, n]], Color(1.0, 0.45, 0.35))
	for i in days:
		if not bool(d.get("in", false)):
			return
		_pass_day()


## Hōzuki-jō dışında: Ten no Rō mührü kaçana da yapışık (menzilden çıkınca yakar ve kırılır), girdaplar yüzeni boğar
static func _hozuki_out_tick(dt: float) -> void:
	var pl = Game.player
	if pl == null or not is_instance_valid(H().ext):
		return
	var cpos: Vector3 = H().pos()
	if bool(D().get("tenro", false)):
		pl.apply_status("sealed", 1.0)
		if pl.global_position.distance_to(cpos) > 320.0:
			D()["tenro"] = false
			pl.hp = maxf(1.0, pl.hp - pl.max_hp * 0.3)
			Hud.banner(L().t("TEN NO RŌ"), L().t("Menzilden çıkınca mühür derini yakarak kırıldı. Chakran geri döndü."), Color(1.0, 0.5, 0.25))
			if Game.world:
				Game.world.env.add_shake(0.5)
	if H().in_swirl(pl.global_position):   # girdap: aşağı çeker, nefes keser
		pl.velocity.y = minf(pl.velocity.y, -4.0)
		pl.hp = maxf(0.0, pl.hp - pl.max_hp * 0.09 * dt)
		var mt := float(D().get("_swirl_msg", 0.0))
		if Game.now() > mt:
			D()["_swirl_msg"] = Game.now() + 4.0
			Hud.msg(L().t("Girdap seni dibe çekiyor! Uzaklaş!"), Color(1.0, 0.45, 0.4), 3.0)
		if pl.hp <= 0.0 and pl.has_method("die"):
			pl.die()


## Hücreden çıkış: köyün kenarında; eşyalar köyün kanıt deposunda (işaretli). loud: kaçış duyuldu, alarm
static func escape_out(loud: bool) -> void:
	var d := D()
	d["in"] = false
	var vid := String(d.get("vid", "konoha"))
	if Interiors.inst and Interiors.inst.inside == "prison_cell":
		Interiors.inst.abort()
	if vid == "hozuki":
		_hozuki_break(loud)
		return
	var v: Dictionary = Game.village(vid)
	var vr := float(v.get("r", 10))   # harita biriminde
	var out: Vector3 = Missions.open_ground(Game.from_map(Vector2(float(v["x"]) + vr * 1.25, float(v["y"]))), 30.0)   # surların dışında (içeride kalırsa köy kuşatması başlıyordu)
	Game.player.respawn(out)
	_place_evidence(vid)
	if loud:
		var cr = LazyFx.g("Crime").inst()
		if cr != null:
			cr._pend.append({"vid": vid, "t0": Game.now()})
	Orgs.add_infamy(60)


## Hōzuki-jō'dan kaçış: hücre bloğundan avluya çıkarsın (kapının içi). Eşyaların kapı yanındaki depoda; köprüden geçip
## mühürün menzilinden çıkman gerek. Gürültülüyse siren + arama ışıkları + Kusa gardiyanları peşinde
static func _hozuki_break(loud: bool) -> void:
	var d := D()
	var pl = Game.player
	var gp: Vector3 = H().gate_pos()
	pl.respawn(gp + Vector3(6.0, 0.3, -6.0))
	d["tenro"] = true
	_place_evidence("hozuki")
	if loud:
		d["alarm_until"] = Game.now() + 180.0
		Sfx.play("alarm", gp, 1.0)
		Hud.banner(L().t("SİREN"), L().t("Hōzuki-jō'da sirenler çalıyor! Arama ışıkları yandı, gardiyanlar köpekleriyle geliyor."), Color(1.0, 0.4, 0.3))
		for i in 4:
			var a: Dictionary = Orgs._village_arch("kusa", i, "jonin" if i == 0 else "chunin")
			a["respawn"] = false
			a["name"] = L().t("Hōzuki Gardiyanı")
			LazyFx.g("Stats").npc_ninja(a, maxi(45, int(Game.profile.get("level", 30))), 1.0)
			var e := Enemy.new()
			e.setup(a)
			pl.get_tree().current_scene.add_child(e)
			var ang := TAU * float(i) / 4.0
			e.global_position = gp + Vector3(cos(ang) * 12.0, 0.5, -10.0 + sin(ang) * 6.0)
			e.home = e.global_position
			e.set_meta("faction", "kusa")
			e.team = "enemy"
			e.target = pl
			e.state = "chase"
			if i % 2 == 0:   # iki gardiyanın köpeği: iz sürer, sahibinden önce yetişir
				e.set_meta("summon_cmd", "saldir")
				_guard_dog(e, e.global_position + Vector3(1.5, 0, 0), "enemy")
	else:
		Hud.banner(L().t("AVLUDASIN"), L().t("Hücre bloğundan sessizce çıktın. Depodan eşyalarını al, köprüden geç: Ten no Rō menzilden çıkınca kırılır."), Color(0.7, 0.85, 1.0))
	Orgs.add_infamy(80)


## Kanıt deposu: köyde müsadere edilen eşyaların durduğu küçük ambar ([F] eşyalarını al; devriye görebilir)
static func _place_evidence(vid: String) -> void:
	if not Game.profile.has("confiscated"):
		return
	var at: Vector3
	if vid == "hozuki":
		at = H().gate_pos() + Vector3(-9.0, 0.0, -5.0)   # avluda, kapının yanı (plato: zemin araması yapılmaz)
	else:
		var v: Dictionary = Game.village(vid)
		var vr := float(v.get("r", 10))   # harita biriminde: köyün içinde, merkezle sur arası
		at = Missions.open_ground(Game.from_map(Vector2(float(v["x"]) + vr * 0.8, float(v["y"]) + vr * 0.2)), 25.0)
	var b := MB.new()
	b.add("box", Vector3(0, 1.4, 0), Vector3(4.0, 2.8, 3.2), Color(0.84, 0.8, 0.72), Vector3.ZERO)
	b.add("box", Vector3(0, 0.5, 0), Vector3(4.1, 1.0, 3.3), Color(0.32, 0.24, 0.16), Vector3.ZERO)
	b.add("prism", Vector3(0, 3.25, 0), Vector3(4.8, 1.0, 3.9), Color(0.24, 0.24, 0.27), Vector3.ZERO)
	b.add("box", Vector3(0, 1.1, 1.62), Vector3(1.2, 2.0, 0.08), Color(0.22, 0.15, 0.1), Vector3.ZERO)
	var mi := MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	Game.player.get_tree().current_scene.add_child(mi)
	mi.global_position = at
	var it := {"pos": at + Vector3(0, 0.4, 2.2), "radius": 2.6, "kind": "evidence_store", "label": L().t("[F] Kanıt deposu: eşyalarını al"), "node": mi, "vid": vid}
	Interact.add(it)
	D()["evidence"] = [at.x, at.y, at.z]
	Game.profile["waypoint"] = [at.x, at.y, at.z, L().t("Kanıt deposu (eşyaların)")]
	Game.profile["track"] = "waypoint"
	if vid == "hozuki":
		Hud.msg(L().t("Eşyaların avludaki depoda, kapının yanında; yeri haritada işaretli."), Color(1.0, 0.8, 0.5), 7.0)
	else:
		Hud.msg(L().t("Eşyaların köyün kanıt deposunda; yeri haritada işaretli. Devriyelere yakalanma."), Color(1.0, 0.8, 0.5), 7.0)


static func take_evidence(it: Dictionary) -> void:
	# devriye görebilir: gece daha az
	var night: bool = Game.world != null and (Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.78)
	if randf() < (0.15 if night else 0.4) and String(it.get("vid", "")) != "hozuki":
		var cr = LazyFx.g("Crime").inst()
		if cr != null:
			cr._pend.append({"vid": String(it.get("vid", "")), "t0": Game.now()})
		Hud.msg(L().t("Bir devriye seni gördü! Köy alarma geçiyor."), Color(1.0, 0.45, 0.4), 6.0)
	if is_instance_valid(it.get("node")):
		(it["node"] as Node).queue_free()
	Interact.items.erase(it)
	D().erase("evidence")
	restore()


## Kalıcı ölüm (hapiste): çocuğun varsa yol ona geçer, yoksa hikâye biter (Progress'teki kalıcı ölümle aynı akış)
static func _die(why: String) -> void:
	var pr: Dictionary = Game.profile
	var old_name := String(pr.get("name", ""))
	D()["in"] = false
	# çocuk / torun varsa yol ona geçer: kime geçeceğini oyuncu seçer
	var go_heir = func(heir_id: String):
		var pass_on = func():
			if Interiors.inst and Interiors.inst.inside != "":
				Interiors.inst.abort()
			pr.erase("confiscated")
			var pos2: Vector3 = Progress._hospital_pos()
			Legacy.fallen(heir_id)
			Game.player.respawn(pos2)
			Hud.banner(L().t("YENİ NESİL"), L().t("%s %s. Yolu çocuğunda sürüyor.") % [old_name, L().t(why)], Color(1.0, 0.85, 0.45))
		DeathScene.start(pass_on, func(): Hud.banner(L().t("ÖLDÜN"), L().t("%s %s.") % [old_name, L().t(why)], Color(0.9, 0.3, 0.3)))
	if Legacy.choose_heir(L().t("%s %s.") % [old_name, L().t(why)], go_heir):
		return
	# 2026-12-09 kullanıcı: "kaçakken hapiste save silme çok abartı, kaldır". Kalıcı ölüm yalnız Ironman seçene; diğerlerinde
	# gardiyanlar ölü sandıkları bedeni hapishanenin dışına atar, karakter normal ölümdeki gibi kendine gelir (kayıt silinmez)
	if not bool(pr.get("ironman", false)):
		var vid0 := String(D().get("vid", "konoha"))
		var dumped = func():
			var d := D()
			d["in"] = false
			for k in ["day", "fails", "solitary"]:
				d.erase(k)
			if Interiors.inst and Interiors.inst.inside != "":
				Interiors.inst.abort()
			_free_guards()
			_ui_free()
			restore()
			var pos2: Vector3 = Orgs.hideout_spawn() if Orgs.is_rogue() else Progress._hospital_pos()
			Game.player.apply_profile_stats()
			Game.player.respawn(pos2)
			Hud.banner(L().t("HAYATTA KALDIN"), L().t("Gardiyanlar seni ölü sanıp %s dışına attı. Güçlükle kendine geldin.") % L().t("Hōzuki-jō'nun" if vid0 == "hozuki" else "hapishanenin"), Color(0.85, 0.75, 0.55))
			Game.save_game()
		DeathScene.start(dumped, func(): Hud.banner(L().t("BAYILDIN"), L().t("%s %s...") % [old_name, L().t(why)], Color(0.9, 0.3, 0.3)))
		return
	var slot_i := int(pr.get("slot", 1))
	var over = func():
		var mn = Game.get_tree().current_scene
		Game.profile = {}
		Game.delete_slot(slot_i)
		if mn != null and mn.has_method("to_main_menu"):
			mn.to_main_menu()
	DeathScene.start(over, func(): Hud.banner(L().t("OYUN BİTTİ"), L().t("%s %s. Yolunu devralacak kimse yok.") % [old_name, L().t(why)], Color(0.9, 0.3, 0.3)))


# ================================================================== görseller (ölçek, QTE, zincir)
static func _ui_make() -> void:
	_ui_free()
	var UI = LazyFx.g("UI")
	ui = CanvasLayer.new()
	ui.layer = 40
	Game.player.get_tree().root.add_child(ui)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.position = Vector2(-260, 120)
	box.custom_minimum_size = Vector2(520, 0)
	ui.add_child(box)
	var t: Label = UI.label(L().t("UYANMA"), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, true)
	box.add_child(t)
	var bar = UI.bar(Color(0.55, 0.8, 1.0), 520, 16)
	bar.name = "Bar"
	box.add_child(bar)
	var key: Label = UI.label("", 44, Color(1.0, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, true)
	key.name = "Key"
	box.add_child(key)
	var hint: Label = UI.label(L().t("Tuş belirince hemen bas. Ölçek dolarsa zinciri kırarsın; boşalırsa bayılırsın."), 14, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(hint)


static func _ui_update() -> void:
	if ui == null or not is_instance_valid(ui):
		return
	var bar = ui.find_child("Bar", true, false)
	if bar:
		bar.value = meter
	var key: Label = ui.find_child("Key", true, false)
	if key:
		if qte.is_empty():
			key.text = ""
		else:
			var k := float(qte["t"]) / QTE_WIN
			key.text = "[ %s ]" % Keys.name(String(qte["a"]))
			key.modulate = Color(1.0, 0.4 + 0.5 * k, 0.3 + 0.2 * k)


static func _ui_free() -> void:
	if ui != null and is_instance_valid(ui):
		ui.queue_free()
	ui = null


static func _chain_make() -> void:
	_chain_free()
	chain = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = 1.0
	cm.radial_segments = 6
	chain.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.35, 0.38)
	m.metallic = 0.7
	m.roughness = 0.35
	chain.material_override = m
	Game.player.get_tree().current_scene.add_child(chain)


static func _hand(n: Node) -> Vector3:
	var m = n.get("model")
	if m == null or m.skel == null:
		return (n as Node3D).global_position + Vector3.UP * 1.0
	var bi: int = m.skel.find_bone("RightHand")
	if bi < 0:
		return (n as Node3D).global_position + Vector3.UP * 1.0
	return m.skel.global_transform * m.skel.get_bone_global_pose(bi).origin


static func _chain_update(lead: Node) -> void:
	if chain == null or not is_instance_valid(chain):
		return
	var a := _hand(Game.player)
	var b := _hand(lead)
	var mid := (a + b) * 0.5 - Vector3.UP * 0.25   # sarkar
	var L0 := a.distance_to(b)
	chain.global_position = mid
	if L0 > 0.05:
		chain.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
		chain.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	chain.scale = Vector3(1, L0, 1)


static func _chain_free() -> void:
	if chain != null and is_instance_valid(chain):
		chain.queue_free()
	chain = null


# ================================================================== dost kurtarması
## En yakın kaçak dostun (en yüksek bağ) haberi alır ve gelir. Gece: sessiz sızma (alarm yok, eşyalar depoda; devriye görebilir).
## Gündüz: kapıyı kırarak (bütün muhafızlar üstünüze gelir, birlikte savaşarak çıkarsınız). Küçük ihtimalle eşyaların onda.
static func rescuer() -> String:
	var F = Friends
	var best := ""
	var bb := 29
	for id in F.all():
		var f: Dictionary = F.all()[id]
		if not F.is_rogue(f) or String(f.get("status", "")) == "öldü":
			continue
		if int(f.get("bond", 0)) > bb:
			bb = int(f.get("bond", 0))
			best = id
	return best


static func _rescue_roll(day: int) -> void:
	var d := D()
	if day < 2 or d.has("rescue"):
		return
	var id := rescuer()
	if id == "":
		return
	var f: Dictionary = Friends.all()[id]
	if randf() > 0.3 + int(f.get("bond", 0)) * 0.004:
		return
	d["rescue"] = id
	var night: bool = Game.world != null and (Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.78)
	var nm := String(f.get("name", "?"))
	var opts := []
	if night:
		opts.append({"label": L().t("Sessizce çık (gece, alarm yok)"), "cb": func(): _rescue(id, "stealth")})
	else:
		opts.append({"label": L().t("Geceyi bekleyin, sessizce çıkarız"), "cb": func():
			if Game.world:
				Game.world.env.time_of_day = 0.92
			_rescue(id, "stealth")})
	opts.append({"label": L().t("Kapıyı kırın, savaşarak çıkalım"), "cb": func(): _rescue(id, "force")})
	Hud.banner(L().t("BİRİ GELDİ"), L().t("Parmaklıkların ardında tanıdık bir yüz: %s seni kurtarmaya geldi!") % nm, Color(0.6, 0.95, 0.75))
	Hud.dialog(nm, L().t("\"Sesini çıkarma. Seni burada çürümeye bırakacak değilim. Nasıl çıkalım?\""), opts)


static func _rescue(id: String, how: String) -> void:
	var f: Dictionary = Friends.all().get(id, {})
	var nm := String(f.get("name", "?"))
	var has_gear := randf() < 0.2   # küçük ihtimal: eşyalarını depodan çoktan almış
	if how == "stealth":
		escape_out(false)
		var spotted := randf() < 0.3
		if has_gear:
			_clear_evidence()
			restore()
			Hud.msg(L().t("%s: \"Bunları da depodan aşırdım. Al, seninler.\"") % nm, Color(0.6, 1.0, 0.7), 7.0)
		if spotted:
			Hud.banner(L().t("GÖRÜLDÜNÜZ"), L().t("Bir devriye ikinizi fark etti! Muhafızlar geliyor."), Color(1.0, 0.45, 0.4))
			_rescue_fight(id, 3)
		else:
			Hud.banner(L().t("SESSİZ KAÇIŞ"), L().t("%s ile karanlıkta duvarların üstünden süzüldünüz. Kimse fark etmedi.") % nm, Color(0.6, 0.85, 1.0))
			_join_party(id)
	else:
		escape_out(true)
		if has_gear:
			_clear_evidence()
			restore()
		Hud.banner(L().t("ZORLA ÇIKIŞ"), L().t("%s kapıyı parçaladı! Köyün bütün muhafızları üstünüze geliyor.") % nm, Color(1.0, 0.55, 0.3))
		_rescue_fight(id, 5)
	Friends.add_bond(id, 10)


static func _clear_evidence() -> void:
	for it in Interact.items.duplicate():
		if String(it.get("kind", "")) == "evidence_store":
			if is_instance_valid(it.get("node")):
				(it["node"] as Node).queue_free()
			Interact.items.erase(it)
	D().erase("evidence")


## Kurtarıcı yanında savaşır; köyün muhafızları dört yandan gelir
static func _rescue_fight(id: String, n: int) -> void:
	var fr = Friends.inst()
	var pl = Game.player
	if not _join_party(id) and fr != null:   # takıma girerse dost sistemi yanına getirir (iki kopya olmasın)
		var al = fr._spawn(id)
		al.global_position = Missions.open_ground(pl.global_position + Vector3(2, 0, 1), 6.0)
		al.home = al.global_position
	var vid := String(D().get("vid", "konoha"))
	for i in n:
		var a: Dictionary = Orgs._village_arch(_gvid(vid), i, "jonin" if i == 0 else "chunin")
		a["respawn"] = false
		a["name"] = L().t("Muhafız")
		LazyFx.g("Stats").npc_ninja(a, maxi(40, int(Game.profile.get("level", 30))), 1.0)
		var e := Enemy.new()
		e.setup(a)
		pl.get_tree().current_scene.add_child(e)
		var ang := TAU * float(i) / float(n)
		var at: Vector3 = Missions.open_ground(pl.global_position + Vector3(cos(ang), 0, sin(ang)) * 16.0, 8.0)
		e.global_position = at
		e.home = at
		e.set_meta("faction", vid)
		e.team = "enemy"
		e.target = pl
		e.state = "chase"


static func _join_party(id: String) -> bool:
	var f: Dictionary = Friends.all().get(id, {})
	if f.is_empty():
		return false
	if bool(f.get("party", false)):
		return true
	if Friends.party_ids().size() >= Friends.party_max():
		return false
	f["party"] = true
	return true


# ================================================================== AI eşitliği: kaçak NPC'ler de yakalanır
## Oyuncuyla aynı kural: yasanın adamı (köy ninjası / av-ninjası / Tenrō-shū) yenerse %70 (Tenrō %95) yakalanır, ölmez.
## S-rank aranan ya da Tenrō-shū yakaladıysa Hōzuki-jō; değilse kaçtığı köyün hapishanesi. Hapiste gün sayılır
## (DAY_T), kaçar / Akatsuki ortağı kurtarır / DEATH_DAY dolunca ölür. Hapisteyken suç işlemez, dünyada doğmaz (missing).
static func npc_capture_where(p: Dictionary, by) -> String:
	if by == null or not is_instance_valid(by) or not (by is Enemy):
		return ""
	var fac := String(by.get_meta("faction", ""))
	if not (by.has_meta("hunter_nin") or by.has_meta("tenro") or fac in Combat.LAW):
		return ""
	if randf() > (0.95 if by.has_meta("tenro") else 0.7):
		return ""
	return _npc_where(p, by.has_meta("tenro"))


static func _npc_where(p: Dictionary, tenro: bool) -> String:
	if tenro or WorldPeople.rank_letter(int(p["level"])) == "S":
		return "hozuki"
	var v := String(p.get("village", ""))
	return v if v in ["konoha", "suna", "kiri", "kumo", "iwa"] else _nearest_village(Game.from_map(Vector2(float(Game.village(v).get("x", 0.0)), float(Game.village(v).get("y", 0.0)))))


static func npc_jail(p: Dictionary, where: String, how: String) -> void:
	var b = WorldPeople.bingo_of(p)
	if not b.is_empty():
		b["status"] = "jailed"
		b["tracked"] = false
	p["missing"] = true
	p["jailed"] = {"at": where, "t0": Time.get_unix_time_from_system(), "tries": 0}
	var place: String = L().t("Hōzuki-jō") if where == "hozuki" else WorldPeople.vname(where)
	WorldPeople.log_event(p, "%s: %s hapishanesine kondu" % [how, place])
	Hud.msg(L().t("Haber: ") + L().t("Kaçak %s yakalandı: %s hapishanesinde.") % [String(p["name"]), place], Color(0.75, 0.85, 1.0), 6.0)


static func npc_day(p: Dictionary) -> int:
	return int((Time.get_unix_time_from_system() - float((p.get("jailed", {}) as Dictionary).get("t0", 0.0))) / DAY_T)


## Hapishanede yatan dünya kaçakları (yan hücre sesi, haberler)
static func npc_inmates(where: String) -> Array:
	return WorldPeople.all().values().filter(func(q): return q.has("jailed") and String(q["jailed"]["at"]) == where and WorldPeople.alive(q))


static func _npc_free(p: Dictionary, why: String) -> void:
	p.erase("jailed")
	p["missing"] = false
	for b in Missions._bingo()["list"]:
		if String(b.get("person_id", "")) == String(p["id"]) and String(b["status"]) == "jailed":
			b["status"] = "alive"
	WorldPeople.log_event(p, why)
	Hud.msg(L().t("Haber: ") + L().t("%s hapisten kaçtı!") % String(p["name"]), Color(1.0, 0.7, 0.45), 6.0)


## WorldPeople dünya turunda (90 sn) her hapisteki kaçak için: oyuncunun hücresiyle aynı kurallar
static func npc_tick() -> void:
	for q in WorldPeople.all().values():
		if not q.has("jailed") or not WorldPeople.alive(q):
			continue
		var j: Dictionary = q["jailed"]
		var hzk := String(j["at"]) == "hozuki"
		var day := npc_day(q)
		# kaçış denemesi: güçlü kaçak daha kolay; Hōzuki'de Tenrō damgası yüzünden çok zor (oyuncuda damga 320 m'de yakar)
		var esc := clampf(0.01 + float(q["level"]) / 4000.0, 0.01, 0.07) * (0.25 if hzk else 1.0)
		if randf() < esc:
			_npc_free(q, "Hapisten kaçtı (%d. gün)" % (day + 1))
			continue
		j["tries"] = int(j.get("tries", 0)) + (1 if randf() < 0.3 else 0)
		# Akatsuki ortağı kurtarmaya gelir (oyuncunun kaçak dostu gibi)
		var mate: String = WorldAkatsuki.partner_of(String(q["id"]))
		if mate != "" and mate != "player" and day >= 1 and randf() < (0.04 if hzk else 0.1):
			var m: Dictionary = WorldPeople.get_p(mate)
			if not m.is_empty() and WorldPeople.alive(m) and not m.has("jailed"):
				_npc_free(q, "%s onu hapisten kurtardı" % String(m["name"]))
				WorldPeople.log_event(m, "Ortağı %s'yi hapisten kurtardı" % String(q["name"]))
				continue
		# uzun kalmak ölüm (oyuncu: DEATH_DAY; çok başarısız kaçış = bitkinlik); Hōzuki'de 23. Kural daha sert
		if day >= DEATH_DAY or int(j["tries"]) >= EXHAUST_MAX + (0 if hzk else 2):
			q.erase("jailed")
			q["missing"] = false
			for b in Missions._bingo()["list"]:
				if String(b.get("person_id", "")) == String(q["id"]) and String(b["status"]) == "jailed":
					b["status"] = "dead"
			WorldPeople._die(q, "Hapiste öldü")


# ================================================================== Hōzuki-jō avlu saati + isyan + gardiyan köpekleri
## Gündüz mahkûmlar avluya çıkar (Ten no Rō: chakra yok, yalnız taijutsu). Avluda gerçekten yakalanmış dünya kaçakları da
## gezinir; biri isyan planı fısıldayabilir. İsyanda siren çalar, mahkûmlar gardiyanlara ve köpeklerine saldırır, kapı açık
## kalır: köprüye ulaşan kaçar. Bastırılırsa (ya da avlu sınırını izinsiz aşarsan) 23. Kural.
const YARD_T := 75.0
const RIOT_T := 60.0
const YARD_R := 24.0
static var yard := {}
static var yard_nodes: Array = []


static func _yard_c() -> Vector3:
	return H().pos() + Vector3(0, H().TOP + 0.3, 18.0)


static func yard_go() -> void:
	var d := D()
	if not hz() or not bool(d.get("in", false)):
		return
	var tod: float = Game.world.env.time_of_day if Game.world else 0.5
	if tod < 0.3 or tod > 0.72:
		Hud.msg(L().t("Avlu saati gündüz. Şimdi kapılar kapalı."), Color(0.85, 0.75, 0.65), 4.0)
		return
	if int(d.get("yard_day", -1)) == int(d.get("day", 0)):
		Hud.msg(L().t("Bugünkü avlu saatini kullandın."), Color(0.85, 0.75, 0.65), 4.0)
		return
	d["yard_day"] = int(d.get("day", 0))
	if Interiors.inst and Interiors.inst.inside == "prison_cell":
		Interiors.inst.abort()
	if not is_instance_valid(H().ext):
		H()._build()
	var pl = Game.player
	var c := _yard_c()
	pl.global_position = c
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	yard = {"t": YARD_T, "riot": false, "riot_t": 0.0, "warn": 0, "joined": false, "plan": false, "riot_at": randf_range(22.0, 40.0) if randf() < 0.25 else -1.0}
	_yard_spawn(c)
	Hud.banner(L().t("AVLU SAATİ"), L().t("Gardiyanlar ve köpekleri avluyu çeviriyor. Sınırın dışına adım atma."), Color(0.85, 0.75, 0.6))


static func _prisoner_look(fem: bool) -> Dictionary:
	var lk: Dictionary = ClanWorld.clan_look("", "genin", "kusa", fem, "adult").duplicate()
	lk["top"] = Color(0.55, 0.5, 0.42)
	lk["pants"] = Color(0.45, 0.41, 0.35)
	lk["band"] = null
	lk["whole"] = true
	return lk


static func _yard_spawn(c: Vector3) -> void:
	_yard_free()
	var scene = Game.player.get_tree().current_scene
	var real := npc_inmates("hozuki")
	for i in 7:
		var v := Villager.new()
		v.role = "walker"
		var q: Dictionary = real[i] if i < real.size() else {}
		v.display_override = String(q["name"]) if not q.is_empty() else L().t("Mahkûm")
		v.look_extra = _prisoner_look(randf() < 0.25 if q.is_empty() else bool(q.get("female", false)))
		v.lines_override = [L().t("Burada gün ışığı bile mühürlü gibi."), L().t("Köpeklere yaklaşma. Kokunu bir kez aldılar mı bırakmazlar."), L().t("Mui'nin damgası... derin altında hâlâ yanıyor.")]
		scene.add_child(v)
		var p0 := c + Vector3(randf_range(-12, 12), 0.0, randf_range(-8, 8))
		v.global_position = p0
		v.home = p0
		v.goal = p0
		v.set_meta("inmate", q.get("id", ""))
		v.set_meta("no_hunt", true)
		yard_nodes.append(v)
	# gardiyanlar avlu sınırında, her birinin yanında bir köpek (iki tanesinde)
	for k in 4:
		var a := TAU * (float(k) + 0.5) / 4.0
		var gp := c + Vector3(cos(a) * YARD_R * 0.8, 0.0, sin(a) * YARD_R * 0.6)
		var g := Villager.new()
		g.role = "keeper"   # yerinde durur, yaklaşana döner (nöbetçi rolü köy kapısı arıyordu)
		g.display_override = L().t("Hōzuki Gardiyanı")
		g.look_extra = _guard_look()
		g.lines_override = [L().t("Yürü. Durma."), L().t("Sınırı geçersen köpekler seni parçalar.")]
		scene.add_child(g)
		g.global_position = gp
		g.home = gp
		g.goal = gp
		g.set_meta("yard_guard", true)
		g.set_meta("no_hunt", true)   # kaçağı görünce av ninjasına dönüşüp silinmesin (köpeği de sahipsiz kalıyordu)
		yard_nodes.append(g)
		if k % 2 == 0:
			yard_nodes.append(_guard_dog(g, gp + Vector3(1.2, 0, 0.6), "neutral"))


## Gardiyan köpeği: ninken aktörü (sahibini izler, emirle saldırır), görünüşü iz süren ince, koyu tazı (Inuzuka köpek gövdesi)
static func _guard_dog(owner: Node3D, at: Vector3, team: String) -> Node3D:
	var dg := Ninken.new()
	dg.owner_f = owner
	owner.set_meta("summon_cmd", "bekle")
	Game.player.get_tree().current_scene.add_child(dg)
	dg.team = team
	dg.max_hp = 260.0
	dg.hp = 260.0
	dg.set_meta("hold_pos", at)
	dg.global_position = at
	for ch in dg.vis.get_children():
		ch.queue_free()
	dg.parts = InuzukaModels.dog(0.95, {"c": Color(0.16, 0.14, 0.13), "under": Color(0.52, 0.36, 0.22), "earc": Color(0.12, 0.1, 0.1), "ear": "prick", "snout": 0.27,
		"girth": 0.86, "head": 1.0, "fluff": 0.15, "tail": "plume", "muzzle": true, "neck_band": true, "eyes": "open"})
	dg.vis.add_child(dg.parts["root"])
	dg.set_meta("guard_dog", true)
	return dg


static func _yard_free() -> void:
	for n in yard_nodes:
		if is_instance_valid(n):
			if n is Villager:
				n.vanish()
			else:
				n.queue_free()
	yard_nodes = []


static func _yard_tick(dt: float) -> void:
	var pl = Game.player
	var c := _yard_c()
	if pl.has_method("apply_status"):
		pl.apply_status("sealed", 1.0)   # Ten no Rō avluda da: chakra yok
	yard["t"] = float(yard["t"]) - dt
	if not bool(yard["riot"]):
		# mahkûmlar avluda dolanır
		for n in yard_nodes:
			if is_instance_valid(n) and n is Villager and not n.has_meta("yard_guard") and n.global_position.distance_to(n.goal) < 1.0 and randf() < dt * 0.6:
				n.goal = c + Vector3(randf_range(-14, 14), 0.0, randf_range(-10, 10))
		# gerçek bir kaçak isyan fısıldar (oyuncunun kararı)
		if not bool(yard["plan"]) and float(yard["t"]) < YARD_T - 10.0:
			yard["plan"] = true
			var real := yard_nodes.filter(func(n): return is_instance_valid(n) and String(n.get_meta("inmate", "")) != "")
			if not real.is_empty() or randf() < 0.5:
				var who: String = String(real[0].display_override) if not real.is_empty() else L().t("Mahkûm")
				Hud.dialog(who, L().t("\"Nöbet değişiminde köpekleri ahıra götürüyorlar. O an hepimiz aynı anda saldırırsak kapı açık kalır. Bizimle misin?\""), [
					{"label": L().t("Katıl: isyanı başlatın"), "cb": func():
						yard["joined"] = true
						yard["riot_at"] = YARD_T - float(yard["t"]) + 6.0},
					{"label": L().t("Uzak dur (23. Kural)"), "cb": func(): pass}])
		var dist := Vector2(pl.global_position.x - c.x, pl.global_position.z - c.z).length()
		if dist > YARD_R:
			if int(yard["warn"]) == 0:
				yard["warn"] = 1
				Hud.msg(L().t("Gardiyan: \"Sınıra dön! Bir adım daha atarsan köpekleri salarım!\""), Color(1.0, 0.5, 0.4), 4.0)
			elif dist > YARD_R + 8.0:
				_yard_end(L().t("Avlu sınırını aştın; köpekler üstüne salındı."), true)
				return
		var elapsed := YARD_T - float(yard["t"])
		if float(yard["riot_at"]) > 0.0 and elapsed >= float(yard["riot_at"]):
			_riot_start()
			return
		if float(yard["t"]) <= 0.0:
			_yard_end(L().t("Avlu saati bitti. Gardiyanlar herkesi hücrelerine geri soktu."), false)
		return
	# isyan
	yard["riot_t"] = float(yard["riot_t"]) - dt
	var gate: Vector3 = H().gate_pos()
	var out := Vector2(pl.global_position.x - gate.x, pl.global_position.z - gate.z)
	if out.y > 6.0 and absf(out.x) < 10.0:   # kapıdan köprüye çıktı
		_riot_escape()
		return
	var guards_left := yard_nodes.filter(func(n): return is_instance_valid(n) and n is Enemy and String(n.get("team")) == "enemy" and not n.dead)
	if float(yard["riot_t"]) <= 0.0 or guards_left.is_empty() and float(yard["riot_t"]) < RIOT_T - 20.0:
		_yard_end(L().t("İsyan bastırıldı. Elebaşları disiplin hücresine atıldı."), bool(yard["joined"]))


static func _riot_start() -> void:
	var c := _yard_c()
	var scene = Game.player.get_tree().current_scene
	yard["riot"] = true
	yard["riot_t"] = RIOT_T
	D()["alarm_until"] = Game.now() + RIOT_T + 30.0
	Sfx.play("alarm", c, 1.0)
	Hud.banner(L().t("İSYAN"), L().t("Mahkûmlar gardiyanların üstüne çullandı! Kapı açık: köprüye koş — ya da kargaşadan uzak dur."), Color(1.0, 0.45, 0.3))
	var keep: Array = []
	for n in yard_nodes:
		if not is_instance_valid(n):
			continue
		if n is Ninken:
			n.team = "enemy"   # köpekler salındı
			if is_instance_valid(n.owner_f):
				n.owner_f.set_meta("summon_cmd", "saldir")
			keep.append(n)
			continue
		if not n is Villager:
			continue
		var guard: bool = n.has_meta("yard_guard")
		var pid := String(n.get_meta("inmate", ""))
		var a: Dictionary = Orgs._village_arch("kusa", keep.size(), "chunin") if guard else Enemy.archetype("rogue", keep.size())
		a["respawn"] = false
		a["name"] = String(n.display_override)
		LazyFx.g("Stats").npc_ninja(a, maxi(40, int(Game.profile.get("level", 30)) - (0 if guard else 10)), 1.0)
		if not guard:
			a["jutsu"] = []   # mühürlü: yalnız yumruk
			a["look"] = _prisoner_look(false)
		var e := Enemy.new()
		e.setup(a)
		scene.add_child(e)
		e.global_position = n.global_position + Vector3.UP * 0.3
		e.home = e.global_position
		e.team = "enemy" if guard else "player"
		e.set_meta("faction", "kusa" if guard else "rogue")
		e.state = "chase"
		if pid != "":
			e.set_meta("inmate", pid)
		# köpeklerin sahibi artık bu gardiyan
		for dg in yard_nodes:
			if is_instance_valid(dg) and dg is Ninken and dg.owner_f == n:
				dg.owner_f = e
				e.set_meta("summon_cmd", "saldir")
		n.vanish()
		keep.append(e)
	yard_nodes = keep
	# AI eşitliği: avludaki gerçek kaçaklar da kargaşada kaçmayı dener
	for q in npc_inmates("hozuki"):
		if randf() < 0.35:
			_npc_free(q, "Hōzuki-jō isyanında kapıdan kaçtı")


static func _riot_escape() -> void:
	var d := D()
	yard = {}
	d["in"] = false
	d["tenro"] = true   # damga hâlâ derinde: menzilden çıkınca yakar ve kırılır
	_place_evidence("hozuki")
	Hud.banner(L().t("KAÇTIN"), L().t("İsyanın kargaşasında kapıdan çıktın! Köprüden geç: Ten no Rō menzilden çıkınca kırılır. Gardiyanlar ve köpekler peşinde."), Color(0.6, 0.9, 0.6))
	for n in yard_nodes:   # kalan gardiyan ve köpekler peşinde (artık avlu düğümü değil, dünyanın düşmanı)
		if is_instance_valid(n) and n is Enemy and String(n.get("team")) == "enemy":
			n.target = Game.player
	yard_nodes = yard_nodes.filter(func(n): return is_instance_valid(n) and (n is Ninken or (n is Enemy and String(n.get("team")) == "enemy")))
	Orgs.add_infamy(80)


static func _yard_end(why: String, punish: bool) -> void:
	yard = {}
	_yard_free()
	Hud.msg(why, Color(0.9, 0.7, 0.55), 5.0)
	var out: Vector3 = H().shore_pos()
	Game.player.velocity = Vector3.ZERO
	if Interiors.inst:
		Interiors.inst.enter({"pos": out, "out": out, "room": "prison_cell", "kind": "enter", "vid": "kusa"})
	if punish:
		Game.player.get_tree().create_timer(1.2).timeout.connect(func(): _solitary(why))

