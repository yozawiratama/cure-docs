# 7. Worker dengan TaskScope

**Tujuan:** membuat layanan latar, memakai pustaka `Cure.Async` dari feed lokal, dan mem-publish-nya
sebagai NativeAOT. Sekitar 10 menit.

## Buat worker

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

Isi proyeknya: `Ticker.csproj`, `Program.cs`, `TickWorker.cs`, dan `cure.json`. `Program.cs` hanya
menyebut layanan mana yang jalan:

```csharp
var app = CureApp.Build(args, builder => builder.Services.AddHostedService<TickWorker>());

await app.RunAsync();
```

Default host (layanan latar yang gagal menghentikan proses, batas shutdown 15 detik) dan mode `--smoke`
ada di `cure/CureApp.Worker.cs`. Worker tidak punya context JSON yang dihasilkan, jadi `dotnet build`
biasa jalan tanpa CLI `cure`.

## Tambahkan Cure.Async

Templat tidak bergantung pada pustaka Cure. Kamu menambahkannya saat butuh. Karena paketnya ada di feed
lokal, beri tahu NuGet lewat `nuget.config` di proyek ini saja. `CureSrc` adalah variabel dari
[halaman pasang](/id/start/install).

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

## Tulis pekerjaannya

Ganti seluruh isi `TickWorker.cs`:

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

Di VS Code, ketik `cure-taskscope` lalu `Tab` untuk kerangka `TaskScope.Run`.

## Apa yang dijamin TaskScope

`TaskScope.Run` tidak kembali sebelum semua anaknya selesai atau dibatalkan.

- Dua pekerjaan jalan bersamaan.
- Kalau satu gagal, yang lain dibatalkan lewat `ct`, lalu scope melempar `TaskScopeException` yang
  memuat semua kegagalan di `Failures`.
- Kalau `stoppingToken` dibatalkan, anak-anak ikut dibatalkan.
- Tidak ada task yang tertinggal jalan setelah scope keluar.

Bandingkan dengan `_ = Task.Run(...)`: task itu tidak punya pemilik, dan analyzer Cure menandainya
sebagai `CURE1003`.

## Bangun dan jalankan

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

Angka 11 adalah panjang `"stock"` ditambah panjang `"orders"`, muncul setiap 5 detik. Tekan `Ctrl+C`
untuk menghentikan.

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
Main executable:       4.83 MB (5,064,704 B)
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

Statusnya `passed-unclean`, dengan alasan yang sama seperti di tutorial 3.

Worker di bawah 5 MB, API sekitar 12,5 MB. Selisihnya adalah ASP.NET Core.

## Harga TaskScope

`TaskScope` tidak gratis. Pada benchmark mikro Cure, ia 2–3× lebih lambat dan mengalokasikan sekitar 5×
lebih banyak daripada `Task.WhenAll`. Pakai untuk mengatur pekerjaan yang masing-masing memakan
milidetik atau lebih, bukan di lintasan panas yang dipanggil jutaan kali.

## Selesai

Kamu sudah melewati seluruh alur: buat, bangun, tes, analisis, publish native, uji bersih, penolakan
dan fallback, AutoImport, dan pustaka.

Sebelum menilai, baca [Batas dan yang belum terbukti](/id/limits).
