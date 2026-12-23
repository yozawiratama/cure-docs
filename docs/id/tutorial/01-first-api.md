# API pertama

**Tujuan:** membuat API, membangunnya, mengetesnya, dan menjalankannya. Sekitar 5 menit.

Jalankan semua perintah dari folder kerjamu (`C:\work\cure-try` atau `~/work/cure-try`), yang dibuat di
[halaman pasang](/id/start/install#_4-siapkan-folder-kerja).

::: warning Di Windows, pakai PowerShell, bukan cmd
Perintah Windows di situs ini ditulis untuk PowerShell. `cure` sendiri juga jalan di cmd, tetapi langkah
seperti `Remove-Item` dan `Get-ChildItem` tidak. Kalau prompt-mu diawali `PS`, kamu ada di PowerShell.
:::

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
Greeting.cs
appsettings.json
cure.json
cure/                      ← milik Cure: props, targets, CureApp.cs, konfigurasi analyzer, DLL analyzer
tests/Hello.Tests/         ← satu tes yang sudah lulus
```

`Program.cs` adalah seluruh aplikasinya:

```csharp
var app = CureApp.Build(args);

app.MapGet("/", () => Greeting.For("Hello"));

await app.RunAsync();
```

`Greeting.cs` adalah data yang dikembalikannya:

```csharp
namespace Hello;

public record Greeting(string Service, string Status)
{
    public static Greeting For(string service) => new(service, "ok");
}
```

Tidak ada builder, tidak ada baris `using`, dan tidak ada pendaftaran JSON, karena tiga hal terjadi di
luar dua berkas ini:

| Apa | Tempatnya | Cara mengambil alih |
|---|---|---|
| Host: builder ramping yang kompatibel NativeAOT, health check, `/health/live` | `cure/CureApp.cs`, ASP.NET Core biasa yang bisa kamu baca | Tulis builder sendiri, atau pakai `CureApp.Build(args, builder => ...)` untuk menambah layanan |
| JSON tanpa refleksi: setiap `record` di proyek didaftarkan, berikut bentuk larik dan list-nya | `obj/.../CureJsonContext.g.cs`, ditulis `cure` sebelum setiap kompilasi | Setel `<CureJson>false</CureJson>` dan tulis `JsonSerializerContext` sendiri |
| Mode `--smoke`: menyala di port acak, memanggil `/health/live`, mencetak `smoke: ok`, keluar 0 | `cure/CureApp.cs` | Tangani `--smoke` sendiri sebelum `RunAsync()` |

Namespace proyek diimpor di semua berkas lewat satu baris `<Using Include="Hello" />` di
`Hello.csproj`.

::: warning Build membutuhkan CLI `cure`
Karena pendaftaran JSON ditulis sebelum kompilasi, `dotnet build` biasa hanya jalan di mesin yang
punya `cure`. Tanpanya build berhenti dengan `LJS9001`; hasil lama tidak pernah dikompilasi.
:::

Di [Saat NativeAOT menolak](/id/tutorial/05-refusal) kamu akan melihat apa yang terjadi kalau JSON melewati jalur ini.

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

Lanjut: [Membuat fitur](/id/tutorial/generate), atau langsung ke [Publish NativeAOT](/id/tutorial/03-publish).
