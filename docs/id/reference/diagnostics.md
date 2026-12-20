# Diagnostik

Semua ID stabil. Keparahan bisa ditimpa lewat `.editorconfig` atau `.globalconfig` standar:

```ini
dotnet_diagnostic.CURE1001.severity = none
```

Menekan temuan bukan memperbaikinya. Di profil `strict`, tulis alasannya di samping
`#pragma warning disable`.

::: warning Yang tidak dibuktikan analyzer
Analyzer melaporkan pola yang dikenali. Ia tidak membuktikan keamanan memori atau ketiadaan race. Kode
yang lolos belum tentu benar.
:::

## Analyzer

| ID | Tentang | dev | production | strict | Sifat |
|---|---|---|---|---|---|
| `CURE1001` | memblokir task | peringatan | peringatan | error | pasti |
| `CURE1002` | `async void` | peringatan | error | error | pasti |
| `CURE1003` | task dilepas | saran | peringatan | error | heuristik |
| `CURE2001` | buffer tidak dikembalikan | peringatan | peringatan | error | heuristik |
| `CURE3001` | kode dinamis | saran | peringatan | error | pasti |
| `CURE3002` | tipe endpoint tidak ada di context JSON | error | error | error | pasti |

### CURE1001: memblokir task

```csharp
int Bad(Task<int> t) => t.Result;            // CURE1001
async Task<int> Good(Task<int> t) => await t;
```

Juga `.Wait()` dan `.GetAwaiter().GetResult()`. Memblokir thread pool sampai task selesai; di bawah
beban menyebabkan kelaparan thread.

Positif palsu yang diketahui: task yang sudah pasti selesai, seperti `Task.CompletedTask` atau hasil
`WhenAll`.

### CURE1002: async void

```csharp
async void Bad() { await Work(); }           // CURE1002
async Task Good() { await Work(); }
```

Pengecualiannya tidak bisa ditangkap pemanggil dan menjatuhkan proses. Event handler
(`object sender, EventArgs e`) dikecualikan.

### CURE1003: task dilepas

```csharp
_ = Task.Run(Work);                          // CURE1003
```

Heuristik. Anak `TaskScope.Spawn` dikecualikan karena pemiliknya adalah scope.

### CURE2001: buffer tidak dikembalikan

```csharp
var b = MemoryBuffer.Rent(16);               // CURE2001
using var ok = MemoryBuffer.Rent(16);
```

Heuristik lokal: dianggap aman bila ada `using`, pemanggilan `Dispose`, `return`, atau diteruskan sebagai
argumen. Analisis tidak mengikuti alur antar-metode.

### CURE3001: kode dinamis

```csharp
var m = new DynamicMethod(...);              // CURE3001
Assembly.LoadFrom("plugin.dll");             // CURE3001
```

Tidak tersedia di NativeAOT. Melengkapi, tidak menggantikan, `IL2xxx` dan `IL3xxx` dari SDK.

### CURE3002: tipe endpoint tidak ada di context JSON

```csharp
app.MapGet("/a", () => new Plain());         // CURE3002: Plain adalah class
app.MapGet("/b", () => new { Id = 1 });      // CURE3002: objek anonim
app.MapGet("/c", () => TimeSpan.Zero);       // CURE3002: bukan tipe bawaan yang terdaftar
app.MapGet("/d", () => new Item("x"));       // aman: Item adalah record
app.MapGet("/e", () => 42);                  // aman
```

Kode seperti ini lolos build, jalan saat pengembangan, dan lolos publish. Lalu biner NativeAOT menjawab
500, dan bukan hanya di endpoint itu: di semua endpoint. Karena itu ia error di ketiga profil.

Yang boleh dikembalikan endpoint, atau dibaca lewat `[FromBody]`:

- setiap `record` di proyek yang tidak generik, private, protected, atau file-local;
- `string`, `bool`, `int`, `long`, `double`, `decimal`, `Guid`, `DateTime`, `DateTimeOffset`;
- larik, `List<T>`, atau `IEnumerable<T>` dari semua di atas, dan `Dictionary<string, string>`;
- objek hasil seperti `TypedResults.Ok(item)`, bila isinya ada di daftar ini.

Selain itu: bungkus dalam record. Aturan ini hanya jalan di proyek yang memakai `CureApp`. Ia tidak
melihat nilai yang dioper sebagai `object`, seperti `Results.Ok(value)`; kasus itu ditangkap `cure smoke`.
Bila kamu mendaftarkan tipe sendiri lewat `CureJsonContext` parsial, bungkam aturan ini di baris itu.

## Kompatibilitas NativeAOT (`IL2xxx`, `IL3xxx`)

Ini peringatan dari SDK .NET, bukan dari Cure. Yang dilakukan Cure: saat `cure publish` dalam mode
`native`, satu saja peringatan ini membuat publish ditolak dengan kode 3. Yang paling sering ditemui:

| ID | Biasanya berarti |
|---|---|
| `IL2026` | Memanggil API yang butuh refleksi atas tipe yang tidak bisa dianalisis |
| `IL3050` | Memanggil API yang butuh pembuatan kode saat jalan |

Contoh dan perbaikannya ada di [tutorial 5](/id/tutorial/05-refusal).

## AutoImport

| ID | Arti | Tindakan |
|---|---|---|
| `LAI0001` | (tersembunyi) nama diimpor dari satu asal | tidak ada |
| `LAI0002` | ambigu: lebih dari satu kandidat cocok | petakan di `qualifiers` pada `cure.json` |
| `LAI0003` | nama dikenal, tetapi tidak ada kandidat yang cocok dengan pemanggilan | periksa argumen atau tulis nama lengkap |
| `LAI0004` | qualifier tidak menunjuk tipe atau namespace | petakan ke simbol C#, bukan ID paket |
| `LAI0005` | qualifier menunjuk tipe yang ada di beberapa assembly | pilih asal yang unik |
| `LAI0006` | impor akan mengubah ikatan yang sudah sah | ganti nama qualifier atau tulis eksplisit |
| `LAI0007` | dicadangkan. 0.1 belum memancarkannya; kasusnya jatuh ke `CS0103`/`CS0246` | tulis `using` biasa |
| `LAI9001` | `cure` tidak ditemukan oleh `dotnet build` | pakai `cure build` atau pasang `cure` di PATH |
| `LAI9002` | resolusi gagal; lihat `LAI` di atasnya | perbaiki temuan di atasnya |
| `LJS9001` | proyek API menyerahkan context JSON ke Cure, dan `cure` tidak ditemukan oleh `dotnet build` | pakai `cure build`, pasang `cure` di PATH, atau setel `<CureJson>false</CureJson>` dan tulis context sendiri |
| `LJS9002` | `cure json resolve` gagal; lihat pesan di atasnya | perbaiki yang disebut pesan itu |

## Bahasa pesan

Pesan analyzer dan AutoImport hanya berbahasa Inggris. Ini diagnostik kompiler, dan `CURE_LANG` tidak
mengubahnya.

## Tautan bantuan di pesan

Pesan diagnostik 0.1 memuat tautan `https://example.invalid/...`. Itu penanda tempat, bukan alamat
sungguhan. Halaman inilah rujukannya untuk sekarang.
