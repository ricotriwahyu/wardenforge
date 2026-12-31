"""Gabungkan dubbing ke video trailer: python gabung.py masuk.mp4 keluar.mp4
Tiap baris DIALOG dipotong dari berkas suaranya, disamakan kerasnya, lalu ditaruh di detik adegannya.
Musik hanya turun seperlunya selama ada yang bicara. Gambar disalin apa adanya."""
import os, subprocess, sys
import numpy as np

SR = 48000
SINI = os.path.dirname(os.path.abspath(__file__))
GESER = 0.09  # detik 0 naskah ada di detik 0,09 video
SELISIH = 11  # dB: suara harus sejauh ini di atas musik
TURUN_MAKS = 15  # dB

NARATOR = "highpass=f=70,acompressor=threshold=0.05:ratio=3:attack=5:release=120,apad=pad_dur=0.5,aecho=0.9:0.6:45|80:0.10|0.06"
HANTU = "highpass=f=110,acompressor=threshold=0.03:ratio=3:attack=5:release=120,apad=pad_dur=1.2,aecho=0.9:0.75:90|190|330:0.35|0.24|0.15"

# berkas, mulai, akhir di berkas; detik di trailer; dB RMS; letak kiri-kanan (-1..1); efek
DIALOG = [
    ("narator", 0.18, 2.82, 2.9, -22, 0, NARATOR),  # Sekolah ini sudah lama tutup
    ("narator", 3.42, 6.40, 8.5, -21, 0, NARATOR),  # Tapi tiap malam masih ada yang masuk kelas
    ("narator", 6.93, 9.75, 16.1, -20, 0, NARATOR),  # Semua kursi sudah dinaikkan
    ("narator", 10.08, 12.50, 25.0, -19, 0, NARATOR),  # Kursi yang turun sedang diduduki
    ("narator", 13.08, 14.58, 28.4, -19, 0, NARATOR),  # Namanya tidak ada di denah?
    ("narator", 15.08, 16.10, 30.3, -19, 0, NARATOR),  # Jangan disentuh
    ("hantu2", 0.08, 1.95, 33.2, -20, -0.5, HANTU),  # Itu kursiku
    ("narator", 16.63, 18.52, 36.9, -18, 0, NARATOR),  # Dia sudah melihatmu
    ("hantu2", 2.80, 3.90, 39.5, -18, 0.6, HANTU),  # tawa, lampu mati
    ("narator", 19.07, 20.65, 51.3, -20, 0, NARATOR),  # Kursi Turun
    ("hantu2", 4.50, 5.60, 53.2, -21, 0.4, HANTU),  # Duduk sini
]


def baca(berkas, *saring):
    perintah = ["ffmpeg", "-v", "error", "-i", berkas, "-vn", *saring, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]
    return np.frombuffer(subprocess.run(perintah, capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).copy()


def rms(x):
    return 10 * np.log10(np.mean(x**2) + 1e-12)


def rms_aktif(x):
    blok = x[: len(x) // 960 * 960].reshape(-1, 1920)
    daya = np.mean(blok**2, axis=1)
    return 10 * np.log10(np.mean(daya[daya > daya.max() * 0.01]) + 1e-12)


masuk, keluar = sys.argv[1:3]
musik = baca(masuk)
suara = np.zeros_like(musik)
turun = np.zeros(len(musik))
for berkas, a, b, detik, target, letak, efek in DIALOG:
    potong = f"atrim={a}:{b},asetpts=PTS-STARTPTS,afade=t=in:d=0.02,afade=t=out:st={b - a - 0.06}:d=0.06,{efek}"
    x = baca(os.path.join(SINI, berkas + ".mp3"), "-af", potong)
    bicara = int((b - a) * SR)
    x *= 10 ** ((target - rms_aktif(x[:bicara])) / 20)
    puncak = np.abs(x).max()
    if puncak > 0.6:
        x = np.tanh(x / 0.6) * 0.6
    x *= np.array([min(1, 1 - letak * 0.6), min(1, 1 + letak * 0.6)], np.float32)
    i = int((detik + GESER) * SR)
    x = x[: len(suara) - i]
    suara[i : i + len(x)] += x
    latar = rms(musik[i : i + bicara])
    db = -min(TURUN_MAKS, max(0, latar - (target - SELISIH)))
    turun[max(0, i - int(0.12 * SR)) : i + bicara] = db
    print(f"{detik:5.1f}-{detik + b - a:5.1f}  {berkas:8} latar {latar:6.1f} dB, musik turun {db:5.1f} dB")

lebar = int(0.2 * SR)
jumlah = np.cumsum(np.concatenate([[0], np.pad(turun, (lebar // 2, lebar - lebar // 2 - 1), "edge")]))
turun = (jumlah[lebar:] - jumlah[:-lebar]) / lebar
campur = (musik * (10 ** (turun / 20))[:, None] + suara).astype(np.float32)
subprocess.run(
    ["ffmpeg", "-v", "error", "-y", "-i", masuk, "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-map", "0:v", "-map", "1:a",
     "-c:v", "copy", "-af", "alimiter=limit=0.84:level=false", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", keluar],
    input=campur.tobytes(), check=True)
