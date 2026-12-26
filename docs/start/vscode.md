# VS Code extension

Write code and save: a moment later the editor knows it. A type of your project needs no `using`, a new
service is registered, and a mistake is underlined with a fix next to it. No build in between. A panel
shows what your program is made of.

The `cure` CLI does the work; the extension calls it. C# itself (completion, colours, go to definition)
comes from the C# extension, with or without C# Dev Kit.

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
code --install-extension "$CureSrc\editors\vscode\dotcure-0.1.0.vsix"
```

```bash [bash]
(cd "$CURE_SRC/editors/vscode" && npx @vscode/vsce package)
code --install-extension "$CURE_SRC/editors/vscode/dotcure-0.1.0.vsix"
```

:::

Also install the [C# extension](https://marketplace.visualstudio.com/items?itemName=ms-dotnettools.csharp)
from the Marketplace. IntelliSense, quick fixes for `CURE*` findings, and debugging need it.

Build a project once before you rely on the editor. The first build leaves the list of files and packages
that later refreshes read. A project made with an older Cure needs [`cure upgrade`](/reference/cli#cure-upgrade)
once for the `CURE*` light bulbs.

## While you type and save

After a save the extension refreshes what Cure generates: imports, the JSON context, and the
registrations. In our test a red underline was gone about 3 seconds after the save, with no build.

| What you see | What it means |
|---|---|
| The underline under a type disappears | AutoImport found it |
| `CWI0001` on a class | It needs a service that nobody registered |
| A light bulb | A fix that Cure can write for you |
| Text when the mouse rests on a finding | What it means and what to do |

The light bulb offers these:

| Finding | Fix |
|---|---|
| `CURE1001`, `CURE1004` | Use `await`. Offered in code that is already `async`, in top-level statements, and in endpoint lambdas |
| `CURE1002` | Return `Task` instead of `void` |
| `CWI0001` | Register the class that provides the service, or create that class when there is none |
| `LAI0002` | Add the `using` of the candidate you pick |

Unused `using` lines and unused private members have a light bulb too. That one comes from the C#
extension.

Refreshing runs one quiet `cure` process per open project. It ends after ten minutes without a save, and
when VS Code closes. Set `cure.refreshOnSave` to `false` to switch it off.

::: info New files and the .csproj date
On its own, the C# extension does not notice a new file, so a new class would stay unknown. When a `.cs`
file appears or goes, the Cure extension gives your `.csproj` a new date, which makes the C# extension
read the project again. The content of the file does not change. With C# Dev Kit installed this is skipped.
:::

## The Architecture panel

Click the DotCure icon in the bar on the side. The panel lists endpoints, workers, services, and models.
Open an endpoint to see the services it needs, and what those need in turn. Click a line to open its code.

- **Used by** under a service or model names everything that depends on it.
- **Show flow**, the icon on the right of a line, draws the way from one endpoint down to its storage.
- Above each service and endpoint in the code there is a small line: *used by 2* and *show flow*.
- **Look at these** collects services nobody provides, circles, and parts Cure could not read.

When the code cannot be read for a moment, the last map stays and the panel says so. The same map is in
the terminal: [`cure map`](/reference/cli#cure-map).

## Commands and other places

| Where | What |
|---|---|
| Command Palette (`Ctrl+Shift+P`, on macOS `Cmd+Shift+P`), type `Cure:` | New project, Generate, Add package, Build, Test, Dev, Debug, Diagnostics, Publish, Smoke, Upgrade, Doctor, Show flow |
| Explorer, right-click a folder | **Generate…** creates a model, service, endpoint, worker, command, or whole feature in that folder |
| Top right of a `.cs` file | Run with `cure dev`, or start under the debugger |
| Status bar, bottom left | Project, target, and mode: `Cure: Hello · win-x64 · native`. Click to change the target |
| Problems panel (`Ctrl+Shift+M`) | `CURE*`, `LAI*`, `CWI*`, `IL*`, `CS*`, `CA*` findings. Click to jump to the line |
| Explorer, right-click `cure-publish.json` | **Show publish report** |
| `.cs` files | Snippets starting with `cure-` |
| `cure.json` | Key completion with descriptions |

**New project** can add a Svelte or React page, creates the folder next to the open project, and offers to
open it. **Add package** shows the short names `cure` knows, then builds so that AutoImport learns the new
types.

The extension runs only in a folder you trust, because building a project runs its code. It activates by itself when the open folder contains a `cure.json`.

## Quick try

Do this after finishing [First API](/tutorial/01-first-api), so the `Hello` project exists.

1. Open its folder in VS Code: `code Hello` from your work folder.
2. Look at the status bar, bottom left: `Cure: Hello · target? · native`.
3. `Ctrl+Shift+P` → **Cure: Build**. The terminal shows the output of `cure build`.
   Click the DotCure icon on the side: your endpoints are listed.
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
| `cure-service` | a class that is registered by itself | none |
| `cure-service-interface` | an interface and the class that provides it | none |
| `cure-endpoints` | a group of endpoints that is mapped by itself | none |
| `cure-worker` | background work on a timer | none |

## Settings

| Setting | Default | Meaning |
|---|---|---|
| `cure.path` | `cure` | Command or full path of `cure` |
| `cure.target` | empty | RID for publish. Empty means you are asked |
| `cure.mode` | `native` | `native`, `self-contained`, or `framework-dependent` |
| `cure.allowFallback` | `false` | Adds `--allow-fallback self-contained` when publishing |
| `cure.refreshOnSave` | `true` | Refresh the editor after a save. Off means it changes at the next build |
| `cure.codeLens` | `true` | The lines *used by* and *show flow* above the code |
| `cure.language` | `auto` | `auto`, `en`, or `id`. `auto` follows the VS Code display language: Indonesian when VS Code is Indonesian, English otherwise. The choice is also passed to the CLI |

## Limits

- Cure's own findings come after a save, not at every key. The `CURE*` rules do run while you type.
- The map shows what is written in the code. A registration made in a loop or inside a package is marked as
  not readable, and a service from a package appears as *from outside this project*.
- *Not used by anything on the map* is a hint, not proof: code can also ask for a service by hand.
- The first answer after opening a project takes a few seconds; the process then uses about 160 MB.

## What has been tested

The extension was run in VS Code on Windows with an isolated profile. 24 checks ran next to the C#
extension: the panel and the drawing, an underline that disappears after a save without a build, completion
of a newly imported type, the light bulbs, a file made with **Generate**, a broken `cure.json`, and a
program under the debugger. The same 24 pass with C# Dev Kit installed. 18 more checks cover the commands:

- 18 commands registered; **Build** finishes with code 0; `CURE1001` and `CURE1002` appear in Problems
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
code --uninstall-extension cure-experimental.dotcure
```

```bash [bash]
code --uninstall-extension cure-experimental.dotcure
```

:::

Next: [First API](/tutorial/01-first-api).
