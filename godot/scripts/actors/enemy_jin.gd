class_name EnemyJin
extends RefCounted
## Düşman jinchūriki pelerini ve dönüşümü (oyuncu BeastCloak ile AYNI kurallar ve görsel — AI eşitliği):
## dövüşte canı azaldıkça Sürüm 1 (canavarın kuyruk sayısı kadar, en çok 4) -> Sürüm 2 -> tam Kuyruklu Canavar dönüşümü.
## Tam dönüşümde gerçek TailedBeast (jinchūriki'nin gücüne ölçekli) onun yerinde doğar; bastırılınca form dağılır,
## jinchūriki bitkin hâlde geri gelir (anime). Seviye eşikleri can oranıyla: 1:0.85 2:0.72 3:0.6 4:0.5 5:0.36 6:0.2

const STEP_HP := [1.0, 0.85, 0.72, 0.6, 0.5, 0.36, 0.2]


## Her AI düşünme adımında: can oranına göre hedef seviye; eksikse bir sonraki geçerli seviyeye çık
static func tick(e: Enemy) -> void:
	if not e.arch.has("beast") or e.dead or e.get_meta("jin_spent", false) or e.has_meta("jin_form"):
		return
	if Time.get_ticks_msec() < int(e.get_meta("jin_rest", 0)):
		return
	var bid = String(e.arch["beast"])
	# canavar gerçekten bu bedende mi? (2026-11-30 kullanıcı: "canavar pelerini vardı ama jinchūriki değildi"): canavarı
	# başkasına geçmiş ya da Akatsuki'nin söktüğü eski taşıyıcının kaydında işaret kalıyordu
	if not e.has_meta("jin_ok"):
		e.set_meta("jin_ok", real_host(e, bid))
	if not bool(e.get_meta("jin_ok")):
		e.arch.erase("beast")
		return
	var tails = BeastCloak.beast_tails(bid)
	var lvl = int(e.get_meta("jin_lvl", 0))
	var bm = e.get_meta("biju_mode") if e.has_meta("biju_mode") else null
	LazyFx.g("BijuModes").eyes_apply(e.model, LazyFx.g("BijuModes").eye_want(bid, lvl, int(bm[1]) if bm is Array else 0,
		e.buffs.has("kyubi_chakura"), e.buffs.has("barion") or (bm is Array and int(bm[1]) == 3)))   # canavar gözü (oyuncuyla aynı)
	var r = e.hp / maxf(1.0, e.max_hp)
	if e.has_meta("amb"):
		r -= 0.4   # güce takmış kişi canavarın gücüne erken sarılır (tam dönüşüm can %60'ta)
	var maxl = 2 if bid == "raiju" else 6
	if maxl == 6 and beast_live(bid):
		maxl = 5   # bu canavarın dev hâli dünyada zaten var (başka kopya / taşıyıcı): ikinci tam dönüşüm yok, Sürüm 2'de kalır
	# kusursuz jinchūriki (oyuncuyla aynı: BeastCloak.perfect): kontrollü taşıyıcıya canavar zor anda bir kez chakrasını verir
	# ve tam dönüşüme kademe atlamadan geçer
	var perf := controlled(e) and bid != "raiju" and e.target != null and is_instance_valid(e.target)
	var pw: int = int(e.get("level")) if e.get("level") != null else 100   # Güç: modların şartı oyuncuyla aynı (Modes.POWER_NEED)
	if perf and r < 0.3 and not e.has_meta("jin_aid"):
		e.set_meta("jin_aid", true)
		e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.2)
		Combat.popup_text(e.global_position + Vector3.UP * (e.height + 1.2), "%s chakrasını veriyor" % String(BeastModels.INFO.get(bid, {}).get("name", "")).split(" — ")[0], BeastModels.INFO.get(bid, BeastModels.INFO["kurama"])["chakra"])
	# kuyruklu chakra modu (oyuncuyla aynı BijuModes): Kurama dışı kontrollü taşıyıcı savaşın başında bir kez açar
	if perf and lvl == 0 and r < 0.9 and bid != "kurama" and pw >= int(LazyFx.g("Modes").POWER_NEED["biju_chakra"]) and LazyFx.g("BijuModes").ROMAJI.has(bid) and not e.has_meta("biju_mode_used"):
		LazyFx.g("BijuModes").npc_start(e, bid)
		return
	if e.has_meta("biju_mode") and r > 0.6:
		return   # mod açıkken pelerine geçmez; can %60'a inince tam dönüşüm
	if perf and lvl < 6 and maxl == 6 and r <= 0.6 and pw >= int(LazyFx.g("Modes").POWER_NEED["biju"]):
		if e.has_meta("biju_mode"):
			LazyFx.g("BijuModes").npc_end(e)
		set_level(e, 6)
		return
	if lvl >= maxl:
		return
	var nxt = BeastCloak.next_level(lvl, tails)
	if nxt > maxl:
		return
	# kontrollü taşıyıcı (Bee, Yugito...) pelerini can düşmeden, savaşta kendi isteğiyle kademe kademe açar;
	# kontrolsüz olanınki yalnız can düştükçe sızar (oyuncuyla aynı: BeastCloak._untamed_tick)
	if controlled(e) and e.target != null and is_instance_valid(e.target) and e.state != "idle":
		var now := Time.get_ticks_msec()
		if not e.has_meta("jin_open_ms"):
			e.set_meta("jin_open_ms", now + 2500)
		if now < int(e.get_meta("jin_open_ms")) or (nxt >= 6 and r > 0.6):
			return
		e.set_meta("jin_open_ms", now + 6000)
		set_level(e, nxt)
		return
	if r > float(STEP_HP[clampi(nxt, 0, 6)]):
		return
	set_level(e, nxt)


## Taşıyıcı canavarını tam kontrol ediyor mu (TailedBeasts host kaydı; oyuncunun güven eşiğiyle aynı fikir)
static func controlled(e: Enemy) -> bool:
	if not e.arch.has("beast"):
		return false
	var bid := String(e.arch["beast"])
	return TailedBeasts.host_controls(bid, TailedBeasts.host_of(bid))


static func set_level(e: Enemy, lvl: int) -> void:
	var bid = String(e.arch["beast"])
	var col: Color = BeastModels.INFO.get(bid, BeastModels.INFO["kurama"])["chakra"]
	if bid == "kurama" and lvl >= 5 and controlled(e):
		col = Color(1.0, 0.82, 0.28)   # oyuncuyla aynı: Kurama ile tam bağ = altın "Kurama Bağı" pelerini
	e.set_meta("jin_lvl", lvl)
	# oyuncuyla aynı güç artışı (BeastCloak.set_level)
	e.add_buff("beast", 9999.0, {"melee": 1.1 + lvl * 0.08, "speed": 1.05 + lvl * 0.04, "armor": maxf(0.6, 1.0 - lvl * 0.06), "jutsu": 1.05 + lvl * 0.06})
	if lvl > int(e.get_meta("jin_lvl_prev", 0)):   # oyuncuyla aynı açılış patlaması
		LazyFx.g("BeastFX").mode_erupt_hit(e, BeastCloak.ERUPT_R[clampi(lvl, 0, 6)], col)
	e.set_meta("jin_lvl_prev", lvl)
	Sfx.play("roar", e.global_position, 1.3 - lvl * 0.08, 0.7)
	Combat.popup_text(e.global_position + Vector3.UP * (e.height + 1.4), BeastCloak.level_name(lvl), col.lightened(0.3))
	if lvl == 6:
		_full_transform(e, bid)
		return
	var m = e.model
	if m == null or not is_instance_valid(m):
		return
	# canavara özgü pelerin (oyuncuyla ortak CloakLook): Kurama kabarcık + tilki, Matatabi mavi alev, Gyūki mürekkep + ahtapot kolları...
	var st: Dictionary = e.get_meta("jin_look", {})
	LazyFx.g("CloakLook").apply(m, st, bid, lvl, bid == "kurama" and lvl >= 5 and controlled(e))
	e.set_meta("jin_look", st)


## Canavar şu an bir bedende mühürlü ve o beden bu düşman mı (adı / dünya kaydı)
static func real_host(e: Enemy, bid: String) -> bool:
	var b: Dictionary = TailedBeasts.beasts().get(bid, {})
	if String(b.get("state", "")) != "host":
		return false
	var h: Dictionary = b.get("host", {})
	var wp := String(h.get("wp", ""))
	if wp != "" and e.has_meta("world_person"):
		return String(e.get_meta("world_person")) == wp
	var nm := String(h.get("name", ""))
	if nm == "":
		return true
	return nm in String(e.arch.get("name", "")) or nm in String(e.display_name)


static func clear_cloak(e: Enemy) -> void:
	for tl in e.get_meta("jin_tails", []):
		if is_instance_valid(tl[0]):
			tl[0].queue_free()
	e.set_meta("jin_tails", [])
	var cl = e.get_meta("jin_cloak", {})
	for k in ["mesh", "ears"]:
		if cl.has(k) and is_instance_valid(cl[k]):
			cl[k].queue_free()
	if cl.has("tail_root") and is_instance_valid(cl["tail_root"]) and cl["tail_root"].get_parent():
		cl["tail_root"].get_parent().queue_free()
	e.set_meta("jin_cloak", {})
	LazyFx.g("CloakLook").clear(e.get_meta("jin_look", {}))
	e.buffs.erase("beast")


## Bir canavar kimliğinin dünyada yaşayan dev hâli var mı (bir canavar = en çok bir dev beden)
static func beast_live(bid: String) -> bool:
	var ml = Engine.get_main_loop()
	if not ml is SceneTree:
		return false
	for n in (ml as SceneTree).get_nodes_in_group("tailed_beasts"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and String(n.get("id")) == bid and not bool(n.get("dead")):
			return true
	return false


## Tam dönüşüm: jinchūriki gizlenir, yerinde ona ölçekli gerçek kuyruklu canavar doğar
static func _full_transform(e: Enemy, bid: String) -> void:
	if beast_live(bid):   # güvenlik: aynı canavarın ikinci dev bedeni doğmaz
		e.set_meta("jin_lvl", 5)
		e.set_meta("jin_lvl_prev", 5)
		return
	clear_cloak(e)
	var b = TailedBeast.new()
	b.setup(bid)
	b.jin_host = e
	var info: Dictionary = BeastModels.INFO[bid]
	b.height = maxf(16.0, float(info["height"]) * 0.32)   # jinchūriki dönüşümü: vahşi canavardan küçük (oyuncu dönüşümü gibi)
	b.radius = b.height * 0.24
	b.max_hp = maxf(e.max_hp * 3.0, b.max_hp * 0.5)   # vahşi canavarın en az yarısı (taşıyıcının canının 3 katı kolay kesiliyordu)
	b.hp = b.max_hp
	b.power = e.power * 1.6
	b.display_name = "%s (%s)" % [String(info["name"]).split(" — ")[0], e.display_name]
	var p = e.global_position
	e.get_tree().current_scene.add_child(b)
	b.global_position = p
	b.home = p
	FX.smoke_puff(p + Vector3.UP * b.height * 0.4, b.height * 0.3, 40)
	if Game.world:
		Game.world.env.add_shake(1.0)
	Hud.banner("KUYRUKLU CANAVAR", "%s tam dönüşüme geçti!" % e.display_name, info["chakra"])
	e.set_meta("jin_form", b)
	e.visible = false
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.set_meta("jin_layer", e.collision_layer)
	e.collision_layer = 0
	e.remove_from_group("fighters")
	if controlled(e):
		# tam kontrol (Bee, Yugito...): canavar jinchūriki'nin tarafında kalır, onun düşmanlarına saldırır; savaş bitince ya da
		# canavar ağır yaralanınca jinchūriki'ye geri döner (2026-12-07 Discord: köyün jinchūriki'si hep kontrolü kaybediyordu)
		b.ally_owner = e
		b.ally_life = 9999.0
		b.team = e.team
		b.set_meta("faction", e.get_meta("faction", ""))
		b.aggro = true
		Hud.banner("KUYRUKLU CANAVAR", "%s canavarıyla tek beden oldu: tam kontrol!" % e.display_name, info["chakra"])
		return
	b._start_fight()
	if e.has_meta("amb"):
		WorldAmbition.beast_armor(b, e)   # Mangekyō / Rinnegan sahibinin canavarı Susanoo zırhı giyer


## Canavar bastırıldı: form dağılır, jinchūriki bitkin hâlde geri gelir (bir daha dönüşemez)
static func form_broken(b: TailedBeast, tired := true) -> void:
	var e = b.jin_host
	var p = b.global_position
	FX.smoke_puff(p + Vector3.UP * 3.0, 4.0, 30)
	Hud.boss_bar(null)
	b._end_fight()
	b.queue_free()
	if e == null or not is_instance_valid(e):
		return
	e.remove_meta("jin_form")
	e.set_meta("jin_lvl", 0)
	e.global_position = p
	e.visible = true
	e.process_mode = Node.PROCESS_MODE_INHERIT
	e.collision_layer = int(e.get_meta("jin_layer", 1))
	e.add_to_group("fighters")
	if not tired:   # tam kontrollü jinchūriki savaş bitince kendi isteğiyle insan hâline döner: bitkinlik yok
		e.set_meta("jin_rest", Time.get_ticks_msec() + 20000)   # hemen yeniden pelerine geçip döngüye girmesin
		Combat.popup_text(e.global_position + Vector3.UP * (e.height + 1.4), "Canavar formundan çıktı", Color(1, 0.85, 0.5))
		return
	e.set_meta("jin_spent", true)
	e.hp = e.max_hp * 0.15
	e.add_buff("jin_tukenme", 30.0, {"melee": 0.6, "speed": 0.7})
	Combat.popup_text(e.global_position + Vector3.UP * (e.height + 1.4), "Canavar formu dağıldı — bitkin!", Color(1, 0.85, 0.5))
	# 2026-12-16 Discord: "canavar 1 canda ışınlanıp kayboldu" — dev form dağılıp küçük jinchūriki dumanın içinde yere düşünce
	# oyuncu onu görmüyordu: ne olduğu açıkça yazsın
	var bn := String(LazyFx.g("BeastModels").INFO.get(String(b.id), {}).get("name", "Canavar")).get_slice(" — ", 0)
	Hud.banner("CANAVAR FORMU DAĞILDI", LazyFx.g("Lang").t("%s formu çöktü: jinchūriki %s bitkin hâlde önünde. Yen, sonra canavarı mühürleyebilirsin.") % [bn, String(e.get("display_name"))], Color(1, 0.75, 0.4))
	Hud.boss_bar(e)
