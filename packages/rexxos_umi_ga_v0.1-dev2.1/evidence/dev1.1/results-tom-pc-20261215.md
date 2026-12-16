Timing, ms: median of 5 (minimum). One job in every column: OneMax P=200 L=512, one elite, 200 generations, seed 7.
Platform: frozen baseline umi-baseline-2026-12-15: qemu-umi 8.2.2 (42cb9003...), BIOS 3 (724353a4...); host TSC 2995.2 MHz; parent polls every 1 ms.

| ms | input SHA-256 | envelope | pure engine | output SHA-256 | transport + completion | lifecycle | evaluations | PSS ready MiB | PSS held MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| native | 0.273 (0.083) | 0.003 (0.003) | 46.345 (39.930) | 0.195 (0.152) | 0.613 (0.025) | 48.166 (41.230) | 40000 | 0.53 | 0.58 |
| tcg | 0.206 (0.079) | 0.031 (0.022) | 547.786 (475.671) | 0.293 (0.191) | 0.505 (0.034) | 548.644 (477.104) | 40000 | 17.94 | 18.32 |
| kvm | 0.213 (0.177) | 0.004 (0.004) | 48.583 (47.256) | 0.395 (0.344) | 0.928 (0.288) | 50.550 (49.223) | 40000 | 21.16 | 21.19 |

Memory, the baseline's method: four concurrent µMIs, readiness barrier, two waves of four jobs (whole QEMU processes' PSS, MiB).

| | wave 1 waiting | wave 1 completed-held | wave 2 waiting | wave 2 completed-held | per µMI waiting | per µMI completed-held |
|---|---:|---:|---:|---:|---:|---:|
| tcg | 60.33 | 61.17 | 61.17 | 61.19 | 15.08 | 15.30 |
| kvm | 67.88 | 68.05 | 68.05 | 68.05 | 16.97 | 17.01 |
