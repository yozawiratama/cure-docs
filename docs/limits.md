# Limits and what is unproven

This page separates what has been proven from what has not. State as of 20 December 2026.

The source of truth is `STATUS.md` in the Cure repository. If this page and STATUS disagree, STATUS is
right.

## Proven

| What | Evidence |
|---|---|
| Build and tests on Windows and Linux | 0 warnings; 114 of 114 tests pass on both |
| End-to-end CLI flow on Windows | 40 of 40 checks |
| Publish flow on Linux (WSL) | 26 of 26 checks |
| NativeAOT `linux-x64` in an environment without .NET | API 12.60 MB and worker 4.64 MB: `passed-clean` |
| Explicit fallback in an environment without .NET | `passed-clean` |
| `cure` installed as a tool, used outside the repository | every tutorial on this site was run that way, on Windows and on Linux |
| The feed script for non-Windows hosts (`eng/pack.sh`) | run on Ubuntu 24.04; the tutorial's Linux tool came from it |
| VS Code extension | 18 checks in VS Code 1.151 on Windows with an isolated profile; dialog answers injected by a script |

## Not proven

| What | State |
|---|---|
| **macOS** | Not supported in 0.1: no `osx-*` targets. Nothing has been run on macOS |
| **Full `linux-arm64`** | NativeAOT builds. Only the worker with `--invariant-globalization` ran in an emulator. The API has never run on arm64 |
| **Other Linux distributions, musl** | Only Ubuntu 24.04 (glibc 2.39) in WSL was used |
| **CI** | The workflow file is written and has never run. The repository has no remote |
| **`win-x64` on a machine without .NET** | Only `passed-unclean` |
| **The Docker path of `cure smoke`** | Docker was not available on the test machine |
| **Container image** | The Dockerfile is generated; the image has never been built |
| **VS Code extension on Linux or macOS** | Run on Windows only. The Indonesian display path is covered by unit tests only |
| **`Ctrl+C` on `cure dev`** | Stopping was not proven by a script on either system; it has to be tried by hand |
| **Startup time** | Not measured in a valid way |
| **The tutorial on another machine** | Recorded on one Windows 11 x64 machine and its WSL distribution |

## What "clean" means in the Linux evidence

The test ran as an ordinary WSL user, with no `dotnet` on PATH and no system .NET folders. The build SDK
is in the same distribution, in a folder only root can read. That is separation by file permissions, not
a separate machine. A truly separate machine only exists through CI.

## Open findings

- **The `NU1903` security warning.** NuGet reports a high-severity vulnerability in
  `Microsoft.DotNet.ILCompiler` 10.0.3, which SDK 10.0.103 brings. It appears on every NativeAOT publish.
  Closing it means updating the SDK.
- **Diagnostic help links** are still `https://example.invalid/...`.
- **`cure diagnostics`** files `CA1050` under "correctness"; it should be style.
- **A refused publish leaves the earlier valid output in the publish folder.** The old artifact is not
  overwritten, but it is not marked stale either. Whether that is the wanted behaviour is undecided.
- **A fallback publish is written into the `native-aot` folder**, the folder of the mode that was asked
  for, although its content is self-contained. The manifest states the real mode.
- **`cure doctor` on Linux mentions WSL** in its Docker hint. WSL only exists on Windows.

## Limits by design

- **NativeAOT cannot cross operating systems.** `linux-*` targets are built on Linux, `win-*` on Windows.
- **A native binary still depends on the destination OS**: libc, and at run time libicu and OpenSSL.
- **The analyzers are pattern-based.** `CURE1003` and `CURE2001` are heuristics and do not follow flow
  across methods.
- **The generated JSON context follows a convention, not your endpoints.** It registers every `record`
  of an API project and nine built-in types, with their array, `List<T>`, and `IEnumerable<T>` forms.
  Returning anything else from an endpoint is the build error `CURE3002`. The rule cannot see a value
  passed as `object` (`Results.Ok(value)`): that still fails at run time, and `cure smoke` catches it.
  The built-in types add about 0.4 MB to a NativeAOT API binary (12.71 → 13.11 MB, win-x64, one machine).
- **An API project needs the `cure` CLI at build time**, because the JSON context is written before
  compilation. That includes CI and Docker builds.
- **The worker smoke proves start, not work.** It passes once every hosted service has started. A
  background service that throws a moment later is not caught by it.
- **AutoImport** covers static members only, has only the `strict` mode, and is not integrated with
  editors.
- **The VS Code extension** gives no IntelliSense or debugging.
- **Language.** Terminal messages are English or Indonesian (`CURE_LANG=id`). Manifests, analyzer and
  AutoImport diagnostics, and library exception messages are English only.

## Performance numbers

One machine, 64 connections, 10 seconds, median of 3 runs. Run-to-run variation was 19–34%, so small
differences mean nothing.

| | Requests/second | p99 | Memory | Deploy size |
|---|---|---|---|---|
| Rust | 39,449 | 4.13 ms | 9.4 MB | 0.95 MB |
| **Cure, NativeAOT** | 28,794 | 7.55 ms | 28.4 MB | 12.5 MB |
| .NET, JIT | 25,939 | 4.55 ms | 57.2 MB | 105.5 MB |
| .NET, plain NativeAOT | 23,919 | 6.68 ms | 29.1 MB | not measured |
| Go | 19,362 | 13.34 ms | 20.7 MB | 5.81 MB |

What can be said: Cure adds no load on top of plain .NET NativeAOT, and uses about half the memory of
.NET JIT. What cannot be said: on par with Rust. Rust wins on all three measures.

The Cure libraries have their own price: `TaskScope` is 2–3× slower and allocates about 5× more than
`Task.WhenAll`; `MemoryBuffer` is about 2.2× slower than using `ArrayPool` directly.

## Waiting for a decision

- The product name and the `Cure.*` namespace.
- Whether the repository gets a remote so CI can run.
- Whether the SDK is updated to close `NU1903`.

## Not checked by a second party

All the evidence above is testing by the builder. There has been no independent review yet.
