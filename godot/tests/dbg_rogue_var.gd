extends Node
## 2026-12-10: kaçak kıyafet çeşitliliği (rogue_set) — 400 kişide kaç farklı set
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	var O = LazyFx.g("Outfits")
	var clans := ["", "", "", "uchiha", "nara", "hyuga", "aburame", "senju", "yuki", "hozuki"]
	var vils := ["konoha", "suna", "kiri", "kumo", "iwa", "oto", "ame", "taki"]
	var els := ["katon", "suiton", "fuuton", "raiton", "doton"]
	var cnt := {}
	var hand := 0
	for i in 400:
		var sid: String = O.rogue_set(clans[i % clans.size()], vils[(i / 3) % vils.size()], [els[i % 5]], [], i % 3 == 0, "kacak%d" % i)
		cnt[sid] = int(cnt.get(sid, 0)) + 1
		if sid in O.ROGUE_HAND:
			hand += 1
	var top := cnt.keys()
	top.sort_custom(func(a, b): return cnt[a] > cnt[b])
	print("ROGUEVAR farkli=%d elle=%d/400 en_cok=%s" % [cnt.size(), hand, str(top.slice(0, 5).map(func(s): return "%s:%d" % [s, cnt[s]]))])
	get_tree().quit()
