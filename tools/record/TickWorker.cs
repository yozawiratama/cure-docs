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
