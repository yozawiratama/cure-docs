# Pasang

`cure` belum ada di nuget.org. Kamu memasangnya dari feed lokal yang dibangun dari kode sumbernya.
Setiap langkah ditulis untuk PowerShell (Windows) dan bash (Linux). macOS belum didukung di 0.1 dan
belum pernah diuji.

::: warning Di Windows, pakai PowerShell, bukan cmd
Perintah Windows di situs ini ditulis untuk PowerShell. `cure` sendiri juga jalan di cmd, tetapi langkah
seperti `Remove-Item` dan `Get-ChildItem` tidak. Kalau prompt-mu diawali `PS`, kamu ada di PowerShell.
:::

## Prasyarat

::: code-group

```text [Windows]
Git                               the Cure source             check: git --version
.NET SDK 10                       everything                  check: dotnet --version
Visual Studio Build Tools with    NativeAOT for win-* targets check: cure doctor (later)
  "Desktop development with C++"
WSL (optional)                    testing linux-* publishes   check: wsl -l -v
```

```text [Linux]
Git                               the Cure source             check: git --version
.NET SDK 10                       everything                  check: dotnet --version
clang and zlib1g-dev              NativeAOT for linux-* targets
Docker (optional)                 a clean test environment    check: docker info
```

:::

Di Debian atau Ubuntu, prasyarat NativeAOT cukup satu perintah. Distro lain punya paket yang sama dengan
nama masing-masing; yang diuji hanya Ubuntu 24.04.

```bash
sudo apt install clang zlib1g-dev
```

::: tip Linux: kalau SDK tidak di lokasi baku
Tool .NET seperti `cure` mencari .NET di `/usr/share/dotnet` (atau `/usr/lib/dotnet`). Kalau SDK
kamu pasang di tempat lain, misalnya dengan `dotnet-install.sh` ke `~/.dotnet`, `cure` berhenti dengan
"You must install .NET to run this application". Beri tahu letak .NET di profil shell-mu:

```bash
export DOTNET_ROOT="$HOME/.dotnet"
```

Ini terjadi sungguhan saat halaman ini direkam.
:::

## 1. Buat feed lokal

Di folder tempat kamu menyimpan proyek, ambil kode sumber Cure lalu arahkan satu variabel ke sana. Halaman
lain di situs ini memakai variabel tersebut.

::: code-group

```powershell [PowerShell]
git clone https://github.com/yozawiratama/dotcure
$CureSrc = "$PWD\dotcure"
```

```bash [bash]
git clone https://github.com/yozawiratama/dotcure
export CURE_SRC="$PWD/dotcure"
```

:::

::: code-group

```powershell [PowerShell]
powershell -ExecutionPolicy Bypass -File "$CureSrc\eng\pack.ps1"
```

```bash [bash]
bash "$CURE_SRC/eng/pack.sh"
```

:::

::: code-group

```text [Windows]
Cure.AspNetCore.0.1.0.nupkg                  0.00 MB
Cure.Async.0.1.0.nupkg                       0.01 MB
Cure.Diagnostics.0.1.0.nupkg                 0.01 MB
Cure.Hosting.0.1.0.nupkg                     0.01 MB
Cure.Memory.0.1.0.nupkg                      0.00 MB
dotcure.0.1.0.nupkg                      5.57 MB
Feed: C:\path\to\dotcure\artifacts\feed
```

```text [Linux]
Cure.AspNetCore.0.1.0.nupkg     0.00 MB
Cure.Async.0.1.0.nupkg     0.01 MB
Cure.Diagnostics.0.1.0.nupkg     0.01 MB
Cure.Hosting.0.1.0.nupkg     0.01 MB
Cure.Memory.0.1.0.nupkg     0.00 MB
dotcure.0.1.0.nupkg     5.57 MB
Feed: /home/dev/path/to/dotcure/artifacts/feed
```

:::

Variabel itu hanya hidup di terminal yang sedang terbuka. Setel lagi saat membuka terminal baru.

## 2. Pasang `cure`

::: code-group

```powershell [PowerShell]
dotnet tool install --global dotcure --source "$CureSrc\artifacts\feed"
```

```bash [bash]
dotnet tool install --global dotcure --source "$CURE_SRC/artifacts/feed"
```

:::

```text
You can invoke the tool using the following command: cure
Tool 'dotcure' (version '0.1.0') was successfully installed.
```

Buka terminal baru supaya PATH terbaca ulang, lalu:

::: code-group

```powershell [PowerShell]
cure --version
```

```bash [bash]
cure --version
```

:::

```text
cure 0.1.0 (DotCure, experimental)
```

::: tip Kalau `cure` tidak dikenali
Tool global dipasang di `%USERPROFILE%\.dotnet\tools` pada Windows dan `~/.dotnet/tools` pada Linux.
Pastikan folder itu ada di PATH. Di Linux:

```bash
export PATH="$PATH:$HOME/.dotnet/tools"
```
:::

## 3. Periksa mesin

::: code-group

```powershell [PowerShell]
cure doctor
```

```bash [bash]
cure doctor
```

:::

Di mesin tempat tutorial ini direkam:

::: code-group

```text [Windows]
DotCure doctor - host win-x64
[ ok ] .NET SDK 10.0.103
[warn] No global.json; the SDK version is not pinned.
       next step: add a global.json so the build can be repeated exactly.
[ ok ] No project in this folder; project checks skipped.
[ ok ] Workload list read (NativeAOT needs no extra workload).
[ ok ] C++ toolchain (MSVC) found: NativeAOT for win-* targets can be built.
[ ok ] WSL is available: linux-* artifacts can be tested there.
[warn] WSL cannot build NativeAOT for linux-* yet (.NET SDK: missing, clang: found). Self-contained linux-* can still be published from Windows.
       next step: inside WSL: install the .NET SDK, then 'sudo apt install clang zlib1g-dev'.
[ ok ] arm64 emulator found in WSL: linux-arm64 artifacts can be tested.
[warn] Docker is not running: clean-machine tests use WSL or the host, and container images cannot be built.
       next step: start Docker when you need a container image or a truly clean test environment.

Nothing is blocking.
```

```text [Linux]
DotCure doctor - host linux-x64
[ ok ] .NET SDK 10.0.103
[warn] No global.json; the SDK version is not pinned.
       next step: add a global.json so the build can be repeated exactly.
[ ok ] No project in this folder; project checks skipped.
[ ok ] Workload list read (NativeAOT needs no extra workload).
[ ok ] clang found: NativeAOT can be built.
[warn] Docker is not running: clean-machine tests use WSL or the host, and container images cannot be built.
       next step: start Docker when you need a container image or a truly clean test environment.

Nothing is blocking.
```

:::

Baris `[warn]` bukan penghalang. Yang perlu `[ ok ]` untuk tutorial ini: **.NET SDK** dan **toolchain
native** (MSVC di Windows, clang di Linux).

## 4. Siapkan folder kerja

::: code-group

```powershell [PowerShell]
New-Item -ItemType Directory C:\work\cure-try -Force
```

```bash [bash]
mkdir -p ~/work/cure-try
```

:::

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
```

```bash [bash]
cd ~/work/cure-try
```

:::

Semua tutorial dikerjakan di folder ini.

## Bahasa

`cure` berbahasa Inggris secara bawaan. Untuk pesan berbahasa Indonesia:

::: code-group

```powershell [PowerShell]
$env:CURE_LANG = "id"
```

```bash [bash]
export CURE_LANG=id
```

:::

Keluaran di situs ini adalah versi Inggrisnya, juga di halaman berbahasa Indonesia, supaya cocok dengan
yang muncul di terminalmu bila variabel itu tidak disetel.

## Pindah dari nama lama

Sebelum 26 Desember 2026 paketnya bernama `dotnet-cure`. Kedua paket memberi perintah `cure`, jadi lepas
yang lama sebelum langkah 2:

::: code-group

```powershell [PowerShell]
dotnet tool uninstall --global dotnet-cure
```

```bash [bash]
dotnet tool uninstall --global dotnet-cure
```

:::

Proyekmu tetap jalan; tidak ada yang perlu diubah di dalamnya. Kalau extension VS Code-nya juga terpasang
dengan nama lama, lepas dengan `code --uninstall-extension cure-experimental.dotnet-cure`.

## Memasang ulang setelah kode Cure berubah

Versinya tetap 0.1.0, jadi `dotnet tool update` tidak melihat perubahan. Lepas, lalu pasang lagi:

::: code-group

```powershell [PowerShell]
dotnet tool uninstall --global dotcure
```

```bash [bash]
dotnet tool uninstall --global dotcure
```

:::

Lalu ulangi langkah 1 dan 2.

Untuk pustaka (`Cure.Async` dan lainnya), NuGet menyimpan salinan 0.1.0 di cache global. Setelah pustaka
dibangun ulang, hapus salinan lamanya:

::: code-group

```powershell [PowerShell]
Remove-Item "$env:USERPROFILE\.nuget\packages\cure.*" -Recurse -Force
```

```bash [bash]
rm -rf ~/.nuget/packages/cure.*
```

:::

## Yang sudah dan belum dijalankan

Semua yang ada di tab PowerShell dijalankan di Windows 11 x64. Semua yang ada di tab bash dijalankan di
Ubuntu 24.04 dalam WSL, dengan satu perbedaan: di sana `cure` dipasang dengan `--tool-path` ke sebuah
folder, bukan `--global`. Pemasangan `--global` di Linux adalah mekanisme baku .NET, tetapi tidak
dijalankan untuk halaman ini.

Lanjut: [Extension VS Code](/id/start/vscode).
