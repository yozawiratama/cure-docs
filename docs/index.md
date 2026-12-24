---
layout: home
hero:
  name: .NET Cure
  text: Build Better. Ship Smaller.
  tagline: A native-first .NET workflow. Version 0.1, experimental.
  actions:
    - theme: brand
      text: Install and start
      link: /start/install
    - theme: alt
      text: Straight to the tutorial
      link: /tutorial/01-first-api
    - theme: alt
      text: Bahasa Indonesia
      link: /id/
features:
  - title: Small
    details: The whole publish folder is measured, not just the executable. The sample API in this tutorial is 10.7 MB as NativeAOT and 13.2 MB as self-contained on Windows (12.3 and 14.8 MB on Linux).
  - title: Native
    details: NativeAOT first. If the application is not compatible yet, the publish fails and says why. The mode never drops silently.
  - title: Safe
    details: Analyzers flag dangerous async and memory patterns at build time. The strict profile raises them to errors.
  - title: Portable
    details: The target is always explicit. A publish carries a deployment-contract manifest and can be tested in an environment without .NET.
---

## How to use this site

Every tutorial page holds the commands you type and the output that should appear.
Each command is shown for **PowerShell** (Windows) and **bash** (Linux); pick your shell once on any
command block and the whole site follows.

The outputs were recorded from real runs on 20 December 2026, not written from memory: Windows 11 x64
and Ubuntu 24.04 (in WSL), both with .NET SDK 10.0.103. macOS is not supported in 0.1 and has not been
tested.

1. [Install](/start/install) `cure` and the [VS Code extension](/start/vscode). About 5 minutes.
2. Work through the [tutorial](/tutorial/01-first-api): the basics first, then build an application. About 90 minutes for all of it.
3. See [what you can build](/platforms) today and what is still in development.
4. Read [limits and what is unproven](/limits) before concluding anything.

If the output on your machine differs from what is written, that is a finding. Note the step.
