cd "D:/Naruto 3D Game/_tmp/vp"
python tokeys.py bounce --out idle_bounce --f0 583 --f1 681 --step 3 --noroot --loop --hitf 600 >/dev/null
# OYUN TEMPOSU: ad etki f0 f1 vurus_sn toplam_sn (kural anim-own-rules)
for x in "jab wriL 70 136 0.11 0.32" "cross wriR 62 250 0.13 0.36" "hook wriL 88 190 0.14 0.38" "rh8 ankR 0 200 0.24 0.55" "push ankL 0 193 0.25 0.55" "sbk ankR 22 240 0.30 0.62" "upper wriR 59 215 0.15 0.40" "bhook wriR 110 290 0.13 0.36"; do set -- $x; python tokeys.py $1 --eff $2 --f0 $3 --f1 $4 --thit $5 --tlen $6 --bin 0.04 --bout 0.12 | grep -a temas; done
python tokeys.py axe --eff ankL --f0 137 --f1 327 --hitf 229 --thit 0.28 --tlen 0.58 --bin 0.04 --bout 0.12 | grep -a temas
# SONRA: oyundaki gerçek uzanma — tbm ağır çekim döküm + efffw.py (bkz. anim-mocap-measure)
