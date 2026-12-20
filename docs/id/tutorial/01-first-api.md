# 1. API pertama

**Tujuan:** membuat API, membangunnya, mengetesnya, dan menjalankannya. Sekitar 5 menit.

Jalankan semua perintah dari folder kerjamu (`C:\work\cure-try` atau `~/work/cure-try`), yang dibuat di
[halaman pasang](/id/start/install#_4-siapkan-folder-kerja).

## Buat proyek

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

Di Linux, folder home-mu menggantikan `/home/dev` pada setiap keluaran di situs ini.

::: code-group

```powershell [PowerShell]
Set-Location Hello
```

```bash [bash]
cd Hello
```

:::

## Lihat isinya

```text
Hello.csproj
Hello.slnx
Program.cs
Greeter.cs
appsettings.json
cure.json
cure/                      ← milik Cure: props, konfigurasi analyzer, DLL analyzer
tests/Hello.Tests/         ← satu tes yang sudah lulus
```

`Program.cs` pendek dan sudah memuat tiga keputusan yang membuatnya lolos NativeAOT:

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

Di bagian bawah berkas:

```csharp
// JSON serialization through the source generator: no reflection, safe for NativeAOT.
[JsonSerializable(typeof(Greeting))]
internal sealed partial class AppJsonContext : JsonSerializerContext;
```

Ingat baris `[JsonSerializable]` ini. Di [tutorial 5](/id/tutorial/05-refusal) kamu akan sengaja
melanggarnya.

Ada juga cabang `--smoke`: aplikasi menyala di port acak, memanggil `/health/live` miliknya sendiri,
mencetak `smoke: ok`, lalu keluar. `cure smoke` memakai cabang ini.

## Bangun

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

## Tes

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

## Jalankan

::: code-group

```powershell [PowerShell]
cure dev
```

```bash [bash]
cure dev
```

:::

Tunggu baris `Now listening on: http://localhost:5000`. Buka terminal kedua:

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

Kembali ke terminal pertama dan tekan `Ctrl+C` untuk menghentikan.

## Yang baru terjadi

- `cure build`, `cure test`, dan `cure dev` memanggil `dotnet build`, `dotnet test`, dan `dotnet run`.
  Tambahkan `--verbose` untuk melihat perintah SDK persisnya.
- Perintah `dotnet` biasa tetap bekerja pada proyek ini.

Lanjut: [2. Analyzer menangkap kesalahan](/id/tutorial/02-analyzers).
