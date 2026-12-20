# 4. Clean-machine test

**Goal:** understand what NativeAOT cannot do across operating systems, and get the `passed-clean`
status: the application runs in an environment proven to have no .NET. About 8 minutes.

The two shells take different roads here, because a developer machine always has the .NET SDK and is
therefore never "clean" by itself.

## NativeAOT cannot cross operating systems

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
  next step: run the same publish inside WSL or on Linux CI, or choose --mode self-contained (CoreCLR can be published across operating systems).
```

```text [Linux]
error: NativeAOT does not support compiling across operating systems: host 'linux-x64' cannot produce target 'win-x64'.
  next step: run the publish on a win host, or choose --mode self-contained.
```

:::

Exit code 4. This is a NativeAOT limit, not a Cure one. Cure refuses before the build starts and names
the two ways out.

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

Compare with tutorial 3: about 12.5 MB in one file against about 105 MB in more than 330 files. Neither
needs a .NET Runtime on the target. The difference is that this one carries its own runtime.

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

That is what you did in tutorial 3. On Linux the build needs the .NET SDK, `clang`, and `zlib1g-dev`.

## Getting `passed-clean` for a Linux build

In tutorial 3, `cure smoke` on your own machine answered `passed-unclean`, and that was correct: the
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

Next: [5. When NativeAOT refuses](/tutorial/05-refusal).
