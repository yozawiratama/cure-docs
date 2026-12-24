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
| `CURE1004` | blocking wait in async code | warning | error | error | exact |
| `CURE1005` | synchronous I/O in async code | suggestion | warning | error | heuristic |
| `CURE2001` | buffer not returned | warning | warning | error | heuristic |
| `CURE3001` | dynamic code | suggestion | warning | error | exact |
| `CURE3002` | endpoint type not in the JSON context | error | error | error | exact |

## Unused code

Go refuses an unused variable or import. Cure does the same, and goes a little further: a warning while you
work, an error in `production` and `strict`. `cure publish` uses `production`, so it stops with exit code 6.

| What | ID |
|---|---|
| a `using` nobody needs | `IDE0005` |
| a variable or value that is never used | `IDE0059`, `CS0168`, `CS0219` |
| a private method, field, or constructor parameter nobody uses | `IDE0051`, `IDE0052`, `CA1823`, `CS0169`, `CS0414`, `CS9113` |
| a local function nobody calls, code that cannot be reached | `CS8321`, `CS0162`, `CS0164` |
| a result thrown away, as in `text.Trim();` | `CA1806` |
| an unused method parameter, an internal class nobody creates | `IDE0060`, `CA1812`: a warning at most, because these can be wrong |

To throw a result away on purpose, write `_ = Call();`. To allow one rule, set its severity in
`.editorconfig`. To switch the refusal off for a project, write `<CureUnusedCode>false</CureUnusedCode>` in the
project file. A public class or method nobody uses is not reported, because another project may use it; it is
still left out of the published program.

## The Cure rules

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

### CURE1004: blocking wait in async code

```csharp
async Task Bad()  { Thread.Sleep(50); await Next(); }       // CURE1004
Task Worse()      => Task.Run(() => Thread.Sleep(50));      // CURE1004
async Task Good() { await Task.Delay(50); await Next(); }
```

Also `Task.WaitAll`, `Task.WaitAny`, `SemaphoreSlim.Wait`, `ManualResetEventSlim.Wait`, and
`WaitHandle.WaitOne`. It applies inside an async method, async lambda, or async local function, and
inside a lambda handed to `Task.Run`, `TaskScope.Spawn`, or `Task.Factory.StartNew`. Ordinary
synchronous code may block, and so may a task started with `TaskCreationOptions.LongRunning`.

Why it is an error in production: such a call holds a pool thread that other tasks need. Measured,
2000 tasks that each block for 50 ms took about 10 seconds instead of 55 ms.

### CURE1005: synchronous I/O in async code

```csharp
async Task<string> Bad()  { await Next(); return File.ReadAllText(path); }            // CURE1005
async Task<string> Good() { await Next(); return await File.ReadAllTextAsync(path); }
```

Recognised by type and name: `File.ReadAll*`, `WriteAll*`, `AppendAll*`; `Read`, `Write`, `Flush`,
`CopyTo` on a stream; `ReadToEnd` and `ReadLine` on a reader; `HttpClient.Send`; and the
`DbConnection`, `DbCommand`, `DbDataReader` calls that have an async form. `MemoryStream` and
`StringReader` are skipped because they never wait. Same places as `CURE1004`.

A heuristic: a library method that blocks inside is not seen.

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

## Ownership (experimental, off by default)

Three rules that check who owns a value, at compile time. They are off until a project turns them on
in `.editorconfig`:

```ini
[*.cs]
dotnet_diagnostic.CURE4001.severity = error
dotnet_diagnostic.CURE4002.severity = error
dotnet_diagnostic.CURE4003.severity = error
```

| ID | About |
|---|---|
| `CURE4001` | a value is used after it was moved into a `[Consumes]` parameter |
| `CURE4002` | a task changes a variable or collection it shares with the code that started it |
| `CURE4003` | a value is used after `Dispose()` was called on it |

```csharp
static void Send([Consumes] Buffer buffer) { ... }
static void Forward(Buffer buffer) => Send(buffer);   // no attribute, but it hands the value on

var a = new Buffer();
Forward(a);
Use(a);                                  // CURE4001: moved into 'Forward', which passes it on to 'Send'

int count = 0;
await Task.Run(() => count++);           // CURE4002

var file = Open();
file.Dispose();
Use(file);                               // CURE4003
```

`[Consumes]` is recognised by name: declare `sealed class ConsumesAttribute : Attribute` in your
project. A runnable example is in the Cure repository under `samples/ownership-spike`.

What is followed: calls to any depth inside the project, constructors, another name for the same value
(`var b = a;`), fields of `this` inside one member, `if`/`else`, and an early `return`, `throw`,
`break` or `continue`.

What is **not** followed, so code that passes is not proven safe: a field moved in one member and used
in another; values reached through properties or collections; methods in another assembly unless their
parameter carries `[Consumes]`; and control flow beyond the cases above. This is a checker for common
mistakes, not Rust's borrow checker.

## NativeAOT compatibility (`IL2xxx`, `IL3xxx`)

These are warnings from the .NET SDK, not from Cure. What Cure does: during `cure publish` in `native`
mode, a single one of these warnings makes the publish refuse with exit code 3. The most common ones:

| ID | Usually means |
|---|---|
| `IL2026` | Calling an API that needs reflection over a type that cannot be analysed |
| `IL3050` | Calling an API that needs code generation at run time |

An example and its fix are in [When NativeAOT refuses](/tutorial/05-refusal).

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
| `LJS9001` | the project lets Cure write its JSON context, and `dotnet build` could not find `cure` | use `cure build`, put `cure` on PATH, or set `<CureJson>false</CureJson>` and write the context by hand |
| `LJS9002` | `cure json resolve` failed; see the message above it | fix what the message names |

## Service registration (`CWI`)

In `api` and `worker` projects the build registers what is marked and checks that each service can be
created. Registrations written by hand are read too.

| Mark | On | Effect |
|---|---|---|
| `[Service(ServiceLifetime.Scoped)]` | a class | registered as itself |
| `[Service<IStore>(ServiceLifetime.Singleton)]` | a class that implements `IStore` | registered as `IStore` |
| `[Worker]` | a `BackgroundService` | runs with the program |
| `[Endpoints]` | a class with `public static void Map(IEndpointRouteBuilder app)` | its endpoints are mapped |

| ID | Meaning | What to do |
|---|---|---|
| `CWI0001` | a service or endpoint needs a type of this project that nothing provides | mark the class the message names, or register it in `Program.cs` |
| `CWI0002` | a singleton or worker would hold a scoped service for the whole life of the program | change one of the two lifetimes; in a worker, create a scope with `IServiceScopeFactory` |
| `CWI0003` | services need each other in a circle | move what they share into a third class |
| `CWI0004` | two classes are marked for the same type and somebody needs exactly one | keep one mark, or ask for `IEnumerable<T>` |
| `CWI0005` | the mark cannot work: abstract, generic, private, no `Map` method, wrong interface | fix what the message names |
| `CWI0006` | (warning) a dependency looks missing, but a registration cannot be read, so Cure does not know | check it by running the program |
| `CWI0007` | something is marked, but nothing calls `CureApp.Build`, so no mark has any effect | start the program with `CureApp.Build(args)`, or remove the marks and register by hand |
| `CWI9001` | `cure` was not found by `dotnet build` | use `cure build`, or put `cure` on PATH |
| `CWI9002` | the check failed; see the `CWI` above it | fix the finding above it |

Only types declared in the project are judged. A type from a package is assumed to be fine. A
registration inside an `if` counts as present. `<CureWire>false</CureWire>` turns all of this off; the
marks then no longer compile, so none is ignored silently.

## Language of the messages

Analyzer and AutoImport messages are English only. They are compiler diagnostics, and `CURE_LANG` does
not change them.

## Help links in the messages

Diagnostic messages in 0.1 carry no link, because this site has no public address yet. This page is the reference for now.
