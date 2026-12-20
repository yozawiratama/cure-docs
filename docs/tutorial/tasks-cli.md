# A command-line tool

**Goal:** build `todo`, a console program that talks to the Tasks API: arguments, exit codes, JSON
without reflection, and one small file you can hand to someone. About 15 minutes.

You need the API from [the previous page](/tutorial/tasks-api) running in another terminal (`cure dev`
in the `Tasks` folder).

## Create the project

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

## The types and their JSON

Create `Todo.cs`:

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

The records are the same three as in the API. The class at the bottom is new. In an API project Cure
writes it for you; a console project has no `CureApp`, so you write it: one `[JsonSerializable]` line
per type that crosses the wire. The compiler then generates the reading and writing code, and nothing
is looked up at run time. That is what lets NativeAOT keep the program small.

## The program

Replace `Program.cs`:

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

- **`switch (args)`** with list patterns reads the command line: `["add", var title]` matches exactly
  two words and names the second one.
- **The exit code is the result.** Scripts and other programs read it, not the text.

| Exit code | Meaning |
| --- | --- |
| 0 | done |
| 1 | the server refused (bad title, no such task) |
| 2 | wrong usage |
| 3 | the server cannot be reached |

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

One file, no .NET needed on the machine that runs it. `--output out` puts it in the `out` folder so
the path stays short.

## Use it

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

The numbers continue from whatever is already in your database; if you added a task on the previous
page, yours start at 2.

## When it goes wrong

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

The first message was written by the API (`TodoRules`), carried back as JSON, and printed by the tool.

Now stop the API (Ctrl+C in its terminal) and ask again:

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

## Another server

The address comes from the environment variable `TODO_SERVER`, so the same file works against any
machine that runs the API:

::: code-group

```powershell [PowerShell]
$env:TODO_SERVER = "http://192.168.1.20:5000"
```

```bash [bash]
export TODO_SERVER=http://192.168.1.20:5000
```

:::

## What you have

Two programs that work together, both native, neither needing .NET where it runs. The same pattern
serves a [background service](/tutorial/07-worker). Pages and windows are
[still in development](/platforms).
