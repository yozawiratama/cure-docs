import { defineConfig, type DefaultTheme } from 'vitepress'

// English is the default and lives at the root; Indonesian mirrors every page under /id/.
// Both languages share the same paths so the language switcher lands on the same page.
type Labels = {
  start: string; tutorial: string; reference: string; limits: string; limitsLong: string
  whatIs: string; install: string; vscode: string
  t: [string, string, string, string, string, string, string]
  cli: string; diagnostics: string; manifest: string
}

function nav(p: string, l: Labels): DefaultTheme.NavItem[] {
  return [
    { text: l.start, link: `${p}/start/install` },
    { text: l.tutorial, link: `${p}/tutorial/01-first-api` },
    { text: l.reference, link: `${p}/reference/cli` },
    { text: l.limits, link: `${p}/limits` },
  ]
}

function sidebar(p: string, l: Labels): DefaultTheme.SidebarItem[] {
  const slugs = ['01-first-api', '02-analyzers', '03-publish', '04-clean-machine', '05-refusal', '06-autoimport', '07-worker']
  return [
    {
      text: l.start,
      items: [
        { text: l.whatIs, link: `${p}/start/what-is` },
        { text: l.install, link: `${p}/start/install` },
        { text: l.vscode, link: `${p}/start/vscode` },
      ],
    },
    { text: l.tutorial, items: slugs.map((s, i) => ({ text: `${i + 1}. ${l.t[i]}`, link: `${p}/tutorial/${s}` })) },
    {
      text: l.reference,
      items: [
        { text: l.cli, link: `${p}/reference/cli` },
        { text: l.diagnostics, link: `${p}/reference/diagnostics` },
        { text: l.manifest, link: `${p}/reference/manifest` },
      ],
    },
    { text: l.limitsLong, link: `${p}/limits` },
  ]
}

const en: Labels = {
  start: 'Start', tutorial: 'Tutorial', reference: 'Reference', limits: 'Limits',
  limitsLong: 'Limits and what is unproven',
  whatIs: 'What is .NET Cure', install: 'Install', vscode: 'VS Code extension',
  t: ['First API', 'Analyzers catch mistakes', 'Publish NativeAOT', 'Clean-machine test', 'When NativeAOT refuses', 'AutoImport', 'Worker with TaskScope'],
  cli: 'CLI commands', diagnostics: 'Diagnostics', manifest: 'Publish manifest',
}

const id: Labels = {
  start: 'Mulai', tutorial: 'Tutorial', reference: 'Rujukan', limits: 'Batas',
  limitsLong: 'Batas dan yang belum terbukti',
  whatIs: 'Apa itu .NET Cure', install: 'Pasang', vscode: 'Extension VS Code',
  t: ['API pertama', 'Analyzer menangkap kesalahan', 'Publish NativeAOT', 'Uji mesin bersih', 'Saat NativeAOT menolak', 'AutoImport', 'Worker dengan TaskScope'],
  cli: 'Perintah CLI', diagnostics: 'Diagnostik', manifest: 'Manifest publish',
}

export default defineConfig({
  title: '.NET Cure',
  cleanUrls: true,
  lastUpdated: false,
  themeConfig: {
    search: {
      provider: 'local',
      options: {
        locales: {
          id: {
            translations: {
              button: { buttonText: 'Cari', buttonAriaLabel: 'Cari' },
              modal: {
                noResultsText: 'Tidak ada hasil untuk',
                resetButtonTitle: 'Hapus',
                footer: { selectText: 'pilih', navigateText: 'pindah', closeText: 'tutup' },
              },
            },
          },
        },
      },
    },
  },
  locales: {
    root: {
      label: 'English',
      lang: 'en-US',
      description: 'Documentation and tutorial for .NET Cure 0.1 (experimental): Build Better. Ship Smaller.',
      themeConfig: {
        nav: nav('', en),
        sidebar: sidebar('', en),
        outline: { level: [2, 3] },
        footer: { message: '.NET Cure 0.1, experimental. The name is temporary.' },
      },
    },
    id: {
      label: 'Indonesia',
      lang: 'id-ID',
      description: 'Dokumentasi dan tutorial .NET Cure 0.1 (eksperimental): Build Better. Ship Smaller.',
      themeConfig: {
        nav: nav('/id', id),
        sidebar: sidebar('/id', id),
        outline: { label: 'Di halaman ini', level: [2, 3] },
        docFooter: { prev: 'Sebelumnya', next: 'Berikutnya' },
        darkModeSwitchLabel: 'Tampilan',
        sidebarMenuLabel: 'Menu',
        returnToTopLabel: 'Ke atas',
        langMenuLabel: 'Ganti bahasa',
        footer: { message: '.NET Cure 0.1, eksperimental. Nama masih sementara.' },
      },
    },
  },
})
