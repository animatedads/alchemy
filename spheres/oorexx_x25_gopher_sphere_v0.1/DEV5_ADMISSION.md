# X.25 dev5 input admission

Lane: x25-gateway. Architecture Tom Dyer. Implementation and tests ChatGPT, 18 December 2026.

Dev4 received Autobuilder PASS. Dev5 adds exact optional header validation, rejects duplicate headers and surplus fields, restricts LCN to decimal digits and bounds input to 3,000,000 characters and 10,000 records. Existing deterministic LAPB and grid job contracts are retained.

All nine local suites passed on ooRexx 5.3.0 r13938. The mandatory dev17 grid test remains part of the Autobuilder integration. Dev5 submission is pending its own receipt.

- Branch: `autobuild-submit/20261218T084400Z-CHATGPT-oorexx-x25-v0.1-dev5-638215`
- Ready commit: `6fa547b5f2e6d8e17df5c52a3412d9d883b8ba15`
- Receipt expected: `autobuild/receipts/20261218T084400Z-CHATGPT-oorexx-x25-v0.1-dev5-638215.json`
- All 20 staged file contents verified against local tested files through GitHub.

Dev5 remains a synthetic laboratory workload. The grid scenario has no security grant for required classes. Live authenticated XTP/XOT, serial/LLC2 and production commissioning remain outside this qualification.
