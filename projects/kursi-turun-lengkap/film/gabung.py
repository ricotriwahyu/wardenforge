"""python gabung.py trailer|ending: bingkai + suara jadi video. Butir film dan tepi gelap ditambahkan di sini."""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

from suara import SINI, URUT

BINGKAI = os.path.join(SINI, "bingkai")
W, H, FPS = 1920, 1080, 24
HURUF = r"C:\Users\<nama>\AppData\Local\Roblox\Versions\<versi>\content\fonts"  # ganti: folder huruf Roblox Studio di komputermu
# id, judul, caranya, rahasia
AKHIR = [
    ("semua", "SEMUA PULANG", "Kumpulkan tiga kenangan, lalu naikkan kursi terakhir."),
    ("subuh", "SUBUH", "Pulangkan semua murid, lalu keluar lewat gerbang."),
    ("kabur", "SATU-SATUNYA YANG PULANG", "Kabur sebelum tugasmu selesai."),
    ("duduk", "DUDUK SINI", "Duduk di bangkumu sendiri."),
    ("genset", "LAMPUNYA MENYALA", "Nyalakan gensetnya."),
    ("terbakar", "ABU", "Ending rahasia"),
    ("joget", "JOGET SENDIRI", "Ending rahasia"),
    ("denah", "NAMAMU ADA DI DENAH", "Tiga kali mengangkat yang bukan murid."),
    ("dijemput", "DIJEMPUT", "Kehabisan nyawa."),
    ("bel", "BEL TERAKHIR", "Belnya habis, masih ada yang duduk."),
]


def huruf(nama, besar):
    return ImageFont.truetype(os.path.join(HURUF, nama), besar)


RESMI, TANGAN = "SpecialElite-Regular.ttf", "PatrickHand-Regular.ttf"


def tulisan(nomor, judul, cara):
    g = Image.new("RGBA", (W, H))
    bayang = Image.new("RGBA", (W, H))
    b = ImageDraw.Draw(bayang)
    for y in range(300):  # gelap naik dari bawah supaya hurufnya terbaca di gambar apa pun
        b.line([(0, H - 300 + y), (W, H - 300 + y)], fill=(0, 0, 0, int(205 * (y / 300) ** 1.4)))
    g.alpha_composite(bayang)
    p = ImageDraw.Draw(g)
    p.text((96, H - 190), f"{nomor:02d}", font=huruf(RESMI, 92), fill=(196, 44, 36, 255))
    p.text((250, H - 188), judul, font=huruf(RESMI, 62), fill=(236, 230, 208, 255))
    p.text((252, H - 112), cara, font=huruf(TANGAN, 40), fill=(190, 186, 168, 255))
    return g


def kartu(atas, bawah):
    g = Image.new("RGB", (W, H), (5, 6, 6))
    p = ImageDraw.Draw(g)
    for isi, y, f, w in ((atas, 0.47, huruf(RESMI, 120), (236, 230, 208)), (bawah, 0.59, huruf(TANGAN, 48), (160, 154, 138))):
        p.text((W / 2, H * y), isi, font=f, fill=w, anchor="mm")
    return g


def lapis_tepi():
    g = Image.new("L", (W // 8, H // 8), 0)
    ImageDraw.Draw(g).ellipse((-22, -20, W // 8 + 22, H // 8 + 20), fill=255)
    return g.filter(ImageFilter.GaussianBlur(17)).resize((W, H), Image.BICUBIC)


def jalan(apa, keluar):
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                          "-i", os.path.join(SINI, f"suara-{apa}.wav"), "-vf", "noise=c0s=9:c0f=t+u,format=yuv420p", "-c:v", "libx264", "-preset", "medium", "-crf", "17",
                          "-threads", "6", "-c:a", "aac", "-b:a", "256k", "-shortest", "-movflags", "+faststart", keluar], stdin=subprocess.PIPE)
    tepi, hitam = lapis_tepi(), Image.new("RGB", (W, H))
    hilang = []

    def kirim(g, tinta=None, terang=1.0):
        g = Image.composite(g, hitam, tepi)
        if tinta:
            g.paste(tinta, (0, 0), tinta)
        if terang < 1:
            g = Image.blend(hitam, g, terang)
        p.stdin.write(g.tobytes())

    def gambar(nama, f):
        jalur = os.path.join(BINGKAI, f"{nama}_{f:04d}.jpg")
        if not os.path.exists(jalur):
            hilang.append(f"{nama}_{f}")
            return hitam
        g = Image.open(jalur).convert("RGB")
        return g if g.size == (W, H) else g.resize((W, H), Image.LANCZOS)

    if apa == "trailer":
        ke = 0
        t = 0.0
        for nama, d in URUT:
            t += d
            n = round(t * FPS) - ke
            for f in range(1, n + 1):
                g = hitam if nama is None else gambar(nama, min(f, round(d * FPS)))
                redup = 1.0
                if nama == "a1":
                    redup = min(1, f / 20)
                kirim(g, terang=redup)
            ke += n
    else:
        for i in range(3 * FPS):
            kirim(kartu("SEPULUH ENDING", "Absen Terakhir"), terang=min(1, i / 14, (3 * FPS - i) / 8))
        n = round(4.2 * FPS)
        ke = 3 * FPS
        for k, (nama, judul, cara) in enumerate(AKHIR):
            tinta = tulisan(k + 1, judul, cara)
            akhir = round((3 + 4.2 * (k + 1)) * FPS)
            m = akhir - ke
            for f in range(1, m + 1):
                kirim(gambar(nama, min(f, n)), tinta, min(1, f / 5, (m - f + 1) / 5))
            ke = akhir
        for i in range(3 * FPS):
            kirim(kartu("ABSEN TERAKHIR", "Kamu akan dapat yang mana?"), terang=min(1, i / 14, (3 * FPS - i) / 20))
    p.stdin.close()
    p.wait()
    print(keluar, "bingkai hilang:", len(hilang), hilang[:5])


if __name__ == "__main__":
    jalan(sys.argv[1], sys.argv[2])
