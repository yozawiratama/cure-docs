# Saat NativeAOT menolak

**Tujuan:** sengaja menulis kode yang tidak kompatibel dengan NativeAOT, melihat Cure menolaknya, lalu
mencoba kedua jalan keluar. Sekitar 10 menit.

Ini inti dari Cure: **mode tidak pernah turun diam-diam.**

## Tulis kode yang tidak kompatibel

Buka `Program.cs` di proyek `Hello`. Tepat di atas baris `await app.RunAsync();` tambahkan:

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
  C:\work\cure-try\Hello\Program.cs(5,27): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  C:\work\cure-try\Hello\Program.cs(5,27): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      at C:\work\cure-try\Hello\Program.cs(5,27)
  ...

No artifact was declared valid; the mode was NOT lowered automatically.
Options:
  1. Fix or replace the code or dependency named above.
  2. Accept the fallback explicitly: cure publish --target win-x64 --mode native --allow-fallback self-contained
  3. Choose the compatibility mode: cure publish --target win-x64 --mode self-contained --no-trim
```

```text [Linux]
info: Publishing native-aot for linux-x64 ...
  /home/dev/work/cure-try/Hello/Program.cs(5,27): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  /home/dev/work/cure-try/Hello/Program.cs(5,27): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      at /home/dev/work/cure-try/Hello/Program.cs(5,27)
  ...

No artifact was declared valid; the mode was NOT lowered automatically.
Options:
  1. Fix or replace the code or dependency named above.
  2. Accept the fallback explicitly: cure publish --target linux-x64 --mode native --allow-fallback self-contained
  3. Choose the compatibility mode: cure publish --target linux-x64 --mode self-contained --no-trim
```

:::

Kode keluar 3. Perhatikan tiga hal:

- SDK hanya memberi **peringatan**. Cure menjadikannya **penolakan**, karena executable yang dibangun
  dengan peringatan ini bisa gagal saat jalan.
- Sebabnya disebut sampai berkas, baris, dan kolom.
- Hasil publish yang ditolak tidak dipindahkan ke folder publish. Yang masih ada di
  `artifacts/publish/<rid>/native-aot` adalah hasil publish sah sebelumnya, dari "Publish NativeAOT".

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
  trimming: off, because the code above would break when trimmed; the program is larger.
info: Publishing self-contained for win-x64 ...

Application: Hello
Target:      win-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       47.89 MB (50,215,677 B)
-----------------------------------------------
Total publish output:  48.34 MB (50,692,550 B)  [7 files]

Warnings:
- Fallback from NativeAOT: NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
```

```text [Linux]
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
warning: EXPLICIT FALLBACK to self-contained CoreCLR (requested through --allow-fallback).
  reason:   NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
  runtime:  CoreCLR and the JIT are bundled; the target still needs no .NET Runtime installed.
  impact:   a larger artifact and a slower start than NativeAOT; the real numbers are in the size report.
  trimming: off, because the code above would break when trimmed; the program is larger.
info: Publishing self-contained for linux-x64 ...

Application: Hello
Target:      linux-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       49.39 MB (51,785,161 B)
-----------------------------------------------
Total publish output:  49.47 MB (51,868,530 B)  [5 files]

Warnings:
- Fallback from NativeAOT: NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
```

:::

Kode keluar 0. Penurunan mode terjadi karena kamu memintanya, dan tercatat: di layar, dan di manifest
pada `requestedDeploymentMode`, `deploymentMode`, dan `fallbackReason`.

Harganya terlihat: sekitar 48 MB melawan sekitar 11 MB di Windows. Kode yang ditolak NativeAOT karena IL2026
juga akan rusak bila di-trim, jadi trimming dimatikan di sini, dan Cure mengatakannya. Berkasnya tetap terkompresi.

::: info Yang tidak pernah jadi fallback
`framework-dependent` tidak bisa dipakai sebagai fallback. Mode itu butuh .NET Runtime terpasang di
target, dan itu melanggar janji yang kamu minta saat memilih `native`.
:::

## Jalan keluar B: perbaiki kodenya

Ganti baris `/time` tadi dengan versi yang memakai tipe bernama:

```csharp
app.MapGet("/time", () => new TimeInfo(DateTime.UtcNow));
```

Lalu buat `TimeInfo.cs`:

```csharp
namespace Hello;

public record TimeInfo(DateTime Now);
```

Hanya itu. Build berikutnya menemukan record baru ini dan mendaftarkannya ke JSON sendiri; tidak ada
kelas context yang perlu disunting.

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
Main executable:       10.63 MB (11,150,848 B)
```

```text [Linux]
Mode:        native-aot
Main executable:       12.31 MB (12,911,864 B)
```

:::

Kembali native, dan bertambah kurang dari 0,1 MB untuk satu endpoint baru.

## Yang perlu diingat

| Situasi | Kode keluar | Artefak |
|---|---|---|
| Kompatibel | 0 | native |
| Tidak kompatibel, tanpa izin | 3 | tidak ada yang baru |
| Tidak kompatibel, `--allow-fallback self-contained` | 0 | self-contained, tercatat sebagai fallback |
| Error kompilasi biasa | 6 | tidak ada yang baru |

Lanjut: [AutoImport](/id/tutorial/06-autoimport).
