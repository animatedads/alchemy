#!/bin/sh
# build.sh OUT - the twenty-eight sources -> OUT, with the C# compiler that CIL_WITNESS_CSC names and the reference assemblies of CIL_WITNESS_REF.
# The package ships guest.dll; tests/witness/real_dotnet.rex builds it again and compares it when the compiler is there.
cd "$(dirname "$0")" || exit 2
R=""; for f in "$CIL_WITNESS_REF"/*.dll; do case "$f" in */System.Linq.dll) ;; *) R="$R -r:$f";; esac; done
"${CIL_WITNESS_DOTNET_ROOT:?a folder with dotnet}"/dotnet "$CIL_WITNESS_CSC" -nologo -langversion:12 -deterministic -optimize+ -debug- -nowarn:CS0436,CS1701,CS8632 -target:library -out:"${1:-guest.dll}" $R Kernel.cs Tuples.cs Collections.cs Linq.cs Nullable.cs Sorted.cs More.cs Offset.cs Tasks.cs Threads.cs Concurrent.cs Days.cs Maths.cs Spans.cs Helpers.cs Numbers.cs Paths.cs Texts.cs Grids.cs Immutable.cs Channels.cs Uris.cs Big.cs Wide.cs Streams.cs Regex.cs Json.cs JsonMore.cs
