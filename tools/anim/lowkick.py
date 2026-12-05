# Alçak süpürme kuralı (Konoha Reppū): döner tekme kaydını yere indirir — kalça çöker (destek dizi kendiliğinden bükülür),
# tekme bileği bilek boyuna iner, gövde öne eğilir. Zarf: vuruştan önce iner, vuruştan sonra toparlanırken kalkar.
import sys, json, math
nm, eff = sys.argv[1], sys.argv[2]
p = "../../godot/data/anim/%s.json" % nm
d = json.load(open(p))
th, L = d["hit"], d["len"]
kf = "rf" if eff == "ankR" else "lf"
def ss(a, b, t):
	u = min(1.0, max(0.0, (t - a) / max(1e-6, b - a))); return u * u * (3 - 2 * u)
for k in d["keys"]:
	t = k["t"]
	w = ss(0.0, th * 0.8, t) * (1.0 - ss(th + 0.08, L - 0.06, t))
	k["hip"][1] -= 0.36 * w
	k[kf][1] = k[kf][1] * (1.0 - 0.88 * w)
	# kaynak (capoeira armada) gövdeyi yana yatırıyor (-120°): çömelmiş süpürmede gövde dik kalır (Reppū ref: Lee çömelik, sırt dik)
	k["ln"] = k.get("ln", 0.0) * (1.0 - 0.8 * w) + 12.0 * w
	k["pr"] = k.get("pr", 0.0) * (1.0 - 0.75 * w)
	k["rl"] = k.get("rl", 0.0) * (1.0 - 0.5 * w)
d["eff_y"] = round(d.get("eff_y", 0.3) * 0.25, 3)
d["low"] = True
json.dump(d, open(p, "w"))
print(nm, "alcaltildi, etki y", d["eff_y"])
