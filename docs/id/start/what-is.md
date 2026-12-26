# Apa itu DotCure

DotCure adalah platform pengembang di atas .NET resmi. Bukan bahasa baru, bukan runtime baru, bukan
fork. Isinya satu perintah (`cure`), analyzer, generator, dan alur publish yang membuat hasil akhirnya
lebih kecil, lebih mandiri dari runtime terpasang, dan lebih ketat diperiksa.

Logonya `.CURE`, dibaca "dotcure" seperti `.NET` dibaca "dotnet". Versi ini 0.1, eksperimental.

## Empat arah

| Arah | Artinya di sini |
|---|---|
| **Small** | Ukuran seluruh folder publish diukur dan dilaporkan per kategori |
| **Native** | NativeAOT adalah bawaan untuk produksi; penurunan mode harus diminta |
| **Safe** | Kesalahan async, memori, dan kompatibilitas AOT terlihat sejak build |
| **Portable** | Target (OS, arsitektur, libc) selalu dinyatakan; hasilnya diuji di lingkungan tanpa .NET |

## Yang kamu dapat di 0.1

- **CLI `cure`**: `new`, `dev`, `build`, `test`, `publish`, `smoke`, `doctor`, `diagnostics`.
- **Tiga templat**: `api`, `worker`, `console`. Semuanya lolos NativeAOT sejak dibuat.
- **Analyzer**: `CURE1001`–`CURE3002`, serta `CURE4001`–`CURE4003` (eksperimental, harus dinyalakan), ikut ke setiap proyek hasil `cure new`.
- **Publish dengan gerbang**: nol peringatan `IL2xxx`/`IL3xxx`, atau gagal.
- **Manifest** `cure-publish.json` dan laporan ukuran untuk setiap publish.
- **Pustaka**: `Cure.Async` (`TaskScope`, `CureChannel`), `Cure.Memory` (`MemoryBuffer`),
  `Cure.Hosting`, `Cure.AspNetCore`, `Cure.Diagnostics`.
- **AutoImport**: pakai tipe dan fungsi milik proyek dan dependensinya tanpa menulis `using`. Diselesaikan saat build; dua kandidat menghentikan build, tidak ditebak. Menyala secara bawaan.
- **[Extension VS Code](/id/start/vscode)**: editor mengikuti setiap penyimpanan tanpa build, perbaikan sekali klik, dan panel yang menunjukkan susunan programmu.

## Sistem yang didukung

| Sistem | Keadaan di 0.1 |
|---|---|
| Windows x64 | Dibangun dan diuji |
| Linux x64 (glibc) | Dibangun dan diuji, di WSL Ubuntu 24.04 |
| Linux arm64 | Terbangun; baru sebagian dijalankan, di emulator |
| macOS | **Belum didukung dan belum diuji.** Tidak ada target `osx-*` di 0.1 |

Setiap perintah di situs ini ditulis untuk PowerShell dan untuk bash. Pilih shell-mu sekali di blok
perintah mana pun; situs ini mengingatnya.

## Bahasa

`cure` dan extension-nya berbahasa Inggris secara bawaan. Untuk pesan berbahasa Indonesia, setel
`CURE_LANG=id`. Teks yang disimpan atau dikompilasi (manifest publish, pesan analyzer, berkas yang
dihasilkan) hanya berbahasa Inggris, supaya artefak tidak bergantung pada siapa yang membangunnya.

## Yang tidak dijanjikan

- Lebih kecil atau lebih cepat dari Rust atau Go. Hasil ukur 0.1: Rust tetap unggul di ukuran,
  memori, dan throughput.
- Semua paket NuGet kompatibel dengan NativeAOT.
- Satu executable untuk semua distro Linux dan semua CPU.
- Analyzer membuktikan ketiadaan cacat.

Rinciannya di [Batas dan yang belum terbukti](/id/limits).

## Proyek hasil `cure new` tetap proyek .NET biasa

`dotnet build`, `dotnet test`, dan `dotnet publish` tetap bekerja. Yang ditambahkan Cure ada di folder
`cure/` dalam proyek (berkas props, konfigurasi analyzer, dan DLL analyzer) dan satu berkas `cure.json`.
Untuk meninggalkan Cure, ganti dulu yang dipakai kodemu dari folder itu (`CureApp`, `[Service]`, `[Endpoints]`)
dengan kode ASP.NET Core biasa, lalu hapus keduanya beserta impornya di berkas proyek.
