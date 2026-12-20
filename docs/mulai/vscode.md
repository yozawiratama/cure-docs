# Extension VS Code

Extension ini tipis. Semua kerja dilakukan CLI `cure`; extension memanggilnya, menaruh temuannya di
panel Problems, dan menampilkan manifest publish. Ia tidak menggantikan C# Dev Kit.

## Pasang

Pastikan `cure --version` sudah bekerja ([Pasang](/mulai/pasang)), lalu:

```powershell
code --install-extension "C:\path\to\dotnet-cure\src\editors\vscode\dotnet-cure-0.1.0.vsix"
```

Untuk IntelliSense dan debug C#, pasang juga C# Dev Kit dari Marketplace. Extension Cure tidak
membutuhkannya.

## Yang tersedia

| Di mana | Apa |
|---|---|
| Command Palette (`Ctrl+Shift+P`), ketik `Cure:` | Proyek baru, Build, Test, Dev, Diagnostics, Publish, Smoke, Doctor. **Proyek baru** membuat folder di samping proyek yang terbuka lalu menawarkan membukanya |
| Status bar kiri bawah | Proyek, target, dan mode: `Cure: Halo · win-x64 · native`. Klik untuk mengganti target |
| Panel Problems (`Ctrl+Shift+M`) | Temuan `CURE*`, `LAI*`, `IL*`, `CS*`, `CA*`. Klik untuk lompat ke barisnya |
| Explorer, klik kanan `cure-publish.json` | **Tampilkan laporan publish** |
| Berkas `.cs` | Snippet berawalan `cure-` |
| Berkas `cure.json` | Pelengkapan kunci dan keterangannya |

Extension aktif sendiri saat folder yang dibuka berisi `cure.json`.

## Coba cepat

Lakukan ini setelah menyelesaikan [tutorial 1](/tutorial/01-api-pertama), supaya proyek `Halo` sudah ada.

1. Buka foldernya: `code C:\kerja\cure-coba\Halo`.
2. Lihat status bar kiri bawah: `Cure: Halo · target? · native`.
3. `Ctrl+Shift+P` → **Cure: Build**. Terminal menampilkan keluaran `cure build`.
4. Buat berkas `Bad.cs` dari [tutorial 2](/tutorial/02-analyzer), lalu **Cure: Build** lagi.
   Buka panel Problems: `CURE1001` dan `CURE1002` muncul. Klik salah satunya.
5. Klik status bar, pilih `win-x64`.
6. `Ctrl+Shift+P` → **Cure: Publish**. Setelah selesai, notifikasi menawarkan **Laporan** dan **Smoke**.
7. Pilih **Laporan**: panel di samping menampilkan ukuran per kategori dan kontrak deploy.

## Snippet

| Awalan | Hasil | Butuh paket |
|---|---|---|
| `cure-taskscope` | `TaskScope.Run` dengan dua anak | `Cure.Async` |
| `cure-taskscope-opsi` | `TaskScope` dengan batas konkurensi dan tenggang pembatalan | `Cure.Async` |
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

## Batas

- Tidak ada IntelliSense, debug, atau navigasi kode dari extension ini.
- Panel Problems terisi dari keluaran perintah terakhir, bukan dari analisis saat mengetik.
- AutoImport belum terintegrasi dengan editor. Perilakunya bersama C# Dev Kit belum diuji.

## Yang sudah diuji

Extension dijalankan di VS Code 1.151 dengan profil terisolasi, 18 pemeriksaan:

- 12 perintah terdaftar; **Build** selesai dengan kode 0; `CURE1001` dan `CURE1002` muncul di Problems
  pada baris 5 `Bad.cs` sebagai peringatan; **Doctor** berjalan; laporan publish terbuka.
- **Publish** dengan kode yang salah gagal dengan kode 6 dan pesan error; setelah diperbaiki, berhasil,
  menulis manifest baru, dan pilihan **Laporan** membuka panelnya.
- **Proyek baru** membuat proyek di samping proyek yang sedang terbuka, bukan di dalamnya, dan menolak
  nama yang tidak sah sebelum perintah dijalankan.

Pada uji itu jawaban dialog (pilihan target, nama proyek, tombol notifikasi) disuntikkan oleh skrip.
Perintah `cure`-nya dijalankan sungguhan, tetapi klik oleh tangan manusia belum pernah terjadi.

## Melepas

```powershell
code --uninstall-extension cure-experimental.dotnet-cure
```

Lanjut: [Tutorial 1](/tutorial/01-api-pertama).
