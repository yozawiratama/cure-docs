# Apa yang bisa dibangun

Cure 0.1 bukan untuk API saja, tetapi juga belum untuk semuanya. Halaman ini menyatakan posisi tiap
jenis aplikasi, supaya tidak ada yang perlu menebak.

## Jenis aplikasi

| Jenis | Status | Mulai dari sini |
| --- | --- | --- |
| Web API | **Didukung.** Templat `api`; direkam di Windows dan Linux | [API pertama](/id/tutorial/01-first-api), [API yang lebih besar](/id/tutorial/tasks-api) |
| Alat baris perintah | **Didukung.** Templat `console` | [Alat baris perintah](/id/tutorial/tasks-cli) |
| Layanan latar | **Didukung.** Templat `worker` | [Layanan latar](/id/tutorial/tasks-worker) |
| Halaman web | **Didukung, dalam satu bentuk:** HTML, CSS, dan JavaScript statis di samping API. Belum punya templat sendiri. Razor ditolak | [Halaman web](/id/tutorial/web-page) |
| Desktop | **Eksperimental.** Avalonia di atas templat `console`; jendelanya baru terbukti di Windows | [Jendela desktop](/id/tutorial/desktop) |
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
