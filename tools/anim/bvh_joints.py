# BVH (LaFAN1, cm, Y yukarı) -> c3d_joints.py ile AYNI eklem biçimi (<ad>_j.json): tokeys.py doğrudan okur
# python bvh_joints.py dosya.bvh cikti_adi [mirror=0|1] [f0] [f1]
import sys, json, numpy as np

NAMES = ["hipL", "hipR", "kneeL", "kneeR", "ankL", "ankR", "heelL", "heelR", "toeL", "toeR",
	"shoL", "shoR", "elbL", "elbR", "wriL", "wriR", "finL", "finR", "headF", "headB", "headL", "headR", "neck", "chest", "pelv", "pelvUp", "pelvFw", "thUp", "thFw"]


def nrm(v):
	return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def perp(v, ax):
	return v - ax * np.sum(v * ax, axis=-1, keepdims=True)


def rot(axis, deg):
	a = np.radians(deg)
	c, s = np.cos(a), np.sin(a)
	n = len(a)
	R = np.zeros((n, 3, 3))
	if axis == "X":
		R[:, 0, 0] = 1; R[:, 1, 1] = c; R[:, 1, 2] = -s; R[:, 2, 1] = s; R[:, 2, 2] = c
	elif axis == "Y":
		R[:, 1, 1] = 1; R[:, 0, 0] = c; R[:, 0, 2] = s; R[:, 2, 0] = -s; R[:, 2, 2] = c
	else:
		R[:, 2, 2] = 1; R[:, 0, 0] = c; R[:, 0, 1] = -s; R[:, 1, 0] = s; R[:, 1, 1] = c
	return R


def parse(path):
	lines = open(path).read().split("\n")
	joints = []   # (ad, ebeveyn, offset, kanallar)
	stack = []
	i = 0
	while not lines[i].strip().startswith("MOTION"):
		t = lines[i].split()
		if t and t[0] in ("ROOT", "JOINT"):
			joints.append([t[1], stack[-1] if stack else -1, None, []])
			cur = len(joints) - 1
		elif t and t[0] == "End":
			joints.append([joints[stack[-1]][0] + "_end", stack[-1], None, []])
			cur = len(joints) - 1
		elif t and t[0] == "{":
			stack.append(cur)
		elif t and t[0] == "}":
			stack.pop()
		elif t and t[0] == "OFFSET":
			joints[cur][2] = np.array(list(map(float, t[1:4])))
		elif t and t[0] == "CHANNELS":
			joints[cur][3] = t[2:]
		i += 1
	nf = int(lines[i + 1].split()[1])
	ft = float(lines[i + 2].split()[2])
	data = np.array([list(map(float, l.split())) for l in lines[i + 3:i + 3 + nf] if l.strip()])
	return joints, data, 1.0 / ft


def fk(joints, data):
	N = data.shape[0]
	G = {}
	Rg = {}
	col = 0
	for ji, (nm, par, off, ch) in enumerate(joints):
		R = np.tile(np.eye(3), (N, 1, 1))
		pos = np.tile(off, (N, 1))
		for c in ch:
			v = data[:, col]; col += 1
			if c.endswith("position"):
				pos[:, "XYZ".index(c[0])] = v
			else:
				R = R @ rot(c[0], v)
		if par < 0:
			Rg[ji] = R
			G[ji] = pos
		else:
			G[ji] = G[par] + np.einsum("nij,nj->ni", Rg[par], pos if not any(c.endswith("position") for c in ch) else pos)
			Rg[ji] = Rg[par] @ R
	return {joints[k][0]: G[k] / 100.0 for k in G}, {joints[k][0]: Rg[k] for k in Rg}


def main():
	src, name = sys.argv[1], sys.argv[2]
	mirror = len(sys.argv) > 3 and sys.argv[3] == "1"
	joints, data, fps = parse(src)
	f0 = int(sys.argv[4]) if len(sys.argv) > 4 else 0
	f1 = int(sys.argv[5]) if len(sys.argv) > 5 else data.shape[0]
	data = data[f0:f1]
	P, R = fk(joints, data)
	if mirror:
		for k in P:
			P[k] = P[k] * np.array([-1.0, 1.0, 1.0])
		sw = {}
		for k in list(P):
			if k.startswith("Left"): sw[k] = "Right" + k[4:]
			elif k.startswith("Right"): sw[k] = "Left" + k[5:]
		P = {sw.get(k, k): v for k, v in P.items()}
	g = lambda n: P[n]
	J = {}
	J["hipL"], J["hipR"] = g("LeftUpLeg"), g("RightUpLeg")
	J["pelv"] = (J["hipL"] + J["hipR"]) / 2
	lat = nrm(J["hipL"] - J["hipR"])
	up = nrm(perp(g("Spine1") - J["pelv"], lat))
	ant = np.cross(lat, up)   # x sol, y yukarı -> z ileri
	if np.mean(np.sum(ant * (g("LeftToe") + g("RightToe") - g("LeftFoot") - g("RightFoot")), axis=1)) < 0:
		ant = -ant
	J["pelvUp"] = J["pelv"] + up * 0.1
	J["pelvFw"] = J["pelv"] + ant * 0.1
	for s, S in (("L", "Left"), ("R", "Right")):
		J["knee" + s] = g(S + "Leg")
		ank = g(S + "Foot")
		toe = g(S + "Toe")
		J["ank" + s] = ank
		J["toe" + s] = toe
		fd = nrm(toe - ank)
		J["heel" + s] = ank - fd * 0.05 + np.array([0, -0.06, 0])
	top = g("Neck")
	bot = g("Spine1")
	tup = nrm(top - bot)
	tlat = nrm(perp(g("LeftArm") - g("RightArm"), tup))
	tfw = np.cross(tlat, tup)
	J["thUp"] = (top + bot) / 2 + tup * 0.1
	J["thFw"] = (top + bot) / 2 + tfw * 0.1
	J["neck"] = top
	J["chest"] = (top + bot) / 2
	for s, S in (("L", "Left"), ("R", "Right")):
		J["sho" + s] = g(S + "Arm")
		J["elb" + s] = g(S + "ForeArm")
		J["wri" + s] = g(S + "Hand")
		J["fin" + s] = g(S + "Hand") + nrm(g(S + "Hand") - g(S + "ForeArm")) * 0.09
	# baş: kafa ekleminden yukarı uç; ön yön göğüs önünden baş eksenine dik (yaw baş ekleminin dönüşünden)
	hd = g("Head")
	hup = nrm(g("Head_end") - hd) if "Head_end" in P else tup
	Rh = R["Head"]
	best = None
	for ax in range(3):
		for sg in (1.0, -1.0):
			v = Rh[:, :, ax] * sg * (np.array([-1.0, 1, 1]) if mirror else 1.0)
			sc = np.mean(np.sum(v * tfw, axis=1))
			if best is None or sc > best[0]:
				best = (sc, v)
	hfw = nrm(perp(best[1], hup))
	hlat = np.cross(hup, hfw)
	c = hd + hup * 0.08
	J["headF"] = c + hfw * 0.09
	J["headB"] = c - hfw * 0.09
	J["headL"] = c + hlat * 0.07
	J["headR"] = c - hlat * 0.07
	A = np.stack([J[n] for n in NAMES], axis=1)
	json.dump({"fps": fps, "names": NAMES, "J": A.round(5).tolist(), "src": src, "mirror": mirror}, open(name + "_j.json", "w"))
	print(name, "kare", A.shape[0], "fps", fps)


main()
