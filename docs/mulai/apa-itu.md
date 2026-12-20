# Apa itu .NET Cure

.NET Cure adalah platform pengembang di atas .NET resmi. Bukan bahasa baru, bukan runtime baru, bukan
fork. Isinya satu perintah (`cure`), analyzer, generator, dan alur publish yang membuat hasil akhirnya
lebih kecil, lebih mandiri dari runtime terpasang, dan lebih ketat diperiksa.

Nama ".NET Cure" masih sementara, dan versi ini 0.1 eksperimental.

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
- **Analyzer**: `CURE1001`–`CURE3001`, ikut ke setiap proyek hasil `cure new`.
- **Publish dengan gerbang**: nol peringatan `IL2xxx`/`IL3xxx`, atau gagal.
- **Manifest** `cure-publish.json` dan laporan ukuran untuk setiap publish.
- **Pustaka**: `Cure.Async` (`TaskScope`, `CureChannel`), `Cure.Memory` (`MemoryBuffer`),
  `Cure.Hosting`, `Cure.AspNetCore`, `Cure.Diagnostics`.
- **AutoImport**: impor anggota statis dari dependensi tanpa `using`, diselesaikan saat build.
- **Extension VS Code**.

## Yang tidak dijanjikan

- Lebih kecil atau lebih cepat dari Rust atau Go. Hasil ukur 0.1: Rust tetap unggul di ukuran,
  memori, dan throughput.
- Semua paket NuGet kompatibel dengan NativeAOT.
- Satu executable untuk semua distro Linux dan semua CPU.
- Analyzer membuktikan ketiadaan cacat.

Rinciannya di [Batas dan yang belum terbukti](/batas).

## Proyek hasil `cure new` tetap proyek .NET biasa

`dotnet build`, `dotnet test`, dan `dotnet publish` tetap bekerja. Yang ditambahkan Cure ada di folder
`cure/` dalam proyek (berkas props, konfigurasi analyzer, dan DLL analyzer) dan satu berkas `cure.json`.
Menghapus keduanya mengembalikan proyek ke .NET polos.
