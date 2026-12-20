# 1. First API

**Goal:** create an API, build it, test it, and run it. About 5 minutes.

Run every command from your work folder (`C:\work\cure-try` or `~/work/cure-try`), created on the
[install page](/start/install#_4-make-a-work-folder).

## Create the project

::: code-group

```powershell [PowerShell]
cure new api Hello
```

```bash [bash]
cure new api Hello
```

:::

::: code-group

```text [Windows]
info: Project 'Hello' (api) created in C:\work\cure-try\Hello
Next steps:
  cd "C:\work\cure-try\Hello"
  cure dev
  cure publish --target <rid>
```

```text [Linux]
info: Project 'Hello' (api) created in /home/dev/work/cure-try/Hello
Next steps:
  cd "/home/dev/work/cure-try/Hello"
  cure dev
  cure publish --target <rid>
```

:::

On Linux your home folder replaces `/home/dev` in every output on this site.

::: code-group

```powershell [PowerShell]
Set-Location Hello
```

```bash [bash]
cd Hello
```

:::

## Look inside

```text
Hello.csproj
Hello.slnx
Program.cs
Greeter.cs
appsettings.json
cure.json
cure/                      ← owned by Cure: props, analyzer configuration, analyzer DLL
tests/Hello.Tests/         ← one test that already passes
```

`Program.cs` is short and already holds the three decisions that make it pass NativeAOT:

```csharp
// CreateSlimBuilder: a minimal host that is compatible with trimming and NativeAOT.
var builder = WebApplication.CreateSlimBuilder(args);
builder.Services.ConfigureHttpJsonOptions(options =>
    options.SerializerOptions.TypeInfoResolverChain.Insert(0, AppJsonContext.Default));
builder.Services.AddHealthChecks();

var app = builder.Build();

app.MapGet("/", () => Greeter.For("Hello"));
app.MapHealthChecks("/health/live");
```

At the bottom of the file:

```csharp
// JSON serialization through the source generator: no reflection, safe for NativeAOT.
[JsonSerializable(typeof(Greeting))]
internal sealed partial class AppJsonContext : JsonSerializerContext;
```

Remember this `[JsonSerializable]` line. In [tutorial 5](/tutorial/05-refusal) you will break it on
purpose.

There is also a `--smoke` branch: the application starts on a random port, calls its own
`/health/live`, prints `smoke: ok`, and exits. `cure smoke` uses that branch.

## Build

::: code-group

```powershell [PowerShell]
cure build
```

```bash [bash]
cure build
```

:::

```text
Build succeeded.
    0 Warning(s)
    0 Error(s)
```

## Test

::: code-group

```powershell [PowerShell]
cure test
```

```bash [bash]
cure test
```

:::

```text
Passed!  - Failed:     0, Passed:     1, Skipped:     0, Total:     1, Duration: 58 ms - Hello.Tests.dll (net10.0)
```

## Run

::: code-group

```powershell [PowerShell]
cure dev
```

```bash [bash]
cure dev
```

:::

Wait for the line `Now listening on: http://localhost:5000`. Open a second terminal:

::: code-group

```powershell [PowerShell]
(Invoke-WebRequest http://localhost:5000/).Content
```

```bash [bash]
curl http://localhost:5000/
```

:::

```text
{"service":"Hello","status":"ok"}
```

::: code-group

```powershell [PowerShell]
(Invoke-WebRequest http://localhost:5000/health/live).Content
```

```bash [bash]
curl http://localhost:5000/health/live
```

:::

```text
Healthy
```

Go back to the first terminal and press `Ctrl+C` to stop.

## What just happened

- `cure build`, `cure test`, and `cure dev` call `dotnet build`, `dotnet test`, and `dotnet run`. Add
  `--verbose` to see the exact SDK command.
- Plain `dotnet` commands keep working on this project.

Next: [2. Analyzers catch mistakes](/tutorial/02-analyzers).
