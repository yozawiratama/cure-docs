# 3. Publish NativeAOT

**Tujuan:** menghasilkan executable native, membaca laporan ukurannya, dan mengujinya. Sekitar 8 menit;
publish pertama memakan 1–2 menit.

## Target wajib disebut

```powershell
cure publish
```

Perintah ini gagal dengan kode 2. Cure tidak menebak target: OS, arsitektur, dan libc harus dinyatakan.

## Publish

```powershell
cure publish --target win-x64
```

```text
info: Publish native-aot untuk win-x64 ...

CURE PUBLISH ANALYSIS (semua ukuran: terukur dari direktori publish)

Application: Halo
Target:      win-x64
Mode:        native-aot
Runtime:     tanpa .NET Runtime/CoreCLR/JIT; dependensi OS native bisa tetap ada

Main executable:       12.09 MB (12,674,560 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   52.11 MB (54,644,736 B)
Other files:           282 B (282 B)
-----------------------------------------------
Total publish output:  64.20 MB (67,319,578 B)  [5 berkas]

ReadyToRun:            disabled
Self-contained:        not applicable (NativeAOT)
NativeAOT:             enabled
Trimming:              full (melekat pada NativeAOT; dijaga gerbang nol-peringatan)
Optimization policy:   balanced

Warnings:
- Dependensi pustaka native tidak bisa ditemukan otomatis di host ini.
```

::: warning Peringatan NU1903
Setiap publish NativeAOT dengan SDK 10.0.103 menampilkan `warning NU1903` tentang
`Microsoft.DotNet.ILCompiler` 10.0.3. Itu peringatan keamanan dari NuGet untuk paket yang dibawa SDK,
bukan dari kode kamu. Menutupnya berarti memperbarui SDK. Lihat [Batas](/batas).
:::

## Baca laporannya

- **Mode: native-aot.** Tidak ada CoreCLR, tidak ada JIT.
- **Main executable 12,09 MB.** Ini yang kamu kirim.
- **Symbols 52,11 MB.** Berkas `.pdb` untuk debug. Tidak perlu ikut ke server.
- **Total 64,20 MB.** Cure melaporkan seluruh folder, bukan hanya executable, supaya angkanya tidak
  menyesatkan.
- **Peringatan terakhir** jujur soal batas: di Windows, Cure tidak bisa mendaftar pustaka native yang
  dibutuhkan executable.

## Lihat hasilnya

```powershell
Get-ChildItem artifacts\publish\win-x64\native-aot
```

```text
         119  appsettings.json
       2.871  cure-publish.json
         110  cure.json
  12.674.560  Halo.exe
  54.644.736  Halo.pdb
          53  Halo.staticwebassets.endpoints.json
```

Tidak ada satu pun `.dll`. Jalankan langsung:

```powershell
.\artifacts\publish\win-x64\native-aot\Halo.exe --smoke
```

```text
info: Microsoft.Hosting.Lifetime[14]
      Now listening on: http://127.0.0.1:65403
info: Microsoft.Hosting.Lifetime[0]
      Application started. Press Ctrl+C to shut down.
info: Microsoft.Hosting.Lifetime[0]
      Application is shutting down...
smoke: ok
```

Nomor port acak, jadi angkamu akan berbeda.

## Uji asap

```powershell
cure smoke --publish-dir artifacts\publish\win-x64\native-aot
```

```text
warning: Aplikasi jalan, tetapi lingkungan uji TIDAK terbukti bersih: host (variabel .NET dihapus). host ini memasang .NET SDK; ini bukan mesin bersih, hanya proses tanpa variabel .NET.
```

Kode keluarnya 0 dan statusnya `passed-unclean`. Aplikasinya jalan, tetapi Cure menolak menyebut
lingkungannya bersih, karena mesin ini punya .NET SDK. Status `passed-clean` hanya diberikan bila
lingkungan terbukti tanpa .NET. Itu yang kamu kerjakan di [tutorial 4](/tutorial/04-linux).

## Manifest

Setiap publish menulis `cure-publish.json` di samping executable. Isinya kontrak deploy: target, mode,
apa yang dibutuhkan di mesin tujuan, daftar berkas dengan ukuran dan SHA-256, dan hasil uji asap.

```powershell
Get-Content artifacts\publish\win-x64\native-aot\cure-publish.json | Select-Object -First 24
```

Di VS Code: klik kanan `cure-publish.json` → **Tampilkan laporan publish**.

Penjelasan tiap kunci ada di [Manifest publish](/rujukan/manifest).

## Simpan pembanding ukuran

```powershell
cure publish --target win-x64 --save-baseline
```

Publish berikutnya menampilkan selisih terhadap angka ini, sehingga kenaikan ukuran terlihat saat
terjadi.

Lanjut: [4. Uji mesin bersih di Linux](/tutorial/04-linux).
