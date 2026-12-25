# Uji mesin bersih

**Tujuan:** memahami apa yang tidak bisa dilakukan NativeAOT lintas sistem operasi, dan mendapatkan
status `passed-clean`: aplikasi jalan di lingkungan yang terbukti tanpa .NET. Sekitar 8 menit.

Di halaman ini dua shell menempuh jalan yang berbeda, karena mesin developer selalu punya .NET SDK dan
karena itu tidak pernah "bersih" dengan sendirinya.

## NativeAOT tidak lintas sistem operasi dengan sendirinya

Mintalah sistem operasi yang *satunya*:

::: code-group

```powershell [PowerShell]
cure publish --target linux-x64
```

```bash [bash]
cure publish --target win-x64
```

:::

::: code-group

```text [Windows]
error: NativeAOT does not support compiling across operating systems: host 'win-x64' cannot produce target 'linux-x64'.
  next step: add --cross to link with the zig toolchain from NuGet (experimental), run the same publish inside WSL or on Linux CI, or choose --mode self-contained.
```

```text [Linux]
error: NativeAOT does not support compiling across operating systems: host 'linux-x64' cannot produce target 'win-x64'.
  next step: run the publish on a win host, or choose --mode self-contained.
```

:::

Kode keluar 4. Ini batas NativeAOT, bukan Cure. Cure menolaknya sebelum build dimulai dan menyebut
jalan keluarnya.

### Eksperimental: biner Linux dari Windows

Di host Windows x64 ada jalan ketiga, hanya untuk `linux-x64`. Jalan ini harus diminta:

```powershell
cure publish --target linux-x64 --cross
```

```text
warning: EXPERIMENTAL cross-OS NativeAOT: linking for linux-x64 with zig (Vezel.Zig.Toolsets.win-x64 0.17.1.1) through PublishAotCross 1.0.0, downloaded from NuGet for this publish only. Symbols are not stripped, and the glibc baseline is the toolchain's choice.
info: Restoring the cross-OS link toolchain from NuGet ...
info: Publishing native-aot for linux-x64 ...

Mode:        native-aot
Main executable:       56.83 MB (59,592,624 B)
Total publish output:  56.83 MB (59,592,906 B)  [4 files]
```

Kodenya tetap dihasilkan compiler .NET; hanya langkah terakhir, yaitu link, yang dikerjakan toolchain
zig, yang diunduh Cure dari NuGet untuk publish ini. Berkas proyekmu tidak diubah, dan manifest mencatat
toolchain-nya di `crossToolchain`. Periksa dengan cara yang sama seperti build lain:

```powershell
cure smoke --publish-dir artifacts\publish\linux-x64\native-aot
```

```text
info: PASSED in a clean environment: wsl
```

Harganya: simbol tidak bisa dipisahkan oleh toolchain ini, jadi berkasnya sekitar 57 MB, sedangkan
build yang dibuat di Linux sekitar 12,3 MB. Target lain (arm64, musl, macOS) dan host lain tetap ditolak.

## Jalan pertama: self-contained untuk OS lain

::: code-group

```powershell [PowerShell]
cure publish --target linux-x64 --mode self-contained
```

```bash [bash]
cure publish --target win-x64 --mode self-contained
```

:::

::: code-group

```text [Windows]
Application: Hello
Target:      linux-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       14.68 MB (15,395,975 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   79.31 KB (81,216 B)
Other files:           281 B (281 B)
-----------------------------------------------
Total publish output:  14.76 MB (15,477,472 B)  [5 files]
```

```text [Linux]
Application: Hello
Target:      win-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       12.75 MB (13,373,941 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   383.29 KB (392,488 B)
Symbols/debug files:   77.60 KB (79,460 B)
Other files:           743 B (743 B)
-----------------------------------------------
Total publish output:  13.21 MB (13,846,632 B)  [7 files]
```

:::

Tidak jauh lebih besar daripada "Publish NativeAOT", dan sama-sama tidak butuh .NET Runtime di target. Bedanya,
yang ini membawa runtime-nya sendiri di dalam: memori yang dipakai saat jalan sekitar dua kali lipat.

Program self-contained dari `dotnet publish` biasa sekitar 105 MB dalam lebih dari 330 berkas. Cure membuang bagian yang tidak
terjangkau (trimming), lalu mengemas sisanya jadi satu berkas terkompresi.

::: warning Ada pustaka yang rusak bila di-trim
Pustaka yang mencari kodenya sendiri lewat nama saat jalan bisa kehilangan kode itu. Build memperingatkannya,
dan Cure mengubah peringatan itu menjadi penolakan dengan kode keluar 3. `--no-trim` membawa seluruh .NET:
sekitar 48 MB, tetap satu berkas. `--no-trim --package dir` memberi folder utuhnya.
:::

## Uji di tempat yang tidak punya .NET

::: code-group

```powershell [PowerShell]
cure smoke --publish-dir artifacts\publish\linux-x64\self-contained
```

```bash [bash]
cure smoke --publish-dir artifacts/publish/win-x64/self-contained
```

:::

::: code-group

```text [Windows]
info: PASSED in a clean environment: wsl
```

```text [Linux]
error: The test could not be run: no environment can run target win-x64 from host linux-x64.
  next step: prepare a matching target environment (WSL, Docker, or the target machine), then try again.
```

:::

**Di Windows dengan WSL** statusnya `passed-clean`. Cure memeriksa dulu bahwa distro WSL itu tidak punya
`dotnet` di PATH dan tidak punya `/usr/share/dotnet` atau `/usr/lib/dotnet`, baru menjalankan aplikasinya
di sana. Tanpa WSL dan tanpa Docker tidak ada tempat untuk menjalankan hasil build Linux, jadi yang
muncul adalah jawaban "could not be run" seperti di tab Linux (kasus itu tidak dijalankan untuk tutorial
ini).

WSL yang tidur harus menyala dulu, jadi Cure menunggu sampai 90 detik. Bila WSL terpasang tetapi tidak
menjawab, pesannya mengatakan itu, beserta alasan dari WSL. Jalankan `wsl -e true` sampai berhasil, lalu ulangi.

**Di Linux** statusnya `not-run`, kode keluar 7. Mesin Linux tidak bisa menjalankan executable Windows,
dan Cure mengatakannya alih-alih berpura-pura. Hasil build Windows harus diuji di Windows.

Periksa catatannya di manifest:

::: code-group

```powershell [PowerShell]
(Get-Content artifacts\publish\linux-x64\self-contained\cure-publish.json -Raw | ConvertFrom-Json).cleanEnvironmentTest
```

```bash [bash]
grep -A 5 cleanEnvironmentTest artifacts/publish/win-x64/self-contained/cure-publish.json
```

:::

## Jalan kedua: bangun NativeAOT di OS tujuannya

NativeAOT untuk Linux harus dibangun di Linux, dan NativeAOT untuk Windows di Windows. Perintahnya sama
persis di keduanya:

```text
cure publish --target <the rid of the machine you are on>
```

Itu yang sudah kamu kerjakan di "Publish NativeAOT". Di Linux, build ini butuh .NET SDK, `clang`, dan
`zlib1g-dev`.

## Mendapatkan `passed-clean` untuk hasil build Linux

Di "Publish NativeAOT", `cure smoke` di mesinmu sendiri menjawab `passed-unclean`, dan itu benar: mesinnya punya
SDK. Untuk membuktikan hasil build Linux jalan tanpa .NET, ujinya harus terjadi di tempat yang tidak
punya .NET. `cure smoke` mencoba, berurutan:

1. **Docker.** Kalau Docker menyala, folder publish dijalankan di container yang tidak punya .NET.
2. **WSL**, kalau host-nya Windows.
3. **Host itu sendiri**, dengan variabel .NET dihapus. Di mesin yang punya SDK, jalan ini paling jauh
   hanya `passed-unclean`.

::: warning Yang sudah dan belum dijalankan di sini
Jalur WSL dijalankan untuk tutorial ini. Jalur Docker **belum**: Docker tidak tersedia di mesin tempat
keluaran ini direkam. Untuk aplikasi acuan Cure, hasil build NativeAOT `linux-x64` dibuktikan
`passed-clean` pada 20 Desember 2026 dengan menjalankannya sebagai pengguna Linux yang tidak bisa
menjangkau instalasi .NET mana pun: API 12,60 MB, worker 4,64 MB.
:::

::: warning Jebakan "bersih"
Kalau .NET SDK terpasang di distro WSL atau mesin yang sama dengan tempat uji, `cure smoke` melapor
`passed-unclean`, dan itu benar. Pisahkan pembangun dari tempat uji: distro lain, container, atau CI.
:::

## Yang dibutuhkan di mesin Linux tujuan

Biner NativeAOT tetap bergantung pada sistem operasinya. Manifest mencatatnya di `externalAssumptions`:

- **libicu** wajib ada, kecuali kamu publish dengan `--invariant-globalization`. Tanpa itu aplikasi
  berhenti saat start.
- **OpenSSL (libssl)** wajib ada bila aplikasi memakai kriptografi, hash, HTTPS, atau TLS.
- **glibc** minimal setara versi mesin pembangun.

Dua yang pertama dimuat saat aplikasi jalan, jadi tidak terlihat oleh `ldd`. Cure menyatakannya di
laporan publish karena pernah terjebak sendiri di sini.

Lanjut: [Saat NativeAOT menolak](/id/tutorial/05-refusal).
