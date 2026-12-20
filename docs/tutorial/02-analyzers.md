# 2. Analyzers catch mistakes

**Goal:** see the Cure analyzers flag two async mistakes, then see the difference under the `strict`
profile. About 5 minutes.

## Write the wrong code

In the `Hello` folder, create a file `Bad.cs`:

```csharp
namespace Hello;

public static class Bad
{
    public static int Wait(Task<int> task) => task.Result;

    public static async void Fire()
    {
        await Task.Yield();
    }
}
```

Two problems: `.Result` blocks the thread until the task completes, and `async void` means the caller
cannot catch its exceptions.

## Build with the default profile

::: code-group

```powershell [PowerShell]
cure build --no-incremental
```

```bash [bash]
cure build --no-incremental
```

:::

::: code-group

```text [Windows]
C:\work\cure-try\Hello\Bad.cs(5,47): warning CURE1001: '.Result' blocks the thread until the task completes; use await
C:\work\cure-try\Hello\Bad.cs(7,30): warning CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task

Build succeeded.
    2 Warning(s)
    0 Error(s)
```

```text [Linux]
/home/dev/work/cure-try/Hello/Bad.cs(5,47): warning CURE1001: '.Result' blocks the thread until the task completes; use await
/home/dev/work/cure-try/Hello/Bad.cs(7,30): warning CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task

Build succeeded.
    2 Warning(s)
    0 Error(s)
```

:::

The build passes, with two warnings. The default profile of `cure build` is `dev`: fast, informative,
not in your way.

## Summary of findings

::: code-group

```powershell [PowerShell]
cure diagnostics
```

```bash [bash]
cure diagnostics
```

:::

```text
CURE DIAGNOSTICS (strict profile)
  correctness:
    CURE1001 x1
    CURE1002 x1
  dependency audit (dotnet list package --vulnerable):
    The given project `Hello` has no vulnerable packages given the current sources.
    The given project `Hello.Tests` has no vulnerable packages given the current sources.
error: The strict build produced 2 error(s).
```

This command exits with code 6, because under the `strict` profile both findings are errors.

## Build with the strict profile

::: code-group

```powershell [PowerShell]
cure build '-p:CureQualityProfile=strict' --no-incremental
```

```bash [bash]
cure build -p:CureQualityProfile=strict --no-incremental
```

:::

::: code-group

```text [Windows]
C:\work\cure-try\Hello\Bad.cs(7,30): error CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task
C:\work\cure-try\Hello\Bad.cs(5,47): error CURE1001: '.Result' blocks the thread until the task completes; use await

Build FAILED.
    0 Warning(s)
    2 Error(s)
error: Build failed.
  next step: fix the compile errors shown above.
```

```text [Linux]
/home/dev/work/cure-try/Hello/Bad.cs(7,30): error CURE1002: Method 'Fire' is async void: the caller cannot catch its exceptions; return Task
/home/dev/work/cure-try/Hello/Bad.cs(5,47): error CURE1001: '.Result' blocks the thread until the task completes; use await

Build FAILED.
    0 Warning(s)
    2 Error(s)
error: Build failed.
  next step: fix the compile errors shown above.
```

:::

::: tip The quotes matter in PowerShell
PowerShell splits `-p:Name=value` unless it is quoted. bash does not need the quotes.
:::

Same findings, different severity. A profile sets how hard Cure refuses, not what it looks for.

| Profile | For | `CURE1001` | `CURE1002` |
|---|---|---|---|
| `dev` | fast iteration | warning | warning |
| `production` | the default of `cure publish` | warning | error |
| `strict` | maximum enforcement | error | error |

Strict does not raise every warning. Style preferences stay warnings; only the chosen diagnostics become
errors.

## Publish refuses it too

`cure publish` uses the `production` profile, where `CURE1002` is an error. With `Bad.cs` still in
place, a publish for your own system stops with exit code 6:

```text
error: The application build failed before AOT analysis finished (this is not an AOT compatibility problem).
  next step: fix the compile errors above; rerun with --verbose to see the SDK command used.
```

## In VS Code

With the [extension](/start/vscode) installed: **Cure: Build**, then open the Problems panel. Both
findings are there and can be clicked.

## Fix it

```csharp
namespace Hello;

public static class Bad
{
    public static async Task<int> Wait(Task<int> task) => await task;

    public static async Task Fire()
    {
        await Task.Yield();
    }
}
```

::: code-group

```powershell [PowerShell]
cure build '-p:CureQualityProfile=strict' --no-incremental
```

```bash [bash]
cure build -p:CureQualityProfile=strict --no-incremental
```

:::

Now it passes. Before moving on, delete the file so the project is clean again:

::: code-group

```powershell [PowerShell]
Remove-Item Bad.cs
```

```bash [bash]
rm Bad.cs
```

:::

The full list of IDs is in [Diagnostics](/reference/diagnostics).

Next: [3. Publish NativeAOT](/tutorial/03-publish).
