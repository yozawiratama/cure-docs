# VS Code extension

The extension is thin. The `cure` CLI does all the work; the extension calls it, puts its findings in
the Problems panel, and shows the publish manifest. It does not replace C# Dev Kit.

::: warning Tested on Windows only
The extension has been run on Windows. It contains nothing Windows-specific that we know of, but it has
not been run on Linux or macOS yet.
:::

## Install

Make sure `cure --version` works ([Install](/start/install)), then build the
extension from the Cure source and install it. This needs [Node.js](https://nodejs.org). `CureSrc` is the
variable set on the install page.

::: code-group

```powershell [PowerShell]
Push-Location "$CureSrc\editors\vscode"
npx @vscode/vsce package
Pop-Location
code --install-extension "$CureSrc\editors\vscode\dotnet-cure-0.1.0.vsix"
```

```bash [bash]
(cd "$CURE_SRC/editors/vscode" && npx @vscode/vsce package)
code --install-extension "$CURE_SRC/editors/vscode/dotnet-cure-0.1.0.vsix"
```

:::

For C# IntelliSense and debugging, also install C# Dev Kit from the Marketplace. The Cure extension does
not need it.

## What is there

| Where | What |
|---|---|
| Command Palette (`Ctrl+Shift+P`, on macOS `Cmd+Shift+P`), type `Cure:` | New project, Build, Test, Dev, Diagnostics, Publish, Smoke, Doctor. **New project** creates the folder next to the open project and offers to open it |
| Status bar, bottom left | Project, target, and mode: `Cure: Hello · win-x64 · native`. Click to change the target |
| Problems panel (`Ctrl+Shift+M`) | `CURE*`, `LAI*`, `IL*`, `CS*`, `CA*` findings. Click to jump to the line |
| Explorer, right-click `cure-publish.json` | **Show publish report** |
| `.cs` files | Snippets starting with `cure-` |
| `cure.json` | Key completion with descriptions |

The extension activates by itself when the open folder contains a `cure.json`.

## Quick try

Do this after finishing [First API](/tutorial/01-first-api), so the `Hello` project exists.

1. Open its folder in VS Code: `code Hello` from your work folder.
2. Look at the status bar, bottom left: `Cure: Hello · target? · native`.
3. `Ctrl+Shift+P` → **Cure: Build**. The terminal shows the output of `cure build`.
4. Create the `Bad.cs` file from [Analyzers catch mistakes](/tutorial/02-analyzers), then **Cure: Build** again.
   Open the Problems panel: `CURE1001` and `CURE1002` are there. Click one.
5. Click the status bar and pick the target of your own system (`win-x64` or `linux-x64`).
6. Delete `Bad.cs`, then `Ctrl+Shift+P` → **Cure: Publish**. When it finishes, the notification offers
   **Report** and **Smoke**.
7. Choose **Report**: a panel on the side shows the size per category and the deployment contract.

## Snippets

| Prefix | Result | Needs package |
|---|---|---|
| `cure-taskscope` | `TaskScope.Run` with two children | `Cure.Async` |
| `cure-taskscope-options` | `TaskScope` with a concurrency limit and a cancellation grace period | `Cure.Async` |
| `cure-channel` | a bounded channel | `Cure.Async` |
| `cure-buffer` | `MemoryBuffer.Rent` with `using` | `Cure.Memory` |
| `cure-smoke` | the `--smoke` branch for `cure smoke` | none |

## Settings

| Setting | Default | Meaning |
|---|---|---|
| `cure.path` | `cure` | Command or full path of `cure` |
| `cure.target` | empty | RID for publish. Empty means you are asked |
| `cure.mode` | `native` | `native`, `self-contained`, or `framework-dependent` |
| `cure.allowFallback` | `false` | Adds `--allow-fallback self-contained` when publishing |
| `cure.language` | `auto` | `auto`, `en`, or `id`. `auto` follows the VS Code display language: Indonesian when VS Code is Indonesian, English otherwise. The choice is also passed to the CLI |

## Limits

- No IntelliSense, debugging, or code navigation from this extension.
- The Problems panel is filled from the output of the last command, not from analysis while you type.
- AutoImport is not integrated with the editor. Its behaviour together with C# Dev Kit is untested.

## What has been tested

The extension was run in VS Code 1.151 on Windows with an isolated profile, 18 checks:

- 12 commands registered; **Build** finishes with code 0; `CURE1001` and `CURE1002` appear in Problems
  on line 5 of `Bad.cs` as warnings; **Doctor** runs; the publish report opens.
- **Publish** with broken code fails with code 6 and an error message; after the fix it succeeds, writes
  a new manifest, and the **Report** choice opens the panel.
- **New project** creates the project next to the open one, not inside it, and rejects an invalid name
  before any command runs.

In that test the answers to dialogs (target choice, project name, notification buttons) were injected by
a script. The `cure` commands ran for real, but a click by a human hand has not happened yet. The
Indonesian display path is covered by unit tests only.

## Uninstall

::: code-group

```powershell [PowerShell]
code --uninstall-extension cure-experimental.dotnet-cure
```

```bash [bash]
code --uninstall-extension cure-experimental.dotnet-cure
```

:::

Next: [First API](/tutorial/01-first-api).
