extends RefCounted
## KADEMELİ FARK EDİLME + GİZLİLİK (2026-12-10, Discord önerisi: "NPC Detection & Alert Stages", "Outfit camouflage", "Lay Low",
## "Stealth Mastery", "back stab if undetected").
## Düşman ninja / haydut oyuncuyu anında görmez: içindeki fark etme değeri (0..1) görüş, ses, mesafe, ortam, hareket, chakra
## kullanımı ve kıyafete göre dolar, görüşten çıkınca boşalır.
##   0.00-0.25 habersiz: işine bakar
##   0.25-0.60 şüpheli: durur, sana döner, bakar ("?")
##   0.60-1.00 araştırıyor: yürüyerek üstüne gelir, seslenir ("Kimsin sen?"); yanına varırsa sorguya çeker
##   1.00      düşman: saldırır, yakındaki arkadaşlarını uyarır (takviye)
## Gerileme: görüşten çıkmak, Lay Low (eğilip sinmek), kıyafet (o tarafın kıyafeti), sorguda doğru cevap.
## Fark edilmeden arkasına sokulursan [F] sessiz suikast; çok güçlü hedef direnir (Combat.cap_one_shot), fark eder.
## Yalnız oyuncuyu algılamada geçerli; NPC'ler birbirini eskisi gibi görür. Canavarlar, savaş cephesi, düello kapsam dışı.

const SUSP := 0.25
const INVEST := 0.6
const ASK_R := 3.6          # araştıran bu mesafeye gelince sorguya çeker
const TD_R := 2.1           # sessiz suikast menzili (arkasından)
const SHOUT := ["Kimsin sen?", "Burada ne arıyorsun?", "Dur orada!", "Hey! Sen!", "Kim var orada?"]
const LOSE := ["Hm... rüzgâr mıydı?", "Bir şey yokmuş.", "Gözüm oynuyor herhalde."]

## PEŞİNE DÜŞENLER (2026-12-10 kullanıcı: "izimi kaybettirmişim götümün dibinde bitiyorlar", "daha ekibi dövmemişim diğer ekip
## geliyor"): av-ninjaları, ödül avcısı, hırslı rakip... senin gerçek yerini bilmez. Görüş dışından (160-220 m) gelir, seni son
## duyduğu bölgeye (gerçek yerinin 40-90 m yakını) yürür, orada arar; kademeli fark etmeyle görürse saldırır, bulamazsa çekilir.
## Biri sahnedeyken (arayan ya da seninle dövüşen) ve son peşe düşmeden PURSUIT_GAP sn geçmeden yenisi gelmez.
const PURSUIT_GAP := 480.0
const SEEK_GIVE_UP := 210.0
static var _last_pursuit := -1e9


static func mark_pursuit() -> void:
	_last_pursuit = Game.now()


static func pursuit_busy() -> bool:
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return true
	if Game.now() - _last_pursuit < PURSUIT_GAP:
		return true
	var pp: Vector3 = pl.global_position
	for f in Game.get_tree().get_nodes_in_group("fighters"):
		if not f is Enemy or not is_instance_valid(f) or f.is_dead():
			continue
		if f.has_meta("seeker"):
			return true
		if f.target == pl and f.global_position.distance_to(pp) < 250.0:
			return true
	return false


## Ekibi uzağa koyar ve aramaya gönderir (from_dir: geldikleri yön, örn. köyleri; boşsa rastgele)
## d0..d1: doğuş uzaklığı; leave: bulamazsa çekilip gider (köy baskınındaki savunan köyünde kalır, yalnız aramayı bırakır)
static func seek(es: Array, from_dir := Vector3.ZERO, d0 := 160.0, d1 := 220.0, leave := true) -> void:
	var pl = Game.player
	if pl == null or es.is_empty():
		return
	if leave:
		_last_pursuit = Game.now()
	var pp: Vector3 = pl.global_position
	var ga := randf() * TAU
	var guess: Vector3 = pp + Vector3(cos(ga), 0, sin(ga)) * randf_range(40.0, 90.0)
	var dir := from_dir
	dir.y = 0.0
	if dir.length() < 0.01:
		var a := randf() * TAU
		dir = Vector3(cos(a), 0, sin(a))
	var start: Vector3 = Missions.open_ground(pp + dir.normalized() * randf_range(d0, d1), 25.0)
	for i in es.size():
		var e = es[i]
		if not is_instance_valid(e):
			continue
		var q: Vector3 = Missions.open_ground(start + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 4.0, 8.0)
		e.global_position = q
		e.target = null
		e.state = "idle"
		e.home = guess + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
		e.wander_to = e.home
		e.set_meta("seeker", true)
	_seek_watch(es, guess, leave)


static func _seek_watch(es: Array, guess: Vector3, leave := true) -> void:
	var t0 := Game.now()
	while true:
		await Game.get_tree().create_timer(2.0).timeout
		var alive := es.filter(func(e): return is_instance_valid(e) and not e.is_dead())
		if alive.is_empty():
			return
		if alive.any(func(e): return e.target != null):
			# biri seni gördü: ekip birbirini uyarır, arama biter
			for e in alive:
				e.remove_meta("seeker")
				if e.target == null and Game.player != null:
					e.target = Game.player
			return
		for e in alive:   # arama: bölgede dolaşır
			if randf() < 0.25:
				e.home = guess + Vector3(randf_range(-55, 55), 0, randf_range(-55, 55))
		if Game.now() - t0 > SEEK_GIVE_UP:
			if not leave:
				for e in alive:
					e.remove_meta("seeker")   # köyünde kalır, aramayı bırakır (görürse yine saldırır)
				return
			for e in alive:
				e.queue_free()
			Hud.msg(LazyFx.g("Lang").t("Seni arayanlar izini kaybetti ve çekildi."), Color(0.7, 0.9, 1.0), 5.0)
			return


static var td_target: Node = null   # [F] suikast edilebilecek düşman (her karede Player'dan güncellenir)
static var _td_shown: Node = null


## Bu düşman oyuncuyu kademeli mi fark eder
static func applies(e: Node) -> bool:
	if e.arch.has("beast") or float(e.arch.get("size", 1.0)) >= 2.0:
		return false
	if e.has_meta("teammate") or e.has_meta("war_side") or e.has_meta("no_stealth") or e.has_meta("raid"):
		return false
	if not e.hit_times.is_empty():
		return false   # vurulduysa zaten biliyor
	if Combat.friendly_bout(e):
		return false
	return true


## Oyuncunun kıyafetinin karıştığı taraf ("" = hiçbiri): set köyü, ANBU takımının köyü, Akatsuki pelerini
static func disguise() -> String:
	var gs: Dictionary = Gear.equipped(Game.profile, "set")
	if gs.is_empty():
		return ""
	var sid = String(gs.get("id", ""))
	if sid == "set_akatsuki":
		return "akatsuki"
	if Gear.ANBU_VID.has(sid):
		return String(Gear.ANBU_VID[sid])
	if sid in ["set_anbu", "set_ne", "set_anbu_kaptan", "set_anbu_konoha"]:
		return "konoha"
	return String(Gear.item(sid).get("village", ""))


static func _faction(e: Node) -> String:
	return String(e.get_meta("faction", ""))


## Kıyafet çarpanı: o tarafın kıyafetiyle karışırsın; aranan suçluysan işe yaramaz. Haydut / kaçak kampında köy üniforması dikkat çeker.
static func outfit_mult(e: Node) -> float:
	var fa = _faction(e)
	var dg = disguise()
	if dg != "" and dg == fa:
		if fa == String(Game.profile.get("village", "")) and LazyFx.g("Crime").heat() > 0:
			return 1.0   # kendi köyünde aranıyorsun: yüzünü tanıyorlar
		return 0.3
	if fa in ["rogue", "bandit"] and dg in Combat.LAW:
		return 1.3
	return 1.0


static func g_mastery() -> float:
	return Mastery.get_v(Game.profile, "gizlilik")


## Lay Low açıkken fark edilme çarpanı: ustalıkla daha da küçülür (0.38 -> ~0.18)
static func low_mult() -> float:
	var g = g_mastery()
	return 0.38 * (1.0 - 0.55 * g / (g + 60.0))


## Lay Low yürüyüş hızı (m/sn): ustalıkla hızlanır (2.6 -> ~5)
static func low_speed() -> float:
	var g = g_mastery()
	return 2.6 + 2.6 * g / (g + 60.0)


static func _sees(e: Node, pl: Node3D) -> bool:
	var from: Vector3 = e.global_position + Vector3.UP * 1.55
	var to: Vector3 = pl.global_position + Vector3.UP * 1.1
	var q = PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [e.get_rid(), pl.get_rid()]
	return (e.get_world_3d().direct_space_state.intersect_ray(q) as Dictionary).is_empty()


## Saniyede fark etme artışı (0 = algılayamıyor)
static func rate(e: Node, pl: Node3D, d: float, R: float) -> float:
	if d > R or Combat.hidden_from(e, pl):
		return 0.0
	var to: Vector3 = pl.global_position - e.global_position
	to.y = 0.0
	var front = (e.face_dir() as Vector3).dot(to.normalized()) > 0.34 if to.length() > 0.5 else true
	var hs = Vector2(pl.velocity.x, pl.velocity.z).length()
	var low = bool(pl.get("lay_low"))
	var loud = 1.0   # ses: durmak sessiz, koşmak / depar gürültülü
	if low:
		loud = 0.25
	elif hs > 12.0:
		loud = 1.8
	elif hs > 4.0:
		loud = 1.15
	elif hs < 0.5:
		loud = 0.55
	var see = front and d < R and _sees(e, pl)
	var df = clampf(1.0 - d / R, 0.0, 1.0)
	var r = 0.0
	if see:
		r = 0.1 + 1.9 * df * df   # 30 m: ~0.4/sn (şüphe ~1 sn, araştırma ~2.5 sn); dibinde ~2/sn
		if HomeLife.night():
			r *= 0.6
		r *= loud * 0.6 + 0.4
	elif d < 14.0:
		r = 0.5 * (1.0 - d / 14.0) * loud   # arkasından / duvar ardından: yalnız ses
		if low or hs < 0.5:
			r *= 0.2
	if r <= 0.0:
		return 0.0
	# chakra imzası: jutsu / şarj / mod açıkken parlar (algılayıcılar daha iyi sezer)
	var sensor = bool(e.arch.get("sensor", false)) or String(e.arch.get("clan", "")) in ["hyuga", "uchiha", "yamanaka", "aburame", "inuzuka", "uzumaki"]
	var glow = 1.0
	if pl.get("combat") and pl.combat.busy():
		glow = 2.2
	if Input.is_action_pressed("charge"):
		glow = maxf(glow, 2.6)
	if sensor:
		glow *= 1.35
		if low:
			glow *= 1.6   # algılayıcı chakrayı sezer: sinmek ona karşı yarı işe yarar
	r *= glow
	e.set_meta("aw_loud", loud > 1.2 or glow > 1.5)   # kaçıyor / chakra yakıyor: araştırma doğrudan saldırıya döner
	if low:
		r *= low_mult()
	r *= outfit_mult(e)
	r *= maxf(0.35, 1.0 - LazyFx.g("Stats").skill(Game.profile, "stealth"))
	return r


## Düşmanın düşünme adımı (0.25 sn): oyuncu algılaması. true = artık düşman (hedef alır)
static func tick(e: Node, pl: Node3D, d: float, R: float, dt: float) -> bool:
	var now = Game.now()
	if now < float(e.get_meta("aw_ignore", 0.0)):
		e.set_meta("aw", 0.0)
		return false
	var aw = float(e.get_meta("aw", 0.0))
	var r = rate(e, pl, d, R)
	var prev = aw
	if r > 0.0:
		aw += r * dt
		e.set_meta("aw_pos", pl.global_position)
	else:
		aw = minf(aw, 0.99) - dt * (0.09 if aw >= INVEST else 0.14)
	# araştıran yalnız görerek saldırmaz: yanına gelip sorgular (Discord önerisi). Kaçarsan, depar atarsan, chakra yakarsan saldırır.
	if aw >= 0.95 and prev < 1.0 and not bool(e.get_meta("aw_loud", false)) and now > float(e.get_meta("aw_asked", 0.0)):
		aw = 0.95
	aw = clampf(aw, 0.0, 1.0)
	e.set_meta("aw", aw)
	var head: Vector3 = e.global_position + Vector3.UP * (float(e.height) + 0.8)
	var st = _stage(aw)
	var pst = int(e.get_meta("aw_st", 0))
	if st != pst:
		e.set_meta("aw_st", st)
		if st == 1 and pst == 0:
			Combat.popup_text(head, "?", Color(0.95, 0.9, 0.45))
		elif st == 2 and pst < 2:
			Combat.popup_text(head, Lang.t(SHOUT[randi() % SHOUT.size()]), Color(1.0, 0.7, 0.35))
		elif st == 0 and pst >= 1:
			Combat.popup_text(head, Lang.t(LOSE[randi() % LOSE.size()]), Color(0.8, 0.85, 0.8))
			if bool(pl.get("lay_low")) or pst >= 2:
				Mastery.gain(Game.profile, "gizlilik", 0.35 if pst >= 2 else 0.2)   # fark edilmekten sıyrıldın
	if aw >= 1.0 and r > 0.0:   # algılayamıyorsa (gizlendi, görüşten çıktı) dolu değer de boşalır
		alarm(e, pl)
		return true
	# sorgu: araştıran yanına geldi, sen dövüşmüyorsun
	if st == 2 and d < ASK_R and not Game.ui_open and not (pl.combat and pl.combat.busy()) and now > float(e.get_meta("aw_asked", 0.0)):
		e.set_meta("aw_asked", now + 9999.0)
		interrogate(e, pl)
	return false


static func _stage(aw: float) -> int:
	if aw >= 1.0:
		return 3
	if aw >= INVEST:
		return 2
	if aw >= SUSP:
		return 1
	return 0


## Boşta dalının yerine: şüpheli durur ve bakar, araştıran son görülen yere yürür. false = normal devriye
static func idle_step(e: Node, dt: float) -> bool:
	var st = int(e.get_meta("aw_st", 0))
	if st <= 0 or st >= 3:
		return false
	var pos: Vector3 = e.get_meta("aw_pos", e.global_position)
	var v = pos - e.global_position
	v.y = 0.0
	if st == 1 or v.length() < 2.4 or e.get_meta("aw_talk", false):
		e.step_move(Vector3.ZERO, dt)
		if v.length() > 0.3:
			e.facing = lerp_angle(e.facing, atan2(-v.x, -v.z), minf(1.0, dt * 5.0))
			e.model.rotation.y = e.facing
		e.model.play("talk" if e.get_meta("aw_talk", false) else "idle", 0.25)
		return true
	e.step_move(v.normalized() * 3.2, dt)
	e.model.play("walk", 0.2)
	return true


## Fark edildin: düşman olur, 26 m içindeki aynı taraftan olanlar araştırmaya gelir
static func alarm(e: Node, pl: Node3D) -> void:
	e.set_meta("aw", 1.0)
	e.set_meta("aw_st", 3)
	e.remove_meta("aw_talk")
	var fa = _faction(e)
	for f in e.get_tree().get_nodes_in_group("fighters"):
		if f == e or not (f is Enemy) or f.is_dead() or _faction(f) != fa or f.target != null:
			continue
		if f.global_position.distance_to(e.global_position) < 26.0:
			f.set_meta("aw", maxf(float(f.get_meta("aw", 0.0)), 0.75))
			f.set_meta("aw_pos", pl.global_position)


## SORGU (görsel roman penceresi): kimlik, bahane, genjutsu ya da saldırı
static func interrogate(e: Node, pl: Node3D) -> void:
	e.set_meta("aw_talk", true)
	var g = g_mastery()
	var fa = _faction(e)
	var dg = disguise()
	var vname = WorldPeople.vname(fa) if fa in Combat.LAW else ""
	var claim = clampf(0.12 + (0.5 if dg != "" and dg == fa else 0.0) + g * 0.004 + LazyFx.g("Stats").skill(Game.profile, "stealth") * 0.5, 0.05, 0.95)
	var excuse = clampf(0.3 + g * 0.004, 0.05, 0.9)
	var gen = Mastery.get_v(Game.profile, "genjutsu")
	var genc = clampf(0.25 + gen * 0.006 - (float(e.level) - float(Mastery.power(Game.profile))) * 0.01, 0.05, 0.95)
	var opts = []
	opts.append({"label": (Lang.t("\"Ben de %s ninjasıyım, görevdeyim.\"") % Lang.t(vname)) if vname != "" else Lang.t("\"Sizdenim, görevdeyim.\""),
		"tip": Lang.t("İnandırma şansı %%%d (o tarafın kıyafeti ve gizlilik ustalığı artırır)") % int(claim * 100.0),
		"cb": func(): _answer(e, pl, claim, 70.0)})
	opts.append({"label": Lang.t("\"Yolumu kaybettim, hemen çıkıyorum.\""), "tip": Lang.t("İnandırma şansı %%%d; kabul ederse bir süre göz yumar") % int(excuse * 100.0),
		"cb": func(): _answer(e, pl, excuse, 30.0)})
	if gen >= 15.0:
		opts.append({"label": Lang.t("(Genjutsu) Gözlerine bak: \"Burada kimse yok.\""), "tip": Lang.t("Başarı şansı %%%d (genjutsu ustalığı; güçlü hedef direnir)") % int(genc * 100.0),
			"cb": func(): _answer(e, pl, genc, 120.0, true)})
	opts.append({"label": Lang.t("Saldır"), "tip": Lang.t("Sorgu biter, dövüş başlar"), "cb": func():
		e.remove_meta("aw_talk")
		e.set_meta("aw", 1.0)
		e.target = pl
		e.state = "chase"
		alarm(e, pl)})
	Hud.forced_speaker = e
	var who = String(e.display) if String(e.display) != "" else Lang.t("Nöbetçi")
	Hud.dialog(who, Lang.t("\"%s\" Yolunu kesip seni süzüyor.") % Lang.t(SHOUT[randi() % SHOUT.size()]), opts)
	if e.model:
		e.model.play("talk", 0.2)


static func _answer(e: Node, pl: Node3D, chance: float, ignore_s: float, genjutsu := false) -> void:
	if not is_instance_valid(e) or e.is_dead():
		return
	e.remove_meta("aw_talk")
	var head: Vector3 = e.global_position + Vector3.UP * (float(e.height) + 0.8)
	if randf() < chance:
		e.set_meta("aw", 0.0)
		e.set_meta("aw_st", 0)
		e.set_meta("aw_ignore", Game.now() + ignore_s)
		e.set_meta("aw_asked", Game.now() + ignore_s)
		Combat.popup_text(head, Lang.t("Gözlerinin önü bulanıyor...") if genjutsu else Lang.t("Peki. Geç."), Color(0.7, 0.95, 0.7))
		if e.model:
			e.model.play("yes", 0.2)
		Mastery.gain(Game.profile, "gizlilik", 0.5)
		if genjutsu:
			Mastery.gain(Game.profile, "genjutsu", 0.2)
	else:
		Combat.popup_text(head, Lang.t("Yalan söylüyorsun!"), Color(1.0, 0.35, 0.25))
		e.set_meta("aw", 1.0)
		e.target = pl
		e.state = "chase"
		alarm(e, pl)


## ------------------------------------------------------------ SESSİZ SUİKAST
## Fark etmemiş (araştırma aşamasına geçmemiş) düşmanın arkasındaysan [F]. Oyuncu kareliği (Player._physics_process).
static func scan(pl: Node3D) -> void:
	td_target = null
	if Game.ui_open or pl.is_dead() or not pl.grounded:
		return
	var best = TD_R
	for f in pl.get_tree().get_nodes_in_group("fighters"):
		if not (f is Enemy) or f.is_dead() or not Combat.hostile(f, pl) or not applies(f):
			continue
		if f.target == pl or float(f.get_meta("aw", 0.0)) >= INVEST:
			continue
		var to: Vector3 = pl.global_position - f.global_position
		to.y = 0.0
		var d = to.length()
		if d > best or absf(pl.global_position.y - f.global_position.y) > 1.2:
			continue
		if (f.face_dir() as Vector3).dot(to.normalized()) > -0.2:
			continue   # yüzü sana dönük: arkasında değilsin
		best = d
		td_target = f
	if td_target != null and td_target != _td_shown:
		_td_shown = td_target
		Combat.popup_text(td_target.global_position + Vector3.UP * 2.2, Lang.t("[F] Sessiz suikast"), Color(0.9, 0.9, 1.0))
	elif td_target == null:
		_td_shown = null


## Arkadan sessiz öldürme: kısa sokulma + kunai darbesi. Ustalık / dövüş dalı hasarı belirler; çok güçlü hedef direnir.
static func takedown(pl: Node3D, e: Node) -> void:
	if not is_instance_valid(e) or e.is_dead():
		return
	td_target = null
	var back: Vector3 = -(e.face_dir() as Vector3)
	var spot: Vector3 = e.global_position + back * 0.85
	spot.y = pl.global_position.y
	pl.global_position = spot
	pl.velocity = Vector3.ZERO
	var fw: Vector3 = e.global_position - spot
	pl.yaw = rad_to_deg(atan2(-fw.x, -fw.z))
	if pl.model:
		pl.model.rotation.y = atan2(-fw.x, -fw.z)
		pl.model.play("slash_c", 0.05, 1.25)
	pl.input_locked = maxf(float(pl.input_locked), 0.7)
	e.velocity = Vector3.ZERO
	e.apply_status("stun", 0.6)
	var fight = maxf(maxf(Mastery.get_v(Game.profile, "kenjutsu"), Mastery.get_v(Game.profile, "taijutsu")), Mastery.get_v(Game.profile, "ninjutsu"))
	var mx = float(e.max_hp)
	# usta suikastçi (gizlilik + dövüş dalı) tek darbede bitirir; acemi ağır yara açar
	var k = clampf(0.55 + g_mastery() * 0.01 + fight * 0.004, 0.55, 1.6)
	var dmg = mx * k
	var tree = pl.get_tree()
	await tree.create_timer(0.28).timeout
	if not is_instance_valid(e) or e.is_dead():
		return
	Sfx.play("slash", e.global_position, 1.1, 0.6)
	e.take_hit({"dmg": dmg, "attacker": pl, "kind": "melee", "execute": k >= 1.0, "dir": fw.normalized(), "silent": true})
	# suikast emrinin hedefi (ANBU: Sessiz Emir): fark etmeden arkasından yakalanan hedef o darbeyle ölür — güç farkı / direnç kuralı
	# darbeyi yarım bırakıp alarmı çaldırıyordu (oyuncu 2026-12-12: "gizli suikast öldürmüyor, nöbetçiyi tetikliyor")
	if is_instance_valid(e) and not e.is_dead() and e.has_meta("silent_kill"):
		e.hp = 0.0
		e.die({"dmg": mx, "attacker": pl, "kind": "melee", "dir": fw.normalized(), "silent": true})
	if is_instance_valid(e) and not e.is_dead():
		Combat.popup_text(e.global_position + Vector3.UP * 2.3, Lang.t("Sezdi!"), Color(1.0, 0.5, 0.3))
		e.set_meta("aw", 1.0)
		alarm(e, pl)
		Mastery.gain(Game.profile, "gizlilik", 0.3)
	else:
		Mastery.gain(Game.profile, "gizlilik", 1.0)
		Mastery.gain(Game.profile, "kenjutsu" if Mastery.get_v(Game.profile, "kenjutsu") >= Mastery.get_v(Game.profile, "taijutsu") else "taijutsu", 0.3)
