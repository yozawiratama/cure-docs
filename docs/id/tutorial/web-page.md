# Halaman web

::: warning Masih dalam pengembangan
Belum ada `cure new web` dan belum ada tutorial langkah demi langkah. Halaman ini menyatakan apa yang
terbukti dan apa yang tidak dalam sebuah percobaan pada 20 Desember 2026.
:::

## Yang sudah bisa hari ini

Proyek API sudah bisa menyajikan halaman, dipublish sebagai NativeAOT (Windows x64, 12,83 MB):

```csharp
var app = CureApp.Build(args);

app.UseDefaultFiles();
app.UseStaticFiles();   // menyajikan berkas di folder wwwroot
app.MapGet("/hello", () => Results.Content("<!doctype html><h1>Hello from the server</h1>", "text/html"));

await app.RunAsync();
```

- Berkas di `wwwroot` (HTML, CSS, JavaScript) tersaji dengan content type yang benar.
- Sebuah endpoint mengembalikan HTML yang disusun di server.
- Endpoint JSON di program yang sama tetap bekerja, jadi halaman statis bisa memanggil API di sebelahnya.

## Yang tidak bisa

Komponen Razor ditolak. `AddRazorComponents()` ditandai oleh .NET sebagai butuh kode yang dibuang
NativeAOT (peringatan `IL2026`), dan `cure publish` berhenti dengan kode keluar 6. Razor Pages, view
MVC, dan Blazor belum dicoba.

## Yang belum ada

- templat proyek dan tutorial;
- cara menulis templat HTML yang diperiksa saat build dan tidak butuh refleksi;
- rekaman di Linux.
