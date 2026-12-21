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

- **NativeAOT lintas sistem operasi hanya satu arah, dan eksperimental.** `cure publish --cross` membangun
  `linux-x64` (glibc) di host Windows x64 dengan toolchain link zig. Binernya dijalankan di Ubuntu 24.04.
  Simbolnya tidak bisa dipisahkan, jadi ukurannya sekitar 57 MB, bukan sekitar 12,5 MB. Pasangan lain,
  termasuk arm64, musl, dan macOS, tetap ditolak: bangun di OS tujuan.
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
- **AutoImport** hanya punya mode `strict` dan belum terintegrasi dengan editor: nama yang diketik sejak
  `cure build` terakhir tetap bergaris bawah sampai build berikutnya. Ia tidak melihat kode yang ditulis
  source generator, tidak menjangkau tipe bersarang lewat nama pendeknya, dan tidak memakai anggota
  statis milik .NET sendiri. Ia menambah sekitar 1,5–2 detik pada build setelah sumber berubah (diukur pada
  templat API); build tanpa perubahan melewatinya.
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

## Angka async

Windows 11, 8 core, NativeAOT, terbaik dari 2–3 kali jalan. Go versi 1.26.1. Sumbernya ada di repositori
Cure, di `benchmarks/async-vs-go`.

| Beban | Go | .NET 10, default | Proyek Cure |
|---|---|---|---|
| 2000 task yang masing-masing memblokir 50 ms | tidak ada padanannya untuk `time.Sleep` | sekitar 10.000 ms | sekitar 480 ms |
| 2000 task yang masing-masing menunggu delay 50 ms | 55 ms | 54 ms | jalur kode yang sama |
| 8000 task CPU murni 1 ms | tidak diukur | 1.078 ms | 1.034 ms |
| 1 juta task yang yield sekali | 610 ms, 26 MB | 888 ms, 190 MB | tidak diubah Cure |
| 5 juta pesan lewat channel | 277 ms, 9 MB | 605 ms, 12 MB | tidak diubah Cure |
| 100.000 task tidur 1 detik | 1.297 ms, 863 MB | 1.087 ms, 58 MB | tidak diubah Cure |

Yang dilakukan Cure: proyek memakai thread pool .NET dengan batas bawah 256 thread (disetel di
`cure/Cure.Quality.props`, bisa diganti lewat `ThreadPoolMinThreads`), dan `CURE1004` menolak panggilan
yang memblokir di profil production. Yang tidak dilakukannya: membuat task atau channel lebih murah. Di
situ Go masih 1,5–2× lebih cepat.

Di Ubuntu 24.04 (WSL) beban yang memblokir butuh 12.911 ms tanpa batas bawah dan 423–439 ms dengan batas
bawah. Throughput HTTP API templat dibandingkan sebelum dan sesudah perubahan thread pool dalam tiga
pasang pengukuran (64 koneksi, 8 detik): 14.109 → 14.242, 48.597 → 53.229, dan 53.977 → 60.640 request
per detik. Tidak terlihat penurunan; sebaran antar-pengukuran jauh lebih besar daripada selisihnya, jadi
kenaikan juga tidak diklaim. Waktu start dan memory saat diam tidak berubah (632 → 626 ms, 24,9 MB).
Belum diukur: Tokio milik Rust, dan beban lain di Linux.

## Menunggu keputusan

- Nama produk dan namespace `Cure.*`.
- Apakah repo diberi remote supaya CI berjalan.
- Apakah SDK diperbarui untuk menutup `NU1903`.

## Belum diperiksa pihak kedua

Semua bukti di atas adalah uji oleh pembangunnya sendiri. Belum ada pemeriksaan independen.
