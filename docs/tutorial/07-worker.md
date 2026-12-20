# 7. Worker dengan TaskScope

**Tujuan:** membuat layanan latar, memakai pustaka `Cure.Async` dari feed lokal, dan mem-publish-nya
sebagai NativeAOT. Sekitar 10 menit.

## Buat worker

```powershell
Set-Location C:\kerja\cure-coba
```

```powershell
cure new worker Pekerja
```

```powershell
Set-Location Pekerja
```

Isi proyeknya: `Pekerja.csproj`, `Program.cs`, `TickWorker.cs`, `cure.json`.

## Tambahkan Cure.Async

Templat tidak bergantung pada pustaka Cure. Kamu menambahkannya saat butuh. Karena paketnya ada di feed
lokal, beri tahu NuGet lewat `nuget.config` di proyek ini saja:

```powershell
dotnet new nugetconfig
```

```powershell
dotnet nuget add source "C:\path\to\dotnet-cure\src\artifacts\feed" --name cure-lokal --configfile nuget.config
```

```text
Package source with Name: cure-lokal added successfully.
```

```powershell
dotnet add Pekerja.csproj package Cure.Async --version 0.1.0
```

```text
info : Adding PackageReference for package 'Cure.Async' into project 'Pekerja.csproj'.
info : Installed Cure.Async 0.1.0 from C:\path\to\dotnet-cure\src\artifacts\feed ...
```

## Tulis pekerjaannya

Ganti seluruh isi `TickWorker.cs`:

```csharp
using Cure.Async;

namespace Pekerja;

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
                    var a = scope.Spawn(ct => HitungAsync("stok", 100, ct));
                    var b = scope.Spawn(ct => HitungAsync("pesanan", 200, ct));
                    return await a + await b;
                }, cancellationToken: stoppingToken);

                logger.LogInformation("total: {Total}", total);
            }
            while (await timer.WaitForNextTickAsync(stoppingToken));
        }
        catch (OperationCanceledException)
        {
            // Berhenti karena host dimatikan: bukan kegagalan.
        }
    }

    private static async Task<int> HitungAsync(string nama, int jedaMs, CancellationToken ct)
    {
        await Task.Delay(jedaMs, ct);
        return nama.Length;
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

```powershell
cure build
```

```text
Build succeeded.
    0 Warning(s)
    0 Error(s)
```

```powershell
cure dev
```

```text
info: Pekerja.TickWorker[0]
      total: 11
info: Pekerja.TickWorker[0]
      total: 11
```

Angka 11 adalah panjang `"stok"` ditambah panjang `"pesanan"`, muncul setiap 5 detik. Tekan `Ctrl+C`
untuk menghentikan.

## Publish

```powershell
cure publish --target win-x64
```

```text
Mode:        native-aot
Main executable:       4.77 MB (4,997,120 B)
```

```powershell
cure smoke --publish-dir artifacts\publish\win-x64\native-aot
```

Statusnya `passed-unclean`, dengan alasan yang sama seperti di tutorial 3.

Worker 4,77 MB, API 12,09 MB. Selisihnya adalah ASP.NET Core.

## Harga TaskScope

`TaskScope` tidak gratis. Pada benchmark mikro Cure, ia 2–3× lebih lambat dan mengalokasikan sekitar 5×
lebih banyak daripada `Task.WhenAll`. Pakai untuk mengatur pekerjaan yang masing-masing memakan
milidetik atau lebih, bukan di lintasan panas yang dipanggil jutaan kali.

## Selesai

Kamu sudah melewati seluruh alur: buat, bangun, tes, analisis, publish native, uji bersih, penolakan
dan fallback, AutoImport, dan pustaka.

Sebelum menilai, baca [Batas dan yang belum terbukti](/batas).
