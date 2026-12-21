# API yang lebih besar: daftar tugas

**Tujuan:** membangun API yang menyimpan data, memeriksa masukan, menjawab dengan kode status yang
tepat, dan punya tes. Sekitar 20 menit.

Ini bagian pertama dari satu aplikasi kecil, **Tasks**. [Halaman berikutnya](/id/tutorial/tasks-cli)
menambahkan alat baris perintah yang berbicara dengannya.

| Permintaan | Yang dilakukan | Jawaban |
| --- | --- | --- |
| `GET /tasks` | daftar semua tugas | 200 |
| `GET /tasks/{id}` | satu tugas | 200, 404 |
| `POST /tasks` | tambah tugas | 201, 400 |
| `PUT /tasks/{id}/done` | tandai selesai | 204, 404 |
| `DELETE /tasks/{id}` | hapus | 204, 404 |

## Buat proyek

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
cure new api Tasks
Set-Location Tasks
cure add Sqlite
Remove-Item Greeting.cs, tests\Tasks.Tests\GreetingTests.cs
```

```bash [bash]
cd ~/work/cure-try
cure new api Tasks
cd Tasks
cure add Sqlite
rm Greeting.cs tests/Tasks.Tests/GreetingTests.cs
```

:::

Datanya disimpan di SQLite, database yang tinggal di satu berkas. `Sqlite` adalah nama pendek yang
dikenal `cure` versi ini: ia mencetak `Sqlite -> Microsoft.Data.Sqlite` lalu menjalankan
`dotnet add package Microsoft.Data.Sqlite` (paket Microsoft, versi 11.0.1 saat halaman ini direkam).
`cure list --all` menampilkan semua nama pendek; nama bertitik dipakai apa adanya. Baris terakhir menghapus tipe contoh dan
tesnya; kamu akan menulis punyamu sendiri.

## Datanya

Buat `Todo.cs`:

```csharp
namespace Tasks;

public sealed record TodoItem(long Id, string Title, bool Done);

public sealed record NewTodo(string Title);

public sealed record Problem(string Error);
```

Tiga record: yang dikembalikan API, yang diterimanya, dan yang dikatakannya saat menolak. Cure
mendaftarkan setiap record di proyek untuk JSON sebelum compiler berjalan, jadi tidak ada lagi yang
perlu ditulis.

## Aturannya

Buat `TodoRules.cs`:

```csharp
namespace Tasks;

public static class TodoRules
{
    public const int MaxTitleLength = 200;

    /// <summary>Returns null when the title is acceptable, otherwise the reason it is not.</summary>
    public static string? Check(string? title)
    {
        if (string.IsNullOrWhiteSpace(title)) return "title is required";
        if (title.Trim().Length > MaxTitleLength) return $"title is longer than {MaxTitleLength} characters";
        return null;
    }
}
```

Aturannya fungsi biasa, terpisah dari HTTP dan dari database. Itu yang membuatnya mudah dites.

## Penyimpanannya

Buat `TodoStore.cs`:

```csharp
namespace Tasks;

public sealed class TodoStore(string databasePath)
{
    private readonly string _connection = $"Data Source={databasePath}";

    public async Task InitAsync()
    {
        await using var db = await OpenAsync();
        await using var command = db.CreateCommand();
        command.CommandText = "create table if not exists todo (id integer primary key, title text not null, done integer not null)";
        await command.ExecuteNonQueryAsync();
    }

    public async Task<List<TodoItem>> AllAsync()
    {
        var items = new List<TodoItem>();
        await using var db = await OpenAsync();
        await using var command = db.CreateCommand();
        command.CommandText = "select id, title, done from todo order by id";
        await using var reader = await command.ExecuteReaderAsync();
        while (await reader.ReadAsync())
            items.Add(new TodoItem(reader.GetInt64(0), reader.GetString(1), reader.GetBoolean(2)));
        return items;
    }

    public async Task<TodoItem?> FindAsync(long id) => (await AllAsync()).Find(item => item.Id == id);

    public async Task<TodoItem> AddAsync(string title)
    {
        await using var db = await OpenAsync();
        await using var command = db.CreateCommand();
        command.CommandText = "insert into todo (title, done) values ($title, 0) returning id";
        command.Parameters.AddWithValue("$title", title);
        var id = (long)(await command.ExecuteScalarAsync())!;
        return new TodoItem(id, title, false);
    }

    public Task<bool> MarkDoneAsync(long id) => ChangeAsync("update todo set done = 1 where id = $id", id);

    public Task<bool> DeleteAsync(long id) => ChangeAsync("delete from todo where id = $id", id);

    private async Task<bool> ChangeAsync(string sql, long id)
    {
        await using var db = await OpenAsync();
        await using var command = db.CreateCommand();
        command.CommandText = sql;
        command.Parameters.AddWithValue("$id", id);
        return await command.ExecuteNonQueryAsync() == 1;
    }

    private async Task<SqliteConnection> OpenAsync()
    {
        var db = new SqliteConnection(_connection);
        await db.OpenAsync();
        return db;
    }
}
```

Setiap panggilan database di-`await`. Panggilan sinkron seperti `ExecuteNonQuery()` di dalam method
async akan menahan satu thread selama disk bekerja; Cure melaporkannya sebagai
[`CURE1005`](/id/reference/diagnostics). Nilai masuk lewat parameter (`$title`, `$id`), tidak pernah
dengan menempelkan teks ke dalam SQL.

::: tip Tanpa baris `using`
Tidak ada `using Microsoft.Data.Sqlite;` di bagian atas, dan tidak akan ada di halaman-halaman ini.
Kalau sebuah nama seperti `SqliteConnection` punya tepat satu asal di antara dependensi proyek, Cure
menuliskan impornya saat build. [AutoImport](/id/tutorial/06-autoimport) menunjukkan apa yang terjadi
kalau asalnya ada dua.
:::

## Endpoint-nya

Ganti isi `Program.cs`:

```csharp
var app = CureApp.Build(args);

var store = new TodoStore(app.Configuration["Tasks:Database"] ?? "tasks.db");
await store.InitAsync();

app.MapGet("/tasks", () => store.AllAsync());

app.MapGet("/tasks/{id:long}", async Task<Results<Ok<TodoItem>, NotFound>> (long id) =>
    await store.FindAsync(id) is { } item ? TypedResults.Ok(item) : TypedResults.NotFound());

app.MapPost("/tasks", async Task<Results<Created<TodoItem>, BadRequest<Problem>>> (NewTodo todo) =>
{
    if (TodoRules.Check(todo.Title) is { } reason) return TypedResults.BadRequest(new Problem(reason));
    var item = await store.AddAsync(todo.Title.Trim());
    return TypedResults.Created($"/tasks/{item.Id}", item);
});

app.MapPut("/tasks/{id:long}/done", async Task<Results<NoContent, NotFound>> (long id) =>
    await store.MarkDoneAsync(id) ? TypedResults.NoContent() : TypedResults.NotFound());

app.MapDelete("/tasks/{id:long}", async Task<Results<NoContent, NotFound>> (long id) =>
    await store.DeleteAsync(id) ? TypedResults.NoContent() : TypedResults.NotFound());

await app.RunAsync();
```

Dua hal yang perlu diperhatikan:

- **`Results<Ok<TodoItem>, NotFound>`** menyebut setiap jawaban yang bisa diberikan sebuah endpoint.
  Compiler lalu menolak `return` yang tidak ada di daftar, dan Cure bisa memeriksa bahwa setiap tipe
  dikenal oleh pembangkit JSON ([`CURE3002`](/id/reference/diagnostics)).
- **`{id:long}`** membuat rute hanya cocok dengan angka. `GET /tasks/abc` menjadi 404 tanpa kode
  darimu.

## Konfigurasi

Jalur database diambil dari setelan `Tasks:Database`, dan kalau tidak ada memakai `tasks.db` di folder
tempat program dijalankan. Untuk menaruhnya di tempat lain, tambahkan ini ke `appsettings.json`:

```json
{
  "Tasks": {
    "Database": "C:\\data\\tasks.db"
  }
}
```

atau setel variabel lingkungan `Tasks__Database` (dua garis bawah) tanpa menyentuh berkas apa pun.

## Tes

Buat `tests/Tasks.Tests/TodoRulesTests.cs`: Proyek tes adalah proyek .NET biasa tanpa AutoImport, jadi di sini `using` ditulis.

```csharp
using Tasks;
using Xunit;

public class TodoRulesTests
{
    [Theory]
    [InlineData("buy milk", null)]
    [InlineData("", "title is required")]
    [InlineData("   ", "title is required")]
    public void Check_explains_what_is_wrong(string title, string? expected) =>
        Assert.Equal(expected, TodoRules.Check(title));

    [Fact]
    public void Check_rejects_a_title_that_is_too_long() =>
        Assert.NotNull(TodoRules.Check(new string('x', TodoRules.MaxTitleLength + 1)));
}
```

::: code-group

```powershell [PowerShell]
cure test
```

```bash [bash]
cure test
```

:::

```text
Passed!  - Failed:     0, Passed:     4, Skipped:     0, Total:     4, Duration: 9 ms - Tasks.Tests.dll (net10.0)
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

Tunggu `Now listening on: http://localhost:5000`, lalu buka **terminal kedua**. Tambah satu tugas dan
tampilkan daftarnya:

::: code-group

```powershell [PowerShell]
Invoke-RestMethod -Method Post -Uri http://localhost:5000/tasks -ContentType application/json -Body '{"title":"write the tutorial"}'
Invoke-RestMethod http://localhost:5000/tasks
```

```bash [bash]
curl -s -X POST -H "content-type: application/json" -d '{"title":"write the tutorial"}' http://localhost:5000/tasks
curl -s http://localhost:5000/tasks
```

:::

::: code-group

```text [Windows]
id title               done
-- -----               ----
 1 write the tutorial False

id title               done
-- -----               ----
 1 write the tutorial False
```

```text [Linux]
{"id":1,"title":"write the tutorial","done":false}
[{"id":1,"title":"write the tutorial","done":false}]
```

:::

Sekarang dua penolakan: judul kosong, dan tugas yang tidak ada.

::: code-group

```powershell [PowerShell]
try { Invoke-RestMethod -Method Post -Uri http://localhost:5000/tasks -ContentType application/json -Body '{"title":""}' } catch { [int]$_.Exception.Response.StatusCode }
try { Invoke-RestMethod http://localhost:5000/tasks/99 } catch { [int]$_.Exception.Response.StatusCode }
```

```bash [bash]
curl -s -o /dev/null -w '%{http_code}\n' -X POST -H "content-type: application/json" -d '{"title":""}' http://localhost:5000/tasks
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:5000/tasks/99
```

:::

```text
400
404
```

Biarkan API tetap jalan kalau kamu lanjut ke halaman berikutnya. Kalau tidak, hentikan dengan Ctrl+C.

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
Main executable:       14.30 MB (14,991,360 B)
Native dependencies:   1.88 MB (1,972,224 B)
```

```text [Linux]
Main executable:       14.10 MB (14,785,512 B)
```

:::

Aplikasinya tidak lagi satu berkas. Mesin SQLite adalah kode native dan ikut di samping executable:
`e_sqlite3.dll` di Windows, `libe_sqlite3.so` (1,4 MB) di Linux. Salin kedua berkas ke mesin tujuan.
Mesin itu tetap tidak butuh .NET.

## Yang sudah kamu punya

API dengan lima endpoint, database, pemeriksaan masukan, tes, dan publish native. Berikutnya:
[alat baris perintah](/id/tutorial/tasks-cli) yang memakainya.
