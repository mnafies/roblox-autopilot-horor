# Pustaka tampilan

Tiga berkas di `../web/` berasal dari sini, dan sudah jadi. Pengguna plugin tidak perlu memasang apa pun.

| Hasil | Dari | Versi | Lisensi |
| --- | --- | --- | --- |
| `pustaka-3d.js` | `tampil-3d.js` dan three.js (termasuk fflate 0.8.4) | 0.188.0 | MIT |
| `pustaka-tulisan.js` | `tulisan.js`, marked, dan DOMPurify | marked 18.4.5, DOMPurify 3.5.2 | MIT, Apache-2.0 atau MPL-2.0 |
| `huruf.woff2` | Atkinson Hyperlegible Next, huruf Latin | @fontsource-variable 6.0.1 | OFL-1.1 |

Membuat ulang, di folder kosong di luar repo:

```text
npm install --ignore-scripts three@0.188.0 marked@18.4.5 dompurify@3.5.2 esbuild@0.28.2
(salin tampil-3d.js dan tulisan.js ke sana)
npx esbuild tampil-3d.js --bundle --minify --format=esm --legal-comments=inline --target=es2022 --outfile=pustaka-3d.js
npx esbuild tulisan.js --bundle --minify --format=esm --legal-comments=inline --target=es2022 --outfile=pustaka-tulisan.js
```

Setelah diganti, jalankan `python tests/test_dashboard.py` dan `node tests/peramban.cjs`.
