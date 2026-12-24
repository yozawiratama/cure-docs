# Publish NativeAOT

**Tujuan:** menghasilkan executable native, membaca laporan ukurannya, dan mengujinya. Sekitar 8 menit;
publish pertama memakan 1–2 menit.

## Target wajib disebut

::: code-group

```powershell [PowerShell]
cure publish
```

```bash [bash]
cure publish
```

:::

::: code-group

```text [Windows]
error: --target is required; the deployment target is never inferred from the build machine.
  next step: example: cure publish --target linux-x64 (this host: win-x64).
```

```text [Linux]
error: --target is required; the deployment target is never inferred from the build machine.
  next step: example: cure publish --target linux-x64 (this host: linux-x64).
```

:::

Kode keluar 2. Cure tidak menebak target: OS, arsitektur, dan libc harus dinyatakan.

## Publish

Publish untuk sistem yang sedang kamu pakai. NativeAOT tidak bisa lintas sistem operasi; itu bahasan
[Uji mesin bersih](/id/tutorial/04-clean-machine).

::: code-group

```powershell [PowerShell]
cure publish --target win-x64
```

```bash [bash]
cure publish --target linux-x64
```

:::

::: code-group

```text [Windows]
info: Publishing native-aot for win-x64 ...

CURE PUBLISH ANALYSIS (all sizes: measured from the publish directory)

Application: Hello
Target:      win-x64
Mode:        native-aot
Runtime:     no .NET Runtime/CoreCLR/JIT; native OS dependencies may remain

Main executable:       10.61 MB (11,120,640 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   54.31 MB (56,946,688 B)
Other files:           281 B (281 B)
-----------------------------------------------
Total publish output:  64.91 MB (68,067,609 B)  [5 files]

ReadyToRun:            disabled
Self-contained:        not applicable (NativeAOT)
NativeAOT:             enabled
Trimming:              full (inherent to NativeAOT; guarded by the zero-warning gate)
Optimization policy:   size

Warnings:
- Native library dependencies could not be discovered automatically on this host.
```

```text [Linux]
info: Publishing native-aot for linux-x64 ...

CURE PUBLISH ANALYSIS (all sizes: measured from the publish directory)

Application: Hello
Target:      linux-x64
Mode:        native-aot
Runtime:     no .NET Runtime/CoreCLR/JIT; native OS dependencies may remain

Main executable:       12.28 MB (12,874,248 B)
Application files:     0 B (0 B)
Runtime components:    0 B (0 B)
Native dependencies:   0 B (0 B)
Symbols/debug files:   25.83 MB (27,089,440 B)
Other files:           281 B (281 B)
-----------------------------------------------
Total publish output:  38.11 MB (39,963,969 B)  [5 files]

ReadyToRun:            disabled
Self-contained:        not applicable (NativeAOT)
NativeAOT:             enabled
Trimming:              full (inherent to NativeAOT; guarded by the zero-warning gate)
Optimization policy:   size

Warnings:
- OS dependency: libicu MUST be present on the target: without it the application stops at startup. ...
- OS dependency: OpenSSL (libssl) MUST be present on the target when the application uses cryptography, hashing, HTTPS, or TLS: ...
```

:::

::: warning Peringatan NU1903
Dengan SDK lama seperti 10.0.103, setiap publish NativeAOT menampilkan `warning NU1903` tentang
`Microsoft.DotNet.ILCompiler` 10.0.3. Itu peringatan keamanan dari NuGet untuk paket yang dibawa SDK,
bukan dari kode kamu. Perbarui .NET SDK: dengan 10.0.405 peringatannya hilang.
:::

## Baca laporannya

- **Mode: native-aot.** Tidak ada CoreCLR, tidak ada JIT.
- **Main executable, 10,6 MB di Windows dan 12,3 MB di Linux.** Ini yang kamu kirim. Kode yang tidak
  terjangkau tidak ikut, dan `size` adalah bawaannya; `--opt balanced` atau `--opt speed` mengubahnya.
- **Symbols.** Berkas debug (`.pdb` di Windows, `.dbg` di Linux). Tidak perlu ikut ke server.
- **Total.** Cure melaporkan seluruh folder, bukan hanya executable, supaya angkanya tidak menyesatkan.
- **Warnings** jujur soal batas. Di Windows, Cure tidak bisa mendaftar pustaka native yang dibutuhkan
  executable. Di Linux ia menyebut dua pustaka yang wajib ada di mesin tujuan; lanjutannya di
  [Uji mesin bersih](/id/tutorial/04-clean-machine#yang-dibutuhkan-di-mesin-linux-tujuan).

## Lihat hasilnya

::: code-group

```powershell [PowerShell]
Get-ChildItem artifacts\publish\win-x64\native-aot
```

```bash [bash]
ls -l artifacts/publish/linux-x64/native-aot
```

:::

::: code-group

```text [Windows]
         119  appsettings.json
       2,943  cure-publish.json
         109  cure.json
  11,120,640  Hello.exe
  56,946,688  Hello.pdb
          53  Hello.staticwebassets.endpoints.json
```

```text [Linux]
-rwxr-xr-x 1 dev dev 12874248 Dec 24 13:25 Hello
-rwxr-xr-x 1 dev dev 27089440 Dec 24 13:25 Hello.dbg
-rw-r--r-- 1 dev dev       53 Dec 24 13:25 Hello.staticwebassets.endpoints.json
-rw-r--r-- 1 dev dev      119 Dec 24 13:23 appsettings.json
-rw-r--r-- 1 dev dev     3430 Dec 24 13:25 cure-publish.json
-rw-r--r-- 1 dev dev      109 Dec 24 13:23 cure.json
```

:::

Tidak ada satu pun `.dll`. Jalankan langsung:

::: code-group

```powershell [PowerShell]
.\artifacts\publish\win-x64\native-aot\Hello.exe --smoke
```

```bash [bash]
./artifacts/publish/linux-x64/native-aot/Hello --smoke
```

:::

```text
info: Microsoft.Hosting.Lifetime[14]
      Now listening on: http://127.0.0.1:37031
info: Microsoft.Hosting.Lifetime[0]
      Application started. Press Ctrl+C to shut down.
info: Microsoft.Hosting.Lifetime[0]
      Application is shutting down...
smoke: ok
```

Nomor port acak, jadi angkamu akan berbeda.

## Uji asap

::: code-group

```powershell [PowerShell]
cure smoke --publish-dir artifacts\publish\win-x64\native-aot
```

```bash [bash]
cure smoke --publish-dir artifacts/publish/linux-x64/native-aot
```

:::

```text
warning: The application ran, but the test environment is NOT proven clean: host (.NET variables removed). this host has the .NET SDK installed; it is not a clean machine, only a process without .NET variables.
```

Kode keluarnya 0 dan statusnya `passed-unclean`. Aplikasinya jalan, tetapi Cure menolak menyebut
lingkungannya bersih, karena mesin ini punya .NET SDK. Status `passed-clean` hanya diberikan bila
lingkungan terbukti tanpa .NET. Itu bahasan [Uji mesin bersih](/id/tutorial/04-clean-machine).

## Manifest

Setiap publish menulis `cure-publish.json` di samping executable. Isinya kontrak deploy: target, mode,
apa yang dibutuhkan di mesin tujuan, daftar berkas dengan ukuran dan SHA-256, dan hasil uji asap.

::: code-group

```powershell [PowerShell]
Get-Content artifacts\publish\win-x64\native-aot\cure-publish.json | Select-Object -First 24
```

```bash [bash]
head -n 24 artifacts/publish/linux-x64/native-aot/cure-publish.json
```

:::

Di VS Code: klik kanan `cure-publish.json` → **Show publish report**.

Penjelasan tiap kunci ada di [Manifest publish](/id/reference/manifest).

## Simpan pembanding ukuran

::: code-group

```powershell [PowerShell]
cure publish --target win-x64 --save-baseline
```

```bash [bash]
cure publish --target linux-x64 --save-baseline
```

:::

Publish berikutnya menampilkan selisih terhadap angka ini, sehingga kenaikan ukuran terlihat saat
terjadi.

Lanjut: [API yang lebih besar: daftar tugas](/id/tutorial/tasks-api).
