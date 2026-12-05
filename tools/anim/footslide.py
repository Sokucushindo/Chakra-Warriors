# tplay DBGF=1 çıktısından: saldırı sırasında yerde basan ayağın dünyadaki kayma hızı (kural: < 0.1 m/s)
import sys, numpy as np
from collections import defaultdict
TH = float(sys.argv[2]) if len(sys.argv) > 2 else 0.115
R = [l.split() for l in open(sys.argv[1], encoding="utf-8", errors="ignore") if l.startswith("FT ")]
t = np.array([float(r[1]) for r in R]); st = [int(r[2]) for r in R]; ac = [r[3] for r in R]
A = np.array([[float(x) for x in r[4:10]] for r in R])
sl = defaultdict(list)
for i in range(1, len(R)):
	dt = t[i] - t[i - 1]
	if dt <= 0 or ac[i] != "attack": continue
	for xi, yi, zi in ((0, 1, 2), (3, 4, 5)):
		if A[i, yi] < TH and A[i - 1, yi] < TH:
			sl[st[i]].append(np.hypot(A[i, xi] - A[i - 1, xi], A[i, zi] - A[i - 1, zi]) / dt)
for k in sorted(sl):
	v = np.array(sl[k]); print("adim %d: yerdeki ayak kayma ort %.2f m/s, en cok %.2f, >0.3 m/s kare %%%d" % (k, v.mean(), v.max(), 100 * np.mean(v > 0.3)))
