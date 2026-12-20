# 2. Analyzer menangkap kesalahan

**Tujuan:** melihat analyzer Cure menandai dua kesalahan async, lalu melihat bedanya di profil `strict`.
Sekitar 5 menit.

## Tulis kode yang salah

Di folder `Halo`, buat berkas `Bad.cs`:

```csharp
namespace Halo;

public static class Bad
{
    public static int Tunggu(Task<int> tugas) => tugas.Result;

    public static async void Tembak()
    {
        await Task.Yield();
    }
}
```

Dua masalah: `.Result` memblokir thread sampai task selesai, dan `async void` membuat pengecualiannya
tidak bisa ditangkap pemanggil.

## Bangun dengan profil bawaan

```powershell
cure build --no-incremental
```

```text
C:\kerja\cure-coba\Halo\Bad.cs(7,30): warning CURE1002: Metode 'Tembak' adalah async void: pengecualiannya tidak bisa ditangkap pemanggil; kembalikan Task
C:\kerja\cure-coba\Halo\Bad.cs(5,50): warning CURE1001: '.Result' memblokir thread sampai task selesai; gunakan await

Build succeeded.
    2 Warning(s)
    0 Error(s)
```

Build lulus, dengan dua peringatan. Profil bawaan `cure build` adalah `dev`: cepat, memberi tahu, tidak
menghalangi.

## Ringkasan temuan

```powershell
cure diagnostics
```

```text
CURE DIAGNOSTICS (profil strict)
  kebenaran:
    CURE1001 x1
    CURE1002 x1
  audit dependensi (dotnet list package --vulnerable):
    The given project `Halo` has no vulnerable packages given the current sources.
    The given project `Halo.Tests` has no vulnerable packages given the current sources.
error: Build strict menghasilkan 2 error.
```

Perintah ini keluar dengan kode 6, karena di profil `strict` kedua temuan itu error.

## Bangun dengan profil strict

```powershell
cure build '-p:CureQualityProfile=strict' --no-incremental
```

```text
C:\kerja\cure-coba\Halo\Bad.cs(5,50): error CURE1001: '.Result' memblokir thread sampai task selesai; gunakan await
C:\kerja\cure-coba\Halo\Bad.cs(7,30): error CURE1002: Metode 'Tembak' adalah async void: pengecualiannya tidak bisa ditangkap pemanggil; kembalikan Task

Build FAILED.
    0 Warning(s)
    2 Error(s)
```

::: tip Tanda kutip itu perlu
PowerShell memecah `-p:Nama=nilai` kalau tidak dikutip.
:::

Temuannya sama, keparahannya beda. Profil mengatur seberapa keras Cure menolak, bukan apa yang dicari.

| Profil | Untuk | `CURE1001` | `CURE1002` |
|---|---|---|---|
| `dev` | iterasi cepat | peringatan | peringatan |
| `production` | bawaan `cure publish` | peringatan | error |
| `strict` | penegakan maksimum | error | error |

Strict tidak menaikkan semua peringatan. Preferensi gaya tetap peringatan; hanya diagnostik yang dipilih
yang menjadi error.

## Di VS Code

Kalau [extension](/mulai/vscode) terpasang: **Cure: Build**, lalu buka panel Problems. Kedua temuan ada
di sana dan bisa diklik.

## Perbaiki

```csharp
namespace Halo;

public static class Bad
{
    public static async Task<int> Tunggu(Task<int> tugas) => await tugas;

    public static async Task Tembak()
    {
        await Task.Yield();
    }
}
```

```powershell
cure build '-p:CureQualityProfile=strict' --no-incremental
```

Sekarang lulus. Sebelum lanjut, hapus berkasnya supaya proyek kembali bersih:

```powershell
Remove-Item Bad.cs
```

Daftar lengkap ID ada di [Diagnostik](/rujukan/diagnostik).

Lanjut: [3. Publish NativeAOT](/tutorial/03-publish).
