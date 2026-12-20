# 4. Uji mesin bersih di Linux

**Tujuan:** mendapatkan status `passed-clean`: aplikasi jalan di lingkungan yang terbukti tanpa .NET.
Butuh WSL. Sekitar 8 menit.

Kalau kamu tidak punya WSL, baca saja halaman ini lalu lanjut ke [tutorial 5](/tutorial/05-menolak).

## NativeAOT tidak bisa lintas OS

```powershell
cure publish --target linux-x64
```

```text
error: NativeAOT tidak mendukung kompilasi lintas OS: host 'win-x64' tidak bisa menghasilkan target 'linux-x64'.
  langkah berikutnya: jalankan publish yang sama di dalam WSL atau CI Linux, atau pilih --mode self-contained (CoreCLR bisa dipublish lintas OS).
```

Kode keluar 4. Ini batas NativeAOT, bukan Cure. Cure menolaknya sebelum build dimulai dan menyebut dua
jalan keluarnya.

## Jalan pertama: self-contained dari Windows

```powershell
cure publish --target linux-x64 --mode self-contained
```

```text
Application: Halo
Target:      linux-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT dibundel; tidak perlu memasang .NET Runtime

Main executable:       76.42 KB (78,256 B)
Application files:     32.00 KB (32,768 B)
Runtime components:    104.42 MB (109,496,808 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   34.05 KB (34,868 B)
Other files:           50.74 KB (51,953 B)
-----------------------------------------------
Total publish output:  104.61 MB (109,694,653 B)  [336 berkas]
```

Bandingkan dengan tutorial 3: 12,09 MB dalam 1 berkas melawan 104,61 MB dalam 336 berkas. Keduanya
tidak butuh .NET Runtime di target. Bedanya, yang ini membawa runtime-nya sendiri.

## Uji di WSL

```powershell
cure smoke --publish-dir artifacts\publish\linux-x64\self-contained
```

```text
info: LULUS di lingkungan bersih: wsl
```

Statusnya `passed-clean`. Cure memeriksa dulu bahwa distro WSL itu tidak punya `dotnet` di PATH dan tidak
punya `/usr/share/dotnet` atau `/usr/lib/dotnet`, baru menjalankan aplikasinya di sana.

Periksa catatannya di manifest:

```powershell
(Get-Content artifacts\publish\linux-x64\self-contained\cure-publish.json -Raw | ConvertFrom-Json).cleanEnvironmentTest
```

## Jalan kedua: NativeAOT dibangun di Linux

NativeAOT untuk Linux harus dibangun di Linux. Di dalam WSL atau mesin Linux yang punya .NET SDK,
`clang`, dan `zlib1g-dev`, perintahnya sama persis:

```bash
cure publish --target linux-x64
```

Ini sudah dibuktikan untuk aplikasi acuan Cure pada 20 Desember 2026: API 12,60 MB dan worker 4,64 MB,
keduanya `passed-clean`.

::: warning Jebakan "bersih"
Kalau .NET SDK dipasang di distro WSL yang sama dengan tempat uji, `cure smoke` akan melapor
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

Lanjut: [5. Saat NativeAOT menolak](/tutorial/05-menolak).
