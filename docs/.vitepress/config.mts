import { defineConfig } from 'vitepress'

export default defineConfig({
  lang: 'id-ID',
  title: '.NET Cure',
  description: 'Dokumentasi dan tutorial .NET Cure 0.1 (eksperimental): Build Better. Ship Smaller.',
  cleanUrls: true,
  lastUpdated: false,
  themeConfig: {
    nav: [
      { text: 'Mulai', link: '/mulai/pasang' },
      { text: 'Tutorial', link: '/tutorial/01-api-pertama' },
      { text: 'Rujukan', link: '/rujukan/cli' },
      { text: 'Batas', link: '/batas' },
    ],
    sidebar: [
      {
        text: 'Mulai',
        items: [
          { text: 'Apa itu .NET Cure', link: '/mulai/apa-itu' },
          { text: 'Pasang', link: '/mulai/pasang' },
          { text: 'Extension VS Code', link: '/mulai/vscode' },
        ],
      },
      {
        text: 'Tutorial',
        items: [
          { text: '1. API pertama', link: '/tutorial/01-api-pertama' },
          { text: '2. Analyzer menangkap kesalahan', link: '/tutorial/02-analyzer' },
          { text: '3. Publish NativeAOT', link: '/tutorial/03-publish' },
          { text: '4. Uji mesin bersih di Linux', link: '/tutorial/04-linux' },
          { text: '5. Saat NativeAOT menolak', link: '/tutorial/05-menolak' },
          { text: '6. AutoImport', link: '/tutorial/06-autoimport' },
          { text: '7. Worker dengan TaskScope', link: '/tutorial/07-worker' },
        ],
      },
      {
        text: 'Rujukan',
        items: [
          { text: 'Perintah CLI', link: '/rujukan/cli' },
          { text: 'Diagnostik', link: '/rujukan/diagnostik' },
          { text: 'Manifest publish', link: '/rujukan/manifest' },
        ],
      },
      { text: 'Batas dan yang belum terbukti', link: '/batas' },
    ],
    outline: { label: 'Di halaman ini', level: [2, 3] },
    docFooter: { prev: 'Sebelumnya', next: 'Berikutnya' },
    darkModeSwitchLabel: 'Tampilan',
    sidebarMenuLabel: 'Menu',
    returnToTopLabel: 'Ke atas',
    search: {
      provider: 'local',
      options: {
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
    footer: { message: '.NET Cure 0.1 — eksperimental. Nama masih sementara.' },
  },
})
