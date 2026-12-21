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

- **NativeAOT crosses operating systems in one direction only, and experimentally.** `cure publish --cross`
  builds `linux-x64` (glibc) on a Windows x64 host with the zig link toolchain. The binary was run on
  Ubuntu 24.04. Its symbols cannot be stripped, so it is about 57 MB instead of about 12.5 MB. Every other
  pair, including arm64, musl and macOS, is still refused: build on the target OS.
- **A native binary still depends on the destination OS**: libc, and at run time libicu and OpenSSL.
- **The analyzers are pattern-based.** `CURE1003` and `CURE2001` are heuristics and do not follow flow
  across methods.
- **The generated JSON context follows a convention, not your endpoints.** It registers every `record`
  of an API project and nine built-in types, with their array, `List<T>`, and `IEnumerable<T>` forms.
  Returning anything else from an endpoint is the build error `CURE3002`. The rule cannot see a value
  passed as `object` (`Results.Ok(value)`): that still fails at run time, and `cure smoke` catches it.
  The built-in types add about 0.4 MB to a NativeAOT API binary (12.12 → 12.51 MB, win-x64, one machine).
- **An API project needs the `cure` CLI at build time**, because the JSON context is written before
  compilation. That includes CI and Docker builds.
- **The worker smoke proves start, not work.** It passes once every hosted service has started. A
  background service that throws a moment later is not caught by it.
- **AutoImport** has only the `strict` mode and is not integrated with editors: a name typed since the
  last `cure build` stays underlined until the next one. It does not see code written by source
  generators, does not cover nested types by their short name, and does not use static members of .NET
  itself. It adds about 1.5 to 2 seconds to a build after a source change (measured on the API template);
  a build with nothing changed skips it.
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

## Async numbers

Windows 11, 8 cores, NativeAOT, best of 2–3 runs. Go is 1.26.1. Sources are in the Cure repository under
`benchmarks/async-vs-go`.

| Workload | Go | .NET 10, default | Cure project |
|---|---|---|---|
| 2000 tasks that each block for 50 ms | no equivalent for `time.Sleep` | about 10,000 ms | about 480 ms |
| 2000 tasks that each await a 50 ms delay | 55 ms | 54 ms | same code path |
| 8000 CPU-bound tasks of 1 ms | not measured | 1,078 ms | 1,034 ms |
| 1 million tasks that yield once | 610 ms, 26 MB | 888 ms, 190 MB | not changed by Cure |
| 5 million messages through a channel | 277 ms, 9 MB | 605 ms, 12 MB | not changed by Cure |
| 100,000 tasks asleep for 1 s | 1,297 ms, 863 MB | 1,087 ms, 58 MB | not changed by Cure |

What Cure does: a project uses the .NET thread pool with a floor of 256 threads (set in
`cure/Cure.Quality.props`, overridable with `ThreadPoolMinThreads`), and `CURE1004` rejects the blocking
call in the production profile. What it does not do: make tasks or channels cheaper. Go is still 1.5–2×
faster there.

On Ubuntu 24.04 (WSL) the blocking workload took 12,911 ms with the floor removed and 423–439 ms with
it. HTTP throughput of the template API was compared before and after the thread pool change in three
paired runs (64 connections, 8 seconds): 14,109 → 14,242, 48,597 → 53,229 and 53,977 → 60,640 requests
per second. No drop was seen; the spread between runs is far larger than the difference, so no gain is
claimed either. Start time and idle memory did not change (632 → 626 ms, 24.9 MB). Not measured: Rust's
Tokio, and the other workloads on Linux.

## Waiting for a decision

- The product name and the `Cure.*` namespace.
- Whether the repository gets a remote so CI can run.
- Whether the SDK is updated to close `NU1903`.

## Not checked by a second party

All the evidence above is testing by the builder. There has been no independent review yet.
