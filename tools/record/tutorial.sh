#!/bin/bash
# Runs the whole tutorial on Linux from an empty folder and records the real output of every step.
# Usage (as the user that owns the SDK): tut-en.sh <cure source dir> <root dir> <dir holding TickWorker.cs>
SRC=$1; ROOT=$2; HERE=$3
export DOTNET_ROOT=/opt/cure-build/dotnet
export PATH=/opt/cure-build/dotnet:$PATH DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
unset CURE_LANG
rm -rf "$ROOT"; mkdir -p "$ROOT/tool" "$ROOT/work" "$ROOT/out"
OUT=$ROOT/out
FEED=$ROOT/feed
sed -i 's/\r$//' "$SRC/eng/pack.sh"
bash "$SRC/eng/pack.sh" "$FEED" > "$OUT/00-pack.txt" 2>&1; echo "[exit=$?]" >> "$OUT/00-pack.txt"
dotnet tool install dotnet-cure --tool-path "$ROOT/tool" --add-source "$FEED" --version 0.1.0 --no-cache > "$OUT/00-install.txt" 2>&1
export PATH=$ROOT/tool:$PATH
cd "$ROOT/work"
step() { local name=$1; shift; "$@" > "$OUT/$name.txt" 2>&1; local code=$?; echo "[exit=$code]" >> "$OUT/$name.txt"; printf '%-28s exit=%s\n' "$name" "$code"; }

step 01-version cure --version
step 01-doctor cure doctor
step 02-new cure new api Hello
cd Hello
step 02-files ls
step 03-build cure build
step 03-test cure test

cure dev > "$OUT/04-dev.txt" 2> "$OUT/04-dev-err.txt" &
DEV=$!
url=
for i in $(seq 1 60); do sleep 0.5; url=$(grep -oE 'Now listening on: http://[^ "\\]+' "$OUT/04-dev.txt" | head -1 | sed 's/Now listening on: //'); [ -n "$url" ] && break; done
echo "url=$url" > "$OUT/04-curl.txt"
[ -n "$url" ] && { curl -s "$url/" >> "$OUT/04-curl.txt"; echo >> "$OUT/04-curl.txt"; curl -s "$url/health/live" >> "$OUT/04-curl.txt"; echo >> "$OUT/04-curl.txt"; }
# Ctrl+C equivalent: SIGINT to the whole process group of our own job.
pkill -INT -P $DEV 2>/dev/null; kill -INT $DEV 2>/dev/null; sleep 3; pkill -KILL -P $DEV 2>/dev/null; kill -KILL $DEV 2>/dev/null
echo "04-dev url=$url"

cat > Bad.cs <<'EOF'
namespace Hello;

public static class Bad
{
    public static int Wait(Task<int> task) => task.Result;

    public static async void Fire()
    {
        await Task.Yield();
    }
}
EOF
step 05-build-warn cure build --no-incremental
step 05-diagnostics cure diagnostics
step 05-build-strict cure build -p:CureQualityProfile=strict --no-incremental
step 05-publish-bad cure publish --target linux-x64
rm Bad.cs

step 06-no-target cure publish
step 06-publish cure publish --target linux-x64
step 06-dir ls -l artifacts/publish/linux-x64/native-aot
step 06-smoke cure smoke --publish-dir artifacts/publish/linux-x64/native-aot
step 06-run ./artifacts/publish/linux-x64/native-aot/Hello --smoke

step 07-cross-native cure publish --target win-x64
step 07-cross-sc cure publish --target win-x64 --mode self-contained
step 07-cross-smoke cure smoke --publish-dir artifacts/publish/win-x64/self-contained

cp Program.cs "$OUT/Program-original.cs"
sed -i 's|app.MapHealthChecks("/health/live");|app.MapGet("/time", () => System.Text.Json.JsonSerializer.Serialize(new { now = DateTime.UtcNow }));\napp.MapHealthChecks("/health/live");|' Program.cs
step 08-incompatible cure publish --target linux-x64
step 08-fallback cure publish --target linux-x64 --allow-fallback self-contained
cp "$OUT/Program-original.cs" Program.cs
sed -i 's|app.MapHealthChecks("/health/live");|app.MapGet("/time", () => new TimeInfo(DateTime.UtcNow));\napp.MapHealthChecks("/health/live");|; s|\[JsonSerializable(typeof(Greeting))\]|[JsonSerializable(typeof(Greeting))]\n[JsonSerializable(typeof(TimeInfo))]|' Program.cs
printf '\npublic sealed record TimeInfo(DateTime Now);\n' >> Program.cs
step 08-fixed cure publish --target linux-x64

cd "$ROOT/work"
LIB='<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net10.0</TargetFramework></PropertyGroup></Project>'
mkdir Counting Archive
echo "$LIB" > Counting/Counting.csproj
printf 'namespace Shop.Counting;\n\npublic static class ListOperations\n{\n    public static int[] GetList() => [1, 2, 3];\n}\n' > Counting/Lists.cs
echo "$LIB" > Archive/Archive.csproj
printf 'namespace Shop.Archive;\n\npublic static class ListOperations\n{\n    public static int[] GetList() => [9, 8];\n}\n' > Archive/Lists.cs
step 09-new cure new console Auto --autoimport
cd Auto
sed -i 's|</Project>|  <ItemGroup>\n    <ProjectReference Include="../Counting/Counting.csproj" />\n  </ItemGroup>\n</Project>|' Auto.csproj
printf 'Console.WriteLine("count: " + GetList().Length);\nreturn 0;\n' > Program.cs
step 09-build cure build
step 09-run dotnet bin/Debug/net10.0/Auto.dll
step 09-generated sh -c 'cat $(find obj -name CureAutoImports.g.cs | head -1)'
step 09-dotnet-build dotnet build -v q
sed -i 's|<ProjectReference Include="../Counting/Counting.csproj" />|<ProjectReference Include="../Counting/Counting.csproj" />\n    <ProjectReference Include="../Archive/Archive.csproj" />|' Auto.csproj
step 09-ambiguous cure build
cat > cure.json <<'EOF'
{
  "autoImport": {
    "enabled": true,
    "mode": "strict",
    "sources": [],
    "qualifiers": {
      "Stock": "Shop.Counting.ListOperations",
      "Archive": "Shop.Archive.ListOperations"
    }
  }
}
EOF
printf 'Console.WriteLine("stock: " + Stock.GetList().Length + ", archive: " + Archive.GetList().Length);\nreturn 0;\n' > Program.cs
step 09-qualified cure build
step 09-qualified-run dotnet bin/Debug/net10.0/Auto.dll

cd "$ROOT/work"
step 10-new cure new worker Ticker
cd Ticker
step 10-nugetconfig sh -c "dotnet new nugetconfig && dotnet nuget add source '$FEED' --name cure-local --configfile nuget.config"
step 10-add dotnet add Ticker.csproj package Cure.Async --version 0.1.0
cp "$HERE/TickWorker.cs" TickWorker.cs
step 10-build cure build
cure dev > "$OUT/10-dev.txt" 2> "$OUT/10-dev-err.txt" &
DEV=$!
for i in $(seq 1 80); do sleep 0.5; grep -q 'total:' "$OUT/10-dev.txt" && break; done
# Find the application process and send it SIGINT, as Ctrl+C would.
APP=$(pgrep -f 'Ticker(\.dll)?$' | head -1)
[ -n "$APP" ] && kill -INT "$APP"
for i in $(seq 1 20); do sleep 0.5; kill -0 $DEV 2>/dev/null || break; done
if kill -0 $DEV 2>/dev/null; then echo "[still running after SIGINT; killed]" >> "$OUT/10-dev.txt"; pkill -KILL -P $DEV; kill -KILL $DEV; else echo "[stopped after SIGINT]" >> "$OUT/10-dev.txt"; fi
step 10-publish cure publish --target linux-x64
step 10-smoke cure smoke --publish-dir artifacts/publish/linux-x64/native-aot
