# Sekiz Kapı / Gōken (Lee-Gai) kombosu — OYUN TEMPOSU: ad kaynak etki f0 f1 vurus_karesi vurus_sn toplam_sn
cd "D:/Naruto 3D Game/_tmp/vp"
for x in "kapi_jab jab wriL 70 136 0 0.10 0.28" "kapi_senpu rsc20 ankL 41 170 113 0.26 0.55 hit" "kapi_reppu capo ankR 26 188 91 0.22 0.50" "kapi_shofu front ankL 40 150 90 0.18 0.42" "kapi_daisenpu dbl ankL 50 290 156 0.30 0.62" "kapi_goriki rhl10 ankR 30 175 104 0.26 0.60 hit"; do set -- $x
  H=""; [ "$6" != "0" ] && H="--hitf $6"; FW=""; [ "$9" = "hit" ] && FW="--fw hit"
  python tokeys.py $2 --out $1 --eff $3 --f0 $4 --f1 $5 $H --thit $7 --tlen $8 $FW --bin 0.04 --bout 0.12 | grep -a temas | sed "s/^/$1 /"
done
python lowkick.py kapi_reppu ankR   # Reppū: süpürme — kalça çöker, tekme bileği yere iner (kendi kuralım: kaynakta alçak süpürme yok)
# zincir: dönerek tekmede bacak ~0.42'de toparlanmış (kaynak saymıyor: dönüşün sonu) -> sıradaki vuruş oradan başlar
python -c "import json;p='../../godot/data/anim/kapi_senpu.json';d=json.load(open(p));d['chain']=0.42;json.dump(d,open(p,'w'))"
# SONRA: oyundaki gerçek uzanma — tbm ağır çekim + efffw.py (kapi_*)
