# Android native host dev17
Build-only checkpoint from the dev16 host. It isolates Android -> JNI -> RexxCreateInterpreter -> RexxArrayObject -> CallProgram. It deliberately contains no Wire dependencies yet. Logging brackets NewArray(0), CallProgram, and CheckCondition, and the Termux build log is persisted to Download.

## Current estate integration checkpoint
See [ESTATE_ALIGNMENT_20261207.md](ESTATE_ALIGNMENT_20261207.md) for the verified dev24 packaging repair, current estate authorities and outstanding target gates. The dev18 host and script are historical source inputs; the script stages the matching dev18 asset explicitly. They are not device-qualified.
