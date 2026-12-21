# A desktop window

::: warning Experimental
There is no `cure new desktop` yet. This page builds on the `console` template with
[Avalonia](https://avaloniaui.net), a UI library that supports NativeAOT. The window was proven on
Windows 11 only; see [what is not proven](#what-is-not-proven) at the end.
:::

**Goal:** a window that lists the tasks and adds one, published as a native program. About 15 minutes.

You need the Tasks API running in another terminal (`cure dev` in the `Tasks` folder).

## Create the project

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
cure new console TasksDesk
Set-Location TasksDesk
dotnet add package Avalonia
dotnet add package Avalonia.Desktop
dotnet add package Avalonia.Themes.Fluent
```

```bash [bash]
cd ~/work/cure-try
cure new console TasksDesk
cd TasksDesk
dotnet add package Avalonia
dotnet add package Avalonia.Desktop
dotnet add package Avalonia.Themes.Fluent
```

:::

These pages were recorded with Avalonia 12.2.2.

Open `TasksDesk.csproj` and change `<OutputType>Exe</OutputType>` to:

```xml
<OutputType>WinExe</OutputType>
```

Without it, Windows opens a black console window behind your window.

## The types and their JSON

Create `Todo.cs`, the same idea as in [A command-line tool](/tutorial/tasks-cli):

```csharp
using System.Text.Json;
using System.Text.Json.Serialization;

namespace TasksDesk;

public sealed record TodoItem(long Id, string Title, bool Done);

public sealed record NewTodo(string Title);

public sealed record Problem(string Error);

[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(List<TodoItem>))]
[JsonSerializable(typeof(TodoItem))]
[JsonSerializable(typeof(NewTodo))]
[JsonSerializable(typeof(Problem))]
internal sealed partial class TodoJson : JsonSerializerContext;
```

## The window

Create `MainWindow.cs`:

```csharp
using System.Net.Http.Json;
using Avalonia.Controls;
using Avalonia.Layout;

namespace TasksDesk;

internal sealed class MainWindow : Window
{
    private readonly HttpClient _http;
    private readonly TextBox _title = new() { Width = 260 };
    private readonly ListBox _list = new();
    private readonly TextBlock _status = new() { Margin = new Avalonia.Thickness(0, 8, 0, 0) };

    public MainWindow(HttpClient http)
    {
        _http = http;
        Title = "Tasks";
        Width = 420;
        Height = 360;

        var add = new Button { Content = "Add", Margin = new Avalonia.Thickness(8, 0, 0, 0) };
        add.Click += async (_, _) => await AddAsync();

        var top = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Avalonia.Thickness(0, 0, 0, 8) };
        top.Children.Add(_title);
        top.Children.Add(add);

        var root = new DockPanel { Margin = new Avalonia.Thickness(12) };
        DockPanel.SetDock(top, Dock.Top);
        DockPanel.SetDock(_status, Dock.Bottom);
        root.Children.Add(top);
        root.Children.Add(_status);
        root.Children.Add(_list);
        Content = root;

        Opened += async (_, _) => await RefreshAsync();
    }

    private async Task RefreshAsync()
    {
        try
        {
            var items = await _http.GetFromJsonAsync("/tasks", TodoJson.Default.ListTodoItem) ?? [];
            _list.ItemsSource = items.Select(item => $"{(item.Done ? "[x]" : "[ ]")} {item.Title}").ToList();
            _status.Text = $"{items.Count} task(s)";
        }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
        {
            _status.Text = $"cannot reach {_http.BaseAddress}";
        }
    }

    private async Task AddAsync()
    {
        try
        {
            using var response = await _http.PostAsJsonAsync("/tasks", new NewTodo(_title.Text ?? ""), TodoJson.Default.NewTodo);
            if (!response.IsSuccessStatusCode)
            {
                var problem = await response.Content.ReadFromJsonAsync(TodoJson.Default.Problem);
                _status.Text = $"refused: {problem?.Error}";
                return;
            }
            _title.Text = "";
            await RefreshAsync();
        }
        catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
        {
            _status.Text = $"cannot reach {_http.BaseAddress}";
        }
    }
}
```

The window is built in C#, without XAML files: a text box and a button on top, a list in the middle, a
status line at the bottom. The two `async` handlers await the API, so the window never freezes while a
request is on its way.

## The program

Replace `Program.cs`:

```csharp
using Avalonia;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Themes.Fluent;

namespace TasksDesk;

internal static class Program
{
    [STAThread]
    public static int Main(string[] args)
    {
        if (args.Contains("--smoke"))
        {
            // Smoke mode for `cure smoke`: proof that the executable runs on the target machine.
            Console.WriteLine("smoke: ok");
            return 0;
        }
        return AppBuilder.Configure<DeskApp>().UsePlatformDetect().StartWithClassicDesktopLifetime(args);
    }
}

internal sealed class DeskApp : Application
{
    public override void Initialize() => Styles.Add(new FluentTheme());

    public override void OnFrameworkInitializationCompleted()
    {
        if (ApplicationLifetime is IClassicDesktopStyleApplicationLifetime desktop)
        {
            var server = new Uri(Environment.GetEnvironmentVariable("TODO_SERVER") ?? "http://localhost:5000");
            var http = new HttpClient { BaseAddress = server, Timeout = TimeSpan.FromSeconds(5) };
            desktop.MainWindow = new MainWindow(http);
            desktop.Exit += (_, _) => http.Dispose();
        }
        base.OnFrameworkInitializationCompleted();
    }
}
```

`--smoke` is kept so that `cure smoke` still works. It proves that the program starts; it does not open
the window.

## Publish and run

::: code-group

```powershell [PowerShell]
cure publish --target win-x64 --output out
.\out\TasksDesk.exe
```

```bash [bash]
cure publish --target linux-x64 --output out
./out/TasksDesk
```

:::

::: code-group

```text [Windows]
Main executable:       20.38 MB (21,368,832 B)
Native dependencies:   17.97 MB (18,839,080 B)
```

```text [Linux]
Main executable:       22.31 MB (23,395,600 B)
Native dependencies:   13.33 MB (13,978,336 B)
```

:::

A window titled **Tasks** opens and shows the tasks from the API, with `3 task(s)` (or your own count)
at the bottom. Type a title and press **Add**: the list grows. Press **Add** with the box empty: the
status line says `refused: title is required`. Stop the API and press **Add** again: it says
`cannot reach http://localhost:5000/`.

The native libraries beside the executable draw the window (Skia, HarfBuzz and, on Windows, ANGLE).
Copy the whole `out` folder, without the `.pdb` or `.dbg` files, to the target machine. It needs no
.NET.

## What is not proven

- **Linux:** the program builds, publishes, and starts, but the test machine (Ubuntu in WSL) has no
  display, so it stopped with `XOpenDisplay failed`. Nobody has seen the window on Linux.
- **macOS:** not tried.
- **The window on Windows** was checked by a script through Windows UI Automation (title, list, the
  three status messages), not by eye. Memory with the window open was 120 MB.
- **XAML files and data binding:** not tried. They lean on reflection more than code-built windows do.
- **WinForms and WPF:** not tried.
- **The choice of Avalonia** is this page's, not yet Cure's. Which UI library Cure stands behind is
  still open.

That was the last page of this part. The next part shows what Cure adds to plain .NET, starting with
[Analyzers catch mistakes](/tutorial/02-analyzers).
