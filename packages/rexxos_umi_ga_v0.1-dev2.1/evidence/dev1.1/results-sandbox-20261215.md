Timing, ms: median of 5 (minimum). One job in every column: OneMax P=200 L=512, one elite, 200 generations, seed 7.
Platform: frozen baseline umi-baseline-2026-12-15: qemu-umi 8.2.2 (42cb9003...), BIOS 3 (724353a4...); host TSC 2100.0 MHz; parent polls every 1 ms.

| ms | input SHA-256 | envelope | pure engine | output SHA-256 | transport + completion | lifecycle | evaluations | PSS ready MiB | PSS held MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| native | 0.542 (0.145) | 0.012 (0.008) | 36.177 (35.122) | 0.597 (0.436) | 0.477 (0.049) | 38.147 (36.869) | 40000 | 0.33 | 0.38 |
| tcg | 0.255 (0.211) | 0.053 (0.048) | 350.187 (345.461) | 0.490 (0.348) | 0.787 (0.606) | 352.071 (347.171) | 40000 | 19.57 | 19.98 |
| kvm | unavailable on this host (not a failure) |||||||||

Memory, the baseline's method: four concurrent µMIs, readiness barrier, two waves of four jobs (whole QEMU processes' PSS, MiB).

| | wave 1 waiting | wave 1 completed-held | wave 2 waiting | wave 2 completed-held | per µMI waiting | per µMI completed-held |
|---|---:|---:|---:|---:|---:|---:|
| tcg | 59.61 | 61.16 | 61.16 | 61.16 | 14.90 | 15.29 |
