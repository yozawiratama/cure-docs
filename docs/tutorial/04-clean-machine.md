# Clean-machine test

**Goal:** understand what NativeAOT cannot do across operating systems, and get the `passed-clean`
status: the application runs in an environment proven to have no .NET. About 8 minutes.

The two shells take different roads here, because a developer machine always has the .NET SDK and is
therefore never "clean" by itself.

## NativeAOT does not cross operating systems by itself

Ask for the *other* operating system:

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

Exit code 4. This is a NativeAOT limit, not a Cure one. Cure refuses before the build starts and names
the ways out.

### Experimental: a Linux binary from Windows

On a Windows x64 host there is a third way, for `linux-x64` only. It has to be asked for:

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

The .NET compiler still produces the code; only the last step, linking, is done by the zig toolchain,
which Cure downloads from NuGet for this publish. Your project file is not changed, and the manifest
records the toolchain under `crossToolchain`. Check it the same way as any other build:

```powershell
cure smoke --publish-dir artifacts\publish\linux-x64\native-aot
```

```text
info: PASSED in a clean environment: wsl
```

The price: the symbols cannot be stripped by this toolchain, so the file is about 57 MB where a build
made on Linux is about 12.3 MB. Other targets (arm64, musl, macOS) and other hosts are still refused.

## The first way out: self-contained for the other OS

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

Not much larger than "Publish NativeAOT", and it needs no .NET Runtime on the target either. The difference
is that this one carries its own runtime inside: it uses about twice the memory while running.

A self-contained program made with plain `dotnet publish` is about 105 MB in more than 330 files. Cure leaves out what nothing
reaches (trimming), then packs the rest into one compressed file.

::: warning Some libraries break when trimmed
A library that looks up its own code by name at run time may lose that code. The build warns about it, and
Cure turns that warning into a refusal with exit code 3. `--no-trim` keeps all of .NET: about 48 MB,
still one file. `--no-trim --package dir` gives the full folder.
:::

## Test it where there is no .NET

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

**On Windows with WSL** the status is `passed-clean`. Cure first checks that the WSL distribution has no
`dotnet` on PATH and no `/usr/share/dotnet` or `/usr/lib/dotnet`, and only then runs the application
there. Without WSL and without Docker there is no place to run a Linux build, so expect the "could not
be run" answer shown on the Linux tab (that case was not run for this tutorial).

A sleeping WSL has to start first, so Cure waits up to 90 seconds for it. If WSL is installed but does not
answer, the message says that, with the reason WSL gave. Run `wsl -e true` until it works, then try again.

**On Linux** the status is `not-run`, exit code 7. A Linux machine cannot run a Windows executable, and
Cure says so instead of pretending. The Windows build has to be tested on Windows.

Look at the record in the manifest:

::: code-group

```powershell [PowerShell]
(Get-Content artifacts\publish\linux-x64\self-contained\cure-publish.json -Raw | ConvertFrom-Json).cleanEnvironmentTest
```

```bash [bash]
grep -A 5 cleanEnvironmentTest artifacts/publish/win-x64/self-contained/cure-publish.json
```

:::

## The second way out: build NativeAOT on the target OS

NativeAOT for Linux has to be built on Linux, and NativeAOT for Windows on Windows. The command is
exactly the same on both:

```text
cure publish --target <the rid of the machine you are on>
```

That is what you did in "Publish NativeAOT". On Linux the build needs the .NET SDK, `clang`, and `zlib1g-dev`.

## Getting `passed-clean` for a Linux build

In "Publish NativeAOT", `cure smoke` on your own machine answered `passed-unclean`, and that was correct: the
machine has the SDK. To prove the Linux build runs without .NET, the test has to happen somewhere
without .NET. `cure smoke` tries, in this order:

1. **Docker.** With Docker running, the publish folder is run in a container that has no .NET.
2. **WSL**, when the host is Windows.
3. **The host itself**, with the .NET variables removed. This can only ever be `passed-unclean` on a
   machine that has the SDK.

::: warning What has and has not been run here
The WSL path was run for this tutorial. The Docker path was **not**: Docker was not available on the
machine these outputs were recorded on. For Cure's reference applications, a NativeAOT `linux-x64` build
was proven `passed-clean` on 20 December 2026 by running it as a Linux user that cannot reach any .NET
installation: API 12.60 MB, worker 4.64 MB.
:::

::: warning The "clean" trap
If the .NET SDK is installed in the same WSL distribution or the same machine where the test runs,
`cure smoke` reports `passed-unclean`, and it is right. Keep the builder apart from the test place:
another distribution, a container, or CI.
:::

## What the Linux target machine needs

A NativeAOT binary still depends on its operating system. The manifest records this under
`externalAssumptions`:

- **libicu** must be present, unless you publish with `--invariant-globalization`. Without it the
  application stops at startup.
- **OpenSSL (libssl)** must be present when the application uses cryptography, hashing, HTTPS, or TLS.
- **glibc** at least as new as on the build machine.

The first two are loaded at run time, so `ldd` does not show them. Cure states them in the publish
report because it was caught by this itself.

Next: [When NativeAOT refuses](/tutorial/05-refusal).
