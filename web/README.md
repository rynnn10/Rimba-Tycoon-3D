# Halaman undangan Mabar (SUDAH online sejak v5.24.0)

- `join/index.html` -> repo `rynnn10/rimba-tycoon-rilis`, folder `join/`, GitHub Pages dari branch utama. Alamat: `https://rynnn10.github.io/rimba-tycoon-rilis/join/`.
- `.well-known/assetlinks.json` -> entri Rimba ditambahkan ke berkas yang sama di repo `rynnn10/rynnn10.github.io` (situs portofolio; berkas itu juga berisi aplikasi lain, jangan ditimpa).
- Sidik jari milik keystore rilis. Cek ulang: `apksigner verify --print-certs godot/rilis/RimbaTycoon.apk`.
- `WEB_LIVE` di `godot/link.gd` = `true`: pesan undangan berisi tautan `https://`. Bila halaman dicabut, kembalikan ke `false`.
