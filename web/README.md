# Halaman undangan Mabar (BELUM dipasang)

1. `join/index.html` -> repo `rynnn10/rimba-tycoon-rilis`, folder `join/`, lalu aktifkan GitHub Pages (branch utama, root). Alamatnya menjadi `https://rynnn10.github.io/rimba-tycoon-rilis/join/`.
2. `.well-known/assetlinks.json` HARUS berada di akar domain: `https://rynnn10.github.io/.well-known/assetlinks.json`. Akar domain dilayani repo `rynnn10/rynnn10.github.io` (buat bila belum ada, tambahkan file kosong `.nojekyll` supaya folder `.well-known` ikut terbit).
3. Sidik jari di dalamnya milik keystore rilis. Cek ulang: `apksigner verify --print-certs godot/rilis/RimbaTycoon.apk`.
4. Setelah halaman terbuka di HP: ubah `WEB_LIVE` menjadi `true` di `godot/link.gd`, lalu rilis.

Tanpa langkah 2 halaman tetap bekerja (tombol "Buka di Rimba Tycoon" memakai `intent://`); hanya tautan yang tidak langsung membuka game tanpa singgah di browser.
