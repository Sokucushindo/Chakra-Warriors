# Yılan Yolu (Orochimaru, Sen'eijashu) taijutsusu — SAF TAİJUTSU, yılan / Kusanagi / jutsu YOK. Kanon (Narutopedia, refs/yilan_tai):
# Orochimaru taijutsuda usta, bedeni esneyip kıvrılır (Jūnan Kaizō); Anko'nun alçak, kıvrak yakın dövüşü.
# Kayıt: ACCAD Male2 (aynalı): bjl = E16 body jab left, bhr = E10 body hook right, cres13 = G13 crescent right,
#   rbl = G14 roundhouse body left, rsc19 = G19 reverse spin crescent left, capo = G7 capoeira (yüksek armada)
# Sonra snakify.py: alçak, S dalgası çizen gövde. OYUN TEMPOSU: ad kaynak etki vurus_sn toplam_sn fw [hitf]
cd "D:/Naruto 3D Game/_tmp/vp"
for x in "yilan_kiba bjl wriR 0.11 0.32 hit" "yilan_uwabami bhr wriL 0.13 0.36 feet" "yilan_mikazuki cres13 ankL 0.22 0.50 hit 113" "yilan_jagyaku rbl ankR 0.22 0.52 hit 82" "yilan_rasen rsc19 ankR 0.28 0.62 hit 122" "yilan_oja capo ankR 0.26 0.62 hit 91"; do set -- $x
  H=""; [ -n "$7" ] && H="--hitf $7"
  python tokeys.py $2 --out $1 $H --eff $3 --thit $4 --tlen $5 --fw $6 --bin 0.04 --bout 0.12 | grep -a "bolum\|temas" | tr '\n' ' ' | sed "s/^/$1 /"; echo
  python ../../tools/anim/snakify.py $1 >/dev/null
done
# SONRA: oyundaki gerçek uzanma — tbm ağır çekim + efffw.py (yilan_*)
