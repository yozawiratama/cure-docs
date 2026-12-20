# Desktop

::: warning Still in development
There is no `cure new desktop` yet and no step-by-step tutorial. This page states what a trial on
20 December 2026 proved and what it did not.
:::

## What works today

A console project with the [Avalonia](https://avaloniaui.net) packages (12.2.2) was published with
`cure publish --target win-x64` and opened a window on Windows 11:

| Measured | Value |
| --- | --- |
| Executable | 17.48 MB |
| Native libraries beside it (3 files) | 18.0 MB |
| Memory with one empty window | 113 MB |

The window was written in C# only, without XAML files.

## What is not proven

- Linux and macOS: not tried.
- XAML files and data binding: not tried.
- `cure smoke` only proves the program starts; it does not open the window.
- WinForms and WPF: not tried.

## What is missing

- a project template and a tutorial;
- a smoke test that shows a window and closes it;
- a decision on which UI library Cure stands behind.
