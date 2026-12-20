# 1. API pertama

**Tujuan:** membuat API, membangunnya, mengetesnya, dan menjalankannya. Sekitar 5 menit.

Semua perintah dijalankan dari `C:\kerja\cure-coba`.

## Buat proyek

```powershell
cure new api Halo
```

```text
info: Proyek 'Halo' (api) dibuat di C:\kerja\cure-coba\Halo
Langkah berikutnya:
  cd "C:\kerja\cure-coba\Halo"
  cure dev
  cure publish --target <rid>
```

```powershell
Set-Location Halo
```

## Lihat isinya

```text
Halo.csproj
Halo.slnx
Program.cs
Greeter.cs
appsettings.json
cure.json
cure\                      ← milik Cure: props, konfigurasi analyzer, DLL analyzer
tests\Halo.Tests\          ← satu tes yang sudah lulus
```

`Program.cs` pendek dan sudah memuat tiga keputusan yang membuatnya lolos NativeAOT:

```csharp
// CreateSlimBuilder: host minimal yang kompatibel dengan trimming dan NativeAOT.
var builder = WebApplication.CreateSlimBuilder(args);
builder.Services.ConfigureHttpJsonOptions(options =>
    options.SerializerOptions.TypeInfoResolverChain.Insert(0, AppJsonContext.Default));
builder.Services.AddHealthChecks();

var app = builder.Build();

app.MapGet("/", () => Greeter.For("Halo"));
app.MapHealthChecks("/health/live");
```

Di bagian bawah berkas:

```csharp
// Serialisasi JSON lewat source generator: tanpa refleksi, aman untuk NativeAOT.
[JsonSerializable(typeof(Greeting))]
internal sealed partial class AppJsonContext : JsonSerializerContext;
```

Ingat baris `[JsonSerializable]` ini. Di [tutorial 5](/tutorial/05-menolak) kamu akan sengaja
melanggarnya.

Ada juga cabang `--smoke`: aplikasi menyala di port acak, memanggil `/health/live` miliknya sendiri,
mencetak `smoke: ok`, lalu keluar. `cure smoke` memakai cabang ini.

## Bangun

```powershell
cure build
```

```text
Build succeeded.
    0 Warning(s)
    0 Error(s)
```

## Tes

```powershell
cure test
```

```text
Passed!  - Failed:     0, Passed:     1, Skipped:     0, Total:     1, Duration: 70 ms - Halo.Tests.dll (net10.0)
```

## Jalankan

```powershell
cure dev
```

Tunggu baris `Now listening on: http://localhost:5000`. Buka jendela PowerShell kedua:

```powershell
Invoke-RestMethod http://localhost:5000/
```

```text
service status
------- ------
Halo    ok
```

```powershell
(Invoke-WebRequest http://localhost:5000/health/live).Content
```

```text
Healthy
```

Kembali ke jendela pertama dan tekan `Ctrl+C` untuk menghentikan.

## Yang baru terjadi

- `cure build`, `cure test`, dan `cure dev` memanggil `dotnet build`, `dotnet test`, dan `dotnet run`.
  Tambahkan `--verbose` untuk melihat perintah SDK persisnya.
- Perintah `dotnet` biasa tetap bekerja pada proyek ini.

Lanjut: [2. Analyzer menangkap kesalahan](/tutorial/02-analyzer).
