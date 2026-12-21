# Layanan latar

**Tujuan:** membangun `Sweeper`, layanan yang menghapus tugas yang sudah selesai setiap beberapa detik:
loop yang punya pemilik, kegagalan yang tidak mengakhirinya, dan berhenti dengan rapi. Sekitar 10 menit.

Kamu butuh API Tasks berjalan di terminal lain (`cure dev` di folder `Tasks`).

## Buat proyek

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

## Tipe dan JSON-nya

Buat `Todo.cs`:

```csharp
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Sweeper;

public sealed record TodoItem(long Id, string Title, bool Done);

[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(List<TodoItem>))]
internal sealed partial class TodoJson : JsonSerializerContext;
```

Layanan ini hanya membaca daftar, jadi satu tipe cukup.

## Worker-nya

Buat `SweepWorker.cs`:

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

Ada tiga keputusan di berkas ini:

- **Loop-nya punya pemilik.** Host menjalankan `ExecuteAsync` dan memberinya `stoppingToken`. Setiap
  penantian dan setiap permintaan membawa token itu, jadi perintah berhenti sampai ke loop di mana pun
  ia sedang berada.
- **Satu putaran gagal bukan akhir.** Kalau API mati, putaran itu dicatat sebagai peringatan dan
  putaran berikutnya mencoba lagi. Exception *lain* adalah bug, dan host worker Cure menghentikan
  proses, bukan membiarkan layanan mati diam-diam.
- **Logging-nya dibangkitkan.** `[LoggerMessage]` membuat compiler menulis kode logging-nya, jadi tidak
  ada pesan yang diurai saat layanan berjalan.

Di `Program.cs`, ganti `TickWorker` menjadi `SweepWorker`:

```csharp
var app = CureApp.Build(args, builder => builder.Services.AddHostedService<SweepWorker>());

await app.RunAsync();
```

## Publish dan jalankan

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

`Sweeper:Seconds` adalah seberapa sering ia berjalan (bawaannya 10; di sini 2 supaya kamu tidak
menunggu), dan `Sweeper:Server` adalah alamat API-nya. Di variabel lingkungan, titik dua ditulis
sebagai dua garis bawah.

Di terminal ketiga, selesaikan satu tugas dengan alat dari
[Alat baris perintah](/id/tutorial/tasks-cli), atau dengan tombol **Done** di halaman. Dalam dua detik
layanan melaporkannya:

```text
info: Sweeper.SweepWorker[548992106]
      removed 1 finished task(s), 3 left
info: Sweeper.SweepWorker[548992106]
      removed 0 finished task(s), 3 left
```

Angkamu bergantung pada isi database-mu.

## Saat API hilang

Hentikan API (Ctrl+C di terminalnya). Layanan tetap hidup:

```text
warn: Sweeper.SweepWorker[645071565]
      cannot reach http://localhost:5000/; will try again
```

Jalankan API lagi, dan baris `removed ...` muncul kembali.

## Hentikan

Tekan Ctrl+C di terminal layanan:

```text
info: Microsoft.Hosting.Lifetime[0]
      Application is shutting down...
```

Loop melihat token itu, keluar lewat `catch (OperationCanceledException)`, dan proses berakhir dengan
kode keluar 0.

## Yang sudah kamu punya

Empat program di sekitar satu kumpulan data: API, halamannya, alat baris perintah, dan sebuah layanan.
Berikutnya: [jendela desktop](/id/tutorial/desktop), yang masih eksperimental.
