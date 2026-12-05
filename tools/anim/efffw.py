# Oyundaki gerçek iskeletten: vuruş anında vuran uzvun kök başlangıcına göre öne / yukarı konumu -> adım dosyasına eff_fw / eff_y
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
	fn = "D:/Naruto 3D Game/godot/data/anim/%s.json" % nm
	d = json.load(open(fn))
	ks = d["keys"]; hit = d["hit"]
	t, M = min(rows[si], key=lambda r: abs(r[0] - hit))
	# kök izi o anda
	i = max(0, max(j for j in range(len(ks)) if ks[j]["t"] <= hit))
	k0, k1 = ks[i], ks[min(i + 1, len(ks) - 1)]
	u = 0 if k1["t"] == k0["t"] else (hit - k0["t"]) / (k1["t"] - k0["t"])
	rt = np.array(k0["rt"]) * (1 - u) + np.array(k1["rt"]) * u
	e = M[BMAP[d["eff"]]]
	fw = float(e[2] + rt[2]); y = float(e[1])
	print("%-6s t=%.2f eski %.2f -> oyun %.2f (yan %.2f) y %.2f" % (nm, t, d["eff_fw"], fw, e[0] + rt[0], y))
	d["eff_fw"] = round(fw, 3); d["eff_y"] = round(y, 3)
	s = json.dumps(d, ensure_ascii=False)
	open(fn, "w", encoding="utf-8").write(s)
