# First API

**Goal:** create an API, build it, test it, and run it. About 5 minutes.

Run every command from your work folder (`C:\work\cure-try` or `~/work/cure-try`), created on the
[install page](/start/install#_4-make-a-work-folder).

::: warning On Windows, use PowerShell, not cmd
The Windows commands on this site are written for PowerShell. `cure` itself also works in cmd, but steps
such as `Remove-Item` and `Get-ChildItem` do not. If your prompt starts with `PS`, you are in PowerShell.
:::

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
Greeting.cs
appsettings.json
cure.json
cure/                      ← owned by Cure: props, targets, CureApp.cs, analyzer configuration, analyzer DLL
tests/Hello.Tests/         ← one test that already passes
```

`Program.cs` is the whole application:

```csharp
var app = CureApp.Build(args);

app.MapGet("/", () => Greeting.For("Hello"));

await app.RunAsync();
```

`Greeting.cs` is the data it returns:

```csharp
namespace Hello;

public record Greeting(string Service, string Status)
{
    public static Greeting For(string service) => new(service, "ok");
}
```

There is no builder, no `using` line, and no JSON registration, because three things happen outside
these two files:

| What | Where it lives | How to take it back |
|---|---|---|
| The host: a slim NativeAOT-compatible builder, health checks, `/health/live` | `cure/CureApp.cs`, plain ASP.NET Core you can read | Write the builder yourself, or pass `CureApp.Build(args, builder => ...)` to add services |
| JSON without reflection: every `record` in the project is registered, with its array and list forms | `obj/.../CureJsonContext.g.cs`, written by `cure` before each compile | Set `<CureJson>false</CureJson>` and write your own `JsonSerializerContext` |
| The `--smoke` mode: start on a random port, call `/health/live`, print `smoke: ok`, exit 0 | `cure/CureApp.cs` | Handle `--smoke` yourself before `RunAsync()` |

The project's own namespace is imported everywhere by one `<Using Include="Hello" />` line in
`Hello.csproj`.

::: warning The build needs the `cure` CLI
Because the JSON registration is written before compilation, a plain `dotnet build` works only where
`cure` is installed. Without it the build stops with `LJS9001`; it never compiles an old result.
:::

In [When NativeAOT refuses](/tutorial/05-refusal) you will see what happens when JSON goes around this.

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

Next: [Creating a feature](/tutorial/generate), or go straight to [Publish NativeAOT](/tutorial/03-publish).
