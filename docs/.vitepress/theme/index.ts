import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'

// Every command is shown for two shells: tab 1 = Windows (PowerShell), tab 2 = Linux (bash).
// Picking a shell once applies to every tab group on every page, and is remembered.
const KEY = 'cure-docs-shell'

function apply(index: number) {
  document.querySelectorAll<HTMLElement>('.vp-code-group').forEach((group) => {
    const inputs = group.querySelectorAll<HTMLInputElement>(':scope > .tabs > input')
    const blocks = group.querySelectorAll<HTMLElement>(':scope > .blocks > *')
    if (inputs.length !== 2 || blocks.length !== 2) return
    inputs[index].checked = true
    blocks.forEach((b, i) => b.classList.toggle('active', i === index))
  })
}

function stored(): number {
  const v = localStorage.getItem(KEY)
  if (v === '0' || v === '1') return Number(v)
  // First visit: follow the reader's own operating system.
  return /Win/i.test(navigator.platform || navigator.userAgent) ? 0 : 1
}

export default {
  extends: DefaultTheme,
  enhanceApp({ router }) {
    if (typeof window === 'undefined') return
    document.addEventListener('click', (e) => {
      const label = (e.target as HTMLElement).closest?.('.vp-code-group > .tabs > label')
      if (!label) return
      const labels = Array.from(label.parentElement!.querySelectorAll('label'))
      if (labels.length !== 2) return
      const index = labels.indexOf(label as HTMLLabelElement)
      localStorage.setItem(KEY, String(index))
      const top = label.getBoundingClientRect().top
      apply(index)
      // Keep the clicked tab where it was: other groups above may have changed height.
      window.scrollBy(0, label.getBoundingClientRect().top - top)
    })
    const run = () => setTimeout(() => apply(stored()), 0)
    router.onAfterRouteChanged = run
    window.addEventListener('DOMContentLoaded', run)
    run()
  },
} satisfies Theme
