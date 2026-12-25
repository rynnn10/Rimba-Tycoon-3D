# Server LIVE Rimba Tycoon

Jembatan kecil di laptop: **TikTok LIVE -> server ini -> game di HP**. Gift, like, follow, dan komentar penonton jadi efek di ronde Mode LIVE (Bertahan, Jaga Api Unggun, Perburuan Bos). Mode Biasa tidak memakai server ini sama sekali.

Server ini **tidak ikut APK**. Dijalankan di laptop yang satu Wi-Fi dengan HP (atau lewat Tailscale).

## Yang dibutuhkan
- Node.js 22.6 atau lebih baru (`node -v`).
- Sekali saja, di folder ini: `npm install`.

## Coba dulu tanpa TikTok (disarankan)
1. `npm run dev` (sumber tiruan, tidak membuka koneksi ke TikTok).
2. Layar menampilkan **KODE PAIRING** (6 angka, berubah tiap server dimulai) dan alamat port.
3. Cari IP laptop: `ipconfig`, baris "IPv4 Address" (misalnya `192.168.1.5`).
4. Di game (HP dan laptop harus satu Wi-Fi): menu utama, ketuk **LIVE**, isi
   - Alamat server: `ws://192.168.1.5:8080`
   - Kode pairing: angka dari layar server
   - Username TikTok: bebas untuk uji
   lalu **Hubungkan**. Status di atas tombol MAIN jadi "Terhubung".
5. Di laptop buka `http://localhost:8080/simulator` dan tekan tombol gift, streak, banjir, like, komentar. Mulai ronde **Bertahan** di game untuk melihat efeknya.

Windows bisa menanyakan izin firewall saat pertama kali: izinkan jaringan pribadi.

## Dengan TikTok LIVE sungguhan
1. Salin `.env.example` menjadi `.env`, isi `TIKTOK_USERNAME` (akun yang sedang siaran, tanpa @).
2. `npm start`.
3. Sambungkan game seperti di atas. Server menyambung ke siaran yang sedang berlangsung dan mengulang sendiri bila putus.

Catatan jujur: library TikTok yang dipakai (`tiktok-live-connector`) **tidak resmi**. TikTok bisa mengubah protokolnya, dan penyambungan memakai layanan penanda tangan pihak ketiga (Euler Stream) dengan batas gratis; `EULER_API_KEY` opsional untuk batas lebih tinggi. Bagian TikTok ini belum pernah diuji dengan siaran sungguhan. Jangan pernah memasukkan password, cookie, atau session TikTok ke mana pun.

## Mengatur efek
Semua aturan ada di `config/efek.json` dan **dimuat ulang otomatis** (tanpa menghentikan server, tanpa build APK ulang):
- `tiers`: rentang total koin gift (nilai koin x jumlah) -> efek.
- `gifts`: aturan khusus per `giftId` (mengalahkan rentang). Contoh: `"5655": { "effect": "musuh_elit" }`.
- `like`, `follow`, `comments` (kata, jeda per user dan jeda global dalam milidetik).
- Efek yang dikenal game: `jurus_10`, `nyawa`, `senjata_emas`, `bom_perisai`, `demam_rimba`, `musuh_elit`, `magnet`, `perisai`, `kera_penjarah`, `jam_beku`. Nama lain ditolak. File yang salah ditolak dan aturan lama tetap dipakai (lihat pesan di layar server).

## Keamanan
- Kode pairing acak tiap server mulai; 5 kali salah dari satu alamat memblokirnya 60 detik.
- `ws://` hanya untuk jaringan sendiri (localhost, LAN, Tailscale). Untuk internet wajib `wss://`: isi `PUBLIC=1`, `CERT`, `KEY` di `.env` (server menolak mulai bila TLS tidak ada), atau letakkan di belakang proxy TLS.
- `/simulator` hanya hidup dengan `npm run dev` dan hanya bisa dibuka dari komputer yang sama.
- `.env` tidak masuk git. Nama penonton dibersihkan (maks 20 huruf, kata kasar disamarkan) dan tidak disimpan di game.

## Uji
`npm test` (24 tes: aturan, streak, ID ganda, jeda komentar, pairing, sambung ulang, muat ulang config) dan `npm run check` (pemeriksaan tipe TypeScript).

## Masalah umum
- **Status "Putus" terus**: alamat salah, HP dan laptop beda jaringan, atau firewall. Coba `http://IP-LAPTOP:8080/health` dari browser HP.
- **"kode pairing salah"**: kode berubah tiap server dimulai; lihat layar server.
- **Tidak ada efek**: efek hanya jalan di ronde LIVE yang sedang bermain (bukan di menu atau saat Jeda).
