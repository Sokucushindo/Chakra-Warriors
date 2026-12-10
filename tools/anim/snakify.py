# Yılan gövdesi kuralı (Orochimaru, Jūnan Kaizō: esnek beden): ölçülmüş adımı alçak, kıvrılan bir gövdeye çevirir.
# Kalça sürekli alçak (duruşla aynı: -0.07), göğüs dönüşü / yana yatma / öne eğilme faz kaymalı S dalgası çizer
# (kalçadan göğse, göğüsten başa gecikmeli dalga), baş dalgayı ters izler (rakipte kalır). Uçlarda dalga sıfır (zincir temiz).
# python snakify.py ad [genlik=1.0]
import sys, json, math
nm = sys.argv[1]; A = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
p = "D:/Naruto 3D Game/godot/data/anim/%s.json" % nm
d = json.load(open(p))
L = d["len"]
for k in d["keys"]:
	t = k["t"]
	env = math.sin(math.pi * min(1.0, max(0.0, t / L)))
	ph = 2.0 * math.pi * 1.25 * t / L
	k["hip"][1] -= 0.07
	k["cy"] = k.get("cy", 0.0) + A * 12.0 * env * math.sin(ph)
	k["rl"] = k.get("rl", 0.0) + A * 9.0 * env * math.sin(ph - 0.9)
	k["ln"] = k.get("ln", 0.0) + A * 6.0 * env * math.sin(ph - 1.8) + 5.0 * env
	k["hdy"] = k.get("hdy", 0.0) - A * 8.0 * env * math.sin(ph)
	k["hdp"] = k.get("hdp", 0.0) - 4.0 * env
d["snake"] = True
json.dump(d, open(p, "w"))
print(nm, "yilan govdesi")
