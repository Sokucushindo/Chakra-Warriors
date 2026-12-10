# Uchiha-ryū taijutsu (Sharingan ile okuyup karşılık: Itachi / Madara / Sasuke Shishi Rendan) — SAF TAİJUTSU, jutsu yok.
# Kaynak: refs/uchiha_tai (Narutopedia). Kayıt: ACCAD Male2 Martial Arts (aynalı; c3d_joints.py <c3d> <ad> 1)
#   bfr = E12 backfist right, cross = E4, side2 = G2 sidekick, rbr = G15 roundhouse body right, bk5 = G5 back kick, axe = G6 axe kick
# OYUN TEMPOSU: ad kaynak etki vurus_sn toplam_sn [fw]
cd "D:/Naruto 3D Game/_tmp/vp"
for x in "uchiha_uraken bfr wriL 0.10 0.28 feet" "uchiha_kaeshi cross wriR 0.12 0.34 feet" "uchiha_yoko side2 ankR 0.24 0.52 hit" "uchiha_chudan rbr ankL 0.22 0.50 hit" "uchiha_ushiro bk5 ankL 0.26 0.58 feet"; do set -- $x
  python tokeys.py $2 --out $1 --eff $3 --thit $4 --tlen $5 --fw $6 --bin 0.04 --bout 0.12 | grep -a temas | sed "s/^/$1 /"
done
python tokeys.py axe --out uchiha_shishi --eff ankL --f0 137 --f1 327 --hitf 229 --thit 0.30 --tlen 0.62 --bin 0.04 --bout 0.12 | grep -a temas | sed "s/^/uchiha_shishi /"
# SONRA: oyundaki gerçek uzanma — tbm ağır çekim + efffw.py (uchiha_*)
