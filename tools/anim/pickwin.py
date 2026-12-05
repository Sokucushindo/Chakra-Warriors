# Her kayıt için başlangıç/bitiş karesini seç: poz bekleme duruşuna en yakın + vücut yavaş. Tam kaydı çevirir (geçici), açıları ölçer.
import json, subprocess, sys, numpy as np
I = json.load(open("../../godot/data/anim/idle_bounce.json"))["keys"]
ref = {n: np.mean([k[n] for k in I]) for n in ("hy", "cy", "ln", "rl", "pp", "pr")}
def dist(k):
	d = 0.0
	for n, w in (("hy", 1.0), ("cy", 1.0), ("ln", 1.0), ("rl", 1.0)):
		a = k[n] - ref[n]
		if n in ("hy", "cy"): a = (a + 180) % 360 - 180
		d += w * abs(a)
	return d
for nm, eff in [a.split(":") for a in sys.argv[1:]]:
	subprocess.run(["python", "tokeys.py", nm, "--eff", eff, "--f0", "0", "--f1", "100000", "--step", "1", "--out", "_full", "--noroot"], capture_output=True)
	K = json.load(open("../../godot/data/anim/_full.json"))
	ks = K["keys"]; hit = int(round(K["hit"] * 120))
	ds = np.array([dist(k) for k in ks])
	pre = ds[:hit]; post = ds[hit:]
	b = int(np.argmin(pre[: max(1, hit - 20)]))
	e = hit + int(np.argmin(post))
	print("%-6s vurus %d  bas %d (fark %.0f)  son %d (fark %.0f)  | son bolge: %s" % (nm, hit, b, ds[b], e, ds[e], " ".join("%d:%.0f" % (i, ds[i]) for i in range(hit, len(ds), 15))))
