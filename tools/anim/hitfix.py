# Oyundaki gerçek iskeletten (tbm.gd JDUMP=1 FSTEP=0.02 çıktısı) vuruş anını düzeltir: vuran uzvun rakibe en çok yöneldiği an
# (öne uzanma - 0.6 x yana sapma en büyük), kayıttaki vuruş anının ±0.1 sn çevresinde. hit / eff_fw / eff_y adım dosyasına yazılır.
# Dönen tekmelerde kayıttaki "en yüksek / en uzak" kare oyundaki rakip yönüyle çakışmıyor (yana savrulurken sayılıyordu).
# python hitfix.py log ad1,ad2,...
import json, numpy as np, sys
BONES = ["LeftUpperLeg","RightUpperLeg","LeftLowerLeg","RightLowerLeg","LeftFoot","RightFoot","LeftToes","RightToes","LeftUpperArm","RightUpperArm","LeftLowerArm","RightLowerArm","LeftHand","RightHand","Neck","Head","Hips","UpperChest"]
BMAP = {"wriL": "LeftHand", "wriR": "RightHand", "ankL": "LeftFoot", "ankR": "RightFoot"}
names = sys.argv[2].split(",")
rows = {}
for line in open(sys.argv[1], encoding="utf-8", errors="ignore"):
	if line.startswith("JD "):
		p = line.split(); si = int(p[1]); t = float(p[2])
		pts = [np.array(list(map(float, q.split(",")))) for q in p[3].strip(";").split(";")]
		rows.setdefault(si, []).append((t, dict(zip(BONES, pts))))
for si, nm in enumerate(names):
	if si not in rows: continue
	fn = "D:/Naruto 3D Game/godot/data/anim/%s.json" % nm
	d = json.load(open(fn)); ks = d["keys"]; hit = d["hit"]; b = BMAP[d["eff"]]
	best = None
	for t, M in rows[si]:
		if abs(t - hit) > 0.1: continue
		# kök izi
		i = max(j for j in range(len(ks)) if ks[j]["t"] <= t) if ks[0]["t"] <= t else 0
		k0, k1 = ks[i], ks[min(i + 1, len(ks) - 1)]
		u = 0 if k1["t"] == k0["t"] else (t - k0["t"]) / (k1["t"] - k0["t"])
		rt = np.array(k0.get("rt", [0, 0, 0])) * (1 - u) + np.array(k1.get("rt", [0, 0, 0])) * u
		e = M[b]; fw = e[2] + rt[2]; sd = e[0] + rt[0]
		sc = fw - 0.6 * abs(sd)
		if best is None or sc > best[0]: best = (sc, t, fw, sd, e[1])
	if best is None: continue
	print("%-16s vurus %.2f -> %.2f  ileri %.2f yan %.2f y %.2f" % (nm, hit, best[1], best[2], best[3], best[4]))
	d["hit"] = round(best[1], 3); d["eff_fw"] = round(float(best[2]), 3); d["eff_y"] = round(float(best[4]), 3)
	if d.get("chain", 0) < d["hit"]: d["chain"] = round(d["hit"] + 0.02, 3)
	json.dump(d, open(fn, "w", encoding="utf-8"), ensure_ascii=False)
