# What is DotCure

DotCure is a developer platform on top of official .NET. It is not a new language, a new runtime, or a
fork. It is one command (`cure`), analyzers, generators, and a publish flow that make the result smaller,
less dependent on an installed runtime, and more strictly checked.

The logo reads `.CURE`, said "dotcure" the way `.NET` is said "dotnet". This version is 0.1, experimental.

## Four directions

| Direction | What it means here |
|---|---|
| **Small** | The size of the whole publish folder is measured and reported per category |
| **Native** | NativeAOT is the default for production; lowering the mode has to be asked for |
| **Safe** | Async, memory, and AOT-compatibility mistakes show up at build time |
| **Portable** | The target (OS, architecture, libc) is always stated; the result is tested in an environment without .NET |

## What you get in 0.1

- **The `cure` CLI**: `new`, `dev`, `build`, `test`, `publish`, `smoke`, `doctor`, `diagnostics`.
- **Three templates**: `api`, `worker`, `console`. All of them pass NativeAOT from the start.
- **Analyzers**: `CURE1001`–`CURE3002`, plus `CURE4001`–`CURE4003` (experimental, opt-in), included in every project made by `cure new`.
- **Gated publish**: zero `IL2xxx`/`IL3xxx` warnings, or it fails.
- **A manifest**, `cure-publish.json`, and a size report for every publish.
- **Libraries**: `Cure.Async` (`TaskScope`, `CureChannel`), `Cure.Memory` (`MemoryBuffer`),
  `Cure.Hosting`, `Cure.AspNetCore`, `Cure.Diagnostics`.
- **AutoImport**: use types and functions of the project and its dependencies without writing `using`. Resolved at build time; two candidates stop the build instead of being guessed. On by default.
- **A [VS Code extension](/start/vscode)**: the editor follows each save without a build, one-click fixes, and a panel that shows how your program fits together.

## Supported systems

| System | State in 0.1 |
|---|---|
| Windows x64 | Built and tested |
| Linux x64 (glibc) | Built and tested, in WSL Ubuntu 24.04 |
| Linux arm64 | Builds; only partly run, in an emulator |
| macOS | **Not supported and not tested.** There are no `osx-*` targets in 0.1 |

Every command on this site is shown for PowerShell and for bash. Pick your shell once on any command
block; the site remembers it.

## Language

`cure` and the extension speak English by default. For Indonesian messages set `CURE_LANG=id`. Text that
is stored or compiled (the publish manifest, analyzer messages, generated files) is English only, so an
artifact does not depend on who built it.

## What is not promised

- Smaller or faster than Rust or Go. Measured in 0.1: Rust wins on size, memory, and throughput.
- That every NuGet package is compatible with NativeAOT.
- One executable for every Linux distribution and every CPU.
- That the analyzers prove the absence of defects.

Details are in [Limits and what is unproven](/limits).

## A project made by `cure new` is still a plain .NET project

`dotnet build`, `dotnet test`, and `dotnet publish` keep working. What Cure adds lives in the `cure/`
folder of the project (props files, analyzer configuration, and the analyzer DLL) and one `cure.json`
file. To leave Cure, replace what your code uses from that folder (`CureApp`, `[Service]`, `[Endpoints]`) with
plain ASP.NET Core code first, then delete both and the imports in the project file.
