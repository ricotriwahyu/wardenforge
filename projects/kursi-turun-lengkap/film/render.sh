# [BERKAS=ending.py SKALA=0.75] render.sh <berapa sekaligus> gambar ... : bingkai penuh ke film/bingkai; aman dihentikan dan dilanjutkan
cd "$(dirname "$0")/../../.."; N=$1; shift; mkdir -p projects/kursi-turun-lengkap/film/bingkai "$TEMP/film_log"
O=$(cygpath -w "$PWD/projects/kursi-turun-lengkap/film/bingkai")
printf '%s\n' "$@" | xargs -P $N -I{} sh -c '.tools/blender/blender.exe -b --factory-startup --offline-mode --python projects/kursi-turun-lengkap/film/'"${BERKAS:-adegan.py}"' -- {} "'"$O"'" '"${SKALA:-1.0}"' > "$TEMP/film_log/{}.log" 2>&1; echo "{} $(ls projects/kursi-turun-lengkap/film/bingkai | grep -c "^{}_")"'
