extends RefCounted
## Yol tarzı — Sekiz Kapı (Gōken, Rock Lee / Might Guy). YAKIN, SAF TAİJUTSU: kombo içinde jutsu / efekt / atış YOK
## (Asakujaku, Hirudora kendi jutsularıdır, kapılar açıkken ayrı tuşla). Ref: refs/goken/*.png (Narutopedia).
## Hareketler gövde mekaniği anahtarları (BodyMech): gerçek dövüş sanatı kayıtlarından ders + oyun temposu (kural anim-own-rules):
## 0 Gōken direkt (sol), 1 Konoha Senpū (geri dönerek yarım ay tekme), 2 Konoha Reppū (çöküp alçak süpürme: yere serer),
## 3 Konoha Shōfū (yukarı tekme: rakibi havaya kaldırır), 4 Konoha Daisenpū (aynı bacakla art arda tekme),
## 5 Konoha Gōriki Senpū (güçlü yüksek döner tekme: uçurur). Üretici: tools/anim/mkkapi.sh

const TemelBM = preload("res://scripts/combat/temel_bm.gd")
const NAMES := ["kapi_jab", "kapi_senpu", "kapi_reppu", "kapi_shofu", "kapi_daisenpu", "kapi_goriki"]
static var _ms := []


## Kombo dalları (oyuncu ve düşman aynı): up = Shōfū (çeneden havaya kaldırır), air = havada Gōken tekmeleri (el yapımı,
## tools/anim/kapi_air.py: ön tekme, sol döner, sağ döner, topuk çakma bitirişi), down = Reppū süpürmesi (yere serer)
static var _br := {}
static func branch_moves(br: String) -> Array:
	if _br.has(br):
		return _br[br]
	var spec := {
		"down": [["kapi_reppu", {"dmg": 5.5, "reach": 1.8, "lunge": 4.0, "knock": 2.0, "launch": 3.2, "down": true, "heavy": true}]],
	}
	var out := []
	for e in spec.get(br, []):
		var d := TemelBM.measured(String(e[0]))
		if d.is_empty():
			return []
		var o: Dictionary = d.duplicate()
		o.merge(e[1], true)
		out.append(o)
	_br[br] = out
	return out


static func steps() -> Array:
	if _ms.is_empty():
		for nm in NAMES:
			var d := TemelBM.measured(nm)
			if d.is_empty():
				push_error("Gōken adımı yok: " + nm)
				return []
			_ms.append(d)
	return _ms
