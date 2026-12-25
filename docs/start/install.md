# Install

`cure` is not on nuget.org yet. You install it from a local feed built from its source. Every step is
shown for PowerShell (Windows) and bash (Linux). macOS is not supported in 0.1 and has not been tested.

::: warning On Windows, use PowerShell, not cmd
The Windows commands on this site are written for PowerShell. `cure` itself also works in cmd, but steps
such as `Remove-Item` and `Get-ChildItem` do not. If your prompt starts with `PS`, you are in PowerShell.
:::

## Prerequisites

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

On Debian or Ubuntu the NativeAOT prerequisites are one command. Other distributions have the same
packages under their own names; only Ubuntu 24.04 was tested.

```bash
sudo apt install clang zlib1g-dev
```

::: tip Linux: if the SDK is not in the default location
A .NET tool such as `cure` looks for .NET in `/usr/share/dotnet` (or `/usr/lib/dotnet`). If you
installed the SDK somewhere else, for example with `dotnet-install.sh` into `~/.dotnet`, `cure` stops
with "You must install .NET to run this application". Tell it where .NET is, in your shell profile:

```bash
export DOTNET_ROOT="$HOME/.dotnet"
```

This happened while this page was recorded.
:::

## 1. Build the local feed

In the folder where you keep your projects, get the Cure source and point a variable at it. The rest of
the site uses this variable.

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

The variable lives only in the current terminal. Set it again when you open a new one.

## 2. Install `cure`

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

Open a new terminal so PATH is read again, then:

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

::: tip If `cure` is not recognised
Global tools are installed in `%USERPROFILE%\.dotnet\tools` on Windows and `~/.dotnet/tools` on Linux.
Make sure that folder is on PATH. On Linux:

```bash
export PATH="$PATH:$HOME/.dotnet/tools"
```
:::

## 3. Check the machine

::: code-group

```powershell [PowerShell]
cure doctor
```

```bash [bash]
cure doctor
```

:::

On the machines this tutorial was recorded on:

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

A `[warn]` line does not block you. What has to be `[ ok ]` for this tutorial: the **.NET SDK** and the
**native toolchain** (MSVC on Windows, clang on Linux).

## 4. Make a work folder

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

Every tutorial is done in this folder.

## Language

`cure` speaks English by default. For Indonesian messages:

::: code-group

```powershell [PowerShell]
$env:CURE_LANG = "id"
```

```bash [bash]
export CURE_LANG=id
```

:::

The outputs on this site are the English ones.

## Moving from the old name

Before 26 December 2026 the package was called `dotnet-cure`. Both packages provide the command `cure`,
so remove the old one before step 2:

::: code-group

```powershell [PowerShell]
dotnet tool uninstall --global dotnet-cure
```

```bash [bash]
dotnet tool uninstall --global dotnet-cure
```

:::

Your projects keep working; nothing in them has to change. If you also installed the VS Code extension
under the old name, remove it with `code --uninstall-extension cure-experimental.dotnet-cure`.

## Reinstalling after the Cure source changes

The version stays 0.1.0, so `dotnet tool update` sees no change. Uninstall, then install again:

::: code-group

```powershell [PowerShell]
dotnet tool uninstall --global dotcure
```

```bash [bash]
dotnet tool uninstall --global dotcure
```

:::

Then repeat steps 1 and 2.

For the libraries (`Cure.Async` and the others), NuGet keeps a copy of 0.1.0 in its global cache. After
the libraries are rebuilt, delete the old copy:

::: code-group

```powershell [PowerShell]
Remove-Item "$env:USERPROFILE\.nuget\packages\cure.*" -Recurse -Force
```

```bash [bash]
rm -rf ~/.nuget/packages/cure.*
```

:::

## What was and was not run

Everything on the PowerShell tabs was run on Windows 11 x64. Everything on the bash tabs was run on
Ubuntu 24.04 in WSL, with one difference: there `cure` was installed with `--tool-path` into a folder
instead of `--global`. The `--global` install on Linux is the standard .NET mechanism but was not run
for this page.

Next: [VS Code extension](/start/vscode).
