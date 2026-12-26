# Limits and what is unproven

This page separates what has been proven from what has not. State as of 23 December 2026.

## Proven

| What | Evidence |
|---|---|
| Build and tests on Windows and Linux | 0 warnings; 422 of 422 tests pass on both |
| End-to-end CLI flow on Windows | 78 of 78 checks, plus 20 for `cure generate` and 57 for `cure upgrade` |
| Publish flow on Linux (WSL) | 31 of 31 checks |
| New projects, front end, `cure dev`, `cure generate` and `cure upgrade` on Linux (WSL) | 54 of 54 checks, with the tool installed from its package |
| NativeAOT `linux-x64` in an environment without .NET | API 12.60 MB and worker 4.64 MB: `passed-clean` |
| Explicit fallback in an environment without .NET | `passed-clean` |
| `cure` installed as a tool, used outside the repository | every tutorial on this site was run that way, on Windows and on Linux |
| The feed script for non-Windows hosts (`eng/pack.sh`) | run on Ubuntu 24.04; the tutorial's Linux tool came from it |
| VS Code extension | 42 checks in VS Code on Windows with an isolated profile, 24 of them next to the C# extension; dialog answers injected by a script |

## Not proven

| What | State |
|---|---|
| **macOS** | Not supported in 0.1: no `osx-*` targets. Nothing has been run on macOS |
| **Full `linux-arm64`** | NativeAOT builds. Only the worker with `--invariant-globalization` ran in an emulator. The API has never run on arm64 |
| **Other Linux distributions, musl** | Only Ubuntu 24.04 (glibc 2.39) in WSL was used |
| **CI** | None. The tests are run by hand |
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
a separate machine. No truly separate machine has been used.

## Open findings

- **Diagnostics carry no help link.** This site has no public address yet, so there is nothing to link to.
  The explanations are in [Diagnostics](/reference/diagnostics).
- **`cure diagnostics`** files `CA1050` under "correctness"; it should be style.
- **A refused publish leaves the earlier valid output in the publish folder.** The old artifact is not
  overwritten, but it is not marked stale either. Whether that is the wanted behaviour is undecided.
- **A fallback publish is written into the `native-aot` folder**, the folder of the mode that was asked
  for, although its content is self-contained. The manifest states the real mode.
- **`cure doctor` on Linux mentions WSL** in its Docker hint. WSL only exists on Windows.

## Limits by design

- **NativeAOT crosses operating systems in one direction only, and experimentally.** `cure publish --cross`
  builds `linux-x64` (glibc) on a Windows x64 host with the zig link toolchain. The binary was run on
  Ubuntu 24.04. Its symbols cannot be stripped, so it is about 57 MB instead of about 12.3 MB (measured before `size` became the default). Every other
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
- **AutoImport** has only the `strict` mode. In VS Code a new name is known a moment after you save; in other
  editors it stays underlined until the next `cure build`. It does not see code written by source
  generators, does not cover nested types by their short name, and does not use static members of .NET
  itself. It adds about 1.5 to 2 seconds to a build after a source change (measured on the API template);
  a build with nothing changed skips it.
- **The VS Code extension** needs the C# extension for IntelliSense and debugging. The architecture map shows
  what is written in the code, not what a package registers while the program runs.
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

These runs used `--opt balanced`. With `size`, the default since, the same program is 10.7 MB.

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

## Front end and live data

Added on 23 December 2026. One machine: Windows 11 x64, Node.js 24.14, npm 11.9.

Proven:

| What | Evidence |
|---|---|
| A Svelte front end, the typed client, and a publication inside one NativeAOT `win-x64` program | 13.60 MB; 15 probes against the running binary: page, hashed asset, client-side route, API, WebSocket to two subscribers |
| The binary refuses what it should | a page on another origin cannot subscribe; `/..%2f..%2fappsettings.json` is 404; a miss under `/api` is 404, not the page |
| A changed C# record fails the front-end build | `CWB9003` in the end-to-end run |
| Without npm the Release build stops | `CWB9001` in the end-to-end run |
| The React template builds and passes its type check | end-to-end run |
| A project without `web/` is not affected | the plain API binary is 13,178,880 bytes before and after, to the byte |

Not proven:

| What | State |
|---|---|
| **`cure publish --cross`** | Not run with a front end. A build on Linux itself was run on 23 December 2026, in WSL |
| **A machine without .NET** | The program ran on the build machine only |
| **Angular, Vue, other frameworks** | Not tried. Only the Svelte and React templates were built |
| **A publication behind a reverse proxy, or with more than one server process** | Not tried. Each process reaches only its own subscribers |
| **Reconnecting after the server restarts, in a real browser** | The client code does it; it was not exercised by a test |
| **Sign-in for a publication** | `Endpoint.RequireAuthorization()` compiles; it was not tried with a real scheme |
| **`web/node_modules` and supply chain** | `npm install` brings 44 packages for Svelte. They are build tools and are not in the program, but they run on the build machine. Not audited |

Costs that were measured:

| What | Number |
|---|---|
| Program size with a front end and a publication | 12.57 MB → 13.60 MB (+1.03 MB; the page itself is 46 KB) |
| Build with nothing changed | 7.3 s → 8.2 s for the template solution (best of three is 7.3 and 7.9) |
| Build after an edit | 13.6 s → 16.5 s, one run each; the machine was busy, so treat it as rough |

### Realtime numbers

1000 subscribers on one machine, then 200 messages sent to all of them: 200,000 deliveries. Median of 3
runs, each on a fresh server. The same Node.js client drives all three servers. The .NET servers ran
with the JIT, not NativeAOT. The script is in the Cure repository under `benchmarks/realtime`.

| Server | Deliveries/second | Time for all | Memory, idle | Memory, after |
|---|---|---|---|---|
| **Cure publication** (plain WebSocket) | 410,737 | 487 ms | 83 MB | 107 MB |
| ASP.NET Core SignalR | 276,532 | 723 ms | 89 MB | 144 MB |
| Node.js with `ws` | 24,053 | 8,315 ms | 125 MB | 129 MB |

Runs of the Cure server ranged from 372,275 to 472,271 per second.

What can be said: on this load a Cure publication delivered about 1.5× as fast as SignalR and held less
memory afterwards. What cannot be said: that either is faster than Node.js in general. The Node.js
server here is the simplest loop over the `ws` clients, and its result is far below what `ws` is known
for, which points at this script or at Windows loopback rather than at Node.js. One machine and one
load shape are not a ranking.

## `cure generate` and registration

Proven on Windows and on Linux (WSL), in `api` (with a Svelte front end), `worker` and `console`: the generated feature builds
under the strict profile without warnings, passes the NativeAOT gate, and works in the native program.

| Not proven, or missing | What that means |
|---|---|
| **Services in a separate library project** | Not registered automatically; register them in `Program.cs` |
| **Desktop** | `model` and `service` only; there is no window to generate |
| **Registrations made by a package that scans** | Cannot be read; a missing dependency is then only a warning |
| **Mapping and validation rules** | Not part of this version |

Cost: about 0.15 s on a build without changes and about 1.1 s after an edit (three runs, small project).
JSON code for a console or worker project adds 0.07 and 0.01 MB in the tutorials.

## `cure upgrade`

Proven on Windows with projects rebuilt from three older versions of Cure (api, worker, console, and an api
with a Svelte front end): each still builds after the upgrade, and a feature from `cure generate` runs in it.

On Linux (WSL) the same was shown for api and worker projects. Not proven: projects whose `cure/` folder or project file was changed heavily by hand.

## Waiting for a decision

- The product name and the `Cure.*` namespace.
- The public address of this site, which the diagnostics will link to.

## Not checked by a second party

All the evidence above is testing by the builder. There has been no independent review yet.
