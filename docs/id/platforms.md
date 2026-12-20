# Apa yang bisa dibangun

Cure 0.1 bukan untuk API saja, tetapi juga belum untuk semuanya. Halaman ini menyatakan posisi tiap
jenis aplikasi, supaya tidak ada yang perlu menebak.

## Jenis aplikasi

| Jenis | Status | Mulai dari sini |
| --- | --- | --- |
| Web API | **Didukung.** Templat `api`; direkam di Windows dan Linux | [API pertama](/id/tutorial/01-first-api), [API yang lebih besar](/id/tutorial/tasks-api) |
| Alat baris perintah | **Didukung.** Templat `console` | [Alat baris perintah](/id/tutorial/tasks-cli) |
| Layanan latar | **Didukung.** Templat `worker` | [Worker dengan TaskScope](/id/tutorial/07-worker) |
| Halaman web | **Dalam pengembangan.** Berkas statis dan HTML dari server bisa; Razor tidak | [Halaman web](/id/tutorial/web-page) |
| Desktop | **Dalam pengembangan.** Satu percobaan dengan Avalonia di Windows | [Desktop](/id/tutorial/desktop) |
| Mobile, game, WebAssembly | **Belum dimulai.** Belum ada yang dicoba | |

"Didukung" berarti: ada templatnya, tutorialnya direkam dari jalankan sungguhan, dan hasil publish-nya
NativeAOT tanpa butuh .NET di mesin tujuan.

## Sistem operasi

| Target | Status |
| --- | --- |
| Windows x64 | Didukung |
| Linux x64 (glibc) | Didukung, dibangun di Linux |
| Linux x64 dibangun di Windows | Eksperimental, dengan [`--cross`](/id/tutorial/04-clean-machine#eksperimental-biner-linux-dari-windows) |
| Linux arm64, Alpine (musl), macOS | Belum didukung di 0.1 |

Rincian dan pengukuran di baliknya ada di [Batas dan yang belum terbukti](/id/limits).
