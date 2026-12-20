# 7. Worker with TaskScope

**Goal:** create a background service, use the `Cure.Async` library from the local feed, and publish it
as NativeAOT. About 10 minutes.

## Create the worker

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
```

```bash [bash]
cd ~/work/cure-try
```

:::

::: code-group

```powershell [PowerShell]
cure new worker Ticker
```

```bash [bash]
cure new worker Ticker
```

:::

::: code-group

```powershell [PowerShell]
Set-Location Ticker
```

```bash [bash]
cd Ticker
```

:::

The project holds `Ticker.csproj`, `Program.cs`, `TickWorker.cs`, and `cure.json`. `Program.cs` only says
which services run:

```csharp
var app = CureApp.Build(args, builder => builder.Services.AddHostedService<TickWorker>());

await app.RunAsync();
```

The host defaults (a failing background service stops the process, a 15-second shutdown) and the
`--smoke` mode live in `cure/CureApp.Worker.cs`. A worker has no generated JSON context, so a plain
`dotnet build` works without the `cure` CLI.

## Add Cure.Async

The templates do not depend on the Cure libraries. You add one when you need it. Because the package
lives in the local feed, tell NuGet about it through a `nuget.config` for this project only. `CureSrc`
is the variable from the [install page](/start/install).

::: code-group

```powershell [PowerShell]
dotnet new nugetconfig
```

```bash [bash]
dotnet new nugetconfig
```

:::

::: code-group

```powershell [PowerShell]
dotnet nuget add source "$CureSrc\artifacts\feed" --name cure-local --configfile nuget.config
```

```bash [bash]
dotnet nuget add source "$CURE_SRC/artifacts/feed" --name cure-local --configfile nuget.config
```

:::

```text
Package source with Name: cure-local added successfully.
```

::: code-group

```powershell [PowerShell]
dotnet add Ticker.csproj package Cure.Async --version 0.1.0
```

```bash [bash]
dotnet add Ticker.csproj package Cure.Async --version 0.1.0
```

:::

```text
info : Package 'Cure.Async' is compatible with all the specified frameworks in project 'Ticker.csproj'.
info : PackageReference for package 'Cure.Async' version '0.1.0' added to file ...
```

## Write the work

Replace the whole content of `TickWorker.cs`:

```csharp
using Cure.Async;

namespace Ticker;

public sealed class TickWorker(ILogger<TickWorker> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(5));
        try
        {
            do
            {
                var total = await TaskScope.Run(async scope =>
                {
                    var a = scope.Spawn(ct => CountAsync("stock", 100, ct));
                    var b = scope.Spawn(ct => CountAsync("orders", 200, ct));
                    return await a + await b;
                }, cancellationToken: stoppingToken);

                logger.LogInformation("total: {Total}", total);
            }
            while (await timer.WaitForNextTickAsync(stoppingToken));
        }
        catch (OperationCanceledException)
        {
            // Stopped because the host is shutting down: not a failure.
        }
    }

    private static async Task<int> CountAsync(string name, int delayMs, CancellationToken ct)
    {
        await Task.Delay(delayMs, ct);
        return name.Length;
    }
}
```

In VS Code, type `cure-taskscope` and press `Tab` for a `TaskScope.Run` skeleton.

## What TaskScope guarantees

`TaskScope.Run` does not return before all of its children have finished or been cancelled.

- The two jobs run at the same time.
- If one fails, the other is cancelled through `ct`, and the scope throws a `TaskScopeException` that
  holds every failure in `Failures`.
- If `stoppingToken` is cancelled, the children are cancelled too.
- No task is left running after the scope exits.

Compare that with `_ = Task.Run(...)`: that task has no owner, and the Cure analyzer flags it as
`CURE1003`.

## Build and run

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

::: code-group

```powershell [PowerShell]
cure dev
```

```bash [bash]
cure dev
```

:::

```text
info: Ticker.TickWorker[0]
      total: 11
info: Ticker.TickWorker[0]
      total: 11
```

The number 11 is the length of `"stock"` plus the length of `"orders"`, printed every 5 seconds. Press
`Ctrl+C` to stop.

## Publish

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
Mode:        native-aot
Main executable:       4.77 MB (4,999,168 B)
```

```text [Linux]
Mode:        native-aot
Main executable:       4.59 MB (4,812,912 B)
```

:::

::: code-group

```powershell [PowerShell]
cure smoke --publish-dir artifacts\publish\win-x64\native-aot
```

```bash [bash]
cure smoke --publish-dir artifacts/publish/linux-x64/native-aot
```

:::

The status is `passed-unclean`, for the same reason as in tutorial 3.

The worker is under 5 MB and the API about 12.5 MB. The difference is ASP.NET Core.

## The price of TaskScope

`TaskScope` is not free. In Cure's micro-benchmark it is 2–3× slower and allocates about 5× more than
`Task.WhenAll`. Use it to organise work where each piece takes a millisecond or more, not on a hot path
called millions of times.

## Done

You have walked the whole flow: create, build, test, analyse, publish native, clean test, refusal and
fallback, AutoImport, and a library.

Before you judge it, read [Limits and what is unproven](/limits).
