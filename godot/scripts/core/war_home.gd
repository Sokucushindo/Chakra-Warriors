extends RefCounted
## Savaşın köydeki bedeli (2026-12-01, Kage derinleştirme madde 7; kullanıcı: "halk savaştan bunalsın, Kage yanlış kararlarla
## sorgulansın, kazanmanın da kaybetmenin de bedeli olsun"). Her büyük köy için (oyuncunun ya da NPC Kage'nin, AI eşitliği):
##  · Savaş yorgunluğu (0-100): savaşın her turunda ve verilen her ölüde artar, barışta yavaş söner.
##  · Ölen ninjanın klanı Kage'ye kırılır (ClanPolitics bağlılığı → mevcut darbe sistemi).
##  · Anne-babası ikisi de ölen çocuk yetim kalır (WorldKin çocukları); yetim bakımı hazineden gider.
##  · Yorgunluk 45+: Kage kulesinin önünde protesto (ClanScene), gelir düşer. 70+: aileler savaşta olmayan köylere göç eder.
##  · Yorgunluk 65+ ve savaş kaybediliyor: konsey güven oyu ister (oyuncu: barış iste / ikna et / istifa; NPC: düşer ya da barış ister).
const W_TURN := 3.0
const W_LONG := 2.0          # 4. turdan sonra her tur ek
const W_DEAD := 5.0          # verilen her ölü
const W_DECAY := 4.0         # barışta her tur
const PROTEST_AT := 45.0
const MIGRATE_AT := 70.0
const VOTE_AT := 65.0
const ORPHAN_COST := 150     # yetim başına günlük bakım (Ryō, Kage hazinesi)
const VOTE_GAP := 450.0      # iki güven oyu arası (Aging saati: 1 yıl)
const PROTEST_GAP := 300.0


static func L():
	return LazyFx.g("Lang")


static func CP():
	return LazyFx.g("ClanPolitics")


static func D() -> Dictionary:
	var d: Dictionary = WorldRelations.D()
	if not d.has("home"):
		d["home"] = {}
	return d["home"]


static func rec(v: String) -> Dictionary:
	var d := D()
	if not d.has(v):
		d[v] = {"weary": 0.0, "orphans": 0, "protest_t": -1e9, "vote_t": -1e9, "mig": 0}
	return d[v]


static func weary(v: String) -> float:
	return float(rec(v)["weary"])


static func orphans(v: String) -> int:
	return int(rec(v)["orphans"])


static func _add(v: String, n: float) -> void:
	var r := rec(v)
	r["weary"] = clampf(float(r["weary"]) + n, 0.0, 100.0)


## WorldRelations._war_turn: savaşan iki köyün halkı bir tur daha savaşa katlanır
static func war_turn(k: String, a: String, b: String, turns: int) -> void:
	for v in [a, b]:
		if not v in WorldRelations.GREAT:
			continue
		_add(v, W_TURN + (W_LONG if turns > 4 else 0.0))
		_effects(v, k)


## WorldRelations.turn: savaşta olmayan köyde yorgunluk söner
static func peace_turn() -> void:
	for v in WorldRelations.GREAT:
		if WorldRelations.wars_of(v).is_empty():
			_add(v, -W_DECAY)


## Savaşta ölen gerçek kişi (WorldRelations.battle / cephe): klanı kırılır, çocukları yetim kalabilir
static func on_war_dead(p: Dictionary, v: String) -> void:
	if not v in WorldRelations.GREAT:
		return
	_add(v, W_DEAD)
	var c := String(p.get("clan", ""))
	if c != "" and c in CP().clans_of(v):
		CP().change(v, c, -5)
		if CP().player_kage_of(v):
			Kage.add_log(L().t("%s klanı savaşta %s'yi kaybetti; Kage'ye kırgın.") % [CP().cn(c), String(p["name"])])
	var WK = LazyFx.g("WorldKin")
	for kid in WK.kids_of(p):
		var other := String(kid["mo"]) if String(kid["fa"]) == String(p["id"]) else String(kid["fa"])
		var op: Dictionary = WorldPeople.get_p(other)
		if (op.is_empty() or not WorldPeople.alive(op)) and not kid.get("orphan", false):
			kid["orphan"] = true
			rec(v)["orphans"] = orphans(v) + 1
			if CP().player_kage_of(v):
				Kage.add_log(L().t("%s'nin çocuğu savaşta yetim kaldı; köyün bakımına geçti.") % String(p["name"]))


## Kage.daily_income: savaşın hazineye yükü (yetim bakımı + protestoda düşen vergi)
static func income_mod(v: String, base: int) -> int:
	var m := -orphans(v) * ORPHAN_COST
	if weary(v) >= PROTEST_AT:
		m -= int(maxf(0.0, float(base)) * (0.15 if weary(v) < MIGRATE_AT else 0.3))   # esnaf kepenk kapatır, vergi gelmez
	return m


static func _effects(v: String, k: String) -> void:
	var r := rec(v)
	var w := weary(v)
	var now := Aging.clock()
	var vn := WorldPeople.vname(v)
	if w >= PROTEST_AT and now - float(r["protest_t"]) > PROTEST_GAP:
		r["protest_t"] = now
		if CP().player_kage_of(v):
			var cs: Array = CP().clans_of(v)
			cs.sort_custom(func(x, y): return int(CP().rec(v, x)["rel"]) < int(CP().rec(v, y)["rel"]))
			if not cs.is_empty():
				LazyFx.g("ClanScene").add(v, String(cs[0]), "protesto", "savas")
			Hud.banner(L().t("SAVAŞA KARŞI"), L().t("Halk Kage kulesinin önünde toplandı: \"Çocuklarımız cephede ölüyor!\" Dükkânlar kepenk kapattı, vergi azaldı."), Color(1.0, 0.6, 0.4))
			Kage.add_log(L().t("Savaş yorgunluğu: kulenin önünde protesto (yorgunluk %d).") % int(w))
		else:
			WorldRelations._news(L().t("%s'de halk savaşa karşı sokağa döküldü.") % vn, Color(1.0, 0.7, 0.5))
	if w >= MIGRATE_AT and randf() < 0.5:
		_migrate(v)
	if w >= VOTE_AT and _losing(k, v) and now - float(r["vote_t"]) > VOTE_GAP:
		r["vote_t"] = now
		if CP().player_kage_of(v):
			_player_vote(v, k)
		else:
			_npc_vote(v, k)


static func _losing(k: String, v: String) -> bool:
	var w: Dictionary = WorldRelations.D()["war"].get(k, {})
	var dead: Dictionary = w.get("dead", {})
	var o := WorldRelations.other(k, v)
	return int(dead.get(v, 0)) > int(dead.get(o, 0))


## Göç: savaşta olmayan bir büyük köye 1-2 genç aile gider (gerçek kişiler köy değiştirir)
static func _migrate(v: String) -> void:
	var safe: Array = WorldRelations.GREAT.filter(func(x): return x != v and WorldRelations.wars_of(x).is_empty() and not WorldRelations.at_war(v, x))
	if safe.is_empty():
		return
	var to: String = safe.pick_random()
	var ppl: Array = WorldPeople.all().values().filter(func(p): return String(p["village"]) == v and WorldPeople.alive(p) and not WorldPeople.is_rogue(p) and int(p["rank"]) <= 1 and String(p.get("kage", "")) == "" and not p.get("missing", false))
	ppl.shuffle()
	var n := 0
	for p in ppl.slice(0, randi_range(1, 2)):
		p["village"] = to
		WorldPeople.log_event(p, "Savaştan bunalıp ailesiyle %s'e göç etti" % WorldPeople.vname(to))
		n += 1
	if n == 0:
		return
	rec(v)["mig"] = int(rec(v)["mig"]) + n
	if CP().player_kage_of(v):
		Kage.add_log(L().t("Savaştan bunalan %d genç ninja ailesiyle %s'e göç etti.") % [n, WorldPeople.vname(to)])
		Hud.msg(L().t("Göç: %d genç ninja ailesiyle köyden ayrıldı (%s'e).") % [n, WorldPeople.vname(to)], Color(1.0, 0.7, 0.5), 6.0)
	else:
		WorldRelations._news(L().t("%s'den savaştan kaçan aileler %s'e sığındı.") % [WorldPeople.vname(v), WorldPeople.vname(to)], Color(0.9, 0.8, 0.6))


## NPC Kage: konsey güveni çekebilir (yerine yeni Kage) ya da barış istemeye zorlar
static func _npc_vote(v: String, k: String) -> void:
	var fall := 0.3 + (weary(v) - VOTE_AT) / 100.0
	if randf() < fall:
		Kage.succeed(v, "savaşı kötü yönettiği için konseyin güven oyunu kaybetti")
		WorldRelations._news(L().t("%s konseyi Kage'ye güvenini çekti: şapka el değiştirdi.") % WorldPeople.vname(v), Color(1.0, 0.65, 0.45))
		_add(v, -15.0)
	elif randf() < 0.45:
		WorldRelations._end_war(k, L().t("%s halkı ve konseyi barış istedi.") % WorldPeople.vname(v), v)
		_add(v, -20.0)


## Konsey oyu: bağlılığı eksi olan klanlar aleyhte, diğerleri lehte (klansız köyde yarı yarıya)
static func _tally(v: String) -> Array:
	var yes := 0
	var no := 0
	for c in CP().clans_of(v):
		if int(CP().rec(v, c)["rel"]) < 0:
			no += 1
		else:
			yes += 1
	if yes + no == 0:
		yes = 2
		no = 2
	return [yes, no]


static func _player_vote(v: String, k: String) -> void:
	var foe := WorldRelations.other(k, v)
	var w: Dictionary = WorldRelations.D()["war"].get(k, {})
	var dead: Dictionary = w.get("dead", {})
	var t := _tally(v)
	var who: String = L().t("Kıdemli Danışman")
	var txt: String = L().t("Kage-sama, konsey güven oyu istiyor. %s ile savaşta %d ninjamızı kaybettik (onlar %d). %d çocuk yetim kaldı, halk bıktı (yorgunluk %d). Klanlardan %d'i sizin yanınızda, %d'i karşınızda.") % [WorldPeople.vname(foe), int(dead.get(v, 0)), int(dead.get(foe, 0)), orphans(v), int(weary(v)), t[0], t[1]]
	var opts := [
		{"label": L().t("Barış iste (savaşı kaybetmiş sayılırız)"), "cb": func(): _peace(v, k)},
		{"label": L().t("Konseyi ikna et (oylamaya git)"), "cb": func(): _persuade(v, k)},
		{"label": L().t("İstifa et"), "cb": func(): _fall(v, "savaşın ağır bedeli yüzünden istifa etti", false)},
	]
	if Hud.dialog_open():
		rec(v)["vote_t"] = -1e9   # başka bir konuşma açık: güven oyu bir sonraki tura kalır (pencere ezilmesin)
		return
	Hud.banner(L().t("GÜVEN OYU"), L().t("Konsey Kage'yi sorguluyor."), Color(1.0, 0.55, 0.4))
	Hud.dialog(who, txt, opts)


static func _peace(v: String, k: String) -> void:
	WorldRelations._end_war(k, L().t("%s Kage'si konseyin baskısıyla barış istedi.") % WorldPeople.vname(v), v)
	_add(v, -20.0)
	for c in CP().clans_of(v):
		CP().change(v, c, 3)
	Kage.add_log(L().t("Konseyin baskısıyla barış istendi; halk rahatladı ama köy savaşı kaybetmiş sayıldı."))


static func _persuade(v: String, k: String) -> void:
	var t := _tally(v)
	var yes: int = t[0]
	var no: int = t[1]
	# ikna: ün ve konuşma; kararsız klanlardan (bağlılık -20..0) bazıları lehte döner
	var sway := clampf(0.2 + float(LazyFx.g("Renown").fame()) / 200.0, 0.1, 0.7)
	for c in CP().clans_of(v):
		var rl := int(CP().rec(v, c)["rel"])
		if rl < 0 and rl >= -20 and randf() < sway:
			yes += 1
			no -= 1
	var who: String = L().t("Kıdemli Danışman")
	if yes > no:
		_add(v, -10.0)
		Hud.banner(L().t("GÜVEN OYU KAZANILDI"), L().t("Lehte %d, aleyhte %d. Konsey savaşın sürmesine razı.") % [yes, no], Color(0.7, 1.0, 0.7))
		Kage.add_log(L().t("Güven oyu kazanıldı (%d - %d).") % [yes, no])
	else:
		Hud.dialog(who, L().t("Lehte %d, aleyhte %d. Konsey güvenini çekti, Kage-sama. Şapkayı bırakmanız isteniyor.") % [yes, no], [])
		_fall(v, "savaşı kötü yönettiği için konseyin güven oyunu kaybetti", true)


static func _fall(v: String, why: String, vote: bool) -> void:
	var title: String = Progress.kage_title(v)
	Game.profile["rank"] = 5
	LazyFx.g("Journal").add(("Konseyin güven oyunu kaybettim; %s makamından düştüm." if vote else "Savaşın ağır bedeli yüzünden %s makamından istifa ettim.") % title, "milestone")
	Kage.succeed(v, why)
	_add(v, -15.0)
