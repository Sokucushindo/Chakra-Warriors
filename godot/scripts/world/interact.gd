extends Node
## Etkileşim noktaları kaydı (autoload "Interact"): [F] ile konuşma, dükkân, görev masası vb.

var items: Array = []
const DOOR_R := 5.0


func add(d: Dictionary) -> void:
	items.append(d)


func nearest(p: Vector3) -> Dictionary:
	var best = {}
	var bd = 1e9
	var back = {}   # "back": oyuncunun peşindeki yer seçimi (sığınak kurma): yakında başka hiçbir şey yoksa seçilir
	var dead_v = LazyFx.g("VillageFall").any_down()
	for it in items:
		var d: float = p.distance_to(it["pos"])
		if dead_v and d < 12.0 and String(it.get("room", "")) != "rogue_hideout" and LazyFx.g("VillageFall").dead_at(it["pos"]):
			continue   # yok edilmiş köy: dükkân, görev masası, kapı çalışmaz
		if it.has("home_of") and String(it["home_of"]) != Progress.home():
			continue   # başka köydeki boş ev: senin evin değil
		var rr: float = float(it["radius"])
		if String(it.get("kind", "")) == "enter":
			rr = maxf(rr, DOOR_R)   # kapı: yaklaşınca yazı çıksın (2-3 m'de ancak kapıya yapışınca çıkıyordu)
		if d < rr and it.get("back", false):
			back = it
			continue
		if d < rr and d < bd:
			bd = d
			best = it
	return best if not best.is_empty() else back


## Haritada gösterilecek önemli yerler: [ad, kısa harf, renk]
const LANDMARKS := {
	"weapon_shop": ["Silah Dükkânı", "S", Color(0.85, 0.85, 0.9)], "shop_weapons": ["Silah Dükkânı", "S", Color(0.85, 0.85, 0.9)],
	"pharmacy": ["Eczane", "E", Color(0.45, 0.95, 0.55)], "shop_items": ["Pazar / Eczane", "E", Color(0.45, 0.95, 0.55)],
	"tailor": ["Terzi", "T", Color(0.95, 0.6, 0.85)], "scrolls": ["Parşömenci", "P", Color(0.95, 0.8, 0.4)], "shop_scrolls": ["Parşömenci", "P", Color(0.95, 0.8, 0.4)], "bbq": ["Yakiniku", "Y", Color(1, 0.55, 0.3)], "ramen": ["Ramen", "R", Color(1, 0.75, 0.3)],
	"teahouse": ["Çay Evi", "Ç", Color(0.95, 0.7, 0.75)], "inn": ["Han", "H", Color(0.55, 0.75, 1)], "inn_sleep": ["Han", "H", Color(0.55, 0.75, 1)],
	"hospital": ["Hastane", "+", Color(1, 0.35, 0.35)], "graveyard": ["Mezarlık", "M", Color(0.75, 0.75, 0.85)], "hokage": ["Kage Kulesi / Görevler", "G", Color(1, 0.85, 0.2)], "kage": ["Kage Kulesi / Görevler", "G", Color(1, 0.85, 0.2)],
	"mission_board": ["Görev Masası", "G", Color(1, 0.85, 0.2)], "bounty_board": ["Aranıyor Panosu", "A", Color(1, 0.4, 0.3)],
	"academy": ["Akademi", "A", Color(0.6, 0.85, 1)], "training": ["Antrenman Alanı", "Ö", Color(0.7, 1, 0.6)],
	"trainer": ["Hoca", "Ö", Color(0.7, 1, 0.6)], "home_player": ["Evin", "⌂", Color(1, 1, 1)], "contract_keeper": ["Sözleşme Ustası", "Ç", Color(0.8, 0.6, 1)], "contract_hall": ["Sözleşme Ustası", "Ç", Color(0.8, 0.6, 1)],
	"chunin_exam": ["Chūnin Sınavı", "C", Color(1, 0.6, 0.2)], "shrine": ["Tapınak", "⛩", Color(1, 0.5, 0.4)],
	"invest_site": ["Köy yatırımı", "◆", Color(1, 0.82, 0.35)],
	"rogue_hideout": ["Sığınak", "⌂", Color(0.85, 0.45, 0.35)],
	"gamble": ["Kumarhane", "賭", Color(1.0, 0.78, 0.3)],
	"anbu": ["ANBU Karargâhı / Görevler", "暗", Color(0.75, 0.8, 0.9)],
	"aka_gate": ["Mühürlü kaya", "禁", Color(0.85, 0.15, 0.18)], "aka_tag": ["Mühür etiketi", "禁", Color(0.95, 0.55, 0.3)],
}
## Haritanın yan listesinde uzaklığa bakılmadan hep üstte gösterilen köy yerleri
const IMPORTANT := ["academy", "hokage", "kage", "mission_board", "hospital", "training", "trainer", "home_player", "chunin_exam", "contract_keeper", "contract_hall", "bounty_board", "inn", "inn_sleep", "gamble", "anbu"]
## İngilizce oyunda harfler İngilizce adlardan (Ç / Ö gibi Türkçe harfler kalıyordu: Tea House "Ç", Training "Ö")
const GLYPH_EN := {"weapon_shop": "W", "shop_weapons": "W", "pharmacy": "M", "shop_items": "M", "tailor": "O", "scrolls": "S",
	"shop_scrolls": "S", "bbq": "Y", "ramen": "R", "teahouse": "T", "inn": "I", "inn_sleep": "I", "graveyard": "C",
	"hokage": "Q", "kage": "Q", "mission_board": "Q", "bounty_board": "B", "academy": "A", "training": "D", "trainer": "D",
	"contract_keeper": "K", "contract_hall": "K", "chunin_exam": "E"}


static func glyph(key: String) -> String:
	if LazyFx.g("Lang").is_en() and GLYPH_EN.has(key):
		return GLYPH_EN[key]
	return LANDMARKS[key][1]


## Yakındaki önemli yerler: [{pos, name, glyph, col}] (kapı + etkileşim noktaları, iç mekânlar hariç, aynı yerdekiler birleşik)
func landmarks(center: Vector3, radius: float) -> Array:
	var out = []
	for it in items:
		if it.get("interior", false) or (it.has("home_of") and String(it["home_of"]) != Progress.home()):
			continue
		var key = String(it.get("room", "")) if it.get("kind", "") == "enter" else String(it.get("kind", ""))
		if key == "secret_hq" and String(it.get("alias", "")) == "anbu":   # ANBU olunca karargâh (görev yeri) haritada / listede (Discord 23shot)
			if int(Game.profile.get("rank", 0)) < 4 or String(it.get("vid", "")) != Progress.home():
				continue
			key = "anbu"
		if not LANDMARKS.has(key):
			continue
		var p: Vector3 = it["pos"]
		if Vector2(p.x - center.x, p.z - center.z).length() > radius:
			continue
		var dup = false
		for o in out:
			if o["glyph"] == glyph(key) and o["pos"].distance_to(p) < 25.0:
				dup = true
				break
		if not dup:
			var lname: String = LANDMARKS[key][0]
			if key == "kage" and Progress.minor_leader(String(it.get("vid", "konoha"))):
				lname = "Köy Meclisi / Görevler"   # küçük köy: Kage yok, Osa'nın meclisi
			out.append({"pos": p, "name": lname, "glyph": glyph(key), "col": LANDMARKS[key][2], "important": key in IMPORTANT})
	return out
