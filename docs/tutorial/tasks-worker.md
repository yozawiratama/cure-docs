# A background service

**Goal:** build `Sweeper`, a service that removes finished tasks every few seconds: a loop with an
owner, a failure that does not end it, and a clean stop. About 10 minutes.

You need the Tasks API running in another terminal (`cure dev` in the `Tasks` folder).

## Create the project

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
cure new worker Sweeper
Set-Location Sweeper
Remove-Item TickWorker.cs
```

```bash [bash]
cd ~/work/cure-try
cure new worker Sweeper
cd Sweeper
rm TickWorker.cs
```

:::

## The type and its JSON

Create `Todo.cs`:

```csharp
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Sweeper;

public sealed record TodoItem(long Id, string Title, bool Done);

[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(List<TodoItem>))]
internal sealed partial class TodoJson : JsonSerializerContext;
```

The service only reads the list, so one type is enough.

## The worker

Create `SweepWorker.cs`:

```csharp
using System.Net.Http.Json;

namespace Sweeper;

/// <summary>Removes finished tasks from the Tasks API, once every few seconds.</summary>
public sealed partial class SweepWorker(ILogger<SweepWorker> logger, IConfiguration configuration) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var server = new Uri(configuration["Sweeper:Server"] ?? "http://localhost:5000");
        var every = TimeSpan.FromSeconds(configuration.GetValue("Sweeper:Seconds", 10));

        using var http = new HttpClient { BaseAddress = server, Timeout = TimeSpan.FromSeconds(5) };
        using var timer = new PeriodicTimer(every);
        try
        {
            do
            {
                await SweepAsync(http, stoppingToken);
            }
            while (await timer.WaitForNextTickAsync(stoppingToken));
        }
        catch (OperationCanceledException)
        {
            // Stopped because the host is shutting down: not a failure.
        }
    }

    private async Task SweepAsync(HttpClient http, CancellationToken stoppingToken)
    {
        try
        {
            var items = await http.GetFromJsonAsync("/tasks", TodoJson.Default.ListTodoItem, stoppingToken) ?? [];
            int removed = 0;
            foreach (var item in items.Where(item => item.Done))
            {
                using var response = await http.DeleteAsync(new Uri($"/tasks/{item.Id}", UriKind.Relative), stoppingToken);
                if (response.IsSuccessStatusCode) removed++;
            }
            LogSwept(logger, removed, items.Count - removed);
        }
        catch (Exception ex) when (ex is HttpRequestException || (ex is TaskCanceledException && !stoppingToken.IsCancellationRequested))
        {
            // One failed round must not end the service: report it and try again next time.
            LogUnreachable(logger, http.BaseAddress);
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "removed {Removed} finished task(s), {Left} left")]
    private static partial void LogSwept(ILogger logger, int removed, int left);

    [LoggerMessage(Level = LogLevel.Warning, Message = "cannot reach {Server}; will try again")]
    private static partial void LogUnreachable(ILogger logger, Uri? server);
}
```

Three decisions are in this file:

- **The loop has an owner.** The host starts `ExecuteAsync` and hands it `stoppingToken`. Every wait
  and every request takes that token, so a stop reaches the loop wherever it is.
- **One bad round is not the end.** If the API is down, the round is logged as a warning and the next
  one tries again. Any *other* exception is a bug, and Cure's worker host stops the process instead of
  letting the service die silently.
- **Logging is generated.** `[LoggerMessage]` makes the compiler write the logging code, so no message
  is parsed while the service runs.

In `Program.cs`, change `TickWorker` to `SweepWorker`:

```csharp
var app = CureApp.Build(args, builder => builder.Services.AddHostedService<SweepWorker>());

await app.RunAsync();
```

## Publish and run

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
$env:Sweeper__Seconds = "2"
.\artifacts\publish\win-x64\native-aot\Sweeper.exe
```

```bash [bash]
cure publish --target linux-x64
Sweeper__Seconds=2 ./artifacts/publish/linux-x64/native-aot/Sweeper
```

:::

::: code-group

```text [Windows]
Main executable:       7.30 MB (7,656,448 B)
```

```text [Linux]
Main executable:       7.81 MB (8,188,336 B)
```

:::

`Sweeper:Seconds` is how often it runs (10 by default; 2 here so you do not wait), and
`Sweeper:Server` is where the API is. In an environment variable the colon is written as two
underscores.

In a third terminal, finish a task with the tool from [A command-line tool](/tutorial/tasks-cli), or
with the **Done** button on the page. Within two seconds the service reports it:

```text
info: Sweeper.SweepWorker[548992106]
      removed 1 finished task(s), 3 left
info: Sweeper.SweepWorker[548992106]
      removed 0 finished task(s), 3 left
```

Your counts depend on what is in your database.

## When the API goes away

Stop the API (Ctrl+C in its terminal). The service stays up:

```text
warn: Sweeper.SweepWorker[645071565]
      cannot reach http://localhost:5000/; will try again
```

Start the API again and the `removed ...` lines come back.

## Stop it

Press Ctrl+C in the service's terminal:

```text
info: Microsoft.Hosting.Lifetime[0]
      Application is shutting down...
```

The loop sees the token, leaves through the `catch (OperationCanceledException)`, and the process ends
with exit code 0.

## What you have

Four programs around one set of data: the API, its page, a command-line tool, and a service. Next:
[a desktop window](/tutorial/desktop), which is still experimental.
