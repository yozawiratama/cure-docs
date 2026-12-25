# DotCure documentation

Tutorials and reference for [DotCure](https://github.com/yozawiratama/dotcure), one command that
takes a C# project from an empty folder to a small native program. Version 0.1, experimental.

**English** and **Bahasa Indonesia**: every page exists in both, and one click switches between them.

## Read it

Run the site on your own machine. You need [Node.js](https://nodejs.org).

```
git clone https://github.com/yozawiratama/dotcure-docs
cd dotcure-docs
npx pnpm install
npx pnpm dev
```

Then open <http://localhost:5177>, or <http://localhost:5177/id/> for Indonesian.

## What is inside

| Start here | English | Indonesia |
|---|---|---|
| Install `cure` | [Install](docs/start/install.md) | [Pasang](docs/id/start/install.md) |
| Your first API, in 5 minutes | [First API](docs/tutorial/01-first-api.md) | [API pertama](docs/id/tutorial/01-first-api.md) |
| Add a feature | [Creating a feature](docs/tutorial/generate.md) | [Membuat fitur](docs/id/tutorial/generate.md) |
| Ship a native program | [Publish NativeAOT](docs/tutorial/03-publish.md) | [Publish NativeAOT](docs/id/tutorial/03-publish.md) |
| Svelte or React in the same program | [Front end](docs/tutorial/full-stack.md) | [Front end](docs/id/tutorial/full-stack.md) |
| Every command | [CLI](docs/reference/cli.md) | [CLI](docs/id/reference/cli.md) |
| What is not proven yet | [Limits](docs/limits.md) | [Batas](docs/id/limits.md) |

The links open the raw pages on GitHub. They are easier to follow on the running site, where each command
has a PowerShell and a bash tab.

## Improve it

- Change the English page and its twin under `docs/id/` together.
- Outputs on the pages come from real runs. When `cure` changes, run it again; do not edit an output from
  memory. The recording scripts are in `tools/record/`.
- `npx pnpm build` fails on a dead link.

A step that does not work on your machine is a finding:
[open an issue](https://github.com/yozawiratama/dotcure-docs/issues).

## License

[MIT](LICENSE)
