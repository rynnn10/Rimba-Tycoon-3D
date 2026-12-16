<div align="center">
  <img src="DATA GAME/assets/logo.png" alt="Rimba Tycoon 3D logo" width="220" />

  # Rimba Tycoon 3D

  Game arcade tebang pohon untuk Android, dibuat dengan Godot.
</div>

**Unduh:** https://github.com/rynnn10/rimba-tycoon-rilis/releases/latest/download/RimbaTycoon.apk

## Cara main

Babak 60 detik. Capai target pohon untuk membuka babak berikutnya; skor menentukan bintang.

- **Combo**: terus tebang tanpa jeda lebih dari 2 detik, pengali naik sampai x5.
- **Power-up**: Kapak Emas, Sepatu Kilat, +10 detik.
- **Pohon berbintang**: skor x3.
- **Pasukan kerangka** menyerang: tanda ! berarti mau memukul, menjauh atau lompati. Nyawa 5; babak kelipatan 3 ada **bos**.
- **JURUS**: terisi dari pohon dan musuh yang kalah, putaran kapak menyapu sekitar.
- Mulai babak 3 ada batang menggelinding: lompati, atau waktu berkurang 5 detik.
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

Riwayat versi: [godot/CHANGELOG.md](godot/CHANGELOG.md). Aset dan lisensi: [godot/assets/CREDITS.md](godot/assets/CREDITS.md).
