# Jendela desktop

::: warning Eksperimental
Belum ada `cure new desktop`. Halaman ini membangun di atas templat `console` dengan
[Avalonia](https://avaloniaui.net), library UI yang mendukung NativeAOT. Jendelanya baru terbukti di
Windows 11; lihat [yang belum terbukti](#yang-belum-terbukti) di akhir.
:::

**Tujuan:** jendela yang menampilkan daftar tugas dan menambah satu, dipublish sebagai program native.
Sekitar 15 menit.

Kamu butuh API Tasks berjalan di terminal lain (`cure dev` di folder `Tasks`).

## Buat proyek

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

Halaman ini direkam dengan Avalonia 12.2.2.

Buka `TasksDesk.csproj` dan ubah `<OutputType>Exe</OutputType>` menjadi:

```xml
<OutputType>WinExe</OutputType>
```

Tanpa itu, Windows membuka jendela console hitam di belakang jendelamu.

## Tipe dan JSON-nya

Buat `Todo.cs`, idenya sama seperti di [Alat baris perintah](/id/tutorial/tasks-cli):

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

## Jendelanya

Buat `MainWindow.cs`:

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

Jendelanya disusun dengan C#, tanpa berkas XAML: kotak teks dan tombol di atas, daftar di tengah, baris
status di bawah. Dua handler `async` itu menunggu API dengan `await`, jadi jendela tidak pernah membeku
selama permintaan sedang berjalan.

## Programnya

Ganti isi `Program.cs`:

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

`--smoke` dipertahankan supaya `cure smoke` tetap bekerja. Ia membuktikan programnya mulai; ia tidak
membuka jendela.

## Publish dan jalankan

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

Jendela berjudul **Tasks** terbuka dan menampilkan tugas dari API, dengan `3 task(s)` (atau jumlahmu
sendiri) di bawah. Ketik judul lalu tekan **Add**: daftarnya bertambah. Tekan **Add** dengan kotak
kosong: baris status berbunyi `refused: title is required`. Hentikan API lalu tekan **Add** lagi:
bunyinya `cannot reach http://localhost:5000/`.

Library native di samping executable itulah yang menggambar jendelanya (Skia, HarfBuzz, dan di Windows
ANGLE). Salin seluruh folder `out`, tanpa berkas `.pdb` atau `.dbg`, ke mesin tujuan. Mesin itu tidak
butuh .NET.

## Yang belum terbukti

- **Linux:** programnya terbangun, ter-publish, dan mulai, tetapi mesin uji (Ubuntu di WSL) tidak punya
  layar, jadi ia berhenti dengan `XOpenDisplay failed`. Belum ada yang melihat jendelanya di Linux.
- **macOS:** belum dicoba.
- **Jendela di Windows** diperiksa oleh skrip lewat Windows UI Automation (judul, daftar, tiga pesan
  status), bukan dengan mata. Memory dengan jendela terbuka 120 MB.
- **Berkas XAML dan data binding:** belum dicoba. Keduanya lebih bergantung pada refleksi daripada
  jendela yang disusun dengan kode.
- **WinForms dan WPF:** belum dicoba.
- **Pilihan Avalonia** adalah pilihan halaman ini, belum pilihan Cure. Library UI mana yang didukung
  Cure masih terbuka.

Itu halaman terakhir bagian ini. Bagian berikutnya menunjukkan apa yang ditambahkan Cure pada .NET
biasa, mulai dari [Analyzer menangkap kesalahan](/id/tutorial/02-analyzers).
