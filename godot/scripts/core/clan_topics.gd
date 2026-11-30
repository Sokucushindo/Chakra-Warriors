extends RefCounted
## Klanların gündelik konuları (2026-11-30): 80+ konu tools/clan_topics_src.py → clan_topics_data.gd. ClanIssues bunları "konu"
## türüyle açar (sözcü makama gelir). Seçenekler Kage hazinesine bağlı: bedel hazineden düşer, "günlük" seçenekler köyün günlük
## gelirini kalıcı değiştirir (Kage.st clan_inc). Aynı konu bir klana iki yıl içinde tekrar gelmez.
const DATA := preload("res://scripts/core/clan_topics_data.gd")
const REPEAT := 900.0   # iki yıl (Aging saati)


static func CP():
	return LazyFx.g("ClanPolitics")


static func CF():
	return LazyFx.g("ClanFolk")


static func get_t(id: String) -> Dictionary:
	for x in DATA.TOPICS:
		if String(x["id"]) == id:
			return x
	return {}


static func _tags(vid: String, c: String) -> Array:
	var out := []
	var n: int = CF().count(vid, c)
	if n >= 120:
		out.append_array(["big", "rich"])
	if n <= 55:
		out.append("small")
	if n < 70:
		out.append("poor")
	if c in LazyFx.g("ClanIssues").DOJUTSU:
		out.append("dojutsu")
	if not LazyFx.g("WorldRelations").wars_of(vid).is_empty():
		out.append("war")
	return out


## Bu klana uyan, yakında konuşulmamış konular
static func eligible(vid: String, c: String) -> Array:
	var r: Dictionary = CP().rec(vid, c)
	var seen: Dictionary = r.get("topics", {})
	var tg := _tags(vid, c)
	var now := Aging.clock()
	var out := []
	for x in DATA.TOPICS:
		if not (x["clans"] as Array).is_empty() and not c in x["clans"]:
			continue
		if not (x["vil"] as Array).is_empty() and not vid in x["vil"]:
			continue
		var ok := true
		for g in x["tag"]:
			if not g in tg:
				ok = false
		if not ok:
			continue
		if now - float(seen.get(String(x["id"]), -1e9)) < REPEAT:
			continue
		out.append(x)
	return out


## Klana özgü konular öne çıkar (ağırlık 3)
static func pick(vid: String, c: String) -> String:
	var el := eligible(vid, c)
	if el.is_empty():
		return ""
	var pool := []
	for x in el:
		var w: int = 3 if not (x["clans"] as Array).is_empty() or not (x["tag"] as Array).is_empty() else 1
		for i in w:
			pool.append(x)
	var x: Dictionary = pool.pick_random()
	var r: Dictionary = CP().rec(vid, c)
	if not r.has("topics"):
		r["topics"] = {}
	r["topics"][String(x["id"])] = Aging.clock()
	return String(x["id"])


static func _fmt(s: String, c: String) -> String:
	var L = LazyFx.g("Lang")
	var t: String = L.t(s)
	return t % CP().cn(c) if "%s" in t else t


static func title(c: String, id: String) -> String:
	return LazyFx.g("Lang").t(String(get_t(id).get("title", "")))


static func text(c: String, id: String) -> String:
	return _fmt(String(get_t(id).get("text", "")), c)


static func options(id: String) -> Array:
	return (get_t(id).get("opts", []) as Array).map(func(o): return [String(o["key"]), String(o["label"])])


static func opt(id: String, key: String) -> Dictionary:
	for o in get_t(id).get("opts", []):
		if String(o["key"]) == key:
			return o
	return {}


## Kararın sonucu. Oyuncu Kage ise bedel hazineden; yetmezse karar verilemez ("" döner, dert açık kalır)
static func apply(vid: String, c: String, id: String, key: String, by_npc: bool) -> String:
	var o := opt(id, key)
	if o.is_empty():
		return ""
	var L = LazyFx.g("Lang")
	var player: bool = not by_npc and CP().player_kage_of(vid)
	if player:
		var k = Kage.st()
		if int(o["cost"]) > 0 and int(k["funds"]) < int(o["cost"]):
			Hud.msg(L.t("Hazine yetersiz: %d Ryō gerekiyor.") % int(o["cost"]), Color(1, 0.6, 0.5))
			return ""
		k["funds"] = int(k["funds"]) - int(o["cost"])
		k["clan_inc"] = int(k.get("clan_inc", 0)) + int(o["inc"])
	CP().change(vid, c, int(o["rel"]))
	if int(o["oth"]) != 0:
		for x in CP().clans_of(vid):
			if x != c:
				CP().change(vid, x, int(o["oth"]))
	if int(o["rep"]) != 0:
		Missions._rep(vid, int(o["rep"]))
	if player:
		LazyFx.g("ClanScene").on_decision(vid, c, id, key, int(o["rel"]))   # kararın dünyada karşılığı (sahne / yapı)
	return _fmt(String(o["out"]), c)


## Konsey oyu: kararın oy verene etkisi
static func stance(id: String, key: String, me: bool) -> int:
	var o := opt(id, key)
	if o.is_empty():
		return 0
	var v: int = int(o["rel"]) if me else int(o["oth"])
	return 1 if v > 0 else (-1 if v < 0 else 0)
