Timing, ms: median of 5 (minimum). One job in every column: OneMax P=200 L=512, one elite, 200 generations, seed 7.
Platform: frozen baseline umi-baseline-2026-12-15: qemu-umi 8.2.2 (42cb9003...), BIOS 3 (724353a4...); host TSC 2300.0 MHz; parent polls every 1 ms.

| ms | input SHA-256 | envelope | pure engine | output SHA-256 | transport + completion | lifecycle | evaluations | PSS ready MiB | PSS held MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| native | 0.131 (0.107) | 0.008 (0.008) | 30.239 (28.969) | 0.243 (0.227) | 1.294 (0.414) | 32.737 (30.370) | 40000 | 0.33 | 0.38 |
| tcg | 0.207 (0.115) | 0.054 (0.041) | 308.066 (302.083) | 0.469 (0.337) | 0.940 (0.401) | 310.226 (304.153) | 40000 | 20.15 | 20.59 |

Memory, the baseline's method: four concurrent µMIs, readiness barrier, two waves of four jobs (whole QEMU processes' PSS, MiB).

| | wave 1 waiting | wave 1 completed-held | wave 2 waiting | wave 2 completed-held | per µMI waiting | per µMI completed-held |
|---|---:|---:|---:|---:|---:|---:|
| tcg | 59.71 | 61.43 | 61.43 | 61.43 | 14.93 | 15.36 |

Idle CPU of a waiting personality, % of one host CPU over 2 s (dev1 spun: about 100).

| | after READY | between jobs |
|---|---:|---:|
| native | 1.0 | 1.5 |
| tcg | 4.5 | 5.0 |
