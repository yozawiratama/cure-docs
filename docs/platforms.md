# What you can build

Cure 0.1 is not for APIs only, but it is not for everything yet. This page says where each kind of
application stands, so nobody has to guess.

## Kinds of application

| Kind | Status | Start here |
| --- | --- | --- |
| Web API | **Supported.** Template `api`; recorded on Windows and Linux | [First API](/tutorial/01-first-api), [A larger API](/tutorial/tasks-api) |
| Command-line tool | **Supported.** Template `console` | [A command-line tool](/tutorial/tasks-cli) |
| Background service | **Supported.** Template `worker` | [A background service](/tutorial/tasks-worker) |
| Web page | **Supported, in one form:** static HTML, CSS, and JavaScript beside an API. No template of its own. Razor was refused | [A web page](/tutorial/web-page) |
| Desktop | **Experimental.** Avalonia on the `console` template; the window is proven on Windows only | [A desktop window](/tutorial/desktop) |
| Mobile, games, WebAssembly | **Not started.** Nothing has been tried | |

"Supported" means: there is a template, the tutorial was recorded from a real run, and the publish is
NativeAOT with no .NET needed on the target machine.

## Operating systems

| Target | Status |
| --- | --- |
| Windows x64 | Supported |
| Linux x64 (glibc) | Supported, built on Linux |
| Linux x64 built on Windows | Experimental, with [`--cross`](/tutorial/04-clean-machine#experimental-a-linux-binary-from-windows) |
| Linux arm64, Alpine (musl), macOS | Not supported in 0.1 |

The details and the measurements behind them are in [Limits and what is unproven](/limits).
