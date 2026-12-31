"""Sambung rekaman trailer: python susun.py lebar|tegak keluar.mp4
Rekamannya dari `UjiAdegan = "trailer:1..3"` (src/client/Trailer.luau), disimpan sebagai mentah/<bentuk>1..3.mp4."""
import os, subprocess, sys

SINI = os.path.dirname(os.path.abspath(__file__))
bentuk, keluar = sys.argv[1:3]
W, H = (1920, 1080) if bentuk == "lebar" else (1080, 1920)
# bagian, dari, sampai (detik di rekamannya); None = hitam dan sunyi: dunia menahan napas sebelum terkaman
POTONG = [(1, 0.5, 19.95), (2, 0.3, 18.05), (3, 0.3, 14.85), (None, 0, 0.7), (3, 15.83, 22.4)]

masukan, saring, urut = [], [], ""
for i in (1, 2, 3):
    masukan += ["-i", os.path.join(SINI, "mentah", f"{bentuk}{i}.mp4")]
# Rekaman Studio boleh lebih lebar dari 16:9; garis tipis di atas layar tegak ikut terpotong.
pas = f"crop=iw:ih*0.99:0:ih*0.01,scale={W}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={W}:{H},fps=30,setsar=1,format=yuv420p"
for n, (b, a, z) in enumerate(POTONG):
    if b is None:
        saring += [f"color=black:s={W}x{H}:r=30:d={z - a},setsar=1,format=yuv420p[v{n}]", f"anullsrc=r=48000:cl=stereo:d={z - a}[a{n}]"]
    else:
        saring += [f"[{b - 1}:v]trim={a}:{z},setpts=PTS-STARTPTS,{pas}[v{n}]",
                   f"[{b - 1}:a]atrim={a}:{z},asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo,afade=t=in:d=0.01,afade=t=out:st={z - a - 0.05}:d=0.05[a{n}]"]
    urut += f"[v{n}][a{n}]"
saring.append(f"{urut}concat=n={len(POTONG)}:v=1:a=1[v][a]")
subprocess.run(["ffmpeg", "-v", "error", "-y", *masukan, "-filter_complex", ";".join(saring), "-map", "[v]", "-map", "[a]", "-c:v", "libx264",
                "-preset", "veryfast", "-crf", "16", "-threads", "6", "-c:a", "aac", "-b:a", "256k", keluar], check=True)
