# Darbe tepkileri: LaFAN1 itilip sendeleme olayları (ayna dahil) -> hr_N.json + hit_react.json dizini
cd "D:/Naruto 3D Game/_tmp/vp"
python - <<'PY'
import json, subprocess, numpy as np
ev = json.load(open("pushev.json")) + json.load(open("pushev_m.json"))
idx = []
for k, (nm, i, ang, kay, top, bas) in enumerate(ev):
	out = "hr_%d" % k
	r = subprocess.run(["python", "tokeys.py", nm, "--eff", "pelv", "--fw", "pelv", "--fwoff", "71", "--stance", "--f0", str(i - 3), "--f1", str(i + 33),
		"--hitf", str(i), "--bin", "0.03", "--bout", "0.25", "--step", "1", "--thit", "0.05", "--tlen", "0.75", "--out", out], capture_output=True, text=True)
	if r.returncode:
		print(out, "HATA", r.stderr[-300:]); continue
	a = ((ang - 71) + 180) % 360 - 180; d = np.array([kay, 0, 0])
	K = json.load(open("D:/Naruto 3D Game/godot/data/anim/%s.json" % out))
	print(out, nm[-11:], i, "model yonu %4.0f kayma %.2f hy0 %.0f uzunluk %.2f" % (a, np.hypot(d[0], d[2]), K["keys"][0]["hy"], K["len"]))
	idx.append({"n": out, "ang": round(a, 1), "amt": round(float(np.hypot(d[0], d[2])), 3)})
json.dump(idx, open("D:/Naruto 3D Game/godot/data/anim/hit_react.json", "w"))
PY
