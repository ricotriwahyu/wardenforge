# Tinjauan aksesibilitas

Mulai dari pintu masuk tugas, bukan komponen yang berdiri sendiri. Isi: batas bawah, nama dan struktur, papan ketik, status, penglihatan dan sentuhan, cuplikan pengukur, laporan.

## Batas bawah

| Pemeriksaan | Minimum |
|---|---|
| Kontras teks isi | 4,5:1 (7:1 untuk AAA) |
| Teks besar, ikon bermakna, batas kontrol, fokus | 3:1 |
| Target sentuh | 44pt iOS, 48dp Android; di web 24 kali 24 piksel CSS atau jarak yang cukup, dan 44 untuk aksi utama; area kliknya boleh lebih besar dari tanda yang terlihat |
| Reflow | Tidak ada yang hilang atau gulir dua arah pada lebar 320 piksel CSS |
| Ukuran teks | Bisa dipakai pada zoom 200% dan ukuran sistem terbesar |
| Kilatan | Tidak lebih dari tiga kilatan per detik |

## Nama dan struktur

- Pakai elemen asli platform: tautan berpindah, tombol bertindak. ARIA untuk hal yang tidak bisa dinyatakan elemen asli, dan tidak menambah perilaku apa pun.
- Tiap kontrol punya nama yang cocok dengan label terlihatnya. Kontrol berupa ikon saja butuh nama. Kolom isian punya label tetap yang terlihat dan terikat pada inputnya; placeholder bukan label.
- Teks alt memberi informasi yang ditambahkan gambar. Hiasan memakai `alt=""` atau disembunyikan, dan tidak pernah mengulang teks di sebelahnya.
- Satu H1, judul berurutan, landmark, tautan lewati sebelum navigasi panjang, `lang` pada halaman. Tabel punya sel kepala.

## Papan ketik

- Maju dan mundur dengan Tab; operasikan dengan Enter, Spasi dan panah sesuai polanya; tutup dengan Escape.
- Fokus terlihat di tiap perhentian, terhadap latar sebenarnya, dan tidak tertutup bar yang menempel. Urutannya sama dengan urutan baca.
- Modal menahan fokus, membuat sisanya inert dan mengembalikan fokus ke pembukanya. Jika pembukanya sudah tidak ada, pindah ke tetangga yang masuk akal. Jangan pernah mengurung fokus di halaman itu sendiri.
- Tiap seret, geser atau tekan lama punya alternatif satu ketukan atau tombol.

## Status dan waktu

- Tulis kegagalan dan pemulihannya sebagai teks di sebelah kolom dan terhubung dengannya. Simpan yang sudah diketik.
- Umumkan hasil asinkron satu kali di live region `polite`; pakai alert hanya untuk galat mendesak. Jangan merebut fokus di tiap ketikan.
- Beri tahu sebelum batas waktu habis dan izinkan perpanjangan. Biarkan orang menjeda, menghentikan atau menyembunyikan apa pun yang mulai sendiri dan bergerak lebih dari lima detik.

## Penglihatan, sentuhan dan suara

- Status tidak pernah bergantung hanya pada warna, posisi, suara atau gerak. Periksa skala abu-abu dan mode kontras tinggi.
- Gerak dikurangi tetap memberi umpan balik dan membuang perpindahan, paralaks dan zoom besar.
- Sediakan takarir (caption), dan di game alternatif visual atau getar untuk suara penting, kontrol yang bisa dipetakan ulang, pilihan tahan atau tekan sekali (hold/toggle), ukuran subtitle, serta sakelar terpisah untuk guncangan dan kilatan.

## Cuplikan pengukur

Jika Anda boleh menjalankan kode di halaman, evaluasi ini di konsol atau lewat alat browser setelah animasi selesai. Cuplikan ini hanya membaca. Hasilnya petunjuk: tautan di dalam teks dan target berjarak bisa dikecualikan, dan ia tidak bisa menilai nama, urutan atau kontras di atas gambar.

```js
(() => {
  const seen = e => e.checkVisibility?.() !== false && e.getClientRects().length > 0;
  const tag = e => e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + ' ' + (e.textContent || '').trim().slice(0, 30);
  const byId = e => (e.getAttribute('aria-labelledby') || '').split(/\s+/).map(id => id && document.getElementById(id)?.textContent || '').join(' ').trim();
  const name = e => [e.getAttribute('aria-label'), byId(e), e.labels?.[0]?.textContent,
    /^(SELECT|TEXTAREA)$/.test(e.tagName) ? '' : e.textContent, e.title, e.querySelector('img[alt]')?.alt,
    /^(submit|button|reset)$/.test(e.type) ? e.value : ''].map(t => (t || '').trim()).find(Boolean) || '';
  const controls = [...document.querySelectorAll('a[href],button,input:not([type=hidden]),select,textarea,summary,[role=button],[role=tab],[tabindex="0"]')].filter(seen);
  const wide = document.documentElement.clientWidth;
  return {
    overflow: document.documentElement.scrollWidth - wide,
    unnamed: controls.filter(e => !name(e)).map(tag),
    small: controls.filter(e => { const r = e.getBoundingClientRect(); return r.width < 24 || r.height < 24; }).map(tag),
    clipped: [...document.querySelectorAll('body *')].filter(e => seen(e) && e.children.length === 0 &&
      e.scrollWidth > e.clientWidth + 1 && getComputedStyle(e).overflowX !== 'visible').map(tag),
    noAlt: [...document.images].filter(i => !i.hasAttribute('alt')).map(i => i.src.slice(-40)),
    headings: [...document.querySelectorAll('h1,h2,h3,h4')].filter(seen).map(tag)
  };
})()
```

Hitung kontras dari warna depan dan latar solid yang benar-benar ada di belakangnya, atau pakai panel aksesibilitas browser.

## Laporan

Sebutkan tugas dan cara inputnya, hambatan persisnya, siapa yang terdampak, perbaikannya dan uji ulangnya. Bedakan pemeriksaan kode, keluaran alat, uji papan ketik dan pemakaian pembaca layar sungguhan. Jangan pernah menyimpulkan kepatuhan dari satu alat atau dari kode saja.
