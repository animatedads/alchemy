# Third-party components

| Component | Version | Source | Licence | sha256 |
|---|---|---|---|---|
| pty4j | 0.14.0 | Maven Central (via Google's official mirror), org.jetbrains.pty4j:pty4j | EPL 1.0 | in lib/SHA256SUMS |
| JNA | 5.19.1 | Maven Central, net.java.dev.jna:jna | Apache 2.0 or LGPL 2.1 | in lib/SHA256SUMS |
| JNA Platform | 5.19.1 | Maven Central, net.java.dev.jna:jna-platform | Apache 2.0 or LGPL 2.1 | in lib/SHA256SUMS |
| Kotlin stdlib | 2.4.20 | Maven Central, org.jetbrains.kotlin:kotlin-stdlib | Apache 2.0 | in lib/SHA256SUMS |
| SLF4J API | 2.0.19 | Maven Central, org.slf4j:slf4j-api | MIT | in lib/SHA256SUMS |
| Vosk API | 0.3.45 | Maven Central, com.alphacephei:vosk | Apache 2.0 | in lib/SHA256SUMS |
| Vosk model (not shipped) | small-en-us-0.15 | alphacephei.com/vosk/models | Apache 2.0 | zip 30f26242c4eb449f948e42cb302dd7a686cb29a3423a8367f99ff41780942498 |
| xterm.js | 6.0.0 | npm @xterm/xterm | MIT (src/main/resources/web/xterm.LICENSE) | xterm.js 98d0973151aff2991d335b1adbbdac2e14da26341abe329d677d4c0034402bdf (source-map line removed), xterm.css 854a7c0fb70e8b1a083c16797ab827299fb18744f5ad34f227b48337e33293c6 |
| Atkinson Hyperlegible Next (variable, latin and latin-ext) | 5.3.1 | npm @fontsource-variable/atkinson-hyperlegible-next | SIL OFL 1.1 (src/main/resources/web/fonts/OFL-atkinson-hyperlegible-next.txt) | ahnext-latin.woff2 18b2a1a39a2fa298b0ba5390aca68462669826c90925656f1c1f6796e0e1bbaf, ahnext-latin-ext.woff2 7dae0c6c66af1aec82e096186aeb1f0e6fa36ab8061ed65422f2b7daf4dd93f3 |
| Atkinson Hyperlegible Mono (variable, latin and latin-ext) | 5.3.1 | npm @fontsource-variable/atkinson-hyperlegible-mono | SIL OFL 1.1 (src/main/resources/web/fonts/OFL-atkinson-hyperlegible-mono.txt) | ahmono-latin.woff2 2706b1ee4f452e744ea91f7e4908cbde9c5d35521bf5ffffc71a382a2de89613, ahmono-latin-ext.woff2 3fa1fa7e990377c87018d62f356cc42b8db39fd88cee5724431e9f0d63b7f32f |

Each jar was checked against the checksum Maven Central publishes for it before it was added.
