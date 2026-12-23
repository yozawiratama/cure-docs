import { defineConfig, type DefaultTheme } from 'vitepress'

// English is the default and lives at the root; Indonesian mirrors every page under /id/.
// Both languages share the same paths so the language switcher lands on the same page.
type Labels = {
  start: string; tutorial: string; reference: string; limits: string; limitsLong: string
  whatIs: string; install: string; vscode: string
  t: [string, string, string, string, string, string, string]
  basics: string; build: string; adds: string; platforms: string
  generate: string; tasksApi: string; tasksCli: string; webPage: string; fullStack: string; webRef: string; tasksWorker: string; desktop: string; soon: string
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
  const t = (slug: string, text: string) => ({ text, link: `${p}/tutorial/${slug}` })
  return [
    {
      text: l.start,
      items: [
        { text: l.whatIs, link: `${p}/start/what-is` },
        { text: l.install, link: `${p}/start/install` },
        { text: l.vscode, link: `${p}/start/vscode` },
        { text: l.platforms, link: `${p}/platforms` },
      ],
    },
    { text: l.basics, items: [t('01-first-api', l.t[0]), t('generate', l.generate), t('03-publish', l.t[2])] },
    {
      text: l.build,
      items: [
        t('tasks-api', l.tasksApi),
        t('tasks-cli', l.tasksCli),
        t('web-page', l.webPage),
        t('full-stack', `${l.fullStack} (${l.soon})`),
        t('tasks-worker', l.tasksWorker),
        t('desktop', `${l.desktop} (${l.soon})`),
      ],
    },
    { text: l.adds, items: [t('02-analyzers', l.t[1]), t('04-clean-machine', l.t[3]), t('05-refusal', l.t[4]), t('06-autoimport', l.t[5]), t('07-worker', l.t[6])] },
    {
      text: l.reference,
      items: [
        { text: l.cli, link: `${p}/reference/cli` },
        { text: l.diagnostics, link: `${p}/reference/diagnostics` },
        { text: l.manifest, link: `${p}/reference/manifest` },
        { text: l.webRef, link: `${p}/reference/web` },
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
  basics: 'Tutorial · Basics', build: 'Tutorial · Build an application', adds: 'Tutorial · What Cure adds to .NET',
  platforms: 'What you can build', generate: 'Creating a feature', tasksApi: 'A larger API', tasksCli: 'A command-line tool',
  webPage: 'A web page', fullStack: 'A front end: Svelte or React', webRef: 'Front end and live data', tasksWorker: 'A background service', desktop: 'A desktop window', soon: 'experimental',
  cli: 'CLI commands', diagnostics: 'Diagnostics', manifest: 'Publish manifest',
}

const id: Labels = {
  start: 'Mulai', tutorial: 'Tutorial', reference: 'Rujukan', limits: 'Batas',
  limitsLong: 'Batas dan yang belum terbukti',
  whatIs: 'Apa itu .NET Cure', install: 'Pasang', vscode: 'Extension VS Code',
  t: ['API pertama', 'Analyzer menangkap kesalahan', 'Publish NativeAOT', 'Uji mesin bersih', 'Saat NativeAOT menolak', 'AutoImport', 'Worker dengan TaskScope'],
  basics: 'Tutorial · Dasar', build: 'Tutorial · Membangun aplikasi', adds: 'Tutorial · Yang ditambahkan Cure pada .NET',
  platforms: 'Apa yang bisa dibangun', generate: 'Membuat fitur', tasksApi: 'API yang lebih besar', tasksCli: 'Alat baris perintah',
  webPage: 'Halaman web', fullStack: 'Front end: Svelte atau React', webRef: 'Front end dan data langsung', tasksWorker: 'Layanan latar', desktop: 'Jendela desktop', soon: 'eksperimental',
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
