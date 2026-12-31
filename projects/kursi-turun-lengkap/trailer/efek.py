"""Lapisan horor untuk trailer: python efek.py masuk.mp4 keluar.mp4 [skala]
Gambar: gangguan sinyal, wajah yang menyelip, guncangan, denyut merah, bintik film. Suara: dengung, bisikan terbalik,
tarikan napas ke belakang, dentuman, detak jantung. Semua bunyi dibuat di sini; jeritan diambil dari trailernya sendiri.
Detik di bawah memakai detik naskah. Kilatan sengaja jarang (di bawah tiga per detik) supaya aman untuk mata."""
import json, os, subprocess, sys
from collections import deque
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageEnhance, ImageOps

SINI = os.path.dirname(os.path.abspath(__file__))
FPS, SR, GESER = 30, 48000, 0.0
PENUH = 51.7  # sejak detik ini gambarnya memenuhi layar, tanpa pita hitam

GANGGUAN = [(3.35, 0.2, 0.4), (13.25, 0.25, 0.8), (19.3, 0.2, 0.6), (24.25, 0.2, 0.5), (28.3, 0.3, 1), (33.75, 0.25, 0.9),
            (37.1, 0.2, 0.7), (41.9, 0.2, 0.6), (44.35, 0.2, 0.8), (50.9, 0.3, 0.7), (53.95, 0.2, 0.8), (58.3, 0.12, 0.8), (58.68, 0.14, 1)]
# mulai, lama, pekat awal -> akhir, besar awal -> akhir
WAJAH = [(13.3, 0.1, 0.55, 0.55, 1.2, 1.25), (33.8, 0.12, 0.9, 0.9, 1.4, 1.5), (51.8, 0.62, 0.0, 0.35, 0.6, 0.8), (58.3, 0.5, 1, 1, 0.8, 1.7)]
GUNCANG = [(28.35, 0.5, 0.6), (38.7, 0.7, 0.6), (52.45, 0.9, 0.7), (58.3, 0.5, 1)]
DENTUM = [(3.45, 0.7), (13.3, 0.6), (28.35, 0.8), (33.83, 0.5), (38.7, 0.9), (44.37, 0.7), (52.45, 1), (54.02, 0.6), (58.3, 1)]
TARIKAN = [(13.3, 1.2, 0.3), (28.35, 1.6, 0.35), (33.83, 1.0, 0.3), (38.7, 0.9, 0.35), (58.3, 0.45, 0.4)]
JANTUNG = [(24.6, 28.3, 84, 0.4), (29.6, 33.7, 104, 0.45), (33.9, 37.1, 150, 0.5), (48.6, 51.2, 76, 0.45)]
BISIK = [(5.5, 9.8, 0.10), (15.2, 19.3, 0.16), (20.4, 24.2, 0.12), (47.5, 51.4, 0.16)]


def aktif(daftar, t):
    return [(x, (t - x[0]) / x[1]) for x in daftar if x[0] <= t < x[0] + x[1]]


def denyut(t):
    for a, b, bpm, _ in JANTUNG:
        if a <= t < b:
            f = (t - a) * bpm / 60 % 1
            return np.exp(-f * 7) + 0.6 * np.exp(-((f - 0.28) % 1) * 9)
    return 0.0


# ---------- suara ----------
def jejak(berkas, *saring):
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", berkas, "-vn", *saring, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                       capture_output=True, check=True)
    return np.frombuffer(p.stdout, np.float32).reshape(-1, 2).copy()


def desis(n, rendah, tinggi, biji):
    s = np.fft.rfft(np.random.default_rng(biji).standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    s *= 1 / (1 + (rendah / np.maximum(f, 1)) ** 4) / (1 + (f / tinggi) ** 4)
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def buat_suara(masuk):
    asal = jejak(masuk)
    n = len(asal)
    t = np.arange(n) / SR - GESER
    tambah = np.zeros_like(asal, dtype=np.float64)

    def taruh(detik, x, keras, letak=0.0):
        i = int((detik + GESER) * SR)
        x = x[: n - i] * keras
        tambah[i : i + len(x), 0] += x * min(1, 1 - letak)
        tambah[i : i + len(x), 1] += x * min(1, 1 + letak)

    # dengung sumbang: pelan di awal, menebal, hilang total saat lampu mati sebelum kejutan
    tebal = np.interp(t, [0, 2, 13, 13.4, 19, 24, 28.2, 28.4, 33, 37.2, 45, 51, 51.6, 52.4, 52.5, 54, 58, 58.2],
                      [0, 0.035, 0.06, 0.05, 0.06, 0.07, 0.10, 0.06, 0.08, 0.06, 0.07, 0.10, 0, 0, 0.05, 0.05, 0.03, 0])
    dengung = sum(np.sin(2 * np.pi * f * t + 1.3 * np.sin(2 * np.pi * l * t)) for f, l in ((55, 0.11), (58.3, 0.07), (82.7, 0.05), (117, 0.13)))
    angin = desis(n, 180, 900, 1) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.13 * t))
    tambah += (tebal * (dengung / 3 + angin * 0.8))[:, None]

    for detik, keras in DENTUM:
        u = np.arange(int(1.8 * SR)) / SR
        fasa = 2 * np.pi * np.cumsum(34 + 70 * np.exp(-u * 9)) / SR
        taruh(detik, np.tanh(1.8 * np.sin(fasa)) * np.exp(-u * 2.6) + desis(len(u), 60, 2500, 2) * np.exp(-u * 18), keras * 0.55)
    for k, (detik, lama, keras) in enumerate(TARIKAN):
        u = np.arange(int(lama * SR)) / (lama * SR)
        nada = sum(np.sin(2 * np.pi * f * lama * (u + 0.12 * u**2)) for f in (311, 329, 466, 493)) / 4
        taruh(detik - lama, (desis(len(u), 400, 6000, 5 + k) + 0.7 * nada) * u**4, keras)
    for a, b, bpm, keras in JANTUNG:
        for ketuk in np.arange(a, b, 60 / bpm):
            for jeda, k in ((0, 1), (0.28 * 60 / bpm, 0.65)):
                u = np.arange(int(0.22 * SR)) / SR
                taruh(ketuk + jeda, np.sin(2 * np.pi * (52 * u - 40 * u**2)) * np.exp(-u * 22) * np.minimum(1, u * 200), keras * k)
    acak = np.random.default_rng(9)
    for detik, lama, kuat in GANGGUAN:
        m = int(lama * SR)
        kotor = np.repeat(acak.uniform(-1, 1, m // 24 + 1), 24)[:m] * np.repeat(acak.random(m // 1600 + 1) > 0.35, 1600)[:m]
        taruh(detik, kotor, 0.09 * kuat, acak.uniform(-0.5, 0.5))
    # bisikan: suara hantu sendiri, diputar terbalik dan digemakan
    bisik = jejak(os.path.join(SINI, "bisikan.mp3"), "-af",
                  "atrim=0.05:1.95,areverse,highpass=f=300,apad=pad_dur=1,aecho=0.8:0.8:110|230|370:0.5|0.4|0.3")[:, 0]
    bisik = bisik / np.abs(bisik).max()
    for a, b, keras in BISIK:
        for k, detik in enumerate(np.arange(a, b - 1.5, 1.35)):
            taruh(detik, bisik, keras * (0.7 + 0.3 * (k % 2)), -0.7 if k % 2 else 0.7)
    # serangan terakhir memakai jeritan trailer ini sendiri
    i = int((52.47 + GESER) * SR)
    jerit = asal[i : i + int(0.75 * SR)].mean(1)
    taruh(58.3, jerit * np.minimum(1, (len(jerit) - np.arange(len(jerit))) / (0.2 * SR)), 1.1)
    # dunia menahan napas sesaat sebelum kejutan
    redam = np.interp(t, [27.9, 28.1, 28.3, 28.36], [1, 0.3, 0.3, 1])
    return (asal * redam[:, None] + tambah).astype(np.float32)


# ---------- gambar ----------
masuk, keluar = sys.argv[1:3]
skala = float(sys.argv[3]) if len(sys.argv) > 3 else 1
info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height", "-of", "json", masuk],
                                 capture_output=True).stdout)["streams"][0]
W, H = (int(info[k] * skala) // 2 * 2 for k in ("width", "height"))
Y0, Y1 = round(0.12 * H), round(0.88 * H)  # pita hitam Sinema.luau; kalimatnya di sana dan tidak ikut diganggu
h = Y1 - Y0

muka = Image.open(os.path.join(SINI, "wajah.png")).convert("RGB")
muka = Image.blend(ImageOps.autocontrast(muka.convert("L"), cutoff=(8, 0.5)).convert("RGB"), muka, 0.35)
muka = ImageEnhance.Contrast(muka).enhance(1.35)
gy, gx = np.mgrid[-1 : 1 : muka.height * 1j, -1 : 1 : muka.width * 1j]
pudar = np.clip(1.25 - 1.25 * np.sqrt((gx * 1.25) ** 2 + gy**2) ** 2.2, 0, 1)[..., None]
muka = Image.fromarray((np.asarray(muka) * pudar).astype(np.uint8))


def lapis_wajah(besar, acak, h):
    sisi = max(h if W > h else int(W * 1.15), 2)
    s = int(sisi * besar)
    kanvas = Image.new("RGB", (W, h))
    kanvas.paste(muka.resize((s, s), Image.BILINEAR), ((W - s) // 2 + int(acak.uniform(-0.01, 0.01) * W), (h - s) // 2 + int(acak.uniform(-0.01, 0.01) * h)))
    return np.asarray(kanvas).astype(np.uint16)


def buat_tepi(tinggi):
    yy, xx = np.mgrid[-1 : 1 : tinggi * 1j, -1 : 1 : W * 1j]
    return (np.clip(np.sqrt(xx**2 + yy**2) - 0.45, 0, 1) * 256).astype(np.uint16)[..., None]


TEPI = {tinggi: buat_tepi(tinggi) for tinggi in (h, H)}


def olah(A, t, k):
    h = A.shape[0]
    tepi = TEPI[h]
    acak = np.random.default_rng(k)
    for (_, _, kuat), p in aktif(GUNCANG, t):
        z = 1 - 0.12 * kuat * (1 - p) - 0.02
        dx, dy = acak.uniform(-1, 1, 2) * (1 - p) * kuat * 0.03
        w2, h2 = W * z, h * z
        x, y = np.clip((W - w2) / 2 + dx * W, 0, W - w2), np.clip((h - h2) / 2 + dy * h, 0, h - h2)
        A = np.asarray(Image.fromarray(A).resize((W, h), Image.BILINEAR, box=(x, y, x + w2, y + h2))).copy()
    for (_, _, o1, o2, b1, b2), p in aktif(WAJAH, t):
        o = int(256 * (o1 + (o2 - o1) * p))
        m = lapis_wajah(b1 + (b2 - b1) * p**1.5, acak, h)
        A = (np.maximum(A.astype(np.uint16) * (256 - (o if o > 160 else 0)) >> 8, m * o >> 8)).astype(np.uint8)
    d = min(1, denyut(t))
    if d > 0.04:
        B = A.astype(np.uint16)
        gelap = (tepi * int(256 * 0.75 * d)) >> 8
        merah = (tepi[..., 0] * int(64 * d) >> 8) if t > 33 else 0
        B = B * (256 - np.minimum(gelap, 256)) >> 8
        B[..., 0] = np.minimum(255, B[..., 0] + merah)
        A = B.astype(np.uint8)
    warna = 0.0012 if t < 28 else 0.0022
    for (_, _, kuat), p in aktif(GANGGUAN, t):
        g = np.random.default_rng(1000 + k // 2)
        warna = 0.012 * kuat
        for _ in range(int(5 + 9 * kuat)):
            y, tb = int(g.integers(0, h)), int(g.uniform(0.006, 0.07) * h) + 1
            A[y : y + tb] = np.roll(A[y : y + tb], int(g.normal(0, 0.07 * kuat) * W), axis=1)
        y = int(g.integers(0, h))
        A[y : y + max(2, h // 160)] = np.minimum(255, A[y : y + max(2, h // 160)].astype(np.uint16) + 70).astype(np.uint8)
    s = max(1, int(warna * W))
    B = A.copy()
    B[:, s:, 0], B[:, :-s, 2] = A[:, :-s, 0], A[:, s:, 2]
    return B


def bingkai(isi, k):
    F = np.frombuffer(isi, np.uint8).reshape(H, W, 3).copy()
    t = k / FPS - GESER
    a, b = (0, H) if t >= PENUH else (Y0, Y1)
    F[a:b] = olah(F[a:b].copy(), t, k)
    return F.tobytes()


if __name__ == "__main__":
    suara = keluar + ".wav.f32"
    buat_suara(masuk).tofile(suara)
    baca = subprocess.Popen(["ffmpeg", "-v", "error", "-i", masuk, "-vf", f"scale={W}:{H}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    tulis = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                              "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", suara, "-map", "0:v", "-map", "1:a",
                              "-vf", "vignette=PI/11,noise=c0s=8:c0f=t,format=yuv420p", "-c:v", "libx264", "-preset", "fast", "-crf", "21", "-maxrate", "16M", "-bufsize", "32M", "-threads", "6",
                              "-af", "alimiter=limit=0.84:level=false", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", keluar], stdin=subprocess.PIPE)
    k, antre = 0, deque()
    with Pool(5) as regu:  # antrean dibatasi supaya memori tidak penuh
        while len(isi := baca.stdout.read(W * H * 3)) == W * H * 3:
            antre.append(regu.apply_async(bingkai, (isi, k)))
            k += 1
            if len(antre) >= 12:
                tulis.stdin.write(antre.popleft().get())
        while antre:
            tulis.stdin.write(antre.popleft().get())
    tulis.stdin.close()
    gagal = tulis.wait() or baca.wait()
    os.remove(suara)
    print(k, "bingkai", f"{W}x{H}, bidang gambar {Y0}-{Y1}")
    sys.exit(gagal)
