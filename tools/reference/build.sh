#!/bin/bash
# Builds reference.exe on Windows against inkle's own files (inklecate_windows.zip of https://github.com/inkle/ink/releases, unpacked):
#   bash build.sh <folder with ink-engine-runtime.dll and ink_compiler.dll> <work folder>
set -e
D="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$2"; cp "$1"/ink-engine-runtime.dll "$1"/ink_compiler.dll "$2/"
NS=$(ls -d "/c/Program Files/dotnet/shared/Microsoft.NETCore.App"/*/ | sort -V | tail -1)
R=(); for f in netstandard System.Runtime System.Private.CoreLib System.Collections System.Linq System.Console System.Text.RegularExpressions System.Runtime.Extensions; do [ -f "$NS$f.dll" ] && R+=("-r:$(cygpath -w "$NS$f.dll")"); done
D="$(cygpath -m "$D")"; cd "$2"; MSYS_NO_PATHCONV=1 /c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -nostdlib -noconfig "${R[@]}" -r:ink-engine-runtime.dll -r:ink_compiler.dll -out:reference.exe "$(cygpath -w "$D/reference.cs")"
printf '{"runtimeOptions":{"tfm":"net10.0","framework":{"name":"Microsoft.NETCore.App","version":"%s"},"configProperties":{"System.Globalization.Invariant":true}}}' "$(basename "$NS")" > reference.runtimeconfig.json
echo 'dotnet exec --runtimeconfig reference.runtimeconfig.json reference.exe "$@"' > run.sh
