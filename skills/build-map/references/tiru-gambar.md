# Membangun dari gambar acuan

1. **Lihat gambarnya berlapis**, tulis yang terlihat, bukan yang dibayangkan:
   siluet (berapa lantai, atap, lebar banding tinggi) / bahan dan warna (3 warna utama, sebutkan kode warnanya) /
   bukaan (pintu, jendela, balkon, irama kolom) / cahaya (dari mana, warnanya, apa yang paling terang) /
   kerusakan (apa yang jebol, tumbuh, mengelupas) / benda depan, tengah, belakang.
2. **Pilih 5 ciri yang membuat orang mengenali gambar itu.** Itulah syarat lulus. Contoh lorong rumah sakit: plafon jebol dengan
   cahaya siang, pintu kuning terbuka, troli berkarat, cat berlapis, plin biru.
3. Petakan tiap ciri ke field atau potongan (`map_schema`). Yang tidak ada: `parts`, atau model `blender`.
4. Bangun, lalu `map_photo` dengan `camera` dari sudut yang sama dengan gambarnya. Bandingkan 5 ciri itu satu per satu:
   ada / kurang / salah. Perbaiki yang salah lebih dulu, bukan menambah benda baru.
5. Merek, nama tempat, dan orang di gambar tidak ditiru; ganti dengan nama sendiri.
