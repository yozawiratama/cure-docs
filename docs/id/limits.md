# Batas dan yang belum terbukti

Halaman ini memisahkan yang sudah dibuktikan dari yang belum. Keadaan per 20 Desember 2026.

Sumber kebenarannya `STATUS.md` di repo Cure. Kalau halaman ini dan STATUS berbeda, STATUS yang benar.

## Sudah terbukti

| Apa | Bukti |
|---|---|
| Build dan tes di Windows dan Linux | 0 peringatan; 114 dari 114 tes lulus di keduanya |
| Alur CLI ujung-ke-ujung di Windows | 40 dari 40 pemeriksaan |
| Alur publish di Linux (WSL) | 26 dari 26 pemeriksaan |
| NativeAOT `linux-x64` di lingkungan tanpa .NET | API 12,60 MB dan worker 4,64 MB: `passed-clean` |
| Fallback eksplisit di lingkungan tanpa .NET | `passed-clean` |
| `cure` terpasang sebagai tool, dipakai di luar repo | seluruh tutorial di situs ini dijalankan begitu, di Windows dan di Linux |
| Skrip feed untuk host non-Windows (`eng/pack.sh`) | dijalankan di Ubuntu 24.04; tool Linux untuk tutorial berasal dari sana |
| Extension VS Code | 18 pemeriksaan di VS Code 1.151 pada Windows dengan profil terisolasi; jawaban dialog disuntikkan skrip |

## Belum terbukti

| Apa | Keadaan |
|---|---|
| **macOS** | Belum didukung di 0.1: tidak ada target `osx-*`. Belum ada yang dijalankan di macOS |
| **`linux-arm64` penuh** | NativeAOT terbangun. Hanya worker dengan `--invariant-globalization` yang jalan di emulator. API belum pernah jalan di arm64 |
| **Distro Linux lain, musl** | Yang dipakai hanya Ubuntu 24.04 (glibc 2.39) di WSL |
| **CI** | Berkas alur kerja tertulis, belum pernah dijalankan. Repo belum punya remote |
| **`win-x64` di mesin tanpa .NET** | Hanya `passed-unclean` |
| **Jalur Docker pada `cure smoke`** | Docker tidak tersedia di mesin uji |
| **Image container** | Dockerfile dihasilkan; image belum pernah dibangun |
| **Extension VS Code di Linux atau macOS** | Baru dijalankan di Windows. Jalur tampilan Indonesia hanya dicakup tes unit |
| **`Ctrl+C` pada `cure dev`** | Penghentian belum terbukti lewat skrip di kedua sistem; harus dicoba dengan tangan |
| **Waktu start** | Belum terukur secara sah |
| **Tutorial di mesin lain** | Direkam di satu mesin Windows 11 x64 dan distro WSL-nya |

## Arti "bersih" pada bukti Linux

Uji dijalankan sebagai pengguna WSL biasa, tanpa `dotnet` di PATH dan tanpa folder .NET sistem. SDK
pembangun ada di distro yang sama, di folder yang hanya terbaca root. Ini pemisahan lewat izin berkas,
bukan mesin terpisah. Mesin yang sungguh terpisah baru ada lewat CI.

## Temuan terbuka

- **Peringatan keamanan `NU1903`.** NuGet melaporkan kerentanan tingkat tinggi pada
  `Microsoft.DotNet.ILCompiler` 10.0.3 yang dibawa SDK 10.0.103. Muncul di setiap publish NativeAOT.
  Menutupnya berarti memperbarui SDK.
- **Tautan bantuan diagnostik** masih `https://example.invalid/...`.
- **`cure diagnostics`** menggolongkan `CA1050` sebagai "correctness"; seharusnya gaya.
- **Publish yang ditolak membiarkan hasil sah sebelumnya di folder publish.** Artefak lama tidak
  ditimpa, tetapi juga tidak ditandai basi. Belum diputuskan apakah ini perilaku yang diinginkan.
- **Publish fallback ditulis ke folder `native-aot`**, folder dari mode yang diminta, padahal isinya
  self-contained. Manifest menyatakan mode yang sebenarnya.
- **`cure doctor` di Linux menyebut WSL** pada petunjuk Docker-nya. WSL hanya ada di Windows.

## Batas rancangan

- **NativeAOT tidak bisa lintas sistem operasi.** Target `linux-*` dibangun di Linux; `win-*` di Windows.
- **Biner native tetap bergantung pada OS tujuan**: libc, dan saat jalan libicu serta OpenSSL.
- **Analyzer berbasis pola.** `CURE1003` dan `CURE2001` heuristik dan tidak mengikuti alur antar-metode.
- **Context JSON yang dihasilkan mengikuti konvensi, bukan endpoint-mu.** Ia mendaftarkan setiap `record`
  di proyek API dan sembilan tipe bawaan, berikut bentuk larik, `List<T>`, dan `IEnumerable<T>`.
  Mengembalikan tipe lain dari endpoint adalah error build `CURE3002`. Aturan itu tidak melihat nilai yang
  dioper sebagai `object` (`Results.Ok(value)`): kasus itu tetap gagal saat jalan, dan ditangkap `cure smoke`.
  Tipe bawaan menambah sekitar 0,4 MB pada biner API NativeAOT (12,12 → 12,51 MB, win-x64, satu mesin).
- **Proyek API membutuhkan CLI `cure` saat build**, karena context JSON ditulis sebelum kompilasi.
  Itu termasuk build di CI dan Docker.
- **Smoke worker membuktikan start, bukan kerja.** Ia lulus begitu semua hosted service menyala.
  Layanan latar yang melempar galat sesaat kemudian tidak tertangkap olehnya.
- **AutoImport** hanya untuk anggota statis, hanya mode `strict`, dan belum terintegrasi dengan editor.
- **Extension VS Code** tidak memberi IntelliSense atau debug.
- **Bahasa.** Pesan terminal berbahasa Inggris atau Indonesia (`CURE_LANG=id`). Manifest, diagnostik
  analyzer dan AutoImport, serta pesan exception pustaka hanya berbahasa Inggris.

## Angka kinerja

Satu mesin, 64 koneksi, 10 detik, median dari 3 kali. Variasi antar-jalankan 19–34%, jadi selisih kecil
tidak berarti apa-apa.

| | Permintaan/detik | p99 | Memori | Ukuran deploy |
|---|---|---|---|---|
| Rust | 39.449 | 4,13 ms | 9,4 MB | 0,95 MB |
| **Cure, NativeAOT** | 28.794 | 7,55 ms | 28,4 MB | 12,5 MB |
| .NET, JIT | 25.939 | 4,55 ms | 57,2 MB | 105,5 MB |
| .NET, NativeAOT polos | 23.919 | 6,68 ms | 29,1 MB | tidak diukur |
| Go | 19.362 | 13,34 ms | 20,7 MB | 5,81 MB |

Yang bisa dikatakan: Cure tidak menambah beban di atas .NET NativeAOT polos, dan memakai sekitar
separuh memori .NET JIT. Yang tidak bisa dikatakan: setara Rust. Rust unggul di ketiga ukuran.

Pustaka Cure punya harganya sendiri: `TaskScope` 2–3× lebih lambat dan sekitar 5× alokasi dibanding
`Task.WhenAll`; `MemoryBuffer` sekitar 2,2× lebih lambat dari `ArrayPool` langsung.

## Menunggu keputusan

- Nama produk dan namespace `Cure.*`.
- Apakah repo diberi remote supaya CI berjalan.
- Apakah SDK diperbarui untuk menutup `NU1903`.

## Belum diperiksa pihak kedua

Semua bukti di atas adalah uji oleh pembangunnya sendiri. Belum ada pemeriksaan independen.
