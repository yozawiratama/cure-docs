# A front end: Svelte or React

**Goal:** build a page with Svelte or React that calls the API through typed functions, receives live
messages, and ships inside the same single program. About 15 minutes.

This page starts a new project. You need Node.js in addition to the .NET SDK; this page was recorded
with Node.js 24.14 and npm 11.9.

::: warning Experimental
This is the newest part of Cure. It was tried on Windows only. Read [Limits](/limits) before you
depend on it.
:::

## Create the project

::: code-group

```powershell [PowerShell]
Set-Location C:\work\cure-try
cure new api Shout --web svelte
Set-Location Shout
```

```bash [bash]
cd ~/work/cure-try
cure new api Shout --web svelte
cd Shout
```

:::

Write `--web react` instead when you prefer React. Everything on this page is the same, except that the
page is `App.tsx`.

What is new compared with a plain `cure new api`:

| File | What it is |
| --- | --- |
| `Program.cs` | two endpoints under `/api` and one publication under `/live` |
| `Message.cs` | the record that travels between browser and server |
| `web/` | the front end: an ordinary Vite project |
| `web/src/App.svelte` | the page |
| `cure/Cure.Web.targets` | the build steps described below |

## Run it

```powershell
cure dev
```

The first run takes longer, because it installs the front-end packages once. Then two addresses appear (output shortened):

```text
      Now listening on: http://localhost:5000

  cure dev  Shout
  -> http://localhost:5000/
  r restart | o open in browser | q quit

[web] installing the front-end packages (npm install); this happens once...
[web] added 44 packages in 24s
[web] > web@0.0.0 dev
[web] > vite
[web]   VITE v8.4.5  ready in 1755 ms
[web]   ➜  Local:   http://localhost:5173/

  -> http://localhost:5173/  (front end: open this one)
```

Press `o`. The browser opens the second address, the page. Lines that start with `[web]` come from the
front-end dev server; the others come from your application. Some terminals show the arrow in the
`Local:` line as `?`.

Open the same address in a second window. Type a message in one and send it: it appears in both, at
once.

`q` stops the application and the dev server together. As it stops, the dev server may print
`ws proxy error: read ECONNRESET`: the application went first and its live connection closed. It is
not a fault.

## What you did not write

Open `Program.cs`. This is the whole server:

```csharp
var app = CureApp.Build(args);

// Every browser that subscribed to /live/messages receives each message that is sent.
var messages = app.Publish<Message>("/live/messages");

app.MapGet("/api/greeting", () => Greeting.For("Shout"));

app.MapPost("/api/messages", (Message message) =>
{
    var kept = message with { Text = Message.Limit(message.Text) };
    messages.Send(kept);
    return kept;
});

await app.RunAsync();
```

Now open `web/src/cure.gen.ts`. Nobody wrote this file; the build did, from the C# above:

```ts
export interface Greeting {
  service: string;
  status: string;
}

export interface Message {
  text: string;
}

export const api = {
  getGreeting(): Promise<Greeting> { ... },
  postMessages(message: Message): Promise<Message> { ... },
};

export const live = {
  messages(onItem: (item: Message) => void, onConnect?: () => void): () => void { ... },
};
```

And the page uses it. From `web/src/App.svelte`:

```ts
import { api, live, type Message } from './cure.gen';

api.getGreeting().then((greeting) => (status = `${greeting.service} is ${greeting.status}`));

$effect(() => live.messages((message) => messages.unshift(message)));

await api.postMessages({ text });
```

There is no URL in the page, no `fetch`, no `JSON.parse`, and no hand-written type that repeats the C#
record. The C# code is the only place where the shape of the data is written.

## Change the C#, and the page has to follow

Stop `cure dev` with `q`. In `Message.cs`, give the record a second field:

```csharp
public record Message(string Text, string Author)
```

Build:

```powershell
cure build
```

`web/src/cure.gen.ts` now says:

```ts
export interface Message {
  text: string;
  author: string;
}
```

The page still sends `{ text }`. Ask the front end to check itself:

::: code-group

```powershell [PowerShell]
Set-Location web
npm run check
Set-Location ..
```

```bash [bash]
(cd web && npm run check)
```

:::

```text
ERROR "src\\App.svelte" 24:30 "Argument of type '{ text: string; }' is not assignable to parameter of type 'Message'.
  Property 'author' is missing in type '{ text: string; }' but required in type 'Message'."
COMPLETED 84 FILES 1 ERRORS 0 WARNINGS 1 FILES_WITH_PROBLEMS
```

The same check is part of `cure publish`, so a page that no longer fits the server cannot be shipped:

```text
error CWB9003: The front end did not build ('npm run build' in web/, code 1). See the output above:
a type error there usually means the C# endpoints changed and the page still uses the old shape.
```

Your editor shows the same error while you type, when it has the Svelte or TypeScript extension.

Fix the page. In `web/src/App.svelte`, change the call:

```ts
await api.postMessages({ text, author: 'me' });
```

and show the author in the list:

```svelte
<li>{message.author}: {message.text}</li>
```

`npm run check` now ends with `0 ERRORS`, and `cure publish` goes through.

::: tip During `cure dev`
The dev server does not check types: it shows the page as fast as it can. The check runs in your
editor, in `npm run check`, and in every Release build.
:::

## Publish: still one file

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
```

```bash [bash]
cure publish --target linux-x64
```

:::

`cure publish` builds the front end and puts its files inside the program. Look at the folder:

```text
artifacts\publish\win-x64\native-aot\
  Shout.exe          13.60 MB
  Shout.pdb
  Shout.staticwebassets.endpoints.json
  appsettings.json
  cure.json
  cure-publish.json
```

There is no `wwwroot`, no `dist`, and no Node.js. Run the program and open its address:

::: code-group

```powershell [PowerShell]
.\artifacts\publish\win-x64\native-aot\Shout.exe
```

```bash [bash]
./artifacts/publish/linux-x64/native-aot/Shout
```

:::

```text
Now listening on: http://localhost:5000
```

There is also `Shout.staticwebassets.endpoints.json`, a small file the .NET SDK writes for every web
project; the page is not in it.

`http://localhost:5000/` is now the page itself, served by the native program, with the API and the
live messages at the same address.

## How the three parts fit

| Part | Rule |
| --- | --- |
| **Typed client** | Every `MapGet`/`MapPost`/... with a literal address becomes a function. An address Cure cannot read is reported and left out; it is never guessed |
| **Front end** | Debug: Vite serves it and forwards `/api` and `/live` to your application. Release: built and embedded |
| **Publication** | `app.Publish<T>(path)` declares it, `Send(item)` reaches every subscriber. A subscriber that falls 256 messages behind is disconnected and connects again |

The full rules, the type table, and the build properties are in
[Front end and live data](/reference/web).

## What this does not do

- It does not render on the server. The page is drawn in the browser.
- A publication does not watch a database. Nothing is sent unless your code calls `Send`.
- Without Node.js the Release build stops with `CWB9001`. It does not produce a program without its
  page. To build the API alone on purpose, pass `-p:CureWebBundle=false`.
