# Publish manifest

Every successful `cure publish` writes `cure-publish.json` into the publish folder. It is the deployment
contract: what was produced, for which target, and what the destination machine still needs.

In VS Code: right-click the file → **Show publish report**.

The text inside the manifest is always English, whatever `CURE_LANG` is, so the file does not depend on
who built it.

## Example

From [Publish NativeAOT](/tutorial/03-publish), shortened. The two tabs are the same application published on
each system.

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

## The keys that matter most

| Key | The question it answers |
|---|---|
| `requiresInstalledDotnetRuntime` | Does the destination machine have to install .NET? |
| `requestedDeploymentMode` vs `deploymentMode` | Is what was produced the same as what was asked for? |
| `fallbackReason` | If not, why? `null` means there was no fallback |
| `abiAssumptions` | What is assumed about the destination's OS and libc? |
| `externalAssumptions` | What has to exist on the destination machine but is not part of the artifact? (libicu, OpenSSL) |
| `nativeDependencies` | Native libraries found by `ldd`. Only for Linux targets built on Linux or WSL |
| `nativeDependencyDiscovery` | `ldd` or `not-available`. Says whether the list above can be trusted to be complete |
| `cleanEnvironmentTest.status` | Has this been proven to run without .NET? |
| `artifacts[].sha256` | Is the file that reached the server the same one that was built? |

## Artifact categories

| Category | Content |
|---|---|
| `MainExecutable` | The application executable |
| `ApplicationAssembly` | The application's DLLs and its dependencies (CoreCLR modes only) |
| `RuntimeComponent` | CoreCLR, the JIT, framework libraries (self-contained only) |
| `NativeLibrary` | Native libraries that ship along |
| `Symbols` | `.pdb`, `.dbg`, `.dwarf`. Not needed on the server |
| `Other` | Configuration and the rest |

## Companion files

| File | Made by | Content |
|---|---|---|
| `cure-publish.json` | every publish | this manifest |
| `cure-size-baseline.json` | `--save-baseline` | the comparison size |
| `Dockerfile` | `--package container` | an image with the base that fits the mode |
