# Rimba Tycoon: Panduan Lengkap (v5.39.0)

Dokumen ini menjelaskan cara bermain, fitur, dan cara kerja sistem. Tujuannya sebagai bahan diskusi dengan kolaborator dan AI.
Terakhir diubah: Rabu, 30/12/2026 14:23 WIB. © 2026 Riyan.

## 1. Ringkasan

| Hal | Isi |
|---|---|
| Jenis | Game arcade aksi 3D: tebang pohon, lawan musuh, kumpulkan sumber daya |
| Platform | Android (APK), bisa dijalankan di PC untuk uji |
| Mesin | Godot 4.7.2, GDScript, renderer GL Compatibility |
| Bahasa tampilan | Indonesia |
| Koneksi | Bisa dimainkan tanpa internet. Internet dipakai untuk update, profil, dan cari teman |
| Distribusi | GitHub Releases (`rynnn10/rimba-tycoon-rilis`), update otomatis di dalam game |

### Alur aplikasi dari buka sampai keluar
1. Dibuka: animasi judul dan karakter. Game membaca simpanan, memeriksa apakah sesi lalu tertutup sendiri, memberi bonus harian, lalu memeriksa versi baru.
2. Pemain baru (belum punya statistik) langsung masuk **tutorial**. Pemain lama masuk **menu utama**.
3. Menu utama, tombol **MAIN**: pilih mode. Mode yang punya simpanan menawarkan Lanjutkan. Babak dan Perburuan Bos menampilkan pilihan **Tantangan** lebih dulu.
4. Selama main: aturan dihitung tiap frame, keadaan disimpan tiap 3 detik.
5. Selesai: hasil masuk gudang, profil disimpan dan dikirim ke server (bila sudah mengisi nama), lalu kembali ke menu untuk belanja, membangun Markas, atau main lagi.
6. Keluar: tekan Kembali dua kali, konfirmasi. Permainan yang belum selesai bisa dilanjutkan.

### Lingkar permainan
Main, kumpulkan koin dan hasil hutan, beli upgrade, karakter, atau senjata, bangun Markas (koin pasif, bekal, jimat, pet), lalu tantang peta, bos, dan tantangan yang lebih berat.

## 2. Cara bermain

### Menu utama
| Letak | Isi |
|---|---|
| Kiri atas | Pengaturan, Tampilan, Bagikan. Judul dan pita berada rata tengah satu sama lain |
| Tengah atas | Gudang: koin, kayu, batu bara, emas, kristal. Tombol **+** membuka Toko. |
| Kanan atas | Kartu profil: wajah karakter, nama, babak terbuka, Edit Profil. Di bawahnya jam, hari, dan tanggal (turun sendiri bila kartunya lebih tinggi karena gelar) |
| Kiri | Logo, lalu MARKAS, BEKAL, SOSIAL, PRESTASI |
| Kanan bawah | Tombol MAIN |
| Tengah bawah | Info FPS dan `ms/frame` sebagai satu teks polos (RAM bila dinyalakan), di atas strip Ambil semua. Saat Mabar angkanya ping. Versi, tanggal dan jam pembaruan, hak cipta |

**Lencana merah** menunjukkan hal yang bisa dilakukan sekarang, dan angka yang sama muncul lagi di dalamnya:

| Tombol | Angka | Di dalamnya |
|---|---|---|
| MARKAS | +1 bila Pos Penebang sudah mengumpulkan minimal 1 jam koin, +1 bila Kebun siap panen | Tombol Kumpulkan dan Panen |
| BEKAL | Upgrade yang koinnya cukup ditambah poin skill yang belum dipakai | Kartu Toko dan Pohon Skill |
| SOSIAL | Permintaan pertemanan yang menunggu | Kartu Teman |
| PRESTASI | Hadiah misi harian, panjang, dan mingguan yang belum diambil, +1 bila hadiah Login belum diambil | Kartu Misi dan Login 7 Hari |

Angka di atas 9 ditulis "9+".

### Popup bertumpuk
Popup yang dibuka dari tombol di dalam popup lain menumpuk di atasnya, dan menutupnya (tombol x atau tombol kembali HP) **kembali ke popup asal**, bukan ke permainan kosong. Contoh: layar hasil babak, Toko, tutup, kembali ke layar hasil (dulu permainan macet tanpa tombol). Popup yang hanya digambar ulang (judulnya beda angka saja, seperti "Toko Desa · 50 koin" sesudah beli) tidak menumpuk. Tombol yang menutup semuanya (Lanjut, Menu, Mulai) tetap menutup seluruh tumpukan. Bila sebuah jenis popup dibuka lagi padahal sudah ada di bawah, tumpukan dipotong sampai situ supaya tidak menumpuk tanpa henti.

### Atur halaman utama (Pengaturan, Atur halaman utama)
Setiap bagian bisa dipindah, diperbesar atau diperkecil (50% sampai 150%), dan disembunyikan: Pengaturan, Tampilan, Bagikan, Jam & tanggal, Info FPS, Gudang, Kartu profil, Judul, Papan tombol, MAIN, dan Versi. Pengaturan dan MAIN tidak bisa disembunyikan supaya pemain tidak terkunci.
- Ketuk sebuah bagian (semuanya berbingkai tipis), lalu seret untuk memindah. Bingkai emas berdenyut menandai yang dipilih.
- Panel di tengah layar: Kecilkan, Besarkan, saklar Tampilkan, Pindahkan panel ini (atas atau bawah), Kembalikan bawaan, Selesai.
- Bagian yang disembunyikan tetap terlihat samar selama mengatur, supaya bisa ditampilkan lagi. Bagian tidak bisa digeser keluar layar.
- Disimpan di `Sfx.opt.menu` sebagai `{kunci: [geser x, geser y, besar, tampil]}`. Kunci lama `saran` (pita Langkah Berikutnya, dihapus di v5.21.0) diabaikan saja; setelan bagian lain tetap. Posisi Info FPS saat main diatur terpisah di **Atur HUD & tombol**.
- Tombol Tampilan dan Bagikan tidak ada di Pengaturan, karena sudah ada di halaman utama (dari menu jeda, "Suara & Tampilan" ada di Pengaturan).
- Di Pengaturan, tombol disusun dua kolom. Bila jumlahnya ganjil, tombol terakhir melebar selebar dua kolom. Popup menu (Bekal, Sosial, Prestasi) digambar ulang saat kita kembali ke sana, jadi angka lencananya selalu terbaru sesudah belanja atau menjawab permintaan (dulu harus ditutup dan dibuka lagi). Semua pesan kecil kini membal masuk, dan hasil penting (permintaan terkirim, teman diterima, pemain masuk room) memakai kartu perayaan dengan percikan warna.

Angka gudang, nama, dan lencana disegarkan sendiri sesudah belanja atau mengambil hadiah.

Ikon gudang (di menu dan di layar permainan) dan ikon empat tombol utama memakai gambar 3D berwarna.

### Tutorial 60 detik
Jalan otomatis untuk pemain baru, bisa diulang di Pengaturan, Ulang tutorial. Panah kuning menunjuk tombol yang dimaksud.
1. Tebang 2 pohon.
2. Kalahkan 2 musuh.
3. Bos mini: waktu melambat saat ia memberi aba-aba. Tekan HINDAR tepat waktu (GESIT!). Sebelum itu bos kebal.
4. JURUS terisi penuh, pakai untuk menang.

Hadiah: **Pos Penebang Lv 1 gratis**. Di tutorial pemain tidak bisa pingsan. Bisa dilewati lewat menu jeda (tanpa hadiah).

### Kontrol
| Aksi | HP | PC |
|---|---|---|
| Jalan | Joystick (sisi kiri layar) | WASD |
| Putar kamera | Geser sisi kanan | (geser tetikus sisi kanan) |
| Serang / tebang / tambang | Tahan SERANG | E |
| Jurus | JURUS (saat penuh) | Q |
| Lompat | LOMPAT | Spasi |
| Atur HUD & tombol | Pengaturan, Atur HUD & tombol | sama |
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
- **Musik** dipercepat saat bos hidup atau waktu babak tinggal 10 detik.
- **Tas penuh**: tulisan "TAS PENUH!" di atas karakter dan panah berkedip di tombol TOKO.

### Di layar permainan
- **Peta kecil**: pulau bulat bergaya miring. Segitiga = pohon, wajik = tambang, titik merah = musuh (ungu = bos), panah putih = kamu, "U" = utara. Ketuk untuk memperbesar, ketuk lagi untuk mengecilkan. Permainan tetap jalan.
- **Aba-aba musuh**: tanda `!` dan lingkaran merah di tanah menunjukkan daerah pukulan.
- **Peluru**: punya inti terang, ekor, dan bayangan. Bola salju putih, sihir ungu, bos merah muda. Pukulan jarak dekat terlihat sebagai tiga garis cakaran.
- **Senjata emas** (power-up atau bekal toko): senjata yang dipegang berubah emas 8 detik dan namanya mengikuti jenisnya (Kapak, Pedang, Belati, Tongkat, atau Busur Emas). Karakter tanpa senjata mendapat "Tenaga Emas": seluruh badan berselubung emas.

### Tampilan layar (HUD)
Kiri atas: hati dengan batang nyawa, nama daerah atau combo, dan kekuatan serang. Tengah atas: pita emas berisi waktu, skor, tujuan, dan baris isi kantong berikon. Kanan atas: tombol TOKO (Cari Sumber Daya), jeda, dan peta berbingkai kompas (U, T, S, B). Tombol aksi bulat berbingkai emas berikon: SERANG, JURUS (dengan persen), HINDAR, LOMPAT. Pesan tampil di pita bersayap. Menu jeda berupa kartu berikon.
**Atur HUD & tombol** (Pengaturan, juga dari menu jeda): cara pakainya sama dengan Atur halaman utama. Ketuk sebuah bagian lalu seret; bingkai emas berdenyut menandai yang dipilih. Panelnya: Kecilkan, Besarkan (50% sampai 150%), Tampilkan, Pratinjau (Standar, Lawan Bos, Mabar & Toko), Pindahkan panel, Undo (satu langkah), Kembalikan bawaan, Selesai.
- Bagian: Joystick, SERANG, Jeda (tidak bisa disembunyikan), JURUS, HINDAR, LOMPAT, Nyawa & SERANG, Pita Tujuan & Skor, Bilah Nyawa Bos, Peta Kecil, Info FPS & RAM, Pesan Pita, TOKO / CHAT / INFO.
- Bagian tersembunyi tampak samar saat mengatur, dan tidak bisa digeser keluar layar. Tutorial selalu menampilkan semuanya.
- Disimpan di `Sfx.opt.hud` sebagai `{kunci: [geser x, geser y, besar, tampil]}`. Atur tombol versi lama terbawa otomatis.
Info RAM di pojok kiri bawah diambil dari sistem Android (`Debug.getPss`). Bila pemakaian melewati 1,2 GB, mode ringan menyala sendiri.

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
| Tusuk Naga | Sembah keris lalu tiga tusukan, dengan bilah cahaya emas berputar |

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
| Ekspedisi | Perjalanan RPG 7 zona panjang sampai bos, 3 ekspedisi berurutan | Bos kalah (tamat) atau pingsan | MAIN |
| Bertahan | Hidup selama mungkin, bos tiap 60 detik | Pingsan | MAIN |
| Rantai Bos | 3 atau 5 bos beruntun | Semua bos kalah atau pingsan | MAIN |
| Jaga Api Unggun | Lindungi api dari gelombang musuh | Api padam atau pingsan | MAIN |
| Tantangan Kilat | Bertahan 90 detik dengan aturan khusus hari itu | Waktu habis atau pingsan | MAIN |
| Mabar Lomba Tebang | Skor tertinggi di babak yang sama | Waktu habis | MAIN atau Sosial |
| Mabar Jaga Api | Jaga api selama mungkin bareng teman (Wi-Fi atau online, v5.24.0) | Api padam, atau semua pingsan | Lobi Mabar |
| Mabar Lawan Bos Bersama | Kalahkan satu bos bareng teman | Bos kalah, atau semua pingsan | MAIN atau Sosial |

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
**Kurir Burung** datang tiap 2 menit dan menunggu 20 detik (titik putih di peta kecil). Dekati untuk menyetor isi tas ke gudang tanpa keluar peta.
**Tambang habis** diingat per daerah selama **10 menit** waktu nyata: keluar lalu masuk lagi tidak mengisinya. Peti juga ikut dihitung.

### Teka-teki Rimba
Jenis: urutan kristal, tuas yang saling membalik, batu angka, dorong peti, cari 3 kunci di pohon. Peta selesai membuka portal ke peta sebelah.

### Ekspedisi (v4.0.0)
Perjalanan berzona seperti RPG. Tiap ekspedisi punya **7 zona** yang tersambung gerbang hijau. Zona berupa persegi panjang panjang (sekitar 36 x 80 m, kemah 30 x 48 m, bos 44 x 60 m), bukan pulau bulat. Hanya satu zona yang dimuat sekali waktu, jadi memori HP tetap datar.

| Zona | Isi | Gerbang depan terbuka bila |
|---|---|---|
| 1. Tepi Gerbang | Pohon, tambang, musuh penjaga, penduduk pemberi misi kayu | Kalahkan 4 musuh |
| 2. Lembah (cabang) | Tiga gerbang: Jalur Atas, Jalur Bawah, dan kembali | Jalur Atas bebas. Jalur Bawah (jembatan) butuh **5 kayu**, yang dipotong saat lewat |
| 3. Jalur Atas | Banyak musuh, peti harta, **Pintu Retak** | Bebas |
| 3. Jalur Bawah | Aman, banyak kayu dan batu bara | Bebas |
| 4. Kuil (teka-teki) | Teka-teki dari Teka-teki Rimba | Teka-teki selesai (dapat koin) |
| 5. Kemah | Aman dari gelombang musuh. **Api unggun**, penduduk misi bunuh, Pintu Retak | Bebas |
| 6. Bos | Bos tema, pengawal, 3 peti harta saat bos kalah | Tidak ada, bos kalah berarti tamat |

- **Tiga ekspedisi**: Rimba Terlarang (hadiah tamat 400 koin), Makam Sunyi (700, terbuka sesudah Rimba Terlarang tamat), Gurun Kutukan (1000, terbuka sesudah Makam Sunyi tamat). Ulangi kapan saja dari awal.
- **Api unggun**: berdiri di dekatnya, pulihkan **2 nyawa** sekali per kunjungan dan jadikan kemah itu **titik simpan**. Sesudah pingsan, tombol "Coba lagi dari kemah" gratis mulai dari kemah terakhir, kantong tetap dibawa pulang. Di layar pilih ekspedisi ada juga "Lanjut dari kemah".
- **Penduduk (tanda !)**: dekati, ketuk Terima misi. Misi **kayu**: serahkan 10 (atau 8) kayu dari kantong, hadiah koin dan peti harta. Misi **bunuh**: kalahkan 3 musuh tertentu di zona itu, hadiah koin dan **buff serangan +20%** sampai ekspedisi berakhir. Hadiah tidak bisa diambil dua kali, dan status misi tersimpan walau kamu keluar zona.
- **Pintu Retak**: batu retak (HP 9) yang hanya pecah bila beliung **Lv 2 atau lebih**, karakter dengan pasif tambang (Togar), atau terkena **Bom** (jarak 8 m). Isinya 3 kristal dan 6 koin. Sekali dibuka, tidak muncul lagi.
- **Cerita**: tiap masuk zona muncul pita satu kalimat. Papan atas menampilkan nama zona (mis. "Kuil Lumut 5/7") dan tujuan (Musuh 2/4, Teka-teki, Istirahat, Kalahkan bos).
- **Peta kecil**: di zona panjang peta berpusat di kamu dan menampilkan radius 24 m. Ketuk peta untuk membuka **Peta Jalur**: simpul tiap zona dan garis gerbangnya, zona belum dikunjungi tampil "???", lingkaran emas = posisi sekarang.
- **Kantong**: tiap pindah zona kantong disimpan ke gudang, nyawa, jurus, dan bekal ikut terbawa.
- **Aturan arena**: arena bulat lama tidak berubah. Zona Ekspedisi memakai batas persegi panjang (`Game.clamp_in`), musuh dan benda diletakkan di dalam persegi panjang itu.

### Latihan karakter dan senjata
Di layar Karakter atau Senjata, tombol **Coba** membuka arena 30 detik berisi satu pohon dan satu boneka latihan yang tidak menyerang. Tidak ada hadiah dan tidak mengubah koin, bekal, atau misi.

### Gangguan mabar
Saat combo x5 atau memakai jurus, lawan dengan skor tertinggi mendapat gangguan acak (paling cepat tiap 8 detik): 2 musuh di dekatnya, kabut 4 detik, atau kaki beku 4 detik (lepas dengan mengetuk SERANG atau LOMPAT berulang).

### Lawan Bos Bersama (co-op)
Di lobi mabar, host menekan **Lawan Bos: <nama bos>** (peta bos tertinggi yang sudah dibuka host). 2 sampai 4 pemain di Wi-Fi yang sama.
- Semua pemain melawan gelombang musuh yang sama, lalu bos yang sama (v4.5.0).
- **Nyawa bos dipakai bersama**: pukulan siapa pun mengurangi bos yang sama. Nyawa bos = biasa x (1 + 0,75 x (pemain - 1)). Posisi dan nyawa bos sama di semua HP.
- Pemain yang pingsan menunggu **20 detik**. Teman berdiri di dekatnya dan **menahan SERANG 3 detik** untuk membangunkannya (bangun dengan 2 nyawa).
- Menang bila bos tumbang, termasuk bagi yang sedang pingsan. Kalah bila semua pingsan.
- Tantangan dan gangguan tidak berlaku di co-op.

### Tantangan (sebelum Babak atau Perburuan Bos)
Boleh tidak dipilih, paling banyak 2. Hadiah koin (koin yang dipungut, bonus bintang, dan hadiah bos) bertambah dan dijumlahkan.

| Tantangan | Efek | Hadiah | Berlaku di |
|---|---|---|---|
| Mode Keras | Musuh 30% lebih cepat, pukulan dan jurus bos +1 nyawa | Koin +50%, bos 50% menjatuhkan 1 kristal | Babak, Perburuan |
| Tanpa Bekal | Tanpa masakan, jimat, pet, dan item di tanah (masakan tidak terpakai) | Koin +35% | Babak, Perburuan |
| Pacu Waktu | Waktu berkurang 15 detik | Koin +40% | Babak |

## 4. Karakter, senjata, ekonomi

### Pasif karakter
| Pasif | Efek | Karakter |
|---|---|---|
| Tukang tebang | Tebang 20% lebih kuat ke pohon, 20% peluang kayu ganda | Penebang, Tengkorak Gembul, Kerangka Cilik |
| Perisai alami | Menahan 1 pukulan tiap 20 detik ("DITAHAN!") | Ksatria, Kerangka Insaf, Zombie Jinak |
| Fokus | Tiap serangan yang kena musuh mengisi JURUS 2% lebih | Penyihir, Tulang Penyihir, Vampir Tobat |
| Penembak | Jangkauan serangan jarak jauh +25% | Pemburu, Penjaga Hutan, Kerangka Lincah |
| Pemikul | Lari 15% lebih cepat saat tas penuh | Pengembara, Karyawan Toko, Hantu Baik |
| Berkah Flora | 25% peluang +1 kayu saat pohon tumbang dan +1 kristal saat tambang pecah. JURUS terisi 15% lebih cepat di tema Hutan | Pawana |
| Insting Tambang | Tambang dan peti 30% lebih kuat tanpa upgrade Pickaxe, tas +15 | Togar |

### Pet pendamping (Kandang Rimba di Markas, satu yang aktif)
| Pet | Level Kandang | Kemampuan |
|---|---|---|
| Tupai Lincah | 1 | Menarik dan memungut koin dalam radius 4 |
| Serigala Hutan | 2 | Menggigit musuh terdekat dalam jangkauanmu, 1 kerusakan tiap 2 detik |
| Burung Hantu | 3 | Panah kuning menunjuk peti harta terdekat di Cari Sumber Daya |

### Modal awal pemula
Tutorial memberi Pos Penebang Lv 1. Misi **Pemula: selesaikan babak** memberi 60, 80, dan 120 koin untuk 1, 2, dan 3 babak. Misi **Pemula: bangun Pos Penebang** memberi 100 koin.

### Ekonomi (diperketat di v3.11.0)
- Harga karakter, senjata, dan upgrade **3 kali** harga lama. Karakter 450 sampai 6600 koin, senjata 300 sampai 4800 koin. Upgrade dasar: Serangan 240, Pickaxe 180, Nyawa 600, Sepatu 300, Tenaga Jurus 360, Tas 240 (naik tiap level).
- Bekal toko 2 kali: Obat 60, Perisai 80, Senjata Emas 120, Bom 140. Hidup lagi 200.
- Koin yang jatuh sekitar setengah dari sebelumnya. Peti: 3 sampai 5 koin berharga 4.
- **Cari Sumber Daya**: tas menampung 40 hasil (+20 tiap level upgrade Tas), tambang yang habis tidak tumbuh lagi dalam perjalanan itu, dan peti hanya 3 per perjalanan. Tas penuh: tambang tidak bisa dipukul sampai hasil dibawa pulang lewat TOKO. Tambang daerah penuh lagi sesudah 10 menit.
- Koin dan hasil yang sudah dimiliki pemain tidak dikurangi.

### Markas Rimba (tombol Markas di menu utama)
| Bangunan | Level | Biaya level 1 (dikali level berikutnya) | Manfaat |
|---|---|---|---|
| Pos Penebang | 10 | 30 kayu, 8 bara, 120 koin | Per jam per level: 12 koin, 2 kayu, 0,5 bara. Tersimpan sampai 8 jam, ambil dengan Kumpulkan |
| Dapur Rimba | 5 | 60 kayu, 12 bara, 200 koin | Masak bekal untuk permainan berikutnya |
| Altar Relik | 5 | 10 emas, 3 kristal, 300 koin | Jimat permanen: 1 slot, 2 slot mulai level 3 |
| Kandang Rimba | 3 | 50 kayu, 10 bara, 250 koin | Membuka pet pendamping, satu per level |
| Bengkel | 3 | 80 kayu, 20 bara, 300 koin | Ramuan, Batu Asah (25 bara, 6 emas, 1 taring), Jimat Taring; tiap level membuka resep |
| Kebun Rimba | 3 | 40 kayu, 150 koin | Bibit Pohon 2 jam (30 kayu), Pohon Arang 4 jam (14 bara), Tanaman Obat 6 jam (1 obat) |

Bekal: **Sup Jamur** (Dapur Lv1; 15 kayu, 40 koin) memulihkan 1 nyawa tiap 30 detik di Lv1, makin cepat tiap level. **Kopi Rimba** (Dapur Lv2; 25 kayu, 60 koin) membuat JURUS 25% lebih cepat penuh, +5% tiap level.
Jimat: **Magnet** (15 emas, 2 kristal), **Kritis** (25 emas, 6 kristal; kadang serangan 2 kali), **Tebang Cepat** (20 emas, 4 kristal). Efeknya menguat mengikuti level Altar.

### Misi harian
Di Prestasi, Papan Misi: 3 misi acak yang berganti tiap hari (misalnya pakai HINDAR 10 kali, kalahkan bos, jual 20 kayu), hadiah 60 sampai 150 koin.

### Koleksi dan prestasi
**Prestasi, Koleksi**: 14 jenis musuh dan 7 bos, lengkap dengan model 3D dan jumlah dikalahkan. Yang belum pernah dikalahkan tampil sebagai bayangan "???". Latihan dan tutorial tidak dihitung.
**Misi panjang** baru: Hindar Sempurna (25, 100) dan kumpulkan kristal (50, 200), selain kayu, emas, batu bara, musuh, bos, dan babak.

- **18 karakter**. Sebagian memegang senjata pilihan. Karakter tanpa senjata punya serangan dan jurus sendiri:

| Karakter | Serangan | Jurus |
|---|---|---|
| Penjaga Hutan | Panah daun jarak jauh | Akar Hutan: musuh terikat 3 detik |
| Karyawan Toko | Lempar barang | Hujan Koin |
| Zombie Jinak | Cakar | Auman: pulih 2 nyawa, musuh kaget |
| Vampir Tobat | Gigitan bayangan | Isap Darah: nyawa pulih per musuh |
| Hantu Baik | Bola arwah | Tabir Arwah: kebal 8 detik |
| Tengkorak Gembul | Lempar tulang | Gempa: area luas |
| Pawana (Dukun Rimba, 3900 koin) | Tongkat Alam melontarkan daun hijau. Damage 12, jangkauan 4,5, sedang | Akar Penjerat: semua musuh dalam jangkauan 9 terikat 3,5 detik, terluka 0,4 per detik, dan jatuh 2-3 koin |
| Togar (Penambang Ulung, 4200 koin) | Beliung Baja berat dan melingkar, kena semua musuh dalam jangkauan 2,8. Damage 18, lambat | Hantaman Seismik: musuh terpental 3 meter dan semua batu dan tambang dalam jangkauan 9 langsung pecah |
| Jaka Pendekar (premium, 15000 koin) | Keris, tebasan cepat. Damage 16, jangkauan 3 | Jurus Tusuk Naga: musuh dalam jangkauan 9 terluka berat dan kaget 2,5 detik, kebal 3 detik |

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

**Pawana**: nyawa 5, lari 105% (+5), jurus 115% (+15). **Togar**: nyawa 6 (+1), lari 95% (-5), jurus 100%. Keduanya memegang alat khasnya sendiri (tongkat sulur berkristal, beliung baja) dan tidak memakai senjata toko. Pawana berjubah daun dengan topeng kayu, Togar bertopi lentera dengan tas kristal. Model dirakit dari karakter petualang yang sudah ada ditambah bentuk dasar, karena tidak ditemukan model gratis yang cocok. Kera Penjarah dibuat ulang lebih detail (v3.14.1): badan membungkuk, bulu bertekstur serat, wajah dengan alis garang dan taring, ikat kepala merah berekor, pentungan berduri, sabuk, kantong, dan ekor.

### Musuh baru
| Musuh | Nyawa | Perilaku | Cara melawan | Jarahan | Muncul di |
|---|---|---|---|---|---|
| Golem Akar | 18 (kecepatan 0,9) | Lambat, tebal, kebal terdorong. Memukul dengan lingkaran merah dan tanda !. Tiap 8 detik **Hentakan Bumi**: lingkaran merah muncul di bawah kakimu dan meledak 1 detik kemudian, 2 nyawa | HINDAR atau LOMPAT tepat waktu (Hindar Sempurna dihitung) | Kayu 3-5, batu bara 1, 30% kristal 1 | Hutan, Gua. Juga Bertahan sesudah ±3 menit |
| Kera Penjarah | 3 (kecepatan 4,2) | Berputar mengitarimu pada jarak ±5 dan melempar kelapa cepat. Bila kena, 50% peluang **Curi Tas**: 3 koin dari tas jatuh ke tanah dan harus dipungut lagi ("TAS DICURI!") | Serangan jarak jauh, atau jurus jerat | Koin 2-4, 15% buah pemulih 1 nyawa | Hutan, Bajak Laut |

Di Babak Tebang kedua musuh belum keluar, karena daftar musuh babak hanya memakai jenis awal tiap tema. Mereka keluar di Perburuan Bos, Cari Sumber Daya, Teka-teki Rimba, dan Bertahan.

### Toko
"Jual hasil hutan" menampilkan kartu per hasil: gambar 3D, stok, harga per buah, dan tombol Jual dengan jumlah koin yang didapat.

- **Upgrade**: Serangan, Pickaxe, Nyawa, Sepatu, Tenaga Jurus.
- **Koin** didapat dari musuh, pohon, peti, menjual hasil, misi, bonus harian, dan kemenangan bos.

## 4.2 Pembaruan v4.2.0: makhluk hidup, info teka-teki, markas 3D

- **Makhluk lebih hidup.** Golem Batu, Kaktus Hidup, Golem Akar, Boneka Salju, Kera Penjarah, Lebah, dan Kelelawar kini punya bagian yang bergerak sendiri: kepala menoleh, lengan dan kaki mengayun saat berjalan, badan bernapas dan memipih sedikit, ekor kera mengibas, sayap lebah dan kelelawar mengepak, mata berkedip tiap ±3,6 detik. Saat bersiap memukul badan condong ke depan. Detail baru: mata putih dan duri golem, retakan bercahaya dan lumut golem batu, topi, syal, dan kancing boneka salju. Lebah punya mata majemuk biru besar dengan pupil dan kilau, sungut, sengat, kaki, dan dua pasang sayap.
- **Koleksi musuh.** Tombol daftar tidak lagi bergeser sendiri saat diketuk (tombol tidak menyimpan fokus dan posisi gulir dikunci). Pratinjau musuh sekarang bergerak: makhluk rakitan berjalan lalu diam bergantian, musuh berkerangka memainkan diam, lari, serang, dan kena pukul bergiliran. Entri yang dipilih berwarna emas.
- **Teka-teki.** Lampu baru: kristal berputar di atas tapak batu, tuas bergagang yang turun naik, batu angka berbingkai rune. Tiap benda punya cincin di tanah, tiang cahaya, dan kerlip saat menyala. Papan petunjuk kayu berdiri di tiap teka-teki dengan judul dan cara singkat. Mendekati papan atau benda membuka popup **Info teka-teki** (gambar 3D, 4 langkah, tips) sekali per jenis tiap sesi. Dari menu Jeda ada tombol "Info teka-teki" untuk membukanya lagi. Teksnya ada di `Puzzle.INFO`. Berlaku di Teka-teki Rimba dan Ekspedisi.
- **Markas Rimba.** Di latar menu utama kini berdiri diorama markas 3D: pos penebang, dapur berasap, kandang, dan altar. Bangunan membesar sesuai level, lahan belum dibangun tampil sebagai tapak dengan bendera. Popup Markas memuat pratinjau yang sama di bagian atas.
- **Kartu profil menu.** Di bawah nama ada lencana jumlah teman dan rekor.

## 4.3 Pembaruan v4.3.0: jurus andalan, cuaca, foto bug

- **Makhluk lebih nyata.** Golem Batu kini tersusun dari bongkah batu bersisi kasar dengan inti kristal dan jari batu. Golem Akar berkulit kayu bertekstur, dibelit sulur dan daun. Kaktus Hidup punya rusuk, rumpun duri, dan bunga. Kelelawar punya sayap selaput bertulang jari, telinga runcing, moncong, dan taring.
- **Jurus andalan** tampil saat musuh bersiap memukul dan di pratinjau Koleksi musuh: Golem Batu dan Golem Akar menghentak dua tangan dari atas, Kaktus mengembang lalu berputar, Boneka Salju melempar, Kera mengayun pentungan, Kelelawar menukik, Lebah menusuk dengan sengat. Musuh berkerangka di pratinjau memperagakan serangan khasnya berulang.
- **Cuaca per tema** (menu utama dan saat main): Hutan berkabut tipis, Kuburan kabut pekat, Bajak Laut hujan, Pasar kabut ungu, Salju hujan salju, Gurun pasir beterbangan, Gua kabut biru. "Grafis hemat" mematikan cuaca.
- **Menu utama:** geser satu jari sekarang memutar pandangan (bukan menggeser peta). Cubit tetap untuk zoom.
- **Teka-teki:** tombol **INFO** di bawah peta kecil membuka penjelasan teka-teki kapan saja.
- **Peta kecil besar** ditutup dengan ketukan di mana saja.
- **Info FPS/RAM** disembunyikan selama popup terbuka.
- **Foto bug:** Pengaduan, "Balon foto bug". Balon FOTO BUG mengambang (bisa digeser); buka layar bermasalah, ketuk, lalu seret kotak pada bagian yang rusak ("Pakai kotak") atau "Seluruh layar".
- **Pakai lokasiku:** pesan gagal sekarang menampilkan isi galat Android, bukan nama objek Java.

## 4.4 Pembaruan v4.4.0: lokasi, koleksi musuh, cuaca

- **Pakai lokasiku** diperbaiki. Galat `provider "<null>" does not exist` muncul karena `list.get(i)` milik Java tertabrak `Object.get()` Godot. Sekarang nama penyedia (`fused`, `network`, `gps`, `passive`) ditulis langsung dan hasil Geocoder diambil lewat `iterator().next()`.
- **Info FPS/RAM** sekarang selapis dengan teks versi: berada di bawah semua tombol dan popup.
- **Koleksi musuh** berupa kisi 3 kolom tanpa gulir, jadi daftar tidak bisa bergeser sendiri. Pratinjau menghadap depan (tidak berputar), memperagakan jurus beserta efeknya (gelombang tanah, duri, lemparan, bola sihir, hisapan, pengikut).
- **Senjata musuh kerangka** (juga saat main): Kerangka pedang, Pencuri belati, Pendekar kapak, Penyihir tongkat, Bos Hutan kapak besar.
- **Golem Batu:** jari batu kini ikut lengan, bukan ikut kaki.
- **Kaktus** bergetar saat menyerang, tidak lagi berputar membelakangi.
- **Cuaca lebih nyata:** dua lapis kabut berserat, hujan miring dengan percikan dan kilat, salju bulat lembut dua ukuran, badai pasir dengan debu, kunang-kunang di Hutan dan butiran arwah di Kuburan dan Gua.
- **Saklar cuaca:** Suara & Tampilan, "Efek cuaca". Grafis hemat juga mematikannya.
- **Teka-teki:** tombol INFO pindah ke kiri tombol Jeda, papan petunjuk pindah ke samping supaya tidak tertimpa batang nyawa.

## 4.5 Perbaikan v4.4.1

- **Tombol INFO teka-teki** hanya muncul saat berdiri di dekat papan petunjuk. Popup otomatis sekali per jenis dan tombol di menu Jeda tetap ada.
- **Laporan "tertutup sendiri"** tidak pernah terisi karena galat yang sama dengan lokasi (`list.get(i)`). Sudah diperbaiki.
- **Ganti menu atau zona** lebih ringan: tanah dan cuaca tidak dibuat ulang bila temanya sama.
- **Tombol kembali HP** di layar pilih area foto bug sekarang berarti Batal.

## 4.6 Pembaruan v4.5.0: musuh mabar sama

Berlaku di **Lomba Tebang** dan **Lawan Bos Bersama** lewat Wi-Fi atau hotspot.

- **Host memegang musuh.** Jenis, posisi, nyawa, aba-aba, dan jurus bos sama di semua HP, dikirim 10 kali per detik.
- **Musuh mengejar pemain hidup yang paling dekat.** Luka, hindar, dan lompat tetap dihitung di HP masing-masing.
- **Hadiah untuk pemukul terakhir**: skor, koin, jarahan, rage, dan hitungan Koleksi. Di Lomba Tebang musuh jadi rebutan.
- **Pingsan jurus, pentalan Togar, ikatan akar, dan jam beku** milik tamu berlaku pada musuh bersama.
- **Host menjeda, pingsan, atau sudah selesai**: musuh tetap jalan untuk pemain lain.
- **Penonton** melihat musuh asli.
- **Host diam lebih dari 3 detik** (aplikasi host di latar belakang): tiap HP kembali menjalankan musuhnya sendiri sampai ronde selesai.
- **Versi beda**: kalau host masih versi lama, tamu memakai cara lama. Sebaiknya semua HP diperbarui.

## 4.7 Perbaikan v4.5.1: simpanan aman

- Sebelum menyimpan, simpanan lama yang utuh disalin ke `config.bak`. Simpanan baru ditulis ke file sementara lalu diganti nama.
- Bila simpanan utama rusak, game memakai cadangannya dan memberi tahu di menu.

## 4.8 Pembaruan v4.6.0: level akun dan pohon skill

**EXP** didapat di akhir ronde atau saat menyetor hasil perjalanan:

| Sumber | EXP |
|---|---|
| Pohon tumbang | 2 |
| Musuh kalah | 5 |
| Bos kalah | tambahan 55 |
| Batu bara, emas, kristal dibawa pulang | 2 per buah |
| Bintang | 10 per bintang |
| Misi harian diambil | 40 |
| Misi panjang diambil | 60 |

Latihan dan tutorial tidak memberi EXP. Naik ke level berikutnya butuh 100 x level sekarang (level 2: 100, level 3: total 300, level 4: total 600). Level tertinggi 30. Tiap naik level: **1 poin skill** dan **50 x level baru** koin. Pemain lama langsung mendapat EXP dari statistik yang sudah ada (tanpa hadiah koin untuk level lama).

**Pohon Skill** (menu Bekal). Tiap skill maksimal 3 level, 1 poin per level. Reset semua skill: 300 koin.

| Cabang | Skill | Efek per level |
|---|---|---|
| Tebang | Kapak Tajam | +6% kerusakan ke pohon |
| Tebang | Rezeki Kayu | 8% peluang kayu dobel |
| Tebang | Tebasan Tepat | 5% peluang tebang kritis |
| Tarung | Lengan Kuat | +4% serangan |
| Tarung | Mata Elang | +2% serangan kritis |
| Tarung | Semangat | JURUS terisi 6% lebih cepat |
| Jelajah | Langkah Ringan | +3% kecepatan lari |
| Jelajah | Tas Lebar | +5 muatan di Cari Sumber Daya |
| Jelajah | Mata Tambang | 5% peluang kristal dari tambang |

Skill juga berlaku di mabar, sama seperti upgrade toko.

## 4.9 Pembaruan v4.7.0: bos bertahap

Berlaku untuk semua bos (kecuali tutorial). Saat nyawa bos turun di bawah separuh, **bos mengamuk**: layar merah, badan membesar 10%, tapak merah. Nyawa dan kerusakannya tidak ditambah; yang berubah polanya.

| Hal | Biasa | Mengamuk |
|---|---|---|
| Jeda antar jurus | 8 detik | 5 detik |
| Ancang-ancang | penuh | 25% lebih singkat |
| Terjang | sekali | bolak-balik dua kali |
| Meteor | 3 sampai 5 titik | ditambah cincin 4 titik |
| Gelombang | 1 cincin | 2 cincin (lompat dua kali) |

- **Bilah nyawa bos** di atas layar: nama, angka, dan warna merah saat mengamuk.
- **Taring bos**: tiap bos yang kalah memberi 2 taring (1 bila mati tanpa sempat mengamuk). Disimpan di gudang untuk Bengkel. Di co-op semua pemain mendapatkannya.
- **Mabar**: status mengamuk dan jurus lanjutan sama di semua HP.

## 4.10 Pembaruan v4.8.0: Bengkel kerajinan

Bangunan baru di **Markas Rimba** (maksimal level 3; biaya level 1: 80 kayu, 20 bara, 300 koin, dikali level berikutnya). Tekan **Buat**, lihat pratinjau dan bahan, lalu konfirmasi.

| Resep | Level | Bahan | Hasil |
|---|---|---|---|
| Ramuan Obat | 1 | 30 kayu, 5 bara | stok: pulih 2 nyawa |
| Ramuan Perisai | 1 | 20 kayu, 4 emas | stok: kebal 8 detik |
| Batu Asah | 1 | 25 bara, 6 emas, 1 taring | upgrade Serangan berikutnya 30% lebih murah |
| Bom Racikan | 2 | 20 bara, 1 kristal | stok: bom area |
| Minyak Kapak Emas | 2 | 8 emas, 2 kristal | stok: kapak emas 8 detik |
| Jimat Taring | 3 | 6 taring, 15 emas, 4 kristal | sekali buat; serangan ke bos +15%, pasang di Altar |

Stok ramuan dipakai di **Toko** saat Cari Sumber Daya: tombol bekal menampilkan "Stok" dan dipakai gratis sebelum memakai koin.

## 4.11 Pembaruan v5.0.0: Gua Rahasia

Mode baru di menu MAIN. Terbuka sesudah **Ekspedisi pertama tamat**. Lima ruang berurutan: empat ruang pertama diacak tiap perjalanan, ruang kelima selalu bos. Jalan ke gerbang hijau di utara untuk lanjut.

| Ruang | Isi | Syarat gerbang |
|---|---|---|
| Ruang Penjaga | dua gelombang musuh | semua musuh kalah |
| Lorong Berduri | petak berkedip merah 1 detik lalu menusuk (tiap 3 detik); lompat atau menyingkir | bebas |
| Ruang Sandi | teka-teki urutan kristal, tuas, atau angka | teka-teki selesai |
| Ruang Harta | 3 peti, kristal, dan emas | bebas |
| Sarang Penunggu | satu bos acak dengan fase amarah | bos kalah = tamat |

| Tingkat | Nyawa dan jumlah musuh | Koin | Hadiah tamat |
|---|---|---|---|
| Mudah | x1 | x1 | 300 koin, 2 kristal |
| Normal | x1,4 | x1,5 | 450 koin, 4 kristal, 1 taring |
| Sulit | x1,8 | x2 | 600 koin, 6 kristal, 2 taring |

Nyawa dan JURUS dibawa antar ruang. Hasil yang dipungut masuk gudang tiap pindah ruang. Pingsan berarti mengulang dari ruang pertama. Perjalanan gua **tidak bisa dilanjutkan** setelah keluar ke menu. Waktu tercepat tiap tingkat dicatat.

## 4.12 Perbaikan v5.0.1: kartu profil dan audit

- **Kartu profil** di menu utama dirapikan: nama, level, dan bilah EXP di samping wajah; lencana Teman dan Rekor sama lebar.
- **Simpanan Ekspedisi setengah rusak** sekarang dilengkapi, tidak membuat game macet.
- **Audit di PC** (60 kali ganti mode): jumlah node tetap 487, tidak ada node yatim, memori datar di 79 sampai 87 MB, memuat mode 0,1 sampai 0,6 detik. Ini angka PC, bukan HP.

### Uji manual di HP (belum dikerjakan)
1. Pasang APK terbaru. Di Pengaturan nyalakan "Tampilkan FPS" dan "pemakaian RAM".
2. Mainkan 15 menit: Babak, Ekspedisi (pindah zona), Gua Rahasia, lalu kembali ke menu. Catat FPS terendah dan RAM di awal serta akhir.
3. Saat bermain, tekan Home, buka aplikasi lain, lalu kembali. Permainan harus masih ada.
4. Cek tombol di tepi layar: tidak tertutup poni atau bilah navigasi.
5. Mabar dua HP di Wi-Fi yang sama: musuh harus sama; coba host menjeda.
6. Mabar online dua HP (satu pakai data seluler): buat room, gabung dengan kode, mainkan Lomba Tebang dan Lawan Bos.
7. Teman: kirim permintaan dari HP A, terima di HP B. Tidak boleh ada tombol konfirmasi sesudahnya.
8. Ketuk tombol i di kartu mode: hanya penjelasan yang terbuka, permainan tidak mulai.
9. Di Markas dan Toko, gulir ke bawah lalu tekan tombol: daftar tidak melompat.
10. World Boss: pukul saat lingkar emas menyala, cek musik dan ringkasan hasil.

## 4.13 Grafis, FPS, dan simpanan (v5.1.0)

Buka tombol **Tampilan** di menu utama.

| Grafis | Bayangan | Pendar | Resolusi 3D | Daun dan cuaca |
|---|---|---|---|---|
| Otomatis | ya | ya | 100% | ya, turun ke Hemat bila FPS rendah 5 detik |
| Hemat | tidak | tidak | 70% | tidak |
| Normal | ya | tidak | 85% | ya |
| Tinggi | ya, lebih jauh | ya | 100% | ya, tidak pernah turun sendiri |

- **Batas FPS** (sejak v5.38.0, lihat 4.59): pilihan 30, 60, 90, 120. Bawaannya 60.
- Yang dulu menyalakan "Grafis hemat" (sendiri atau otomatis) sekarang terpilih **Hemat**. Pilih Otomatis untuk mencoba grafis penuh lagi.
- **Poni/lubang kamera**: di HP, tombol digeser ke tengah sejauh bagian yang terpotong. Belum diuji di HP asli.
- **Lanjutkan**: permainan yang terputus sekarang tetap bisa dilanjutkan sesudah update game. Menyimpan saat aplikasi ditinggal ke latar belakang sudah ada sejak sebelumnya.
- Mematikan "Efek cuaca" tetap berlaku di semua mode grafis.

## 4.14 Mabar Wi-Fi: sambung ulang dan pindah host (v5.2.0)

- Sambungan ke host putus: HP mencoba menyambung lagi ke host yang sama.
- Host benar-benar hilang: **pemain yang paling lama di room jadi host** (penonton dipilih terakhir). Yang lain menyambung otomatis ke HP itu. Ronde, skor, dan musuh yang terakhir terlihat diteruskan. Butuh kira-kira 5 sampai 10 detik.
- Pemain yang tidak kembali dalam 12 detik dikeluarkan dari room.
- Semua percobaan gagal: permainan diteruskan sendirian dan musuh berjalan normal lagi (dulu bisa membeku).
- Semua HP harus memakai v5.2.0 atau lebih baru. Mabar online tidak ikut pindah host.
- Sudah diuji dengan tiga salinan game di satu laptop. Belum diuji di HP asli lewat Wi-Fi.

## 4.15 Kebun, pekerja, dan siang-malam (v5.3.0)

**Kebun Rimba** (Markas, maksimal level 3; biaya 40 kayu dan 150 koin dikali level berikutnya). Satu tanaman sekali.

| Bibit | Level | Biaya | Waktu | Panen |
|---|---|---|---|---|
| Bibit Pohon | 1 | 40 koin | 2 jam | 30 kayu |
| Pohon Arang | 2 | 60 koin, 10 kayu | 4 jam | 14 bara |
| Tanaman Obat | 3 | 120 koin | 6 jam | 1 Ramuan Obat |

Tombol Markas diberi angka bila tanaman siap dipanen.

**Pekerja**: tampak bekerja di Pos, Dapur, dan Bengkel. Pekerja Pos sekarang juga membawa **2 kayu dan setengah bara per jam per level**, diambil bersama koin lewat "Kumpulkan", maksimal 8 jam. Pos level 10 yang penuh: 160 kayu dan 40 bara.

**Siang-malam** (tombol Tampilan): Ikut jam HP (malam pukul 18 sampai 6), Bergulir (satu putaran 4 menit), atau Selalu siang. Langit berubah pelan juga saat sedang bermain.

## 4.16 Desa Rimba (v5.4.0)

Buka **MAIN**, kartu **Desa Rimba** (paling bawah). Tempat aman: tidak ada musuh, pohon, atau batas waktu, dan bekal masakan tidak terpakai.

Jalan mendekati warga untuk bicara. Untuk bicara lagi, menjauh dulu lalu dekati.

| Warga | Tombolnya membuka |
|---|---|
| Pedagang | Toko Desa |
| Pandai Besi | Markas (Bengkel ada di dalamnya) |
| Tetua Desa | Papan Misi |

Keluar lewat tombol jeda, lalu ke menu utama.

## 4.17 World Boss (v5.5.0)

Buka **MAIN**, kartu **World Boss**. Terbuka di **level 10**.

- Satu bos raksasa sendirian, **batas 3 menit**, nyawa 2200 (tampilan). Bos berganti **tiap minggu** mengikuti tema.
- **Fase 1**: jurus bos biasa. **Fase 2** (sisa dua pertiga): lantai berduri menyala berkala. **Fase 3** (sisa sepertiga): duri bertambah dan 3 anak buah datang. Di bawah separuh bos juga mengamuk seperti bos lain.
- Hadiah sesuai nyawa bos yang dikurangi: sampai **300 koin, 6 taring, 4 kristal**. Hadiah penuh **sekali sehari**; sesudahnya hanya seperempat koin. Percobaan di bawah 10% tidak menghabiskan jatah.
- Menumbangkannya memberi gelar **Penakluk (nama tema)** di kartu profil.
- Tidak bisa disimpan untuk dilanjutkan.
- Angka kesulitan belum diuji dengan permainan sungguhan.

## 4.18 Teman, info mode, jeda, dan mabar online (v5.6.0)

- **Teman**: yang sudah berteman tidak lagi diminta konfirmasi.
- **Tombol i** di tiap kartu "Mau main apa?": tujuan, cara main, dan hadiah mode itu dalam bahasa sehari-hari.
- **Jeda, Pengaturan**: saat bermain isinya Cara main, Info Game, Suara & Tampilan, Atur tombol, Pengaduan, Riwayat versi, Video cara update, Kredit. Ulang tutorial, Atur halaman utama, dan Cek versi hanya dari menu utama.
- **Pekerja Markas**: penebang menebang batang di samping Pos, juru masak mengaduk kuali, pandai besi memukul paron.
- **Daftar tidak melompat**: sesudah menekan tombol di Markas, Toko, Misi, dan popup berdaftar lain, posisi gulir tetap. Menutup semua popup mengembalikan ke atas.
- **Mabar online**: menu Mabar, **Buat room online**, bagikan kode 6 angka, teman mengetik kode lalu **Gabung**. Butuh internet di kedua HP, maksimal 4 orang.
  - Lomba Tebang dan Lawan Bos Bersama bisa online. Musuh yang sama persis untuk semua tetap hanya di Wi-Fi.
  - Lawan Bos online: hadiah seperti kemenangan ulangan (seperempat) dan **tidak membuka peta baru**, karena angka dari HP teman tidak bisa diperiksa server.
  - Host online keluar atau putus: pemain tertua jadi host dan room lanjut (v5.27.0). Room hanya tutup bila tidak ada pengganti.
- **Video fitur**: tiap rilis ada video pendek `video-fitur.mp4` di halaman rilis GitHub.

## 4.19 Laporan keseimbangan (v5.6.0, belum ada angka yang diubah)

Dari `alat/simulasi.gd`: bot sederhana, 6 permainan per baris, tiga tipe pemain. Bot bukan manusia (tidak menghindar sambil jalan, tidak menambang), jadi ini perkiraan untuk bahan diskusi. Ekspedisi dan Gua Rahasia tidak disimulasikan.

| Sistem | Kondisi Saat Ini | Masalah | Usulan | Dampak |
|---|---|---|---|---|
| Harga karakter | 450 sampai 6.600 koin, semua 56.250. Satu permainan memberi sekitar 10 sampai 380 koin | Membeli semua butuh ratusan permainan | Uji manusia dulu. Bila terasa lambat, tambah sumber koin (misi mingguan), jangan turunkan harga | Pemain lama tidak rugi |
| Babak 5 | Bot tidak pernah menang (0 dari 6 untuk semua tipe), rata-rata pingsan di detik 35 | Mungkin terlalu sulit, atau bot terlalu lugu | Minta 2 atau 3 orang mencoba Babak 4 sampai 6 | Menentukan perlu tidaknya dilunakkan |
| Perburuan peta 4 | Pemula dan biasa 0 dari 6, mahir 4 dari 6. Peta 1: biasa 6 dari 6 | Lonjakan sulit sesudah peta awal bagi yang belum upgrade | Cek apakah upgrade yang wajar didapat sampai peta 4 cukup | Mencegah pemain berhenti |
| Perburuan peta 1 | Sekitar 290 koin untuk 40 detik (kemenangan pertama) | Jauh lebih tinggi dari Babak, tetapi hanya sekali | Biarkan | Modal awal bagus |
| World Boss | Kerusakan pemula 10%, biasa 35%, mahir 89% | Sesuai tujuan, hadiah mengikuti persentase | Biarkan sampai ada data manusia | Tidak ada |
| Pos Penebang | 12 koin per jam per level | Kecil dibanding satu permainan | Biarkan, sifatnya bonus | Tidak ada |

## 4.20 World Boss: titik lemah, statistik, rekor, musik (v5.7.0)

- **Titik lemah**: begitu bos selesai mengeluarkan jurus, lingkar emas menyala **2,5 detik** dan muncul "TITIK LEMAH!". Semua kerusakan pada bos saat itu **2 kali**. Nyawa bos tidak dinaikkan.
- **Ringkasan hasil**: kerusakan, jumlah pukulan titik lemah, Hindar Sempurna, dan waktu.
- **Rekor tercepat**: waktu tercepat menumbangkan bos, tampil di layar World Boss. Hanya dihitung bila bos tumbang.
- **Musik**: World Boss punya musik sendiri (buatan sendiri), ikut saklar dan volume musik di Suara & Tampilan.
- Angka 2,5 detik dan 2 kali belum diuji pemain sungguhan.

## 4.21 Perbaikan v5.7.1

- **Atur tombol dan Atur halaman utama** sekarang ikut digeser menjauhi poni seperti layar aslinya, jadi kotak sentuh pas di HP berponi.
- **Profil teman**: menu Teman, tombol **Lihat**: karakter, semboyan, level, gelar, babak, peta bos, skor, provinsi. Angka muncul sesudah temanmu juga memakai v5.7.1 dan membuka game. Kota dan koin tidak ikut dikirim.
- **Teman**: tombol **Salin** kode, dan jumlah permintaan masuk selalu tampil.
- **Kabar naik level** ditahan sampai kembali ke menu, tidak menutupi layar hasil.
- **World Boss**: kamera lebih tinggi dan mundur; nama selalu "Raja ..."; bar hitung mundur titik lemah; pukulan titik lemah berangka emas "2x!" dengan hentakan singkat; bos tidak mengeluarkan jurus baru selama terbuka; suara sendiri untuk aba-aba dan titik lemah; musik meredup di akhir; hasil "X% kerusakan (sisa Y%)".
- **Tampilan**: gambar kartu mode tanpa bar nyawa, penanda gulir di daftar panjang, tulisan MULAI PETUALANGAN lebih jelas, alas Markas berwarna tanah, kartu Pos Penebang menulis hasil per jam dan isi kapasitas (8 jam).
- **Mabar online**: catatan beda dengan Wi-Fi, pesan jelas untuk kode salah, room tidak ada, versi beda, dan timeout 20 detik.
- **Video**: satu file `VIDEO-FITUR.mp4` di folder utama proyek, ditimpa tiap update.

## 4.22 Ukur beban dan mabar (v5.7.2)

- **Preset Normal**: musuh tidak lagi membuat bayangan matahari (hero dan pohon tetap). Preset Tinggi tetap penuh, Hemat tanpa bayangan. (Diubah di v5.38.1, lihat 4.60.)
- **Mabar**: tamu yang tidak dijawab host selama 20 detik (room penuh atau host mati) keluar sendiri dengan pesan.
- **Tombol JURUS**: cincin isian tidak lagi salah gambar sesudah tata tombol dibuat ulang.
- Ukuran di laptop (bukan HP), 20 musuh di preset Normal: draw call 2549 menjadi 1442, waktu frame 50 ms menjadi 33 sampai 41 ms. Alat ukur: `godot --disable-vsync --path . alat/ukur.tscn`.
- Batasan online: aturan database masih terbuka bagi yang tahu alamat dan kode 6 angka; skor teman tidak bisa dibuktikan karena tidak ada server pemegang aturan. Di mode **online**, tamu di lobi tidak langsung tahu bila host mati tanpa pamit sesudah dia masuk; di Wi-Fi host yang hilang terdeteksi dalam 3 sampai 6 detik.
- Daftar uji di HP asli: `CHECKLIST-UJI-HP.md`.

## 4.23 Baru di v5.8.0

### Mau main apa?
Kartu mode dikelompokkan: **Utama** (Babak Tebang, Perburuan Bos, Cari Sumber Daya), **Petualangan & Tantangan** (Ekspedisi, Teka-teki Rimba, Gua Rahasia, Bertahan, World Boss), **Sosial & Santai** (Desa Rimba, Mabar). Kartu terkunci menulis syaratnya: Gua Rahasia sesudah Ekspedisi pertama tamat, World Boss mulai level 10. Syarat tidak diubah.

### Misi mingguan (Prestasi, Papan Misi)
Tiga misi, diganti tiap Senin 00:00 waktu HP. Semua bisa tanpa internet.

| Misi | Target | Koin | Kristal | Taring |
|---|---|---|---|---|
| Menangkan babak atau perburuan | 8 | 500 | 5 | 1 |
| Kalahkan bos | 5 | 600 | 6 | 2 |
| Kalahkan musuh | 150 | 450 | 5 | 1 |
| Tebang pohon | 200 | 450 | 4 | 1 |
| Tambang batu atau peti | 40 | 400 | 6 | 1 |
| Tamatkan Ekspedisi atau Gua Rahasia | 1 | 700 | 8 | 2 |

Tiap hadiah hanya sekali diambil, plus 120 EXP. Memundurkan jam HP tidak mengulang minggu; memajukan jam tidak bisa dicegah tanpa server.

### Gelar, aura, bingkai (Edit Profil, tombol Gelar)
Hanya tampilan, tidak menambah kekuatan. Berlaku surut untuk pemain lama.

| Syarat | Hadiah |
|---|---|
| Level 30 | Gelar Penjelajah Rimba, Bingkai Emas |
| Tumbangkan World Boss | Aura Salju |
| Tamatkan Ekspedisi ke-3 | Gelar Pemburu Relik, Bingkai Daun |
| Tamatkan Gua Rahasia Sulit | Gelar Penjaga Rimba, Aura Relik |

### Hiasan Markas
Di bagian bawah daftar Markas, posisinya tetap.

| Hiasan | Harga |
|---|---|
| Obor Rimba | 400 kayu, 30 emas |
| Patung Raja Rimba | 600 kayu, 80 emas, 10 taring |

### Data uji (Pengaturan)
Tombol **Data uji HP** membuka ringkasan; **Salin CSV** dan **Salin JSON** menyalin 50 sesi terakhir: mode, level, kekuatan serang, nyawa tersisa, lama sesi, FPS terendah dan rata-rata, RAM tertinggi. Disimpan hanya di HP, tidak pernah dikirim sendiri, tanpa nama atau lokasi. Angka yang tidak tersedia dikosongkan.

### Simpanan lama
Simpanan v5.7 dibuka apa adanya; kolom baru (misi mingguan, kosmetik, hiasan) mulai kosong.

### Simulasi keseimbangan
`godot --headless --path . --script alat/simulasi.gd`: bot lama dan bot pintar, 8 percobaan per mode, pemain "biasa".

| Mode | Lama | Pintar | Catatan bot pintar |
|---|---|---|---|
| Babak 1 | 5/8 | 8/8 | |
| Babak 5 | 0/8 | 0/8 | kena pukul terus, waktu terpotong 5 detik tiap kena; pohon 2 sampai 6 dari 14 |
| Perburuan peta 1 | 8/8 | 8/8 | |
| Perburuan peta 4 | 0/8 | 0/8 | pingsan |
| Cari Sumber Daya (180 dtk) | 4/8 | 4/8 | |
| Bertahan (300 dtk) | 0/8 | 0/8 | pingsan sekitar detik 85 |
| World Boss | 0/8 | 0/8 | pingsan sekitar detik 59 |
| Ekspedisi 1 | 0/8 | 0/8 | pingsan di zona pertama |
| Gua Rahasia Mudah | 0/8 | 5/8 | |

Ini hasil bot sederhana, **bukan** bukti game terlalu sulit atau sudah seimbang. Aturan dan harga tidak diubah. Perlu dicoba manusia dulu, terutama Babak 5, Perburuan peta 4, dan zona pertama Ekspedisi.

## 4.24 Perbaikan v5.8.1

- **Data uji**: nyawa dan lama main diambil dari keadaan terakhir (pingsan tercatat 0, waktu jeda tidak dihitung). Data sebelum v5.8.1 jangan dipakai untuk kolom nyawa dan durasi.
- **Arti kolom**: `mode` = nama dalam (`babak`, `buru`, `jelajah`, `tualang`, `ekspedisi`, `gua`, `bertahan`, `raya` = World Boss, `latih`, `ajar` = tutorial, `desa`). `level` = nomor babak/peta/tingkat yang dipilih, bukan level akun (World Boss: 0 = Biasa, 1 = Keras, 2 = Mimpi Buruk). `attack_power` = angka dalam; yang tampil di layar 10 kalinya (4,03 = SERANG 40, nyawa World Boss 2200 = 220 dalam). Ekspedisi dan Gua mencatat satu baris per zona/ruang.
- **Lencana menu** dibatasi "9+". **Suara** yang sama berjarak minimal 0,05 detik supaya tidak pecah.
- **Pos Penebang** menulis hasil total sesuai level. **Misi**: tombol klaim seragam "Ambil", hadiah ditulis di bawah judul.

## 4.25 Versi 5.9.0

**Room Mabar hangus otomatis**
- Sendirian di lobi: 180 detik. Ada tamu masuk: hitungan berhenti; tamu keluar lagi: mulai dari 180.
- Sesudah ronde, tinggal 1 pemain: 60 detik.
- Lobi menampilkan "Room hangus dalam MM:SS", peringatan di 30 dan 10 detik, tombol **Perpanjang** (ulang 180, jeda 5 detik).
- Room online: host mengirim detak tiap 15 detik. Tanpa detak 90 detik, tamu kembali ke menu Mabar; yang baru mencoba gabung ditolak "Room sudah hangus atau host sudah keluar." Room buatan versi lama tidak punya detak, jadi tidak ditolak.

**Lobi**: tamu menekan **Siap**; host diberi tahu bila ada yang belum siap tapi tetap boleh mulai. Host bisa **Kick** (yang dikeluarkan tidak bisa masuk lagi ke room itu). Saat lomba ada tombol **CHAT** berisi 6 pesan: Sini!, Tolong!, Mantap!, Tunggu!, Hati-hati!, GG! (balon 2,5 detik, jeda 2 detik).

**Suara**: dibuat dengan kode (tanpa file tambahan). Ayunan per jenis senjata dan per jurus karakter tanpa senjata; bunyi kena menurut bahan musuh (daging, tulang, batu, kayu, hantu, serangga, salju, bos); titik lemah, ditahan, musuh dan bos mati; aba-aba dan jurus bos; dash, gesit, mendarat, terluka, detak jantung saat nyawa 2 atau kurang, bebas beku, JURUS penuh; peti, tas penuh, pedagang, gelombang, barang; fanfare bos dan World Boss. Musik mengecil sebentar saat suara penting; nada diacak tipis; 16 saluran; saklar dan volume Efek suara berlaku.

**Preset** (Bekal): 3 slot menyimpan karakter, senjata, peliharaan, dan jimat.

**Login 7 hari** (Prestasi): 50 koin, 30 kayu, 10 bara, 100 koin, 2 kristal, 1 taring, lalu 3 kristal + 1 Ramuan Obat. Terlewat 1 hari masih lanjut, lebih dari itu kembali ke hari 1. Jam dimundurkan tidak memberi hadiah.

**Siap Diambil**: tombol di bawah halaman utama bila ada 2 hadiah atau lebih (atau hadiah login), sekali ketuk mengambil semua.

**Saran Kekuatan** di kartu mode (tidak mengunci): Babak 14 (tampil mulai babak 4), Perburuan 20, Ekspedisi 24, Gua 28, World Boss 40 SERANG.

**Berkah Gua Rahasia**: sesudah ruang 1, 2, 3 pilih 1 dari 3 tawaran: Serangan +25%, Nyawa +2 (langsung terisi), JURUS 30% lebih cepat, Lari +15%, Koin jatuh 2x. Berlaku sampai keluar gua.

**Desa Rimba**: warga punya balon celetukan, ada **Boneka Latihan** (latihan 30 detik) dan **Papan World Boss**.

**Tampilan**: bos punya tanduk, mahkota duri, atau batu melayang menurut peta; Markas punya tab Bangunan dan Hiasan; Gelar punya saringan, pratinjau, tanda "Dipakai"; Papan Misi menghitung mundur pergantian dan punya tombol Main; asap Markas menipis; gambar kartu Perburuan dan Cari Sumber Daya lebih jelas.

**Data uji (CSV/JSON)**, kolom: `mode, account_level, stage_index, attack_power, remaining_hp, session_duration, outcome, damage_dealt, boss_hp_pct, fps_min, fps_average, ram_peak`. `outcome` = `menang`, `pingsan`, `waktu_habis`, `keluar`. `damage_dealt` dan `attack_power` angka dalam (layar 10x). `boss_hp_pct` kosong bila tidak ada bos. Baris lama: `level` dibaca sebagai `stage_index`.

## 4.26 Versi 5.10.0

- **Login 7 Hari**: kartu hadiah berikon. Hari 1 sampai 6 dalam dua baris, hari 7 kartu hadiah utama. Kartu "Selesai" bercentang, "HARI INI" menyala dan berdenyut, hari berikutnya bergembok. Ada bar `X/7 hari` dan hitung mundur ke pukul 00:00. Hadiah dan aturannya tetap.
- **Profil teman**: popup langsung terbuka dengan radar dan kerangka berkilau. Batas tunggu 9 detik, lalu ada tombol **Coba lagi**. Hasil terakhir disimpan dan ditampilkan bersama waktunya bila gagal.
- **Senjata musuh**: dibuat khusus (pedang bergerigi, belati berkait, kapak bertanduk, tongkat kristal retak, kapak bos berduri). Aksennya menyala saat musuh memberi aba-aba. Senjata pemain tidak berubah.
- **Markas**: stok dan biaya berupa ikon. Hijau = cukup, jingga "kurang N" = kurang. Pos punya bar waktu (emas bila penuh). Bangunan punya ikon dan bar level. Diorama berdiri di pulau rumput.
- **Papan Misi**: hadiah berikon, tombol **Main** di tiap misi menuju mode yang cocok.
- **Gelar & Kosmetik**: tombol **Lihat** mencoba di pratinjau karakter sebelum **Pakai**.
- **Preset**: wajah, senjata, peliharaan, jimat; tombol **Label** (Tebang, Bos, Jelajah, Gua); menimpa preset berisi minta konfirmasi.
- **Lobi Mabar**: 4 kursi, **Salin IP** / Salin kode, alamat Wi-Fi 192.168 ditulis lebih dulu.
- **Halaman utama**: strip "Ambil semua" menyebut isinya (Login, Misi, Pos, Kebun) dan kini ikut mengambil Pos dan Kebun. Lencana PRESTASI ikut menghitung Login.
- **Lainnya**: satu bilah nyawa bos (dengan fase dan MENGAMUK), pesan di bawah saat melawan bos dan di Desa, kilat saat kena pukul, warga Desa berbalon ikon, layar pembuka beralas rumput.
- **Ikon** baru dari Fluent Emoji (MIT), sama dengan ikon lama.

## 4.27 Versi 5.11.0

- **Ringkasan kekuatan** (Bekal): SERANG, laju tebang, kritis, nyawa, lari, isi JURUS, dan muatan tas, masing-masing dengan asal angkanya (senjata, upgrade, karakter, skill, jimat). Dihitung dengan rumus yang sama seperti di permainan. Tantangan, berkah Gua, dan hadiah NPC Ekspedisi tidak dihitung.
- **Pin mode favorit**: tombol bintang di kartu "Mau main apa?". Mode berbintang pindah ke kelompok **Favorit** paling atas. Ketuk lagi untuk melepas. Tersimpan di profil.
- **Rekor di kartu mode**: keterangan kartu diganti catatan terbaikmu (bintang dan skor Babak, bos kalah, peta teka-teki, Ekspedisi dan Gua tamat, skor Bertahan, waktu atau persen World Boss). Bila belum ada catatan, keterangan lama tetap dipakai.

## 4.28 Versi 5.12.0

- **Animasi popup**: semua popup membal masuk dan memudar keluar dengan bunyi lembut. Popup yang hanya berganti angka tidak memutar ulang, judulnya berkilat sekali.
- **Markas Rimba**: tiap bangunan punya baris tombol sendiri. Pos: **Kumpulkan** dan **Naikkan**. Kebun: **Panen** atau **Tanam**. Dapur, Bengkel, Altar, Kandang: **Buka / Kelola** dan **Naikkan**. Bila ada hasil siap, bar **Kumpulkan Semua** tetap di atas daftar.
- **Info Game** (Pengaturan): tujuh tab (Tentang, Mode, Perlengkapan, Markas & Hadiah, Teman & Progres, Tanya Jawab, Yang Baru) dan kolom cari.
- **Cara main, tab Musuh**: semua musuh dan bos tiap peta bergerak. Pilih Otomatis, Diam, Jalan, atau Serang, dan geser untuk memutar. Ada bahan, nyawa, kecepatan, pola serang, cara melawan, dan jarahan.
- **Suara & Tampilan** (tombol **Tampilan**): tiga kelompok, yaitu Suara, Grafis & Layar (tiap preset dijelaskan), dan Suasana Dunia (cuaca, siang-malam).
- **Jam, hari, tanggal** di halaman utama. Jam mengikuti provinsi di Profil; bila kosong, zona waktu HP (WIB, WITA, WIT, atau UTC). Ketuk untuk sapaan dan sisa waktu misi harian (mengikuti jam HP). Bisa dipindah atau disembunyikan lewat Atur halaman utama. Tidak meminta izin GPS.
- **Kekuatanmu**: ikon tiap angka, desimal memakai koma, sumber angka lebih jelas, tombol **Tingkatkan**.
- **Mau main apa?**: rekor tetap tampil; **Lanjutkan** jadi label sendiri; saran SERANG pindah ke bawah gambar; mode terkunci yang disematkan ditandai **Target berikutnya**.
- **Grafis**: layar pembuka berlangit senja dengan kunang-kunang dan tips, bayangan bulat di kaki tokoh, matahari lebih hangat, kabut lebih tipis, bunga dan kunang-kunang di pulau Markas, kilau di tombol utama.

## 4.29 Versi 5.13.0

- **MUSUH** dan **GRAFIS** ditulis kapital di semua tulisan yang tampil. Judul bagian Suara & Tampilan: **SUARA**, **GRAFIS & LAYAR**, **SUASANA DUNIA**.
- **Cara main, tab MUSUH**: hentakan bos berupa gelombang tanah, serpihan, dan debu. Bos diberi label **Tipe: Bos · bahan**. Gambar diperkecil supaya Pola serang, Cara melawan, dan Jarahan terbaca; daftar tetap bisa digulir.
- **Ikon**: emas berbentuk batangan dan kristal bersisi (Toko Desa, Cara main); batu bara diberi alas terang.
- **Info Game**: saat mencari, judul menampilkan jumlah hasil, tab tidak menyala, kata yang cocok disorot kuning, tombol **×** menghapus pencarian. Tab Tentang berisi ringkasan isi game dan tombol pintas.
- **Mau main apa?**: baris rekor berlatar gelap. **kamu X** hijau bercentang bila cukup, jingga bila kurang. Pemain baru (di bawah Lv 5 atau Babak 3 belum tamat) melihat **1. / 2. / 3. Cocok untuk Pemula** pada Babak Tebang, Perburuan Bos, dan Cari Sumber Daya. Tidak ada mode yang dikunci karenanya.
- **Volume** musik dan efek menampilkan persen. **Kekuatanmu, Tingkatkan** langsung menggulir ke upgrade atau skill terkait. **Karakter** terkunci bergembok; bingkai hijau = dipakai, biru = dimiliki, abu = terkunci.
- **Jaringan**: angka ping ditulis sebagai teks polos di info FPS dan layar Mabar ("putus" bila sambungan hilang).
- **Data uji HP** (Pengaturan): jumlah sesi (maksimal 50), FPS terendah dan RAM puncak terakhir, salin CSV/JSON, dan langkah uji. Tidak ada data yang dikirim sendiri.

## 4.30 Versi 5.14.0

**Halaman utama**
- Info FPS dan ping kini bawaan di **bawah tengah**, di atas strip Ambil semua atau di atas versi, pada semua ukuran HP dan tablet. Yang sudah mengatur sendiri lewat Atur halaman utama tidak berubah.
- **Langkah Berikutnya**: satu saran di bawah Gudang, ketuk untuk langsung menuju. Urutannya: hadiah Login, Pos penuh, Kebun siap, poin Skill, Pickaxe, World Boss minggu ini, lalu nomor Babak berikutnya. Bisa disembunyikan atau dipindah.
- Diorama Markas: jalan setapak, atap bertingkat dan cerobong di Pos, atap kayu dan pagar di Kandang, papan ikon melayang di tiap bangunan.

**Tampilan**
- Saklar baru: hijau dengan tombol di kanan = nyala, abu dengan tombol di kiri = mati.
- Saklar **Guncangan layar & kilat** (Suara & Tampilan, bawaan nyala).
- Daftar yang masih punya isi di bawah menampilkan panah kecil.
- Kartu mode: **Pemula 1 / 2 / 3** di samping Lanjutkan; bintang dan "i" berlingkaran gelap berbingkai. Pemula hilang bila Lv 5 ke atas dan Babak 3 sudah tamat.
- **Tingkatkan** menandai kartu tujuan dengan bingkai emas sekitar 2 detik. Ikon bangunan Markas beralas terang.

**Karakter dan Senjata**
- Saring **Semua / Dimiliki / Terkunci**, urut (Harga, Nyawa, Lari, Jurus; atau Harga, Damage, Cepat, Jangkauan).
- Selisih terhadap yang sedang dipakai ditulis hijau (lebih baik) atau merah. Keterangan: Centang = dipakai, Biru = dimiliki, Gembok = belum dibeli.

**Sebelum melawan bos** (Perburuan Bos, Ekspedisi, Gua Rahasia, World Boss): ganti Preset 1/2/3 sekali ketuk, lihat SERANG, bekal, jimat, pet, dan hadiahnya.

**Catatan Rimba** (Prestasi): 20 peristiwa terakhir: Pos, Kebun, bos tumbang dan taring, World Boss, naik level, misi, Login, gelar. Disimpan di berkas sendiri (`user://catatan.json`), simpanan permainan tidak berubah.

**Mabar**: **Salin Undangan** menyalin nama host, IP atau kode room, dan syarat jaringan. Saat host Wi-Fi hilang tampil "Menghubungkan ke host baru..." dengan hitungan detik.

**Perbaikan**
- Kode room yang ditempel dengan spasi diterima. Pesan saat tidak ada internet lebih jelas.
- Jam HP yang pernah dimajukan lalu dikembalikan tidak lagi membuat Pos dan Kebun macet. Menu menyegar sendiri saat lewat 00:00.
- Misi harian masih mengikuti tanggal HP: memundurkan jam bisa membuat misi hari itu muncul lagi (game tanpa server waktu tidak bisa memeriksanya).
- Info Game: redaksi Jimat Taring dirapikan, Bengkel menulis bahan tiap resep, Tentang menulis "10 kartu mode".
- Cara main, MUSUH: pilihan tetap terlihat di daftar, ada jarak di bawah keterangan.
- **Data uji HP**: tombol mati saat 0 sesi; **Hapus data uji** dengan konfirmasi.

## 4.31 Versi 5.15.0: latihan bos di Desa

Di Desa Rimba ada warga baru, **Pelatih Bos** (di lapangan, dekat titik mulai). Dekati lalu pilih **Latihan bos 60 detik**.
- Bos Hutan menyerang dan mengeluarkan jurus seperti biasa, tanpa memanggil anak buah. Nyawanya tidak akan habis.
- **Hindar Sempurna**: tekan HINDAR tepat saat serangan akan mengenai.
- **Titik lemah**: 2,5 detik sesudah jurus, pukulan bernilai 2 kali.
- Kamu tidak bisa pingsan (nyawa berhenti di 1). Tidak ada hadiah, dan tidak dihitung ke misi atau rekor.
- Di akhir tampil jumlah Hindar Sempurna, pukulan titik lemah, dan berapa kali kena serang.

## 4.32 Versi 5.16.0: notifikasi Pos penuh dan Kebun siap

Saklar **Notifikasi Pos penuh & Kebun siap** ada di Tampilan, grup **PENGINGAT** (v5.16.1; di v5.16.0 ada di SUARA). Bawaannya mati.
- Saat dinyalakan, Android 13 ke atas meminta izin notifikasi.
- **Pos Penebang penuh**: 8 jam sesudah terakhir dikumpulkan. **Kebun Rimba siap panen**: saat tanaman matang.
- Jadwal dipasang ulang setiap game dibawa ke latar belakang. Mengetuk notifikasi membuka game.
- Android boleh menunda sampai sekitar 1 jam. Sesudah HP dimulai ulang, jadwal baru terpasang lagi setelah game dibuka sekali.
- Tidak memakai internet dan tidak mengirim data apa pun.
- Sudah diuji di Infinix Note 30 Pro (Android 14): notifikasi muncul saat game sudah dimatikan dari latar belakang.

Mulai versi ini APK dibangun dengan Gradle (`alat/siapkan_android.py` menyiapkan cetakannya, `rilis.py` menjalankannya sendiri).

## 4.33 Perbaikan v5.16.1: pengingat, ms per frame, jam

**Pengingat (Tampilan, grup PENGINGAT)**
- Di bawah saklar ada keterangan isi pengingat dan izin, serta catatan: sesudah HP dinyalakan ulang, buka game sekali supaya jadwal terpasang lagi.
- Kalau notifikasi tidak muncul saat game ditutup, matikan hemat baterai atau izinkan autostart (Infinix, Xiaomi, Oppo, Vivo).
- Bila izin ditolak, saklar kembali mati dan muncul pesan "Izin notifikasi ditolak — aktifkan di Pengaturan HP jika perlu."
- Jadwal lama selalu dibatalkan sebelum dipasang lagi. Pos yang sudah penuh atau Kebun yang sudah matang tidak dijadwalkan. Sesudah **Ambil semua**, jadwal dihitung dari waktu pengambilan.

**Angka di samping FPS**: waktu per frame di menu dan saat main, ping hanya saat Mabar. Tampilannya teks polos sejak v5.17.0 (lihat 4.34).

**Menu utama**: jam tidak lagi menimpa kartu profil, tombol **+** Gudang dibesarkan, dan monster Hantu tidak dipakai di latar menu (dari jauh tampak seperti bola ungu polos).

**Lama pasang, sebelum dan sesudah Gradle**: lihat tabel di bawah.

| Diukur di Infinix Note 30 Pro lewat debug nirkabel (19/12/2026) | Cara lama | Gradle |
|---|---|---|
| Pasang di HP, percobaan 1 dan 2 | 32,8 dan 31,3 detik | 28,0 dan 28,5 detik |
| Ukuran APK | 73,7 MB | 73,4 MB |
| Membangun APK di PC | 39 detik | sekitar 5 menit (pertama kali lebih dari 9 menit) |

Jadi Gradle tidak membuat pemasangan di HP lebih lama. Yang lebih lama hanya membangun APK di PC.

**Kalau sambungan debug ke HP putus**: hentikan saat itu juga semua langkah yang memakai HP, jangan menunggu. Rilis tetap dilanjutkan, karena rilis tidak butuh HP. Setiap perintah `adb` diberi batas waktu.

## 4.34 Versi 5.17.0: pintas pengaturan, tampilan rapi, uji performa

- **Pintas Pengaturan HP**: tombol Uji Notifikasi dihapus. Bila HP memblokir notifikasi game (izin ditolak atau dimatikan), grup PENGINGAT menampilkan **Buka Pengaturan Notifikasi HP**. Kembali ke game, statusnya dicek ulang sendiri dan jadwal dipasang lagi bila saklar menyala.
- **Angka ms** kini teks polos, tanpa kotak dan warna, di info FPS dan lobi Mabar.
- **Pita saran** ditulis ringkas (**Babak 12**) dan tidak lagi menimpa Gudang.
- **Pemain baru** (di bawah Lv 5 dan Babak terbuka paling tinggi 3): di "Mau main apa?" kelompok Petualangan & Tantangan serta Sosial & Santai terlipat, buka dengan satu ketuk. Tidak ada mode yang dikunci.
- **Keluar dari Gua Rahasia, World Boss, atau Mabar** ditanya dulu karena sesinya tidak bisa dilanjutkan.
- **Latihan Bos**: angka nyawa bos disembunyikan; selama TITIK LEMAH bos tidak menyerang.
- **Uji Performa (10 dtk)** di Pengaturan, Data uji HP: FPS rata-rata, 1% terendah, ms/frame, draw call, RAM puncak, dan saran GRAFIS. Saran: Hemat bila FPS di bawah 30 (atau terendah di bawah 15), Normal bila di bawah 50 (atau terendah di bawah 30), selain itu Tinggi. Baru berubah setelah **Terapkan**.
- Untuk pengembang: `python alat/uji_hp.py <folder>` menangkap layar HP dan galat log dengan batas waktu; `python rilis.py sama x --tanpa-unggah` hanya menulis `build/uji.apk`.

## 4.35 Versi 5.18.0: mode baru, Demam Rimba, atur HUD

**Rantai Bos** (terbuka sesudah 3 peta Perburuan Bos tamat)
- Rantai Biasa: 3 bos, hadiah 200 koin dan 1 kristal. Rantai Raja: 5 bos, bos terakhir selalu Mengamuk, hadiah 400 koin dan 3 kristal. Tema bos diacak.
- Di antara bos, pilih 1 dari 3 berkah (5 detik, lalu terpilih sendiri): Serangan +25%, Nyawa +2, JURUS terisi 30% lebih cepat, Lari +15%, atau Perisai awal 8 detik.
- Waktu tercepat dicatat. Gelar **Pemutus Rantai**. Tidak bisa dilanjutkan; keluar ditanya dulu.

**Jaga Api Unggun**
- Api di tengah punya nyawa 100%. Gelombang datang dari empat arah tiap 20 detik. Tebang pohon dan tambang batu bara untuk bahan sesi.
- Dekati tapak di sekitar api, tombol **Bangun** muncul. Biaya tingkat 1, 2, 3:
  - Pagar Duri (memperlambat dan melukai): 6, 10, 14 kayu.
  - Menara Panah (menembak sendiri): 8 kayu 3 bara, 12 kayu 5 bara, 16 kayu 8 bara. Ada dua tapak.
  - Lentera Suci (memulihkan kamu dan api di antara gelombang): 5, 8, 11 bara.
- Tapak tingkat 3: 5 kayu memulihkan api 15%. Bonus 150 koin bila bertahan 5 gelombang, 400 koin bila 10. Rekor gelombang dicatat. Bingkai **Bara** untuk rekor 10. Bahan sesi tidak masuk gudang tetap.

**Tantangan Kilat** (90 detik, berganti tiap hari menurut tanggal HP)
- Hujan Meteor (lingkaran bahaya, koin 1,5x), Mode Cepat (kamu dan musuh 30% lebih cepat), Raja Kecil (musuh sedikit tapi elit).
- Bonus menang sekali sehari: 100 koin dan 1 kristal.

**Demam Rimba** (8 detik)
- Pemicu: combo x5 bertahan 4 detik, atau 2 Hindar Sempurna beruntun. Kena pukul memutus hitungan.
- Serangan +20%, lari +15%, tebang dan tambang +25%, aura dan pinggir layar emas. Kilau dan musik cepat mati bila "Guncangan layar & kilat" dimatikan. Tidak aktif di tutorial, latihan, Desa, dan World Boss.

**Tong peledak dan jamur** (Perburuan, Bertahan, Ekspedisi, Rantai Bos): pukul tong merah, 0,4 detik kemudian meledak radius 3,5 dan hanya melukai musuh. Jamur memulihkan 1 nyawa.

**Musuh elit**: lebih besar, bercincin ungu dan emas, nyawa 3 kali. Hadiahnya koin 5 kali, peluang 30% kristal, peluang 30% senjata emas 6 detik. Muncul di Bertahan, Perburuan peta 4 ke atas, Rantai Bos, dan Raja Kecil.

**Lain-lain**
- Panah di tepi layar menunjuk bos, Kurir Burung, Pedagang, dan Api Unggun yang berada di luar kamera.
- Jejak tebasan tiap ayunan (emas saat Senjata Emas atau Demam).
- Layar hasil punya kartu Waktu, Kerusakan, Hindar Sempurna, Demam Rimba, serta tombol **Kembali** dan **Main Lagi**.
- Diperbaiki: suara ayunan selalu memakai senjata karakter pertama (di PC bahkan SERANG macet) sejak v5.9.0.
- Data uji HP: `damage_dealt` selalu bilangan bulat; `boss_hp_pct` di Bertahan hanya diisi bila ada bos hidup saat sesi berakhir.
- Model musuh digabung per sendi supaya lebih sedikit beban gambar.

**Catatan uji HP nyata (v5.17.0, Infinix Note 30 Pro, akun Lv 12, SERANG 40)**: FPS rata-rata 16 sampai 22 (terendah 11 sampai 18), RAM 610 sampai 719 MB, World Boss tamat dalam 34 detik dari 180. Angka World Boss belum diubah.

## 4.36 Perbaikan v5.18.1

- Demam Rimba sekarang juga menaikkan tebang 25% (di v5.18.0 baru tambang).
- Layar hasil World Boss punya kartu Waktu, Kerusakan, Hindar Sempurna, dan Demam Rimba.

## 4.37 Versi 5.19.0

**Tiga perbaikan**
- **Lobi Mabar** tidak lagi terpotong: judul, jaringan, dan hitung mundur di atas; daftar kursi 2x2 bisa digulir; tombol Mulai, Lawan Bos, Siap, Undang, Keluar selalu terlihat di bawah. Semua popup kini dijauhkan dari poni.
- **Info FPS** satu baris. Sebabnya label dipaksa selebar 260 px sehingga teks panjang terlipat.
- **Golem Akar (dan musuh lain) tidak lagi gepeng raksasa**. Sebabnya animasi kena pukul memakai skala yang sedang gepeng sebagai skala asal, sehingga pukulan beruntun menumpuk (terukur 8 kali lebar, 0,1 kali tinggi sesudah 14 pukulan). Kilat putih kena pukul juga tidak lagi menghapus warna asli musuh.

**Demam Rimba**: bar tipis di bawah SERANG menunjukkan combo x5 yang ditahan (4 detik), tanda 1/2 GESIT, atau sisa Demam.

**Jaga Api Unggun**
- Dekati tapak: cincin jangkauan (Menara 11, Pagar 6,5 dari api) dan papan tingkat serta biaya (hijau cukup, jingga kurang).
- Tiap 5 gelombang datang **BOS MINI**: memberi 12 kayu, 6 bara, 60 koin, dan memulihkan api 15%.
- Api di bawah 30%: bunyi peringatan, pesan, dan tepi merah berdenyut (ikut saklar "Guncangan layar & kilat").

**Rantai Bos**: bar kemajuan dan ikon berkah di atas layar, tombol **Pilih Cepat**, dan dua berkah baru: Pulih Tempur (+1 nyawa tiap bos tumbang) dan Bara Kritis (+10% peluang kritis).

**Kartu Tantangan Kilat** menulis aturan hari ini, BONUS SIAP atau SELESAI HARI INI, dan waktu menuju 00:00.

**Gelar & Kosmetik**: yang terkunci punya angka dan bar kemajuan serta tombol **Menuju Mode**.

**Atur HUD**: preset **Jempol Dekat** (bawaan tetap lewat Kembalikan bawaan, bisa di-Undo), saklar **Kisi bantu**, dan peringatan bila dua bagian saling menutupi.

**Data uji HP**: kolom baru `game_version` dan `gfx_preset` (mis. `normal/60`); baris lama tetap terbaca.

## 4.38 Versi 5.20.0

**Tingkat World Boss** (pilih di layar World Boss):

| Tingkat | Nyawa bos | Hadiah | Terbuka bila |
|---|---|---|---|
| Biasa | 2200 (sama seperti dulu) | sampai 300 koin, 6 taring, 4 kristal | level 10 |
| Keras | 5500 (x2,5) | x1,5: 450 koin, 9 taring, 6 kristal | menang di Biasa |
| Mimpi Buruk | 8800 (x4) | x2: 600 koin, 12 taring, 8 kristal | menang di Keras |

Batas waktu tetap 3 menit. Jatah hadiah penuh tetap **sekali sehari untuk semua tingkat**. Persen terbaik dan rekor lama milik tingkat Biasa; Keras dan Mimpi Buruk punya rekor waktu sendiri. Yang sudah pernah menang langsung bisa memilih Keras.

**Tempa Senjata** (Bekal, Senjata): senjata yang dimiliki bisa ditempa sampai +5, damage +5% per tingkat (maksimal +25%). Tingkat disimpan per senjata; pemain lama mulai +0. Karakter berjurus tanpa senjata tidak bisa menempa.

| Tempa | Taring | Bara | Emas | Kristal |
|---|---|---|---|---|
| +1 | 2 | 20 | 4 | 0 |
| +2 | 3 | 35 | 8 | 1 |
| +3 | 5 | 50 | 12 | 2 |
| +4 | 7 | 70 | 18 | 3 |
| +5 | 10 | 100 | 25 | 5 |

## 4.39 Perbaikan v5.20.1

- **Latar gelap popup** kini menutupi seluruh layar. Sebabnya lapisan popup dikecilkan mengikuti area aman HP, sedangkan latar gelap hanya dilebarkan ke kiri dan kanan, sehingga tepi atas dan bawah tetap terang.
- **Tombol Tempa** yang belum bisa ditekan menulis bahan yang kurang, mis. "Kurang 13 bara, 3 emas".

## 4.40 Versi 5.21.0

**Halaman utama** tidak lagi punya pita **Langkah Berikutnya** (mis. "Babak 12"). Pengingat tetap ada lewat lencana merah dan strip **Ambil semua**.

**Asah Jurus** (Bekal, Karakter; juga tombol di layar Jurus): 9 karakter tanpa senjata (Penjaga Hutan, Karyawan Toko, Zombie Jinak, Vampir Tobat, Hantu Baik, Tengkorak Gembul, Pawana, Togar, Jaka Pendekar) bisa diasah sampai +5. Tiap tingkat menambah 5% kerusakan serangan dan jurus (maksimal +25%). Biayanya sama persis dengan Tempa Senjata (tabel di 4.38). Tombol menulis bahan yang kurang. Pemain lama mulai +0.

**Sapuan Berat** (tanpa tombol baru): pukulan ke-3 beruntun yang mengenai musuh memberi kerusakan +40%, mendorong musuh biasa, memecahkan perisai, jejak tebasan emas lebih besar, bunyi berat, dan jeda kilat. Jarak dekat sedikit lebih lebar; jarak jauh menembus satu musuh tambahan di belakang jangkauan (sampai 3 langkah). Jeda lebih dari sekitar 0,9 detik mengulang dari pukulan pertama.

**Dua musuh baru**

| Musuh | Nyawa | Perilaku | Cara melawan |
|---|---|---|---|
| Tameng Rimba | 8 | Perisai depan menahan 60% ("TANGKIS!") dan berbalik pelan | HINDAR lalu pukul dari samping atau belakang; atau pecahkan dengan Sapuan Berat, Jurus, tong peledak, atau Togar |
| Dukun Kabut | 4 | Menjaga jarak, tidak memukul; tiap 6 detik menyembuhkan musuh terluka terdekat (20% nyawanya, minimal 1,5) dengan garis cahaya hijau-ungu | Serbu lebih dulu |

Muncul di Perburuan Bos (peta 4 ke atas), Bertahan (sesudah menit ke-2), Ekspedisi, Gua Rahasia, Jaga Api Unggun (gelombang 3 ke atas), dan Tameng di Rantai Bos (mulai bos ke-2). Keduanya ada di Koleksi dan Cara main, tab MUSUH.

**Jaga Api Unggun**
- **Pengincar api** (mulai gelombang 3): Kera atau Kelelawar bergaris oranye yang langsung menuju api dan tidak peduli padamu, sampai dipukul sekali atau tersangkut Pagar Duri.
- **Kirim Sekarang**: di sela gelombang (musuh habis, sisa lebih dari 3 detik) tombol ini memanggil gelombang berikutnya dengan bonus 1 kayu per 3 detik dan 1 bara per 6 detik tersisa (dibulatkan: kayu ke atas, bara ke bawah).
- **Peti suplai** di tepi arena pada gelombang 4, 7, 10, dan seterusnya tiap 3: Peti Kayu +10 kayu atau Bara Kaya +6 batu bara (bergantian).

**Peti Terkutuk** (Perburuan Bos, Ekspedisi, Bertahan, Rantai Bos; pertama sesudah 35 detik, lalu tiap 70 detik): dekati untuk membuka. Keluar 3 musuh cepat, 1 elit. Kalahkan semuanya dalam 15 detik untuk 60 koin di lantai (bisa berlipat lewat bonus koin), 1 sampai 2 kristal, dan peluang 50% Senjata Emas 8 detik.

**Pohon Kuno** (Babak, Cari Sumber Daya, Ekspedisi; pertama sesudah 20 detik, lalu tiap 75 detik): lebih besar, nyawa 12, menjatuhkan 12 kayu dan satu barang (Magnet, Senjata Emas, atau +10 detik di Babak).

Peti Terkutuk dan Pohon Kuno tidak muncul di lomba Mabar.

**Peringkat Gaya S, A, B, C** di layar hasil Babak, Perburuan Bos, Ekspedisi, Gua Rahasia, Rantai Bos, Jaga Api Unggun, dan Tantangan Kilat. Poin: target tercapai 40; kena pukul 0 kali 30, sampai 2 kali 20, sampai 5 kali 10; Hindar Sempurna 5 ke atas 20, 2 ke atas 12, 1 kali 6; pernah Demam Rimba 10; cepat 10 (Babak sisa 15 detik; Api gelombang 8; Kilat kena paling banyak 1; lainnya selesai dalam 150 detik). S mulai 85, A 65, B 45. Ada satu tips, dan rekor terbaik tiap mode disimpan. Hanya tampilan, hadiah tidak berubah. Di Ekspedisi yang dinilai zona terakhir; di Gua seluruh ruang.

**Penguasaan Karakter** (18 karakter, Lv 1 sampai 5): tiap pohon tumbang, musuh kalah, dan bos kalah saat memakai karakter itu dihitung 1 aksi (bos dihitung sebagai musuh dan bos, jadi 2). Ambang: 50, 150, 350, 700, 1200 aksi. Hadiah koin sekali tiap naik: 50, 80, 120, 160, 250. Bintang tampil di daftar karakter dan di wajah profil. Tidak ada bonus kekuatan. Semua mulai dari 0.

## 4.41 Versi 5.22.0

**Jaga Api bersama (Mabar)**
- Cara mulai: buat room Wi-Fi atau hotspot di menu Mabar, teman bergabung, host menekan **Jaga Api**. 2 sampai 4 pemain.
- Tombol abu-abu bila: pemain kurang dari 2, mabar online (internet), atau ada HP yang belum v5.22.0. Catatan: sejak v5.24.0 Jaga Api bersama juga bisa lewat internet (lihat 4.43).
- Persediaan kayu dan bara satu untuk semua. Siapa pun boleh membangun di tapak dan menekan Kirim Sekarang.
- Pohon dan tambang tetap milik masing-masing HP; musuh, api, dan tapak dipegang host.
- Nyawa musuh gelombang +35% per teman. Bonus koin gelombang didapat tiap pemain.
- Pingsan: teman berdiri di dekatmu dan menahan SERANG. Semua pingsan, atau api padam, sesi selesai.
- Peti suplai hanya muncul saat main sendiri (sejak v5.23.0 juga saat berdua, lihat 4.42).

**Reaksi unsur (semua mode yang ada musuh)**

| Unsur | Sumber | Efek |
|---|---|---|
| BAKAR (4 dtk) | tong peledak, bom, Sapuan Berat busur | nyawa berkurang pelan |
| BEKU | Sapuan Berat tongkat sihir (2,5 dtk), jam beku (5 dtk) | musuh diam |
| AKAR | jurus Akar Hutan dan Akar Penjerat | musuh terikat |

- **BAKAR + AKAR = MELEDAK!**: 40 kerusakan ke semua musuh dalam jarak 3 (sejak v5.24.0 naik menurut level sampai 80, lihat 4.43).
- **BEKU + Sapuan Berat atau JURUS = PECAH!**: kerusakan dua kali, sekali per pembekuan. Bos tidak bisa dibuat diam, tetapi tetap bisa PECAH.
- Nama unsur tertulis di atas kepala musuh.

**Bonus Penguasaan bintang 5**: karakter itu mendapat serang dan jurus +5%, di semua mode termasuk World Boss. Pemain yang sudah bintang 5 langsung mendapatnya.

## 4.42 Versi 5.23.0

**Undangan Mabar**
- Di lobi room (host maupun tamu, online maupun Wi-Fi) ada **Bagikan Link** (lembar Bagikan Android) dan **Salin Undangan**. Saat lomba Mabar, keduanya juga ada di menu Jeda.
- **Tempel & Gabung** di layar Mabar membaca papan klip hanya saat ditekan: pesan undangan, tautan `rimbatycoon://join?...`, kode 6 angka (boleh berspasi), atau IP host.
- Tautan `rimbatycoon://join` membuka game yang sudah terpasang dan masuk ke room. Belum punya nama: diminta nama dulu. Belum selesai tutorial: boleh pilih masuk dulu atau tutorial dulu. Sedang main: ditanya "Keluar dari permainan ini?".
- WhatsApp tidak membuat `rimbatycoon://` bisa diketuk. Selama halaman web belum dipasang, pesan undangan berisi tautan unduh APK dan baris `rimbatycoon://`; penerima menyalin pesannya lalu menekan Tempel & Gabung.
- Halaman pengarah `https://` sudah disiapkan di folder `web/` tetapi **belum online**. Langkah pasang ada di `web/README.md`.

**Reaksi UAP!**
- **BAKAR + BEKU = UAP!**: 1,5 kerusakan ke musuh dalam jarak 2,5; gerak dan ancang-ancang mereka setengah kecepatan selama 2,5 detik.
- Cara memicu: jam beku atau Sapuan Berat sihir pada musuh terbakar; tong, bom, atau Sapuan Berat busur pada musuh beku.
- MELEDAK!, PECAH!, dan UAP! punya warna dan bunyi sendiri, serta dihitung di layar hasil dan misi.

**Jaga Api bersama**
- Peti suplai (gelombang 4, 7, 10, ...) kini muncul juga saat berdua; satu peti hanya bisa diambil sekali.
- Muncul kabar "Nama bangun ...", "Nama tekan Kirim Sekarang", "Nama ambil peti ...".
- Dua pemain menekan tapak yang sama hampir bersamaan: hanya yang pertama dibayar.

**Layar hasil**: +Penguasaan karakter beserta bar menuju bintang berikutnya, jumlah reaksi unsur, tombol **Babak Berikutnya** atau **Bos Berikutnya**.

**Kekuatanmu** menulis persen Tempa Senjata, Asah Jurus, dan Penguasaan bintang 5.

**Misi baru** (misi lama tidak berubah)

| Misi | Harian | Mingguan |
|---|---|---|
| Picu Reaksi Unsur | 3x, 90 koin | 20x, 500 koin + 6 kristal + 1 taring |
| Kalahkan Tameng Rimba / Dukun Kabut | 3x, 90 koin | 15x, 550 koin + 5 kristal + 2 taring |
| Raih Peringkat Gaya A atau S | 1x, 100 koin | 5x, 600 koin + 6 kristal + 1 taring |

## 4.43 Versi 5.24.0

**Jaga Api bersama lewat internet**
- Host membuat room **online**, teman bergabung, host menekan **Jaga Api**. Semua HP harus v5.24.0.
- Musuh, api, tapak, dan peti dipegang HP host, dikirim lewat server sekitar 3 kali per detik. Di internet lambat gerak musuh terasa tertinggal; bila 10 detik tidak ada kabar, tamu menjalankan musuhnya sendiri.
- Lomba Tebang dan Lawan Bos online tetap seperti dulu (musuh tiap HP sendiri).

**MELEDAK! mengikuti level**: 40 di level 1, naik 4 tiap level, paling tinggi 80 (level 11 ke atas).

**Penyesuaian kesulitan** (dasarnya hasil bot sederhana, bukan uji pemain)

| Bagian | Dulu | Sekarang |
|---|---|---|
| Babak 5, target pohon | 14 | 12 |
| Perburuan peta 4, musuh per gelombang | 6 sampai 8 | 5 sampai 7 |
| Perburuan peta 4, nyawa bos | x1,45 | x1,23 |
| World Boss Keras, nyawa | 6600 | 5500 |
| World Boss Mimpi Buruk, nyawa | 11000 | 8800 |

**Papan rekor online baru**: Rantai Biasa dan Rantai Raja (waktu tercepat), Jaga Api (gelombang tertinggi). Rekor lama ikut terkirim saat profil tersimpan lagi.

**Tautan undangan `https://`** sudah aktif: diketuk di WhatsApp membuka halaman undangan, lalu game (atau mengunduh APK bila belum punya).

**Perbaikan**: di Jaga Api berdua, pemain yang pingsan sekarang benar menunggu dibangunkan (dulu muncul galat).

## 4.44 Versi 5.25.0

**Semua popup muat di layar.** Tiap popup punya tiga bagian: judul dan tombol x (tetap), isi (digulir bila panjang, ada panah kecil), dan tombol utama di bawah (tetap). Tinggi dihitung dari area aman HP dengan jarak 14 dari tepi. Latar gelap tetap menutup seluruh layar.

**Penyebab Waktu Habis terpotong:** isi popup ditaruh langsung di bingkai tanpa gulir dan tanpa batas tinggi, sehingga isi yang lebih tinggi dari layar meluap ke atas dan bawah.

**Layar hasil** sekarang dua kolom: kiri nilai, Peringkat Gaya, sebab kalah, dan Penguasaan; kanan empat angka dan hadiah. Saat kalah ada tombol **Tingkatkan**: membuka layar Karakter di atas hasil; ditutup, kembali ke hasil.

**Sebab kalah:** Babak menulis kurang berapa pohon dan berapa kali kena pukul; bos menulis sisa nyawa bos dalam persen; Jaga Api menulis gelombang.

**Persiapan Bos** menambah satu baris pengingat bila relevan: senjata atau jurus masih +0 (Perburuan peta 4 ke atas, World Boss Keras ke atas), slot Jimat kosong, atau belum makan bekal. Tombol Bekal dan Altar membuka layarnya.

**Papan rekor:** enam papan dalam dua baris; Rantai Bos ditulis menit:detik, Jaga Api "Gelombang X"; peringkatmu, potret, dan bintang Penguasaan tersemat di bawah. Sejak v5.26.0 tiap baris pemain lain juga punya potret karakter dan bintang Penguasaan (lihat 4.45).

### 4.45 Potret papan rekor dan saringan angka (v5.26.0)

- Di tab **Teman** dan **Semua pemain**, tiap baris berisi potret karakter yang dipakai, nama, bintang Penguasaan karakter itu (0 sampai 5), angka, dan provinsi.
- Pemain yang belum membuka papan atau menyimpan profil dengan v5.25.0 ke atas belum punya potret; bintang baru terkirim dari v5.26.0.
- Server menyaring saat papan dibaca: Skor terbaik dan MUSUH kalah paling besar 1.000.000, Peta bos paling besar 30, Rantai Biasa 15 detik sampai 2 jam, Rantai Raja 30 detik sampai 2 jam, Jaga Api 1 sampai 200 gelombang. Angka di luar itu tidak ditampilkan; data tersimpannya tidak diubah.
- Satu pemain paling banyak mengirim profil 20 kali per menit.
- Ini hanya menyaring angka ngawur. Angka dihitung di HP, jadi bukan anti-curang penuh.

### 4.46 Pindah host online dan Misi bersama (v5.27.0)

**Pindah host online.** Tamu memantau detak host (tiap 15 detik). Bila host pamit (kolom host di room dikosongkan, room tidak dihapus bila masih ada pemain lain) atau tidak berdetak 45 detik, semua tamu memilih pengganti yang sama: pemain (bukan penonton) yang paling lama di room. Pengganti menulis ulang room yang sama (kode sama, `ver` sama, jadi `ROOM_VER` 7301 tidak berubah), mulai berdetak, dan menyiarkan daftar pemain. Tamu lain mengirim ulang "join" supaya dicatat; yang tidak muncul dalam 25 detik dikeluarkan. Bila pengganti juga diam 45 detik, pemain berikutnya dicoba. Tanpa pengganti, room berakhir seperti dulu (90 detik tanpa detak). Jaga Api online: host baru melanjutkan musuh bersama lewat `take_over`. Pemain versi lama di room yang sama tidak tahu urusan ini; saat host baru versi 5.27.0 muncul mereka tetap ikut membaca room.

**Misi bersama (Ekspedisi dan Gua Rahasia).** Di lobi, host menekan **Misi bersama** (aktif bila semua kursi memakai v5.27.0 ke atas, di Wi-Fi maupun online), lalu memilih satu Ekspedisi yang sudah terbuka untuknya atau Gua Rahasia Mudah, Normal, atau Sulit. Semua pemain masuk dengan benih sama; Gua memakai urutan ruang yang sama.
- Musuh tiap pemain sendiri (tidak dipegang host). Teman terlihat dan dihitung hanya bila satu **area** (nomor zona Ekspedisi atau nomor ruang Gua). Papan kecil di kiri atas menulis nyawa teman dan "di sini" atau "area lain".
- Bos 75% lebih tebal untuk tiap teman tambahan (dua pemain 1,75x); nyawa bos = maksimum dikurangi kerusakan semua teman di area yang sama. Teman pingsan dibangunkan dengan mendekat dan menahan SERANG 3 detik; semua pingsan berarti selesai.
- Ekspedisi mulai dari zona tersimpan masing-masing pemain. Hadiah tamat seperempat (seperti Lawan Bos online), tidak membuka ekspedisi berikutnya, tidak mengubah titik simpan zona. Gua bersama: seperempat koin, tanpa kristal, taring, atau rekor waktu.
- Layar hasil menampilkan MVP Tim dan tombol Kembali ke lobi. Tidak bisa dilanjutkan dari MAIN.

**Ukuran ekonomi (hanya diukur, angka tidak diubah).** `alat/simulasi.gd -- ekonomi` (bot, 8 kali tiap baris; bot tidak bisa menyelesaikan World Boss dan Ekspedisi): satu babak 1 memberi sekitar 80 sampai 115 koin, Perburuan Bos 0 sekitar 190 sampai 200 koin, Gua Mudah sekitar 240 sampai 280 koin, Jelajah sekitar 150 koin. Harga: karakter 450 sampai 6.600 (total 56.250), senjata 300 sampai 4.800 (total 17.550). Hasil bot hanya perkiraan kasar, bukan uji pemain; angka belum diubah menunggu arahmu.

**MVP Tim** (hasil Mabar): satu lencana tiap pemain, urut: Penyelamat (membangunkan teman), Pembantu Api (memasang atau menaikkan bangunan), Pemicu Reaksi, Pemukul Terberat, Penebang Cepat; sisanya Rekan Setia. Tombol + Teman ada di barisnya. Teman yang masih versi lama tampil sebagai Rekan Setia.

**Online:** angka dalam paket dibulatkan dua desimal (paket 20 musuh 3375 menjadi 2100 byte). Bar FPS dan lobi menulis Wi-Fi atau Online beserta jeda.

**Tempur:** Tameng Rimba yang pecah memunculkan serpihan emas dan cincin retak; garis sembuh Dukun Kabut lebih terang; tulisan BAKAR, BEKU, AKAR, UAP lebih besar.

**Uji otomatis:** 94 popup diperiksa pada 1280x720, 1600x720, 2340x1080 berponi, 2400x1080 berponi, dan layar mini setinggi 540.

### 4.47 Mode LIVE: gift, like, follow, dan komentar TikTok (build uji, direncanakan v5.28.0)

Belum dirilis: versi di `project.godot` masih 5.27.0 dan yang dibuat hanya APK uji (`python rilis.py sama x --tanpa-unggah` -> `build/uji.apk`).

**Dua sisi.** Di menu utama, di atas tombol MAIN, ada saklar **BIASA | LIVE** (bagian "Saklar BIASA | LIVE" di Atur halaman utama) dengan status Mati, Menghubungkan, Terhubung, atau Putus. Bawaan selalu BIASA, tiap kali game dibuka (pilihan sisi tidak disimpan). Selama BIASA tidak ada koneksi apa pun: penghubung `live.gd` baru dibuat saat LIVE dipilih dan dibuang lagi saat kembali ke BIASA (sambungan ditutup, antrean kosong). Memilih LIVE membuka **Pengaturan LIVE**: alamat server, kode pairing, username TikTok, Hubungkan, Putuskan, Tes Efek. Alamat dan username disimpan di `user://live.json`; kode pairing hanya di memori, tidak ikut simpanan atau cadangan server.

**Mode yang menerima efek:** Bertahan, Jaga Api Unggun (sendiri), dan Perburuan Bos. Saat LIVE menyala, ketiganya otomatis menjadi sesi LIVE. Kartu lain tetap tampil, redup, bertanda "Hanya Mode Biasa"; diketuk, game menawarkan beralih ke BIASA. Mabar, tutorial, dan latihan tidak pernah menerima efek. Sesi dikunci saat ronde mulai (`s.live`), jadi tidak bisa berubah di tengah jalan. Menu Jeda punya **Efek LIVE** (nyala/mati) dan **Tes Efek**; mematikannya menghentikan efek tetapi ronde tetap LIVE. Koneksi putus: permainan jalan terus dan `live.gd` menyambung ulang sendiri (jeda 1, 2, 4, 8, 16, lalu 30 detik).

**Efek (tetap, tanpa undian; total koin = nilai koin x jumlah):**

| Pemicu | Efek |
|---|---|
| Gift 1-9 koin | JURUS terisi 10% |
| Gift 10-49 | Pulih 1 nyawa (Jaga Api: api pulih 5%) |
| Gift 50-99 | Senjata Emas 8 detik |
| Gift 100-499 | Bom area dan Perisai |
| Gift 500-999 | Demam Rimba 8 detik dan JURUS penuh |
| Gift 1000+ | MUSUH elit bernama pengirim; kalah = nyawa pulih penuh |
| Tiap 100 like (total) | Magnet |
| Follow | Perisai, sekali per user per sesi |
| Komentar "kera" | Kera Penjarah bernama pengirim (jeda 15 detik per user, 5 detik global) |
| Komentar "beku" | Jam beku (jeda 60 detik global) |

Rentang dan aturan khusus per `giftId` ada di `live-server/config/efek.json` (dimuat ulang tanpa memulai ulang server, tanpa membuat APK). Server memilih efek; game hanya menerima nama dari daftar yang dikenal (`Game.LIVE_FX`) dan menjepit semua angka (durasi 1-15 detik).

**Batas beban.** Paling banyak 3 MUSUH LIVE hidup bersamaan; bila total MUSUH sudah 15 efek MUSUH menunggu di antrean. Paling banyak 2 efek diproses per detik. Antrean 30 efek; efek sejenis yang menunggu digabung; bila penuh, efek jadi isi JURUS (dihitung, dicatat, tidak dibuang diam-diam). Efek menunggu saat jeda atau popup terbuka dan tidak jalan setelah ronde selesai. Saran GRAFIS Hemat dan 30 FPS muncul di Pengaturan LIVE, tidak diubah otomatis. Catatan HP nyata (bagian 4.34, v5.17.0) hanya 16 sampai 22 FPS dan siaran menambah beban: belum diukur dengan LIVE.

**Hasil sesi LIVE terpisah.** Sesi bekerja di salinan profil yang dibuang sesudahnya, ditambah penjaga di satu pintu penulisan (`save_profile`, `keep`, `forget`, `Social.sync_profile`). Tidak berubah: koin, gudang, kristal, taring, EXP, misi, Penguasaan, Koleksi, bintang, peta terbuka, gelar, rekor, papan rekor online, bekal, dan stok ramuan. Sesi LIVE tidak bisa dilanjutkan dan tidak menyentuh `lanjut_<mode>.save`. Rekor LIVE per mode ada di `user://live.json`; nama penonton tidak disimpan. Layar hasil: skor, 3 pendukung teratas (nama hanya di memori), efek terbanyak, dan "Sesi LIVE: progres biasa tidak berubah".

**Tampilan.** Bagian HUD baru **Kabar LIVE** (3 baris kabar terbaru + baris status/pendukung, bisa dipindah dan disembunyikan di Atur HUD & tombol). Tanpa logo TikTok atau gambar gift asli.

**Server perantara (`live-server/`, tidak ikut APK).** TikTok LIVE -> Node.js -> WebSocket -> `live.gd`. Node 22.6+, TypeScript dijalankan langsung (`--experimental-strip-types`), `ws`, `zod`, `tiktok-live-connector` 2.6.0. Cara pakai pemula ada di `live-server/README.md`. Kode pairing 6 angka acak dibuat tiap server mulai (maks 5 salah per alamat, lalu diblokir 60 detik). `ws://` hanya untuk jaringan sendiri (localhost, LAN, Tailscale 100.64-127.x); internet wajib `wss://` (`PUBLIC=1` menolak start tanpa TLS). Gift beruntun diproses sekali saat streak selesai (gift yang streak-nya tidak pernah ditutup tetap dibayar sekali setelah 10 detik diam); ID unik mencegah peristiwa ganda; peristiwa lama saat baru tersambung diabaikan; nilai koin tidak tersedia memakai efek terkecil dan dicatat; nama penonton dibersihkan, dipotong 20 huruf, dan kata kasar disamarkan. Pesan ke game: `{"v":1,"id","type","user","gift","count","coins","effect","params":{"dur"}}`. Halaman `/simulator` (hanya `npm run dev`, hanya dari komputer yang sama) mengirim gift tiap tingkat, streak x50, ID ganda, banjir 200 gift, like, follow, komentar, dan putus koneksi lewat jalur yang sama dengan TikTok asli.

**Beda panduan dan kode.** Dicek yang menyentuh fitur ini: Demam Rimba 8 detik (4.35, `Data.FEVER_TIME` = 8.0), Peti Terkutuk 35/70 detik dan Pohon Kuno 20/75 detik (4.40, `curse_wait`/`old_wait`), Bos Mini Jaga Api 12 kayu, 6 bara, 60 koin, api 15% (4.37, `Data.FIRE_MINI`): semuanya sama dengan kode. Catatan HP nyata "16 sampai 22 FPS" ada di bawah 4.35 dengan label v5.17.0 (bukan di bagian 7); belum ada pengukuran yang lebih baru. Bagian 4.37, 4.40, 6, dan 7 tidak dibaca baris demi baris untuk fitur yang tidak berhubungan dengan LIVE, jadi perbedaan di sana mungkin belum ketahuan.

**Belum diuji:** LIVE TikTok sungguhan (adaptor ditulis dari README dan tipe `.d.ts` library; contoh README memakai `user.uniqueId` dan `comment`, tipenya `user.nickname` dan `content`, adaptor membaca keduanya) dan HP sungguhan. Yang diuji: 24 tes server, tes aturan dan layar di `tests.gd`, dan uji ujung ke ujung klien Godot ke server tiruan (pairing, streak x50 = satu pesan, ID ganda, putus dan sambung ulang).

### 4.48 Donasi Saweria (direncanakan v5.28.0, belum dirilis)

Sama seperti Momo Games. Di halaman utama ada tombol **Donasi** di samping **Bagikan**, desainnya sama (v5.28.1; di layar 16:9 papan gudang sedikit dikecilkan supaya muat) (bisa dipindah atau disembunyikan di Atur halaman utama). Popup-nya berisi hati beranimasi (diam pada GRAFIS Hemat), QR, alamat `saweria.co/rynnnn10`, tombol **Dukung** (membuka browser) dan **Salin Link**.

Saat pingsan ada pilihan **Dukung +1 Hati**: buka halaman dukungan, lalu **Lanjut Main +1 Hati** (hidup dengan 1 nyawa). Sekali per ronde, berbagi jatah dengan **Hidup lagi** berbayar koin (3 nyawa). Berlaku di mode yang sama dengan Hidup lagi: tidak di Mabar, Rantai Bos, Jaga Api, Tantangan Kilat, dan sesi LIVE. Karena itu layar pingsan sekarang muncul walau koin tidak cukup. Game tidak bisa memeriksa pembayaran: hati diberikan setelah halaman dibuka.

### 4.49 Versi web (v5.29.0)

Game bisa dimainkan di browser: **https://rynnn10.github.io/rimba-tycoon-rilis/play/**. Tiap `rilis.py` menerbitkan APK, web ikut diterbitkan dengan versi yang sama (`godot/alat/web.py`, preset ekspor "Web" tanpa thread). Muat pertama mengunduh sekitar 60 MB; sesudahnya disimpan browser. Di HP pakai posisi mendatar.

Beda dengan APK: tidak ada Mabar Wi-Fi/hotspot (Mabar online tetap ada), tidak ada update dari GitHub atau video cara update (cukup muat ulang halaman), **Bagikan** membagikan tautan web, tidak ada notifikasi dan lokasi GPS. Mode LIVE hanya bisa ke server `wss://` (atau `ws://localhost`). Kemajuan tersimpan di browser itu saja, terpisah dari APK. Belum diuji di browser HP.

### 4.50 Akun di banyak perangkat, keluar akun, dan versi Play Store (v5.30.0)

**Satu akun.** Akun = kode 16 huruf di **Profil > Akun & cadangan** (perlu mengisi nama). Masukkan kode itu di HP lain atau di versi web untuk memakai akun yang sama. Saat game dibuka atau kembali ke depan, progres yang lebih baru di server diambil otomatis. Bila perangkat ini juga punya perubahan yang belum terkirim, muncul **Progres berbeda**: pilih **Pakai server** atau **Pakai perangkat ini**. Server menolak cadangan yang akan menimpa versi lebih baru (game lama tetap menyimpan seperti dulu). Progres tidak digabung, hanya satu yang dipakai. Simpanan **Lanjutkan**, pengaturan, dan tata letak tombol tetap per perangkat.

**Animasi cadangan.** Menyimpan: panah naik ke awan; memulihkan: panah turun; berakhir centang atau silang.

**Keluar akun.** Tombol **Keluar akun** (dua kali tekan) menyimpan dulu ke server; tanpa internet tidak keluar. Sesudahnya mode tamu: profil kosong, tidak dikirim ke server. **Masuk lagi: nama** mengembalikan akun (progres tamu hilang); **Lupakan akun itu** menghapus jalan pintas itu (catat kodenya dulu). Mengisi nama di mode tamu membuat akun baru.

**Versi Play Store** (`versi play store.aab` di folder utama, dibuat `rilis.py`): sama dengan APK kecuali tanpa Donasi dan **Dukung +1 Hati**, tanpa update dari GitHub dan video cara update, tanpa izin memasang APK, dan **Bagikan** memakai tautan Play Store. Belum diunggah ke Play.

### 4.51 Masuk dengan Google dan Hapus akun (v5.31.0)

**Masuk dengan Google.** Buka **Profil > Akun & cadangan > Masuk dengan Google**. Browser membuka halaman login; pilih akun Google, salin **kode 8 huruf**, ketik di game, tekan **Pakai kode**. Kode sekali pakai, berlaku 5 menit; jangan diberikan ke orang lain. Akun Google yang belum terhubung akan dihubungkan ke akun yang sedang dipakai (perlu nama). Yang sudah terhubung membuat perangkat ini masuk ke akunnya: akun sebelumnya disimpan dulu (kodenya ditampilkan, bisa **Masuk lagi**), sedangkan progres tamu diganti. **Kode pemulihan lama tetap bekerja seperti biasa.** Server hanya menyimpan sidik acak ID Google, bukan nama atau email, beserta kunci akun yang terhubung.

**Hapus akun.** Tombol **Hapus akun** (dua kali tekan) di bawah popup yang sama menghapus profil, cadangan, laporan, dan hubungan Google dari server, lalu perangkat jadi tamu. Tidak bisa dibatalkan. Bisa juga dari halaman login: lewat Google, atau dengan kode pemulihan.

**Game lain** bisa memakai server dan halaman yang sama dengan nama sendiri (`?game=...`); akunnya terpisah per game.

### 4.52 Karakter premium Jaka Pendekar (v5.32.0)

Dibeli di layar **Karakter** seharga **15000 koin** (termahal). Pendekar berikat kepala yang memakai keris sendiri, tidak memakai senjata toko. Nyawa 6 (+1), lari 108%, koin 115%, JURUS terisi 120%. Pasif: menahan 1 pukulan tiap 20 detik. Serangan: tebasan keris (damage 16, jangkauan 3, jeda 0,34 detik). Jurus **Tusuk Naga**: kerusakan besar ke semua musuh dalam jangkauan 9, musuh kaget 2,5 detik, pemain kebal 3 detik.

### 4.53 Hewan versi baru dari Blender (v5.33.0)

Tujuh hewan memakai model baru buatan sendiri (`assets/models/hewan_*.glb`): **Tupai Lincah**, **Serigala Hutan**, **Burung Hantu** (pet), **Burung Kurir**, **Lebah**, **Kelelawar**, dan **Kera Penjarah** (musuh). Cara main, kekuatan, harga, dan syarat pet tidak berubah; hanya tampilannya.

- Pet kini bergerak: kepala menoleh, ekor mengibas, kaki melangkah, sayap mengepak, dan mata berkedip.
- Gerak menyerang lebah (menusuk), kelelawar (menukik), dan kera (mengayun pentungan) sama seperti sebelumnya.
- Model dibuat hemat: 2.100 sampai 6.300 segitiga, warna disimpan di titik sehingga tiap bagian cukup sekali gambar.

### 4.54 Karakter, musuh, dan suara jurus baru (v5.34.0)

Semua karakter (kecuali Jaka Pendekar) dan musuh berbentuk manusia, kerangka, Boneka Salju, Kaktus, Golem Batu, dan Golem Akar memakai badan baru buatan sendiri di Blender (`assets/models/rupa_*.glb`). Harga, kekuatan, pasif, jurus, dan cara main tidak berubah.

- Lengan dan kaki berlekuk, jari beruas yang menggenggam senjata, tongkat, atau beliung.
- Wajah pahatan baru untuk Vampir Tobat, Zombie Jinak, Tengkorak Gembul, dan topeng kayu Pawana.
- Penjaga Hutan, Karyawan Toko, Zombie, Vampir, Hantu, dan Tengkorak kini memakai rangka yang sama dengan karakter lain: serangan biasa berupa gerakan sihir, lempar, atau cakar, tidak lagi memukul/menendang.
- Jurus berbunyi sendiri-sendiri: putaran, akar, koin, auman, isap darah, arwah, gempa, jerat, dan seismik (`assets/sfx/jurus_*.ogg`). Jurus Tusuk Naga (Jaka) tetap bunyi lama.
- Model dibuat hemat: 4.700 sampai 10.500 segitiga, warna disimpan di titik.
- Warna tujuh hewan (v5.33.0) yang tampil terlalu gelap sudah dibetulkan.
- Ikon aplikasi baru: dua kapak bersilang dan tulisan Rimba Tycoon di tengah hutan (juga dipakai di web).

### 4.55 Popup Pet dan kunci rotasi (v5.35.0, v5.35.1)

- **Menu Prestasi > Pet** (diubah di v5.35.1): hanya 3 pet, yaitu Tupai Lincah, Serigala Hutan, dan Burung Hantu, dalam 3D. Tombol nama menunjukkan statusnya: **emas bertanda centang** = DIPAKAI, **biru bergambar mata** = dimiliki, **gembok** = terkunci (tertulis level Kandang yang dibutuhkan). Judul menampilkan jumlah yang dimiliki. Hanya untuk melihat; mengajak atau melepas pet tetap di Kandang. Hewan musuh ada di Koleksi.
- **Rotasi layar**: game kini mengikuti kunci rotasi HP. Bila rotasi otomatis dimatikan, layar landscape diam pada satu arah. Bila dinyalakan, layar berbalik mengikuti kemiringan HP. Sebelumnya (sejak v3.4.0) game memaksa mengikuti sensor walau rotasi otomatis mati. Game tidak pernah mengubah pengaturan rotasi HP (tidak punya izinnya).

### 4.56 Nama dan foto dari akun Google (v5.36.0)

- Sesudah **Masuk dengan Google** dan mengetik kode 8 huruf, foto akun Google tampil di kartu profil menu utama.
- **Belum punya nama** (tamu) dan akun Google belum terhubung: akun langsung dibuat dengan nama Google (dipotong 14 huruf). Ini menggantikan aturan lama yang meminta isi nama dulu.
- **Sudah punya nama**: nama Anda tidak diubah.
- **Menggantinya**, di Profil: ketik nama lain di kolom Nama, tombol **Pakai nama Google** (lalu Simpan profil), dan **Pakai wajah karakter** / **Pakai foto Google**.
- **Yang dilihat pemain lain**: nama (papan rekor, teman, Mabar). Foto hanya tampil di perangkat Anda. Server tidak menyimpan nama atau foto Google dari proses login.
- Yang sudah terhubung sebelum versi ini perlu **Masuk dengan Google** sekali lagi agar foto muncul. Foto belum bisa diunggah dari galeri.

### 4.57 Status, animasi, dan putuskan akun Google (v5.37.0)

- **Animasi saat masuk**: sesudah menekan **Pakai kode** muncul animasi awan, lalu centang **BERHASIL** atau silang **GAGAL** beserta sebabnya.
- **Status di tombol**: tombol di Profil kini bertulis **Akun · Google ✓** atau **Akun · belum Google**. Di layar Akun & cadangan tertulis **Akun Google: TERTAUT ✓** atau **belum tertaut**. Status dicek ke server, jadi butuh internet.
- **Putuskan akun Google** (tekan dua kali): hanya melepas tautan Google dan fotonya. Akun game, progres, cadangan, dan kode pemulihan tetap ada. **Catat kode pemulihan** sebelum memutus bila ingin memakai akun ini di perangkat lain. Bisa ditautkan lagi kapan saja.

### 4.58 Game lebih ringan (v5.37.1)

- Animasi karakter yang tidak pernah dipakai game dibuang dari 10 model: 39 MB jadi 14 MB. Unduhan pertama versi web dari sekitar 40 MB jadi sekitar 31 MB, dan APK ikut mengecil. Tampilan dan gerakan yang dipakai tidak berubah.
- Zombie, hantu, dan vampir kini muncul dengan gerakan diam yang benar.
- Untuk pembuat game: sesudah menambah atau memperbarui model, jalankan `python alat/pangkas_anim.py` dari folder `godot/`.

### 4.59 Batas FPS dan grafis menyesuaikan (v5.38.0)

- **Pengaturan > GRAFIS & LAYAR > Batas FPS**: 30, 60, 90, atau 120. Saklar lama "Batasi 30 FPS" diganti pilihan ini; yang dulu menyalakannya tetap 30. Angka 90/120 hanya berpengaruh di layar yang mendukung, dan sebagian HP menahan game di 60 lewat pengaturannya sendiri.
- **GRAFIS Otomatis** kini turun bertahap bila saat main FPS di bawah 90% target (54 untuk target 60 ke atas, 27 untuk 30) selama 4 detik: (1) resolusi 3D 85% tanpa pendar, (2) resolusi 70% tanpa bayangan dan daun, (3) resolusi 60%. Sebelumnya hanya sekali turun, dan baru bila di bawah 30. Grafis tidak naik lagi sendiri; pilih **Otomatis** sekali lagi untuk mencoba dari penuh.
- Preset Hemat, Normal, dan Tinggi tidak berubah. FPS tetap bergantung pada HP: angka 60 tidak dijamin di semua perangkat.

### 4.60 Grafis lebih ringan (v5.38.1)

- **Penyebab FPS rendah di Tinggi**: bayangan matahari menggambar ulang seluruh adegan 4 kali (750 ribu dari 1 juta segitiga per gambar saat 20 musuh), ditambah resolusi penuh 1080p.
- **Bayangan**: Tinggi kini 2 irisan (dulu 4), jarak 45. MUSUH tidak lagi membuat bayangan di preset mana pun.
- **Resolusi 3D** dibatasi menurut tinggi gambar: Tinggi 810, Normal 720, Hemat 600 piksel; tingkat Otomatis 810, 720, 650, 560. Tombol dan tulisan tetap tajam. Layar kecil tidak terpengaruh.
- **Benda jauh** digambar lebih sederhana.
- Di laptop uji, adegan 20 musuh turun dari sekitar 980 ribu menjadi 320 ribu segitiga. Di HP pembuat game hasilnya sudah lumayan (belum dicatat angkanya).

**Cadangan bila FPS mau dinaikkan lagi** (belum dipasang), urut dari yang paling berpengaruh:

1. Ringankan model musuh dan karakter: sekitar 8.000 jadi 4.000 segitiga (`PROJECT BLENDER/karakter/gim.py`, monster dan `hewan/buat.py` menyusul).
2. Matikan pendar (glow) di grafis Tinggi pada HP (`main.gd` `_graphics`).
3. Turunkan batas resolusi 3D Tinggi 810 ke 720 (`sfx.gd` `HEIGHTS`): paling cepat dikerjakan, gambar sedikit lebih buram.
4. Bayangan Tinggi 2 irisan jadi 1 (`main.gd` `_graphics`).
5. Kurangi rumput dan hiasan di tanah (`world.gd`).

Titik kembali: tag git `cadangan-fps-v5.38.1` di repo kode (`git checkout cadangan-fps-v5.38.1`).

### 4.61 Mode potret (v5.39.0)

- **Cara pakai**: menu utama > Pengaturan > GRAFIS & LAYAR > **Orientasi**: Lanskap atau Potret. Hanya bisa diganti dari menu utama.
- Saat berganti arah ada animasi singkat: layar tertutup, gambar HP berputar, lalu tampilan baru muncul.
- Game mengunci arahnya sendiri. Rotasi otomatis HP tidak diubah dan aplikasi lain tidak terpengaruh.
- **Tata letak**: menu disusun ulang (tombol atas, sumber daya, judul dan profil, lalu papan tombol dan MAIN di bawah). Popup dikecilkan seperlunya supaya muat. Kamera diperlebar.
- **Atur HUD dan halaman utama** disimpan terpisah untuk potret dan lanskap.
- **Web**: tidak perlu pilihan, tata letak mengikuti bentuk layar browser. Pesan "Putar HP ke mode mendatar" dihapus.

### 4.62 Halaman utama di posisi potret (v5.39.0)

Lanskap tidak berubah. Khusus potret:

- **Atas**: kartu profil di kiri (foto, nama, level, babak; **ketuk kartunya** untuk Edit Profil) dan empat ikon di kanan: Pengaturan, Tampilan, Bagikan, Donasi.
- Di bawahnya sumber daya selebar layar, lalu judul di tengah.
- **Bawah**: Ambil semua (kiri) sebaris dengan BIASA | LIVE (kanan), MAIN selebar layar, lalu MARKAS, BEKAL, SOSIAL, PRESTASI sejajar.
- Jam dan info FPS tersembunyi di potret; nyalakan lewat Pengaturan > Atur halaman utama.

## 5. Sosial

- **Profil**: nama, semboyan, provinsi, kota, kode teman 6 huruf, statistik, serta koin, kayu, batu bara, emas, dan kristal yang dimiliki. Provinsi dan kota bisa diisi otomatis dari lokasi HP (izin lokasi Android; koordinat tidak disimpan atau dikirim) dengan animasi radar selama mencari, atau lewat **Pilih dari daftar** (38 provinsi, 514 kabupaten/kota).
- **Cadangan progres**: otomatis ikut terkirim saat profil tersimpan ke server. Pulihkan di HP lain dengan kode pemulihan 16 karakter (rahasia). Dua HP dengan kode yang sama saling menimpa.
- **Papan rekor**: Saya, Teman, atau Semua pemain; urut skor terbaik, peta bos, atau musuh kalah (lewat server).
- **Teman (v4.1.0, dengan konfirmasi)**: ketik kode teman di popup Teman lalu **Kirim permintaan** (atau "+ Teman" di lobi Mabar). Permintaan masuk ke kotak masuk temanmu di server, dan baru jadi teman kalau dia menekan **Terima** (ada **Tolak**). Yang menerima langsung tampil di daftarnya, dan yang meminta mendapat perayaan "X menerima pertemananmu!" saat kotak masuk dicek (tiap 60 detik di menu, dan tiap popup Teman dibuka). Permintaan yang menunggu muncul sebagai lencana merah di SOSIAL dan Teman. Syarat: kedua pemain sudah mengisi nama di Profil, karena baru itu profil didaftarkan ke server (inilah sebab "kode tidak ketemu" di simulasi PC: jendela simulasi dulu tanpa nama, sekarang otomatis bernama "Penebang 1", "Penebang 2"). Setiap membuka popup Teman, nama, karakter (foto 3D bulat), dan semboyan tiap teman diambil lagi dari server, jadi selalu sama dengan profil mereka. Yang sudah ada di daftar teman tidak perlu konfirmasi apa pun (tombol "Minta konfirmasi" dihapus di v5.6.0). Tombol "+ Teman" di hasil Mabar juga mengirim permintaan, bukan menambah sepihak. Server: aksi baru `request`, `inbox`, `answer`, `lookup` di `gas/Code.gs`.
- **Mabar**: maksimal 4 orang di Wi-Fi atau hotspot yang sama. **Cari room di Wi-Fi ini** (v4.1.0) menampilkan radar beranimasi (gelombang, sapuan, titik hijau tiap room) dan tombol "Gabung ke room X" untuk tiap room yang ketemu. **Info masuk dan keluar**: tiap pemain masuk, keluar, atau kembali muncul sebagai perayaan atau pesan di semua HP. Pemain yang keluar bisa masuk lagi selama host dan minimal satu pemain masih di room. Sejak v5.2.0, bila host Wi-Fi keluar, host pindah ke pemain lain (lihat 4.14); pada mabar online (sejak v5.27.0) host baru juga dipilih, lihat 4.46. **Penonton**: masuk saat lomba sedang berjalan menampilkan pilihan "Jadi penonton" atau "Ikut ronde berikutnya". Penonton memakai dunia yang sama (benih sama) tanpa musuh dan tanpa batas waktu, kamera mengikuti satu pemain (tombol Pemain berikutnya untuk ganti), ikon mata biru di daftar room dan di bar bawah, tidak dihitung di peringkat, dan otomatis kembali ke lobi saat lomba selesai. **Musuh sama** (v4.5.0): host memegang musuh dan bos, lihat bagian 4.6. Semua main peta yang sama (benih acak sama). Pohon dan batu tetap milik masing-masing pemain.
- **Undang teman**: membuka lembar Bagikan Android (WhatsApp, Telegram, medsos lain) berisi tautan unduh dan kode teman. Tombolnya ada di popup Teman. Bila gagal, teks disalin ke papan klip, WhatsApp web dibuka, dan muncul pesan galatnya. Tombol Bagikan APK mengirim berkasnya; bila gagal, yang dibagikan tautan unduhnya. Aduan bergambar mencoba WhatsApp, WhatsApp Business, lalu semua aplikasi.
- **Link undangan Mabar (v5.23.0)**: satu format `?t=online&k=<6 angka>&m=<tebang|bos|api>&v=<versi>` atau `?t=lan&ip=<IPv4>&p=<port>&m=...&v=...`, dibuat dan diperiksa di `link.gd`; isi yang tidak sah ditolak. Game menerima `rimbatycoon://join` (bekerja sekarang) dan `https://rynnn10.github.io/rimba-tycoon-rilis/join` (online sejak v5.24.0). Room Wi-Fi hanya bisa dimasuki dari Wi-Fi atau hotspot yang sama.
- **Halaman web**: `join/index.html` di GitHub Pages repo rilis; `assetlinks.json` di repo `rynnn10.github.io` (bersama aplikasi lain, jangan ditimpa). `WEB_LIVE` di `link.gd` bernilai true.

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
panduan.gd   popup Cara main bergambar dan Info Game
lapor.gd     sebab aplikasi tertutup sendiri
barang.gd    bentuk 3D item dan koin
mabar.gd     lomba dan co-op: daftar kursi dipegang host
net.gd       jaringan LAN (ENet)
fire.gd      sambungan online Firebase (aktif bila server.txt ikut dibangun)
link.gd      tautan undangan Mabar: bangun, baca, periksa
../web/      halaman undangan dan entri assetlinks
alat/uji_popup.gd  periksa semua popup di lima ukuran layar
sfx.gd       suara dan simpanan pengaturan
update.gd    update otomatis, bagikan APK, pengaduan
gas/Code.gs  server profil (Google Apps Script)
tests.gd     tes aturan (memanggil alat/uji_ui.tscn untuk tes layar)
baru.json    daftar fitur versi ini: dibaca Info Game, Cara main, video, dan rilis.py
alat/video.py rekam video fitur dari baru.json; rilis.py menolak bila belum lengkap
rilis.py     bangun APK dan terbitkan (juga mengisi "Terakhir diubah" panduan ini)
pengingat.gd pasang dan batalkan notifikasi lokal, cek diblokir, buka Pengaturan HP
alat/uji_hp.py  tangkapan layar dan galat HP lewat debug nirkabel (berbatas waktu)
alat/android/Pengingat.java  penerima alarm Android yang menampilkan notifikasi
alat/siapkan_android.py      siapkan cetakan Gradle dan sisipkan Pengingat (aman diulang)
```

### Alur satu frame
`main.gd` membaca kontrol, lalu `game.apply({"t": "tick", ...})`. Hasilnya daftar **kejadian** (`fall`, `kill`, `hurt`, `boss`, `over`, dan lain-lain).
`main.gd` mengubah kejadian menjadi suara dan efek, lalu `world.sync(s)` menyamakan tampilan 3D dengan keadaan.
Karena aturan tidak bergantung pada tampilan, aturan bisa dites tanpa layar.

Mode dalam `game.gd`: `babak`, `bertahan`, `buru`, `jelajah`, `tualang`, `ekspedisi` (zona panjang, v4.0.0), `gua` (Gua Rahasia), `raya` (World Boss), `desa` (Desa Rimba), `latih` (coba karakter), `ajar` (tutorial), `rantai` (Rantai Bos), `api` (Jaga Api Unggun), `kilat` (Tantangan Kilat). Co-op adalah `buru` dengan `s.coop` = jumlah pemain. Latihan bos (v5.15.0) bukan mode baru: `latih` dengan `profile.spar`.
Co-op tidak punya "server permainan": tiap HP melaporkan total kerusakannya ke bos lewat data kursi yang dikirim berkala, lalu nyawa bos = maksimum dikurangi jumlah semua.

### Alur data
| Data | Disimpan di | Isi |
|---|---|---|
| Profil dan pengaturan | `user://config.cfg` | koin, gudang, upgrade, karakter, Markas, pet, misi, koleksi, tambang yang diingat |
| Permainan terputus | `user://lanjut_<mode>.save` | seluruh `s`, posisi, kamera |
| Cadangan dan profil publik | Google Sheet lewat Apps Script | hanya bila nama diisi |
| Mabar | tidak disimpan | posisi, skor, nyawa, kerusakan bos |

### Simpanan
`user://config.cfg` di HP: pengaturan, babak terbuka, bintang, dan profil. Menghapus data aplikasi menghapus progres di HP. Pemain yang sudah mengisi nama bisa memulihkannya dari cadangan server dengan kode pemulihan (lihat bagian Sosial).

### Memori di HP
Godot 4.7.2 punya bug di Android: renderer Compatibility dengan 3D MSAA bocor memori tiap frame ([godot#126228](https://github.com/godotengine/godot/issues/126228)), sehingga RAM bisa tembus 3 GB lalu aplikasi ditutup. MSAA dimatikan di HP (`project.godot`, `msaa_3d.mobile=0`). Nyalakan lagi hanya sesudah pindah ke Godot yang sudah memperbaikinya.

### Lokasi
Game meminta izin, lalu memakai titik terakhir yang diketahui HP bila umurnya di bawah 1 jam. Kalau tidak ada, HP diminta mencari titik baru dan game memeriksanya tiap detik sampai 20 detik. Nama daerah diambil dari Geocoder Android (perlu internet). Bila gagal, pesan menyebut langkah yang gagal.

### Aplikasi tertutup sendiri (tanpa kabel USB)
Android 11 ke atas mencatat sebab aplikasi berhenti (memori habis, galat mesin, macet, dan lain-lain). Saat game dibuka lagi, catatan itu dibaca bersama layar terakhir, pemakaian memori, model HP, dan baris galat dari log. Bila pemain sudah mengisi nama, laporan dikirim ke lembar **Laporan**. Laporan juga ikut pada pengaduan WhatsApp. Android 10 ke bawah tidak mendukung.

### Server profil
Game memanggil Apps Script dengan sepuluh perintah:
- `crash`: laporan aplikasi tertutup sendiri (lembar Laporan).
- `backup` / `restore`: simpan dan ambil cadangan progres (lembar Cadangan). Lembar Riwayat mencatat tiap perubahan profil.
- `top`: papan peringkat; yang dikembalikan nama, provinsi, angka, ikon karakter, dan bintang Penguasaan (v5.26.0). Angka yang tidak masuk akal tidak ditampilkan.
- `save`: kirim profil. Hanya setelah pemain mengisi nama. Pemilik dibuktikan dengan kunci rahasia di HP.
- `find`: cari kode teman; yang dikembalikan hanya nama dan semboyan.
- `request` / `inbox` / `answer`: kirim permintaan pertemanan, ambil kotak masuk, terima atau tolak.
- `lookup`: ambil profil terbaru teman.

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

**Mode LIVE (4.47):** aturan LIVE masuk lewat satu aksi `apply({"t": "live", "fx", "user", "dur", "at"})` di `game.gd` (tolak bila `s.live` mati, mode bukan Bertahan/Jaga Api/Perburuan Bos, Mabar, atau efek tak dikenal). `main.gd` memutuskan `live_run` saat `start()`, menukar `profile` dengan salinan, dan mengembalikan profil asli di `show_menu()`. `live.gd` (WebSocket) memeriksa pesan, menolak ID ganda, mengantre, dan membatasi 2 efek per detik.

## 7. Keterbatasan saat ini

- Belum diuji menyeluruh di berbagai HP (sentuh, kelancaran, rotasi). Yang sudah: Infinix Note 30 Pro (Android 14): pasang, buka, izin notifikasi, notifikasi saat game dimatikan dari latar belakang. Belum: sesudah HP dinyalakan ulang, izin ditolak, tombol Buka Pengaturan Notifikasi HP, Uji Performa, hemat baterai, dan HP lain.
- Diukur di PC (bukan HP) untuk v5.21.0, grafis Normal, draw call (sebelum v5.21.0 -> sesudah): menu 907 -> sekitar 400; Mau main apa 1146 -> 596; Markas 1032 -> 534; Babak 724 -> 316; Bertahan 20 musuh 1096 -> sekitar 590 sampai 660 (acak menurut jenis musuh); World Boss 469 -> 189; Desa 650 -> 239; Jaga Api Unggun 20 musuh 1104 -> 622. Hemat: menu 470 -> 320, Bertahan 20 musuh 887 -> 520. Angka FPS di PC berubah-ubah antarpengukuran, jadi belum membuktikan FPS di HP.
- Yang dilakukan: satu peta bayangan di grafis Normal (Tinggi saat itu tetap empat irisan; sejak v5.38.1 dua), diorama Markas dan Desa digabung jadi sedikit mesh, bentuk HUD (peta kecil, tombol bulat, joystick, pita) digambar dari satu gambar kecil, dan papan nyawa musuh baru muncul sesudah ia terluka (elit selalu).
- Level, skill, fase bos, Bengkel, dan Gua Rahasia (v4.6.0 sampai v5.0.0) baru diuji di PC; angkanya belum diseimbangkan oleh pemain.
- Perbaikan memori belum dibuktikan di HP asli. Di PC memori tetap datar dengan 30 musuh.
- Mabar dan musuh bersama diuji dengan dua salinan game di satu PC, belum di dua HP sungguhan.
- Diukur di PC untuk v5.23.0 (grafis Normal, draw call): menu 399, Mau main apa 597, Markas 535, Babak 295, Bertahan 20 musuh 586, World Boss 189, Desa 239, Jaga Api 20 musuh 639. Ganti mode 60 kali: jumlah node tetap 750 sejak putaran ke-12 sampai ke-60, node yatim 0.
- Diukur di PC untuk v5.25.0: draw call sama dengan v5.24.0 (menu 399, Mau main apa 597, Markas 535, Babak sekitar 315, Bertahan 20 musuh sekitar 600, Jaga Api 20 musuh sekitar 640), node yatim 0. Ganti mode 24 kali dengan efek ramai: node tetap 595, di antaranya 30 node efek daur ulang. Jadi selisih node dari 487 (v5.0.1) bukan hanya daur ulang efek; sebagian besar adalah isi yang ditambah sejak itu, dan jumlahnya tidak terus naik. FPS PC sesi ini tidak dipakai karena laptop sedang sibuk.
- Undangan lewat tautan diuji di HP (buka dari mati dan dari latar belakang); gabung room sungguhan antar dua HP belum diuji.
- Mode LIVE (build uji, 4.47): belum diuji dengan TikTok LIVE sungguhan dan belum di HP; efek, batas beban, dan profil aman diuji di PC lewat tes otomatis dan server tiruan. Library `tiktok-live-connector` tidak resmi: nama event atau field bisa berubah antar versi dan TikTok bisa memblokir penyambungan.
- Mabar online: pindah host baru berjalan sejak v5.27.0 dan belum pernah diuji antar dua HP lewat internet sungguhan. Host lama yang sebenarnya hidup tetapi sempat putus lebih dari 45 detik bisa membuat dua host; yang dipakai teman adalah yang menulis room terakhir.
- Keseimbangan angka (harga, tantangan, pasif, pet, jurus bos) belum diuji oleh pemain.
- Model boneka salju, kaktus, golem, Golem Akar, serta pakaian Pawana dan Togar dirakit dari bentuk dasar dan belum semirip gambar rancangan.
- Model bos per tema dipakai ulang dari musuh biasa, dibedakan ukuran, hiasan (tanduk, mahkota, batu melayang), dan senjata.
- Mabar online diuji dengan dua salinan game di satu PC, belum di dua HP lewat jaringan seluler.
- Pencarian lokasi dan laporan tertutup sendiri diperbaiki (v4.4.0 dan v4.4.1) tetapi belum dibuktikan di HP asli.
- Progres tersimpan di HP; cadangan server hanya untuk pemain yang sudah mengisi nama.

## 8. Rencana pengembangan

Sudah selesai: simpanan aman, level dan skill, bos bertahap, Bengkel, Gua Rahasia (v4.5.1 sampai v5.0.0).

| Versi | Isi |
|---|---|
| 5.0.1 | Kartu profil rapi dan audit memori (selesai) |
| 5.1.0 | Grafis Otomatis/Hemat/Normal/Tinggi, FPS 30/60, simpanan tahan update, aman dari poni (selesai) |
| 5.2.0 | Pindah host dan sambung ulang di Wi-Fi (selesai) |
| 5.3.0 | Kebun dan pekerja di Markas, siang-malam bergulir (selesai) |
| 5.4.0 | Desa yang bisa dijelajahi (selesai) |
| 5.5.0 | World Boss mingguan (selesai) |
| 5.6.0 | Mabar online, info tiap mode, pengaturan di jeda, video fitur, laporan keseimbangan (selesai) |
| 5.7.0 | World Boss: titik lemah, statistik, rekor waktu, musik (selesai) |
| 5.8.0 | Misi mingguan, gelar dan kosmetik, hiasan Markas, pilihan mode (selesai) |
| 5.9.0 | Room hangus otomatis, efek suara baru, siap/kick/chat di lobi, Login 7 hari, preset, berkah Gua (selesai) |
| 5.10.0 | Tampilan Login, profil teman, senjata musuh, Markas, Desa (selesai) |
| 5.11.0 | Ringkasan kekuatan, pin mode favorit, rekor di kartu mode (selesai) |
| 5.12.0 | Animasi popup, Markas lega, Info Game, musuh bergerak di Cara main, jam, Suara & Tampilan (selesai) |
| 5.13.0 | Teks MUSUH/GRAFIS kapital, pencarian Info Game, kartu mode lebih terbaca, lencana jaringan, Data uji ringkas (selesai) |
| 5.14.0 | Tata letak info FPS, Langkah Berikutnya, saklar terang, saring/urut/banding, persiapan bos, Catatan Rimba, Salin Undangan (selesai) |
| 5.15.0 | Latihan bos di Desa Rimba (selesai) |
| 5.16.0 | Notifikasi Pos penuh dan Kebun siap (selesai) |
| 5.16.1 | Saklar notifikasi di grup PENGINGAT, ms per frame, jam tidak menimpa profil (selesai) |
| 5.17.0 | Pintas Pengaturan HP, ms polos, pita Babak ringkas, lipatan mode, konfirmasi keluar, Uji Performa (selesai) |
| 5.19.0 | Lobi Mabar, teks FPS, dan musuh gepeng diperbaiki; bar Demam, Api Unggun dan Rantai Bos diperdalam, progres gelar, preset HUD (selesai) |
| 5.20.1 | Latar popup penuh, tombol Tempa menulis bahan kurang (selesai) |
| 5.20.0 | Tingkat World Boss dan Tempa Senjata +1 sampai +5 (selesai) |
| 5.18.1 | Demam Rimba menaikkan tebang, kartu statistik World Boss (selesai) |
| 5.18.0 | Atur HUD & tombol, Rantai Bos, Jaga Api Unggun, Tantangan Kilat, Demam Rimba, tong dan musuh elit (selesai) |
| 5.21.0 | Sapuan Berat, Tameng Rimba, Dukun Kabut, Asah Jurus, Penguasaan, Peringkat Gaya, Peti Terkutuk, Pohon Kuno, halaman utama bersih, draw call dipangkas (selesai) |
| 5.22.0 | Jaga Api bersama (Wi-Fi), reaksi unsur MELEDAK!/PECAH!, bonus bintang 5 (selesai) |
| 5.23.0 | Link undangan Mabar, Tempel & Gabung, reaksi UAP!, peti suplai dan kabar teman di Jaga Api bersama, layar hasil baru, misi baru, daur ulang efek (selesai) |
| 5.24.0 | Jaga Api online, MELEDAK! menurut level, Babak 5 / peta 4 / World Boss dilunakkan, papan rekor Rantai Bos dan Jaga Api, tautan undangan https aktif (selesai) |
| 5.25.0 | Semua popup muat di layar, layar hasil dua kolom, sebab kalah, MVP Tim, papan rekor dirapikan, paket online lebih pendek (selesai) |
| 5.26.0 | Potret dan bintang di papan rekor, saringan angka di server (selesai) |
| 5.27.0 | Pindah host online, Misi bersama Ekspedisi dan Gua, ukuran ekonomi (selesai; model musuh baru belum) |
| 5.28.0 | Mode LIVE TikTok: saklar BIASA/LIVE, efek penonton, server perantara (build uji, belum dirilis) |

Belum dijadwalkan: penyeimbangan karakter dan senjata (perlu data dari main sungguhan), matchmaking, server pemegang aturan.

### Server mabar online

Alamat Firebase Realtime Database ada di `godot/server.txt` (tidak ikut git, ikut di APK). Aturan database yang dipakai: `rooms/<6 angka>` berisi `host`, `ver`, `state`, `acts`. Database ini dipakai juga oleh game lain, jadi room Rimba ditandai `ver = 7301`.

## 9. Pertanyaan untuk didiskusikan

- Mode mana yang jadi andalan? Babak, Perburuan Bos, atau Cari Sumber Daya?
- Apakah jumlah mode terlalu banyak untuk pemain baru?
- Berapa lama idealnya satu sesi main?
- Perlukah ada pemasukan (iklan atau pembelian), dan bagaimana agar tidak mengganggu?
- Siapa sasaran pemain (anak, remaja, umum)? Ini menentukan data apa yang boleh dikumpulkan.

## 10. Aset dan lisensi

Aset 3D, suara, dan huruf memakai lisensi bebas (CC0 dan OFL). Daftar lengkap ada di `godot/assets/CREDITS.md`.

Koin di arena (v3.14.1) memakai gambar HD buatan sendiri (`assets/items/koin_hd.png`, 512 px, bintang timbul dan manik-manik tepi) pada dua muka koin, dengan tepi emas berkilap, menggantikan model koin lama. 
