# Halaman web

**Tujuan:** memberi API Tasks sebuah halaman yang bisa dipakai orang di browser, disajikan oleh program
yang sama. Sekitar 10 menit.

Kamu butuh proyek `Tasks` dari [API yang lebih besar](/id/tutorial/tasks-api).

Halamannya HTML, CSS, dan JavaScript biasa. Browser meminta daftar tugas ke API lalu menggambarnya.
Tidak ada yang dirender di server, jadi tidak ada yang butuh refleksi, dan hasil publish tetap NativeAOT.

## Tiga berkas

Di folder `Tasks`, buat folder `wwwroot`, dan di dalamnya `index.html`:

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Tasks</title>
  <link rel="stylesheet" href="site.css">
</head>
<body>
  <main>
    <h1>Tasks</h1>
    <form id="add">
      <input id="title" placeholder="What needs doing?" autocomplete="off" aria-label="Title">
      <button>Add</button>
    </form>
    <p id="message" role="status"></p>
    <ul id="list"></ul>
  </main>
  <script src="site.js"></script>
</body>
</html>
```

`wwwroot/site.css`:

```css
body { font-family: system-ui, sans-serif; margin: 0; background: #f6f6f4; color: #1c1c1a; }
main { max-width: 32rem; margin: 2rem auto; padding: 0 1rem; }
form { display: flex; gap: .5rem; }
input { flex: 1; min-width: 0; }
input, button { font: inherit; padding: .6rem .8rem; min-height: 44px; border: 1px solid #b9b9b2; border-radius: 6px; }
button { background: #1c1c1a; color: #fff; cursor: pointer; }
ul { list-style: none; padding: 0; }
li { display: flex; align-items: center; gap: .5rem; padding: .4rem 0; border-bottom: 1px solid #deded8; }
li span { flex: 1; overflow-wrap: anywhere; }
li.done span { text-decoration: line-through; color: #6b6b64; }
#message { min-height: 1.5rem; color: #a3261b; }
```

`wwwroot/site.js`:

```js
const list = document.getElementById('list');
const message = document.getElementById('message');
const title = document.getElementById('title');

function button(text, onClick) {
  const b = document.createElement('button');
  b.textContent = text;
  b.addEventListener('click', onClick);
  return b;
}

async function refresh() {
  const items = await (await fetch('/tasks')).json();
  list.replaceChildren(...items.map(item => {
    const row = document.createElement('li');
    if (item.done) row.className = 'done';
    const text = document.createElement('span');
    text.textContent = item.title;   // textContent, never innerHTML: a title is data, not markup
    row.append(text);
    if (!item.done) row.append(button('Done', () => change('PUT', `/tasks/${item.id}/done`)));
    row.append(button('Delete', () => change('DELETE', `/tasks/${item.id}`)));
    return row;
  }));
}

async function change(method, url) {
  await fetch(url, { method });
  await refresh();
}

document.getElementById('add').addEventListener('submit', async event => {
  event.preventDefault();
  const response = await fetch('/tasks', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ title: title.value }),
  });
  message.textContent = response.ok ? '' : (await response.json()).error;
  if (response.ok) title.value = '';
  await refresh();
});

refresh();
```

Perhatikan baris dengan `textContent`. Judul diketik oleh pengguna, jadi ia ditaruh di halaman sebagai
teks. Dengan `innerHTML`, judul seperti `<b>hello</b>` akan menjadi markup, dan judul yang berisi skrip
akan berjalan di browser setiap pengunjung.

## Dua baris di Program.cs

Tambahkan dua baris ini sebelum `app.MapGet` yang pertama:

```csharp
// Serve the files in wwwroot; a request for / gets index.html.
app.UseDefaultFiles();
app.UseStaticFiles();
```

## Jalankan

::: code-group

```powershell [PowerShell]
cure dev
```

```bash [bash]
cure dev
```

:::

Buka `http://localhost:5000/` di browser. Tambah tugas, tandai selesai, hapus. Lalu tekan **Add**
dengan kotak kosong: halaman menampilkan `title is required`, kalimat yang ditulis `TodoRules` di
server.

Coba juga judul `<b>hello</b>`. Ia tampil persis seperti yang diketik, lengkap dengan tag-nya.

## Publish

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
Main executable:       14.54 MB (15,241,216 B)
```

```text [Linux]
Main executable:       14.31 MB (15,001,416 B)
```

:::

Ukuran ini direkam sebelum `--opt size` jadi bawaan; punyamu akan sedikit lebih kecil.

Folder publish sekarang berisi folder `wwwroot` di samping executable, dengan tiap berkas dalam tiga
bentuk (`site.js`, `site.js.br`, `site.js.gz`). Salin seluruh folder itu ke mesin tujuan.

::: warning Jalankan program dari foldernya sendiri
`wwwroot` dan `tasks.db` dicari di folder **tempat kamu menjalankan** program, bukan di folder tempat
program itu berada. Kalau dijalankan dari tempat lain, API tetap menjawab, tetapi `/` menjadi 404 dan
database baru yang kosong muncul di folder lain itu. Pindah dulu ke folder publish, atau setel
`Tasks:Database` ke jalur lengkap.
:::

## Yang tidak bisa

Halaman yang dirender di server dengan komponen Razor sudah dicoba dan ditolak: `AddRazorComponents()`
ditandai oleh .NET sebagai butuh kode yang dibuang NativeAOT (peringatan `IL2026`), dan `cure publish`
berhenti dengan kode keluar 6. Razor Pages, view MVC, dan Blazor belum dicoba. Belum ada
`cure new web`; halaman ditambahkan ke proyek `api` seperti di sini.

Berikutnya: [layanan latar](/id/tutorial/tasks-worker).
