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
| `CURE1004` | menunggu sambil memblokir di kode async | peringatan | error | error | pasti |
| `CURE1005` | I/O sinkron di kode async | saran | peringatan | error | heuristik |
| `CURE2001` | buffer tidak dikembalikan | peringatan | peringatan | error | heuristik |
| `CURE3001` | kode dinamis | saran | peringatan | error | pasti |
| `CURE3002` | tipe endpoint tidak ada di context JSON | error | error | error | pasti |

## Kode tak terpakai

Go menolak variabel atau impor yang tidak dipakai. Cure sama, dan sedikit lebih jauh: peringatan selagi kamu
bekerja, error di `production` dan `strict`. `cure publish` memakai `production`, jadi ia berhenti dengan kode keluar 6.

| Apa | ID |
|---|---|
| `using` yang tidak diperlukan | `IDE0005` |
| variabel atau nilai yang tidak pernah dipakai | `IDE0059`, `CS0168`, `CS0219` |
| metode, field, atau parameter konstruktor privat yang tidak dipakai | `IDE0051`, `IDE0052`, `CA1823`, `CS0169`, `CS0414`, `CS9113` |
| fungsi lokal yang tidak dipanggil, kode yang tidak terjangkau | `CS8321`, `CS0162`, `CS0164` |
| hasil yang dibuang, seperti `teks.Trim();` | `CA1806` |
| parameter metode tak terpakai, kelas internal yang tidak pernah dibuat | `IDE0060`, `CA1812`: paling jauh peringatan, karena bisa salah |

Untuk membuang hasil dengan sengaja, tulis `_ = Panggil();`. Untuk mengizinkan satu aturan, atur keparahannya di
`.editorconfig`. Untuk mematikan penolakannya di satu proyek, tulis `<CureUnusedCode>false</CureUnusedCode>` di
berkas proyek. Kelas atau metode publik yang tidak dipakai tidak dilaporkan, karena mungkin dipakai proyek lain;
ia tetap tidak ikut ke program hasil publish.

## Aturan Cure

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

### CURE1004: menunggu sambil memblokir di kode async

```csharp
async Task Bad()  { Thread.Sleep(50); await Next(); }       // CURE1004
Task Worse()      => Task.Run(() => Thread.Sleep(50));      // CURE1004
async Task Good() { await Task.Delay(50); await Next(); }
```

Juga `Task.WaitAll`, `Task.WaitAny`, `SemaphoreSlim.Wait`, `ManualResetEventSlim.Wait`, dan
`WaitHandle.WaitOne`. Berlaku di dalam method async, lambda async, atau fungsi lokal async, dan di
dalam lambda yang diberikan ke `Task.Run`, `TaskScope.Spawn`, atau `Task.Factory.StartNew`. Kode
sinkron biasa boleh memblokir, begitu juga task yang dimulai dengan `TaskCreationOptions.LongRunning`.

Kenapa ini error di production: panggilan seperti itu menahan thread pool yang dibutuhkan task lain.
Terukur, 2000 task yang masing-masing memblokir 50 ms butuh sekitar 10 detik, bukan 55 ms.

### CURE1005: I/O sinkron di kode async

```csharp
async Task<string> Bad()  { await Next(); return File.ReadAllText(path); }            // CURE1005
async Task<string> Good() { await Next(); return await File.ReadAllTextAsync(path); }
```

Dikenali dari tipe dan nama: `File.ReadAll*`, `WriteAll*`, `AppendAll*`; `Read`, `Write`, `Flush`,
`CopyTo` pada stream; `ReadToEnd` dan `ReadLine` pada reader; `HttpClient.Send`; serta panggilan
`DbConnection`, `DbCommand`, `DbDataReader` yang punya bentuk async. `MemoryStream` dan
`StringReader` dilewati karena tidak pernah menunggu. Tempat berlakunya sama dengan `CURE1004`.

Heuristik: method pustaka yang memblokir di dalamnya tidak terlihat.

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

## Kepemilikan (eksperimental, mati secara default)

Tiga aturan yang memeriksa siapa pemilik sebuah nilai, saat kompilasi. Aturan ini mati sampai proyek
menyalakannya di `.editorconfig`:

```ini
[*.cs]
dotnet_diagnostic.CURE4001.severity = error
dotnet_diagnostic.CURE4002.severity = error
dotnet_diagnostic.CURE4003.severity = error
```

| ID | Tentang |
|---|---|
| `CURE4001` | nilai dipakai setelah dipindahkan ke parameter `[Consumes]` |
| `CURE4002` | task mengubah variabel atau koleksi yang dibagi dengan kode yang memulainya |
| `CURE4003` | nilai dipakai setelah `Dispose()` dipanggil padanya |

```csharp
static void Send([Consumes] Buffer buffer) { ... }
static void Forward(Buffer buffer) => Send(buffer);   // tanpa atribut, tetapi meneruskan nilainya

var a = new Buffer();
Forward(a);
Use(a);                                  // CURE4001: moved into 'Forward', which passes it on to 'Send'

int count = 0;
await Task.Run(() => count++);           // CURE4002

var file = Open();
file.Dispose();
Use(file);                               // CURE4003
```

`[Consumes]` dikenali dari namanya: deklarasikan `sealed class ConsumesAttribute : Attribute` di
proyekmu. Contoh yang bisa dijalankan ada di repositori Cure, di `samples/ownership-spike`.

Yang diikuti: panggilan sedalam apa pun di dalam proyek, konstruktor, nama lain untuk nilai yang sama
(`var b = a;`), field milik `this` di dalam satu member, `if`/`else`, serta `return`, `throw`,
`break`, atau `continue` yang keluar lebih awal.

Yang **tidak** diikuti, sehingga kode yang lolos belum terbukti aman: field yang dipindahkan di satu
member lalu dipakai di member lain; nilai yang dicapai lewat properti atau koleksi; method di assembly
lain kecuali parameternya membawa `[Consumes]`; dan alur kendali di luar kasus di atas. Ini pemeriksa
untuk kesalahan umum, bukan borrow checker Rust.

## Kompatibilitas NativeAOT (`IL2xxx`, `IL3xxx`)

Ini peringatan dari SDK .NET, bukan dari Cure. Yang dilakukan Cure: saat `cure publish` dalam mode
`native`, satu saja peringatan ini membuat publish ditolak dengan kode 3. Yang paling sering ditemui:

| ID | Biasanya berarti |
|---|---|
| `IL2026` | Memanggil API yang butuh refleksi atas tipe yang tidak bisa dianalisis |
| `IL3050` | Memanggil API yang butuh pembuatan kode saat jalan |

Contoh dan perbaikannya ada di [Saat NativeAOT menolak](/id/tutorial/05-refusal).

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
| `LJS9001` | proyek menyerahkan context JSON ke Cure, dan `cure` tidak ditemukan oleh `dotnet build` | pakai `cure build`, pasang `cure` di PATH, atau setel `<CureJson>false</CureJson>` dan tulis context sendiri |
| `LJS9002` | `cure json resolve` gagal; lihat pesan di atasnya | perbaiki yang disebut pesan itu |

## Pendaftaran service (`CWI`)

Di proyek `api` dan `worker`, build mendaftarkan yang bertanda dan memeriksa apakah setiap service bisa
dibuat. Pendaftaran yang ditulis tangan ikut dibaca.

| Tanda | Pada | Akibatnya |
|---|---|---|
| `[Service(ServiceLifetime.Scoped)]` | class | terdaftar sebagai dirinya sendiri |
| `[Service<IStore>(ServiceLifetime.Singleton)]` | class yang mengimplementasikan `IStore` | terdaftar sebagai `IStore` |
| `[Worker]` | `BackgroundService` | berjalan bersama program |
| `[Endpoints]` | class dengan `public static void Map(IEndpointRouteBuilder app)` | endpoint-nya terpasang |

| ID | Arti | Tindakan |
|---|---|---|
| `CWI0001` | service atau endpoint butuh tipe proyek ini yang tidak disediakan siapa pun | tandai class yang disebut pesannya, atau daftarkan di `Program.cs` |
| `CWI0002` | singleton atau worker akan menahan service scoped sepanjang umur program | ubah salah satu umurnya; di worker, buat scope dengan `IServiceScopeFactory` |
| `CWI0003` | service saling membutuhkan secara melingkar | pindahkan bagian yang dipakai bersama ke class ketiga |
| `CWI0004` | dua class bertanda untuk tipe yang sama dan ada yang butuh tepat satu | sisakan satu tanda, atau minta `IEnumerable<T>` |
| `CWI0005` | tandanya tidak bisa bekerja: abstract, generic, private, tanpa method `Map`, interface salah | perbaiki yang disebut pesannya |
| `CWI0006` | (peringatan) ada yang tampak kurang, tetapi satu pendaftaran tidak bisa dibaca, jadi Cure tidak tahu | periksa dengan menjalankan program |
| `CWI0007` | ada yang bertanda, tetapi tidak ada yang memanggil `CureApp.Build`, jadi tandanya tidak berpengaruh | mulai program dengan `CureApp.Build(args)`, atau hapus tandanya dan daftarkan dengan tangan |
| `CWI9001` | `cure` tidak ditemukan oleh `dotnet build` | pakai `cure build`, atau pasang `cure` di PATH |
| `CWI9002` | pemeriksaan gagal; lihat `CWI` di atasnya | perbaiki temuan di atasnya |

Hanya tipe yang dideklarasikan di proyek yang dinilai. Tipe dari paket dianggap beres. Pendaftaran di
dalam `if` dianggap ada. `<CureWire>false</CureWire>` mematikan semuanya; tandanya lalu tidak lagi
terkompilasi, jadi tidak ada yang diabaikan diam-diam.

## Bahasa pesan

Pesan analyzer dan AutoImport hanya berbahasa Inggris. Ini diagnostik kompiler, dan `CURE_LANG` tidak
mengubahnya.

## Tautan bantuan di pesan

Pesan diagnostik 0.1 tidak memuat tautan, karena situs ini belum punya alamat publik. Halaman inilah rujukannya untuk sekarang.
