# coba.sh <adegan.py|ending.py> gambar:detik,detik ... : bingkai percobaan kecil, tiga Blender bersamaan, lalu satu lembar
cd "$(dirname "$0")/../../.."; B=$1; shift; D="$TEMP/coba_$B"; O=$(cygpath -w "$D"); mkdir -p "$D"; rm -f "$D"/*.jpg
printf '%s\n' "$@" | xargs -P 3 -I{} sh -c 'x="{}"; .tools/blender/blender.exe -b --factory-startup --offline-mode --python projects/kursi-turun-lengkap/film/'$B' -- ${x%%:*} "'"$O"'" 0.28 ${x##*:} > "'"$D"'/${x%%:*}.log" 2>&1; grep -E "Error|Traceback|line [0-9]+" "'"$D"'/${x%%:*}.log" | head -5'
python - "$O" <<'P'
import glob,os,sys
from PIL import Image,ImageDraw
f=sorted(glob.glob(sys.argv[1]+'/*.jpg')); n=8; w=288; h=512
o=Image.new('RGB',(n*w,-(-len(f)//n)*h)); d=ImageDraw.Draw(o)
for i,x in enumerate(f):
    if x.endswith('lembar.jpg'): continue
    o.paste(Image.open(x).resize((w,h)),((i%n)*w,(i//n)*h)); d.text(((i%n)*w+6,(i//n)*h+4),os.path.basename(x)[:-4],fill='yellow')
o.save(sys.argv[1]+'/lembar.jpg',quality=90); print(len(f),'bingkai')
P
