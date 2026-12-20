# Pasang

::: tip Sudah terpasang
Pada 20 Desember 2026 sore, `cure` dipasang sebagai tool global dan extension dipasang ke VS Code di
mesin ini. Buka PowerShell baru, jalankan `cure --version`, lalu lompat ke
[langkah 3](#_3-periksa-mesin). Langkah 1 dan 2 tetap ditulis untuk mesin lain dan untuk memasang ulang.
:::

## Prasyarat

| Yang dibutuhkan | Untuk apa | Cara memeriksa |
|---|---|---|
| .NET SDK 10 | semuanya | `dotnet --version` |
| Visual Studio Build Tools dengan beban kerja "Desktop development with C++" | NativeAOT untuk target `win-*` | `cure doctor` nanti memeriksanya |
| WSL (opsional) | menguji hasil publish `linux-*` | `wsl -l -v` |

`cure` belum ada di nuget.org. Kamu memasangnya dari feed lokal yang dibuat dari kode sumbernya.

## 1. Buat feed lokal

Buka PowerShell, lalu:

```powershell
$CureSrc = "C:\path\to\dotnet-cure\src"
```

```powershell
pwsh "$CureSrc\eng\pack.ps1"
```

Keluaran yang diharapkan:

```text
Cure.AspNetCore.0.1.0.nupkg                  0,00 MB
Cure.Async.0.1.0.nupkg                       0,01 MB
Cure.Diagnostics.0.1.0.nupkg                 0,01 MB
Cure.Hosting.0.1.0.nupkg                     0,01 MB
Cure.Memory.0.1.0.nupkg                      0,00 MB
dotnet-cure.0.1.0.nupkg                      5,42 MB
Feed: C:\path\to\dotnet-cure\src\artifacts\feed
```

## 2. Pasang `cure`

```powershell
dotnet tool install --global dotnet-cure --add-source "$CureSrc\artifacts\feed"
```

```text
You can invoke the tool using the following command: cure
Tool 'dotnet-cure' (version '0.1.0') was successfully installed.
```

Buka jendela PowerShell baru supaya PATH terbaca, lalu:

```powershell
cure --version
```

```text
cure 0.1.0 (.NET Cure, eksperimental)
```

::: tip Kalau `cure` tidak dikenali
Tool global dipasang di `%USERPROFILE%\.dotnet\tools`. Pastikan folder itu ada di PATH.
:::

## 3. Periksa mesin

```powershell
cure doctor
```

Di mesin tempat tutorial ini direkam:

```text
.NET Cure doctor - host win-x64
[ ok ] .NET SDK 10.0.103
[warn] Tidak ada global.json; versi SDK tidak dipin.
       langkah berikutnya: tambahkan global.json agar build bisa diulang persis.
[ ok ] Tidak ada proyek di folder ini; pemeriksaan proyek dilewati.
[ ok ] Daftar workload terbaca (NativeAOT tidak butuh workload tambahan).
[ ok ] Toolchain C++ (MSVC) ada: NativeAOT untuk target win-* bisa dibangun.
[ ok ] WSL tersedia: artefak linux-* bisa diuji di sana.
[warn] WSL belum bisa membangun NativeAOT linux-* (.NET SDK: tidak ada, clang: ada). Self-contained linux-* tetap bisa dipublish dari Windows.
[ ok ] Emulator arm64 ada di WSL: artefak linux-arm64 bisa diuji.
[warn] Docker tidak aktif: uji mesin bersih memakai WSL/host, dan image container tidak bisa dibangun.
Tidak ada masalah yang menghalangi.
```

Baris `[warn]` bukan penghalang. Yang perlu `[ ok ]` untuk tutorial ini: **.NET SDK** dan **Toolchain
C++ (MSVC)**. WSL dibutuhkan hanya di [tutorial 4](/tutorial/04-linux).

## 4. Siapkan folder kerja

```powershell
New-Item -ItemType Directory C:\kerja\cure-coba -Force
```

```powershell
Set-Location C:\kerja\cure-coba
```

Semua tutorial dikerjakan di folder ini.

## Memasang ulang setelah kode Cure berubah

Versinya tetap 0.1.0, jadi `dotnet tool update` tidak melihat perubahan. Lepas lalu pasang lagi:

```powershell
dotnet tool uninstall --global dotnet-cure
```

```powershell
pwsh "$CureSrc\eng\pack.ps1"
```

```powershell
dotnet tool install --global dotnet-cure --add-source "$CureSrc\artifacts\feed"
```

Untuk pustaka (`Cure.Async` dan lainnya), NuGet menyimpan salinan 0.1.0 di cache global. Setelah
pustaka dibangun ulang, hapus salinan lamanya:

```powershell
Remove-Item "$env:USERPROFILE\.nuget\packages\cure.*" -Recurse -Force
```

## Melepas

```powershell
dotnet tool uninstall --global dotnet-cure
```

Lanjut: [Extension VS Code](/mulai/vscode).
