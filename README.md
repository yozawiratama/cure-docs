# cure-docs

Documentation and tutorial site for .NET Cure 0.1 (experimental). VitePress. English is the default and
lives at the root of `docs/`; Indonesian mirrors every page under `docs/id/` with the same path, so the
language switcher lands on the same page.

```
pnpm install
pnpm dev        # http://localhost:5177
pnpm build      # fails on a dead link
```

Rules for editing:

- Every command is shown for two shells in a `::: code-group`: PowerShell first, bash second. Outputs
  that contain paths get a Windows and a Linux tab. The theme (`docs/.vitepress/theme/index.ts`) keeps
  the reader's choice across blocks and pages.
- Outputs on the pages were recorded from real runs on 2026-12-20. When `cure` changes, run
  `tools/record/` again on both systems and update the pages; do not edit outputs from memory.
- A change to an English page needs the same change in its `docs/id/` twin.

Status: `STATUS.md` (Indonesian).
