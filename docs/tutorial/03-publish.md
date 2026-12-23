# Publish NativeAOT

**Goal:** produce a native executable, read its size report, and test it. About 8 minutes; the first
publish takes 1–2 minutes.

## The target has to be named

::: code-group

```powershell [PowerShell]
cure publish
```

```bash [bash]
cure publish
```

:::

::: code-group

```text [Windows]
error: --target is required; the deployment target is never inferred from the build machine.
  next step: example: cure publish --target linux-x64 (this host: win-x64).
```

```text [Linux]
error: --target is required; the deployment target is never inferred from the build machine.
  next step: example: cure publish --target linux-x64 (this host: linux-x64).
```

:::

Exit code 2. Cure does not guess the target: OS, architecture, and libc have to be stated.

## Publish

Publish for the system you are on. NativeAOT cannot cross operating systems; that is the subject of
[Clean-machine test](/tutorial/04-clean-machine).

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
```

```bash [bash]
cure publish --target linux-x64
```

:::

::: code-group

```text [Windows]
info: Publishing native-aot for win-x64 ...

CURE PUBLISH ANALYSIS (all sizes: measured from the publish directory)

Application: Hello
Target:      win-x64
Mode:        native-aot
Runtime:     no .NET Runtime/CoreCLR/JIT; native OS dependencies may remain

Main executable:       12.57 MB (13,178,880 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   54.07 MB (56,700,928 B)
Other files:           298 B (298 B)
-----------------------------------------------
Total publish output:  66.64 MB (69,880,090 B)  [5 files]

ReadyToRun:            disabled
Self-contained:        not applicable (NativeAOT)
NativeAOT:             enabled
Trimming:              full (inherent to NativeAOT; guarded by the zero-warning gate)
Optimization policy:   balanced

Warnings:
- Native library dependencies could not be discovered automatically on this host.
```

```text [Linux]
info: Publishing native-aot for linux-x64 ...

CURE PUBLISH ANALYSIS (all sizes: measured from the publish directory)

Application: Hello
Target:      linux-x64
Mode:        native-aot
Runtime:     no .NET Runtime/CoreCLR/JIT; native OS dependencies may remain

Main executable:       12.57 MB (13,183,224 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   25.62 MB (26,868,544 B)
Other files:           298 B (298 B)
-----------------------------------------------
Total publish output:  38.20 MB (40,052,066 B)  [5 files]

ReadyToRun:            disabled
Self-contained:        not applicable (NativeAOT)
NativeAOT:             enabled
Trimming:              full (inherent to NativeAOT; guarded by the zero-warning gate)
Optimization policy:   balanced

Warnings:
- OS dependency: libicu MUST be present on the target: without it the application stops at startup. ...
- OS dependency: OpenSSL (libssl) MUST be present on the target when the application uses cryptography, hashing, HTTPS, or TLS: ...
```

:::

::: warning The NU1903 warning
With an older SDK such as 10.0.103, every NativeAOT publish prints `warning NU1903` about
`Microsoft.DotNet.ILCompiler` 10.0.3. It is a NuGet security advisory for a package the SDK brings, not
for your code. Update the .NET SDK: with 10.0.405 the warning is gone.
:::

## Read the report

- **Mode: native-aot.** No CoreCLR, no JIT.
- **Main executable, about 12.5 MB.** This is what you ship.
- **Symbols.** Debug files (`.pdb` on Windows, `.dbg` on Linux). They do not need to go to the server.
- **Total.** Cure reports the whole folder, not just the executable, so the number does not mislead.
- **Warnings** are honest about the limits. On Windows, Cure cannot list the native libraries the
  executable needs. On Linux it names two libraries the target machine must have; more on that in
  [Clean-machine test](/tutorial/04-clean-machine#what-the-linux-target-machine-needs).

## Look at the result

::: code-group

```powershell [PowerShell]
Get-ChildItem artifacts\publish\win-x64\native-aot
```

```bash [bash]
ls -l artifacts/publish/linux-x64/native-aot
```

:::

::: code-group

```text [Windows]
         119  appsettings.json
       2,890  cure-publish.json
         110  cure.json
  13,178,880  Hello.exe
  56,700,928  Hello.pdb
          53  Hello.staticwebassets.endpoints.json
```

```text [Linux]
-rwxr-xr-x 1 dev dev 13183224 Dec 20 20:28 Hello
-rwxr-xr-x 1 dev dev 26868544 Dec 20 20:28 Hello.dbg
-rw-r--r-- 1 dev dev       53 Dec 20 20:28 Hello.staticwebassets.endpoints.json
-rw-r--r-- 1 dev dev      127 Dec 20 20:27 appsettings.json
-rw-r--r-- 1 dev dev     3359 Dec 20 20:28 cure-publish.json
-rw-r--r-- 1 dev dev      118 Dec 20 20:27 cure.json
```

:::

Not a single `.dll`. Run it directly:

::: code-group

```powershell [PowerShell]
.\artifacts\publish\win-x64\native-aot\Hello.exe --smoke
```

```bash [bash]
./artifacts/publish/linux-x64/native-aot/Hello --smoke
```

:::

```text
info: Microsoft.Hosting.Lifetime[14]
      Now listening on: http://127.0.0.1:37031
info: Microsoft.Hosting.Lifetime[0]
      Application started. Press Ctrl+C to shut down.
info: Microsoft.Hosting.Lifetime[0]
      Application is shutting down...
smoke: ok
```

The port is random, so your number will differ.

## Smoke test

::: code-group

```powershell [PowerShell]
cure smoke --publish-dir artifacts\publish\win-x64\native-aot
```

```bash [bash]
cure smoke --publish-dir artifacts/publish/linux-x64/native-aot
```

:::

```text
warning: The application ran, but the test environment is NOT proven clean: host (.NET variables removed). this host has the .NET SDK installed; it is not a clean machine, only a process without .NET variables.
```

The exit code is 0 and the status is `passed-unclean`. The application runs, but Cure refuses to call
the environment clean, because this machine has the .NET SDK. `passed-clean` is given only when the
environment is proven to have no .NET. That is what [Clean-machine test](/tutorial/04-clean-machine) is about.

## The manifest

Every publish writes `cure-publish.json` next to the executable. It is the deployment contract: the
target, the mode, what the destination machine needs, the list of files with size and SHA-256, and the
smoke-test result.

::: code-group

```powershell [PowerShell]
Get-Content artifacts\publish\win-x64\native-aot\cure-publish.json | Select-Object -First 24
```

```bash [bash]
head -n 24 artifacts/publish/linux-x64/native-aot/cure-publish.json
```

:::

In VS Code: right-click `cure-publish.json` → **Show publish report**.

Each key is explained in [Publish manifest](/reference/manifest).

## Save a size baseline

::: code-group

```powershell [PowerShell]
cure publish --target win-x64 --save-baseline
```

```bash [bash]
cure publish --target linux-x64 --save-baseline
```

:::

The next publish shows the difference against this number, so a size increase is visible when it
happens.

Next: [A larger API: a task list](/tutorial/tasks-api).
