# Web pages

::: warning Still in development
There is no `cure new web` yet and no step-by-step tutorial. This page states what a trial on
20 December 2026 proved and what it did not.
:::

## What works today

An API project can already serve pages, published as NativeAOT (Windows x64, 12.83 MB):

```csharp
var app = CureApp.Build(args);

app.UseDefaultFiles();
app.UseStaticFiles();   // serves the files in the wwwroot folder
app.MapGet("/hello", () => Results.Content("<!doctype html><h1>Hello from the server</h1>", "text/html"));

await app.RunAsync();
```

- Files in `wwwroot` (HTML, CSS, JavaScript) were served with the right content type.
- An endpoint returned HTML built on the server.
- A JSON endpoint in the same program kept working, so a static page can call the API beside it.

## What does not work

Razor components were refused. `AddRazorComponents()` is marked by .NET as needing code that NativeAOT
removes (warning `IL2026`), and `cure publish` stopped with exit code 6. Razor Pages, MVC views, and
Blazor were not tried.

## What is missing

- a project template and a tutorial;
- a way to write HTML templates that is checked at build time and needs no reflection;
- a recording on Linux.
