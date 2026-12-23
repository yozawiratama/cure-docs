# Extension VS Code

Extension ini tipis. Semua kerja dilakukan CLI `cure`; extension memanggilnya, menaruh temuannya di
panel Problems, dan menampilkan manifest publish. Ia tidak menggantikan C# Dev Kit.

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
code --install-extension "$CureSrc\editors\vscode\dotnet-cure-0.1.0.vsix"
```

```bash [bash]
(cd "$CURE_SRC/editors/vscode" && npx @vscode/vsce package)
code --install-extension "$CURE_SRC/editors/vscode/dotnet-cure-0.1.0.vsix"
```

:::

Untuk IntelliSense dan debug C#, pasang juga C# Dev Kit dari Marketplace. Extension Cure tidak
membutuhkannya.

## Yang tersedia

| Di mana | Apa |
|---|---|
| Command Palette (`Ctrl+Shift+P`, di macOS `Cmd+Shift+P`), ketik `Cure:` | New project, Build, Test, Dev, Diagnostics, Publish, Smoke, Doctor. **New project** membuat folder di samping proyek yang terbuka lalu menawarkan membukanya |
| Status bar kiri bawah | Proyek, target, dan mode: `Cure: Hello · win-x64 · native`. Klik untuk mengganti target |
| Panel Problems (`Ctrl+Shift+M`) | Temuan `CURE*`, `LAI*`, `IL*`, `CS*`, `CA*`. Klik untuk lompat ke barisnya |
| Explorer, klik kanan `cure-publish.json` | **Show publish report** |
| Berkas `.cs` | Snippet berawalan `cure-` |
| Berkas `cure.json` | Pelengkapan kunci dan keterangannya |

Extension aktif sendiri saat folder yang dibuka berisi `cure.json`.

Nama perintah di atas adalah versi Inggris. Kalau bahasa tampilan VS Code-mu Indonesia, judulnya muncul
dalam bahasa Indonesia (misalnya **Tampilkan laporan publish**); lihat setelan `cure.language`.

## Coba cepat

Lakukan ini setelah menyelesaikan [API pertama](/id/tutorial/01-first-api), supaya proyek `Hello` sudah
ada.

1. Buka foldernya di VS Code: `code Hello` dari folder kerjamu.
2. Lihat status bar kiri bawah: `Cure: Hello · target? · native`.
3. `Ctrl+Shift+P` → **Cure: Build**. Terminal menampilkan keluaran `cure build`.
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

## Setelan

| Setelan | Bawaan | Arti |
|---|---|---|
| `cure.path` | `cure` | Perintah atau jalur lengkap ke `cure` |
| `cure.target` | kosong | RID untuk publish. Kosong berarti ditanya |
| `cure.mode` | `native` | `native`, `self-contained`, atau `framework-dependent` |
| `cure.allowFallback` | `false` | Menambah `--allow-fallback self-contained` saat publish |
| `cure.language` | `auto` | `auto`, `en`, atau `id`. `auto` mengikuti bahasa tampilan VS Code: Indonesia bila VS Code berbahasa Indonesia, selain itu Inggris. Pilihan ini juga diteruskan ke CLI |

## Batas

- Tidak ada IntelliSense, debug, atau navigasi kode dari extension ini.
- Panel Problems terisi dari keluaran perintah terakhir, bukan dari analisis saat mengetik.
- AutoImport belum terintegrasi dengan editor. Perilakunya bersama C# Dev Kit belum diuji.

## Yang sudah diuji

Extension dijalankan di VS Code 1.151 pada Windows dengan profil terisolasi, 18 pemeriksaan:

- 12 perintah terdaftar; **Build** selesai dengan kode 0; `CURE1001` dan `CURE1002` muncul di Problems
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
code --uninstall-extension cure-experimental.dotnet-cure
```

```bash [bash]
code --uninstall-extension cure-experimental.dotnet-cure
```

:::

Lanjut: [API pertama](/id/tutorial/01-first-api).
