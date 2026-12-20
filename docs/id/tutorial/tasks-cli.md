# Alat baris perintah

**Tujuan:** membangun `todo`, program console yang berbicara dengan API Tasks: argumen, kode keluar,
JSON tanpa refleksi, dan satu berkas kecil yang bisa kamu berikan ke orang lain. Sekitar 15 menit.

Kamu butuh API dari [halaman sebelumnya](/id/tutorial/tasks-api) berjalan di terminal lain (`cure dev`
di folder `Tasks`).

## Buat proyek

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
cure new console Todo
Set-Location Todo
```

```bash [bash]
cd ~/work/cure-try
cure new console Todo
cd Todo
```

:::

## Tipe dan JSON-nya

Buat `Todo.cs`:

```csharp
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Todo;

public sealed record TodoItem(long Id, string Title, bool Done);

public sealed record NewTodo(string Title);

public sealed record Problem(string Error);

// A console project has no CureApp, so the JSON context is written by hand: one line per type.
[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(List<TodoItem>))]
[JsonSerializable(typeof(TodoItem))]
[JsonSerializable(typeof(NewTodo))]
[JsonSerializable(typeof(Problem))]
internal sealed partial class TodoJson : JsonSerializerContext;
```

Record-nya tiga yang sama seperti di API. Class di bagian bawah itu yang baru. Di proyek API, Cure
menuliskannya untukmu; proyek console tidak punya `CureApp`, jadi kamu yang menulis: satu baris
`[JsonSerializable]` untuk setiap tipe yang dikirim atau diterima. Compiler lalu membangkitkan kode
baca dan tulisnya, dan tidak ada yang dicari saat program berjalan. Itu yang membuat NativeAOT bisa
menjaga programnya tetap kecil.

## Programnya

Ganti isi `Program.cs`:

```csharp
using System.Net.Http.Json;
using Todo;

if (args.Contains("--smoke"))
{
    // Smoke mode for `cure smoke`: proof that the executable runs on the target machine.
    Console.WriteLine("smoke: ok");
    return 0;
}

var server = new Uri(Environment.GetEnvironmentVariable("TODO_SERVER") ?? "http://localhost:5000");
using var http = new HttpClient { BaseAddress = server, Timeout = TimeSpan.FromSeconds(5) };

try
{
    switch (args)
    {
        case ["list"]:
            var items = await http.GetFromJsonAsync("/tasks", TodoJson.Default.ListTodoItem) ?? [];
            foreach (var item in items)
                Console.WriteLine($"{item.Id,3} [{(item.Done ? 'x' : ' ')}] {item.Title}");
            return 0;

        case ["add", var title]:
            using (var response = await http.PostAsJsonAsync("/tasks", new NewTodo(title), TodoJson.Default.NewTodo))
            {
                if (!response.IsSuccessStatusCode)
                {
                    var problem = await response.Content.ReadFromJsonAsync(TodoJson.Default.Problem);
                    Console.Error.WriteLine($"error: {problem?.Error}");
                    return 1;
                }
                var created = await response.Content.ReadFromJsonAsync(TodoJson.Default.TodoItem);
                Console.WriteLine($"added {created?.Id}");
                return 0;
            }

        case ["done", var text] when long.TryParse(text, out var id):
            using (var response = await http.PutAsync(new Uri($"/tasks/{id}/done", UriKind.Relative), null))
            {
                if (!response.IsSuccessStatusCode)
                {
                    Console.Error.WriteLine($"error: there is no task {id}");
                    return 1;
                }
                Console.WriteLine($"done {id}");
                return 0;
            }

        default:
            Console.Error.WriteLine("usage: todo list | add <title> | done <id>");
            return 2;
    }
}
catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
{
    Console.Error.WriteLine($"error: cannot reach {server}");
    return 3;
}
```

- **`switch (args)`** dengan pola daftar membaca baris perintah: `["add", var title]` cocok dengan
  tepat dua kata dan memberi nama pada kata kedua.
- **Kode keluar adalah hasilnya.** Skrip dan program lain membaca kode itu, bukan teksnya.

| Kode keluar | Arti |
| --- | --- |
| 0 | selesai |
| 1 | server menolak (judul salah, tugas tidak ada) |
| 2 | cara pakai salah |
| 3 | server tidak bisa dihubungi |

## Publish

::: code-group

```powershell [PowerShell]
cure publish --target win-x64 --output out
```

```bash [bash]
cure publish --target linux-x64 --output out
```

:::

::: code-group

```text [Windows]
Main executable:       5.25 MB (5,505,536 B)
```

```text [Linux]
Main executable:       6.32 MB (6,626,752 B)
```

:::

Satu berkas, dan mesin yang menjalankannya tidak butuh .NET. `--output out` menaruhnya di folder `out`
supaya jalurnya pendek.

## Pakai

::: code-group

```powershell [PowerShell]
.\out\Todo.exe add "write the tutorial"
.\out\Todo.exe add "record it on two systems"
.\out\Todo.exe done 1
.\out\Todo.exe list
```

```bash [bash]
./out/Todo add "write the tutorial"
./out/Todo add "record it on two systems"
./out/Todo done 1
./out/Todo list
```

:::

```text
added 1
added 2
done 1
  1 [x] write the tutorial
  2 [ ] record it on two systems
```

Nomornya melanjutkan isi database-mu; kalau kamu sudah menambah satu tugas di halaman sebelumnya,
punyamu mulai dari 2.

## Saat ada yang salah

::: code-group

```powershell [PowerShell]
.\out\Todo.exe add "   "; $LASTEXITCODE
.\out\Todo.exe done 99; $LASTEXITCODE
.\out\Todo.exe; $LASTEXITCODE
```

```bash [bash]
./out/Todo add "   "; echo $?
./out/Todo done 99; echo $?
./out/Todo; echo $?
```

:::

```text
error: title is required
1
error: there is no task 99
1
usage: todo list | add <title> | done <id>
2
```

Pesan pertama ditulis oleh API (`TodoRules`), dibawa pulang sebagai JSON, lalu dicetak oleh alat ini.

Sekarang hentikan API (Ctrl+C di terminalnya) dan tanya lagi:

::: code-group

```powershell [PowerShell]
.\out\Todo.exe list; $LASTEXITCODE
```

```bash [bash]
./out/Todo list; echo $?
```

:::

```text
error: cannot reach http://localhost:5000/
3
```

## Server lain

Alamatnya diambil dari variabel lingkungan `TODO_SERVER`, jadi berkas yang sama bisa dipakai terhadap
mesin mana pun yang menjalankan API-nya:

::: code-group

```powershell [PowerShell]
$env:TODO_SERVER = "http://192.168.1.20:5000"
```

```bash [bash]
export TODO_SERVER=http://192.168.1.20:5000
```

:::

## Yang sudah kamu punya

Dua program yang bekerja sama, keduanya native, dan keduanya tidak butuh .NET di tempat ia berjalan.
Pola yang sama berlaku untuk [layanan latar](/id/tutorial/07-worker). Halaman web dan jendela desktop
[masih dalam pengembangan](/id/platforms).
