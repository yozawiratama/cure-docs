# 5. Saat NativeAOT menolak

**Tujuan:** sengaja menulis kode yang tidak kompatibel dengan NativeAOT, melihat Cure menolaknya, lalu
mencoba kedua jalan keluar. Sekitar 10 menit.

Ini inti dari Cure: **mode tidak pernah turun diam-diam.**

## Tulis kode yang tidak kompatibel

Buka `Program.cs` di proyek `Hello`. Tepat di atas baris `app.MapHealthChecks("/health/live");`
tambahkan:

```csharp
app.MapGet("/time", () => System.Text.Json.JsonSerializer.Serialize(new { now = DateTime.UtcNow }));
```

Kode ini benar dan jalan dengan `cure dev`. Masalahnya, `JsonSerializer.Serialize` atas tipe anonim
memakai refleksi saat jalan, dan NativeAOT tidak bisa menganalisisnya.

## Publish ditolak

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
info: Publishing native-aot for win-x64 ...
  C:\work\cure-try\Hello\Program.cs(13,27): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  C:\work\cure-try\Hello\Program.cs(13,27): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      at C:\work\cure-try\Hello\Program.cs(13,27)
  ...

No artifact was declared valid; the mode was NOT lowered automatically.
Options:
  1. Fix or replace the code or dependency named above.
  2. Accept the fallback explicitly: cure publish --target win-x64 --mode native --allow-fallback self-contained
  3. Choose the compatibility mode: cure publish --target win-x64 --mode self-contained
```

```text [Linux]
info: Publishing native-aot for linux-x64 ...
  /home/dev/work/cure-try/Hello/Program.cs(13,27): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  /home/dev/work/cure-try/Hello/Program.cs(13,27): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      at /home/dev/work/cure-try/Hello/Program.cs(13,27)
  ...

No artifact was declared valid; the mode was NOT lowered automatically.
Options:
  1. Fix or replace the code or dependency named above.
  2. Accept the fallback explicitly: cure publish --target linux-x64 --mode native --allow-fallback self-contained
  3. Choose the compatibility mode: cure publish --target linux-x64 --mode self-contained
```

:::

Kode keluar 3. Perhatikan tiga hal:

- SDK hanya memberi **peringatan**. Cure menjadikannya **penolakan**, karena executable yang dibangun
  dengan peringatan ini bisa gagal saat jalan.
- Sebabnya disebut sampai berkas, baris, dan kolom.
- Hasil publish yang ditolak tidak dipindahkan ke folder publish. Yang masih ada di
  `artifacts/publish/<rid>/native-aot` adalah hasil publish sah sebelumnya, dari tutorial 3.

## Jalan keluar A: fallback yang diminta

::: code-group

```powershell [PowerShell]
cure publish --target win-x64 --allow-fallback self-contained
```

```bash [bash]
cure publish --target linux-x64 --allow-fallback self-contained
```

:::

::: code-group

```text [Windows]
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
warning: EXPLICIT FALLBACK to self-contained CoreCLR (requested through --allow-fallback).
  reason:   NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
  runtime:  CoreCLR and the JIT are bundled; the target still needs no .NET Runtime installed.
  impact:   a larger artifact and a slower start than NativeAOT; the real numbers are in the size report.
info: Publishing self-contained for win-x64 ...

Application: Hello
Target:      win-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       158.50 KB (162,304 B)
Runtime components:    104.83 MB (109,918,264 B)
-----------------------------------------------
Total publish output:  105.54 MB (110,669,203 B)  [339 files]

Warnings:
- Fallback from NativeAOT: NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
```

```text [Linux]
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
warning: EXPLICIT FALLBACK to self-contained CoreCLR (requested through --allow-fallback).
  reason:   NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
  runtime:  CoreCLR and the JIT are bundled; the target still needs no .NET Runtime installed.
  impact:   a larger artifact and a slower start than NativeAOT; the real numbers are in the size report.
info: Publishing self-contained for linux-x64 ...

Application: Hello
Target:      linux-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       76.42 KB (78,256 B)
-----------------------------------------------
Total publish output:  104.62 MB (109,696,899 B)  [336 files]

Warnings:
- Fallback from NativeAOT: NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
```

:::

Kode keluar 0. Penurunan mode terjadi karena kamu memintanya, dan tercatat: di layar, dan di manifest
pada `requestedDeploymentMode`, `deploymentMode`, dan `fallbackReason`.

Harganya terlihat: sekitar 105 MB melawan sekitar 12 MB.

::: info Yang tidak pernah jadi fallback
`framework-dependent` tidak bisa dipakai sebagai fallback. Mode itu butuh .NET Runtime terpasang di
target, dan itu melanggar janji yang kamu minta saat memilih `native`.
:::

## Jalan keluar B: perbaiki kodenya

Ganti baris `/time` tadi dengan versi yang memakai tipe bernama:

```csharp
app.MapGet("/time", () => new TimeInfo(DateTime.UtcNow));
```

Daftarkan tipenya ke source generator JSON, di bagian bawah `Program.cs`:

```csharp
[JsonSerializable(typeof(Greeting))]
[JsonSerializable(typeof(TimeInfo))]
internal sealed partial class AppJsonContext : JsonSerializerContext;

public sealed record TimeInfo(DateTime Now);
```

Publish lagi:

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
Main executable:       12.13 MB (12,720,640 B)
```

```text [Linux]
Mode:        native-aot
Main executable:       12.31 MB (12,903,992 B)
```

:::

Kembali native, dan hanya bertambah 0,04 MB untuk satu endpoint baru.

## Yang perlu diingat

| Situasi | Kode keluar | Artefak |
|---|---|---|
| Kompatibel | 0 | native |
| Tidak kompatibel, tanpa izin | 3 | tidak ada yang baru |
| Tidak kompatibel, `--allow-fallback self-contained` | 0 | self-contained, tercatat sebagai fallback |
| Error kompilasi biasa | 6 | tidak ada yang baru |

Lanjut: [6. AutoImport](/id/tutorial/06-autoimport).
