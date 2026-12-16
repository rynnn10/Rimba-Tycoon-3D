# Rimba Tycoon: Panduan Lengkap (v3.10.0)

Dokumen ini menjelaskan cara bermain, fitur, dan cara kerja sistem. Tujuannya sebagai bahan diskusi dengan kolaborator dan AI.
Terakhir diubah: Kamis, 17/12/2026 WIB. © 2026 Riyan.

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
| Hindar (meluncur, kebal sebentar, jeda 1,2 dtk) | HINDAR | Shift |
| Jeda | Tombol jeda (dua garis) | Esc |
| Perbesar peta kecil | Ketuk petanya | (klik) |

Tombol SERANG otomatis memilih sasaran: musuh dulu, lalu benda teka-teki, lalu pohon atau batu terdekat. Cincin di tanah menunjukkan sasaran (merah musuh, kuning pohon/batu, biru teka-teki).
Saat menyerang musuh sambil diam, kamera pelan-pelan mengarah ke sasaran (bisa dimatikan di Pengaturan).

### Aturan dasar
- **Nyawa** 5, bisa bertambah dari upgrade dan karakter.
- **Combo**: serang beruntun dengan jeda kurang dari 2 detik, pengali skor sampai x5.
- **JURUS** terisi dari pohon tumbang, batu pecah, dan musuh kalah.
- Musuh memberi aba-aba tanda `!` sebelum memukul. Menjauh atau lompat.
- Pohon, batu, dan badan musuh tidak bisa ditembus.
- **Power-up**: senjata emas, Sepatu Kilat, +10 detik, +1 nyawa, Magnet, Perisai, Beku, Bom, Koin x2.

### Di layar permainan
- **Peta kecil**: pulau bulat bergaya miring. Segitiga = pohon, wajik = tambang, titik merah = musuh (ungu = bos), panah putih = kamu, "U" = utara. Ketuk untuk memperbesar, ketuk lagi untuk mengecilkan. Permainan tetap jalan.
- **Aba-aba musuh**: tanda `!` dan lingkaran merah di tanah menunjukkan daerah pukulan.
- **Peluru**: punya inti terang, ekor, dan bayangan. Bola salju putih, sihir ungu, bos merah muda. Pukulan jarak dekat terlihat sebagai tiga garis cakaran.
- **Senjata emas** (power-up atau bekal toko): senjata yang dipegang berubah emas 8 detik dan namanya mengikuti jenisnya (Kapak, Pedang, Belati, Tongkat, atau Busur Emas). Karakter tanpa senjata mendapat "Tenaga Emas": seluruh badan berselubung emas.

### Animasi jurus
Nama jurus melintas di layar. Karakter bersenjata: "Putaran <jenis senjata>" dengan bilah cahaya berputar. Karakter tanpa senjata:

| Jurus | Animasi |
|---|---|
| Akar Hutan | Duri akar tumbuh dari tanah, juga di kaki tiap musuh |
| Hujan Koin | Koin emas berjatuhan dari langit |
| Auman | Gelombang suara bertubi-tubi dan hati yang naik |
| Isap Darah | Tetes merah tersedot dari musuh |
| Tabir Arwah | Arwah berputar mengelilingi kubah pelindung |
| Gempa | Batu menyembul berlapis dari dalam ke luar |

### Cara main di dalam game
Pengaturan, Cara main. Enam tab: Dasar, Karakter, Senjata, Sumber daya, Musuh, Item. Selain Dasar, tiap isi punya gambar 3D berputar dan angka lengkapnya.

## 3. Mode permainan

Semua mode ada di tombol **MAIN**, masing-masing dengan kartu bergambar bergerak.

| Mode | Tujuan | Berakhir saat | Letak menu |
|---|---|---|---|
| Babak | Capai target pohon dalam 60 detik, dapat 1 sampai 3 bintang | Waktu habis atau pingsan | MAIN |
| Perburuan Bos | 3 gelombang anak buah, lalu bos dan pengawalnya | Bos kalah (menang) atau pingsan | MAIN |
| Cari Sumber Daya | Peta bebas, kumpulkan harta, belanja di toko keliling | Pingsan atau keluar (hasil tetap disimpan) | MAIN |
| Teka-teki Rimba | 9 peta tersambung portal, pecahkan teka-teki | Pingsan | MAIN |
| Bertahan | Hidup selama mungkin, bos tiap 60 detik | Pingsan | MAIN |
| Mabar Lomba Tebang | Skor tertinggi di babak yang sama | Waktu habis | MAIN atau Sosial |

### Melanjutkan permainan
Game menyimpan keadaan permainan tiap 3 detik, saat aplikasi ke latar belakang, saat kembali ke menu, dan saat keluar. Satu simpanan per mode (Babak, Bertahan, Perburuan, Sumber Daya, Teka-teki).
Di layar MAIN kartu yang punya simpanan bertanda "Bisa dilanjutkan". Ketuk, lalu pilih **Lanjutkan** atau **Mulai baru**. Pemain dapat 2 detik kebal saat melanjutkan.
Simpanan hilang bila permainan selesai, atau sesudah game di-update ke versi baru. Mabar tidak bisa dilanjutkan.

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

- **10 senjata** dalam 5 jenis (kapak, pedang, belati, sihir, busur). Tiap karakter bersenjata hanya melihat dan memakai jenis yang cocok, dan punya satu senjata bawaan gratis:

| Karakter | Jenis | Bawaan |
|---|---|---|
| Penebang | kapak | Kapak Penebang |
| Ksatria | pedang, kapak | Pedang Ksatria |
| Penyihir, Tulang Penyihir | sihir, belati | Tongkat Sihir |
| Pemburu | busur, belati | Belati Kilat |
| Pengembara | belati, kapak | Kapak Lincah |
| Kerangka Insaf | pedang, kapak | Bilah Tulang |
| Kerangka Lincah | belati, busur | Belati Kilat |
| Kerangka Cilik | kapak, belati | Kapak Lincah |

Layar Karakter menampilkan angkanya: nyawa (dasar 5), kecepatan lari, dan isi jurus dalam persen, berikut selisih dari karakter dasar, misalnya `110% (+10)`.

### Toko
"Jual hasil hutan" menampilkan kartu per hasil: gambar 3D, stok, harga per buah, dan tombol Jual dengan jumlah koin yang didapat.

- **Upgrade**: Serangan, Pickaxe, Nyawa, Sepatu, Tenaga Jurus.
- **Koin** didapat dari musuh, pohon, peti, menjual hasil, misi, bonus harian, dan kemenangan bos.

## 5. Sosial

- **Profil**: nama, semboyan, provinsi, kota, kode teman 6 huruf, statistik. Provinsi dan kota bisa diisi otomatis dari lokasi HP (izin lokasi Android; koordinat tidak disimpan atau dikirim) dengan animasi radar selama mencari, atau lewat **Pilih dari daftar** (38 provinsi, 514 kabupaten/kota).
- **Cadangan progres**: otomatis ikut terkirim saat profil tersimpan ke server. Pulihkan di HP lain dengan kode pemulihan 16 karakter (rahasia). Dua HP dengan kode yang sama saling menimpa.
- **Papan rekor**: Saya, Teman, atau Semua pemain; urut skor terbaik, peta bos, atau musuh kalah (lewat server).
- **Teman**: tambah lewat kode, atau tombol "+ Teman" saat mabar. Sifatnya satu arah (daftar ikuti), belum ada permintaan pertemanan.
- **Mabar**: maksimal 4 orang di Wi-Fi atau hotspot yang sama. Semua main peta yang sama (benih acak sama). Yang dibagikan hanya posisi dan skor; pohon dan musuh milik masing-masing.
- **Undang teman**: membuka lembar Bagikan Android (WhatsApp, Telegram, medsos lain) berisi tautan unduh dan kode teman. Tautan itu langsung mengunduh APK terbaru. Tautan tidak bisa membuka game yang sudah terpasang.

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
lokasi.gd    provinsi dan kota dari GPS (LocationManager + Geocoder Android)
hias.gd      hiasan tombol, animasi menunggu, peta kecil
fx.gd        efek 3D: peluru, cakaran, animasi jurus
panduan.gd   popup Cara main bergambar
lapor.gd     sebab aplikasi tertutup sendiri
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

### Lokasi
Game meminta izin, lalu memakai titik terakhir yang diketahui HP bila umurnya di bawah 1 jam. Kalau tidak ada, HP diminta mencari titik baru dan game memeriksanya tiap detik sampai 20 detik. Nama daerah diambil dari Geocoder Android (perlu internet). Bila gagal, pesan menyebut langkah yang gagal.

### Aplikasi tertutup sendiri (tanpa kabel USB)
Android 11 ke atas mencatat sebab aplikasi berhenti (memori habis, galat mesin, macet, dan lain-lain). Saat game dibuka lagi, catatan itu dibaca bersama layar terakhir, pemakaian memori, model HP, dan baris galat dari log. Bila pemain sudah mengisi nama, laporan dikirim ke lembar **Laporan**. Laporan juga ikut pada pengaduan WhatsApp. Android 10 ke bawah tidak mendukung.

### Server profil
Game memanggil Apps Script dengan enam perintah:
- `crash`: laporan aplikasi tertutup sendiri (lembar Laporan).
- `backup` / `restore`: simpan dan ambil cadangan progres (lembar Cadangan). Lembar Riwayat mencatat tiap perubahan profil.
- `top`: papan peringkat; yang dikembalikan hanya nama, provinsi, dan angka.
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
- Pencarian lokasi, laporan tertutup sendiri, dan lembar Undang belum diuji di HP asli.
- Penyebab aplikasi tertutup sendiri belum diketahui; menunggu laporan pertama.
- Progres tersimpan di HP; cadangan server hanya untuk pemain yang sudah mengisi nama.

## 8. Rencana pengembangan (bertahap)

Sudah ada: cincin target, hindar, bantu kamera, hit-stop, getar kamera, angka damage melayang, pemilihan mode dalam satu tombol, pasif per karakter (nyawa, lari, jurus, koin).

| Tahap | Isi | Catatan |
|---|---|---|
| 1 | Tutorial interaktif pertama kali | Paling menentukan pemain baru bertahan atau tidak |
| 2 | Pola serang dan area bahaya khas tiap bos | Aturan di `game.gd`, gambar area di `world.gd` |
| 3 | Markas Rimba: bangunan dari kayu, batu bara, emas, kristal; koin pasif dan buff | Murni di `meta.gd`, bisa dites; ini identitas "Tycoon" |
| 4 | Skill pasif unik karakter bersenjata; modifikator tantangan sebelum ronde | Tambah kolom di `Data.CHARS` |
| 5 | Mabar: kirim gangguan saat combo x5 atau jurus; lawan bos bersama | Perlu pesan baru di `mabar.gd` |
| 6 | Pet pendamping | Model sederhana, satu kemampuan per pet |

Lainnya: musik berbeda saat bos, ukuran tombol bisa diatur, kostum, cerita singkat.

## 9. Pertanyaan untuk didiskusikan

- Mode mana yang jadi andalan? Babak, Perburuan Bos, atau Cari Sumber Daya?
- Apakah jumlah mode terlalu banyak untuk pemain baru?
- Berapa lama idealnya satu sesi main?
- Perlukah ada pemasukan (iklan atau pembelian), dan bagaimana agar tidak mengganggu?
- Siapa sasaran pemain (anak, remaja, umum)? Ini menentukan data apa yang boleh dikumpulkan.

## 10. Aset dan lisensi

Aset 3D, suara, dan huruf memakai lisensi bebas (CC0 dan OFL). Daftar lengkap ada di `godot/assets/CREDITS.md`.
