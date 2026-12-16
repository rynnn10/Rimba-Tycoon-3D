# Rimba Tycoon: Panduan Lengkap (v3.7.0)

Dokumen ini menjelaskan cara bermain, fitur, dan cara kerja sistem. Tujuannya sebagai bahan diskusi dengan kolaborator dan AI.
Terakhir diubah: Rabu, 16/12/2026 WIB.

## 1. Ringkasan

| Hal | Isi |
|---|---|
| Jenis | Game arcade aksi 3D: tebang pohon, lawan musuh, kumpulkan sumber daya |
| Platform | Android (APK), bisa dijalankan di PC untuk uji |
| Mesin | Godot 4.7.2, GDScript, renderer GL Compatibility |
| Bahasa tampilan | Indonesia |
| Koneksi | Bisa dimainkan tanpa internet. Internet dipakai untuk update, profil, dan cari teman |
| Distribusi | GitHub Releases (`rynnn10/rimba-tycoon-rilis`), update otomatis di dalam game |

## 2. Cara bermain

### Kontrol
| Aksi | HP | PC |
|---|---|---|
| Jalan | Joystick (sisi kiri layar) | WASD |
| Putar kamera | Geser sisi kanan | (geser tetikus sisi kanan) |
| Serang / tebang / tambang | Tahan SERANG | E |
| Jurus | JURUS (saat penuh) | Q |
| Lompat | LOMPAT | Spasi |
| Jeda | Tombol X | Esc |

Tombol SERANG otomatis memilih sasaran: musuh dulu, lalu benda teka-teki, lalu pohon atau batu terdekat.

### Aturan dasar
- **Nyawa** 5, bisa bertambah dari upgrade dan karakter.
- **Combo**: serang beruntun dengan jeda kurang dari 2 detik, pengali skor sampai x5.
- **JURUS** terisi dari pohon tumbang, batu pecah, dan musuh kalah.
- Musuh memberi aba-aba tanda `!` sebelum memukul. Menjauh atau lompat.
- Pohon, batu, dan badan musuh tidak bisa ditembus.
- **Power-up**: Kapak Emas, Sepatu Kilat, +10 detik, +1 nyawa, Magnet, Perisai, Beku, Bom, Koin x2.

## 3. Mode permainan

| Mode | Tujuan | Berakhir saat | Letak menu |
|---|---|---|---|
| Babak | Capai target pohon dalam 60 detik, dapat 1 sampai 3 bintang | Waktu habis atau pingsan | Tombol "Main babak" |
| Perburuan Bos | 3 gelombang anak buah, lalu bos dan pengawalnya | Bos kalah (menang) atau pingsan | Mode lain |
| Cari Sumber Daya | Peta bebas, kumpulkan harta, belanja di toko keliling | Pingsan atau keluar (hasil tetap disimpan) | Mode lain |
| Teka-teki Rimba | 9 peta tersambung portal, pecahkan teka-teki | Pingsan | Mode lain |
| Bertahan | Hidup selama mungkin, bos tiap 60 detik | Pingsan | Mode lain |
| Mabar Lomba Tebang | Skor tertinggi di babak yang sama | Waktu habis | Sosial |

### Perburuan Bos (12 peta)
Gerbang Rimba, Makam Sunyi, Teluk Perompak, Pasar Terbengkalai, Lembah Beku, Oasis Berduri, Terowongan Batu, Rimba Terlarang, Kuburan Berdarah, Benteng Es, Gurun Kutukan, Jantung Gunung.
Peta terbuka berurutan. Makin jauh: musuh lebih banyak dan bos lebih kuat. Hadiah penuh hanya untuk kemenangan pertama.

### Cari Sumber Daya
Pilih salah satu dari 7 daerah. Sumber daya: kayu, batu bara, emas, kristal (menambang perlu Pickaxe), dan peti harta.
Tombol **TOKO** menghentikan permainan: jual hasil, beli upgrade, atau beli bekal (Obat, Perisai, Kapak Emas, Bom).

### Teka-teki Rimba
Jenis: urutan kristal, tuas yang saling membalik, batu angka, dorong peti, cari 3 kunci di pohon. Peta selesai membuka portal ke peta sebelah.

## 4. Karakter, senjata, ekonomi

- **15 karakter**. Sebagian memegang senjata pilihan. Karakter tanpa senjata punya serangan dan jurus sendiri:

| Karakter | Serangan | Jurus |
|---|---|---|
| Penjaga Hutan | Panah daun jarak jauh | Akar Hutan: musuh terikat 3 detik |
| Karyawan Toko | Lempar barang | Hujan Koin |
| Zombie Jinak | Cakar | Auman: pulih 2 nyawa, musuh kaget |
| Vampir Tobat | Gigitan bayangan | Isap Darah: nyawa pulih per musuh |
| Hantu Baik | Bola arwah | Tabir Arwah: kebal 8 detik |
| Tengkorak Gembul | Lempar tulang | Gempa: area luas |

- **10 senjata** dengan beda damage, kecepatan, dan jangkauan.
- **Upgrade**: Serangan, Pickaxe, Nyawa, Sepatu, Tenaga Jurus.
- **Koin** didapat dari musuh, pohon, peti, menjual hasil, misi, bonus harian, dan kemenangan bos.

## 5. Sosial

- **Profil**: nama, semboyan, kota, kode teman 6 huruf, statistik.
- **Teman**: tambah lewat kode, atau tombol "+ Teman" saat mabar. Sifatnya satu arah (daftar ikuti), belum ada permintaan pertemanan.
- **Mabar**: maksimal 4 orang di Wi-Fi atau hotspot yang sama. Semua main peta yang sama (benih acak sama). Yang dibagikan hanya posisi dan skor; pohon dan musuh milik masing-masing.
- **Undang** lewat WhatsApp.

## 6. Cara kerja sistem

### Pemisahan lapisan
```
data.gd      semua angka dan daftar (musuh, tema, karakter, senjata, peta)
game.gd      aturan murni: satu Dictionary `s`, semua perubahan lewat apply()
puzzle.gd    aturan teka-teki (murni)
meta.gd      profil permanen: koin, upgrade, misi, rekor (murni)
world.gd     tampilan 3D saja
main.gd      menu, HUD, kontrol sentuh, popup
screens.gd   toko, misi, karakter, peta, daftar mode
social.gd    profil, teman, lobi, panggilan server
mabar.gd     lomba: daftar kursi dipegang host
net.gd       jaringan LAN (ENet); fire.gd untuk online (belum diaktifkan)
sfx.gd       suara dan simpanan pengaturan
update.gd    update otomatis, bagikan APK, pengaduan
gas/Code.gs  server profil (Google Apps Script)
tests.gd     tes aturan
rilis.py     bangun APK dan terbitkan
```

### Alur satu frame
`main.gd` membaca kontrol, lalu `game.apply({"t": "tick", ...})`. Hasilnya daftar **kejadian** (`fall`, `kill`, `hurt`, `boss`, `over`, dan lain-lain).
`main.gd` mengubah kejadian menjadi suara dan efek, lalu `world.sync(s)` menyamakan tampilan 3D dengan keadaan.
Karena aturan tidak bergantung pada tampilan, aturan bisa dites tanpa layar.

### Simpanan
`user://config.cfg` di HP: pengaturan, babak terbuka, bintang, dan profil. Menghapus data aplikasi menghapus progres (belum ada pemulihan dari server).

### Server profil
Game memanggil Apps Script dengan dua perintah:
- `save`: kirim profil. Hanya setelah pemain mengisi nama. Pemilik dibuktikan dengan kunci rahasia di HP.
- `find`: cari kode teman; yang dikembalikan hanya nama dan semboyan.

Data tersalin ke Google Sheet "Profil Pemain Rimba Tycoon". Alamat server disimpan di `godot/server_gas.txt` (tidak ikut git, tetapi tertanam di APK).
Batas: siapa pun yang membongkar APK bisa mengirim data palsu; angka di Sheet jangan dipakai untuk hadiah atau peringkat resmi.

### Menambah isi
| Mau menambah | Ubah |
|---|---|
| Peta Perburuan Bos | Satu baris di `Data.HUNTS` |
| Karakter | Satu baris di `Data.CHARS` (tambah `power` bila tanpa senjata) |
| Senjata | Satu baris di `Data.WEAPONS` |
| Musuh | `Data.FOES` dan model di `world.gd` (`FOE_MODELS`) |
| Tema | `Data.THEMES`, `TREE_MODELS`, `PROPS`, `BOSSES` |
| Peta teka-teki | `Data.MAPS` |

### Menjalankan dan menguji (di folder `godot/`)
```
godot --path .                                   # main di PC
SIMULASI-HP.bat                                  # dua jendela seukuran HP
godot --headless --path . --script tests.gd      # harus GAGAL: 0
godot --path . alat/foto.tscn -- <folder>        # tangkapan layar
python rilis.py patch "sebelum => sesudah"       # bangun dan terbitkan
```

## 7. Keterbatasan saat ini

- Belum diuji menyeluruh di berbagai HP (sentuh, kelancaran, rotasi, mabar antar HP).
- Keseimbangan angka (harga, damage, kesulitan bos) belum diuji oleh pemain.
- Model musuh baru (kelelawar, boneka salju, kaktus, golem) dirakit dari bentuk dasar.
- Bos memakai model yang sama per tema; bedanya nama dan kekuatan.
- Mabar online belum aktif.
- Progres hanya di HP.

## 8. Saran fitur (urut prioritas)

1. **Tutorial pertama kali**: pemain baru belum diajari kontrol dan tujuan.
2. **Cadangan progres ke server**: pindah HP tidak kehilangan data.
3. **Jurus dan pola serang khas tiap bos**: sekarang bos terasa mirip.
4. **Musik berbeda per mode dan saat bos**: sekarang satu lagu.
5. **Papan peringkat** antar pemain (perlu pemeriksaan anti-curang di server).
6. **Kerja sama mabar** melawan bos bersama (musuh disamakan oleh host).
7. **Hadiah harian bertingkat dan misi harian**.
8. **Pilihan bahasa dan ukuran tombol** yang bisa diatur.
9. **Kostum atau warna karakter** sebagai tempat menghabiskan koin.
10. **Cerita singkat** yang menyambungkan peta-peta.

## 9. Pertanyaan untuk didiskusikan

- Mode mana yang jadi andalan? Babak, Perburuan Bos, atau Cari Sumber Daya?
- Apakah jumlah mode terlalu banyak untuk pemain baru?
- Berapa lama idealnya satu sesi main?
- Perlukah ada pemasukan (iklan atau pembelian), dan bagaimana agar tidak mengganggu?
- Siapa sasaran pemain (anak, remaja, umum)? Ini menentukan data apa yang boleh dikumpulkan.

## 10. Aset dan lisensi

Aset 3D, suara, dan huruf memakai lisensi bebas (CC0 dan OFL). Daftar lengkap ada di `godot/assets/CREDITS.md`.
