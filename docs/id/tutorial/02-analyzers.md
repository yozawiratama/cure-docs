# 2. Analyzer menangkap kesalahan

**Tujuan:** melihat analyzer Cure menandai dua kesalahan async, lalu melihat bedanya di profil `strict`.
Sekitar 5 menit.

## Tulis kode yang salah

Di folder `Hello`, buat berkas `Bad.cs`:

```csharp
namespace Hello;

public static class Bad
{
    public static int Wait(Task<int> task) => task.Result;

    public static async void Fire()
    {
        await Task.Yield();
    }
}
```

Dua masalah: `.Result` memblokir thread sampai task selesai, dan `async void` membuat pengecualiannya
tidak bisa ditangkap pemanggil.

## Bangun dengan profil bawaan

::: code-group

```powershell [PowerShell]
cure build --no-incremental
```

```bash [bash]
cure build --no-incremental
```

:::

::: code-group

```text [Windows]
C:\work\cure-try\Hello\Bad.cs(5,47): warning CURE1001: '.Result' blocks the thread until the task completes; use await
C:\work\cure-try\Hello\Bad.cs(7,30): warning CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task

Build succeeded.
    2 Warning(s)
    0 Error(s)
```

```text [Linux]
/home/dev/work/cure-try/Hello/Bad.cs(5,47): warning CURE1001: '.Result' blocks the thread until the task completes; use await
/home/dev/work/cure-try/Hello/Bad.cs(7,30): warning CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task

Build succeeded.
    2 Warning(s)
    0 Error(s)
```

:::

Build lulus, dengan dua peringatan. Profil bawaan `cure build` adalah `dev`: cepat, memberi tahu, tidak
menghalangi.

Pesan analyzer selalu berbahasa Inggris, juga saat `CURE_LANG=id`, karena ini diagnostik kompiler.

## Ringkasan temuan

::: code-group

```powershell [PowerShell]
cure diagnostics
```

```bash [bash]
cure diagnostics
```

:::

```text
CURE DIAGNOSTICS (strict profile)
  correctness:
    CURE1001 x1
    CURE1002 x1
  dependency audit (dotnet list package --vulnerable):
    The given project `Hello` has no vulnerable packages given the current sources.
    The given project `Hello.Tests` has no vulnerable packages given the current sources.
error: The strict build produced 2 error(s).
```

Perintah ini keluar dengan kode 6, karena di profil `strict` kedua temuan itu error.

## Bangun dengan profil strict

::: code-group

```powershell [PowerShell]
cure build '-p:CureQualityProfile=strict' --no-incremental
```

```bash [bash]
cure build -p:CureQualityProfile=strict --no-incremental
```

:::

::: code-group

```text [Windows]
C:\work\cure-try\Hello\Bad.cs(7,30): error CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task
C:\work\cure-try\Hello\Bad.cs(5,47): error CURE1001: '.Result' blocks the thread until the task completes; use await

Build FAILED.
    0 Warning(s)
    2 Error(s)
error: Build failed.
  next step: fix the compile errors shown above.
```

```text [Linux]
/home/dev/work/cure-try/Hello/Bad.cs(7,30): error CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task
/home/dev/work/cure-try/Hello/Bad.cs(5,47): error CURE1001: '.Result' blocks the thread until the task completes; use await

Build FAILED.
    0 Warning(s)
    2 Error(s)
error: Build failed.
  next step: fix the compile errors shown above.
```

:::

::: tip Tanda kutip itu perlu di PowerShell
PowerShell memecah `-p:Nama=nilai` kalau tidak dikutip. Di bash tidak perlu dikutip.
:::

Temuannya sama, keparahannya beda. Profil mengatur seberapa keras Cure menolak, bukan apa yang dicari.

| Profil | Untuk | `CURE1001` | `CURE1002` |
|---|---|---|---|
| `dev` | iterasi cepat | peringatan | peringatan |
| `production` | bawaan `cure publish` | peringatan | error |
| `strict` | penegakan maksimum | error | error |

Strict tidak menaikkan semua peringatan. Preferensi gaya tetap peringatan; hanya diagnostik yang dipilih
yang menjadi error.

## Publish juga menolaknya

`cure publish` memakai profil `production`, dan di sana `CURE1002` adalah error. Selama `Bad.cs` masih
ada, publish untuk sistemmu sendiri berhenti dengan kode keluar 6:

```text
error: The application build failed before AOT analysis finished (this is not an AOT compatibility problem).
  next step: fix the compile errors above; rerun with --verbose to see the SDK command used.
```

## Di VS Code

Kalau [extension](/id/start/vscode) terpasang: **Cure: Build**, lalu buka panel Problems. Kedua temuan
ada di sana dan bisa diklik.

## Perbaiki

```csharp
namespace Hello;

public static class Bad
{
    public static async Task<int> Wait(Task<int> task) => await task;

    public static async Task Fire()
    {
        await Task.Yield();
    }
}
```

::: code-group

```powershell [PowerShell]
cure build '-p:CureQualityProfile=strict' --no-incremental
```

```bash [bash]
cure build -p:CureQualityProfile=strict --no-incremental
```

:::

Sekarang lulus. Sebelum lanjut, hapus berkasnya supaya proyek kembali bersih:

::: code-group

```powershell [PowerShell]
Remove-Item Bad.cs
```

```bash [bash]
rm Bad.cs
```

:::

Daftar lengkap ID ada di [Diagnostik](/id/reference/diagnostics).

Lanjut: [3. Publish NativeAOT](/id/tutorial/03-publish).
