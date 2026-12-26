# Batas dan yang belum terbukti

Halaman ini memisahkan yang sudah dibuktikan dari yang belum. Keadaan per 23 Desember 2026.

## Sudah terbukti

| Apa | Bukti |
|---|---|
| Build dan tes di Windows dan Linux | 0 peringatan; 422 dari 422 tes lulus di keduanya |
| Alur CLI ujung-ke-ujung di Windows | 78 dari 78 pemeriksaan, ditambah 20 untuk `cure generate` dan 57 untuk `cure upgrade` |
| Alur publish di Linux (WSL) | 31 dari 31 pemeriksaan |
| Proyek baru, front end, `cure dev`, `cure generate`, dan `cure upgrade` di Linux (WSL) | 54 dari 54 pemeriksaan, dengan tool yang dipasang dari paketnya |
| NativeAOT `linux-x64` di lingkungan tanpa .NET | API 12,60 MB dan worker 4,64 MB: `passed-clean` |
| Fallback eksplisit di lingkungan tanpa .NET | `passed-clean` |
| `cure` terpasang sebagai tool, dipakai di luar repo | seluruh tutorial di situs ini dijalankan begitu, di Windows dan di Linux |
| Skrip feed untuk host non-Windows (`eng/pack.sh`) | dijalankan di Ubuntu 24.04; tool Linux untuk tutorial berasal dari sana |
| Extension VS Code | 42 pemeriksaan di VS Code pada Windows dengan profil terisolasi, 24 di antaranya bersama extension C#; jawaban dialog disuntikkan skrip |

## Belum terbukti

| Apa | Keadaan |
|---|---|
| **macOS** | Belum didukung di 0.1: tidak ada target `osx-*`. Belum ada yang dijalankan di macOS |
| **`linux-arm64` penuh** | NativeAOT terbangun. Hanya worker dengan `--invariant-globalization` yang jalan di emulator. API belum pernah jalan di arm64 |
| **Distro Linux lain, musl** | Yang dipakai hanya Ubuntu 24.04 (glibc 2.39) di WSL |
| **CI** | Tidak ada. Tesnya dijalankan dengan tangan |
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
bukan mesin terpisah. Mesin yang sungguh terpisah belum pernah dipakai.

## Temuan terbuka

- **Diagnostik tidak membawa tautan bantuan.** Situs ini belum punya alamat publik, jadi belum ada yang bisa
  ditautkan. Penjelasannya ada di [Diagnostik](/id/reference/diagnostics).
- **`cure diagnostics`** menggolongkan `CA1050` sebagai "correctness"; seharusnya gaya.
- **Publish yang ditolak membiarkan hasil sah sebelumnya di folder publish.** Artefak lama tidak
  ditimpa, tetapi juga tidak ditandai basi. Belum diputuskan apakah ini perilaku yang diinginkan.
- **Publish fallback ditulis ke folder `native-aot`**, folder dari mode yang diminta, padahal isinya
  self-contained. Manifest menyatakan mode yang sebenarnya.
- **`cure doctor` di Linux menyebut WSL** pada petunjuk Docker-nya. WSL hanya ada di Windows.

## Batas rancangan

- **NativeAOT lintas sistem operasi hanya satu arah, dan eksperimental.** `cure publish --cross` membangun
  `linux-x64` (glibc) di host Windows x64 dengan toolchain link zig. Binernya dijalankan di Ubuntu 24.04.
  Simbolnya tidak bisa dipisahkan, jadi ukurannya sekitar 57 MB, bukan sekitar 12,3 MB (diukur sebelum `size` jadi bawaan). Pasangan lain,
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
- **AutoImport** hanya punya mode `strict`. Di VS Code nama baru dikenal sebentar sesudah kamu menyimpan; di
  editor lain ia tetap bergaris bawah sampai `cure build` berikutnya. Ia tidak melihat kode yang ditulis
  source generator, tidak menjangkau tipe bersarang lewat nama pendeknya, dan tidak memakai anggota
  statis milik .NET sendiri. Ia menambah sekitar 1,5–2 detik pada build setelah sumber berubah (diukur pada
  templat API); build tanpa perubahan melewatinya.
- **Extension VS Code** membutuhkan extension C# untuk IntelliSense dan debug. Peta arsitektur menunjukkan yang
  tertulis di kode, bukan yang didaftarkan sebuah paket saat program jalan.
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

Pengukuran ini memakai `--opt balanced`. Dengan `size`, yang kini jadi bawaan, program yang sama 10,7 MB.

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

## Front end dan data langsung

Ditambahkan 23 Desember 2026. Satu mesin: Windows 11 x64, Node.js 24.14, npm 11.9.

Sudah terbukti:

| Apa | Bukti |
|---|---|
| Front end Svelte, klien bertipe, dan publikasi di dalam satu program NativeAOT `win-x64` | 13,60 MB; 15 probe terhadap biner yang berjalan: halaman, aset ber-hash, rute sisi klien, API, WebSocket ke dua pelanggan |
| Biner menolak yang harus ditolak | halaman dari origin lain tidak bisa berlangganan; `/..%2f..%2fappsettings.json` dijawab 404; yang tidak ada di bawah `/api` dijawab 404, bukan halaman |
| Record C# yang berubah menggagalkan build front end | `CWB9003` pada uji ujung-ke-ujung |
| Tanpa npm, build Release berhenti | `CWB9001` pada uji ujung-ke-ujung |
| Templat React terbangun dan lolos pemeriksaan tipenya | uji ujung-ke-ujung |
| Proyek tanpa `web/` tidak terpengaruh | biner API biasa 13.178.880 byte sebelum dan sesudah, sama persis |

Belum terbukti:

| Apa | Keadaan |
|---|---|
| **`cure publish --cross`** | Belum dijalankan dengan front end. Build di Linux sendiri sudah dijalankan pada 23 Desember 2026, di WSL |
| **Mesin tanpa .NET** | Program hanya dijalankan di mesin pembangun |
| **Angular, Vue, framework lain** | Belum dicoba. Hanya templat Svelte dan React yang dibangun |
| **Publikasi di balik reverse proxy, atau dengan lebih dari satu proses server** | Belum dicoba. Tiap proses hanya menjangkau pelanggannya sendiri |
| **Menyambung lagi setelah server mulai ulang, di browser sungguhan** | Kode kliennya melakukannya; belum diuji oleh tes |
| **Masuk (sign-in) untuk publikasi** | `Endpoint.RequireAuthorization()` terkompilasi; belum dicoba dengan skema sungguhan |
| **`web/node_modules` dan rantai pasok** | `npm install` membawa 44 paket untuk Svelte. Itu alat build dan tidak ada di dalam program, tetapi berjalan di mesin pembangun. Belum diaudit |

Biaya yang terukur:

| Apa | Angka |
|---|---|
| Ukuran program dengan front end dan publikasi | 12,57 MB → 13,60 MB (+1,03 MB; halamannya sendiri 46 KB) |
| Build tanpa perubahan | 7,3 dtk → 8,2 dtk untuk solusi templat (terbaik dari tiga: 7,3 dan 7,9) |
| Build setelah satu suntingan | 13,6 dtk → 16,5 dtk, masing-masing satu kali; mesinnya sedang sibuk, jadi anggap kasar |

### Angka realtime

1000 pelanggan di satu mesin, lalu 200 pesan dikirim ke semuanya: 200.000 pengiriman. Median dari 3
kali jalan, masing-masing pada server yang baru. Klien Node.js yang sama menggerakkan ketiga server.
Server .NET berjalan dengan JIT, bukan NativeAOT. Skripnya ada di repositori Cure di
`benchmarks/realtime`.

| Server | Pengiriman/detik | Waktu untuk semua | Memory, diam | Memory, sesudah |
|---|---|---|---|---|
| **Publikasi Cure** (WebSocket biasa) | 410.737 | 487 ms | 83 MB | 107 MB |
| ASP.NET Core SignalR | 276.532 | 723 ms | 89 MB | 144 MB |
| Node.js dengan `ws` | 24.053 | 8.315 ms | 125 MB | 129 MB |

Hasil server Cure berkisar dari 372.275 sampai 472.271 per detik.

Yang bisa dikatakan: pada beban ini publikasi Cure mengirim sekitar 1,5× lebih cepat dari SignalR dan
menahan memory lebih sedikit sesudahnya. Yang tidak bisa dikatakan: bahwa keduanya lebih cepat dari
Node.js secara umum. Server Node.js di sini adalah loop paling sederhana atas klien `ws`, dan hasilnya
jauh di bawah yang dikenal dari `ws`; itu menunjuk ke skrip ini atau ke loopback Windows, bukan ke
Node.js. Satu mesin dan satu bentuk beban bukan peringkat.

## `cure generate` dan pendaftaran

Terbukti di Windows dan di Linux (WSL), pada `api` (dengan front end Svelte), `worker`, dan `console`: fitur yang dibuat
terbangun di profil strict tanpa peringatan, lolos gerbang NativeAOT, dan bekerja di program native.

| Belum terbukti, atau belum ada | Artinya |
|---|---|
| **Service di proyek library terpisah** | Tidak terdaftar otomatis; daftarkan di `Program.cs` |
| **Desktop** | Hanya `model` dan `service`; belum ada jendela yang bisa dibuat |
| **Pendaftaran oleh paket yang memindai** | Tidak bisa dibaca; yang kurang hanya menjadi peringatan |
| **Mapper dan aturan validasi** | Bukan bagian versi ini |

Biaya: sekitar 0,15 detik pada build tanpa perubahan dan sekitar 1,1 detik setelah menyunting (tiga kali
jalan, proyek kecil). Kode JSON untuk proyek console dan worker menambah 0,07 dan 0,01 MB di tutorial.

## `cure upgrade`

Terbukti di Windows dengan proyek yang disusun ulang dari tiga versi Cure lama (api, worker, console, dan api
dengan front end Svelte): semuanya tetap terbangun sesudah upgrade, dan fitur dari `cure generate` berjalan di
sana.

Di Linux (WSL) hal yang sama terbukti untuk proyek api dan worker. Belum terbukti: proyek yang folder `cure/` atau berkas proyeknya banyak diubah dengan tangan.

## Menunggu keputusan

- Nama produk dan namespace `Cure.*`.
- Alamat publik situs ini, yang nanti ditautkan oleh diagnostik.

## Belum diperiksa pihak kedua

Semua bukti di atas adalah uji oleh pembangunnya sendiri. Belum ada pemeriksaan independen.
