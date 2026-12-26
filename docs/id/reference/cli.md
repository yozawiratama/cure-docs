# Perintah CLI

```text
cure <command> [options]
```

| Perintah | Kerjanya |
|---|---|
| `cure new [api\|worker\|console] [nama]` | Buat proyek baru yang langsung bisa dibangun. Di terminal, jenis atau nama yang tidak kamu berikan akan ditanyakan. `--no-autoimport` membuatnya dengan AutoImport mati. `--web svelte` atau `--web react` menambah [front end](/id/reference/web) pada api |
| `cure generate <jenis> <nama>` | Buat berkas sebuah fitur di tempatnya: `model`, `service`, `endpoint`, `worker`, `command`, atau `feature` untuk semua yang cocok. Singkat: `cure g`. Tidak pernah mengubah berkas yang sudah ada. Lihat [Membuat fitur](/id/tutorial/generate). `--dry-run` tidak menulis apa pun |
| `cure upgrade` | Beri proyek lama folder `cure/` versi ini; yang lama disimpan. Lihat [`cure upgrade`](#cure-upgrade) |
| `cure add [nama\|id-paket][@versi]` | Tambah paket NuGet. Nama pendek (`Sqlite`) diambil dari daftar yang terbawa bersama `cure` versi ini dan dicetak bersama id paketnya; nama bertitik dipakai apa adanya; nama pendek yang tidak ada di daftar ditolak, tidak dikirim ke NuGet. `--id` memakai nama persis sebagai id paket. Di terminal, `cure add` tanpa nama menampilkan nama pendek untuk dipilih |
| `cure list` | Tampilkan paket di proyek ini, dibaca dari berkas proyek. `--all` menampilkan semua nama pendek yang dikenal `cure` versi ini, bertanda `[x]` bila proyek sudah punya paketnya |
| `cure map [nama]` | Tampilkan isi program dan siapa memakai siapa. Lihat [`cure map`](#cure-map) |
| `cure dev` | Jalankan aplikasi (`dotnet run`). Tombolnya ada di [`cure dev`](#cure-dev) |
| `cure build` | Bangun proyek (`dotnet build`) |
| `cure test` | Jalankan tes (`dotnet test`) |
| `cure publish --target <rid>` | Publish native-first dengan manifest dan laporan ukuran |
| `cure smoke --publish-dir <dir>` | Uji asap hasil publish di lingkungan target |
| `cure doctor` | Periksa SDK, toolchain native, dan lingkungan |
| `cure diagnostics` | Bangun dengan profil strict dan ringkas temuan |
| `cure benchmark` | Jalankan proyek benchmark |
| `cure help [perintah]` | Daftar perintah, atau bantuan satu perintah. Sama dengan `--help` |

Ada lima perintah lagi yang dipanggil program lain, bukan oleh kamu. Build memakai `cure autoimport resolve`,
`cure json resolve`, `cure api resolve`, dan `cure wire resolve`; extension VS Code memakai `cure editor`.
Kelimanya tidak ditampilkan di
`cure help`; masing-masing tetap menjawab `--help`.

Perintah yang tidak ada tidak pernah ditebak. Kalau mirip dengan perintah yang ada, atau itu kata yang
dipakai alat lain, pesannya menyebut perintah yang benar: `cure biuld` dan `cure run` menunjuk ke
`cure build` dan `cure dev`.

## Opsi global

| Opsi | Arti |
|---|---|
| `--help`, `-h` | Bantuan. Juga per perintah: `cure publish --help` |
| `--verbose`, `-v` | Tampilkan perintah SDK yang dijalankan |
| `--version` | Versi |
| `--no-input` | Jangan pernah bertanya. Ini sudah berlaku bila masukan atau keluaran bukan terminal, atau bila `CI` diset |

## Pertanyaan

`cure` bertanya hanya bila ada orang di terminal, dan hanya untuk hal yang dibutuhkan perintah tetapi
tidak diberikan: jenis dan nama di `cure new`, paket di `cure add`. Kamu menjawab dengan nomor atau
namanya, lalu Enter. Setiap pertanyaan punya argumen yang menjawabnya, jadi skrip tidak pernah
membutuhkan pertanyaan. Di skrip, pipe, atau CI, `cure` tidak bertanya: ia berhenti dengan kode keluar 2
dan menyebut apa yang kurang.

## `cure dev`

```text
cure dev [--project <csproj>] [--plain] [opsi dotnet run] [-- argumen aplikasi]
```

Di terminal, untuk proyek API, `cure dev` mengulang alamat tempat aplikasi mendengarkan dan membaca tiga
tombol selama aplikasi berjalan:

| Tombol | Kerjanya |
|---|---|
| `r` | Hentikan aplikasi lalu jalankan lagi. Aplikasi dibangun ulang, jadi inilah cara mengambil perubahan kode |
| `o` | Buka alamatnya di browser |
| `q` | Keluar |

Bila aplikasi berhenti karena error, misalnya error kompilasi, `cure dev` tetap menunggu: perbaiki
kodenya lalu tekan `r`, atau tekan `q` untuk keluar dengan kode keluar aplikasi. Tidak ada yang mulai
ulang sendiri saat berkas berubah.

Bila proyek punya [front end](/id/reference/web) di `web/`, `cure dev` juga menjalankan server dev-nya
(`npm run dev`), setelah memasang paket pada jalan pertama. Barisnya ditandai `[web]`, alamatnya
ditampilkan sebagai yang harus dibuka, dan `o` membuka alamat itu. `r` memulai ulang keduanya dan `q`
menghentikan keduanya. Tanpa Node.js aplikasi tetap berjalan dan pesannya menyebut bahwa hanya front
end yang belum ada.

`--plain` menjalankan tanpa tombol. Itu juga yang terjadi tanpa terminal dan untuk proyek worker dan
console, yang mungkin membaca keyboard sendiri.

Opsi yang tidak dikenal `cure` pada `build`, `test`, dan `dev` diteruskan ke `dotnet`, misalnya
`cure build --no-incremental` atau `cure build -p:CureQualityProfile=strict`.

::: tip Tanda kutip di sekitar `-p:`
`-p:Nama=nilai` tidak perlu dikutip di PowerShell, cmd, maupun bash. Bila nilainya berspasi, pakai kutip
ganda: `"-p:Nama=dua kata"`. Kutip tunggal tidak bekerja di cmd: ia diteruskan sebagai huruf biasa.
:::

## `cure map`

Mencetak endpoint, worker, service, dan model sebuah proyek, dan bagaimana semuanya terhubung. Ia membaca
kodenya, tidak menjalankan programnya. Build proyeknya sekali dulu.

```text
Endpoints (2)
  GET / -> Greeting  Program.cs:3
  GET /todo -> IEnumerable<Todo>  Todo/TodoEndpoints.cs:8
      TodoService (scoped)
```

`cure map TodoService` hanya menampilkan bagian yang namanya memuat teks itu. `--json` mencetak semuanya untuk
program lain. Yang tidak bisa dibaca Cure, misalnya pendaftaran di dalam paket, ditulis sebagai catatan, bukan
dihilangkan. [Extension VS Code](/id/start/vscode#panel-arsitektur) menampilkan peta yang sama sebagai panel dan
gambar.

## Bahasa

Pesan berbahasa Inggris secara bawaan. Setel variabel lingkungan `CURE_LANG` ke `id` untuk bahasa
Indonesia.

::: code-group

```powershell [PowerShell]
$env:CURE_LANG = "id"
```

```bash [bash]
export CURE_LANG=id
```

:::

Yang berubah hanya yang dicetak ke terminal. Manifest publish, pesan analyzer, dan berkas yang
dihasilkan selalu berbahasa Inggris.

## `cure publish`

Empat sumbu yang terpisah. Opsi eksplisit menang atas `--profile`.

| Sumbu | Opsi | Nilai | Bawaan |
|---|---|---|---|
| Mode deploy | `--mode` | `native`, `self-contained`, `framework-dependent` | `native` |
| Mutu | `--quality` | `dev`, `production`, `strict` | `production` |
| Optimasi | `--opt` | `size`, `balanced`, `speed` | `size` |
| Kemasan | `--package` | `dir`, `single-file`, `container` | `dir`; `single-file` untuk self-contained |

`--profile <nama>` adalah bundel: `lean-production`, `lean-native`, `lean-self-contained`,
`lean-framework-dependent`, `lean-dev`, `lean-strict`.

| Opsi | Arti |
|---|---|
| `--target <rid>` | **Wajib.** Contoh: `win-x64`, `linux-x64`, `linux-arm64`, `linux-musl-x64` |
| `--allow-fallback self-contained` | Izinkan turun ke self-contained bila NativeAOT tidak mungkin. Tanpa opsi ini publish gagal |
| `--cross` | NativeAOT untuk OS lain. Eksperimental: hanya `linux-x64` dari host Windows x64. Mengunduh toolchain link zig dari NuGet; berkas proyek tidak diubah |
| `--ready-to-run` | Optimasi start untuk mode CoreCLR. Bukan untuk NativeAOT |
| `--no-trim` | Self-contained: bawa seluruh .NET, untuk pustaka yang rusak bila di-trim. Trimming menyala bawaan |
| `--no-compress` | Self-contained: jangan kompresi berkas tunggalnya |
| `--invariant-globalization` | Buang data ICU. Mengubah perilaku budaya dan pengurutan |
| `--build-image` | Bangun image container dengan Docker dan ukur ukurannya |
| `--save-baseline` | Simpan ukuran build ini sebagai pembanding |
| `--project <csproj>` | Bawaan: satu-satunya `.csproj` di folder kerja |
| `--output <dir>` | Bawaan: `artifacts/publish/<rid>/<mode>` |

NativeAOT tidak bisa lintas sistem operasi: target `linux-*` harus dibangun di Linux dan target `win-*`
di Windows. `self-contained` bisa dipublish untuk OS lain.

Kecil adalah bawaan. API contoh, tanpa simbol debug:

| | Windows x64 | Linux x64 |
|---|---:|---:|
| NativeAOT, bawaan | 10,7 MB | 12,3 MB |
| NativeAOT, `--opt balanced` | 12,6 MB | 12,6 MB |
| Self-contained, bawaan | 13,2 MB | 14,8 MB |

Dua permintaan API diukur dengan `size` dan `balanced` (`benchmarks/size-vs-balanced`): median keduanya berselisih paling
besar 3%, ke dua arah. Program yang banyak menghitung sendiri belum diukur; coba `--opt speed` di sana.
Di Windows, `size` memakai memori sekitar 3 MB lebih banyak (30, bukan 27 MB): data yang dipadatkan dibuka saat start.

## `cure smoke`

```text
cure smoke --publish-dir <dir> [--timeout <seconds>] [-- application arguments]
```

Menjalankan executable hasil publish dengan argumen `--smoke`, lalu mencatat hasilnya ke manifest.
Urutan lingkungan yang dicoba: Docker, WSL (dengan QEMU bila arsitektur berbeda), lalu host dengan
variabel .NET dihapus.

| Status | Arti | Kode keluar |
|---|---|---|
| `passed-clean` | Jalan, dan lingkungan terbukti tanpa .NET | 0 |
| `passed-unclean` | Jalan, tetapi lingkungan punya .NET | 0 |
| `not-applicable` | Mode `framework-dependent` memang butuh runtime | 0 |
| `failed` | Aplikasi keluar dengan kode bukan nol | 7 |
| `not-run` | Tidak ada lingkungan yang cocok | 7 |

Aplikasimu harus menangani `--smoke`: nyalakan, buktikan siap, cetak sesuatu, keluar 0. Templat sudah
menyediakannya: di proyek API `CureApp.Build` yang menanganinya (memanggil `/health/live` dan keluar 1
bila gagal). Di proyek worker ia lulus begitu semua hosted service menyala.

## `cure upgrade`

Setiap proyek membawa salinan berkas Cure di `cure/`. Setelah memasang `cure` yang lebih baru, perintah ini
memperbarui folder itu:

```powershell
cure upgrade
```

Dengan `CURE_LANG=id`:

```text
diganti   cure/Cure.App.targets
diganti   cure/CureApp.cs
ditambah  cure/CureWire.cs
...
Proyek ini tidak punya catatan isi yang ditulis Cure, jadi suntinganmu di cure/ tidak bisa dikenali. Cadangannya menyimpannya.
Folder lamanya ada di artifacts/cure-backup-20261223-114420. Untuk kembali, taruh folder itu di tempat cure/.
Selesai. Sekarang jalankan 'cure build': pemeriksaan baru bisa menemukan yang dulu terlewat.
```

- **Kodemu tetap.** `Program.cs`, `cure.json`, `web/`, dan berkasmu sendiri tidak pernah diubah.
- **Folder lama disimpan** di `artifacts/cure-backup-<waktu>/`. Hapus bila sudah tidak diperlukan.
- **Berkas proyek** hanya ditambah baris impor yang belum ada. Barisnya ditampilkan dulu, lalu ditambahkan
  setelah kamu menjawab `y`. Tanpa terminal, `--yes` yang menambahkannya; kalau tidak, berkasnya dibiarkan dan
  kamu diberi tahu.
- **Suntinganmu di `cure/`** dikenali dan disebut namanya mulai versi ini, karena `cure/cure.lock.json` mencatat
  isi yang ditulis Cure. Di proyek tanpa berkas itu, suntingan tidak bisa dikenali, hanya dicadangkan.
- **Kode yang tidak terpakai** ditolak `cure publish` mulai versi ini, jadi proyek lama mungkin perlu dibersihkan.
  Lihat [Kode tak terpakai](/id/reference/diagnostics#kode-tak-terpakai).
- `--dry-run` menampilkan yang akan berubah tanpa menulis. Dijalankan lagi di proyek yang sudah terbaru, tidak
  ada yang ditulis.
- Folder yang ditulis `cure` lebih baru, atau `cure/` yang berupa tautan ke tempat lain, ditolak.

Program yang membangun host-nya sendiri, tanpa `CureApp.Build(args)`, tetap bekerja. Tanda `[Service]`,
`[Worker]`, dan `[Endpoints]` butuh `CureApp.Build`, dan perintah ini mengatakannya.

`cure upgrade` tidak memperbarui paket NuGet atau npm, atau alat `cure` itu sendiri.

## Kode keluar

| Kode | Arti |
|---|---|
| 0 | sukses |
| 1 | gagal umum |
| 2 | pemakaian salah |
| 3 | tidak kompatibel NativeAOT; tidak ada artefak baru |
| 4 | target tidak didukung dari host ini |
| 5 | toolchain native tidak ada |
| 6 | build gagal |
| 7 | smoke gagal atau tidak bisa dijalankan |

Kode ini stabil dan aman dipakai di skrip CI.

`cure build`, `cure test`, dan `cure dev` adalah pengecualian: ketiganya meneruskan kode keluar SDK atau
aplikasimu. `cure build` yang gagal keluar dengan 1, kode yang dikembalikan `dotnet build`, bukan 6.
