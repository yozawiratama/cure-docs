# Front end dan data langsung

Proyek API bisa membawa front end di folder `web/`. Lalu tiga hal terjadi, dan masing-masing bisa
dikerjakan sendiri dengan tangan:

| Apa | Kapan | Cara mematikannya |
| --- | --- | --- |
| Klien bertipe, `web/src/cure.gen.ts`, ditulis dari endpoint C# | setiap build | hapus `web/package.json` |
| `web/` dibangun dengan `npm run build` dan ditanam ke dalam program | build Release dan `cure publish` | `-p:CureWebBundle=false` |
| Server dev front end berjalan di samping aplikasi | `cure dev` di terminal | `cure dev --plain` |

Tidak ada yang berjalan bila proyek tidak punya `web/package.json`.

Tutorialnya ada di [Front end](/id/tutorial/full-stack). Halaman ini berisi aturannya.

## Foldernya

`cure new api <nama> --web svelte` atau `--web react` membuatnya. Proyek Vite apa pun bisa dipakai
selama:

- `npm run dev` menjalankan server dev yang mencetak alamat `Local:`, seperti Vite;
- `npm run build` menulis situs ke `web/dist`, dengan `index.html` di tingkat teratas;
- halaman memanggil server di origin-nya sendiri (`/api/...`, `/live/...`), bukan di host tetap.

Angular tidak ditawarkan oleh `cure new`. CLI-nya menulis hasil build ke folder lain, jadi perlu
setelan sendiri; ini belum dicoba.

## Klien bertipe

Sebelum front end dibangun, `cure` membaca C# proyek dan menulis `web/src/cure.gen.ts`:

```ts
import { api, live, type Message } from './cure.gen';

const greeting = await api.getGreeting();          // Promise<Greeting>
await api.postMessages({ text: 'hello' });         // Promise<Message>
const end = live.messages((message) => show(message));
```

Berkas ini ditulis ulang saat C# berubah dan dibiarkan saat tidak. Jangan disunting.

### Apa yang menjadi fungsi

Setiap `MapGet`, `MapPost`, `MapPut`, `MapDelete`, dan `MapPatch` yang alamatnya string literal atau
`const`. Namanya adalah metode diikuti alamat:

| Endpoint | Fungsi |
| --- | --- |
| `GET /api/tasks` | `getTasks()` |
| `GET /api/tasks/{id}` | `getTasksById(id)` |
| `PUT /api/tasks/{id}/done` | `putTasksByIdDone(id)` |
| `GET /` | `getRoot()` |

`api` di depan dibuang dari nama. Group diikuti bila prefiksnya literal di method yang sama:
`app.MapGroup("/api").MapGroup("tasks")`.

### Ke mana setiap parameter pergi

| Parameter handler | Di klien |
| --- | --- |
| bernama sama dengan `{bagian}` alamat, atau `[FromRoute]` | argumen, menurut urutan di alamat |
| angka, `bool`, `string`, `Guid`, tanggal, atau enum yang tidak ada di alamat, atau `[FromQuery]` | field pada argumen `query`; opsional bila nullable atau punya nilai bawaan |
| record atau class milik proyek, pada `POST`, `PUT`, atau `PATCH`, atau `[FromBody]` | argumen body |
| selain itu: service, `HttpContext`, `CancellationToken` | tidak ada di klien |

### Tipe

| C# | TypeScript |
| --- | --- |
| `string`, `Guid`, `DateTime`, `DateTimeOffset`, `DateOnly`, `TimeOnly`, `TimeSpan`, `Uri`, `char` | `string` |
| `int`, `long`, `double`, `decimal`, dan angka lain; enum | `number` |
| `bool` | `boolean` |
| `T?` | `T \| null` |
| array, `List<T>`, `IEnumerable<T>`, `IReadOnlyList<T>`, dan sejenisnya | `T[]` |
| `Dictionary<string, T>` | `Record<string, T>` |
| record, class, atau struct milik proyek | `interface` berisi properti publiknya |
| `Task<T>`, `ValueTask<T>` | `T` |
| `Ok<T>`, `Created<T>`, `Accepted<T>` dari `TypedResults` | `T` |
| `Results<Ok<T>, NotFound>` | `T` |
| `IResult`, `object`, tipe dari paket | `unknown` |

Nama properti camelCase, seperti yang ditulis server. `[JsonPropertyName]` dan `[JsonIgnore]`
diikuti.

Dua batas yang perlu diketahui. `long` atau `decimal` tiba di browser sebagai angka JavaScript, yang
hanya tepat sampai 2^53. Dan endpoint yang mengembalikan `IResult` (misalnya `Results.Ok(x)`) memberi
`Promise<unknown>`, karena isinya tidak diketahui saat build; kembalikan nilainya, atau tipe
`TypedResults`, supaya fungsinya bertipe.

### Bila ada yang tidak bisa dibaca

Cure tidak menebak. Ia melapor dan meninggalkan entri itu, atau berhenti:

| Kode | Tingkat | Arti |
| --- | --- | --- |
| `CAP0001` | peringatan | Alamat bukan konstanta. Endpoint tidak masuk klien |
| `CAP0002` | peringatan | Endpoint dipetakan pada group yang prefiksnya tidak terbaca di method itu. Tidak masuk klien |
| `CAP0003` | error | Dua endpoint, atau dua publikasi, akan mendapat nama yang sama. Ubah salah satu alamat |
| `CAP0004` | peringatan | Handler bukan lambda atau method. Tidak masuk klien |
| `CAP9001` | error | CLI `cure` tidak ditemukan oleh build |
| `CAP9002` | error | `cure api resolve` gagal; lihat baris di atasnya |

### Galat saat berjalan

Respons yang bukan sukses melempar `ApiError`, berisi `status` dan `body` (yang ditulis server).

## Publikasi

Publikasi adalah aliran item bertipe sama. Server mengirim; setiap browser yang berlangganan menerima.

```csharp
var messages = app.Publish<Message>("/live/messages");

app.MapPost("/api/messages", (Message message) =>
{
    messages.Send(message);
    return message;
});
```

| Anggota | Yang dilakukan |
| --- | --- |
| `app.Publish<T>(path)` | Mendeklarasikan publikasi. `T` harus record milik proyek, supaya punya metadata JSON |
| `app.Publish<T>(path, snapshot)` | Juga mengirim setiap item `snapshot()` ke pelanggan baru lebih dulu: keadaan saat ini |
| `Send(item)` | Mengirim ke semua pelanggan. Tidak menunggu browser mana pun |
| `Subscribers` | Berapa yang terhubung sekarang |
| `Endpoint` | Endpoint-nya, untuk konvensi seperti `RequireAuthorization()` |

Di klien, `live.<nama>(onItem, onConnect?)` berlangganan dan mengembalikan fungsi yang mengakhiri
langganan. Namanya adalah alamat tanpa `live` di depan: `/live/task-list` menjadi `live.taskList`.
Bila koneksi putus, klien membukanya lagi setelah 0,5 dtk, lalu 1 dtk, berlipat sampai 10 dtk.
`onConnect` berjalan pada setiap koneksi, yang pertama maupun yang berikutnya; bila publikasi punya
snapshot, kosongkan daftarmu di sana, karena snapshot dikirim lagi.

Aturan yang dijaga server:

- **Satu pesan per item.** Setiap item adalah satu pesan teks JSON pada WebSocket biasa. Tidak ada
  handshake dan tidak ada amplop, jadi klien WebSocket apa pun bisa membacanya.
- **Pelanggan yang lambat diputus.** Setiap pelanggan boleh punya 256 pesan yang menunggu. Yang
  tertinggal lebih jauh ditutup dengan alasan `subscriber too slow`, dan klien menyambung lagi. Server
  tidak pernah menahan memory tanpa batas untuk browser yang berhenti membaca.
- **Situs lain tidak bisa berlangganan.** Permintaan browser yang `Origin`-nya bukan alamat aplikasi
  sendiri dijawab 403. Di lingkungan Development origin lokal diterima, karena halaman saat itu
  datang dari server dev di port lain.
- **Pelanggan hanya mendengarkan.** Apa pun yang dikirim pelanggan dibaca lalu dibuang.

Yang tidak dilakukannya: ia tidak mengamati database. Tidak ada yang terkirim kecuali kodemu memanggil
`Send`. Dengan lebih dari satu proses server, tiap proses hanya menjangkau pelanggannya sendiri.

## Properti build

Atur di berkas proyek atau dengan `-p:Nama=nilai`.

| Properti | Bawaan | Arti |
| --- | --- | --- |
| `CureWeb` | `true` bila `web/package.json` ada | `false` mematikan seluruh fitur |
| `CureWebBundle` | `true` pada Release | Bangun `web/` dan tanam `web/dist` |
| `CureWebDir` | `web\` di folder proyek | Letak front end |
| `CureNpmCommand` | `npm` | Perintah yang memasang dan membangun |
| `CureApiClient` | `web\src\cure.gen.ts` | Tempat klien ditulis |

Build berhenti, dan menyebut sebabnya, alih-alih menghasilkan program tanpa front end-nya:

| Kode | Arti |
| --- | --- |
| `CWB9001` | npm tidak ditemukan. Pasang Node.js, atau beri `-p:CureWebBundle=false` dengan sengaja |
| `CWB9002` | `npm install` (atau `npm ci`, bila ada berkas lock) gagal |
| `CWB9003` | `npm run build` gagal. Galat tipe di sini biasanya berarti C# berubah dan halamannya belum |
| `CWB9004` | Build berhasil tetapi `web/dist/index.html` tidak ada |

## Cara berkas disajikan

Pada build Release setiap berkas `web/dist` ada di dalam program. Tidak ada folder `wwwroot` yang
perlu dikirim, dan Node.js tidak dibutuhkan di tempat program berjalan.

| Permintaan | Jawaban |
| --- | --- |
| berkas yang ada, misalnya `/assets/index-8GfK7STt.js` | berkas itu. Di bawah `/assets/` boleh disimpan cache setahun, karena Vite menaruh hash di namanya |
| `/`, atau alamat tanpa ekstensi | `index.html`, tanpa cache, supaya router sisi klien mengambil alih |
| alamat di bawah `/api`, `/live`, atau `/health` yang tidak dijawab endpoint mana pun | 404 |
| berkas yang tidak ada | 404 |
| selain `GET` atau `HEAD` | 404 |

Jalur permintaan hanya dicari di daftar berkas yang tertanam. Tidak ada yang dibaca dari disk, jadi
jalur seperti `/../appsettings.json` tidak menemukan apa-apa.

Build Debug tidak menanam apa pun. Membuka alamat aplikasinya sendiri saat itu menampilkan satu baris
yang menunjuk ke `cure dev`.
