# Runs the whole tutorial from an empty folder and records the real output of every step (Windows).
param([string]$Feed, [string]$Root)
$ErrorActionPreference = 'Continue'
Remove-Item $Root -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory "$Root\tool", "$Root\work", "$Root\out" | Out-Null
dotnet tool install dotnet-cure --tool-path "$Root\tool" --add-source $Feed --version 0.1.0 --no-cache *> "$Root\out\00-install.txt"
$env:PATH = "$Root\tool;$env:PATH"
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'; $env:DOTNET_NOLOGO = '1'
Remove-Item Env:CURE_LANG -ErrorAction SilentlyContinue
Set-Location "$Root\work"
function Step([string]$name, [scriptblock]$body) {
    $out = & $body 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    ($out + "[exit=$code]") | Set-Content "$Root\out\$name.txt" -Encoding utf8
    "{0,-28} exit={1}" -f $name, $code
}

Step '01-version' { cure --version }
Step '01-doctor' { cure doctor }
Step '02-new' { cure new api Hello }
Set-Location Hello
Step '02-files' { Get-ChildItem -Name; $global:LASTEXITCODE = 0 }
Step '03-build' { cure build }
Step '03-test' { cure test }

$p = Start-Process cure -ArgumentList 'dev' -PassThru -NoNewWindow -RedirectStandardOutput "$Root\out\04-dev.txt" -RedirectStandardError "$Root\out\04-dev-err.txt"
$url = $null
foreach ($i in 1..60) { Start-Sleep -Milliseconds 500; $m = Select-String -Path "$Root\out\04-dev.txt" -Pattern 'Now listening on: (http://[^\s"\\]+)' -ErrorAction SilentlyContinue | Select-Object -First 1; if ($m) { $url = $m.Matches[0].Groups[1].Value; break } }
"url=$url" | Set-Content "$Root\out\04-curl.txt"
if ($url) { (Invoke-WebRequest "$url/" -UseBasicParsing).Content | Add-Content "$Root\out\04-curl.txt"; (Invoke-WebRequest "$url/health/live" -UseBasicParsing).Content | Add-Content "$Root\out\04-curl.txt" }
taskkill /PID $p.Id /T /F *> $null
"04-dev                       url=$url"

Set-Content Bad.cs @'
namespace Hello;

public static class Bad
{
    public static int Wait(Task<int> task) => task.Result;

    public static async void Fire()
    {
        await Task.Yield();
    }
}
'@
Step '05-build-warn' { cure build --no-incremental }
Step '05-diagnostics' { cure diagnostics }
Step '05-build-strict' { cure build '-p:CureQualityProfile=strict' --no-incremental }
Step '05-publish-bad' { cure publish --target win-x64 }
Set-Content Bad.cs @'
namespace Hello;

public static class Bad
{
    public static async Task<int> Wait(Task<int> task) => await task;

    public static async Task Fire()
    {
        await Task.Yield();
    }
}
'@
Step '05-build-fixed' { cure build '-p:CureQualityProfile=strict' --no-incremental }
Remove-Item Bad.cs

Step '06-no-target' { cure publish }
Step '06-publish' { cure publish --target win-x64 }
Step '06-dir' { Get-ChildItem artifacts\publish\win-x64\native-aot | ForEach-Object { '{0,12:N0}  {1}' -f $_.Length, $_.Name } ; $global:LASTEXITCODE = 0 }
Step '06-smoke' { cure smoke --publish-dir artifacts\publish\win-x64\native-aot }
Step '06-manifest' { Get-Content artifacts\publish\win-x64\native-aot\cure-publish.json; $global:LASTEXITCODE = 0 }

Step '07-cross-native' { cure publish --target linux-x64 }
Step '07-cross-zig' { cure publish --target linux-x64 --cross }
Step '07-cross-zig-smoke' { cure smoke --publish-dir artifacts\publish\linux-x64\native-aot }
Step '07-cross-sc' { cure publish --target linux-x64 --mode self-contained }
Step '07-cross-smoke' { cure smoke --publish-dir artifacts\publish\linux-x64\self-contained }

$prog = Get-Content Program.cs -Raw
Set-Content Program.cs $prog.Replace('await app.RunAsync();', "app.MapGet(`"/time`", () => System.Text.Json.JsonSerializer.Serialize(new { now = DateTime.UtcNow }));`n`nawait app.RunAsync();")
Step '08-incompatible' { cure publish --target win-x64 }
Step '08-fallback' { cure publish --target win-x64 --allow-fallback self-contained }
$fixed = $prog.Replace('await app.RunAsync();', "app.MapGet(`"/time`", () => new TimeInfo(DateTime.UtcNow));`n`nawait app.RunAsync();")
Set-Content Program.cs $fixed
Set-Content TimeInfo.cs "namespace Hello;`n`npublic record TimeInfo(DateTime Now);"
Step '08-fixed' { cure publish --target win-x64 }
Copy-Item Program.cs "$Root\out\08-Program-fixed.cs"

# AutoImport
Set-Location "$Root\work"
$lib = '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net10.0</TargetFramework></PropertyGroup></Project>'
New-Item -ItemType Directory Counting, Archive | Out-Null
Set-Content Counting\Counting.csproj $lib
Set-Content Counting\Lists.cs "namespace Shop.Counting;`n`npublic static class ListOperations`n{`n    public static int[] GetList() => [1, 2, 3];`n}"
Set-Content Archive\Archive.csproj $lib
Set-Content Archive\Lists.cs "namespace Shop.Archive;`n`npublic static class ListOperations`n{`n    public static int[] GetList() => [9, 8];`n}"
Step '09-new' { cure new console Auto --autoimport }
Set-Location Auto
$proj = Get-Content Auto.csproj -Raw
Set-Content Auto.csproj $proj.Replace('</Project>', "  <ItemGroup>`n    <ProjectReference Include=`"../Counting/Counting.csproj`" />`n  </ItemGroup>`n</Project>")
Set-Content Program.cs "Console.WriteLine(`"count: `" + GetList().Length);`nreturn 0;"
Step '09-build' { cure build }
Step '09-run' { dotnet bin\Debug\net10.0\Auto.dll }
Step '09-generated' { Get-ChildItem obj -Recurse -Filter CureAutoImports.g.cs | Select-Object -First 1 | Get-Content; $global:LASTEXITCODE = 0 }
Step '09-dotnet-build' { dotnet build -v q }
Set-Content Auto.csproj (Get-Content Auto.csproj -Raw).Replace('<ProjectReference Include="../Counting/Counting.csproj" />', "<ProjectReference Include=`"../Counting/Counting.csproj`" />`n    <ProjectReference Include=`"../Archive/Archive.csproj`" />")
Step '09-ambiguous' { cure build }
Set-Content cure.json "{`n  `"autoImport`": {`n    `"enabled`": true,`n    `"mode`": `"strict`",`n    `"sources`": [],`n    `"qualifiers`": {`n      `"Stock`": `"Shop.Counting.ListOperations`",`n      `"Archive`": `"Shop.Archive.ListOperations`"`n    }`n  }`n}"
Set-Content Program.cs "Console.WriteLine(`"stock: `" + Stock.GetList().Length + `", archive: `" + Archive.GetList().Length);`nreturn 0;"
Step '09-qualified' { cure build }
Step '09-qualified-run' { dotnet bin\Debug\net10.0\Auto.dll }
Step '09-qualified-generated' { Get-ChildItem obj -Recurse -Filter CureAutoImports.g.cs | Select-Object -First 1 | Get-Content; $global:LASTEXITCODE = 0 }

# Worker + TaskScope
Set-Location "$Root\work"
Step '10-new' { cure new worker Ticker }
Set-Location Ticker
Step '10-nugetconfig' { dotnet new nugetconfig; dotnet nuget add source $Feed --name cure-local --configfile nuget.config }
Step '10-add' { dotnet add Ticker.csproj package Cure.Async --version 0.1.0 }
Copy-Item "$PSScriptRoot\TickWorker.cs" TickWorker.cs
Step '10-build' { cure build }
$p = Start-Process cure -ArgumentList 'dev' -PassThru -NoNewWindow -RedirectStandardOutput "$Root\out\10-dev.txt" -RedirectStandardError "$Root\out\10-dev-err.txt"
foreach ($i in 1..80) { Start-Sleep -Milliseconds 500; if (Select-String -Path "$Root\out\10-dev.txt" -Pattern 'total:' -Quiet -ErrorAction SilentlyContinue) { break } }
taskkill /PID $p.Id /T /F *> $null
Step '10-publish' { cure publish --target win-x64 }
Step '10-smoke' { cure smoke --publish-dir artifacts\publish\win-x64\native-aot }
