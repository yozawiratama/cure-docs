# 5. When NativeAOT refuses

**Goal:** write code that is not compatible with NativeAOT on purpose, watch Cure refuse it, then try
both ways out. About 10 minutes.

This is the core of Cure: **the mode never drops silently.**

## Write incompatible code

Open `Program.cs` in the `Hello` project. Right above the line `app.MapHealthChecks("/health/live");`
add:

```csharp
app.MapGet("/time", () => System.Text.Json.JsonSerializer.Serialize(new { now = DateTime.UtcNow }));
```

The code is correct and runs with `cure dev`. The problem is that `JsonSerializer.Serialize` over an
anonymous type uses reflection at run time, and NativeAOT cannot analyse it.

## The publish is refused

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
```

```bash [bash]
cure publish --target linux-x64
```

:::

::: code-group

```text [Windows]
info: Publishing native-aot for win-x64 ...
  C:\work\cure-try\Hello\Program.cs(13,27): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  C:\work\cure-try\Hello\Program.cs(13,27): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      at C:\work\cure-try\Hello\Program.cs(13,27)
  ...

No artifact was declared valid; the mode was NOT lowered automatically.
Options:
  1. Fix or replace the code or dependency named above.
  2. Accept the fallback explicitly: cure publish --target win-x64 --mode native --allow-fallback self-contained
  3. Choose the compatibility mode: cure publish --target win-x64 --mode self-contained
```

```text [Linux]
info: Publishing native-aot for linux-x64 ...
  /home/dev/work/cure-try/Hello/Program.cs(13,27): warning IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresUnreferencedCodeAttribute' can break functionality when trimming application code. ...
  /home/dev/work/cure-try/Hello/Program.cs(13,27): warning IL3050: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' which has 'RequiresDynamicCodeAttribute' can break functionality when AOT compiling. ...
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
  IL2026: Using member 'System.Text.Json.JsonSerializer.Serialize<TValue>(TValue, JsonSerializerOptions)' ...
      at /home/dev/work/cure-try/Hello/Program.cs(13,27)
  ...

No artifact was declared valid; the mode was NOT lowered automatically.
Options:
  1. Fix or replace the code or dependency named above.
  2. Accept the fallback explicitly: cure publish --target linux-x64 --mode native --allow-fallback self-contained
  3. Choose the compatibility mode: cure publish --target linux-x64 --mode self-contained
```

:::

Exit code 3. Notice three things:

- The SDK only gives **warnings**. Cure turns them into a **refusal**, because an executable built with
  these warnings can fail at run time.
- The cause is named down to the file, line, and column.
- The refused output is not moved into the publish folder. What is still in
  `artifacts/publish/<rid>/native-aot` is the earlier valid publish, from tutorial 3.

## Way out A: a fallback you ask for

::: code-group

```powershell [PowerShell]
cure publish --target win-x64 --allow-fallback self-contained
```

```bash [bash]
cure publish --target linux-x64 --allow-fallback self-contained
```

:::

::: code-group

```text [Windows]
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
warning: EXPLICIT FALLBACK to self-contained CoreCLR (requested through --allow-fallback).
  reason:   NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
  runtime:  CoreCLR and the JIT are bundled; the target still needs no .NET Runtime installed.
  impact:   a larger artifact and a slower start than NativeAOT; the real numbers are in the size report.
info: Publishing self-contained for win-x64 ...

Application: Hello
Target:      win-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       158.50 KB (162,304 B)
Runtime components:    104.83 MB (109,918,264 B)
-----------------------------------------------
Total publish output:  105.54 MB (110,669,203 B)  [339 files]

Warnings:
- Fallback from NativeAOT: NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
```

```text [Linux]
error: The application is not NativeAOT-compatible yet: 4 blocker(s).
warning: EXPLICIT FALLBACK to self-contained CoreCLR (requested through --allow-fallback).
  reason:   NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
  runtime:  CoreCLR and the JIT are bundled; the target still needs no .NET Runtime installed.
  impact:   a larger artifact and a slower start than NativeAOT; the real numbers are in the size report.
info: Publishing self-contained for linux-x64 ...

Application: Hello
Target:      linux-x64
Mode:        self-contained
Runtime:     CoreCLR + JIT bundled; no .NET Runtime needs to be installed

Main executable:       76.42 KB (78,256 B)
-----------------------------------------------
Total publish output:  104.62 MB (109,696,899 B)  [336 files]

Warnings:
- Fallback from NativeAOT: NativeAOT not compatible: IL2026, IL3050 (4 blocker(s)).
```

:::

Exit code 0. The mode dropped because you asked for it, and it is recorded: on screen, and in the
manifest under `requestedDeploymentMode`, `deploymentMode`, and `fallbackReason`.

The price is visible: about 105 MB against about 12 MB.

::: info What is never a fallback
`framework-dependent` cannot be used as a fallback. That mode needs a .NET Runtime installed on the
target, and that breaks the promise you asked for when you chose `native`.
:::

## Way out B: fix the code

Replace the `/time` line with a version that uses a named type:

```csharp
app.MapGet("/time", () => new TimeInfo(DateTime.UtcNow));
```

Register the type with the JSON source generator, at the bottom of `Program.cs`:

```csharp
[JsonSerializable(typeof(Greeting))]
[JsonSerializable(typeof(TimeInfo))]
internal sealed partial class AppJsonContext : JsonSerializerContext;

public sealed record TimeInfo(DateTime Now);
```

Publish again:

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
```

```bash [bash]
cure publish --target linux-x64
```

:::

::: code-group

```text [Windows]
Mode:        native-aot
Main executable:       12.13 MB (12,720,640 B)
```

```text [Linux]
Mode:        native-aot
Main executable:       12.31 MB (12,903,992 B)
```

:::

Native again, and only 0.04 MB larger for one new endpoint.

## What to remember

| Situation | Exit code | Artifact |
|---|---|---|
| Compatible | 0 | native |
| Not compatible, no permission | 3 | nothing new |
| Not compatible, `--allow-fallback self-contained` | 0 | self-contained, recorded as a fallback |
| Ordinary compile error | 6 | nothing new |

Next: [6. AutoImport](/tutorial/06-autoimport).
