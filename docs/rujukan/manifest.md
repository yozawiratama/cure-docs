# Manifest publish

Setiap `cure publish` yang berhasil menulis `cure-publish.json` di folder publish. Ini kontrak deploy:
apa yang dihasilkan, untuk target apa, dan apa yang tetap dibutuhkan di mesin tujuan.

Di VS Code: klik kanan berkasnya → **Tampilkan laporan publish**.

## Contoh

Dari [tutorial 3](/tutorial/03-publish), dipersingkat:

```json
{
  "schemaVersion": "1",
  "applicationName": "Halo",
  "cureVersion": "0.1.0",
  "sdkVersion": "10.0.103",
  "targetFramework": "net10.0",
  "runtimeIdentifier": "win-x64",
  "os": "win",
  "architecture": "x64",
  "libc": null,
  "buildHost": "win-x64",
  "requestedDeploymentMode": "native-aot",
  "deploymentMode": "native-aot",
  "fallbackReason": null,
  "requiresInstalledDotnetRuntime": false,
  "requiresCoreClr": false,
  "requiresJit": false,
  "nativeAot": true,
  "readyToRun": false,
  "singleFile": false,
  "invariantGlobalization": false,
  "optimizationPolicy": "balanced",
  "qualityProfile": "production",
  "packageShape": "directory",
  "nativeDependencyDiscovery": "not-available",
  "nativeDependencies": null,
  "artifacts": [
    { "path": "Halo.exe", "bytes": 12674560, "category": "MainExecutable", "sha256": "87afb5dc…" },
    { "path": "Halo.pdb", "bytes": 54644736, "category": "Symbols", "sha256": "779b2b23…" }
  ],
  "mainExecutableBytes": 12674560,
  "totalBytes": 67319578,
  "compatibilityWarnings": [],
  "cleanEnvironmentTest": {
    "status": "passed-unclean",
    "environment": "host (variabel .NET dihapus)",
    "detail": "host ini memasang .NET SDK; ini bukan mesin bersih, hanya proses tanpa variabel .NET."
  }
}
```

## Kunci yang paling penting

| Kunci | Pertanyaan yang dijawabnya |
|---|---|
| `requiresInstalledDotnetRuntime` | Apakah mesin tujuan harus memasang .NET? |
| `requestedDeploymentMode` vs `deploymentMode` | Apakah yang dihasilkan sama dengan yang diminta? |
| `fallbackReason` | Kalau berbeda, kenapa? `null` berarti tidak ada fallback |
| `abiAssumptions` | Apa yang diandaikan soal OS dan libc tujuan? |
| `externalAssumptions` | Apa yang harus ada di mesin tujuan tetapi tidak ikut artefak? (libicu, OpenSSL) |
| `nativeDependencies` | Pustaka native yang ditemukan `ldd`. Hanya untuk target Linux yang dibangun di Linux/WSL |
| `nativeDependencyDiscovery` | `ldd` atau `not-available`. Menyatakan apakah daftar di atas bisa dipercaya lengkap |
| `cleanEnvironmentTest.status` | Sudahkah ini terbukti jalan tanpa .NET? |
| `artifacts[].sha256` | Apakah berkas yang sampai di server sama dengan yang dibangun? |

## Kategori artefak

| Kategori | Isi |
|---|---|
| `MainExecutable` | Executable aplikasi |
| `ApplicationAssembly` | DLL aplikasi dan dependensinya (hanya mode CoreCLR) |
| `RuntimeComponent` | CoreCLR, JIT, pustaka kerangka (hanya self-contained) |
| `NativeLibrary` | Pustaka native yang ikut dikirim |
| `Symbols` | `.pdb`, `.dbg`, `.dwarf`. Tidak perlu di server |
| `Other` | Konfigurasi dan lainnya |

## Berkas pendamping

| Berkas | Dibuat oleh | Isi |
|---|---|---|
| `cure-publish.json` | setiap publish | manifest ini |
| `cure-size-baseline.json` | `--save-baseline` | ukuran pembanding |
| `Dockerfile` | `--package container` | image dengan base yang cocok untuk mode-nya |
