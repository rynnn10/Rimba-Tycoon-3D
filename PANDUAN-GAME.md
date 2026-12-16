# Rimba Tycoon: Panduan Lengkap (v3.11.0)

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
| Atur letak tombol | Pengaturan, Atur tombol | sama |
| Hindar (meluncur, kebal sebentar, jeda 1,2 dtk) | HINDAR | Shift |
| Jeda | Tombol jeda (dua garis) | Esc |
| Perbesar peta kecil | Ketuk petanya | (klik) |

Tombol SERANG otomatis memilih sasaran: musuh dulu, lalu benda teka-teki, lalu pohon atau batu terdekat. Cincin di tanah menunjukkan sasaran (merah musuh, kuning pohon/batu, biru teka-teki).
Saat menyerang musuh sambil diam, kamera pelan-pelan mengarah ke sasaran (bisa dimatikan di Pengaturan).

### Aturan dasar
- **Nyawa** 5, bisa bertambah dari upgrade dan karakter.
- **Hindar Sempurna**: tekan HINDAR 0,35 detik terakhir sebelum pukulan atau jurus bos mendarat, saat kamu masih di daerah merahnya. JURUS terisi 20% dan muncul "GESIT!".
- **Combo**: serang beruntun dengan jeda kurang dari 2 detik, pengali skor sampai x5.
- **JURUS** terisi dari pohon tumbang, batu pecah, dan musuh kalah.
- Musuh memberi aba-aba tanda `!` sebelum memukul. Menjauh atau lompat.
- Pohon, batu, dan badan musuh tidak bisa ditembus.
- **Item** (bentuk 3D berbeda): senjata emas (senjatamu sendiri berwarna emas), sepatu bot, jam, hati, magnet tapal kuda, perisai, kepingan salju, bom bersumbu, tumpukan koin.
- **Power-up**: senjata emas, Sepatu Kilat, +10 detik, +1 nyawa, Magnet, Perisai, Beku, Bom, Koin x2.

### Di layar permainan
- **Peta kecil**: pulau bulat bergaya miring. Segitiga = pohon, wajik = tambang, titik merah = musuh (ungu = bos), panah putih = kamu, "U" = utara. Ketuk untuk memperbesar, ketuk lagi untuk mengecilkan. Permainan tetap jalan.
- **Aba-aba musuh**: tanda `!` dan lingkaran merah di tanah menunjukkan daerah pukulan.
- **Peluru**: punya inti terang, ekor, dan bayangan. Bola salju putih, sihir ungu, bos merah muda. Pukulan jarak dekat terlihat sebagai tiga garis cakaran.
- **Senjata emas** (power-up atau bekal toko): senjata yang dipegang berubah emas 8 detik dan namanya mengikuti jenisnya (Kapak, Pedang, Belati, Tongkat, atau Busur Emas). Karakter tanpa senjata mendapat "Tenaga Emas": seluruh badan berselubung emas.

### Tampilan layar (HUD)
Kiri atas: hati dengan batang nyawa, nama daerah atau combo, dan kekuatan serang. Tengah atas: pita emas berisi waktu, skor, tujuan, dan baris isi kantong berikon. Kanan atas: tombol TOKO (Cari Sumber Daya), jeda, dan peta berbingkai kompas (U, T, S, B). Tombol aksi bulat berbingkai emas berikon: SERANG, JURUS (dengan persen), HINDAR, LOMPAT. Pesan tampil di pita bersayap. Menu jeda berupa kartu berikon.
**Atur tombol** (Pengaturan): seret SERANG, JURUS, HINDAR, LOMPAT ke tempat lain, perbesar atau perkecil (70% sampai 140%), atau kembalikan bawaan.
Info RAM di pojok kiri bawah diambil dari sistem Android (`Debug.getPss`).

### Warna musuh
Musuh yang modelnya sama dengan karakter pemain diberi warna lain: zombie coklat, hantu merah keunguan, vampir abu gelap, tengkorak merah gelap, kerangka ungu gelap. Warna karakter pemain tetap.

### Peristiwa acak (Cari Sumber Daya dan Bertahan)
Tiap 90 detik salah satu:
| Peristiwa | Isi |
|---|---|
| Pohon Emas | 15 detik untuk menebang: 10 koin berharga 4 dan sampai 3 kristal |
| Kristal Meteor | 15 detik untuk menambang (perlu Pickaxe): sampai 8 kristal dan 8 koin berharga 4 |
| Pedagang Misterius | 25 detik di tepi peta, dekati untuk membeli satu bekal atau upgrade setengah harga |

### Pola serang bos
Selain pukulan biasa, tiap 8 detik bos memakai jurus sesuai temanya (kena = 2 nyawa):
| Tema bos | Jurus | Cara menghindar |
|---|---|---|
| Hutan, Desa | Garis merah lalu menerjang | Minggir dari garis, atau lompat |
| Kuburan, Pantai | 3 sampai 5 lingkaran meteor dan memanggil 2 anak buah | Keluar dari lingkaran (lompat tidak menolong) |
| Salju, Gurun, Gua | Cincin gelombang melebar | LOMPAT saat cincin sampai |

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
Pengaturan, Cara main. Tujuh tab: Dasar, Karakter, Senjata, Jurus, Sumber daya, Musuh, Item. Selain Dasar, tiap isi punya gambar 3D dan angka lengkapnya. Tab Jurus memperagakan animasi tiap jurus berulang-ulang, dengan jangkauan dan efeknya. Daftar di kiri tidak melompat ke atas saat dipilih.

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

### Latihan karakter dan senjata
Di layar Karakter atau Senjata, tombol **Coba** membuka arena 30 detik berisi satu pohon dan satu boneka latihan yang tidak menyerang. Tidak ada hadiah dan tidak mengubah koin, bekal, atau misi.

### Gangguan mabar
Saat combo x5 atau memakai jurus, lawan dengan skor tertinggi mendapat gangguan acak (paling cepat tiap 8 detik): 2 musuh di dekatnya, kabut 4 detik, atau kaki beku 4 detik (lepas dengan mengetuk SERANG atau LOMPAT berulang).

## 4. Karakter, senjata, ekonomi

### Ekonomi (diperketat di v3.11.0)
- Harga karakter, senjata, dan upgrade **3 kali** harga lama. Karakter 450 sampai 6600 koin, senjata 300 sampai 4800 koin. Upgrade dasar: Serangan 240, Pickaxe 180, Nyawa 600, Sepatu 300, Tenaga Jurus 360, Tas 240 (naik tiap level).
- Bekal toko 2 kali: Obat 60, Perisai 80, Senjata Emas 120, Bom 140. Hidup lagi 200.
- Koin yang jatuh sekitar setengah dari sebelumnya. Peti: 3 sampai 5 koin berharga 4.
- **Cari Sumber Daya**: tas menampung 40 hasil (+20 tiap level upgrade Tas), tambang yang habis tidak tumbuh lagi dalam perjalanan itu, dan peti hanya 3 per perjalanan. Tas penuh: tambang tidak bisa dipukul sampai hasil dibawa pulang lewat TOKO. Memulai perjalanan baru mengisi tambang lagi.
- Koin dan hasil yang sudah dimiliki pemain tidak dikurangi.

### Markas Rimba (tombol Markas di menu utama)
| Bangunan | Level | Biaya level 1 (dikali level berikutnya) | Manfaat |
|---|---|---|---|
| Pos Penebang | 10 | 30 kayu, 8 bara, 120 koin | 12 koin per jam per level, tersimpan sampai 8 jam, ambil dengan Kumpulkan |
| Dapur Rimba | 5 | 60 kayu, 12 bara, 200 koin | Masak bekal untuk permainan berikutnya |
| Altar Relik | 5 | 10 emas, 3 kristal, 300 koin | Jimat permanen: 1 slot, 2 slot mulai level 3 |

Bekal: **Sup Jamur** (Dapur Lv1; 15 kayu, 40 koin) memulihkan 1 nyawa tiap 30 detik di Lv1, makin cepat tiap level. **Kopi Rimba** (Dapur Lv2; 25 kayu, 60 koin) membuat JURUS 25% lebih cepat penuh, +5% tiap level.
Jimat: **Magnet** (15 emas, 2 kristal), **Kritis** (25 emas, 6 kristal; kadang serangan 2 kali), **Tebang Cepat** (20 emas, 4 kristal). Efeknya menguat mengikuti level Altar.

### Misi harian
Di Prestasi, Papan Misi: 3 misi acak yang berganti tiap hari (misalnya pakai HINDAR 10 kali, kalahkan bos, jual 20 kayu), hadiah 60 sampai 150 koin.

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
barang.gd    bentuk 3D item dan koin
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
`user://config.cfg` di HP: pengaturan, babak terbuka, bintang, dan profil. Menghapus data aplikasi menghapus progres di HP. Pemain yang sudah mengisi nama bisa memulihkannya dari cadangan server dengan kode pemulihan (lihat bagian Sosial).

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
../SIMULASI-HP.bat                               # dua jendela seukuran HP
godot --headless --path . --script tests.gd      # harus GAGAL: 0
godot --path . alat/foto.tscn -- <folder>        # tangkapan layar
python rilis.py patch "sebelum => sesudah"       # bangun dan terbitkan
```

## 7. Keterbatasan saat ini

- Belum diuji menyeluruh di berbagai HP (sentuh, kelancaran, rotasi, mabar antar HP).
- Keseimbangan angka (harga baru, batas tas, Markas, damage, jurus bos) belum diuji oleh pemain.
- Pembacaan RAM, gangguan mabar, dan geser tombol belum diuji di HP asli.
- Keluar lalu memulai perjalanan baru di Cari Sumber Daya mengisi tambang lagi.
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
| 4 | Skill pasif unik karakter bersenjata; modifikator tantangan sebelum ronde | Tambah kolom di `Data.CHARS` |
| 5 | Mabar: lawan bos bersama | Perlu pesan baru di `mabar.gd` |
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
