"""Semua bunyi film dibuat di sini dengan numpy, jadi tidak ada yang perlu lisensi. Bisikannya suara hantu milik pemilik
game (trailer/bisikan.mp3), diputar terbalik. python suara.py trailer|ending keluar.wav"""
import os
import subprocess
import sys

import numpy as np

SR = 48000
SINI = os.path.dirname(os.path.abspath(__file__))
g = np.random.default_rng(4)


def waktu(d):
    return np.arange(int(d * SR)) / SR


def desis(n, rendah, tinggi):
    s = np.fft.rfft(g.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    s *= 1 / (1 + (rendah / np.maximum(f, 1)) ** 4) / (1 + (f / tinggi) ** 4)
    x = np.fft.irfft(s, n)
    return x / (np.abs(x).max() + 1e-9)


def nada(f, t):
    f = np.broadcast_to(f, t.shape)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


class Jalur:
    def __init__(self, lama):
        self.x = np.zeros((int(lama * SR), 2))
        self.basah = np.zeros((int(lama * SR), 2))

    def taruh(self, t, x, keras=1.0, letak=0.0, gema=0.25):
        i = max(0, int(t * SR))
        x = np.asarray(x)[: len(self.x) - i] * keras
        kiri, kanan = np.sqrt(0.5 * (1 - letak)), np.sqrt(0.5 * (1 + letak))
        self.x[i : i + len(x)] += np.stack([x * kiri, x * kanan], 1)
        self.basah[i : i + len(x)] += np.stack([x * kiri, x * kanan], 1) * gema

    def selesai(self):
        # Gema lorong ubin: ekor desis yang meluruh, berbeda di tiap telinga.
        n = int(2.4 * SR)
        e = np.exp(-waktu(2.4) * 2.6)
        hasil = self.x.copy()
        for k in (0, 1):
            tanggap = desis(n, 150, 4200) * e
            tanggap[: int(0.012 * SR)] = 0
            m = len(self.x) + n
            hasil[:, k] += np.fft.irfft(np.fft.rfft(self.basah[:, k], m) * np.fft.rfft(tanggap, m), m)[: len(self.x)] * 0.055
        return hasil


# ── Bahan bunyi ──
def langkah(berat=1.0):
    t = waktu(0.22)
    return (nada(70 + 60 * np.exp(-t * 60), t) * np.exp(-t * 34) + 0.5 * desis(len(t), 300, 3800) * np.exp(-t * 60) + 0.22 * desis(len(t), 1500, 7000) * np.exp(-np.abs(t - 0.05) * 70)) * berat


def geseran(d):
    """Kaki kursi di ubin: macet-lepas yang cepat, dengan dengung kayu."""
    t = waktu(d)
    laju = 46 + 26 * np.interp(t, np.linspace(0, d, 9), g.uniform(-1, 1, 9))
    gigi = np.abs(nada(laju, t)) ** 7
    x = desis(len(t), 500, 3600) * gigi + 0.5 * nada(laju * 13.3, t) * gigi + 0.25 * desis(len(t), 150, 700)
    return x * np.minimum(1, t * 14) * np.minimum(1, (d - t) * 12)


def ketuk_kayu():
    t = waktu(0.5)
    return sum(a * nada(f, t) * np.exp(-t * r) for f, a, r in ((118, 1, 22), (247, 0.7, 30), (431, 0.4, 44), (890, 0.2, 60))) + 0.5 * desis(len(t), 200, 5000) * np.exp(-t * 90)


def sakelar():
    t = waktu(0.06)
    return desis(len(t), 1800, 9000) * np.exp(-t * 160)


def dengung_lampu(d):
    t = waktu(d)
    return (np.sign(nada(100, t)) * 0.3 + nada(200, t) * 0.4 + 0.3 * desis(len(t), 3000, 9000)) * (g.random(len(t) // 1200 + 1) > 0.35).repeat(1200)[: len(t)]


def sengat(besar=1.0, d=2.2):
    """Gesekan senar sumbang yang datang sekaligus."""
    t = waktu(d)
    x = sum(np.sign(nada(f * (1 + 0.004 * np.sin(2 * np.pi * 6 * t + i)), t)) * 0.16 for i, f in enumerate((233, 247, 311, 330, 466, 494, 659, 698, 1245)))
    x = np.convolve(x, np.ones(9) / 9, "same")
    hantam = nada(38 + 90 * np.exp(-t * 14), t) * np.exp(-t * 3) * 1.4
    return (x * np.exp(-t * 2.4) * np.minimum(1, t * 250) + hantam + 0.5 * desis(len(t), 80, 6000) * np.exp(-t * 14)) * besar


def jerit(d):
    """Tenggorokan: gigi gergaji yang retak lewat tiga formant bergerak."""
    t = waktu(d)
    f0 = 520 + 520 * np.minimum(1, t / 0.18) - 260 * (t / d) ** 2 + 70 * np.sin(2 * np.pi * 27 * t) + 60 * np.interp(t, np.linspace(0, d, 40), g.uniform(-1, 1, 40))
    fasa = np.cumsum(f0) / SR
    s = 2 * (fasa % 1) - 1 + 0.7 * (2 * ((fasa * 0.5) % 1) - 1) + 0.55 * desis(len(t), 900, 9000)
    S, f = np.fft.rfft(s), np.fft.rfftfreq(len(s), 1 / SR)
    saring = sum(a / (1 + ((f - c) / w) ** 2) for c, w, a in ((950, 260, 1), (1750, 330, 0.9), (3300, 600, 0.7), (5200, 1500, 0.3)))
    x = np.tanh(np.fft.irfft(S * saring, len(s)) * 2.2)
    return x * np.minimum(1, t * 60) * np.minimum(1, (d - t) * 9)


def napas(d, masuk=True):
    t = waktu(d)
    bentuk = np.sin(np.pi * (t / d) ** (0.7 if masuk else 0.45)) ** 1.5
    return desis(len(t), 500 if masuk else 300, 3400 if masuk else 2000) * bentuk * (1 + 0.35 * np.sin(2 * np.pi * 11 * t + 2 * np.sin(t * 9)))


def jantung():
    t = waktu(0.5)
    return nada(52 - 18 * t, t) * np.exp(-t * 17) * np.minimum(1, t * 200) + 0.65 * np.roll(nada(48, t) * np.exp(-t * 19) * np.minimum(1, t * 200), int(0.2 * SR)) * (t > 0.2)


def derit(d):
    t = waktu(d)
    f = 340 + 160 * np.interp(t, np.linspace(0, d, 7), g.uniform(-1, 1, 7))
    return np.sign(nada(f, t)) * np.abs(nada(f / 21, t)) ** 5 * np.sin(np.pi * t / d) * 0.5 + 0.2 * nada(f * 2.76, t) * np.sin(np.pi * t / d)


def seretan(d):
    t = waktu(d)
    return desis(len(t), 200, 1700) * np.sin(np.pi * t / d) ** 2


def hisapan(d):
    """Naik dari sunyi, berhenti mendadak."""
    t = waktu(d)
    u = t / d
    return (desis(len(t), 400, 7000) + 0.6 * sum(nada(f * (1 + 0.14 * u), t) for f in (311, 329, 466)) / 3) * u**4


def lonceng():
    t = waktu(4.5)
    return sum(a * nada(f, t) * np.exp(-t * r) for f, a, r in ((523, 1, 0.9), (1251, 0.7, 1.4), (1874, 0.45, 2.2), (2790, 0.3, 3.4), (263, 0.4, 0.8))) * np.minimum(1, t * 900)


def bisikan():
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SINI, "..", "trailer", "bisikan.mp3"), "-af", "atrim=0.05:1.95,areverse,highpass=f=350", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True)
    x = np.frombuffer(p.stdout, np.float32).astype(float)
    return x / np.abs(x).max()


def latar(j, lama, tebal):
    """Dengung bawah dan angin. `tebal` = [(detik, keras)]."""
    t = waktu(lama)
    k = np.interp(t, *zip(*tebal))
    d = sum(np.sin(2 * np.pi * f * t + 1.4 * np.sin(2 * np.pi * l * t)) for f, l in ((41, 0.09), (43.6, 0.06), (61.7, 0.05), (87.3, 0.12))) / 4
    for sisi in (0, 1):
        angin = desis(len(t), 160, 800) * (0.55 + 0.45 * np.sin(2 * np.pi * 0.11 * t + sisi * 1.3))
        hujan = desis(len(t), 1800, 9000) * 0.16
        n = len(j.x)
        j.x[:, sisi] += ((d + 0.7 * angin + hujan) * k)[:n]


URUT = [("a1", 5.2), ("a2", 3.2), ("a3", 4.8), ("a4", 3.8), ("a5", 6.4), ("b1", 2.6), ("b2", 4.2), ("b3", 3.8), ("b4", 5.0), ("c1", 3.9), ("c3", 9.6), (None, 0.7), ("c4", 1.25), (None, 1.2), ("d1", 5.0), (None, 1.0)]


def mulai_di():
    t, m = 0.0, {}
    for i, (n, d) in enumerate(URUT):
        m[n or f"gelap{i}"] = t
        t += d
    return m, t


def trailer():
    m, lama = mulai_di()
    j = Jalur(lama)
    latar(j, lama, [(0, 0), (1.5, 0.10), (17, 0.13), (22.9, 0.20), (24, 0.10), (33.6, 0.14), (34, 0.05), (38.9, 0.22), (42.8, 0.2), (43, 0.05), (50, 0.09), (51.9, 0.10), (52.0, 0.0), (55.5, 0.0), (57, 0.08), (60.4, 0.12), (60.6, 0.0), (lama, 0)])
    bisik = bisikan()

    def kaki(t0, t1, sela, keras, letak=0.0, berat=1.0):
        for k, t in enumerate(np.arange(t0, t1, sela)):
            j.taruh(t, langkah(berat), keras * g.uniform(0.85, 1.1), letak + (0.12 if k % 2 else -0.12), 0.5)

    kaki(m["a1"] + 0.2, m["a2"], 0.523, 0.42)
    kaki(m["a2"] + 0.1, m["a2"] + 2.5, 0.547, 0.6)
    kaki(m["a3"] + 0.1, m["a3"] + 3.4, 0.51, 0.3, -0.35)
    for t, d in ((2.6, 0.14), (2.95, 0.6)):
        j.taruh(t - 0.1, dengung_lampu(d + 0.25), 0.16, 0.1)
        j.taruh(t, sakelar(), 0.4)
    j.taruh(m["a4"] + 0.75, geseran(1.0), 0.42, 0.2, 0.4)
    j.taruh(m["a4"] + 2.45, ketuk_kayu(), 0.62, 0.2, 0.5)
    j.taruh(m["a5"] + 0.8, geseran(1.5), 0.3, -0.4, 0.45)
    j.taruh(m["a5"] + 5.15, ketuk_kayu(), 0.5, -0.4, 0.55)
    j.taruh(m["a5"] + 1.9, bisik, 0.16, 0.55, 0.8)
    j.taruh(m["a5"] + 3.6, bisik, 0.24, 0.7, 0.8)
    t = waktu(4.3)  # senar tipis yang naik selama ia miring
    j.taruh(m["a5"] + 1.9, sum(nada(f * (1 + 0.012 * t), t) for f in (1174, 1244, 1318)) * np.linspace(0, 1, len(t)) ** 2, 0.05, 0.4, 0.8)
    j.taruh(m["b1"] + 0.6, derit(0.9), 0.32, 0.75, 0.9)
    j.taruh(m["b1"] + 1.2, napas(0.8), 0.3)
    for t in (1.7, 1.82, 2.6):
        j.taruh(m["b2"] + t, sakelar(), 0.4, 0.4, 0.6)
    j.taruh(m["b2"] + 1.6, dengung_lampu(1.0), 0.1, 0.4)
    for t in np.arange(m["b2"] + 0.3, m["b3"] + 3.4, 0.62):
        j.taruh(t, jantung(), 0.42, 0, 0)
    j.taruh(m["b2"] + 3.1, geseran(0.75), 0.75, -0.6, 0.6)
    j.taruh(m["b2"] + 3.82, ketuk_kayu(), 0.95, -0.6, 0.7)
    j.taruh(m["b3"] + 0.5, napas(0.7), 0.34)
    for t in (1.55, 2.62, 2.9, 3.4):
        j.taruh(m["b3"] + t, sakelar(), 0.45)
    j.taruh(m["b3"] + 1.85, sengat(0.45, 1.1), 0.6, 0, 0.6)
    for i, (a, b) in enumerate(((1.0, 1.5), (2.3, 2.75), (3.55, 4.5))):
        j.taruh(m["b4"] + a, sakelar(), 0.5)
        j.taruh(m["b4"] + b, sakelar(), 0.5)
        j.taruh(m["b4"] + a, sengat(0.5 + 0.25 * i, 1.6), 0.5 + 0.12 * i, 0, 0.6)
        j.taruh(m["b4"] + a + 0.05, bisik, 0.2 + 0.1 * i, 0, 0.5)
        j.taruh(m["b4"] + b + 0.1, napas(0.55), 0.3)
    j.taruh(m["b4"] + 4.0, hisapan(1.0), 0.4)
    # Kejar: jerit, lari, telapak yang menepuk lantai jauh lebih cepat.
    j.taruh(m["c1"], jerit(1.5), 0.42, 0.1, 0.9)
    kaki(m["c1"] + 0.05, m["c3"], 0.357, 0.75, -0.2, 1.2)
    for t in np.arange(m["c1"], m["c3"] - 0.05, 0.142):
        j.taruh(t + g.uniform(-0.015, 0.015), langkah(0.8), 0.32 + 0.4 * (t - m["c1"]) / 3.9, 0.45, 0.6)
    for t in np.arange(m["c1"], m["c3"] - 0.2, 0.36):
        u = waktu(0.5)
        j.taruh(t, nada(44 + 60 * np.exp(-u * 22), u) * np.exp(-u * 9), 0.7, 0, 0.1)
    j.taruh(m["c1"] + 2.2, jerit(0.9), 0.24, 0.5, 0.9)
    # Lemari: hampir sunyi.
    s = m["c3"]
    j.taruh(s, ketuk_kayu(), 0.5, 0, 0.1)
    for t, d, masuk in ((0.35, 0.75, 1), (1.25, 0.9, 0), (2.4, 0.8, 1), (3.4, 1.0, 0), (4.7, 0.9, 1)):
        j.taruh(s + t, napas(d, masuk), 0.42, 0, 0.02)
    for t in np.arange(s + 0.9, s + 4.2, 0.82):
        j.taruh(t, seretan(0.7), 0.26, -0.3 + 0.1 * (t - s), 0.6)
        j.taruh(t + 0.3, langkah(0.5), 0.2, -0.3 + 0.1 * (t - s), 0.8)
    sela, t = 0.78, s + 3.6
    while t < s + 9.0:
        j.taruh(t, jantung(), 0.4 + 0.05 * (t - s), 0, 0)
        t += sela
        sela = max(0.4, sela * 0.95)
    j.taruh(s + 5.9, seretan(1.1), 0.4, 0, 0.3)
    j.taruh(s + 6.9, bisik, 0.5, -0.25, 0.25)
    j.taruh(s + 8.0, napas(1.0, False), 0.5, 0.1, 0.05)
    j.taruh(s + 8.55, dengung_lampu(0.5), 0.12)
    j.taruh(s + 9.1, sakelar(), 0.6)
    c = m["c4"]
    j.taruh(c, sengat(1.0, 1.25), 1.0, 0, 0.3)
    j.taruh(c, jerit(1.2), 0.95, 0, 0.25)
    j.taruh(c + 0.74, sengat(0.6, 0.5), 0.8, 0, 0.1)
    j.taruh(m["d1"] - 0.6, lonceng(), 0.13, 0, 1.0)
    j.taruh(m["d1"] + 3.6, sengat(0.35, 1.3), 0.5, 0, 0.8)
    x = j.selesai()
    i = int(m["gelap13"] * SR)  # terkaman dipotong: gelapnya benar-benar sunyi
    k = int((m["d1"] - 0.6) * SR)
    x[i:k] *= np.exp(-np.arange(k - i) / SR * 30)[:, None]
    return x


def ending():
    lama_judul, d, n = 3.0, 4.2, 10
    lama = lama_judul + n * d + 3.0
    j = Jalur(lama)
    latar(j, lama, [(0, 0), (1, 0.1), (lama - 3, 0.14), (lama - 0.3, 0)])
    bisik = bisikan()
    j.taruh(0.4, lonceng(), 0.16, 0, 1)
    awal = lambda i: lama_judul + i * d  # noqa: E731
    for i in range(n):
        j.taruh(awal(i) - 0.45, hisapan(0.45), 0.14)
        u = waktu(1.2)
        j.taruh(awal(i), nada(40 + 60 * np.exp(-u * 12), u) * np.exp(-u * 3.4), 0.5, 0, 0.2)
    j.taruh(awal(0) + 0.8, geseran(1.0), 0.25, 0.1, 0.5)
    j.taruh(awal(0) + 3.3, ketuk_kayu(), 0.5, 0.1, 0.6)
    j.taruh(awal(1) + 1.6, napas(1.4, False), 0.3, 0.2, 0.9)
    j.taruh(awal(2) + 1.0, bisik, 0.3, 0, 1)
    for t in np.arange(awal(3) + 0.3, awal(3) + 3, 0.8):
        j.taruh(t, seretan(0.7), 0.3, 0, 0.5)
    j.taruh(awal(3) + 2.7, sengat(0.35, 1.3), 0.5, 0, 0.6)
    u = waktu(d)
    j.taruh(awal(4), np.sign(nada(27 + 0.8 * np.sin(u * 3), u)) * (0.35 + 0.2 * desis(len(u), 100, 900)) * np.minimum(1, (d - u) * 1.2), 0.3, 0.2, 0.3)
    j.taruh(awal(5), desis(len(u), 120, 2600) * (0.6 + 0.4 * desis(len(u), 1, 9)) * np.minimum(1, (d - u) * 3), 0.42, 0, 0.3)
    j.taruh(awal(5) + 0.4, jerit(2.2), 0.3, 0, 0.9)
    for k in range(int(d * 4)):  # joget: gendang dan suling sumbang
        t = awal(6) + k / 4
        v = waktu(0.24)
        j.taruh(t, nada((95 if k % 2 == 0 else 170) + 70 * np.exp(-v * 40), v) * np.exp(-v * 18), 0.5, 0.2 * (-1) ** k, 0.2)
        f = (392, 440, 523, 587, 523, 440, 392, 330)[k % 8]
        j.taruh(t, (nada(f * (1 + 0.012 * np.sin(2 * np.pi * 7 * v)), v) + 0.2 * desis(len(v), 2000, 6000)) * np.sin(np.pi * v / 0.24), 0.16, 0.3, 0.4)
    for k in range(4):
        v = waktu(0.34)
        j.taruh(awal(7) + 1.0 + 0.42 * k, desis(len(v), 1200, 6500) * np.abs(nada(np.full(len(v), 19.0), v)) ** 2 * np.sin(np.pi * v / 0.34), 0.4, -0.3 + 0.2 * k, 0.4)
    j.taruh(awal(7) + 2.8, sengat(0.35, 1.2), 0.5, 0, 0.6)
    for k, t in enumerate(np.arange(awal(8) + 0.2, awal(8) + d - 0.2, 0.86)):
        j.taruh(t, langkah(), 0.4, -0.2, 0.6)
        j.taruh(t + 0.35, seretan(0.55), 0.26, 0.25, 0.6)
    j.taruh(awal(9) + 0.05, lonceng(), 0.5, 0.4, 0.9)
    j.taruh(awal(9) + 0.9, lonceng(), 0.3, 0.4, 0.9)
    j.taruh(awal(9) + 2.6, sakelar(), 0.6, 0, 0.8)
    j.taruh(awal(n) + 0.1, sengat(0.4, 2.2), 0.5, 0, 0.8)
    return j.selesai()


if __name__ == "__main__":
    x = {"trailer": trailer, "ending": ending}[sys.argv[1]]()
    x = np.tanh(x / np.percentile(np.abs(x), 99.93) * 0.95)
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-af", "loudnorm=I=-15:TP=-1.2:LRA=16", "-ar", str(SR), sys.argv[2]], stdin=subprocess.PIPE)
    p.communicate((x * 0.9).astype("<f4").tobytes())
    print(sys.argv[2], f"{len(x) / SR:.2f} detik")
