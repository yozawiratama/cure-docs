# 4. Uji mesin bersih

**Tujuan:** memahami apa yang tidak bisa dilakukan NativeAOT lintas sistem operasi, dan mendapatkan
status `passed-clean`: aplikasi jalan di lingkungan yang terbukti tanpa .NET. Sekitar 8 menit.

Di halaman ini dua shell menempuh jalan yang berbeda, karena mesin developer selalu punya .NET SDK dan
karena itu tidak pernah "bersih" dengan sendirinya.

## NativeAOT tidak bisa lintas sistem operasi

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
  next step: run the same publish inside WSL or on Linux CI, or choose --mode self-contained (CoreCLR can be published across operating systems).
```

```text [Linux]
error: NativeAOT does not support compiling across operating systems: host 'linux-x64' cannot produce target 'win-x64'.
  next step: run the publish on a win host, or choose --mode self-contained.
```

:::

Kode keluar 4. Ini batas NativeAOT, bukan Cure. Cure menolaknya sebelum build dimulai dan menyebut dua
jalan keluarnya.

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

Main executable:       76.42 KB (78,256 B)
Application files:     66.00 KB (67,584 B)
Runtime components:    104.42 MB (109,496,808 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   77.95 KB (79,824 B)
Other files:           50.74 KB (51,956 B)
-----------------------------------------------
Total publish output:  104.69 MB (109,774,428 B)  [336 files]
```

```text [Linux]
Application: Hello
Target:      win-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       158.50 KB (162,304 B)
Application files:     66.00 KB (67,584 B)
Runtime components:    104.83 MB (109,918,264 B)
Native dependencies:   383.76 KB (392,968 B)
Symbols/debug files:   77.10 KB (78,952 B)
Other files:           119.84 KB (122,714 B)
-----------------------------------------------
Total publish output:  105.61 MB (110,742,786 B)  [339 files]
```

:::

Bandingkan dengan tutorial 3: sekitar 12,5 MB dalam satu berkas melawan sekitar 105 MB dalam lebih dari
330 berkas. Keduanya tidak butuh .NET Runtime di target. Bedanya, yang ini membawa runtime-nya sendiri.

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

Itu yang sudah kamu kerjakan di tutorial 3. Di Linux, build ini butuh .NET SDK, `clang`, dan
`zlib1g-dev`.

## Mendapatkan `passed-clean` untuk hasil build Linux

Di tutorial 3, `cure smoke` di mesinmu sendiri menjawab `passed-unclean`, dan itu benar: mesinnya punya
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

Lanjut: [5. Saat NativeAOT menolak](/id/tutorial/05-refusal).
