# Python µMI dev15 — externally pinned ROM2 graph

The dev14 native guest, extension and provider binaries are unchanged. The commissioning graph resolver now requires a SHA-256 supplied independently by the provisioning caller. It checks the exact manifest bytes before parsing and validating the dependency graph and its payloads.

The QEMU fixture accepts --manifest-sha256 for graph profiles. In deployment the maintained parent must obtain this value from its trusted package configuration. A fixture may calculate it from the shipped, verified release. This does not establish a signed registry or production parent integration.

The dev14 graph manifest pin is 0682abc6d7ece07cb1a761d06866228b74dd0cb42c6c55891f1fe1294ce6a710. Graph mutation tests and nine real QEMU TCG jobs passed with the new interface. Previous details remain in README.dev14.md and docs/ROM2-GRAPH-DEV14.md.
