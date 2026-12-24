# Manifest publish

Setiap `cure publish` yang berhasil menulis `cure-publish.json` di folder publish. Ini kontrak deploy:
apa yang dihasilkan, untuk target apa, dan apa yang tetap dibutuhkan di mesin tujuan.

Di VS Code: klik kanan berkasnya → **Show publish report**.

Teks di dalam manifest selalu berbahasa Inggris, apa pun nilai `CURE_LANG`, supaya berkasnya tidak
bergantung pada siapa yang membangun.

## Contoh

Dari [Publish NativeAOT](/id/tutorial/03-publish), dipersingkat. Dua tab itu adalah aplikasi yang sama,
dipublish di masing-masing sistem.

::: code-group

```json [Windows]
{
  "schemaVersion": "1",
  "applicationName": "Hello",
  "cureVersion": "0.1.0",
  "sdkVersion": "10.0.103",
  "targetFramework": "net10.0",
  "runtimeIdentifier": "win-x64",
  "os": "win",
  "architecture": "x64",
  "libc": null,
  "buildHost": "win-x64",
  "abiAssumptions": [
    "A Windows x64/arm64 release supported by .NET is installed; the tool does not check a minimum version (declared)."
  ],
  "externalAssumptions": [],
  "requestedDeploymentMode": "native-aot",
  "deploymentMode": "native-aot",
  "fallbackReason": null,
  "requiresInstalledDotnetRuntime": false,
  "requiresCoreClr": false,
  "requiresJit": false,
  "nativeAot": true,
  "readyToRun": false,
  "singleFile": false,
  "compressed": false,
  "invariantGlobalization": false,
  "optimizationPolicy": "size",
  "qualityProfile": "production",
  "packageShape": "directory",
  "nativeDependencyDiscovery": "not-available",
  "nativeDependencies": null,
  "artifacts": [
    { "path": "Hello.exe", "bytes": 11120640, "category": "MainExecutable", "sha256": "befe2e26…" },
    { "path": "Hello.pdb", "bytes": 56946688, "category": "Symbols", "sha256": "cff00a2b…" }
  ],
  "mainExecutableBytes": 11120640,
  "totalBytes": 68067609,
  "compatibilityWarnings": [],
  "cleanEnvironmentTest": {
    "status": "passed-unclean",
    "environment": "host (.NET variables removed)",
    "detail": "this host has the .NET SDK installed; it is not a clean machine, only a process without .NET variables."
  }
}
```

```json [Linux]
{
  "schemaVersion": "1",
  "applicationName": "Hello",
  "cureVersion": "0.1.0",
  "sdkVersion": "10.0.103",
  "targetFramework": "net10.0",
  "runtimeIdentifier": "linux-x64",
  "os": "linux",
  "architecture": "x64",
  "libc": "glibc",
  "buildHost": "linux-x64",
  "abiAssumptions": [
    "libc: glibc (declared by the RID)",
    "glibc >= 2.39 (measured: the build host's version; the native binary is bound to this version or newer)"
  ],
  "externalAssumptions": [
    "OS facilities are still required: DNS, the TLS certificate store, time zone data (declared).",
    "OpenSSL (libssl) MUST be present on the target when the application uses cryptography, hashing, HTTPS, or TLS: ...",
    "libicu MUST be present on the target: without it the application stops at startup. ..."
  ],
  "requestedDeploymentMode": "native-aot",
  "deploymentMode": "native-aot",
  "fallbackReason": null,
  "requiresInstalledDotnetRuntime": false,
  "nativeAot": true,
  "nativeDependencyDiscovery": "ldd",
  "nativeDependencies": [
    "ld-linux-x86-64.so.2",
    "libc.so.6",
    "libm.so.6"
  ],
  "artifacts": [
    { "path": "Hello", "bytes": 13183224, "category": "MainExecutable", "sha256": "…" },
    { "path": "Hello.dbg", "bytes": 26868544, "category": "Symbols", "sha256": "…" }
  ],
  "cleanEnvironmentTest": {
    "status": "passed-unclean",
    "environment": "host (.NET variables removed)",
    "detail": "this host has the .NET SDK installed; it is not a clean machine, only a process without .NET variables."
  }
}
```

:::

## Kunci yang paling penting

| Kunci | Pertanyaan yang dijawabnya |
|---|---|
| `requiresInstalledDotnetRuntime` | Apakah mesin tujuan harus memasang .NET? |
| `requestedDeploymentMode` vs `deploymentMode` | Apakah yang dihasilkan sama dengan yang diminta? |
| `fallbackReason` | Kalau berbeda, kenapa? `null` berarti tidak ada fallback |
| `abiAssumptions` | Apa yang diandaikan soal OS dan libc tujuan? |
| `externalAssumptions` | Apa yang harus ada di mesin tujuan tetapi tidak ikut artefak? (libicu, OpenSSL) |
| `nativeDependencies` | Pustaka native yang ditemukan `ldd`. Hanya untuk target Linux yang dibangun di Linux atau WSL |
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
