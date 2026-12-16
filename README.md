<div align="center">
  <img src="DATA GAME/assets/logo.png" alt="Rimba Tycoon 3D logo" width="220" />

  # Rimba Tycoon 3D

  Game arcade tebang pohon untuk Android, dibuat dengan Godot.
</div>

**Unduh:** https://github.com/rynnn10/rimba-tycoon-rilis/releases/latest/download/RimbaTycoon.apk

## Cara main

**Babak** 60 detik: capai target pohon untuk membuka babak berikutnya; skor menentukan bintang.
**Bertahan**: tanpa batas waktu, gelombang makin ramai, bos tiap 60 detik.

- **Perburuan Bos** 12 peta, **Cari Sumber Daya** dengan toko keliling, 15 karakter. Penjelasan lengkap: [PANDUAN-GAME.md](PANDUAN-GAME.md).
- **Mabar** lewat Wi-Fi/hotspot (lomba skor, maksimal 4 orang), **profil** dan **daftar teman**.
- **Petualangan**: 9 peta saling tersambung lewat portal, dengan 5 jenis teka-teki.
- **10 senjata** dan 10 karakter, dengan preview bergerak.
- **7 dunia** berganti tiap 3 babak: Hutan, Kuburan, Bajak Laut, Pasar, Salju, Gurun, Gua. Siang/malam mengikuti jam HP.
- **Musuh**: kerangka, pencuri, pendekar, lebah, zombie, hantu (berpindah), vampir (menyedot nyawa), penyihir (menembak), bos. Tanda ! berarti mau menyerang.
- **Sumber daya**: kayu, emas, batu bara (butuh pickaxe), koin, peti harta.
- **Toko**: jual hasil, upgrade kapak, pickaxe, nyawa, sepatu, jurus.
- **Karakter**: 10 tokoh (2 dari versi klasik), masing-masing punya keunggulan.
- **Misi**, bonus harian, papan rekor, hidup lagi.
- **Power-up**: Kapak Emas, Sepatu Kilat, +10 detik, +1 nyawa, Magnet, Perisai, Beku, Bom, Koin x2.
- **Combo** sampai x5 dan **JURUS** putaran kapak.
- HP: joystick kiri, geser kanan untuk memutar kamera. PC: WASD, E serang, Q jurus, Spasi lompat.

## Fitur aplikasi

Update otomatis dari dalam game, bagikan APK, pengaduan lewat WhatsApp, riwayat versi sebelum dan sesudah.

## Pengembangan

Butuh Godot 4.7.2 (+ export template Android), JDK 17, Android SDK, Python 3, GitHub CLI.

```
cd godot
godot --path .                                   # jalankan di PC
godot --headless --path . --script tests.gd      # tes aturan, harus GAGAL: 0
python rilis.py sama "x" --tanpa-unggah          # APK di build/rimba.apk
adb install -r build/rimba.apk
```

Rilis (butuh gambar `godot/riwayat/berikut.jpg`; APK terbit di repo `rimba-tycoon-rilis`):

```
python rilis.py patch "Sebelum ... => Sesudah ...; butir lain => hasilnya"
```

`godot/kunci/` berisi kunci tanda tangan dan tidak ikut git. **Cadangkan**: tanpa kunci yang sama, update tidak bisa dipasang.

Versi lama (web Three.js + WebView, v2.3.0) disimpan di `DATA GAME/` dan `android-app/` sebagai arsip.
APK-nya untuk perbandingan: https://github.com/rynnn10/rimba-tycoon-rilis/releases/tag/v2.3.0-klasik

Riwayat versi: [godot/CHANGELOG.md](godot/CHANGELOG.md). Aset dan lisensi: [godot/assets/CREDITS.md](godot/assets/CREDITS.md).
