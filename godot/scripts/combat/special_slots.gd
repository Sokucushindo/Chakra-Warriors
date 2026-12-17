class_name SpecialSlots
extends RefCounted
## Göz (dōjutsu) ve kuyruklu canavar teknikleri jutsu slotlarına konabilir: Data.jutsu'ya sanal girdiler
## ("virtual": "eye:sag" / "eye:sol" / "bijuu:0..2"). Slottan basınca ilgili sistem tetiklenir; gerekli durum
## (gözler açık / pelerin seviyesi) yoksa atmaz ve sebebini söyler. Eskiden Z/X ve R/T/C tuşlarına bağlıydı.

const EYE_IDS := ["goz_sag", "goz_sol"]
const BIJUU_IDS := ["bijuu_t0", "bijuu_t1", "bijuu_t2", "bijuu_t3", "bijuu_t4", "bijuu_t5", "bijuu_t6", "bijuu_t7", "bijuu_t8", "bijuu_t9"]   # her canavar 10 teknik (2026-12-10)
const SUS_IDS := ["susanoo_t0", "susanoo_t1", "susanoo_t2"]
const MS_BIJUU_ID := "ms_bijuu_kuchiyose"
const KAMUI_ID := "kamui_kukan"
const KAMUI_OUT_ID := "kamui_hoshutsu"
const KAMUI_OUT_COST := 25.0
const KAMUI_OUT_CD := 10.0
const KS = preload("res://scripts/world/kamui_space.gd")


## Göz yuvası açıklaması: tekniğin kendi açıklaması (varsa) + kullanım notu; ikisi ayrı cümle, ayrı ayrı çevrilir
static func _eye_desc(pr: Dictionary, side: String, k: int) -> String:
	var use := Lang.t("%s gözünün tekniği. Gözler açıkken (V) slottan kullanılır.") % Lang.t(String(Eyes.KINDS.get(k, "Göz")))
	var real := Eyes.eye_skill_desc(pr, side, k)
	return use if real == "" else Lang.t(real) + " " + use


## Oyuncunun şu an sahip olduğu özel teknikleri Data.jutsu'ya yazar; artık sahip olmadıklarını siler. Kimlik listesi döner.
static func refresh(pr: Dictionary) -> Array:
	var out: Array = []
	for i in 2:
		var side = "sag" if i == 0 else "sol"
		var slot = "sag_goz" if i == 0 else "sol_goz"
		var g = Gear.equipped(pr, slot)
		var k = 0 if g.is_empty() else int(Gear.item(g["id"]).get("eye", {}).get("kind", 0))
		var id = EYE_IDS[i]
		if k > 0 and Eyes.SKILLS.has(k):
			var sk: Array = Eyes.SKILLS[k][i]
			Data.jutsu[id] = {"name": "%s (%s göz)" % [Eyes.eye_skill_label(pr, side, k), "sağ" if i == 0 else "sol"], "cost": int(sk[1]), "cd": float(sk[2]), "element": "",
				"category": "dojutsu", "canon_rank": "S" if k >= 4 else "A", "seals": [], "virtual": "eye:" + side,
				"desc": _eye_desc(pr, side, k)}
			out.append(id)
		else:
			Data.jutsu.erase(id)
	var bid = TailedBeasts.player_jinchuriki() if TailedBeasts else ""
	# Kurama kekkei genkai (kanon, anime: Yakumo): çizilen resim genjutsusu — ad yok, yetenek (yuva girişi olarak konabilir)
	if String(pr.get("clan", "")) == "kurama":
		Data.jutsu["kurama_e"] = {"name": "Kurama Kekkei Genkai (resim)", "cost": 40, "cd": 18.0, "element": "", "category": "genjutsu", "canon_rank": "A",
			"seals": [], "virtual": "clan:kurama", "desc": "Hedefin sahnesini çizersin (1.5 sn, savunmasız; vurulursan çizim bozulur). Tamamlanırsa hedef resmin içine çekilir: güçlü genjutsu ve gerçek hasar."}
		out.append("kurama_e")
	else:
		Data.jutsu.erase("kurama_e")
	var tl: Array = BijuuArts.techs(bid) if bid != "" else []
	for i in BIJUU_IDS.size():
		var id = BIJUU_IDS[i]
		if i < tl.size():
			var t: Dictionary = tl[i]
			Data.jutsu[id] = {"name": String(t["name"]), "cost": int(t.get("cost", 0)), "cd": float(t.get("cd", 6.0)), "element": "",
				"category": "bijuu", "canon_rank": "S", "seals": [], "virtual": "bijuu:%d" % i,
				"desc": "%s tekniği. Jinchūriki pelerini (%s) en az %s iken slottan kullanılır." % [String(BeastModels.INFO.get(bid, {}).get("name", bid)).split(" — ")[0], Keys.name("gates"), BeastCloak.level_name(BeastCloak.tech_need(i, BeastCloak.beast_tails(bid)))]}
			out.append(id)
		else:
			Data.jutsu.erase(id)
	if not TailedBeasts.ms_pool().is_empty():
		Data.jutsu[MS_BIJUU_ID] = {"name": "Bijū Kuchiyose (Mangekyō)", "cost": 120, "cd": 60.0, "element": "", "category": "dojutsu", "canon_rank": "S",
			"seals": [], "virtual": "msbijuu", "desc": "Sharingan'la boyun eğdirdiğin ya da mühür kabında tuttuğun kuyruklu canavarı 40 sn savaşa çağırır; gözleri Sharingan olur, emrine girer (Mangekyō açık olmalı). Hangisinin geleceğini Kuchiyose sekmesinden seçersin."}
		out.append(MS_BIJUU_ID)
	else:
		Data.jutsu.erase(MS_BIJUU_ID)
	# Kamui Kūkan (kanon: Obito / Kakashi Mangekyō'su kendi boyutuna girer, oradan bıraktığı yere döner)
	if KS.has_access(pr):
		Data.jutsu[KAMUI_ID] = {"name": "Kamui Kūkan", "cost": int(KS.SELF_COST), "cd": KS.SELF_CD, "element": "", "category": "dojutsu", "canon_rank": "S",
			"seals": [], "virtual": "kamui_space", "desc": "Kamui'nin bağlı olduğu boyuta kendini çekersin (Mangekyō açık olmalı): kaçmak ya da Kamui ile yuttuklarını görmek için. Boyuttayken yeniden kullanınca tam bıraktığın yere dönersin."}
		out.append(KAMUI_ID)
		Data.jutsu[KAMUI_OUT_ID] = {"name": "Kamui: Hōshutsu", "cost": int(KAMUI_OUT_COST), "cd": KAMUI_OUT_CD, "element": "", "category": "dojutsu", "canon_rank": "S",
			"seals": [], "virtual": "kamui_out", "desc": "Kamui boyutuna aldığını burgaçtan geri çıkarırsın (Mangekyō açık olmalı): önce yuttuğun saldırıyı (Kamui: içine çek ile) hedefine geri fırlatır, yoksa boyuttaki en eski tutsağı hedefinin yanına bırakır — çıkan, yanındaki ilk dövüşçüye saldırır."}
		out.append(KAMUI_OUT_ID)
	else:
		Data.jutsu.erase(KAMUI_ID)
		Data.jutsu.erase(KAMUI_OUT_ID)
	var mt = Susanoo.max_tier(pr)
	for i in 3:
		var id = SUS_IDS[i]
		var td: Array = Susanoo.TECHS[i]
		if mt >= int(td[3]):
			Data.jutsu[id] = {"name": String(td[0]), "cost": int(td[1]), "cd": float(td[2]), "element": "", "category": "dojutsu", "canon_rank": "S",
				"seals": [], "virtual": "susanoo:%d" % i, "desc": "Susanoo tekniği. Susanoo açıkken (V basılı) ve en az %s kademesinde slottan kullanılır." % Susanoo.TIER_NAMES[int(td[3])]}
			out.append(id)
		else:
			Data.jutsu.erase(id)
	# yeni açılan özel teknik (yeni göz tekniği, Kamui Kūkan, canavar tekniği) öğrenilen jutsu gibi ilk boş yuvaya kendiliğinden konur;
	# ad + kimlik bir kez görülür: oyuncu yuvadan çıkarırsa geri konmaz
	var seen: Array = pr.get("special_seen", [])
	var slots: Array = pr.get("slots", [])
	for id in out:
		var key = "%s|%s" % [id, String(Data.jutsu.get(id, {}).get("name", ""))]
		if key in seen:
			continue
		seen.append(key)
		if not id in slots:
			for i in slots.size():
				if slots[i] == "" or slots[i] == null:
					slots[i] = id
					break
	pr["special_seen"] = seen
	return out


## Sanal tekniğin kalan bekleme süresi (HUD slot göstergesi)
static func cooldown(p: Player, jid: String) -> float:
	var v = String(Data.jutsu.get(jid, {}).get("virtual", ""))
	var m = p.combat.modes if p and p.combat else null
	if m == null:
		return 0.0
	if v.begins_with("eye:") and m.eyes:
		return float(m.eyes.cd.get(v.substr(4), 0.0))
	if v == "kamui_space" or v == "kamui_out" or v == "msbijuu" or v == "clan:kurama":   # kendi bekleme süresini combat.cooldowns'a yazanlar
		return float(p.combat.cooldowns.get(jid, 0.0))
	if v.begins_with("susanoo:") and m.eyes and m.eyes.susanoo and is_instance_valid(m.eyes.susanoo_node):
		return float(m.eyes.susanoo_node.tech_cd[int(v.substr(8))])
	if v.begins_with("bijuu:") and m.cloak:
		var l = BijuuArts.techs(m.cloak.beast_id())
		var i = int(v.substr(6))
		if i < l.size():
			return float(m.cloak.tech_cd.get(l[i]["key"], 0.0))
	return 0.0


## Slottan sanal teknik kullan: true = ele alındı (normal jutsu akışı çalışmaz)
static func cast(p: Player, jid: String) -> bool:
	var j: Dictionary = Data.jutsu.get(jid, {})
	var v = String(j.get("virtual", ""))
	if v == "":
		return false
	var m = p.combat.modes if p.combat else null
	if m == null:
		return true
	if v == "msbijuu":
		# 2026-12-09 kullanıcı: "Bijū Kuchiyose'ye tekrar basınca gitmiyor". Sahada çağırdığın canavar varsa ikinci basış onu geri
		# gönderir (sırtındaysan önce inersin); Mangekyō açık olması gerekmez
		for bn in p.get_tree().get_nodes_in_group("fighters"):
			if bn is TailedBeast and bn.ally_owner == p and not bn.dead and bn.jin_host == null:
				var cl = m.cloak
				if cl != null and String(cl.ride_id) != "":
					cl.ride_end(true)
				bn.ally_life = 0.0
				Hud.msg(LazyFx.g("Lang").t("%s geri gönderildi.") % String(LazyFx.g("BeastModels").INFO.get(String(bn.id), {}).get("name", "")).split(" — ")[0], Color(0.95, 0.4, 0.4))
				return true
		var ey2: Eyes = m.eyes
		if ey2 == null or not ey2.active or not ey2.ms_on or not Progress.has_eye("mangekyo"):
			Hud.msg("Bijū Kuchiyose için Mangekyō'nu aç (V: Sharingan, tekrar V: Mangekyō).", Color(1, 0.4, 0.4))
			return true
		if float(p.combat.cooldowns.get(jid, 0.0)) > 0.0:
			Hud.msg("Canavar henüz dinlenmedi (%.0f sn)" % float(p.combat.cooldowns[jid]), Color(0.9, 0.8, 0.6))
			return true
		if p.chakra < 120.0:
			Hud.msg("Yeterli chakra yok (120).", Color(0.6, 0.7, 1))
			return true
		if TailedBeasts.summon_ms_beast(p):
			p.chakra -= 120.0
			p.combat.cooldowns[jid] = 60.0
		return true
	if v == "kamui_space":
		var ks = KS.node()
		if ks.player_in:
			ks.leave_player()   # çıkış serbest: bıraktığın yere
			return true
		var ek: Eyes = m.eyes
		if ek == null or not ek.active or not ek.ms_on:
			Hud.msg("Kamui Kūkan için Mangekyō'yu aç (V: Sharingan, tekrar V: Mangekyō).", Color(1, 0.4, 0.4))
			return true
		if ek.blind() >= 1.0 and not ek._ems():
			Hud.msg("Gözlerin kör: Mangekyō teknikleri kullanılamaz. Ebedi Mangekyō gerek.", Color(1, 0.45, 0.45))
			return true
		var why = KS._blocked()
		if why != "":
			Hud.msg(why, Color(0.8, 0.8, 0.8))
			return true
		if float(p.combat.cooldowns.get(jid, 0.0)) > 0.0:
			Hud.msg("Kamui Kūkan hazır değil (%.0f sn)" % float(p.combat.cooldowns[jid]), Color(0.9, 0.8, 0.6))
			return true
		if p.chakra < KS.SELF_COST:
			Hud.msg("Yeterli chakra yok (%d)." % int(KS.SELF_COST), Color(0.6, 0.7, 1))
			return true
		p.chakra -= KS.SELF_COST
		p.combat.cooldowns[jid] = KS.SELF_CD
		if not ek._ems():
			ek.add_blind(0.008)   # Mangekyō bedeli (göz tekniğiyle aynı)
		Combat.popup_text(p.global_position + Vector3.UP * 2.4, "Kamui Kūkan", Color(0.75, 0.6, 0.95))
		ks.enter_player("self")
		return true
	if v == "kamui_out":
		var eo: Eyes = m.eyes
		if eo == null or not eo.active or not eo.ms_on:
			Hud.msg("Kamui: Hōshutsu için Mangekyō'yu aç (V: Sharingan, tekrar V: Mangekyō).", Color(1, 0.4, 0.4))
			return true
		if eo.blind() >= 1.0 and not eo._ems():
			Hud.msg("Gözlerin kör: Mangekyō teknikleri kullanılamaz. Ebedi Mangekyō gerek.", Color(1, 0.45, 0.45))
			return true
		if float(p.combat.cooldowns.get(jid, 0.0)) > 0.0:
			Hud.msg("Kamui: Hōshutsu hazır değil (%.0f sn)" % float(p.combat.cooldowns[jid]), Color(0.9, 0.8, 0.6))
			return true
		if p.chakra < KAMUI_OUT_COST:
			Hud.msg("Yeterli chakra yok (%d)." % int(KAMUI_OUT_COST), Color(0.6, 0.7, 1))
			return true
		var tgt = p.combat.lock_target if p.combat.lock_target and is_instance_valid(p.combat.lock_target) and not p.combat.lock_target.is_dead() else Combat.nearest_enemy(p, 30.0, p.face_dir(), 0.0)
		if KS.player_inside():
			Hud.msg("Boyutun içindesin: Hōshutsu dışarıda kullanılır.", Color(0.8, 0.8, 0.8))
			return true
		if not KS.release_out(p, tgt):
			Hud.msg("Kamui boyutunda çıkarılacak bir şey yok.", Color(0.8, 0.8, 0.8))
			return true
		p.chakra -= KAMUI_OUT_COST
		p.combat.cooldowns[jid] = KAMUI_OUT_CD
		if not eo._ems():
			eo.add_blind(0.005)
		if p.combat:
			p.combat.action = ""
		return true
	if v.begins_with("eye:"):
		var ey: Eyes = m.eyes
		if ey == null or not ey.active:
			Hud.msg("%s için önce gözlerini aç (V)." % String(j["name"]).split(" (")[0], Color(1, 0.55, 0.5))
			return true
		if ey.has_ms() and not ey.ms_on:   # kanon: Mangekyō tekniği Mangekyō açılınca
			Hud.msg("%s için Mangekyō'yu aç (V'ye tekrar bas)." % String(j["name"]).split(" (")[0], Color(1, 0.4, 0.4))
			return true
		ey.use_skill(v.substr(4))
		return true
	if v == "clan:kurama":
		if float(p.combat.cooldowns.get(jid, 0.0)) > 0.0:
			Hud.msg("Resim henüz hazır değil (%.0f sn)" % float(p.combat.cooldowns[jid]), Color(0.9, 0.8, 0.6))
			return true
		if p.chakra < 40.0:
			Hud.msg("Yeterli chakra yok (40).", Color(0.6, 0.7, 1))
			return true
		# hedef bir kez seçilir; geçerli hedef yoksa bedel / bekleme düşmez (eskiden chakra gidip bekleme başlıyordu)
		var kt = p.combat._cast_target()
		if kt == null or not is_instance_valid(kt) or kt.is_dead() or p.global_position.distance_to(kt.global_position) > 26.0:
			Hud.msg("Resim genjutsusu: görebildiğin bir hedef seç (26 m).", Color(0.85, 0.6, 0.8))
			return true
		p.chakra -= 40.0
		p.combat.cooldowns[jid] = 18.0
		Jutsu.kurama_painting(p, kt)
		return true
	if v.begins_with("susanoo:"):
		var i = int(v.substr(8))
		var ey: Eyes = m.eyes
		var td: Array = Susanoo.TECHS[i]
		if ey == null or not ey.susanoo or not is_instance_valid(ey.susanoo_node):
			Hud.msg("%s için önce Susanoo'yu aç (V basılı)." % td[0], Color(0.75, 0.6, 1.0))
			return true
		var sn: Susanoo = ey.susanoo_node
		if sn.tier < int(td[3]):
			Hud.msg("%s için en az %s kademesi gerekli." % [td[0], Susanoo.TIER_NAMES[int(td[3])]], Color(0.75, 0.6, 1.0))
			return true
		if sn.tech_cd[i] > 0.0:
			Hud.msg("%s hazır değil (%.0f sn)" % [td[0], sn.tech_cd[i]], Color(0.9, 0.8, 0.6))
			return true
		if p.chakra < float(td[1]):
			Hud.msg("Yeterli chakra yok.", Color(0.6, 0.7, 1))
			return true
		p.chakra -= float(td[1])
		sn.tech_cd[i] = float(td[2])
		var lt = p.combat.lock_target
		var aim = lt.global_position if lt and is_instance_valid(lt) and not lt.is_dead() else p.aim_point()
		sn.tech(p, i, aim)
		Combat.popup_text(p.global_position + Vector3.UP * Susanoo.TIER_HEIGHT[sn.tier] * 0.9, td[0], sn.color())
		return true
	if v.begins_with("bijuu:"):
		var cl: BeastCloak = m.cloak
		var i = int(v.substr(6))
		if cl == null or cl.tech_level() <= 0:
			Hud.msg("%s için önce chakra pelerinini ya da canavarın chakra modunu aç (Tab > Modlar, [B])." % String(j["name"]), Color(1, 0.7, 0.4))
			return true
		cl._tech(i)
		return true
	return true
