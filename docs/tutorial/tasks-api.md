# A larger API: a task list

**Goal:** build an API that stores data, checks its input, answers with the right status codes, and has
a test. About 20 minutes.

This is the first part of one small application, **Tasks**. The [next page](/tutorial/tasks-cli) adds a
command-line tool that talks to it.

| Request | What it does | Answers |
| --- | --- | --- |
| `GET /tasks` | list every task | 200 |
| `GET /tasks/{id}` | one task | 200, 404 |
| `POST /tasks` | add a task | 201, 400 |
| `PUT /tasks/{id}/done` | mark it done | 204, 404 |
| `DELETE /tasks/{id}` | remove it | 204, 404 |

## Create the project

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

The data is kept in SQLite, a database that lives in one file. `Sqlite` is a short name that this
`cure` version knows: it prints `Sqlite -> Microsoft.Data.Sqlite` and runs
`dotnet add package Microsoft.Data.Sqlite` (Microsoft's package, version 11.0.1 when this page was
recorded). `cure list --all` shows every short name; a name with a dot is used as written. The last line removes the sample type and
its test; you will write your own.

## The data

Create `Todo.cs`:

```csharp
namespace Tasks;

public sealed record TodoItem(long Id, string Title, bool Done);

public sealed record NewTodo(string Title);

public sealed record Problem(string Error);
```

Three records: what the API returns, what it accepts, and what it says when it refuses. Cure registers
every record of the project for JSON before the compiler runs, so there is nothing else to write.

## The rules

Create `TodoRules.cs`:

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

The rule is a plain function, apart from HTTP and from the database. That is what makes it easy to test.

## The store

Create `TodoStore.cs`:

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

Every database call is awaited. A synchronous call such as `ExecuteNonQuery()` inside an async method
would hold a thread while the disk works; Cure reports that as
[`CURE1005`](/reference/diagnostics). Values go in through parameters (`$title`, `$id`), never by
gluing text into the SQL.

::: tip No `using` lines
There is no `using Microsoft.Data.Sqlite;` at the top, and there will be none on these pages. When a
name such as `SqliteConnection` has exactly one possible origin among the project's dependencies, Cure
writes the import during the build. [AutoImport](/tutorial/06-autoimport) shows what happens when there
are two.
:::

## The endpoints

Replace `Program.cs`:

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

Two things to notice:

- **`Results<Ok<TodoItem>, NotFound>`** names every answer an endpoint can give. The compiler then
  refuses a `return` that is not on the list, and Cure can check that each type is known to the JSON
  generator ([`CURE3002`](/reference/diagnostics)).
- **`{id:long}`** makes the route match only numbers. `GET /tasks/abc` is a 404 without any code of yours.

## Configuration

The database path comes from the setting `Tasks:Database`, and falls back to `tasks.db` in the folder
the program runs in. To put it elsewhere, add this to `appsettings.json`:

```json
{
  "Tasks": {
    "Database": "C:\\data\\tasks.db"
  }
}
```

or set the environment variable `Tasks__Database` (two underscores) without touching any file.

## A test

Create `tests/Tasks.Tests/TodoRulesTests.cs`: The test project is a plain .NET project without AutoImport, so here the `using` lines are written.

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

## Run it

::: code-group

```powershell [PowerShell]
cure dev
```

```bash [bash]
cure dev
```

:::

Wait for `Now listening on: http://localhost:5000`, then open a **second terminal**. Add a task and
list them:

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

Now the two refusals: an empty title, and a task that does not exist.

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

Leave the API running if you are going on to the next page. Otherwise stop it with Ctrl+C.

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
Main executable:       11.95 MB (12,528,640 B)
Native dependencies:   1.88 MB (1,972,224 B)
```

```text [Linux]
Main executable:       13.82 MB (14,495,160 B)
```

:::

The application is no longer a single file. SQLite's engine is native code, and it ships beside the
executable: `e_sqlite3.dll` on Windows, `libe_sqlite3.so` (1.4 MB) on Linux. Copy both files to the
target machine. It still needs no .NET.

## What you have

An API with five endpoints, a database, input checks, a test, and a native publish. Next:
[a command-line tool](/tutorial/tasks-cli) that uses it.
