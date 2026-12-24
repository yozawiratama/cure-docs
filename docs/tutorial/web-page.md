# A web page

**Goal:** give the Tasks API a page that people can use in a browser, served by the same program.
About 10 minutes.

You need the `Tasks` project from [A larger API](/tutorial/tasks-api).

The page is plain HTML, CSS, and JavaScript. The browser asks the API for the tasks and draws them.
Nothing is rendered on the server, so nothing here needs reflection, and the publish stays NativeAOT.

## Three files

In the `Tasks` folder, create a folder `wwwroot`, and in it `index.html`:

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Tasks</title>
  <link rel="stylesheet" href="site.css">
</head>
<body>
  <main>
    <h1>Tasks</h1>
    <form id="add">
      <input id="title" placeholder="What needs doing?" autocomplete="off" aria-label="Title">
      <button>Add</button>
    </form>
    <p id="message" role="status"></p>
    <ul id="list"></ul>
  </main>
  <script src="site.js"></script>
</body>
</html>
```

`wwwroot/site.css`:

```css
body { font-family: system-ui, sans-serif; margin: 0; background: #f6f6f4; color: #1c1c1a; }
main { max-width: 32rem; margin: 2rem auto; padding: 0 1rem; }
form { display: flex; gap: .5rem; }
input { flex: 1; min-width: 0; }
input, button { font: inherit; padding: .6rem .8rem; min-height: 44px; border: 1px solid #b9b9b2; border-radius: 6px; }
button { background: #1c1c1a; color: #fff; cursor: pointer; }
ul { list-style: none; padding: 0; }
li { display: flex; align-items: center; gap: .5rem; padding: .4rem 0; border-bottom: 1px solid #deded8; }
li span { flex: 1; overflow-wrap: anywhere; }
li.done span { text-decoration: line-through; color: #6b6b64; }
#message { min-height: 1.5rem; color: #a3261b; }
```

`wwwroot/site.js`:

```js
const list = document.getElementById('list');
const message = document.getElementById('message');
const title = document.getElementById('title');

function button(text, onClick) {
  const b = document.createElement('button');
  b.textContent = text;
  b.addEventListener('click', onClick);
  return b;
}

async function refresh() {
  const items = await (await fetch('/tasks')).json();
  list.replaceChildren(...items.map(item => {
    const row = document.createElement('li');
    if (item.done) row.className = 'done';
    const text = document.createElement('span');
    text.textContent = item.title;   // textContent, never innerHTML: a title is data, not markup
    row.append(text);
    if (!item.done) row.append(button('Done', () => change('PUT', `/tasks/${item.id}/done`)));
    row.append(button('Delete', () => change('DELETE', `/tasks/${item.id}`)));
    return row;
  }));
}

async function change(method, url) {
  await fetch(url, { method });
  await refresh();
}

document.getElementById('add').addEventListener('submit', async event => {
  event.preventDefault();
  const response = await fetch('/tasks', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ title: title.value }),
  });
  message.textContent = response.ok ? '' : (await response.json()).error;
  if (response.ok) title.value = '';
  await refresh();
});

refresh();
```

Look at the line with `textContent`. A title is typed by a user, so it is put on the page as text. With
`innerHTML`, a title such as `<b>hello</b>` would become markup, and a title with a script in it would
run in every visitor's browser.

## Two lines in Program.cs

Add these two lines before the first `app.MapGet`:

```csharp
// Serve the files in wwwroot; a request for / gets index.html.
app.UseDefaultFiles();
app.UseStaticFiles();
```

## Run it

::: code-group

```powershell [PowerShell]
cure dev
```

```bash [bash]
cure dev
```

:::

Open `http://localhost:5000/` in a browser. Add a task, mark it done, delete it. Then press **Add**
with the box empty: the page shows `title is required`, the sentence written by `TodoRules` on the
server.

Try the title `<b>hello</b>` as well. It appears exactly as typed, tags and all.

## Publish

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
Main executable:       14.54 MB (15,241,216 B)
```

```text [Linux]
Main executable:       14.31 MB (15,001,416 B)
```

:::

These sizes were recorded before `--opt size` became the default; yours will be a little smaller.

The publish folder now holds a `wwwroot` folder next to the executable, with each file in three forms
(`site.js`, `site.js.br`, `site.js.gz`). Copy the whole folder to the target machine.

::: warning Start the program from its own folder
`wwwroot` and `tasks.db` are looked up in the folder you start the program **from**, not the folder the
program is in. Started from somewhere else, the API still answers, but `/` is a 404 and a new, empty
database appears in that other folder. Change to the publish folder first, or set `Tasks:Database` to a
full path.
:::

## What does not work

Pages rendered on the server with Razor components were tried and refused: `AddRazorComponents()` is
marked by .NET as needing code that NativeAOT removes (warning `IL2026`), and `cure publish` stopped
with exit code 6. Razor Pages, MVC views, and Blazor were not tried. There is no `cure new web` yet;
a page is added to an `api` project as shown here.

Next: [a background service](/tutorial/tasks-worker).
