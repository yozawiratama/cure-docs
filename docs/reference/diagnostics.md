# Diagnostics

All IDs are stable. Severity can be overridden through a standard `.editorconfig` or `.globalconfig`:

```ini
dotnet_diagnostic.CURE1001.severity = none
```

Suppressing a finding does not fix it. Under the `strict` profile, write the reason next to
`#pragma warning disable`.

::: warning What the analyzers do not prove
The analyzers report patterns they recognise. They do not prove memory safety or the absence of races.
Code that passes is not necessarily correct.
:::

## Analyzers

| ID | About | dev | production | strict | Kind |
|---|---|---|---|---|---|
| `CURE1001` | blocking on a task | warning | warning | error | exact |
| `CURE1002` | `async void` | warning | error | error | exact |
| `CURE1003` | detached task | suggestion | warning | error | heuristic |
| `CURE2001` | buffer not returned | warning | warning | error | heuristic |
| `CURE3001` | dynamic code | suggestion | warning | error | exact |
| `CURE3002` | endpoint type not in the JSON context | error | error | error | exact |

### CURE1001: blocking on a task

```csharp
int Bad(Task<int> t) => t.Result;            // CURE1001
async Task<int> Good(Task<int> t) => await t;
```

Also `.Wait()` and `.GetAwaiter().GetResult()`. It blocks a thread-pool thread until the task completes;
under load that causes thread starvation.

Known false positives: a task that is certainly complete, such as `Task.CompletedTask` or the result of
`WhenAll`.

### CURE1002: async void

```csharp
async void Bad() { await Work(); }           // CURE1002
async Task Good() { await Work(); }
```

The caller cannot catch its exceptions, and they bring the process down. Event handlers
(`object sender, EventArgs e`) are excluded.

### CURE1003: detached task

```csharp
_ = Task.Run(Work);                          // CURE1003
```

Heuristic. Children of `TaskScope.Spawn` are excluded because the scope owns them.

### CURE2001: buffer not returned

```csharp
var b = MemoryBuffer.Rent(16);               // CURE2001
using var ok = MemoryBuffer.Rent(16);
```

A local heuristic: considered safe when there is a `using`, a `Dispose` call, a `return`, or the buffer
is passed on as an argument. The analysis does not follow flow across methods.

### CURE3001: dynamic code

```csharp
var m = new DynamicMethod(...);              // CURE3001
Assembly.LoadFrom("plugin.dll");             // CURE3001
```

Not available under NativeAOT. It complements, and does not replace, the SDK's `IL2xxx` and `IL3xxx`.

### CURE3002: endpoint type not in the JSON context

```csharp
app.MapGet("/a", () => new Plain());         // CURE3002: Plain is a class
app.MapGet("/b", () => new { Id = 1 });      // CURE3002: anonymous object
app.MapGet("/c", () => TimeSpan.Zero);       // CURE3002: not a registered built-in type
app.MapGet("/d", () => new Item("x"));       // fine: Item is a record
app.MapGet("/e", () => 42);                  // fine
```

Such code builds, runs in development, and publishes. Then the NativeAOT binary answers 500, and not
only on that endpoint: on every endpoint. So it is an error in all three profiles.

What an endpoint may return, or read with `[FromBody]`:

- any `record` of the project that is not generic, private, protected, or file-local;
- `string`, `bool`, `int`, `long`, `double`, `decimal`, `Guid`, `DateTime`, `DateTimeOffset`;
- an array, `List<T>`, or `IEnumerable<T>` of any of the above, and `Dictionary<string, string>`;
- a result object such as `TypedResults.Ok(item)`, when what it carries is in this list.

Anything else: put it in a record. The rule runs only in projects that use `CureApp`. It does not see
a value passed as `object`, as in `Results.Ok(value)`; `cure smoke` is what catches that case.
If you register a type yourself in a partial `CureJsonContext`, silence the rule for that line.

## NativeAOT compatibility (`IL2xxx`, `IL3xxx`)

These are warnings from the .NET SDK, not from Cure. What Cure does: during `cure publish` in `native`
mode, a single one of these warnings makes the publish refuse with exit code 3. The most common ones:

| ID | Usually means |
|---|---|
| `IL2026` | Calling an API that needs reflection over a type that cannot be analysed |
| `IL3050` | Calling an API that needs code generation at run time |

An example and its fix are in [tutorial 5](/tutorial/05-refusal).

## AutoImport

| ID | Meaning | Action |
|---|---|---|
| `LAI0001` | (hidden) the name is imported from one origin | none |
| `LAI0002` | ambiguous: more than one candidate fits | map it under `qualifiers` in `cure.json` |
| `LAI0003` | the name is known, but no candidate fits the call | check the arguments or write the full name |
| `LAI0004` | the qualifier does not point to a type or namespace | map to a C# symbol, not a package ID |
| `LAI0005` | the qualifier points to a type that exists in several assemblies | choose a unique origin |
| `LAI0006` | the import would change a binding that is already valid | rename the qualifier or write it explicitly |
| `LAI0007` | reserved. 0.1 does not emit it; the case falls to `CS0103`/`CS0246` | write a normal `using` |
| `LAI9001` | `dotnet build` could not find `cure` | use `cure build` or put `cure` on PATH |
| `LAI9002` | resolution failed; see the `LAI` lines above it | fix the findings above it |
| `LJS9001` | an API project lets Cure write its JSON context, and `dotnet build` could not find `cure` | use `cure build`, put `cure` on PATH, or set `<CureJson>false</CureJson>` and write the context by hand |
| `LJS9002` | `cure json resolve` failed; see the message above it | fix what the message names |

## Language of the messages

Analyzer and AutoImport messages are English only. They are compiler diagnostics, and `CURE_LANG` does
not change them.

## Help links in the messages

Diagnostic messages in 0.1 carry `https://example.invalid/...` links. Those are placeholders, not real
addresses. This page is the reference for now.
