# Front end and live data

An API project can carry a front end in the folder `web/`. Three things then happen, and each can be
done by hand instead:

| What | When | How to turn it off |
| --- | --- | --- |
| A typed client, `web/src/cure.gen.ts`, is written from the C# endpoints | every build | remove `web/package.json` |
| `web/` is built with `npm run build` and embedded into the program | Release builds and `cure publish` | `-p:CureWebBundle=false` |
| The front-end dev server runs beside the application | `cure dev` at a terminal | `cure dev --plain` |

Nothing here runs when the project has no `web/package.json`.

The tutorial is [A front end](/tutorial/full-stack). This page is the rules.

## The folder

`cure new api <name> --web svelte` or `--web react` creates it. Any Vite project works as long as:

- `npm run dev` starts a dev server that prints a `Local:` address, as Vite does;
- `npm run build` writes the site to `web/dist`, with `index.html` at its top;
- the page calls the server on its own origin (`/api/...`, `/live/...`), never on a fixed host.

Angular is not offered by `cure new`. Its CLI writes the build to another folder, so it needs its own
settings; this has not been tried.

## The typed client

Before the front end is built, `cure` reads the project's C# and writes `web/src/cure.gen.ts`:

```ts
import { api, live, type Message } from './cure.gen';

const greeting = await api.getGreeting();          // Promise<Greeting>
await api.postMessages({ text: 'hello' });         // Promise<Message>
const end = live.messages((message) => show(message));
```

The file is rewritten when the C# changes and is left alone when it does not. Do not edit it.

### What becomes a function

Each `MapGet`, `MapPost`, `MapPut`, `MapDelete`, and `MapPatch` whose address is a string literal or a
`const`. The name is the method followed by the address:

| Endpoint | Function |
| --- | --- |
| `GET /api/tasks` | `getTasks()` |
| `GET /api/tasks/{id}` | `getTasksById(id)` |
| `PUT /api/tasks/{id}/done` | `putTasksByIdDone(id)` |
| `GET /` | `getRoot()` |

A leading `api` is dropped from the name. A group is followed when its prefix is a literal in the same
method: `app.MapGroup("/api").MapGroup("tasks")`.

### Where each parameter goes

| The handler parameter | In the client |
| --- | --- |
| has the name of a `{part}` of the address, or `[FromRoute]` | an argument, in the order of the address |
| a number, `bool`, `string`, `Guid`, date, or enum that is not in the address, or `[FromQuery]` | a field of the `query` argument; optional when it is nullable or has a default |
| a record or class of this project, on `POST`, `PUT`, or `PATCH`, or `[FromBody]` | the body argument |
| anything else: services, `HttpContext`, `CancellationToken` | not in the client |

### Types

| C# | TypeScript |
| --- | --- |
| `string`, `Guid`, `DateTime`, `DateTimeOffset`, `DateOnly`, `TimeOnly`, `TimeSpan`, `Uri`, `char` | `string` |
| `int`, `long`, `double`, `decimal`, and the other numbers; enums | `number` |
| `bool` | `boolean` |
| `T?` | `T \| null` |
| arrays, `List<T>`, `IEnumerable<T>`, `IReadOnlyList<T>`, and similar | `T[]` |
| `Dictionary<string, T>` | `Record<string, T>` |
| a record, class, or struct of this project | an `interface` with its public properties |
| `Task<T>`, `ValueTask<T>` | `T` |
| `Ok<T>`, `Created<T>`, `Accepted<T>` from `TypedResults` | `T` |
| `Results<Ok<T>, NotFound>` | `T` |
| `IResult`, `object`, a type from a package | `unknown` |

Property names are camelCase, as the server writes them. `[JsonPropertyName]` and `[JsonIgnore]` are
followed.

Two limits to know. A `long` or `decimal` arrives in the browser as a JavaScript number, which is exact
only up to 2^53. And an endpoint that returns `IResult` (for example `Results.Ok(x)`) gives
`Promise<unknown>`, because the body is not known at build time; return the value, or a `TypedResults`
type, to get a typed function.

### When something cannot be read

Cure does not guess. It reports and leaves the entry out, or stops:

| Code | Level | Meaning |
| --- | --- | --- |
| `CAP0001` | warning | The address is not a constant. The endpoint is not in the client |
| `CAP0002` | warning | The endpoint is mapped on a group whose prefix cannot be read in that method. Not in the client |
| `CAP0003` | error | Two endpoints, or two publications, would get the same name. Change one address |
| `CAP0004` | warning | The handler is not a lambda or a method. Not in the client |
| `CAP9001` | error | The `cure` CLI was not found by the build |
| `CAP9002` | error | `cure api resolve` failed; see the lines above it |

### Errors at run time

A response that is not a success throws `ApiError`, with `status` and `body` (what the server wrote).

## Publications

A publication is a stream of items of one type. The server sends; every subscribed browser receives.

```csharp
var messages = app.Publish<Message>("/live/messages");

app.MapPost("/api/messages", (Message message) =>
{
    messages.Send(message);
    return message;
});
```

| Member | What it does |
| --- | --- |
| `app.Publish<T>(path)` | Declares the publication. `T` must be a record of the project, so that it has JSON metadata |
| `app.Publish<T>(path, snapshot)` | Also sends every item of `snapshot()` to each new subscriber first: the current state |
| `Send(item)` | Sends to every subscriber. It does not wait for any browser |
| `Subscribers` | How many are connected now |
| `Endpoint` | The endpoint, for conventions such as `RequireAuthorization()` |

In the client, `live.<name>(onItem, onConnect?)` subscribes and returns the function that ends the
subscription. The name is the address without a leading `live`: `/live/task-list` is `live.taskList`.
When the connection drops, the client opens it again after 0.5 s, then 1 s, doubling up to 10 s.
`onConnect` runs on every connection, the first and each later one; when the publication has a
snapshot, clear your list there, because the snapshot is sent again.

Rules the server keeps:

- **One message per item.** Each item is one JSON text message on a plain WebSocket. There is no
  handshake and no envelope, so any WebSocket client can read it.
- **A slow subscriber is disconnected.** Each subscriber may have 256 messages waiting. One that falls
  further behind is closed with the reason `subscriber too slow`, and the client connects again. The
  server never holds memory without limit for a browser that stopped reading.
- **Another site cannot subscribe.** A browser request whose `Origin` is not the application's own
  address is answered 403. In the Development environment a local origin is accepted, because the
  page then comes from the dev server on another port.
- **Subscribers only listen.** What a subscriber sends is read and dropped.

What it does not do: it does not watch a database. Nothing is sent unless your code calls `Send`. With
more than one server process, each process only reaches its own subscribers.

## Build properties

Set them in the project file or with `-p:Name=value`.

| Property | Default | Meaning |
| --- | --- | --- |
| `CureWeb` | `true` when `web/package.json` exists | `false` turns the whole feature off |
| `CureWebBundle` | `true` in Release | Build `web/` and embed `web/dist` |
| `CureWebDir` | `web\` in the project folder | Where the front end is |
| `CureNpmCommand` | `npm` | The command that installs and builds |
| `CureApiClient` | `web\src\cure.gen.ts` | Where the client is written |

The build stops, and says why, instead of producing a program without its front end:

| Code | Meaning |
| --- | --- |
| `CWB9001` | npm was not found. Install Node.js, or pass `-p:CureWebBundle=false` on purpose |
| `CWB9002` | `npm install` (or `npm ci`, when there is a lock file) failed |
| `CWB9003` | `npm run build` failed. A type error here usually means the C# changed and the page did not |
| `CWB9004` | The build succeeded but `web/dist/index.html` is missing |

## How the files are served

In a Release build every file of `web/dist` is inside the program. There is no `wwwroot` folder to
ship, and Node.js is not needed where the program runs.

| Request | Answer |
| --- | --- |
| a file that exists, for example `/assets/index-8GfK7STt.js` | the file. Under `/assets/` it may be cached for a year, because Vite puts a hash in the name |
| `/`, or an address without an extension | `index.html`, not cached, so the client-side router can take over |
| an address under `/api`, `/live`, or `/health` that no endpoint answers | 404 |
| a file that does not exist | 404 |
| anything but `GET` or `HEAD` | 404 |

A request path is only ever looked up in the list of embedded files. Nothing is read from disk, so a
path such as `/../appsettings.json` finds nothing.

A Debug build embeds nothing. Opening the application's own address then shows one line that points
to `cure dev`.
