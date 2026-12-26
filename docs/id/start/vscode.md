# Extension VS Code

Tulis kode lalu simpan: sebentar kemudian editor sudah mengenalnya. Tipe milik proyekmu tidak butuh
`using`, service baru langsung terdaftar, dan kesalahan digarisbawahi bersama perbaikannya. Tanpa build di
antaranya. Ada juga panel yang menunjukkan isi programmu.

Kerjanya dilakukan CLI `cure`; extension ini memanggilnya. Bagian C#-nya sendiri (pelengkapan, warna, lompat
ke definisi) datang dari extension C#, dengan atau tanpa C# Dev Kit.

::: warning Baru diuji di Windows
Extension ini sudah dijalankan di Windows. Sejauh yang kami tahu tidak ada bagiannya yang khusus
Windows, tetapi ia belum pernah dijalankan di Linux atau macOS.
:::

## Pasang

Pastikan `cure --version` sudah bekerja ([Pasang](/id/start/install)), lalu buat extension-nya
dari kode sumber Cure dan pasang. Langkah ini perlu [Node.js](https://nodejs.org). `CureSrc` adalah
variabel yang disetel di halaman pasang.

::: code-group

```powershell [PowerShell]
Push-Location "$CureSrc\editors\vscode"
npx @vscode/vsce package
Pop-Location
code --install-extension "$CureSrc\editors\vscode\dotcure-0.1.0.vsix"
```

```bash [bash]
(cd "$CURE_SRC/editors/vscode" && npx @vscode/vsce package)
code --install-extension "$CURE_SRC/editors/vscode/dotcure-0.1.0.vsix"
```

:::

Pasang juga [extension C#](https://marketplace.visualstudio.com/items?itemName=ms-dotnettools.csharp) dari
Marketplace. IntelliSense, perbaikan sekali klik untuk temuan `CURE*`, dan debug membutuhkannya.

Build proyekmu sekali sebelum mengandalkan editor. Build pertama meninggalkan daftar berkas dan paket yang
dibaca penyegaran berikutnya. Proyek dari Cure yang lebih lama perlu
[`cure upgrade`](/id/reference/cli#cure-upgrade) sekali supaya ikon lampu `CURE*` muncul.

## Saat mengetik dan menyimpan

Setiap kali kamu menyimpan, extension menyegarkan yang dibuat Cure: impor, context JSON, dan pendaftaran
service. Pada uji kami garis merah hilang sekitar 3 detik sesudah menyimpan, tanpa build.

| Yang kamu lihat | Artinya |
|---|---|
| Garis merah di bawah sebuah tipe hilang | AutoImport menemukannya |
| `CWI0001` di sebuah class | Ia butuh service yang tidak didaftarkan siapa pun |
| Ikon lampu | Ada perbaikan yang bisa dituliskan Cure |
| Teks saat kursor diam di atas temuan | Maksudnya, dan apa yang harus dilakukan |

Ikon lampu menawarkan ini:

| Temuan | Perbaikan |
|---|---|
| `CURE1001`, `CURE1004` | Pakai `await`. Ditawarkan di kode yang sudah `async`, di top-level statement, dan di lambda endpoint |
| `CURE1002` | Kembalikan `Task`, bukan `void` |
| `CWI0001` | Daftarkan class yang menyediakan service-nya, atau buat class itu bila belum ada |
| `LAI0002` | Tambahkan `using` milik kandidat yang kamu pilih |

Baris `using` dan anggota private yang tidak terpakai juga punya ikon lampu. Yang itu datang dari extension C#.

Penyegaran menjalankan satu proses `cure` di latar untuk tiap proyek yang terbuka. Proses itu berakhir sesudah
sepuluh menit tanpa penyimpanan, dan saat VS Code ditutup. Setel `cure.refreshOnSave` ke `false` untuk
mematikannya.

::: info Berkas baru dan tanggal .csproj
Extension C# sendiri tidak menyadari berkas baru, jadi class baru akan tetap tidak dikenal. Saat berkas `.cs`
muncul atau hilang, extension Cure memberi `.csproj`-mu tanggal baru supaya extension C# membaca ulang
proyeknya. Isi berkasnya tidak berubah. Kalau C# Dev Kit terpasang, langkah ini dilewati.
:::

## Panel Arsitektur

Klik ikon DotCure di bilah samping. Panelnya berisi endpoint, worker, service, dan model. Buka sebuah endpoint
untuk melihat service yang dibutuhkannya, lalu apa yang dibutuhkan service itu. Klik sebuah baris untuk
membuka kodenya.

- **Dipakai oleh** di bawah service atau model menyebut semua yang bergantung padanya.
- **Lihat alur**, ikon di kanan baris, menggambar jalan dari satu endpoint sampai ke penyimpanannya.
- Di atas setiap service dan endpoint di kode ada baris kecil: *dipakai oleh 2* dan *lihat alur*.
- **Perlu dilihat** mengumpulkan service yang tidak disediakan siapa pun, lingkaran, dan bagian yang tidak
  terbaca Cure.

Kalau kodenya sedang tidak bisa dibaca, peta terakhir tetap tampil dan panel mengatakannya. Peta yang sama ada
di terminal: [`cure map`](/id/reference/cli#cure-map).

## Perintah dan tempat lain

| Di mana | Apa |
|---|---|
| Command Palette (`Ctrl+Shift+P`, di macOS `Cmd+Shift+P`), ketik `Cure:` | New project, Generate, Add package, Build, Test, Dev, Debug, Diagnostics, Publish, Smoke, Upgrade, Doctor, Show flow |
| Explorer, klik kanan sebuah folder | **Generate…** membuat model, service, endpoint, worker, command, atau satu fitur utuh di folder itu |
| Kanan atas berkas `.cs` | Jalankan dengan `cure dev`, atau mulai di bawah debugger |
| Status bar kiri bawah | Proyek, target, dan mode: `Cure: Hello · win-x64 · native`. Klik untuk mengganti target |
| Panel Problems (`Ctrl+Shift+M`) | Temuan `CURE*`, `LAI*`, `CWI*`, `IL*`, `CS*`, `CA*`. Klik untuk lompat ke barisnya |
| Explorer, klik kanan `cure-publish.json` | **Show publish report** |
| Berkas `.cs` | Snippet berawalan `cure-` |
| Berkas `cure.json` | Pelengkapan kunci dan keterangannya |

**New project** bisa sekaligus menambah halaman Svelte atau React, membuat foldernya di samping proyek yang
terbuka, lalu menawarkan membukanya. **Add package** menampilkan nama pendek yang dikenal `cure`, lalu
menjalankan build supaya AutoImport mengenal tipe barunya.

Extension ini hanya jalan di folder yang kamu percaya, karena membangun proyek berarti menjalankan kodenya. Ia aktif sendiri saat folder yang dibuka berisi `cure.json`.

Nama perintah di atas adalah versi Inggris. Kalau bahasa tampilan VS Code-mu Indonesia, judulnya muncul
dalam bahasa Indonesia (misalnya **Tampilkan laporan publish**); lihat setelan `cure.language`.

## Coba cepat

Lakukan ini setelah menyelesaikan [API pertama](/id/tutorial/01-first-api), supaya proyek `Hello` sudah
ada.

1. Buka foldernya di VS Code: `code Hello` dari folder kerjamu.
2. Lihat status bar kiri bawah: `Cure: Hello · target? · native`.
3. `Ctrl+Shift+P` → **Cure: Build**. Terminal menampilkan keluaran `cure build`.
   Klik ikon DotCure di samping: endpoint-mu tampil di sana.
4. Buat berkas `Bad.cs` dari [Analyzer menangkap kesalahan](/id/tutorial/02-analyzers), lalu **Cure: Build** lagi.
   Buka panel Problems: `CURE1001` dan `CURE1002` muncul. Klik salah satunya.
5. Klik status bar, pilih target sistemmu sendiri (`win-x64` atau `linux-x64`).
6. Hapus `Bad.cs`, lalu `Ctrl+Shift+P` → **Cure: Publish**. Setelah selesai, notifikasi menawarkan
   **Report** dan **Smoke**.
7. Pilih **Report**: panel di samping menampilkan ukuran per kategori dan kontrak deploy.

## Snippet

| Awalan | Hasil | Butuh paket |
|---|---|---|
| `cure-taskscope` | `TaskScope.Run` dengan dua anak | `Cure.Async` |
| `cure-taskscope-options` | `TaskScope` dengan batas konkurensi dan tenggang pembatalan | `Cure.Async` |
| `cure-channel` | kanal berbatas | `Cure.Async` |
| `cure-buffer` | `MemoryBuffer.Rent` dengan `using` | `Cure.Memory` |
| `cure-smoke` | cabang `--smoke` untuk `cure smoke` | tidak ada |
| `cure-service` | class yang terdaftar sendiri | tidak ada |
| `cure-service-interface` | interface dan class yang menyediakannya | tidak ada |
| `cure-endpoints` | sekelompok endpoint yang terpasang sendiri | tidak ada |
| `cure-worker` | pekerjaan latar dengan timer | tidak ada |

## Setelan

| Setelan | Bawaan | Arti |
|---|---|---|
| `cure.path` | `cure` | Perintah atau jalur lengkap ke `cure` |
| `cure.target` | kosong | RID untuk publish. Kosong berarti ditanya |
| `cure.mode` | `native` | `native`, `self-contained`, atau `framework-dependent` |
| `cure.allowFallback` | `false` | Menambah `--allow-fallback self-contained` saat publish |
| `cure.refreshOnSave` | `true` | Segarkan editor sesudah menyimpan. Bila mati, editor berubah saat build berikutnya |
| `cure.codeLens` | `true` | Baris *dipakai oleh* dan *lihat alur* di atas kode |
| `cure.language` | `auto` | `auto`, `en`, atau `id`. `auto` mengikuti bahasa tampilan VS Code: Indonesia bila VS Code berbahasa Indonesia, selain itu Inggris. Pilihan ini juga diteruskan ke CLI |

## Batas

- Temuan milik Cure sendiri muncul sesudah menyimpan, bukan di setiap ketikan. Aturan `CURE*` tetap berjalan
  saat kamu mengetik.
- Peta menunjukkan yang tertulis di kode. Pendaftaran di dalam perulangan atau di dalam paket ditandai tidak
  terbaca, dan service dari paket tampil sebagai *dari luar proyek ini*.
- *Tidak dipakai apa pun di peta* adalah petunjuk, bukan bukti: kode juga bisa meminta service secara manual.
- Jawaban pertama sesudah proyek dibuka makan waktu beberapa detik; prosesnya lalu memakai sekitar 160 MB.

## Yang sudah diuji

Extension dijalankan di VS Code pada Windows dengan profil terisolasi. 24 pemeriksaan berjalan bersama
extension C#: panel dan gambarnya, garis merah yang hilang sesudah menyimpan tanpa build, pelengkapan tipe yang
baru diimpor, ikon lampu, berkas hasil **Generate**, `cure.json` yang rusak, dan program di bawah debugger.
Ke-24 pemeriksaan yang sama juga lulus dengan C# Dev Kit terpasang. 18 pemeriksaan lagi mencakup perintahnya:

- 18 perintah terdaftar; **Build** selesai dengan kode 0; `CURE1001` dan `CURE1002` muncul di Problems
  pada baris 5 `Bad.cs` sebagai peringatan; **Doctor** berjalan; laporan publish terbuka.
- **Publish** dengan kode yang salah gagal dengan kode 6 dan pesan error; setelah diperbaiki, berhasil,
  menulis manifest baru, dan pilihan **Report** membuka panelnya.
- **New project** membuat proyek di samping proyek yang sedang terbuka, bukan di dalamnya, dan menolak
  nama yang tidak sah sebelum perintah dijalankan.

Pada uji itu jawaban dialog (pilihan target, nama proyek, tombol notifikasi) disuntikkan oleh skrip.
Perintah `cure`-nya dijalankan sungguhan, tetapi klik oleh tangan manusia belum pernah terjadi. Jalur
tampilan Indonesia hanya dicakup tes unit.

## Melepas

::: code-group

```powershell [PowerShell]
code --uninstall-extension cure-experimental.dotcure
```

```bash [bash]
code --uninstall-extension cure-experimental.dotcure
```

:::

Lanjut: [API pertama](/id/tutorial/01-first-api).
