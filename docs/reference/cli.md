# CLI commands

```text
cure <command> [options]
```

| Command | What it does |
|---|---|
| `cure new <api\|worker\|console> <name>` | Create a new project that builds straight away. `--no-autoimport` creates it with AutoImport off |
| `cure add <name\|package-id>[@version]` | Add a NuGet package. A short name (`Sqlite`) comes from the list that ships with this `cure` version and is printed with its package id; a name with a dot is used as written; a short name not on the list is refused, not sent to NuGet. `--list` shows the short names, `--id` takes a name as an exact package id |
| `cure dev` | Run the application (`dotnet run`) |
| `cure build` | Build the project (`dotnet build`) |
| `cure test` | Run the tests (`dotnet test`) |
| `cure publish --target <rid>` | Native-first publish with a manifest and a size report |
| `cure smoke --publish-dir <dir>` | Smoke-test a publish output in the target environment |
| `cure doctor` | Check the SDK, the native toolchain, and the environment |
| `cure diagnostics` | Build with the strict profile and summarise the findings |
| `cure benchmark` | Run the benchmark project |
| `cure autoimport resolve --rsp <file>` | AutoImport resolution. Called by the build, not by you |
| `cure json resolve --rsp <file>` | Writes the JSON context for the records of an API project. Called by the build, not by you |

## Global options

| Option | Meaning |
|---|---|
| `--help`, `-h` | Help. Also per command: `cure publish --help` |
| `--verbose`, `-v` | Show the SDK commands being run |
| `--version` | Version |

Options that `cure` does not know on `build`, `test`, and `dev` are passed on to `dotnet`, for example
`cure build --no-incremental` or `cure build -p:CureQualityProfile=strict`.

::: tip Quotes around `-p:`
`-p:Name=value` needs no quotes in PowerShell, cmd, or bash. When the value has spaces, use double
quotes: `"-p:Name=two words"`. Single quotes do not work in cmd: it passes them on as ordinary characters.
:::

## Language

Messages are English by default. Set the environment variable `CURE_LANG` to `id` for Indonesian.

::: code-group

```powershell [PowerShell]
$env:CURE_LANG = "id"
```

```bash [bash]
export CURE_LANG=id
```

:::

Only what is printed to the terminal changes. The publish manifest, analyzer messages, and generated
files are always English.

## `cure publish`

Four separate axes. An explicit option wins over `--profile`.

| Axis | Option | Values | Default |
|---|---|---|---|
| Deployment mode | `--mode` | `native`, `self-contained`, `framework-dependent` | `native` |
| Quality | `--quality` | `dev`, `production`, `strict` | `production` |
| Optimization | `--opt` | `size`, `balanced`, `speed` | `balanced` |
| Packaging | `--package` | `dir`, `single-file`, `container` | `dir` |

`--profile <name>` is a bundle: `lean-production`, `lean-native`, `lean-self-contained`,
`lean-framework-dependent`, `lean-dev`, `lean-strict`.

| Option | Meaning |
|---|---|
| `--target <rid>` | **Required.** For example `win-x64`, `linux-x64`, `linux-arm64`, `linux-musl-x64` |
| `--allow-fallback self-contained` | Allow dropping to self-contained when NativeAOT is not possible. Without it the publish fails |
| `--cross` | NativeAOT for another OS. Experimental: only `linux-x64` from a Windows x64 host. Downloads the zig link toolchain from NuGet; the project file is not changed |
| `--ready-to-run` | Startup optimization for the CoreCLR modes. Not for NativeAOT |
| `--trim` | Full trimming for self-contained. An explicit decision |
| `--invariant-globalization` | Drop the ICU data. Changes culture and sorting behaviour |
| `--build-image` | Build the container image with Docker and measure its size |
| `--save-baseline` | Save this build's size as the comparison point |
| `--project <csproj>` | Default: the only `.csproj` in the working folder |
| `--output <dir>` | Default: `artifacts/publish/<rid>/<mode>` |

NativeAOT cannot cross operating systems: a `linux-*` target has to be built on Linux and a `win-*`
target on Windows. `self-contained` can be published for another OS.

## `cure smoke`

```text
cure smoke --publish-dir <dir> [--timeout <seconds>] [-- application arguments]
```

Runs the published executable with the `--smoke` argument and records the result in the manifest. The
environments tried, in order: Docker, WSL (with QEMU when the architecture differs), then the host with
the .NET variables removed.

| Status | Meaning | Exit code |
|---|---|---|
| `passed-clean` | It ran, and the environment is proven to have no .NET | 0 |
| `passed-unclean` | It ran, but the environment has .NET | 0 |
| `not-applicable` | `framework-dependent` needs a runtime by design | 0 |
| `failed` | The application exited with a non-zero code | 7 |
| `not-run` | No suitable environment | 7 |

Your application has to handle `--smoke`: start, prove it is ready, print something, exit 0. The
templates already do: in an API project `CureApp.Build` handles it (it calls `/health/live` and exits
1 when that fails). In a worker project it passes once every hosted service has started.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | success |
| 1 | general failure |
| 2 | wrong usage |
| 3 | not compatible with NativeAOT; no new artifact |
| 4 | target not supported from this host |
| 5 | native toolchain missing |
| 6 | build failed |
| 7 | smoke failed or could not be run |

These codes are stable and safe to use in CI scripts.

`cure build`, `cure test`, and `cure dev` are the exception: they pass on the exit code of the SDK or of
your application. A failed `cure build` exits with 1, the code `dotnet build` returns, not 6.
