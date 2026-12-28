# Doors Windows API model v0.3

Doors is an independent, deterministic Windows personality for source-running
C and C++ emulators. The package owns Windows state and API semantics; it does
not carry modified copies of either interpreter.

## Model in this package

`DoorsSession` owns an isolated Windows 10/11 x64 profile with a virtual
case-insensitive `C:\` filesystem, Windows last-error state, pseudo handles,
share checks, process/thread identity and an ordered API event journal. It
never consults or mutates the Linux filesystem.

The current provider models 14 API entry points: `GetFileAttributesA`,
`GetLastError`, `SetLastError`, `GetCurrentProcessId`, `GetCurrentThreadId`,
`IsDebuggerPresent`, `CreateFileA`, `CloseHandle`, `GetFileType`, `DeleteFileA`,
`CreateDirectoryA`, `RemoveDirectoryA`, `MoveFileA`, and `SetFileAttributesA`.
The supported dispositions, errors and current boundaries are listed in
`response_contract.json`.

## Provider contract

`DoorsSession` provides:

- `supports(name, arity)` to identify modeled APIs.
- `dispatchC(name, args)` and `dispatchCpp(name, args)` to translate guest
  arguments, apply Windows state transitions, and return guest-typed values.
- `apiEvents`, an ordered per-session record of API name, ordinal, arguments,
  result and last-error value.

The emulator-owned attachment seam is documented in
`provider_contract.md`. It must preserve guest function definitions and
explicit dummy registrations ahead of provider dispatch. The Doors package
contains no changes to interpreter source.

## Current integration status

The current Rexxmas C v0.35 submission has `registerHeader` but no provider attachment method. The
previous smoke run used an altered C interpreter copy, so it does not qualify
integration with v0.33. Doors v0.3 makes no such claim. A design request for a
shared C/C++ provider seam is open with Muse in Rasen Falcon; the interface
will be aligned with the interpreter owners before an engine integration is
published.

The C examples in this package are reference guest programs for that future
integration. They are not run by the standalone model gate.

## Standalone model gate

With ooRexx 5.3.0 available:

```sh
rexx tests/model_test.rex
```

The gate tests the model's path lookup, last-error distinctions, file handles,
share violations, directory/file mutation and attributes without loading or
modifying either interpreter.

## Limits

The current model has no file contents or `ReadFile`/`WriteFile`, registry,
sockets, window manager, ACL inheritance, process creation or Unicode `W`
entry points. Handles are session-scoped 64-bit pseudo tokens. Unsupported
APIs are not forwarded to Linux.
