# Membuat fitur: `cure generate`

**Tujuan:** menambah fitur tanpa memikirkan letak berkas dan tanpa mendaftarkannya, lalu melihat build
menolak saat ada yang terlupa. Sekitar 10 menit.

## Buat proyek

Kerjakan di folder kosong, di luar repositori .NET lain.

```powershell
cure new api Shop
cd Shop
```

## Buat satu fitur

```powershell
cure g feature Todo
```

```text
created  Todo/Todo.cs
created  Todo/TodoService.cs
created  Todo/TodoEndpoints.cs
Registered at build time; Program.cs does not change.
```

`g` adalah singkatan dari `generate`. Satu fitur punya **inti** (data dan pekerjaannya) dan **pintu**
(cara orang memakainya):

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

Jalankan `cure dev`, lalu buka `http://localhost:5000/todo`. Jawabannya `[]`: endpoint itu sudah hidup,
padahal `Program.cs` tidak berubah. Tekan `q` untuk berhenti.

## Biarkan build menemukan yang terlupa

Service biasanya butuh tempat menyimpan data. Ganti isi `Todo/TodoService.cs`:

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

Belum ada yang menyediakan `ITodoStore`. Di ASP.NET Core biasa, ini baru ketahuan saat program
berjalan. Di sini:

```powershell
cure build
```

```text
Todo\TodoService.cs(8,2): error CWI0001: 'TodoService' needs 'ITodoStore', but nothing provides it.
Write a class that implements it and mark it [Service<ITodoStore>(ServiceLifetime.Scoped)], or register it in Program.cs.
```

Buat `Todo/MemoryTodoStore.cs`:

```csharp
namespace Shop;

[Service<ITodoStore>(ServiceLifetime.Singleton)]
public sealed class MemoryTodoStore : ITodoStore
{
    private readonly List<Todo> _items = [new Todo(1)];

    public IEnumerable<Todo> All() => _items;
}
```

`cure build` berhasil, dan `/todo` sekarang menjawab `[{"id":1}]`.

Interface hanya dibuat saat dibutuhkan, seperti di sini, tempat penyimpanannya memang bisa diganti.
`cure generate` tidak pernah membuatkannya untukmu.

## Umur service

Umur selalu tertulis. `Singleton` hidup sepanjang program, `Scoped` hidup selama satu request. Tukar
keduanya: `TodoService` menjadi `Singleton` dan `MemoryTodoStore` menjadi `Scoped`, lalu bangun:

```text
Todo\TodoService.cs(8,2): error CWI0002: Singleton 'TodoService' would keep a scoped service alive
for the whole life of the program: TodoService -> ITodoStore.
Make it scoped, or make the service it uses a singleton.
```

Kembalikan seperti semula sebelum lanjut.

## Lihat yang ditulis untukmu

`obj/Debug/net10.0/CureWiring.g.cs` adalah kode biasa yang bisa kamu tulis sendiri:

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

Mendaftarkan dengan tangan di `CureApp.Build(args, builder => ...)` tetap bekerja, ikut diperiksa, dan
menang bila keduanya ada.

## Di proyek lain, pintunya berbeda

Intinya sama di semua jenis proyek. `feature` memilih pintu yang cocok:

| Proyek | Inti | Pintu |
|---|---|---|
| `api` | `Todo.cs`, `TodoService.cs` | `TodoEndpoints.cs` |
| `worker` | sama | `TodoWorker.cs`, berjalan bersama program |
| `console` | sama, tanpa `[Service]` | `TodoCommand.cs`, kamu panggil dari `Program.cs` |

Program console tidak memakai container, jadi service dibuat dengan `new TodoService()`. Kalau kamu
meminta yang tidak cocok, tidak ada yang ditulis:

```text
error: 'command' does not fit here: this project is an API.
  next step: here you can create: model, service, endpoint, worker, feature.
```

Di proyek dengan [front end](/id/tutorial/full-stack), alamat endpoint baru diawali `/api/`, dan
fungsinya langsung ada di `web/src/cure.gen.ts` setelah build.

## Yang perlu diingat

- `cure g model Billing/Invoice` menaruh berkasnya di `Billing/`.
- Tambahkan `--dry-run` untuk melihat dulu tanpa menulis.
- Berkas yang sudah ada tidak pernah ditimpa.
- Semua berkas memakai satu namespace, yaitu namespace proyek. Jadi satu nama tipe dipakai sekali.
- Proyek yang dibuat sebelum versi ini perlu folder `cure/` yang baru: buat proyek baru dengan
  `cure new`, lalu salin folder `cure/`-nya.

Aturan lengkap pemeriksaannya ada di [Diagnostik](/id/reference/diagnostics#pendaftaran-service-cwi).
Yang belum terbukti ada di [Batas](/id/limits#cure-generate-dan-pendaftaran).
