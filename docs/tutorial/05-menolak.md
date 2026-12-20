# 5. Saat NativeAOT menolak

**Tujuan:** sengaja menulis kode yang tidak kompatibel dengan NativeAOT, melihat Cure menolaknya, lalu
mencoba kedua jalan keluar. Sekitar 10 menit.

Ini inti dari Cure: **mode tidak pernah turun diam-diam.**

## Tulis kode yang tidak kompatibel

Buka `Program.cs` di proyek `Halo`. Tepat di atas baris `app.MapHealthChecks("/health/live");`
tambahkan:

```csharp
app.MapGet("/waktu", () => System.Text.Json.JsonSerializer.Serialize(new { sekarang = DateTime.UtcNow }));
```

Kode ini benar dan jalan dengan `cure dev`. Masalahnya, `JsonSerializer.Serialize` atas tipe anonim
memakai refleksi saat jalan, dan NativeAOT tidak bisa menganalisisnya.

## Publish ditolak

```powershell
cure publish --target win-x64
```

```text
info: Publish native-aot untuk win-x64 ...
  C:\kerja\cure-coba\Halo\Program.cs(13,28): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  C:\kerja\cure-coba\Halo\Program.cs(13,28): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: Aplikasi belum kompatibel dengan NativeAOT: 4 penghalang.
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      di C:\kerja\cure-coba\Halo\Program.cs(13,28)
  ...
Tidak ada artefak yang dinyatakan sah; mode TIDAK diturunkan secara otomatis.
Pilihan:
  1. Perbaiki atau ganti kode/dependensi yang disebut di atas.
  2. Terima fallback secara eksplisit: cure publish --target win-x64 --mode native --allow-fallback self-contained
  3. Pilih mode kompatibilitas: cure publish --target win-x64 --mode self-contained
```

Kode keluar 3. Perhatikan tiga hal:

- SDK hanya memberi **peringatan**. Cure menjadikannya **penolakan**, karena executable yang dibangun
  dengan peringatan ini bisa gagal saat jalan.
- Sebabnya disebut sampai berkas, baris, dan kolom.
- Hasil publish yang ditolak tidak dipindahkan ke folder publish. Yang masih ada di
  `artifacts\publish\win-x64\native-aot` adalah hasil publish sah sebelumnya, dari tutorial 3.

## Jalan keluar A: fallback yang diminta

```powershell
cure publish --target win-x64 --allow-fallback self-contained
```

```text
error: Aplikasi belum kompatibel dengan NativeAOT: 4 penghalang.
warning: FALLBACK EKSPLISIT ke self-contained CoreCLR (diminta lewat --allow-fallback).
  alasan:   NativeAOT tidak kompatibel: IL2026, IL3050 (4 penghalang).
  runtime:  CoreCLR dan JIT ikut dibundel; target tetap tidak perlu memasang .NET Runtime.
  dampak:   artefak lebih besar dan start lebih lambat dibanding NativeAOT; angka nyata ada di laporan ukuran.
info: Publish self-contained untuk win-x64 ...

Application: Halo
Target:      win-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT dibundel; tidak perlu memasang .NET Runtime

Main executable:       158.50 KB (162,304 B)
Runtime components:    104.83 MB (109,918,264 B)
-----------------------------------------------
Total publish output:  105.54 MB (110,669,199 B)  [339 berkas]
```

Kode keluar 0. Penurunan mode terjadi karena kamu memintanya, dan tercatat: di layar, dan di manifest
pada `requestedDeploymentMode`, `deploymentMode`, dan `fallbackReason`.

Harganya terlihat: 105,54 MB melawan 12,09 MB.

::: info Yang tidak pernah jadi fallback
`framework-dependent` tidak bisa dipakai sebagai fallback. Mode itu butuh .NET Runtime terpasang di
target, dan itu melanggar janji yang kamu minta saat memilih `native`.
:::

## Jalan keluar B: perbaiki kodenya

Ganti baris `/waktu` tadi dengan versi yang memakai tipe bernama:

```csharp
app.MapGet("/waktu", () => new Waktu(DateTime.UtcNow));
```

Daftarkan tipenya ke source generator JSON, di bagian bawah `Program.cs`:

```csharp
[JsonSerializable(typeof(Greeting))]
[JsonSerializable(typeof(Waktu))]
internal sealed partial class AppJsonContext : JsonSerializerContext;

public sealed record Waktu(DateTime Sekarang);
```

Publish lagi:

```powershell
cure publish --target win-x64
```

```text
Mode:        native-aot
Main executable:       12.13 MB (12,720,640 B)
```

Kembali native, dan hanya bertambah 0,04 MB untuk satu endpoint baru.

## Yang perlu diingat

| Situasi | Kode keluar | Artefak |
|---|---|---|
| Kompatibel | 0 | native |
| Tidak kompatibel, tanpa izin | 3 | tidak ada yang baru |
| Tidak kompatibel, `--allow-fallback self-contained` | 0 | self-contained, tercatat sebagai fallback |
| Error kompilasi biasa | 6 | tidak ada yang baru |

Lanjut: [6. AutoImport](/tutorial/06-autoimport).
