---
layout: home
hero:
  name: .NET Cure
  text: Build Better. Ship Smaller.
  tagline: Alur kerja .NET yang native-first. Versi 0.1, eksperimental.
  actions:
    - theme: brand
      text: Pasang dan mulai
      link: /id/start/install
    - theme: alt
      text: Langsung ke tutorial
      link: /id/tutorial/01-first-api
    - theme: alt
      text: English
      link: /
features:
  - title: Small
    details: Seluruh folder publish diukur, bukan hanya executable. API contoh di tutorial ini 10,7 MB sebagai NativeAOT dan 13,2 MB sebagai self-contained di Windows (12,3 dan 14,8 MB di Linux).
  - title: Native
    details: NativeAOT lebih dulu. Kalau aplikasi belum kompatibel, publish gagal dengan sebabnya. Mode tidak pernah turun diam-diam.
  - title: Safe
    details: Analyzer menandai pola async dan memori yang berbahaya sejak build. Profil strict menaikkannya menjadi error.
  - title: Portable
    details: Target selalu eksplisit. Hasil publish membawa manifest kontrak deploy dan bisa diuji di lingkungan tanpa .NET.
---

## Cara memakai situs ini

Setiap halaman tutorial berisi perintah yang kamu ketik dan keluaran yang seharusnya
muncul. Setiap perintah ditulis untuk **PowerShell** (Windows) dan **bash** (Linux); pilih shell-mu
sekali di blok perintah mana pun, dan seluruh situs mengikutinya.

Keluaran itu direkam dari jalankan sungguhan pada 20 Desember 2026, bukan ditulis dari ingatan:
Windows 11 x64 dan Ubuntu 24.04 (di WSL), keduanya dengan .NET SDK 10.0.103. macOS belum didukung di
0.1 dan belum pernah diuji.

Keluaran `cure` ditampilkan dalam bahasa Inggris, bahasa bawaannya. Untuk pesan berbahasa Indonesia di
terminalmu, setel `CURE_LANG=id`.

1. [Pasang](/id/start/install) `cure` dan [extension VS Code](/id/start/vscode). Sekitar 5 menit.
2. Kerjakan [tutorial](/id/tutorial/01-first-api): dasarnya dulu, lalu membangun aplikasi. Sekitar 90 menit untuk semuanya.
3. Lihat [apa yang bisa dibangun](/id/platforms) hari ini dan apa yang masih dalam pengembangan.
4. Baca [batas dan yang belum terbukti](/id/limits) sebelum menyimpulkan apa pun.

Kalau keluaran di mesinmu berbeda dari yang tertulis, itu temuan. Catat langkahnya.
