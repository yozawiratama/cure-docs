# Front end: Svelte atau React

**Tujuan:** membangun halaman dengan Svelte atau React yang memanggil API lewat fungsi bertipe,
menerima pesan langsung, dan ikut di dalam satu program yang sama. Sekitar 15 menit.

Halaman ini memulai proyek baru. Kamu butuh Node.js selain .NET SDK; halaman ini direkam dengan
Node.js 24.14 dan npm 11.9.

::: warning Eksperimental
Ini bagian Cure yang paling baru. Baru dicoba di Windows. Baca [Batas](/id/limits) sebelum
mengandalkannya.
:::

## Buat proyeknya

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
cure new api Shout --web svelte
Set-Location Shout
```

```bash [bash]
cd ~/work/cure-try
cure new api Shout --web svelte
cd Shout
```

:::

Tulis `--web react` bila kamu lebih suka React. Semua di halaman ini sama, kecuali halamannya bernama
`App.tsx`.

Yang baru dibanding `cure new api` biasa:

| Berkas | Isinya |
| --- | --- |
| `Program.cs` | dua endpoint di bawah `/api` dan satu publikasi di bawah `/live` |
| `Message.cs` | record yang berjalan antara browser dan server |
| `web/` | front end: proyek Vite biasa |
| `web/src/App.svelte` | halamannya |
| `cure/Cure.Web.targets` | langkah build yang dijelaskan di bawah |

## Jalankan

```powershell
cure dev
```

Jalan pertama lebih lama, karena memasang paket front end satu kali. Lalu dua alamat muncul (keluaran dipersingkat):

```text
      Now listening on: http://localhost:5000

  cure dev  Shout
  -> http://localhost:5000/
  r restart | o open in browser | q quit

[web] installing the front-end packages (npm install); this happens once...
[web] added 44 packages in 24s
[web] > web@0.0.0 dev
[web] > vite
[web]   VITE v8.4.5  ready in 1755 ms
[web]   ➜  Local:   http://localhost:5173/

  -> http://localhost:5173/  (front end: open this one)
```

Tekan `o`. Browser membuka alamat kedua, yaitu halamannya. Baris yang diawali `[web]` datang dari
server dev front end; sisanya dari aplikasimu. Sebagian terminal menampilkan panah di baris `Local:`
sebagai `?`.

Buka alamat yang sama di jendela kedua. Ketik pesan di salah satunya lalu kirim: pesan itu muncul di
keduanya, saat itu juga.

`q` menghentikan aplikasi dan server dev sekaligus. Saat berhenti, server dev bisa mencetak
`ws proxy error: read ECONNRESET`: aplikasinya berhenti lebih dulu dan koneksi langsungnya tertutup.
Itu bukan kesalahan.

## Yang tidak kamu tulis

Buka `Program.cs`. Ini seluruh servernya:

```csharp
var app = CureApp.Build(args);

// Every browser that subscribed to /live/messages receives each message that is sent.
var messages = app.Publish<Message>("/live/messages");

app.MapGet("/api/greeting", () => Greeting.For("Shout"));

app.MapPost("/api/messages", (Message message) =>
{
    var kept = message with { Text = Message.Limit(message.Text) };
    messages.Send(kept);
    return kept;
});

await app.RunAsync();
```

Sekarang buka `web/src/cure.gen.ts`. Tidak ada yang menulis berkas ini; build yang menulisnya, dari C#
di atas:

```ts
export interface Greeting {
  service: string;
  status: string;
}

export interface Message {
  text: string;
}

export const api = {
  getGreeting(): Promise<Greeting> { ... },
  postMessages(message: Message): Promise<Message> { ... },
};

export const live = {
  messages(onItem: (item: Message) => void, onConnect?: () => void): () => void { ... },
};
```

Dan halaman memakainya. Dari `web/src/App.svelte`:

```ts
import { api, live, type Message } from './cure.gen';

api.getGreeting().then((greeting) => (status = `${greeting.service} is ${greeting.status}`));

$effect(() => live.messages((message) => messages.unshift(message)));

await api.postMessages({ text });
```

Di halaman tidak ada URL, tidak ada `fetch`, tidak ada `JSON.parse`, dan tidak ada tipe tulisan tangan
yang mengulang record C#. Kode C# adalah satu-satunya tempat bentuk data ditulis.

## Ubah C#-nya, dan halaman harus ikut

Hentikan `cure dev` dengan `q`. Di `Message.cs`, beri record itu field kedua:

```csharp
public record Message(string Text, string Author)
```

Build:

```powershell
cure build
```

`web/src/cure.gen.ts` sekarang berisi:

```ts
export interface Message {
  text: string;
  author: string;
}
```

Halaman masih mengirim `{ text }`. Minta front end memeriksa dirinya:

::: code-group

```powershell [PowerShell]
Set-Location web
npm run check
Set-Location ..
```

```bash [bash]
(cd web && npm run check)
```

:::

```text
ERROR "src\\App.svelte" 24:30 "Argument of type '{ text: string; }' is not assignable to parameter of type 'Message'.
  Property 'author' is missing in type '{ text: string; }' but required in type 'Message'."
COMPLETED 84 FILES 1 ERRORS 0 WARNINGS 1 FILES_WITH_PROBLEMS
```

Pemeriksaan yang sama adalah bagian dari `cure publish`, jadi halaman yang sudah tidak cocok dengan
server tidak bisa dikirim:

```text
error CWB9003: The front end did not build ('npm run build' in web/, code 1). See the output above:
a type error there usually means the C# endpoints changed and the page still uses the old shape.
```

Editormu menampilkan galat yang sama saat kamu mengetik, bila extension Svelte atau TypeScript
terpasang.

Perbaiki halamannya. Di `web/src/App.svelte`, ubah pemanggilannya:

```ts
await api.postMessages({ text, author: 'me' });
```

dan tampilkan penulisnya di daftar:

```svelte
<li>{message.author}: {message.text}</li>
```

`npm run check` sekarang berakhir dengan `0 ERRORS`, dan `cure publish` berhasil.

::: tip Saat `cure dev`
Server dev tidak memeriksa tipe: ia menampilkan halaman secepat mungkin. Pemeriksaan berjalan di
editor, di `npm run check`, dan di setiap build Release.
:::

## Publish: tetap satu berkas

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
```

```bash [bash]
cure publish --target linux-x64
```

:::

`cure publish` membangun front end dan menaruh berkasnya di dalam program. Lihat foldernya:

```text
artifacts\publish\win-x64\native-aot\
  Shout.exe          11.41 MB
  Shout.pdb
  Shout.staticwebassets.endpoints.json
  appsettings.json
  cure.json
  cure-publish.json
```

Tidak ada `wwwroot`, tidak ada `dist`, dan tidak ada Node.js. Jalankan programnya dan buka alamatnya:

::: code-group

```powershell [PowerShell]
.\artifacts\publish\win-x64\native-aot\Shout.exe
```

```bash [bash]
./artifacts/publish/linux-x64/native-aot/Shout
```

:::

```text
Now listening on: http://localhost:5000
```

Ada juga `Shout.staticwebassets.endpoints.json`, berkas kecil yang ditulis .NET SDK untuk setiap proyek
web; halamannya tidak ada di sana.

`http://localhost:5000/` sekarang adalah halamannya sendiri, disajikan oleh program native, dengan API
dan pesan langsung di alamat yang sama.

## Cara ketiga bagian itu bertemu

| Bagian | Aturan |
| --- | --- |
| **Klien bertipe** | Setiap `MapGet`/`MapPost`/... yang alamatnya literal menjadi fungsi. Alamat yang tidak bisa dibaca Cure dilaporkan dan tidak diikutkan; tidak pernah ditebak |
| **Front end** | Debug: Vite menyajikannya dan meneruskan `/api` dan `/live` ke aplikasimu. Release: dibangun dan ditanam |
| **Publikasi** | `app.Publish<T>(path)` mendeklarasikannya, `Send(item)` sampai ke setiap pelanggan. Pelanggan yang tertinggal 256 pesan diputus lalu menyambung lagi |

Aturan lengkap, tabel tipe, dan properti build ada di
[Front end dan data langsung](/id/reference/web).

## Yang tidak dilakukannya

- Tidak merender di server. Halaman digambar di browser.
- Publikasi tidak mengamati database. Tidak ada yang terkirim kecuali kodemu memanggil `Send`.
- Tanpa Node.js, build Release berhenti dengan `CWB9001`. Ia tidak menghasilkan program tanpa
  halamannya. Untuk sengaja membangun API-nya saja, beri `-p:CureWebBundle=false`.
