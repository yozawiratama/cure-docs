# Creating a feature: `cure generate`

**Goal:** add a feature without thinking about where files go and without registering them, then watch
the build refuse when something was forgotten. About 10 minutes.

## Create a project

Work in an empty folder, outside any other .NET repository.

```powershell
cure new api Shop
cd Shop
```

## Create one feature

```powershell
cure g feature Todo
```

```text
created  Todo/Todo.cs
created  Todo/TodoService.cs
created  Todo/TodoEndpoints.cs
Registered at build time; Program.cs does not change.
```

`g` is short for `generate`. A feature has a **core** (its data and the work) and a **door** (how people
use it):

::: code-group

```csharp [Todo.cs]
namespace Shop;

public record Todo(int Id);
```

```csharp [TodoService.cs]
namespace Shop;

[Service(ServiceLifetime.Scoped)]
public sealed class TodoService
{
    public IEnumerable<Todo> All() => [];
}
```

```csharp [TodoEndpoints.cs]
namespace Shop;

[Endpoints]
public static class TodoEndpoints
{
    public static void Map(IEndpointRouteBuilder app)
    {
        app.MapGet("/todo", (TodoService service) => service.All());
    }
}
```

:::

Run `cure dev` and open `http://localhost:5000/todo`. The answer is `[]`: the endpoint is live, and
`Program.cs` did not change. Press `q` to stop.

## Let the build find what was forgotten

A service usually needs a place to keep its data. Replace `Todo/TodoService.cs`:

```csharp
namespace Shop;

public interface ITodoStore
{
    IEnumerable<Todo> All();
}

[Service(ServiceLifetime.Scoped)]
public sealed class TodoService(ITodoStore store)
{
    public IEnumerable<Todo> All() => store.All();
}
```

Nothing provides `ITodoStore` yet. In plain ASP.NET Core you find out while the program runs. Here:

```powershell
cure build
```

```text
Todo\TodoService.cs(8,2): error CWI0001: 'TodoService' needs 'ITodoStore', but nothing provides it.
Write a class that implements it and mark it [Service<ITodoStore>(ServiceLifetime.Scoped)], or register it in Program.cs.
```

Create `Todo/MemoryTodoStore.cs`:

```csharp
namespace Shop;

[Service<ITodoStore>(ServiceLifetime.Singleton)]
public sealed class MemoryTodoStore : ITodoStore
{
    private readonly List<Todo> _items = [new Todo(1)];

    public IEnumerable<Todo> All() => _items;
}
```

`cure build` succeeds, and `/todo` now answers `[{"id":1}]`.

An interface is written only when it is needed, as here, where the store really can be replaced.
`cure generate` never creates one for you.

## Lifetimes

The lifetime is always written out. `Singleton` lives as long as the program, `Scoped` as long as one
request. Swap them: make `TodoService` a `Singleton` and `MemoryTodoStore` `Scoped`, then build:

```text
Todo\TodoService.cs(8,2): error CWI0002: Singleton 'TodoService' would keep a scoped service alive
for the whole life of the program: TodoService -> ITodoStore.
Make it scoped, or make the service it uses a singleton.
```

Change them back before you go on.

## See what was written for you

`obj/Debug/net10.0/CureWiring.g.cs` is ordinary code you could write yourself:

```csharp
    static partial void AddServices(global::Microsoft.Extensions.DependencyInjection.IServiceCollection services)
    {
        services.AddSingleton<global::Shop.ITodoStore, global::Shop.MemoryTodoStore>();
        services.AddScoped<global::Shop.TodoService>();
    }
    static partial void MapEndpoints(global::Microsoft.AspNetCore.Builder.WebApplication app)
    {
        global::Shop.TodoEndpoints.Map(app);
    }
```

Registering by hand in `CureApp.Build(args, builder => ...)` still works, is checked as well, and wins
when both exist.

## In other projects the door is different

The core is the same in every kind of project. `feature` picks the door that fits:

| Project | Core | Door |
|---|---|---|
| `api` | `Todo.cs`, `TodoService.cs` | `TodoEndpoints.cs` |
| `worker` | the same | `TodoWorker.cs`, runs with the program |
| `console` | the same, without `[Service]` | `TodoCommand.cs`, you call it from `Program.cs` |

A console program has no container, so a service is created with `new TodoService()`. When you ask for
something that does not fit, nothing is written:

```text
error: 'command' does not fit here: this project is an API.
  next step: here you can create: model, service, endpoint, worker, feature.
```

In a project with a [front end](/tutorial/full-stack), the address of a new endpoint starts with
`/api/`, and its function is in `web/src/cure.gen.ts` after the build.

## Worth remembering

- `cure g model Billing/Invoice` puts the file in `Billing/`.
- Add `--dry-run` to look first without writing.
- An existing file is never overwritten.
- All files use one namespace, the project's own. So a type name is used once.
- A project created before this version needs the new `cure/` folder: create a new project with
  `cure new` and copy its `cure/` folder.

The full rules of the check are in [Diagnostics](/reference/diagnostics#service-registration-cwi).
What is not proven is in [Limits](/limits#cure-generate-and-registration).
